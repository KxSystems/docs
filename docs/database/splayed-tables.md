---
title: Splayed tables | kdb+ and q documentation
description: Splaying a table stores each column as a separate file, rather than using a single file for the whole table.
author: KX Systems, Inc., a subsidiary of KX Software Limited
date: October 2020
---
# Splayed tables

Medium-sized tables (up to 100 million rows) are best stored on disk [splayed](https://en.wiktionary.org/wiki/splay "Wiktionary"): each column is stored as a separate file, rather than using a single file for the whole table.

```treeview
trade/
├── .d
├── cond
├── ex
├── price
├── size
├── stop
├── sym
└── time
```

The hidden file `.d` lists the columns in the order they appear in the table.

Tables that have many columns are good candidates for splaying, as most queries access only a small subset of those columns.

To save a table splayed, use [`set`](../ref/get.md#set) with the file handle in the left operand having a trailing slash to indicate saving to a directory.

```q
q)`:dirname/ set table
`:dirname/
```

The table must be

- fully enumerated
- simple, not keyed

Take a table of trades from [Datagen](https://github.com/KxSystems/datagen/blob/main/docs/references/capmkts.md#q-41-compatibility). [`.Q.en`](#enumerating-symbol-columns) satisfies the first requirement — the next section covers what it does:

```q
q)\l core.q
q)(trade; ; ): .capmkts.getInMemoryTables ([tbls: `trade])
q)3#trade
sym  time                 price  size stop cond ex
--------------------------------------------------
CUZ  0D09:30:00.011627745 29.06  65   0    B    L
PRU  0D09:30:00.153776659 103.02 20   0    B    J
TSLA 0D09:30:00.167902241 463.29 27   0    E    V
q)`:trade/ set .Q.en[`:.] trade
`:trade/
```

One file per column, plus the hidden `.d`:

```bash
$ ls -a trade
.   ..  .d  cond    ex  price   size    stop    sym time
```

## `rsave` and `rload`

[`rsave`](../ref/save.md#rsave) is [`save`](../learn/basics/work_with_files/kdb-files.md) for a splayed table: instead of one file it writes a directory holding one file per column. Like `save`, it takes the name of a global and derives the directory name from it, so it gives you no say in where the directory lands.

```q
q)t: ([] a: 1 2 3; b: 4 5 6)
q)rsave `t
`:t/
```

Directory `t` then contains a file per column, plus the `.d` file:

```bash
$ ls -a t
.   ..  .d  a   b
```

[`rload`](../ref/load.md#rload) reads such a directory back as a splayed table, using `.d` to recover the columns — see [loading a directory of files](../learn/basics/work_with_files/kdb-files.md#loading-a-directory-of-files).

Because `.d` is itself a serialized symbol list, [`get`](../ref/get.md#get) reads it directly. This is a convenient way to check the column order without loading the table:

```q
q)get hsym `$"t/.d"
`a`b
```

## `dsave`

[`dsave`](../ref/dsave.md) splays tables like `set` and `rsave`, but does the surrounding work too. It enumerates symbol columns against the database's sym file and applies the [parted attribute](../ref/set-attribute.md#grouped-and-parted) to the first column of each table. It is roughly [`.Q.en`](#enumerating-symbol-columns) plus `set`, or [`.Q.dpft`](../ref/dotq.md#dpft-save-table), in one call.

Because `dsave` parts on the first column without sorting by it, sort before saving. Here [`xasc`](../ref/asc.md#xasc) is applied to both table names with the [each-both iterator](../ref/maps.md#each):

```q
q)\l core.q
q)(trade; quote; ; ): .capmkts.getInMemoryTables ([tbls: `trade`quote])
q)meta trade
c    | t f a
-----| -----
sym  | s   g
time | n   s
price| f
size | j
stop | b
cond | c
ex   | s
q)`:/tmp/db1 dsave `sym xasc'`trade`quote
`trade`quote
```

The result is a database directory with one subdirectory per table and a shared `sym` file at the root:

```treeview
/tmp/db1
├── quote
│   ├── .d
│   ├── asize
│   ├── ask
│   ├── bid
│   ├── bsize
│   ├── ex
│   ├── mode
│   ├── sym
│   └── time
├── sym
└── trade
    ├── .d
    ├── cond
    ├── ex
    ├── price
    ├── size
    ├── stop
    ├── sym
    └── time
