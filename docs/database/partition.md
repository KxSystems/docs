---
title: Partitioned tables | kdb+ and q documentation
description: File par.txt in the main database directory defines a top-level partitioning of a database into directories.
author: KX Systems, Inc., a subsidiary of KX Software Limited
date: October 2020
---
# Partitioning tables across directories

A partitioned table is a [splayed table](splayed-tables.md) that is further decomposed by grouping records that have common values along a column of special type. The allowable special column types have underlying integer values: date, month, year, and long.

If a database has multiple partitioned tables, the directory structure contains the partitioning column at the top level (which means this must be uniform across the database); then each table has its own directory for each partition. These directories effectively each contain a splayed table. A sym file sits directly in the root directory of the database — by default shared by every partitioned table, though a table can instead be enumerated against, and read from, its own [separate sym file](symfiles.md#enumerate-against-a-named-domain).

```treeview
db
├── 2026.04.10
│   ├── quote
│   │   ├── .d
│   │   ├── asize
│   │   ├── ask
│   │   ├── bid
│   │   ├── bsize
│   │   ├── ex
│   │   ├── mode
│   │   ├── sym
│   │   └── time
│   └── trade
│       ├── .d
│       ├── cond
│       ├── ex
│       ├── price
│       ├── size
│       ├── stop
│       ├── sym
│       └── time
├── 2026.04.11
│   ├── quote
..
└── sym
```

!!! tip "Partition data correctly: data for a particular date must reside in the partition for that date."

[`.Q.par`](../ref/dotq.md#par-get-expected-partition-location)

## Creating partitioned tables

To create a partitioned table, you have to create the splayed tables in the directory system as above. To do that, you just need to see which part of your table goes to which partition, and to create that partition itself in the correct place.

Take a table of trades from [Datagen](https://github.com/KxSystems/datagen/blob/main/docs/references/capmkts.md#q-41-compatibility), and split it into two days' worth:

```q
q)\l core.q
q)(trade; quote; ; ): .capmkts.getInMemoryTables ([tbls: `trade`quote])
q)parts: (0; count[trade] div 2) cut trade
q)count each parts
1309 1310
```

The only new helper you need is `.Q.par`, which constructs the path of a table within a partition. [`.Q.dd`](../ref/dotq.md#dd-join-symbols) adds the trailing slash that tells `set` to splay:

```q
q){[d;x] .Q.dd[.Q.par[`:db;d;`trade];`] set .Q.en[`:db] x}.' flip (2026.04.10 2026.04.11; parts)
`:db/2026.04.10/trade/`:db/2026.04.11/trade/
```

That has created all the necessary files in their correct locations — the splayed table for each date, and the shared sym file at the root.

!!! warning "Give `.Q.par` a root without a trailing slash"

    `` .Q.par[`:db/;2026.04.10;`trade] `` returns `` `:db//2026.04.10/trade ``. The doubled separator works on POSIX, but pass `` `:db `` and the paths come out clean.

Most of the time, you don't need to create the entire table from scratch; you only add the splayed table for the latest date. Because that is a common task, there's a helper function that does exactly that which is called `.Q.dpft` (named after its arguments). The function saves the table in the correct place and also does the enumeration. You only have to call it and do nothing else:

```q
q).Q.dpft[`:db; 2026.04.12; `sym; `trade]
`trade
```

Reload and the three partitions present as one table:

```q
q).Q.lo[`:db;0b;0b]
q)select cnt: count i by date from trade
date      | cnt
----------| ----
2026.04.10| 1309
2026.04.11| 1310
2026.04.12| 2619
```

!!! note
    Notice that in both cases, at the point of writing the table down, it didn't have a date column. That's because the date column (along with its name, `date`) is automatically generated from the partition name. Writing down a table that has a date column date-partitioned has unintended consequences.

A third option is [`dsave`](../ref/dsave.md), which enumerates and applies the [parted attribute](../ref/set-attribute.md#grouped-and-parted) for you. Pass its left argument as a list — database root first, partition name after — to write into a partition:

```q
q)(trade; quote; ; ): .capmkts.getInMemoryTables ([tbls: `trade`quote])
q)`:db2`2026.04.10 dsave `sym xasc'`trade`quote
`trade`quote
```

