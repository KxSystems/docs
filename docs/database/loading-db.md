---
title: Loading a database | kdb+ and q documentation
description: How loading a kdb+ database works — what \l assembles and maps, what it picks up from the database root — then keeping partitions mapped or pre-fetched, and reloading after the database changes.
date: December 2026
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: kdb+, q, HDB, load, database, partitioned, concurrency, socket sharding, gateway, load balancer, memory mapping, mmap, .Q.lo, .Q.MAP, pre-fetching, page cache, command line, database root, reload, sym file
---

# Loading a database

_This page explains how to load a kdb+ database and how q maps memory. To serve it to other users, see [Historical database (HDB)](hdb.md)._

## The sample database

The examples below use a sample database generated with [Datagen](https://github.com/KxSystems/datagen/blob/main/docs/references/capmkts.md#q-41-compatibility) — five trading days of `trade` and `quote` partitions, plus a splayed `daily` table and some reference data in the root:

```q
q)\l core.q
q).capmkts.buildPersistedDB["/tmp/testdb"; ([tbls: `trade`quote`daily; start: 2026.04.06; end: 2026.04.10])]
```

Add a vector of a million floats to the root as well, so that every kind of root object is represented:

```q
q)`:/tmp/testdb/v set 1000000?100f
`:/tmp/testdb/v
```

This provides the following structure:

```treeview
/tmp/testdb
├── 2026.04.06
│   ├── quote
│   └── trade
├── 2026.04.07
│   ├── quote
│   └── trade
├── 2026.04.08
│   ├── quote
│   └── trade
├── 2026.04.09
│   ├── quote
│   └── trade
├── 2026.04.10
│   ├── quote
│   └── trade
├── daily
│   ├── .d
│   ├── close
│   ├── date
│   ├── high
│   ├── low
│   ├── open
│   ├── price
│   ├── size
│   └── sym
├── exnames
├── master
├── sym
└── v
```

## Loading with `\l`

The [`\l` system command](../basics/syscmds.md#l-load-file-or-directory) builds on [`get`](../learn/basics/work_with_files/kdb-files.md#set-and-get) to load and organize a whole database, which is what you want for a [partitioned](partition.md) or [segmented](segment.md) database spread over many directories.

`\l` presents the partitions as one table, with `date` as a virtual column taken from the directory names:

```q
q)\l /tmp/testdb
q)select trades: count i by date from trade
date      | trades
----------| ------
2026.04.06| 48660
2026.04.07| 46756
2026.04.08| 51519
2026.04.09| 50691
2026.04.10| 51126
```

There is no `date` column in any partition directory — each holds only `sym`, `time`, `price`, `size`, `stop`, `cond`, and `ex`. The partitioning column is reconstructed from the directory names, which is why writing a `date` column into a date-partitioned table is a mistake.

`get` on the same directory does no such assembly — it returns a dictionary keyed by partition, with the tables in each:

```q
q)2#get `:/tmp/testdb
          | quote                                                            ..