```

Loading it restores both tables, with `p` now on `sym`:

```q
q)\l /tmp/db1
q)meta trade
c    | t f a
-----| -----
sym  | s   p
time | n
price| f
size | j
stop | b
cond | c
ex   | s
q)meta quote
c    | t f a
-----| -----
sym  | s   p
time | n
bid  | f
ask  | f
bsize| j
asize| j
mode | c
ex   | s
```

Two attributes changed. `sym` was [grouped](../ref/set-attribute.md#grouped-and-parted) in memory and is parted on disk, which is what `dsave` applied. `time` lost its [sorted](../ref/set-attribute.md#sorted) attribute, because the rows were reordered by `sym` and are no longer in time order within the table — only within each symbol.

`dsave` also writes straight into a partition — see [creating partitioned tables](partition.md#creating-partitioned-tables).

## Nested columns

Nested columns are those where the column isn't a vector. In a splayed table, a nested column is represented in the filesystem by at least two files: one bears the column name, while the second file uses the same name suffixed with a `#`.

If the nested column contains symbols, a third file is present with a `##` suffix. This file is used to enumerate the symbols referenced in the column.

The type of the column, when read back in, is `anymap` (type `77h`), used for memory-mapped nested columns. The elements of such a column need not share a type, so nested and mixed columns are both fine; the storage is described under [mapped lists](../learn/basics/work_with_files/kdb-files.md#mapped-lists).

A common question in designing a table schema is whether to represent text as strings (nested) or symbols (vector). Where many values are repeated, as in stock-exchange codes, symbols have important advantages:

- atomic semantics in code
- compact storage
- fast execution

With fewer repeated values, these advantages dwindle, but the penalty of a bloated sym list remains. Fields such as comments or notes should always be strings.

## Enumerating symbol columns

If a table contains columns of type symbol where the column is not enumerated, trying to save it splayed results in a type error.

Start a new q session in the directory of the first example, and take the full `trade` table again. It has two symbol columns, `sym` and `ex`, so saving it as it stands fails:

```q
q)\l core.q
q)(trade; ; ): .capmkts.getInMemoryTables ([tbls: `trade])
q)3#trade
sym  time                 price  size stop cond ex
--------------------------------------------------
CUZ  0D09:30:00.011627745 29.06  65   0    B    L
PRU  0D09:30:00.153776659 103.02 20   0    B    J
TSLA 0D09:30:00.167902241 463.29 27   0    E    V
q)`:trade/ set trade
'type
```

!!! important "Tables splayed across a directory must be fully enumerated and not keyed."

The solution is to enumerate symbol columns before saving the table splayed. This is done with the function [`.Q.en`](../ref/dotq.md#en-enumerate-varchar-cols).

```q
q)3#.Q.en[`:dir] trade
sym  time                 price  size stop cond ex
--------------------------------------------------
CUZ  0D09:30:00.011627745 29.06  65   0    B    L
PRU  0D09:30:00.153776659 103.02 20   0    B    J
TSLA 0D09:30:00.167902241 463.29 27   0    E    V
```

This assigns to the variable `sym` the list of unique symbols in the table:

```q
q)5#sym
`CUZ`PRU`TSLA`EMA`CCL
q)count sym
69
```

One domain covers **every** symbol column, not one per column — the 69 entries are the distinct values of `sym` and `ex` together:

```q
q)count distinct trade`sym
51
q)count distinct trade`ex
19
```

It also creates the directory `dir` with a file in it, named `sym`, with the same contents:

```q
q)\ls dir
"sym"
q)5#value `:dir/sym
`CUZ`PRU`TSLA`EMA`CCL
```

Finally, it returns a table in which both symbol columns are enumerated — type `20h` rather than `11h`:

```q
q)trenum: .Q.en[`:dir] trade
q)type each trenum`sym`ex
20 20h
q)5#trenum`sym
`sym$`CUZ`PRU`TSLA`EMA`CCL
```

The original column is plain symbols, unchanged:

```q
q)5#trade`sym
`CUZ`PRU`TSLA`EMA`CCL
```

The enumerated table can now be saved splayed.

```q
q)`:dir/trade/ set trenum
`:dir/trade/
```

The columns are saved separately, one per file:

```q
q)\ls -a dir/trade
,"."
".."
".d"
"cond"
"ex"
"price"
"size"
"stop"
"sym"
"time"
```

This can also be done in a single step, without saving the enumerated table into a variable:

```q
q)`:dir/trade/ set .Q.en[`:dir] trade
`:dir/trade/
```

??? note "Should the sym list have the unique attribute?"

    `.Q.en` writes the sym list without an attribute. The list is unique by construction, so you can apply the [unique attribute](../ref/set-attribute.md#unique) to it. Set it in the file, not just in memory. Each `.Q.en` call reads the sym file again and replaces `sym`, so an in-memory `` sym:`u#sym `` is lost at the next call. An attribute stored in the file survives `.Q.en` appends and reloads:

    ```q
    q)`:dir/sym set `u#get `:dir/sym
    `:dir/sym
    ```

    Downsides:

    - **Slower ingest.** `.Q.en` rebuilds the hash table each time it reads the sym file. Writing the columns usually dominates the save, so the difference is rarely visible.
    - **Extra memory.** The hash table takes about 30–50 bytes per symbol, several times the size of the list itself. Every process that loads the sym file pays it: historical databases (HDBs), gateways and the process that writes the database.
    - **Slower sym file loads.** kdb+ rebuilds the hash table on every load, so starting or reloading an HDB takes longer.
    - **Lost without warning.** Any process or tool that rewrites the sym file as a plain list drops the attribute.

    The upside is faster symbol constraints. To evaluate a constraint such as `` where sym=`AAPL `` or `` where sym in `AAPL`MSFT `` on a [parted](../ref/set-attribute.md#grouped-and-parted) `sym` column, kdb+ looks up the index of each symbol in the sym list. Without the attribute this is a linear scan of the whole list; with it, a hash lookup. Usually this step is a small part of the total query time. The saving applies only to plain symbols (type `-11h`); enumerated values (type `-20h`), such as those taken from a table column, skip the lookup.

    All of these effects grow with the length of the sym list. With tens of thousands of symbols they are negligible: about 1 MB of memory, and a few microseconds per symbol in a query. Above a million symbols they become significant. With 10 million symbols, the hash table takes 512 MB in every process, and each symbol in a constraint costs a few milliseconds without the attribute.

    Consider the unique attribute only when all of these hold:

    - The sym list is large.
    - The HDB is fairly static, so it is rarely reloaded.
    - Ingest speed is not a concern, for example because updates arrive in infrequent large batches.
    - The HDB serves many fast queries that constrain on symbols.

    A sym list of millions of entries often means that a column such as order IDs should be strings rather than symbols. Fixing that is usually better than adding the attribute. See [Working with sym files](symfiles.md).

Notice that the sym list is stored separately from the table. If the symbols are common to several tables it might be convenient to write the sym list in their common parent directory.

```treeview
db/
├── sym
├── quote/
└── trade/
```

Since table `trade` has a column `sym`, represented by file `db/trade/sym`, one place you _cannot_ write the sym list is in `db/trade`.

[Working with sym files](symfiles.md)

## Loading splayed tables

There are various ways to load or read a splayed table.

- Start q with the directory:

```bash
q trade
```

```q
q).z.f
`trade
```

- Load the directory:

```q
q)\l trade
`trade
q)load`trade
`trade
```

_Loading_ the table in fact [maps it to memory](../learn/basics/work_with_files/kdb-files.md#memory-mapping-and-the-heap). None of it is written into memory by the load itself. Whether the columns are mapped up front or as each query touches them depends on a trailing slash on the handle — see [immediate and deferred memory mapping](../learn/basics/work_with_files/kdb-files.md#immediate-and-deferred-memory-mapping).

!!! warning
    Going into the directory of the splayed table and loading from there with `\l .` not only fails to work, it also deletes all variables in the main namespace in the current session!

- Get the table:

```q
q)3#get`:trade
sym time                 price  size stop cond ex
-------------------------------------------------
0   0D09:30:00.011627745 29.06  65   0    B    51
1   0D09:30:00.153776659 103.02 20   0    B    52
2   0D09:30:00.167902241 463.29 27   0    E    53
```

Symbol columns in a splayed table are stored as enumerations of a list `sym`, stored separately from the table.

!!! warning "Retrieving the table without the sym list leaves its symbol columns as bare enumerations."

That is what happened above: both `sym` and `ex` came back as bare integers, because they index a domain this session does not have. Loading the list fixes them, and the two ranges — `0 1 2` and `51 52 53` — show that both columns index the same one:

```q
q)load `:sym
`sym
q)3#get`:trade
sym  time                 price  size stop cond ex
--------------------------------------------------
CUZ  0D09:30:00.011627745 29.06  65   0    B    L
PRU  0D09:30:00.153776659 103.02 20   0    B    J
TSLA 0D09:30:00.167902241 463.29 27   0    E    V
```

Loading the directory that holds both, rather than the table alone, brings the list along and avoids the problem. It also loads everything else the earlier examples left there, such as `t` from `rsave` and `dir` from `.Q.en`:

```q
q)\l .
q)\v
`dir`sym`t`trade
q)3#trade
sym  time                 price  size stop cond ex
--------------------------------------------------
CUZ  0D09:30:00.011627745 29.06  65   0    B    L
PRU  0D09:30:00.153776659 103.02 20   0    B    J
TSLA 0D09:30:00.167902241 463.29 27   0    E    V
```

When q loads a directory it loads everything in it that represents a kdb+ object. So it is convenient to store a shared sym list in the root directory of a database.

```treeview
db/
├── sym
├── quote/
└── trade/
```

For example, write `trade` and `quote` from a new q session into `db`, enumerating both against the one sym file `db/sym`:

```q
q)\l core.q
q)(trade; quote; ; ): .capmkts.getInMemoryTables ([tbls: `trade`quote])
q)`:db/trade/ set .Q.en[`:db] trade
`:db/trade/
q)`:db/quote/ set .Q.en[`:db] quote
`:db/quote/
```

Then start q with the database:

```bash
q db
```

```q
q)5#sym
`CUZ`PRU`TSLA`EMA`CCL
q)3#trade
sym  time                 price  size stop cond ex
--------------------------------------------------
CUZ  0D09:30:00.011627745 29.06  65   0    B    L
PRU  0D09:30:00.153776659 103.02 20   0    B    J
TSLA 0D09:30:00.167902241 463.29 27   0    E    V
```

## Upserting into splayed tables

Sometimes you only want to grow the table by a few rows at a time. For this, use the built-in `upsert` keyword — but with the same requirements as creating a new table from scratch, so you still need to add the potential symbol columns to the enumeration. In the session started with `q db`, the working directory is `db` itself, so the handles are relative to it:

```q
q)trn:([] sym:`AAPL`MSFT; time:2#0D16:00:00.000000000; price:189.5 412.25; size:100 250; stop:10b; cond:"XX"; ex:`N`Q)
q)`:trade/ upsert .Q.en[`:.;trn]
`:trade/
```

After a reload the rows are there, with the two new symbols added to the shared domain:

```q
q)\l .
q)count trade
2621
q)-2#select sym,time,price,size,ex from trade
sym  time                 price  size ex
----------------------------------------
AAPL 0D16:00:00.000000000 189.5  100  N
MSFT 0D16:00:00.000000000 412.25 250  Q
```

## Parallelism

A single `set` writes the columns one after another. Writing is not among the [multithreaded primitives](../kb/mt-primitives.md#supported-primitives) — the text and binary _loaders_ read in parallel, but `set` does not write in parallel — so starting q with [secondary threads](../basics/cmdline.md#-s-secondary-threads) does nothing for it.

Because a splayed table is a directory of independent files, you can do the work yourself: write each column in its own thread with [`peach`](../ref/each.md), then write the `.d` file. `setPar` (defined below) passes its left argument through to `set` one file at a time, so a bare directory handle works, and so do [compression parameters](file-compression.md#compression-parameters) — given either as a triple or as a per-column dictionary.

```q
/ @desc Write a table splayed, one column per secondary thread. The left
/       argument is handed to `set` per file, so it takes what `set` takes:
/       a directory handle, optionally followed by compression parameters.
/ @param d {hsym|list} `:dir, (`:dir;logicalBlockSize;algorithm;level), or (`:dir;dict)
/ @param t {table} an enumerated, unkeyed table — not checked
/ @return {hsym} the directory handle
setPar:{[d;t]
  if[1=count d; d: d, 3#0];                                                / no compression
  .[set;] peach flip (d {@[x;0;.Q.dd[;y]]}/: cols t; value flip t); / the columns, in parallel
  .Q.dd[first d; `.d] set cols t;                                          / then .d
  first d}