!!! note "Re-fetch the tables after a reload"

    The reload above rebound `trade` and `quote` to the partitioned tables on disk, and [`xasc`](../ref/asc.md#xasc) cannot sort one of those:

    ```q
    q)`:db2`2026.04.10 dsave `sym xasc'`trade`quote
    'par
    ```

    Hence the first line, which puts the in-memory tables back.

```treeview
db2
├── 2026.04.10
│   ├── quote
│   │   ├── .d
│   │   ├── asize
│   │   ├── ask
│   │   ├── bid
│   │   ├── bsize
│   │   ├── ex
│   │   ├── mode
│   │   ├── sym
│   │   └── time
│   └── trade
│       ├── .d
│       ├── cond
│       ├── ex
│       ├── price
│       ├── size
│       ├── stop
│       ├── sym
│       └── time
└── sym
```

See [`dsave`](splayed-tables.md#dsave) for the unpartitioned form and the reason to sort before saving.

## Loading partitioned tables

To load a partitioned table, you load the directory that contains all the partitions. [`\l`](loading-db.md#loading-with-l) presents the partitions as a single table and adds the partitioning column as a virtual column taken from the directory names.

You lose the ability to `get` the table, which still works with splayed tables (`get`ting the directory that contains the entire database does *see* everything the directory contains but doesn't map the tables into memory).

A partitioned table is always mapped [deferred](loading-db.md#what-l-maps): nothing is mapped when the database loads, and each query maps only the columns it touches. That is what makes the startup cost independent of how large the database is.

## Upserting into partitioned tables

Upserting works along the same logic with partitioned tables as with splayed ones: you can use the same functions you used when originally saving the table, but instead of `set`, you use `upsert`:

```q
q)tn:([] sym:`AAPL`MSFT; time:2#0D16:00:00.000000000; price:189.5 412.25; size:100 250; stop:10b; cond:"XX"; ex:`N`Q)
q).Q.dd[.Q.par[`:db;2026.04.12;`trade];`] upsert .Q.en[`:db;tn]
`:db/2026.04.12/trade/
q).Q.lo[`:db;0b;0b]
q)select cnt: count i by date from trade
date      | cnt
----------| ----
2026.04.10| 1309
2026.04.11| 1310
2026.04.12| 2621
q)-2#select date,sym,price,size,ex from trade where date=2026.04.12
date       sym  price  size ex
------------------------------
2026.04.12 AAPL 189.5  100  N
2026.04.12 MSFT 412.25 250  Q
```

## Restricted actions on partitioned tables

A partitioned table is not a table in memory — it is a collection of splayed tables that q presents as one. Only the operations that can be answered partition by partition work on it, and the rest signal rather than silently doing something else.

**Indexing does not work.** A partitioned table has no single row `3`, so anything that reaches for a row by position signals [`'par`](../basics/errors.md#par):

```q
q)trade 3
'par
q)first trade
'par
q)3#trade
'par
q)last trade
'par
```

