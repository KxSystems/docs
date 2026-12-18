---
title: Managing sym files | kdb+ and q documentation
description: How the sym file enumerates a kdb+ database's symbol columns — inspecting it, migrating tables between databases over IPC, compacting it safely, keeping it from bloating, and when to give tables sym files of their own.
date: December 2026
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: kdb+, q, sym file, symbol, enumeration, .Q.en, .Q.ens, .Q.dpfts, compaction, migration, IPC, sym bloat, table-level sym file, query performance
---

# Managing sym files

_This page explains the **sym file** that every splayed or partitioned kdb+ database depends on: how to inspect it, how to move tables between databases without corrupting them, how to compact it safely, how to stop it growing out of hand, and when to give tables sym files of their own._

A symbol column on disk does not store text. Each distinct symbol is stored once in the database's **sym file**, and the column stores an integer index into it. That is what makes symbol columns compact and comparisons fast — and it is also why the sym file is the single most important file in the database. Lose it and every symbol column becomes meaningless integers.

```mermaid
flowchart LR
    %% Styles
    classDef dataNode fill:#1565C0,stroke:#0D47A1,color:#fff,stroke-width:2px;
    classDef fileNode fill:#E65100,stroke:#BF360C,color:#fff,stroke-width:2px;
    classDef colNode fill:#2E7D32,stroke:#1B5E20,color:#fff,stroke-width:2px;

    subgraph Input [Input Symbols]
        direction TB
        I1("#96;AAPL"):::dataNode
        I2("#96;GOOG"):::dataNode
        I3("#96;AAPL"):::dataNode
    end

    subgraph SymMap [Sym File]
        direction TB
        Sym("<div style='text-align: left'>0: #96;AAPL<br/>1: #96;GOOG</div>"):::fileNode
    end

    subgraph Result [Enumerated Column]
        direction TB
        Out("<div style='text-align: center'>0<br/>1<br/>0</div>"):::colNode
    end

    %% Connections
    I1 -- "Map" ---> Sym
    I2 -- "Map" ---> Sym
    I3 -- "Reuse" ---> Sym
    Sym -- " Indices " ----> Out

    linkStyle default stroke:#666,stroke-width:2px,fill:none;
```

_<center>Figure 1: Symbol enumeration</center>_

[`.Q.en`](../ref/dotq.md#en-enumerate-varchar-cols) is what performs this, and [`dsave`](../ref/dsave.md) and [`.Q.dpft`](../ref/dotq.md#dpft-save-table) call it for you. See [enumerations](../basics/enumerations.md) for the language mechanics.

## The sample database

The examples use a database generated with [Datagen](https://github.com/KxSystems/datagen/blob/main/docs/references/capmkts.md#q-41-compatibility) — a partitioned `trade` table and a splayed `daily` table, sharing one sym file at the root:

```q
q)\l core.q
q).capmkts.buildPersistedDB["hdb"; ([tbls:`trade`daily; start:2026.04.06; end:2026.04.07])]
```

## Inspect the enumeration

Loading the database makes the sym file a variable, `sym`, in the root namespace:

```q
q)\l hdb
q)count sym
69
q)6#sym
`AAPL`AGEN`AIG`AMD`AMTM`AMZN
```

The column on disk has type `20h` — an enumeration, not a symbol vector:

```q
q)type get `:./2026.04.06/trade/sym
20h
```

Cast it to an integer to see what is actually stored. Sampling scattered positions shows each symbol beside its index in `sym`:

```q
q)c:get `:./2026.04.06/trade/sym
q)idx:0 8000 16000 24000 32000 40000
q)([] position:idx; sym:c idx; index:`int$c idx)
position sym  index
-------------------
0        AAPL 0
8000     BAC  8
16000    DERM 16
24000    INTC 24
32000    NVDA 32
40000    SOFI 40
```

??? info "What a lost sym file looks like"

    Deleting the `sym` variable simulates a missing or corrupted file. The column still reads — but as bare indices, with no way to recover what they meant:

    ```q
    q)delete sym from `.
    `.
    q)6#get `:./2026.04.06/trade/sym
    `sym!0 0 0 0 0 0
    ```

    Do this only to understand the dependency. In production the sym file is the one file you cannot afford to lose.

!!! warning "Back up the sym file"

    The sym file is the only link between your data and its meaning. If it is deleted or corrupted, every integer in every symbol column becomes unreadable and the dataset is effectively destroyed. Back it up, and back it up together with the data it describes.

## Migrate tables between databases