q)q: .Q.en[`:.] quote
q)setPar[`:qt; q]
`:qt
q)key `:qt
`s#`.d`asize`ask`bid`bsize`ex`mode`sym`time
```

The result is indistinguishable from `set` — the same `.d`, and byte-identical column files:

```q
q)q~select from `:qt/
1b
```

!!! warning "An illustration, not a replacement for `set`"

    Writing the column files directly skips the checks `set` makes on the table as a whole. Most importantly it does not enforce enumeration: `set` refuses a table whose symbol columns are not enumerated, while `setPar` writes it without complaint, leaving a directory whose symbol column is a plain vector rather than an enumeration.

    It also leaves `.d` uncompressed where `set` would compress it, and validates nothing. Treat it as a demonstration of the technique to adapt, not a utility to depend on.

### Why it helps most when compressing

Writing a column is two kinds of work: q prepares the bytes, then the operating system moves them to disk. What parallelism is worth depends entirely on the balance between the two.

Uncompressed, there is barely any preparation to speak of. A vector's on-disk form is its in-memory form plus a [16-byte header](../learn/basics/work_with_files/kdb-files.md#the-file-header), so serializing it costs almost no CPU, and the write is bound by the storage from beginning to end. Spreading the columns across threads does not make the device any faster, so expect little from `setPar` here.

[Compression](file-compression.md) changes the balance, because every column has to be compressed before any of its bytes can be written, and that is real CPU work. Done column by column the two phases alternate and each side idles in turn — the disk waits while a column is compressed, the CPU waits while it is flushed. Overlapping the columns keeps both busy, which is what [`peach`](../ref/each.md) buys. [Encryption](dare.md) tilts it the same way.

Passing compression parameters compresses the columns in parallel, to the same bytes `set` would have written:

```q
q)setPar[(`:qtz;17;2;9); q]
`:qtz
q)-21! .Q.dd[`:qtz;`bid]
compressedLength  | 57230
uncompressedLength| 203480
algorithm         | 2i
logicalBlockSize  | 17i
zipLevel          | 9i
```

How much this approach gains depends on the number of columns, their width, the algorithm and level, and how many independent write paths the storage really has — so measure it on your own hardware rather than assuming a speedup.