The same applies to keywords that have to see the whole table at once — `reverse`, `distinct`, and [`xasc`](../ref/asc.md#xasc) among them. `'par` means exactly this: an unsupported operation on a partitioned table.

**`exec` does not work either**, and it reports a different error — [`'nyi`](../basics/errors.md#nyi), not `'par`:

```q
q)exec sum size from trade
'nyi
```

What does work is `select`, in every form, along with the operations that need only the schema or the cached count:

```q
q)count trade
5240
q)2#select sym,price from trade
sym price
----------
CUZ 29.06
PRU 103.02
```

So the way round all of the above is to `select` first and work on the result, which is an ordinary in-memory table:

```q
q)exec first s from select s:sum size from trade
283324
```

!!! tip "Constrain the partition column first"

    A `select` with no constraint on the partition column reads every partition. Putting the partition column first in the `where` clause lets q skip the partitions that cannot match, which is the whole reason for partitioning — see [use case](#use-case) below.

## Inspect a partitioned database

When q loads a partitioned database, it records the layout in variables in the [`.Q` namespace](../ref/dotq.md). The examples in this section use the `db` database built above, with its three partitions of `trade`.

### Partition field and values

[`.Q.pf`](../ref/dotq.md#pf-partition-field) is the name of the partitioning column — one of `` `date ``, `` `month ``, `` `year ``, or `` `int `` — and [`.Q.pt`](../ref/dotq.md#pt-partitioned-tables) lists the partitioned tables:

```q
q).Q.pf
`date
q).Q.pt
`s#,`trade
```

[`.Q.pv`](../ref/dotq.md#pv-modified-partition-values) lists the partition values, one for each partition directory. It holds the same values as the virtual partition column, here `date`:

```q
q).Q.pv
2026.04.10 2026.04.11 2026.04.12
```

[`.Q.pd`](../ref/dotq.md#pd-modified-partition-locations) lists the directory that holds each partition, conformant to `.Q.pv`. In a database that is not [segmented](segment.md), every partition sits under the root. `.Q.lo` loaded this database without changing the working directory, so the root appears as its full path; after `\l db` it would be `` `:. ``:

```q
q).Q.pd
`:/home/user/db`:/home/user/db`:/home/user/db
```

In a segmented database, `.Q.pd` shows [which segment holds each partition](segment.md#find-the-segment-of-a-partition).

The uppercase forms [`.Q.PV`](../ref/dotq.md#pv-partition-values) and [`.Q.PD`](../ref/dotq.md#pd-partition-locations) hold the same lists. They differ from the lowercase forms only after you restrict the database with [`.Q.view`](#restrict-queries-to-some-partitions).

### Table counts

q caches the row count of each partition of a table in `.Q.PN`. Loading the database empties the cache, and it fills the first time the main thread counts the table:

```q
q).Q.lo[`:db;0b;0b]
q).Q.PN
trade|
q)count trade
5240
q).Q.PN
trade| 1309 1310 2621
```

!!! warning "Fill the cache at startup if clients query through `reval` or secondary threads"

    Only the main thread can fill `.Q.PN`, and not while it evaluates a client's request with [`reval`](../ref/eval.md#reval). Until the cache is filled, any query that needs the counts, such as `count trade` or ``select count i by date from trade``, fails with ``'noupdate: `.Q `PN`` when it runs in a client request under `reval`, or in a secondary thread. Count every partitioned table in the startup script of such a process:

    ```q
    {count value x} each .Q.pt;
    ```

Each list of counts is conformant to `.Q.pv`, so flip the cache and key it by partition value for a table of counts per partition:

```q
q).Q.pv!flip .Q.PN
          | trade
----------| -----
2026.04.10| 1309
2026.04.11| 1310
2026.04.12| 2621
```

[`.Q.pn`](../ref/dotq.md#pn-partition-counts) holds the counts for the partitions in the current [view](#restrict-queries-to-some-partitions). Without a view, it matches `.Q.PN`. [`.Q.cn`](../ref/dotq.md#cn-count-partitioned-table) counts a table partition by partition and fills the cache:

```q
q).Q.cn trade
1309 1310 2621
```

### Restrict queries to some partitions

[`.Q.view`](../ref/dotq.md#view-subview) restricts every query on the partitioned tables to a list of partition values. It guards against runaway queries that would read the whole history:

```q
q).Q.view 2026.04.11 2026.04.12
q)select cnt: count i by date from trade
date      | cnt
----------| ----
2026.04.11| 1310
2026.04.12| 2621
q)count trade
3931
```

The view updates the lowercase variables and leaves the uppercase ones holding the whole database:

```q
q).Q.pv
2026.04.11 2026.04.12
q).Q.PV
2026.04.10 2026.04.11 2026.04.12
q).Q.pn
trade| 1310 2621
q).Q.PN
trade| 1309 1310 2621
```

`.Q.view` clears `.Q.pn`, so the next count in the view fills it again. A partition value that matches no partition signals an error:

```q
q).Q.view 2020.01.01
'invalid partition filter
  [0]  .Q.view 2020.01.01
       ^
```

To remove the view, apply `.Q.view` to nothing:

```q
q).Q.view[]
q)date
2026.04.10 2026.04.11 2026.04.12
```

## Use case

Partition a table if any of the following conditions apply:

- It has over 100 million records.
- It has a column that cannot fit in memory.
- It grows.
- Many queries can be limited to a range of values of the partitioning column.

## Partition by a field other than date

Date isn't the only choice. You can partition by any value that maps to an integer, such as the hour of a timestamp. The partitioning column is then named `int`, and [`.Q.pf`](#partition-field-and-values) reports `` `int ``.

The typical reason is memory, during ingest as well as during queries. Many ingest solutions hold the whole current partition in memory until they write it to disk, as the real-time database (RDB) does in kdb+ tick. A query that sorts or aggregates a whole partition also has to hold its columns in memory. An hourly partition holds a fraction of a day's rows, so both need a fraction of the memory.

### Map values to partitions

The partition column holds the partition index, not your business value. You need a function that maps the business value to the index. The following function maps a timestamp to the number of hours since the q epoch, 2000.01.01:

```q
q)hour:{`int$sum 24 1*`date`hh$\:x}
q)hour 2026.11.03D16
235288i
```

The function casts the timestamp to its date and its hour, multiplies the date by 24, and adds the hour. Every timestamp within the same hour maps to the same number, and that number names the partition directory.

### Write hourly partitions

Take a small table of trades:

```q
q)t:([] sym:`AAPL`MSFT`AAPL`TSLA; time:2026.11.03D15:10 2026.11.03D16:20 2026.11.03D16:45 2026.11.03D17:05; price:189.5 412.25 190.1 250.0; size:100 250 50 75)
```

Write the rows of each hour to their own partition. `.Q.par` builds the path from the hour number in the same way as from a date:

```q
q){[h] .Q.dd[.Q.par[`:hdb;h;`trade];`] set .Q.en[`:hdb] select from t where hour[time]=h} each distinct hour t`time
`:hdb/235287/trade/`:hdb/235288/trade/`:hdb/235289/trade/
```

Load the database. The partition values are the hour numbers:

```q
q)\l hdb
q).Q.pf
`int
q).Q.pv
235287 235288 235289
```