----------| -----------------------------------------------------------------..
2026.04.06| +`sym`time`bid`ask`bsize`asize`mode`ex!(`p#`sym$`AAPL`AAPL`AAPL`A..
2026.04.07| +`sym`time`bid`ask`bsize`asize`mode`ex!(`p#`sym$`AAPL`AAPL`AAPL`A..
```

## What `\l` maps

`\l` loads a partitioned table [deferred](../learn/basics/work_with_files/kdb-files.md#immediate-and-deferred-memory-mapping), never immediate. Nothing is mapped at load time, and each query maps the columns it touches and releases them when it finishes. For how mapped data differs from data on the heap, see [memory mapping and the heap](../learn/basics/work_with_files/kdb-files.md#memory-mapping-and-the-heap).

Watch `mmap` across a load and a query. It moves once — by exactly the 8MB of the float vector `v`, which is mapped for the life of the session — and the partitioned query leaves it where it was:

```q
q)`used`mmap#.Q.w[]
used| 471904
mmap| 0
q)\l /tmp/testdb
q)`used`mmap#.Q.w[]
used| 484128
mmap| 8000016
q)select trades: count i by date from trade
date      | trades
----------| ------
2026.04.06| 48660
..
q)`used`mmap#.Q.w[]
used| 485072
mmap| 8000016
```

145MB of `trade` and `quote` on disk therefore cost nothing to load, however many partitions there are.

[`.Q.s1`](../ref/dotq.md#s1-string-representation) shows the same thing from the other side. A deferred splayed table holds its path; a partitioned table holds only its own name, because the path to a column depends on which partition a query reaches for:

```q
q).Q.s1 trade
"+`sym`time`price`size`stop`cond`ex!`trade"
q).Q.s1 daily
"+`date`sym`open`high`low`close`price`size!`:./daily/"
```

## Objects in the database root

`\l` recurses into the root and loads whatever else it finds there, not just the partition directories — but not every kind is mapped. All of them become variables in the root namespace, alongside the partitioned tables and the partition list `date`:

```q
q)\l /tmp/testdb
q)system"v"
`daily`date`exnames`master`quote`sym`trade`v
```

In terms of memory, they do not all cost the same:

- A **splayed table directory** (`daily`) is mapped deferred, exactly like a partition — `.Q.s1` shows its path rather than its columns, and it contributes to neither memory figure.
- A **vector of fixed-width type** (`v`) is memory-mapped, and stays mapped for the life of the session — all 8MB of it shows up under `mmap`, and nothing shows under `used`.
- A **symbol vector** (`sym`) is not mapped. Symbols have to be interned in the symbol pool, so the file is read and converted, putting the result on the heap.
- A **dictionary** (`exnames`) or a **serialized, non-splayed table** (`master`) cannot be mapped either, and is deserialized onto the heap.

The last three are what the 12KB rise in `used` above paid for. They are small here — this sample database has only 69 symbols, 19 exchange names, and 51 rows of `master`:

```q
q)count sym
69
q)count exnames
19
q)count master
51
```

But the distinction matters when sizing a real process. Partitions and splayed tables cost nothing at startup however large the database, while a `sym` file, a dictionary, or a serialized table in the root is paid for in resident memory every time the database is loaded. In a historical database of any age, the [`sym` file](symfiles.md) is the part that grows, and it is the usual reason such a database starts with a non-trivial heap.

Note that these root objects are not incidental: a dictionary like `exnames` is often the natural way to hold reference data, and it composes into a `select` like any other value — for more information, see [a database is more than tables](index.md#a-database-is-more-than-tables).

## The current directory

`\l` doesn't only load — it changes the process's current directory to the database it loaded:

```q
q)system"cd"
"/tmp"
q)\l /tmp/testdb
q)system"cd"
"/tmp/testdb"
```

This is what lets `\l .` reload the database in place, and it's why `daily` records `` `:./daily/ `` — the deferred path is relative to the new current directory. It also means later relative paths resolve against the database rather than against wherever the process started, which catches out a script that loads a database and then opens a file of its own.

