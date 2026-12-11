---
title: Database maintenance | kdb+ and q documentation
description: How to keep a partitioned kdb+ database consistent and evolve its schema — filling gaps with .Q.chk and .Q.bv, and changing columns, attributes, and tables with the dbmaint.q script.
date: December 2026
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: kdb+, q, maintenance, schema, partition consistency, .Q.chk, .Q.bv, dbmaint, addcol, castcol, fixtable
---

# Database maintenance

_This page explains how to keep a partitioned kdb+ database consistent and how to change its schema after the data is written. It covers filling gaps where a table is missing from a partition, and adding, renaming, casting, or removing columns across every partition at once._

Writing a database is one operation. [`set`](../ref/get.md#set) persists a [flat](../learn/basics/work_with_files/kdb-files.md) or [splayed](splayed-tables.md) table. `set` or [`.Q.dpft`](../ref/dotq.md#dpft-save-table) writes [partitioned](partition.md) ones. What takes work is everything afterwards, because schemas change:

- Adding, renaming, or removing tables
- Adding or modifying columns
- Adding an attribute to speed up queries
- Correcting or updating data
- Casting a column, for example, from `int` to `long`

For a flat or splayed table each of those is a single operation on a single file or directory. For a partitioned table you must apply it to every partition, consistently. A database holding a few years of data across a handful of tables is already thousands of files. A change that succeeds on some partitions and fails on others leaves the database in a worse state than before the change started.

## Partition consistency

Every partitioned table must exist in every partition, even where it holds no data for that date. q doesn't enforce this, and doesn't check it: the failure surfaces later, as a query error.

The examples use a database generated with [Datagen](https://github.com/KxSystems/datagen/blob/main/docs/references/capmkts.md#q-41-compatibility):

```q
q)\l core.q
q).capmkts.buildPersistedDB["db"; ([tbls:`trade`quote; start:2026.04.06; end:2026.04.07])]
```

Remove the `quote` directory from one partition and any query touching that table fails, naming the table rather than the partition:

```q
q)\l db
q)select n:count i by date from quote
'quote
```

Gaps like that arise from a table directory being deleted, a partition being written without every table, or a `.d` file that no longer matches the column files beside it.

### Fill the gaps on disk with `.Q.chk`

[`.Q.chk`](../ref/dotq.md#chk-fill-hdb) scans a database for tables missing from partitions and writes an empty table into each gap, using the most recent partition that has the table as the template. It reports the partitions it fixed:

```q
q).Q.chk[`:db]
,`:db/2026.04.07
()
```

`.Q.chk` fills the gap on disk, and queries succeed. The repaired partition contributes no rows, which is the point — an empty table is what lets a query span the partition instead of failing on it:

```q
q)\l db
q)select n:count i by date from quote
date      | n
----------| ------
2026.04.06| 497643
```

This is the fix to apply after a write-down, as part of the same routine that creates the partition.

### Fill the gaps in one session with `.Q.bv`

[`.Q.bv`](../ref/dotq.md#bv-build-vp) solves the same problem without touching the disk. It scans for missing tables and builds the dictionary [`.Q.vp`](../ref/dotq.md#vp-missing-partitions) of prototype schemas, taken from the last partition that has each table. The partitioned select then consults that dictionary:

```q
q)\l db
q)select n:count i by date from quote
'quote
q).Q.bv[]
q)key .Q.vp
`s#`quote`trade
q)select n:count i by date from quote
date      | n
----------| ------
2026.04.06| 497643
```

The database on disk is unchanged — the missing directory is still missing. Call `.Q.bv[]` after each load, since a reload discards it.

The two are for different situations:

| Aspect | [`.Q.chk`](../ref/dotq.md#chk-fill-hdb) | [`.Q.bv`](../ref/dotq.md#bv-build-vp)              |
|--------|--------------------------------------------|-------------------------------------------------------|
| Fixes  | The database on disk                       | The current session only                              |
| Writes | Empty tables into the gaps                 | Nothing                                               |
| Lasts  | Permanently                                | Until the next load                                   |
| Use it | In the write-down routine                  | When writing to the database is impossible or barred  |

`.Q.bv[]` takes its prototype from the _last_ partition; `` .Q.bv[`] `` takes it from the first.

!!! note "Auto-filling gaps is not the default, deliberately"

    Neither function runs on its own. Some administrators prefer a query to fail loudly rather than return a silently manufactured empty table, because an empty result for a date expected to hold data is a bug worth hearing about. Decide which you want before wiring either into a startup script.

## Change a schema with `dbmaint.q`

The [`dbmaint.q`](https://github.com/KxSystems/kdb/blob/master/utils/dbmaint.md) script applies a schema change across every partition of a database in one call, which is the part that is tedious and error-prone to do by hand. Download it from the [KxSystems/kdb](https://github.com/KxSystems/kdb/tree/master/utils) repository and load it. Each function takes the database root and the table name, and logs every partition it changes:

```q
q)\l dbmaint.q
q)listcols[`:db;`trade]
`sym`time`price`size`stop`cond`ex
q)addcol[`:db;`trade;`venue;`]
2026.12.10 20:18:52 adding column venue (type -20) to `:db/2026.04.06/trade
2026.12.10 20:18:52 adding column venue (type -20) to `:db/2026.04.07/trade
```

Its functions include `addcol`, `castcol`, `copycol`, `deletecol`, `fncol`, `renamecol`, `reordercols`, `setattrcol`, and `clearattrcol` for columns, and `addtable` and `rentable` for tables.

`fixtable` is the counterpart to `.Q.chk` at column granularity. Where `.Q.chk` fills in whole missing tables, `fixtable` brings a table in every partition up to the columns of a partition you name as good, which prevents missing-column errors on queries that span a schema change:

```q
q)fixtable[`:db;`trade;`:db/2026.04.07/trade]
```

For the full list and signatures, see the [`dbmaint.q` documentation](https://github.com/KxSystems/kdb/blob/master/utils/dbmaint.md).

## Before you change anything

These operations rewrite files in every partition, so the work is proportional to the size of the database, not to the size of the change. Two consequences worth planning for:

- **Take a backup, or test on a copy first.** A schema change applied to hundreds of partitions isn't something to try out on production data; there is no undo.
- **Expect it to take real time and I/O on a large database.** Schedule it like a write-down rather than running it between queries.

## Next steps

- Understand the layout you are maintaining: [splayed tables](splayed-tables.md), [partitioned tables](partition.md), and [segmented databases](segment.md).
- Keep the root's `sym` file healthy with [manage sym files](symfiles.md), including compaction.
- Reload a database after a change with [`\l`](loading-db.md#loading-with-l).
- See the [`dbmaint.q` documentation](https://github.com/KxSystems/kdb/blob/master/utils/dbmaint.md).