Two databases built independently have **different** sym files: `AAPL` might be index 0 in one and index 37 in the other. Copying a column file from one to the other therefore silently changes what the data means — the same failure mode as [reordering a foreign key's parent](relationships/foreign-keys.md#referential-integrity).

The safe route is to **de-enumerate** to symbols and **re-enumerate** against the destination. Interprocess communication ([IPC](../learn/io_and_communication/overview.md)) does the first half for free: q converts enumerations to symbols when it sends them.

Start the source database as a server:

```bash
q hdb -p 5401
```

Then from another process, query it and observe that the enumeration doesn't survive the wire — `20h` on the server, `11h` on arrival:

```q
q)h:hopen `::5401
q)h "type get `:./2026.04.06/trade/sym"
20h
q)t:h "select from daily"
q)type t`sym
11h
q)3#t`sym
`AAPL`AGEN`AIG
```

Because the table holds plain symbols, `.Q.en` maps them onto the destination's own sym file, creating it if needed:

```q
q)`:dst/daily/ set .Q.en[`:dst] t
`:dst/daily/
q)6#get `:dst/sym
`AAPL`AGEN`AIG`AMD`AMTM`AMZN
```

The same applies to writing into a partition of the destination — enumerate against the destination root, never the source's.

## Enumerate against a named domain

`.Q.en` always uses the name `sym`. Where you want a different domain name, [`.Q.ens`](../ref/dotq.md#ens-enumerate-against-domain) takes it as a third argument and does the rest — no manual `distinct` or cast required:

```q
q)`:hdb_manual/trade/ set .Q.ens[`:hdb_manual; ([] sym:`AAPL`GOOG`MSFT`AAPL; price:4?100.0); `manualSym]
`:hdb_manual/trade/
```

The domain file is written at the database root under the name you gave:

```q
q)key `:hdb_manual
`s#`manualSym`trade
q)get `:hdb_manual/manualSym
`AAPL`GOOG`MSFT
```

This is the tidy route to [table-level sym files](#table-level-sym-files), since each table can enumerate against a domain of its own.

### Keep each column on one domain

Different tables, and different columns, can use different sym files. A single column cannot. q compares and joins enumerations over different domains by symbol, but it keeps them as different values, so if the partitions of a table enumerate the same column against different domains, queries return a mixed list and grouping splits each symbol in two:

```q
q)s1:`a`b`c; s2:`c`b`a
q)`:db/2026.01.01/pt/ set ([] k:`s1$`a`b`c; v:1 2 3)
`:db/2026.01.01/pt/
q)`:db/2026.01.02/pt/ set ([] k:`s2$`a`b`c; v:4 5 6)
`:db/2026.01.02/pt/
q)`:db/s1 set s1; `:db/s2 set s2;
q)\l db
q)select count i by k from pt
k     | x
------| -
`s1$`a| 1
`s1$`b| 1
`s1$`c| 1
`s2$`a| 1
`s2$`b| 1
`s2$`c| 1
```

Pick the domain of a column once, and pass the same one to `.Q.ens` for every partition. See [several domains](../basics/enumerations.md#several-domains) for how q treats enumerations over different domains.

## Compact a sym file

A sym file only ever grows. Symbols enter it and are never removed, so over time it accumulates entries nothing references any more — delisted instruments, retired venue codes, columns that have since been dropped.

The sample database is freshly built, so every symbol in it is still in use. To see the effect, simulate a table that was written and later dropped: enumerate it against the database, then delete its directory. Its symbols stay behind in the sym file:

```q
q)\l hdb
q)count sym
69
q)`:retired/ set .Q.en[`:.] ([] sym:`$"OLD",/:string til 50; v:til 50)
`:retired/
q)system "rm -r retired"
q)count sym
119
```

Every symbol still referenced lives in one of the database's five enumerated columns: `ex` and `sym` of `trade` in each partition, plus `sym` of the root-level `daily`. Collecting the symbols they use shows that 50 entries are now dead weight:

```q
q)files:`:2026.04.06/trade/ex`:2026.04.06/trade/sym`:2026.04.07/trade/ex`:2026.04.07/trade/sym`:daily/sym
q)used:distinct raze {value distinct get x} each files
q)count used
69
q)count sym except used
50
```

**Compaction** rewrites the sym file with only the symbols still in use, and rewrites every enumerated column to match the new indexes. It reads and writes every symbol column in the database, so treat it as scheduled maintenance rather than something to run casually.

The algorithm is:

1. **Back up** the current sym file, by renaming it — say to `zym`.
2. **Reset** the sym file: create a new, empty `sym`.
3. **Find** every enumerated column file in the database.
4. **Re-enumerate** each one: read it against the _old_ domain, write it against the _new_ one.

!!! danger "Step 3 is where compaction goes wrong"

    Every enumerated column must be re-enumerated. A column that is missed keeps indexes into the **old** domain while the file it reads has been replaced — so it silently returns the wrong symbols, with no error at all.

    Scanning only the partition directories is the mistake, because it misses **splayed tables in the database root**. In the sample database that is `daily`: compacting the partitions alone leaves `daily`'s first row reading `S` where it used to read `AAPL`.

    The script below scans partitions *and* root-level splayed tables. If your database holds enumerated data anywhere else, extend `symCols` to find it, and verify before you trust the result.

### The compaction script

The paths are normalized with `getFSym`, the [filter function](../basics/pattern.md#filter-function) that accepts a database root as a string, a symbol, or a file symbol and hands the body a file symbol either way. Declaring it as the parameter pattern `hdb:getFSym` lets callers choose the form, so the body never has to check:

```q
/ normalize a string, symbol or file symbol to a file symbol
getFSym: {hsym $[10h ~ type x; `$; ] x}

/ @desc Locate every enumerated column file in the database: the columns of
/       every table in every partition, plus those of any splayed table in the
/       database root. Missing one would corrupt it, so the scan covers both.
/ @return {symbol[]} file handles of the column files whose type is 20h
symCols: {[]
  entries: string key `:.;
  isTable: {`.d in key hsym `$x};
  parts: entries where entries like "????.??.??";
  ptabs: raze {p:x; p,/:"/",/:string key hsym `$p} each parts;
  roots: entries where isTable each entries;
  files: raze {t:hsym `$x; t .Q.dd/:key[t] except `.d} each ptabs,roots;
  files where 20h=type each get each files}