### Query hourly partitions

q skips partitions only for a constraint on the partition column. A constraint on `time` alone reads every partition, so use `hour` to turn the times you want into partition values, and constrain `int` first:

```q
q)select int,sym,time,price from trade where int=hour 2026.11.03D16
int    sym  time                          price
------------------------------------------------
235288 MSFT 2026.11.03D16:20:00.000000000 412.25
235288 AAPL 2026.11.03D16:45:00.000000000 190.1
```

For a time range, constrain `int` to the hours that the range touches, and then `time` to the exact range:

```q
q)select int,sym,time,price from trade where int within hour 2026.11.03D16:30 2026.11.03D17:10, time within 2026.11.03D16:30 2026.11.03D17:10
int    sym  time                          price
-----------------------------------------------
235288 AAPL 2026.11.03D16:45:00.000000000 190.1
235289 TSLA 2026.11.03D17:05:00.000000000 250
```

The `int` constraint reads two partitions, and the `time` constraint removes the rows of 16:00–16:30 from the first one.

### Drawbacks of small partitions

Smaller partitions save memory but have the following costs:

- **More queries have to look back.** The shorter the period a partition covers, the more often the answer isn't in the latest one. An instrument that trades a few times a day appears in most daily partitions but is missing from most hourly ones. A question such as [the last trade price of every instrument](https://code.kx.com/kdb-x/how_to/querying/select.html#look-back-across-partition-boundaries) then can't be a single `select`. It becomes a `while` loop that walks back one partition at a time. These queries are more complex and less elegant than a `select` on one partition, so they're harder to write, read, and maintain.
- **Rows near a boundary can land in the neighboring partition.** The partition comes from one timestamp. If the table has another timestamp column, such as an exchange time that lags it, a query that maps that column with `hour` can miss rows near an hour boundary. If that column runs earlier than the one that picks the partition, extend the end of the `int` range by enough hours to cover the lag.
- **There are more files.** Every hour is a separate directory with its own column files. Many small partitions can slow queries that span them and can exhaust the file-system limits on the number of open files or of files in total.

## Next steps

- [Segmented databases](segment.md)
- [Compression](file-compression.md)