[`.Q.lo`](../ref/dotq.md#lo-load-without) loads the same database without that side effect. Its two flags control whether to change directory and whether to run any scripts found in the database directory, as the following example shows them both flagged off:

```q
q)system"cd"
"/tmp"
q).Q.lo[`:testdb;0;0]
q)system"cd"
"/tmp"
q).Q.s1 daily
"+`date`sym`open`high`low`close`price`size!`:testdb/daily/"
```

The result is otherwise the same load: `trade` is still a partitioned table and `daily` still mapped deferred. Only the recorded path differs, now relative to the unchanged current directory.

The [`.Q` namespace](../ref/dotq.md) adds further variants, such as [`.Q.li`](../ref/dotq.md#li-load-partitions) for loading partitions into a database that is already loaded.

## Loading from the command line

Passing a [directory path on the command line](../basics/cmdline.md#file) does at startup what `\l` does, so a process can come up with its data already loaded:

```bash
$ q /tmp/testdb
q)select trades: count i by date from trade
date      | trades
----------| ------
2026.04.06| 48660
2026.04.07| 46756
2026.04.08| 51519
2026.04.09| 50691
2026.04.10| 51126
```

Add [`-s`](../basics/syscmds.md#s-number-of-secondary-threads) to give the process secondary threads, which lets queries run over several partitions in parallel:

```bash
q /tmp/testdb -s 4
```

## Keeping partitions mapped with `.Q.MAP`

Everything above describes the default case: a partitioned database is mapped deferred, and every query pays to map the columns it touches and unmap them afterwards. [`.Q.MAP`](../ref/dotq.md#map-maps-partitions) trades that away for [immediate mapping](../learn/basics/work_with_files/kdb-files.md#immediate-and-deferred-memory-mapping). Run after the load, it maps every partition of every table and holds them mapped for the life of the session, so repeated queries skip the mapping work entirely.

Both sides of the trade show up at once. Load the sample database and time a query — `\t:20` gives the total milliseconds for 20 repetitions:

```q
q)\l /tmp/testdb
q)`used`mmap#.Q.w[]
used| 482144
mmap| 8000016
q)\t:20 select vwap: size wavg price by sym from trade where date=2026.04.10
5
```

Then map the partitions and run exactly the same query:

```q
q).Q.MAP[]
q)`used`mmap#.Q.w[]
used| 487920
mmap| 160265125
q)\t:20 select vwap: size wavg price by sym from trade where date=2026.04.10
1
```

The query got several times faster, and `mmap` went from the 8MB of `v` alone to 153MB — the whole database. That is the trade: the startup cost that partitioning exists to avoid is paid back deliberately, in return for dropping the per-query mapping overhead.

!!! warning "Use `.Q.MAP` with caution, and never on a compressed database"

    - Mapped memory is held for the life of the session, and it scales with the size of the database rather than with the queries. On a database of any real size this becomes the dominant memory cost for the process.
    - `.Q.MAP` opens a handle to every file, so a large database might need the process's file-handle limit raised (`ulimit -n`), and on Linux the file-map limit too (`vm.max_map_count`).
    - On a [compressed](file-compression.md) database, it is worse than unhelpful: decompressed maps have no backing file on disk, so they occupy physical memory or swap for as long as they are held.
    - The [`.Q.MAP` reference](../ref/dotq.md#map-maps-partitions) lists further limitations, including linked columns and virtual partition columns. Check it against your q version before relying on it.

Reach for it when one process serves the same uncompressed database over and over, query latency matters more than resident memory, and the machine has room to hold the database mapped. Otherwise, leave the default deferred mapping in place.

Since 4.1t 2024.01.11 the mapping is itself parallelized over tables and partitions when the process has [secondary threads](../basics/syscmds.md#s-number-of-secondary-threads), so the `.Q.MAP[]` call is quicker on a process started with `-s`.

## Pre-fetching with `-23!`

The first run of a query is often slower than the runs that follow it, and nothing about the query has changed. What changed is where the data came from: the first run reads column files from storage, and afterwards those pages sit in the operating system's **page cache**, so later reads are served from RAM.

This is a separate thing from q's mapping. [`\l`](#loading-with-l) and [`.Q.MAP`](#keeping-partitions-mapped-with-qmap) decide whether q holds a mapping of a file; the page cache decides whether the bytes behind that mapping are already in memory. A mapped column still costs a disk read the first time it is touched.

[`-23!x`](../basics/internal.md#-23x-memory-map) (since V3.1t 2013.03.04) lets you pay that cost deliberately, ahead of time. It takes an **object** rather than a file path, and asks the OS to make the pages behind it resident — on POSIX systems this is the `madvise` hint (`MADV_WILLNEED`), and q might also fault the pages in directly.

It returns its argument, so end the call with a semicolon unless you want the data echoed to the console:

```q
q)-23! v;
```

Warm only the columns a query touches, for one partition:

```q
q){-23! get hsym `$"./",(string x),"/trade/",string y;}[2026.04.10] each `price`size;
```

Or hand it a whole table within a partition, located with [`.Q.par`](../ref/dotq.md#par-get-expected-partition-location):

```q
q)-23! get .Q.par[`:.;2026.04.10;`trade];
```

This earns its place in a process that knows in advance what it is asked: a startup routine warming today's partition, or a scheduled job warming the columns a report needs just before the report runs. The I/O wait moves out of the query's latency and into a moment where it costs nothing.

### Pre-fetching for a pool of HDB processes

The page cache belongs to the machine, not to the process that filled it, and that makes the benefit shared. A common deployment runs a **pool of HDB processes** — several q processes on one host, behind a gateway, all mapping the same on-disk database so that concurrent queries can be spread across them.

There, a single `-23!` warms the data for the whole pool. One process pre-fetches a file, and a query arriving at any other HDB that touches the same file is served from cache, even though that process never called `-23!` itself — provided the pages have not been evicted in the meantime.

So warming is worth doing just once, from a single place — whichever process runs the startup or scheduled routine, or a dedicated warming process. Repeating it in every member of the pool is not worth it: the later calls mostly find the pages already resident and do nothing.

!!! note "The page cache is not yours to command"

    - `-23!` asks; the kernel decides. **It does not guarantee the pages are resident** when the call returns, and the OS might evict them again at any time under memory pressure.
    - The cache being machine-wide cuts both ways. It's what lets one process warm data for a whole [pool](#pre-fetching-for-a-pool-of-hdb-processes), and it's also the risk: warming a large database can evict pages that another workload — including another HDB in the pool — was relying on.
    - How much it buys you depends entirely on your storage and on what the cache already holds — on fast local NVMe, the gap between a cold and a warm read is far smaller than on network storage. Measure with your own data and hardware rather than assuming.
    - Unlike [`.Q.MAP`](#keeping-partitions-mapped-with-qmap), `-23!` holds nothing on q's heap and adds nothing to `mmap`; it only influences what the OS keeps in RAM. The two are complementary — `.Q.MAP` keeps the mapping, `-23!` warms the bytes behind it.

## Reloading a database

A loaded process works from what it found when it loaded the database: the partition list, the tables and their columns, the row count of each partition once it has been counted, and every object it read or mapped from the root. When another process writes to the database, the readers might not see the change, so they need some kind of reload. Which kind depends on what changed, and the process that wrote the change is the one that knows.

A full reload is not incremental. It lists the partitions again and re-reads every object in the root, including the `sym` file, dictionaries, and serialized tables that have not changed. Many changes need much less than that. How often to reload, and how to do it without stalling queries, is covered in [reloading the database](hdb.md#reloading-the-database) on the HDB page.

### Changes that need a full reload

Reload the database whenever something is added to or removed from the set of files the load found, rather than appended to a file the process already knows:

- **A new partition** written straight into the database, a new segment in `par.txt`, or a new table, splayed table, or object in the root. Until the reload, the process does not know they exist: `date` does not list the new partition, and a query on it returns no rows rather than an error.
- **A deleted partition.** The process still lists it in `date`, and any query that reads its columns fails:

    ```q
    q)select n: count sym by date from trade
    './2026.04.09/trade/sym. OS reports: No such file or directory
    ```

- **A schema change**, such as an added or renamed column. Running processes keep the columns they found at load time, and [changing a database that is being queried](atomicity.md#changing-a-database-that-is-being-queried) gives the order in which to change, reload, and delete.
- **An append to a vector in the root**, such as [`v`](#the-sample-database). It is mapped immediately, at the length it had when it was loaded, so the process does not see the new items until it reloads.

A new partition is usually written to a temporary directory and moved into the database only when it is complete, followed by a reload, so that no process loads a partition that is half written.

### Appends to existing tables

Appending rows to a splayed table or to a partition the process already knows needs no full reload. These tables are mapped [deferred](#what-l-maps), so each query opens the column files again and reads them at their current length:

```q
q)count daily
255
q)/ another process appends 3 rows to daily
q)count daily
258
```

There are two exceptions, and each has a narrower fix than a full reload.

**Partition counts.** q counts the rows of each partition of a partitioned table once, and caches the result in `.Q.PN` for all partitions and in [`.Q.pn`](../ref/dotq.md#pn-partition-counts) for the partitions in the current [view](../ref/dotq.md#view-subview). After an append, `count trade` and `select count i` go on returning the cached counts, while a `select` that reads the rows returns the new ones:

```q
q)/ another process appends 10 rows to the 2026.04.10 partition of trade
q)select count i from trade where date=2026.04.10
x
-----
51126
q)count select from trade where date=2026.04.10
51136
```

A query does not count only the partitions it reads. The first time it needs a count, q counts every partition whose entry in `.Q.PN` is still null, which after a load is all of them, so on a database with many partitions it opens a column file in each. When only one partition has changed, it is much quicker to count that partition yourself and write the result into `.Q.PN`. The count of any one column is the row count, and `count get` of a column file maps it and reads only the length from its header.

**New symbols.** An appended row whose symbol is not yet in the `sym` file is enumerated by the writer, which adds the symbol to the end of the file on disk. The reading process still holds the old, shorter `sym` list, so the new index points past its end. The value shows as a null symbol, and a query that filters on it returns no rows, without any error:

```q
q)count sym
69
q)/ another process appends rows with the new symbol NEWSYM
q)-3#exec sym from select sym from trade where date=2026.04.10
`sym$`YIBO``
q)count select from trade where date=2026.04.10, sym=`NEWSYM
0
```

Because `.Q.en` only ever appends to the `sym` file, the indices already in use stay valid, and reading the file again brings in the new symbols. Reading it again does not need a full reload, but how fast it is depends on the size of the file, as [reloading only the new symbols](#reloading-only-the-new-symbols) shows.

### Reload functions for the writer to call

Define a function for each kind of reload in the reading process, and let the writer call the one that matches its change. This example assumes the database path is held in `db`:

```q
db:hsym `$"/tmp/testdb"

/ full reload: new or deleted partitions, schema changes, new root objects
reloaddb:{.Q.lo[db;0b;0b]}

/ new symbols in the sym file
reloadsym:{sym::get .Q.dd[db;`sym]}

/ appended rows: reloadcache[partition] or reloadcache[partition; tables]
reloadcache: ('[{[params]
    if[(not count[params] in 1 2) or 0 <= type p: first params;
      '"reloadcache takes a partition and optionally tables"];
    if[not p in .Q.PV; '"new partition: reload the database instead"];
    t: $[2 = count params; .Q.pt inter last params; .Q.pt];
    .Q.PN[t; .Q.PV?p]: {count get .Q.dd[x; first get .Q.dd[x;`.d]]} each .Q.par[db;p] each t;
    .Q.pn[t]: count[t]#enlist ();
  }; enlist])
```

`reloadcache` is a [variadic function](../basics/variadic.md). It takes one partition, which is required, because new rows usually go to a single partition, such as today's. The tables are optional and default to every partitioned table, and tables that are not partitioned are ignored:

```q
q)reloadcache 2026.04.10                       / one partition of every table
q)reloadcache[2026.04.10; `trade]              / one partition of trade
q)reloadcache[2026.04.10; `trade`quote]        / one partition of trade and quote
```

For each table, it counts the first column listed in the table's `.d` file in that partition, and writes the count into `.Q.PN`. It then clears `.Q.pn`, which q rebuilds from `.Q.PN` the next time it needs a count. It finds the partition directory with [`.Q.par`](../ref/dotq.md#par-get-expected-partition-location), so on a [segmented](segment.md) database it assumes each partition is in the segment that `.Q.par` expects, which is where `.Q.dpft` writes it. If you place partitions in segments yourself, as in [storage tiering](tiering.md), look the directory up in `.Q.pd` instead. A partition that the process did not find when it loaded is new, and needs `reloaddb` instead.

After the sym reload and the cache reload, the example above returns the new rows and the new counts:

```q
q)reloadsym[]
q)reloadcache[2026.04.10; `trade]
q)count select from trade where date=2026.04.10, sym=`NEWSYM
2
q)select count i from trade where date=2026.04.10
x
-----
51138
```

The writer picks the call from what it changed, and sends it to each reader over IPC:

| The writer… | The reader runs |
|---|---|
| added or deleted a partition, changed a schema, or added an object to the root | `reloaddb[]`, once the change is complete on disk |
| appended rows that contain new symbols | `reloadsym[]` after enumerating the rows and before appending them, then `reloadcache` for the partition after appending |
| appended rows with no new symbols | `reloadcache` for the partition, after appending |
| appended to a splayed table in the root | nothing |

New symbols have a better moment than after the append. `.Q.en` writes them to the `sym` file before it returns the enumerated rows, so a reader that reloads its symbols at that point knows them before any row uses them, and never shows them as null. For example, to append rows to today's `trade` partition:

```q
q)e:.Q.en[db] newrows                                 / writes new symbols to the sym file
q)h(`reloadsym;::)                                    / readers learn the new symbols
q).Q.dd[.Q.par[db;2026.04.10;`trade];`] upsert e      / readers see the new rows
q)h(`reloadcache; 2026.04.10; `trade)                 / readers see the new counts
```

The calls on `h` are synchronous, so each one returns only after the reader has finished. Sent asynchronously, the append could reach the disk before the reader had reloaded its symbols.

A full reload replaces both of the narrower ones, so `reloaddb` never needs to be followed by `reloadsym` or `reloadcache`.

### Reloading only the new symbols

`reloadsym` reads the whole `sym` file and interns every symbol in it, on every call, whether one symbol is new or none. Its time grows with the number of symbols in the file, not with the number that are new. In one test on local disk:

| Symbols in the file | ``sym:get `:sym`` |
|---|---|
| 100,000 | 3ms |
| 1,000,000 | 39ms |
| 10,000,000 (79MB) | about 500ms |

With a small `sym` file, as in most databases, it is too quick to matter. With millions of symbols, it costs a large part of a full reload, because reading the `sym` file is where most of a full reload's time goes. It also runs in the main thread, so it holds up queries like a full reload does.

A faster version reads only the symbols added since the last read. It relies on how a symbol vector is stored on disk: an 8-byte header, then each symbol's characters followed by a null byte:

```q
q)read1(`:sym;0;24)
0xff010b00000000004141504c004147454e0041494700414d
q)3#get `:sym
`AAPL`AGEN`AIG
```

`.Q.en` appends new symbols to the end of the file, so the bytes after the part already read are exactly the new symbols. The reader records how many bytes of the file `sym` holds, in `symoff`, and parses only the rest:

```q
symfile:.Q.dd[db;`sym]

/ read the whole sym file, and record how many bytes of it sym holds
fullsym:{
  n:hcount symfile;
  s:get symfile;
  $[n=hcount symfile; [sym::s; symoff::n]; .z.s[]]
  }

/ full reload, recording the same
reloaddb:{
  n:hcount symfile;
  .Q.lo[db;0b;0b];
  $[n=hcount symfile; symoff::n; fullsym[]]
  }

/ read only the bytes added since the last read
reloadsym:{
  n:hcount symfile;
  if[n<symoff; :fullsym[]];
  b:"c"$read1(symfile;symoff;n-symoff);
  s:"\000" vs b;
  sym,:`$-1_s;
  symoff+:count[b]-count last s;
  }
```

Each step handles a case that a simpler version would get wrong:

- **The offset is the file size, taken around the read.** `symoff` must match `sym` exactly, or the next read adds symbols at the wrong positions and every index after them points to the wrong symbol. Working it out from `sym` itself means summing the length of every symbol, which on 10 million symbols took longer than the `get`. Instead, `fullsym` and `reloaddb` take `hcount` before and after the read. If it did not change, the read saw exactly that many bytes. If a writer appended in the meantime, `fullsym` reads again.
- **The last piece is left for the next read.** Splitting on the null byte leaves an empty string at the end when the last symbol is complete, or the start of a symbol that the writer has not finished writing. Either way `-1_` drops it, and `symoff` moves forward only over complete symbols, so a half-written symbol is read in full the next time.
- **A file that shrank is read again in full.** If the file is smaller than `symoff`, it has been replaced, for example by [compacting the `sym` file](symfiles.md#compact-a-sym-file), and the only safe course is a full read.

On the 10-million-symbol file, this `reloadsym` took less than a millisecond against about 500ms for the `get`, and the result matched the `get` exactly. With no new symbols it reads nothing at all.

!!! warning "This depends on the file format"

    The fast `reloadsym` parses the bytes of the `sym` file itself, so it is correct only while the file is an uncompressed symbol vector that is only ever appended to, as `.Q.en` does. It reads the wrong bytes from a [compressed](file-compression.md) `sym` file, and it cannot detect a file that was rewritten with different contents and grew. If anything other than `.Q.en` writes the `sym` file, use the simple `reloadsym`.

## Next steps

- Serve the loaded database to other users with the [HDB process](hdb.md).
- See the shape of a whole database in the [database overview](index.md).
- Understand what the mapping means in [the kdb+ file format](../learn/basics/work_with_files/kdb-files.md).
- Read how the partitions themselves are written in [partitioned tables](partition.md) and spread across disks in [segmented databases](segment.md).
- Keep the root's `sym` file under control with [manage sym files](symfiles.md).