/ @desc Compact a database's sym file: rewrite it holding only the symbols still
/       referenced, and re-enumerate every symbol column against the new domain.
/       The old domain is kept as zym, so the change can be reversed.
/ @param hdb {string|symbol|hsym} database root
/ @return {::}
compactSym: {[hdb: getFSym]
  cwd: system"cd";
  system"cd ", 1_string hdb;
  files: symCols[];
  -1 "found ", string[count files]," enumerated column file(s)";
  system "mv sym zym";
  `:sym set `symbol$();
  {[f: `s]
    `sym set get `:zym;
    s:get f; a:attr s; s:value s;
    `sym set get `:sym;
    f set a#.Q.en [`:.; ([]s:s)]`s;
    -1 "re-enumerated ",string f;
   } each files;
  system "cd ", cwd;
  -1 "compaction complete"; }
```

??? example "What a missed column looks like"

    Narrowing `symCols` to the partitions reproduces the mistake. From a fresh session, on a throwaway copy of the database:

    ```q
    q)system "cp -r hdb hdb_bad"
    q)\l compact.q
    q)allCols:symCols
    q)symCols:{c where not (c:allCols[]) like ":daily/*"}
    q)compactSym "hdb_bad"
    found 4 enumerated column file(s)
    re-enumerated :2026.04.06/trade/ex
    re-enumerated :2026.04.06/trade/sym
    re-enumerated :2026.04.07/trade/ex
    re-enumerated :2026.04.07/trade/sym
    compaction complete
    ```

    `trade` still reads correctly, but `daily/sym` was skipped. Its indexes point into the old domain and are now read against the new one, which lists the exchange codes first:

    ```q
    q)\l hdb_bad
    q)3#select sym, close from daily
    sym close
    ----------
    S   276.11
    C   4.28
    X   84.53
    ```

Run it against a **copy** first. Any of the three path forms works:

```q
q)\l compact.q
q)compactSym "hdb"
found 5 enumerated column file(s)
re-enumerated :2026.04.06/trade/ex
re-enumerated :2026.04.06/trade/sym
re-enumerated :2026.04.07/trade/ex
re-enumerated :2026.04.07/trade/sym
re-enumerated :daily/sym
compaction complete
```

Note that it found five files: both enumerated columns of `trade` in each partition — `sym` and `ex` — plus `daily/sym` in the root. Missing any of them corrupts that column.

### Verify the result

Confirm that the sym file has shrunk and that every table reads exactly as it did before:

```q
q)\l hdb
q)count sym
69
q)3#select sym, price from trade where date=2026.04.06
sym  price
-----------
AAPL 255.42
AAPL 255.55
AAPL 255.7
q)3#select sym, close from daily
sym  close
-----------
AAPL 276.11
AGEN 4.28
AIG  84.53
```

The backup `zym` is still there. Keep it until you are satisfied, then remove it — while it remains, you can restore the original state by renaming it back.

## Keep sym files healthy

### Avoid sym bloat

**Sym bloat** is a sym file grown to millions of entries, most of them rarely or never referenced. It costs on three fronts: enumerating a new batch means checking it against a larger domain, the file is [read onto the heap every time the database is loaded](loading-db.md#objects-in-the-database-root) rather than being memory-mapped, so every process pays for it in resident memory, and queries slow down.

The query cost is the least obvious. A query that filters a parted (`p#`) symbol column, the usual layout of the `sym` column of a partitioned table, looks up each symbol it filters by in the sym file, once for every partition. With a bloated sym file such a query can be an order of magnitude slower, and a filter on a list of symbols even more. Applying the unique attribute to the loaded sym file, with ``sym:`u#sym``, makes the lookup fast again, at the cost of building it in every process after every load.

Two habits prevent bloat:

- **Do not enumerate high-cardinality data.** A column of order IDs or request GUIDs has no repetition to exploit, so enumeration buys nothing and the domain grows without limit. Use strings or [GUIDs](../basics/datatypes.md#guid) instead.
- **Give tables their own sym files** where they don't need to share, as described in [table-level sym files](#table-level-sym-files).

### Never compress a sym file

You _can_ compress a sym file, and the database still loads and queries. But the domain can then no longer be **extended** (unless it is also [encrypted](dare.md)), so the next `.Q.en` that meets a new symbol fails:

```q
q).Q.en[`:.; ([] sym:enlist`BRANDNEW; v: 1)]
'no append to zipped enums: ./sym
```

That breaks the next write-down. When [compressing a database](file-compression.md#compress-an-existing-database), exclude the sym file.

## Table-level sym files

A database doesn't need one sym file for everything. Each table, or each group of tables, can enumerate against a sym file of its own, named after the table, such as `sym_trade`. Write it with [`.Q.ens`](#enumerate-against-a-named-domain) or [`.Q.dpfts`](../ref/dotq.md#dpfts-save-table-with-symtable) instead of `.Q.en` and `.Q.dpft`, which always use `sym`.

### Advantages

- **Bloat stays local.** A sym file still only grows, but a column of high-cardinality data now bloats only the sym file of its own table, and each sym file can be compacted on its own.
- **Queries are often faster.** The sym file of one table is smaller than one shared by all of them, so the lookup described in [avoid sym bloat](#avoid-sym-bloat) is cheaper.
- **Damage stays local.** One shared sym file is a single point of failure: corrupt it and every table in the database becomes unreadable. With a sym file per table, the damage is limited to that table.
- **Less contention, easier moves.** Processes that write different tables no longer extend the same file, and a table can move to another database with its own sym file.

### Disadvantages

- **Some joins are slower.** Enumerations over different domains compare and join by symbol, which gives the right answer, but a join on a symbol key, such as [`lj`](../ref/lj.md), is slower when the two tables use different sym files.
- **Behavior differs across domains.** [Match, join and grouping](../basics/enumerations.md#several-domains) treat enumerations over different domains as different values.
- **More files.** A symbol used by two tables is stored in both sym files, and there are more files to load and back up.
- **Every writer must use the right sym file.** A writer that still calls `.Q.en` enumerates new partitions against `sym`, and the table ends up with [a column on two domains](#keep-each-column-on-one-domain).

### Recommendation

Give tables that are often joined on a symbol column, such as `trade` and `quote`, one sym file between them. For the other tables, prefer a sym file per table. Which tables are joined changes over time, and a shared sym file is harder to undo than a slower join: once the shared file has bloated, splitting it means rewriting every column that uses it.

To move an existing table to a sym file of its own, re-enumerate its columns in every partition, as described in [switching the domain of a column](atomicity.md#switching-the-domain-of-a-column).

## Next steps

- See where the sym file sits and what it costs at load time in [objects in the database root](loading-db.md#objects-in-the-database-root).
- Read how enumerated columns are written in [splayed tables](splayed-tables.md#enumerating-symbol-columns).
- Exclude the sym file when [compressing a database](file-compression.md#compress-an-existing-database).
- Apply other schema changes across partitions with [database maintenance](maintenance.md).