??? warning "Enumerate before the parallel write, not inside it"

    A secondary thread cannot amend a global, and `.Q.en` extends the global `sym`. Calling it inside `peach` fails:

    ```q
    q){.Q.en[`:.;([] s:x)]} peach (enlist each `a`b`c)
    'noupdate: `. `sym
    ```

    Enumerate the whole table first, on the main thread, as in the examples above — then the columns being written are already integers and the threads only write files.

A few further constraints:

- **Parallelism in q is single-level.** Spreading columns across threads means the work inside each column is not also parallelized; see [peach vs implicit parallelism](../kb/mt-primitives.md#peach-vs-implicit-parallelism).
- **More threads is not automatically faster.** Threads writing to one device contend for it.
- **Compressing in parallel costs memory.** Each thread compresses into a buffer of its own, so peak memory grows with the thread count where a serial `set` needs one buffer at a time. Writing uncompressed costs no more than `set`, since raw bytes need no buffer.

    The rise is bounded, because compression works a [logical block](file-compression.md#compression-parameters) at a time rather than a column at a time: a thread holds roughly a block, not a whole column. Raising `logicalBlockSize` therefore raises the cost proportionally. Neither `.Q.w` nor `\ts` shows any of it — see [memory in secondary threads](../ref/each.md#memory-in-secondary-threads).

## Atomicity

Neither `set` nor `upsert` is atomic: a splayed table is a directory of separate files, and q writes them one at a time, so an interrupted write leaves a directory that is neither the old table nor the new one. A partial `upsert` is the dangerous case, because it leaves the columns at different lengths and reads back without an error.

See [atomicity, integrity, and durability](atomicity.md) for what the two failure modes look like, the same problem at partition level, and the staging-and-symlink pattern that avoids both.

## Changing the schema of splayed tables

Some keywords do not work with splayed tables, in particular those that would change the schema. You can still work around this limitation if needed by changing the underlying files that make up the table.

Removing a column from a table in memory takes a single expression:

```q
q)3#delete stop from select sym,price,size,stop,cond from trade
sym  price  size cond
---------------------
CUZ  29.06  65   B
PRU  103.02 20   B
TSLA 463.29 27   E
```

On a splayed table the same expression appears to work — and that is the trap. It does not fail, but neither does it change anything on disk:

[`.Q.lo`](../ref/dotq.md#lo-load-without) is used instead of `\l` here because it loads without changing the working directory, which keeps the `` `:db/… `` handles below meaning the same thing throughout.

```q
q).Q.lo[`:db;0;0]
q)delete stop from `trade
`trade
q)cols trade
`sym`time`price`size`cond`ex
q)value `:db/trade/.d
`sym`time`price`size`stop`cond`ex
```

The column is gone from the **session** and still present in the **database**. What happened is that the mapped table was materialized on the heap and the column dropped from that copy, so the edit also quietly gave up the mapping:

```q
q).Q.s1 trade      / before
"+`sym`time`price`size`stop`cond`ex!`:db/trade/"
q).Q.s1 trade      / after
"+`sym`time`price`size`cond`ex!(`sym$`CUZ`PRU`TSLA`EMA..."
```

A reload brings `stop` straight back. To change the schema on disk, edit the `.d` file, which is where a splayed table records its columns:

```q
q)value `:db/trade/.d
`sym`time`price`size`stop`cond`ex
q).[`:db/trade/.d;();:;`sym`time`price`size`cond`ex]
`:db/trade/.d
```

For the change to take effect, reload:

```q
q).Q.lo[`:db;0;0]
q)\v
`q`quote`sym`trade
q)3#trade
sym  time                 price  size cond ex
---------------------------------------------
CUZ  0D09:30:00.011627745 29.06  65   B    L
PRU  0D09:30:00.153776659 103.02 20   B    J
TSLA 0D09:30:00.167902241 463.29 27   E    V
```

Notice that the file holding the `stop` column has not been deleted. It is just no longer used:

```q
q)\ls db/trade
"cond"
"ex"
"price"
"size"
"stop"
"sym"
"time"
```

Adding a column is the same idea in reverse: write the column as a file in the table's directory, then extend `.d`.

```q
q)@[`:db/trade;`seq;:;til count trade]
`:db/trade
q).[`:db/trade/.d;();,;`seq]
`:db/trade/.d
```

Reload to verify:

```q
q).Q.lo[`:db;0;0]
q)3#trade
sym  time                 price  size cond ex seq
-------------------------------------------------
CUZ  0D09:30:00.011627745 29.06  65   B    L  0
PRU  0D09:30:00.153776659 103.02 20   B    J  1
TSLA 0D09:30:00.167902241 463.29 27   E    V  2
```

!!! warning "The new column must be as long as the table"

    Nothing checks it. A column file shorter or longer than the others produces the same [broken table](atomicity.md#separate-queries-disagree) an interrupted append does, so derive the length from the table rather than hard-coding it.

## Next steps

- [Partitioned tables](partition.md)
- [Segmented databases](segment.md)
