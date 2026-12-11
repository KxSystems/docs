---
title: Storage tiering | kdb+ and q documentation
description: Spreading a partitioned database across storage of different speed and cost using par.txt and symlinks, choosing compression per tier, and moving data between tiers safely.
date: December 2026
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: kdb+, q, tiering, par.txt, segmented, NVMe, HDD, NFS, symlink, compression, cost, archive
---

# Storage tiering

_This page explains how to spread one database across storage of different speed and cost, at partition, table, and column level, and what to weigh when moving data between tiers._

Historical data is rarely queried evenly. Yesterday is read constantly, last quarter occasionally, and five years ago almost never — yet all of it usually sits on the same storage, sized and priced for the queries that touch the newest partitions. **Tiering** puts each part of the database on storage that matches how often it is actually read: recent data on NVMe, older data on spinning disks, archival data on NFS or object storage.

Because a kdb+ database is a tree of directories, this needs no special feature. A [segmented database](segment.md) already spans several locations, and a symlink can redirect anything smaller. q resolves both while scanning, so you query a tiered database exactly like a single-disk one.

## Spreading partitions across tiers with `par.txt`

[`par.txt`](segment.md#partxt) lists the directories that make up the database, one per line. Point each line at a different tier:

```txt
/nvme/db
/hdd/db
/nfs/db
```

You partition each of those directories in the usual way, and which partitions live where is entirely up to you:

```treeview
/nvme/db/            (last 3 months)
├── 2026.07.01/
├── 2026.07.02/
└── …
/hdd/db/             (3 months – 3 years)
├── 2024.02.11/
└── …
/nfs/db/             (older than 3 years)
├── 2019.05.06/
└── …
```

There is **no rule** q imposes about the distribution. It scans the segments at load time, builds its internal map of partition to location, and presents one table. Nothing requires the split to be by date, contiguous, or balanced — the only requirement is that the data for a date is in a directory named for that date. q even accepts the same partition name in more than one segment and reads all of them, so the rows of a date held twice are counted twice (see [segmented databases](segment.md#considerations)). For tiering, keep each partition in exactly one segment.

Loading such a database gives one table spanning every tier, with `.Q.PV` in date order regardless of which segment holds each partition:

```q
q)\l /db
q).Q.PV
2026.01.01 2026.01.02 2026.03.01 2026.03.02
q)select count i by date from trade
date      | x
----------| -
2026.01.01| 2
2026.01.02| 2
2026.03.01| 2
2026.03.02| 2
```

[`.Q.pd`](../ref/dotq.md#pd-modified-partition-locations) lists the segment that actually holds each partition, conformant to the partition values in [`.Q.pv`](../ref/dotq.md#pv-modified-partition-values), which is the quickest way to confirm a partition is on the tier you intended:

```q
q).Q.pv!.Q.pd
2026.01.01| :/nfs/db
2026.01.02| :/hdd/db
2026.03.01| :/nvme/db
2026.03.02| :/nvme/db
```

Don't use [`.Q.par`](../ref/dotq.md#par-get-expected-partition-location) for this. It returns where q _expects_ a partition to be, which is the segment picked by the partition value modulo the number of segments, and the location [`.Q.dpft`](../ref/dotq.md#dpft-save-table) writes to. It knows nothing about where you placed the partition:

```q
q).Q.par[`:/db; 2026.01.02; `trade]
`:/nvme/db/2026.01.02/trade
```

!!! tip "Move a partition by moving it and leaving a symlink"

    Moving a partition directory from one segment to another changes its tier without touching `par.txt`. To put a partition on storage that is not one of the segments, move it there and leave a symlink in its original segment:

    ```bash
    mv /nvme/db/2024.02.11 /hdd/archive/
    ln -s /hdd/archive/2024.02.11 /nvme/db/2024.02.11
    ```

    q follows the link while scanning, so it queries the partition from the slower tier without changing the database layout. The link target must be outside every directory listed in `par.txt`. A target inside another segment, such as `/hdd/db/2024.02.11`, makes q find the partition in both segments and count its rows twice.

## Tiering by table

Access frequency often differs between tables in the same partition as much as between dates. A `quote` table is typically an order of magnitude larger than `trade` and queried far less, which makes it a candidate for slower storage even for recent dates.

Since a table is just a directory inside the partition, a symlink moves one table without touching the rest:

```bash
mkdir -p /hdd/cold/2026.07.01
mv /nvme/db/2026.07.01/quote /hdd/cold/2026.07.01/quote
ln -s /hdd/cold/2026.07.01/quote /nvme/db/2026.07.01/quote
```

The partition keeps `trade` on the fast tier and reads `quote` from the slow one, and a query joining them works unchanged.

As with a partition, the link target must be outside every segment. Moving `quote` to `/hdd/db/2026.07.01/quote` would create partition `2026.07.01` in the `/hdd/db` segment too: q would count its `quote` rows twice, and queries on `trade` would fail because that copy of the partition has no `trade` directory.

## Tiering by column

The same trick goes one level deeper. A [splayed table](splayed-tables.md) stores each column as its own file, so a wide table with a few rarely queried columns — a comment field, a raw payload, an audit column kept for compliance — can leave those columns on cheap storage while the columns queries actually filter and aggregate on stay fast:

```bash
mv /nvme/db/2026.07.01/trade/extra /hdd/cold/extra.2026.07.01
ln -s /hdd/cold/extra.2026.07.01 /nvme/db/2026.07.01/trade/extra
```

The column reads through the link like any other:

```q
q)select cnt:count i, s:sum extra by date from trade
date      | cnt    s
----------| ---------------
2026.01.01| 100000 49876.88
2026.03.01| 100000 49995.1
```

A query that doesn't name the column never touches the slow tier at all, which is the whole point: q only reads the column files a query mentions.

??? warning "For a nested column, move all of its files, not just the name"

    q stores a nested column as several files: `col` is an index into the data, while `col#` holds the actual bytes — and `col##` too, enumerating the symbols, if the column contains any (see [mapped lists](../learn/basics/work_with_files/kdb-files.md#mapped-lists)).

The `.d` is typically tiny, so keep it in the table directory rather than moving it with any one column.

## Compression per tier

[Compression](file-compression.md) and tiering solve the same problem from different directions — one buys space with CPU, the other with latency — and they combine well, because the right trade-off differs by tier.

- **Fast tier**: usually leave it uncompressed, or use a cheap algorithm at a low level. You query data here constantly, and the storage is fast enough that decompression, not I/O, becomes the limit.
- **Slow tier**: compress harder. Where reads are rare, spending CPU to cut the volume is worth it, and on a high-latency mount transferring fewer bytes can make reads _faster_ rather than slower.

Compression is a per-file property, so a single database can hold both. Nothing needs central declaration — q reads the parameters from each file:

```q
q)-21! `:/nfs/db/2026.01.01/trade/px      / cold tier
compressedLength  | 578718
uncompressedLength| 800016
algorithm         | 2i
logicalBlockSize  | 17i
zipLevel          | 9i
q)-21! `:/nvme/db/2026.03.01/trade/px     / fast tier
```

An uncompressed file returns an empty dictionary, so `` 0=count -21!file `` is a convenient test for whether a file has been compressed yet.

Which algorithm and level suit which tier is a measurement question, not a rule — see [choosing an algorithm](file-compression.md#choose-an-algorithm) and measure on your own hardware.

## Moving data between tiers

A job implements a tiering policy by running periodically and relocating data that has aged past a threshold. Two things deserve care.

**Atomicity.** Moving a partition or a table is not a single operation, and a reader that loads the database midway through sees whatever state the filesystem is in. A missing table directory is particularly unkind: q derives the database's table list from the most recent partition, so a table absent from it disappears from the database entirely. Stage the copy under a name the loader skips, then publish it with one symlink operation — see [atomicity, integrity, and durability](atomicity.md) for the failure modes and the pattern.

**Cost of re-encoding.** Moving bytes is cheap; changing how you encode them is not. If the job also compresses, or recompresses at a different level, then for every file it must decompress, recompress, and rewrite:

- **CPU** — compression at a high level is expensive, and a bulk migration of years of data is a large amount of it. This competes with the queries the database is still serving, so it is worth restricting the job to off-peak hours, limiting its thread count, or running it on a separate process from the one answering queries.
- **Memory** — the job decompresses each file into memory before writing it back. A migration that walks a table column by column has a footprint set by the largest column it touches, not by the table.
- **Time** — the rewrite has to finish inside whatever window the policy allows. Measure a single partition before committing to a schedule for a multi-year archive, and remember that the read side of the move is coming from the slow tier.

!!! tip "Verify before deleting"

    A migration that copies, then symlinks, then deletes the original is recoverable at every step until the delete. Check the new location reads correctly — and that the symlink resolves from the database root — before removing anything.

## Next steps

- Understand the layout a tiered database builds on in [segmented databases](segment.md).
- Publish a move without exposing a half-finished state: [atomicity, integrity, and durability](atomicity.md).
- Choose algorithms and levels per tier in [file compression](file-compression.md).
- Keep the fast tier's partitions mapped, and pre-fetch from the slow one, with [loading a database](loading-db.md#keeping-partitions-mapped-with-qmap).
