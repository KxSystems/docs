---
title: A brief introduction to q and kdb+ | Learn | kdb+ and q documentation
description: kdb+ is a database for streaming, real-time, and historical data. q is the general-purpose programming language upon which kdb+ is built. It offers high-performance, in-database analytic capabilities with SQL-like query syntax.
author: KX Systems, Inc., a subsidiary of KX Software Limited
date: December 2026
keywords: introduction, kdb+, q, tutorial
---

# A brief introduction to q and kdb+

_Welcome! This page introduces the basics of q and kdb+. Through practical examples, you'll learn how to create data, run queries, and understand the **core principles** of q's concise syntax and high-performance design. No prior knowledge is required. You'll pick up the essentials as you work through the exercises._

kdb+ is a database built on top of **q**. The q language is a concise, expressive, dynamically typed, interpreted programming language with a built-in database engine optimized for streaming, real-time, and historical data. By bringing the application logic and data together, kdb+ eliminates the overhead associated with complex multi-layer architectures.

!!! note "If you don't have kdb+ installed yet, follow the [install guide](install.md)."

## Start q

In your terminal, enter `q` to start an [interactive session](basics/use-the-q-terminal.md). When the `q)` prompt appears, the interpreter is ready.

```bash
q
KDB+ 4.1 2026.10.23 Copyright (C) 1993-2026 Kx Systems
...

q)
```

!!! note
    The code examples below are cumulative. Each section assumes the variables and state defined in all preceding sections are still in your active q session.

## Standard constructs

Like most languages, q allows you to create [atoms](basics/data_structures/atoms.md) (single values), [lists](basics/data_structures/lists.md), and [dictionaries](basics/data_structures/dictionaries.md), and assign them to variables (using the colon `:`). Below are some common q commands:

```q
q)n:8       / Assign an integer
q)n
8
q)show PI: 3.14
3.14

q)b:0b      / A boolean (0b for false, 1b for true)
/ Create a list 0-4 and reverse it
q)show l:reverse til 5
4 3 2 1 0

q)(8; 3.14; ("Alice"; "Bob"; "Mike")) / A nested list
8
3.14
("Alice";"Bob";"Mike")
/ Assign several variables at once
q)(n; friends; (ONE; ; THREE)): (8; ("Alice"; "Bob"; "Mike"); 1 2 3) / pattern matching

q)show contacts:([Alice: "555-0101"; Bob: "555-0723"; Mike: "555-6666"])
Alice| "555-0101"
Bob  | "555-0723"
Mike | "555-6666"
```

The equals sign `=` is a comparison, not assignment:

```q
q)n=8
1b
```

Each type has its own [null](../ref/null.md), such as `0N` (long), `0n` (float) and `` ` `` (symbol), and numeric types have infinities such as `0W` and `0w`. Aggregations skip nulls:

```q
q)avg 1 0N 3
2f
q)1%0
0w
```

[`.Q.ty`](../ref/dotq.md#ty-type) returns the type of a value as a character: uppercase for an atom, lowercase for a list. These are the same characters that `0:` uses to [read CSV files](#reading-csv-files):

```q
q).Q.ty 42
"J"
q).Q.ty 1 2 3
"j"
q).Q.ty `Alice`Bob
"s"
```

You can define functions, use execution controls (like if-then-else), and call built-in operators and functions.

```q
q)callRandomFriend:{f: rand key contacts; "Calling ", string[f], " at ", contacts f}
q)callRandomFriend[]
"Calling Bob at 555-0723"
q)area:{[r] PI*r*r}
q)$[n<14; "I'm a child!"; "I'm an adult!"] / if-then-else
"I'm a child!"
```

When an error occurs inside a function, q prints a terse error message and [suspends the function](basics/debug.md). The extra `)` in the prompt shows the suspended state, in which you can inspect the function's variables. `\` leaves it:

```q
q)area `five
'type
  [1]  area:{[r] PI*r*r}
                     ^
q))r
`five
q))\
q)
```

Use `exit 0`, `\\`, or **Ctrl+D** (that is, end of file) to exit a q session.

You can put your q commands into a text file and [run it](basics/use-scripts.md):

```bash
q myscript.q
```

or load it into your q session:

```q
q)\l myscript.q
```

Pass your own [command-line parameters](../ref/dotq.md#opt-command-parameters) after the script name, and read them with `.Q.opt .z.x`. The values arrive as strings. Single-letter options such as `-p` are reserved for q:

```bash
q myscript.q -rows 5 -name Bob
```

```q
q).Q.opt .z.x
rows| ,"5"
name| "Bob"
```

## The beauty of q

The following sections highlight what makes q distinctive.

### Minimalist syntax (no noise)

q descends from APL (A Programming Language), a language rooted in mathematical notation. In q, lists, dictionaries, and functions are all _mappings_ — a unified concept that means the same square-bracket notation works for all three.

```q
q)l[2]              / Indexing a list
2
q)contacts[`Alice]  / Looking up a dictionary by a key
"555-0101"
q)area[5]           / Applying a function
78.5
```

This is polymorphism at its most fundamental level. Operators are polymorphic too. Arithmetic works on dictionaries value by value, and adding two dictionaries matches their keys:

```q
q)prices:([apple:1.2; pear:0.8; kiwi:2.5])
q)prices*1.1
apple| 1.32
pear | 0.88
kiwi | 2.75
q)prices+([apple:0.1; plum:3.0])
apple| 1.3
pear | 0.8
kiwi | 2.5
plum | 3
```

To further reduce noise, q allows you to [omit brackets](basics/work-with-functions.md#implicit-arguments) and use whitespace to separate list items.

```q
q)l 2    / Equivalent to l[2]
2
q)4 1 7  / A list of integers (no commas or parentheses needed)
4 1 7
```

It is common in mathematics to use function parameters `x`, `y`, or `z`. You can omit parameter declaration and q understands that you mean `x`, `y`, and `z` **in that order**:

```q
q)manhattan:{sum abs x-y}
q)manhattan[1 2 3; 3 2 1]
4
```

Reducing boilerplate code is a basic principle in q.

### Right-to-left evaluation

Unlike most languages, q has **no operator precedence**. q evaluates expressions strictly from **right to left**.

```q
q)2*1+3 / 1+3 is 4, then 2*4
8
q)3+2>1 / True is converted to 1
4
```

You can use parentheses to override this order, but to keep the code clean, q developers often rearrange the expression:

```q
q)3+2*1     / Instead of (2*1)+3
5
q)1<3+2     / Instead of (3+2)>1
1b
```

This encourages **linear thinking**: you chain operations together, much like a Linux pipe, except that data is processed from right to left.

### Vector operations

q is a **vector programming language**. Most operators work on entire lists automatically without the need for explicit `for` loops.

```q
q)show l:reverse til 5
4 3 2 1 0
q)2*l     / Scalar multiplication across a list
8 6 4 2 0
q)l 3 0   / Indexing by a list
1 4
/ Adding two lists element-wise, recursively
q)(1; 2; 3 4) + (10; 20; 30 40)
11
22
33 44
```

### Functional programming

The q language also treats functions as first-class citizens. You can pass and return functions like any other data type.

```q
q)manhattan:{sum abs x-y}
q)euclidean:{sqrt sum (x-y)*x-y}

q)logDistance:{[x;y;distance] "The distance is: ", string distance[x;y]}
q)logDistance[1 2 3; 4 2 -1; euclidean]
"The distance is: 5"
```

q's higher-order operators, called [iterators](../ref/iterators.md), make complex data manipulation concise.

```q
q)count each (1 2; 5 4 3; til 20)   / Apply 'count' to each sub-list
2 3 20
q)add: {x+y}
q)/ Cumulative sum, `(+) scan 1 2 3` also works:
q)add scan 1 2 3            / or use `sums 1 2 3`
1 3 6
```

### Interned strings: symbols

[Symbols](basics/data_structures/atoms.md#text-data-characters-strings-and-symbols) are atomic entities preceded by a backtick (for example, `` `AAPL ``). Internally, q stores each distinct symbol once in a lookup table and holds only a reference to it (a process called _interning_). This makes comparing two symbols — like checking if a ticker in a billion-row table matches `` `AAPL `` — fast, because the computer compares two references rather than checking every letter in a word.

```q
q)friends:`Alice`Bob`Mike   / List of symbols
q)friends?`Mike             / Find: the index of Mike
2
```

!!! note
    Symbols work best for low-cardinality data (tickers, exchange codes, and status flags). For high-cardinality data with values that rarely repeat, use [strings](../basics/datatypes.md#strings) instead. Each unique symbol is permanently added to the intern table for the lifetime of the q process.

### Extreme terseness

q's brevity comes at a price. q developers value minimal keystrokes, which does lead to heavy _overloading_ of symbols. For example, the `?` symbol can perform 10 different operations depending on the number and type of its arguments. In the previous section, you saw it used as [Find](../ref/find.md) to look up an index; the following examples show three other usages (called [roll, deal, and permute](../ref/deal.md)) related to random number generation:

```q
q)rand 10
9

q)4?10          / Four random integers
4 5 4 2
q)show l:-4?10  / Four random integers without duplicates
6 0 8 5

q)0N?l          / Permutation
8 6 0 5
```

## Tables

q treats [tables](basics/data_structures/tables.md) as first-class citizens, which means they are a primary data type just like integers or lists. You can think of a table from two different perspectives:

1. **A list of rows**, where all rows are dictionaries of the same keys.
1. **A list of columns**, where each column is a named list with values of the same length.

While you can interact with a table as a list of rows, q stores them internally as a **list of columns**. This columnar layout is why q performs well in data analysis.

### Creating tables

In q, a dictionary is a mapping formed by two equal-length lists. A list of dictionaries forms a table when all dictionaries share the same keys:

```q
q)(([name: `Alice; phone: "555-0101"; age: 23]); ([name: `Bob; phone: "555-0723"; age: 32]); ([name: `Mike; phone: "555-6666"; age: 22]))
name  phone      age
--------------------
Alice "555-0101" 23
Bob   "555-0723" 32
Mike  "555-6666" 22
```

You can create a table by defining its columns directly using the `([] ...)` syntax:

```q
q)show t:([] name: `Alice`Bob`Mike; phone: ("555-0101"; "555-0723"; "555-6666"); age: 23 32 22)
name  phone      age
--------------------
Alice "555-0101" 23
Bob   "555-0723" 32
Mike  "555-6666" 22
```

Because tables are integrated into the language, you can manipulate them with standard list and dictionary syntax:

```q
q)t 1           / Get the second row
name | `Bob
phone| "555-0723"
age  | 32

q)avg t`age     / Get the average of the age column
25.66667
```

Tables can be keyed by one or more columns. A [keyed table](basics/data_structures/keyed-tables.md) is a dictionary mapping key records to value records. You can look up rows by key values:

```q
q)kt: `name xkey t
q)kt `Bob
phone| "555-0723"
age  | 32
```

### Reading CSV files

To load a CSV file, use [`0:`](../ref/file-text.md) with a type string, one character per column, and a delimiter. Here `"S*J"` reads the first column as a symbol, the second as a string and the third as a long. `enlist ","` tells q that the first line holds the column names:

```q
q)show ("S*J"; enlist ",") 0: `:people.csv
name  phone      age
--------------------
Alice "555-0101" 23
Bob   "555-0723" 32
Mike  "555-6666" 22
```

Writing the type string by hand is fine for a file you know. For files you don't, use [`csvutil.q`](https://github.com/KxSystems/kdb/blob/master/utils/csvutil.q). It infers the column types from the file's content: `.csv.info` shows the type it picked for each column and the rules that caught it, and `.csv.read` loads the file:

```q
q)\l csvutil.q
q)select c, t, rules from .csv.info `:people.csv
c     t rules
-----------------
name  * ,280
phone * 40 220 280
age   H 40 60 70 80
q).csv.read `:people.csv
name    phone      age
----------------------
"Alice" "555-0101" 23
"Bob"   "555-0723" 32
"Mike"  "555-6666" 22
```

## q-sql

Alongside its functional programming model, q includes a built-in query language called q-sql. It looks similar to SQL but is more expressive and follows q's right-to-left evaluation rules.

The following examples use synthetic capital markets data generated by [`core.q`](https://github.com/KxSystems/datagen/blob/main/capmkts/core.q) of the [datagen](https://github.com/KxSystems/datagen) library. Download it and load it into your session:

```q
q)\l core.q
q)(trade; quote; ; master; exnames): .capmkts.getInMemoryTables[]
q)trade
sym  time                 price  size stop cond ex
--------------------------------------------------
AMD  0D09:30:00.168798738 165.58 43   0    N    Z
CUZ  0D09:30:00.716161893 29.06  18   0    L    I
AMTM 0D09:30:02.001530017 24.99  77   0    E    V
TZOO 0D09:30:02.254410524 9.88   63   0    F    S
BSBK 0D09:30:03.105385778 9.11   28   0         X
DOW  0D09:30:03.593301454 23.1   83   0    H    Z
..
q)count quote / number of rows
25446
```

!!! note
    For brevity, this document displays only a limited number of rows. You can set the console size by using [`\c`](../basics/syscmds.md#c-console-size).

In q-sql, you don't need `SELECT *`. If you don't specify columns, q assumes you want all of them.

```q
q)select from trade where size > 90
sym  time                 price  size stop cond ex
--------------------------------------------------
XBIT 0D09:30:04.772153451 2.64   91   0    N    Q
GOGO 0D09:30:31.349112463 8.49   97   0    B    M
CAMP 0D09:30:59.999553827 2.91   98   0    4    X
XPEV 0D09:31:54.732330096 24.25  97   0    R    B
AGEN 0D09:31:59.113079784 4      95   0         A
PRU  0D09:32:22.783722098 103.09 99   0    8    W
SBUX 0D09:33:02.110714879 84.51  94   0    7    T
SBUX 0D09:33:27.096185462 84.54  91   0    O    J
..
```

q-sql is most effective when you combine it with q's vector capabilities. For example, you can calculate total volume by exchange:

```q
q)select sum size by ex from trade
ex| size
--| -----
A | 7398
B | 5977
C | 5853
D | 3931
I | 10746
J | 6456
..
```

Because q handles dictionaries and vectors natively, you can perform joins inline without complex syntax. In this example, the `exnames` dictionary maps exchange IDs to their full names directly:

```q
q)exnames `A`B  / Indexing a dictionary by a list
"NYSE American"
"NASDAQ OMX BX"
q)select sum size by exnames ex from trade
ex                              | size
--------------------------------| -----
"Cboe BYX Exchange"             | 4817
"Cboe BZX Exchange"             | 15442
"Cboe EDGA Exchange"            | 6456
"Cboe EDGX Exchange"            | 4904
"Chicago Broad Options Exchange"| 6658
"Chicago Stock Exchange"        | 10284
"Consolidated Tape System"      | 6052
..
```

This demonstrates q's zero-noise principle. In SQL, this would require a formal JOIN statement; in q, it is a simple dictionary lookup applied across a vector.

In practice, business logic can be highly complex. q-sql lets you leverage the full expressiveness of q to implement sophisticated analyses concisely. The following statement creates a new column, `pricegroup`, that assigns price-group identifiers within each symbol. Consecutive rows with the same price belong to the same price group.

```q
q)update pricegroup: sums differ price by sym from select from trade where sym in `SNAP`SOFI
sym  time                 price size stop cond ex pricegroup
------------------------------------------------------------
SNAP 0D09:31:07.770054744 7.71  23   0    M    Z  1
SOFI 0D09:31:18.100497392 26.13 29   0    X    I  1
SNAP 0D09:32:02.949276886 7.71  69   0    K    P  1
SOFI 0D09:35:14.701357902 26.12 87   0    E    M  2
SNAP 0D09:35:55.824278992 7.74  98   0    T    Z  2
SNAP 0D09:40:33.600945751 7.75  91   0    5    A  3
..
```

??? note "Price group query explanation"
    [`differ`](../ref/differ.md) returns a boolean list flagging each position where the value changes from its predecessor (the first item has no predecessor, so it is always flagged):

    ```q
    q)differ 9 9 9.01 9.01 9 9.02
    101011b
    ```

    [`sums`](../ref/sum.md#sums) accumulates these flags — booleans are treated as 0/1 in arithmetic operations — yielding a running group counter that increments at each transition:

    ```q
    q)sums differ 9 9 9.01 9.01 9 9.02
    1 1 2 2 3 4i
    ```

    The `update ... by sym` clause ensures each symbol is grouped and processed independently.

The expressiveness of q-sql makes complex calculations both readable and manageable.

### Time-series support

q was built for time-series data. It treats [temporal types](basics/data_structures/atoms.md#temporal-values) (times, dates, timestamps, and timespans) natively. You can cast data types on the fly, or use dot notation. For instance, using `` `time.minute `` to group data by the minute and using [`within`](../ref/within.md) to restrict to a time interval:

```q
/ Average mid-price for TSLA between 1 PM and 2 PM, grouped by minute
q)select avgMid: avg (bid + ask)%2 by time.minute from quote where sym=`TSLA, time within 13:00 14:00
minute| avgMid
------| --------
13:00 | 477.5025
13:01 | 477.5983
13:02 | 477.6717
13:04 | 477.7717
13:05 | 478.22
13:06 | 478.39
..
```

### Joins

q supports standard relational [joins](../basics/joins.md) like **left join** (`lj`) and **inner join** (`ij`) but is most famous for its specialized temporal joins.

To join metadata (like company descriptions) from `master` to `trade`, the following example uses `sym`, the key column of the `master` table. `master` carries several metadata columns, including an `ex` column (the listing exchange) that `lj` would overwrite on `trade`, so the query selects just the columns of interest:

```q
q)select sym, price, description, issueprice from trade lj master
sym  price  description                           issueprice
------------------------------------------------------------
AMD  165.58 "Advanced Micro Devices"              165.58
CUZ  29.06  "Cousins Properties Inc."             29.06
AMTM 24.99  "Amentum Holdings, Inc."              24.99
TZOO 9.88   "Travelzoo Common Stock"              9.88
BSBK 9.11   "Bogota Financial Corp. Common Stock" 9.11
..
```

You can run queries on the joined table:

```q
q)select open: first price, close: last price by description from trade lj master
description                          | open   close
-------------------------------------| -------------
"AT&T Inc."                          | 27.6   28.42
"Advanced Micro Devices"             | 165.58 171.86
"Agenus Inc."                        | 3.99   4.35
"Alphabet Inc. Class C Capital Stock"| 245.52 258.78
"Amazon.Com Inc"                     | 221.98 229.88
..
```

In financial data, trades and quotes rarely happen at the exact same time (q supports nanosecond precision). An _as-of join_ aligns two tables by finding the _prevailing_ value. For every trade, `aj` finds the most recent quote that occurred **at or before** that trade's time:

```q
/ Matches each trade with the symbol's quote valid at that moment
q)aj[`sym`time; trade; quote]
sym  time                 price  size stop cond ex bid    ask    bsize asize mode
---------------------------------------------------------------------------------
AMD  0D09:30:00.168798738 165.58 43   0    N    Z  164.81 166.38 58    21    X
CUZ  0D09:30:00.716161893 29.06  18   0    L    I  28.81  29.92  51    86    M
AMTM 0D09:30:02.001530017 24.99  77   0    E    S  24.56  25.62  46    30    6
TZOO 0D09:30:02.254410524 9.88   63   0    F    L  9.26   10.27  68    94    T
BSBK 0D09:30:03.105385778 9.11   28   0         Z  8.57   9.35   14    15    Z
..
```

A [window join](../ref/wj.md) is a broader form of the as-of join. Instead of taking just the last value, it looks at a _window of time_ around each record and performs an aggregation (like an average or max).

Example: calculate the volume-weighted average price (VWAP) for quotes in a window starting 1 minute before and ending 5 seconds after each trade:

```q
q)wj[-00:01 00:00:05+\:trade.time; `sym`time; trade; (quote; (wavg;`asize;`ask); (wavg;`bsize;`bid))]
sym  time                 price size stop cond ex ask      bid
-------------------------------------------------------------------
SOFI 0D09:30:01.180477706 214   36   0    K       66.43636 65.54799
AMZN 0D09:30:01.490170061 92.11 90   1    T    A  65.21634 51.99918
SNAP 0D09:30:02.534750053 9     74   0    T       57.21473 52.7337
SNAP 0D09:30:05.617603533 9     84   0    L       50.89472 52.93455
..
```

??? note "Each Left"
    `\:` is the [Each Left](../ref/maps.md#each-left-and-each-right) iterator. It applies the function to each element on the left, holding the right argument fixed. When the right argument is a list, the result is a nested list — one row per left element:

    ```q
    q)1 2 +\: 100 200 300
    101 201 301
    102 202 302
    ```

    Each Left's counterpart `/:` is Each Right. A handy mnemonic: the stroke in `\:` leans left, and the stroke in `/:` leans right.

### Foreign keys

You can link tables dynamically in a query using join operators, or define the relationship statically. In q, this static relationship is called a [_foreign key_](../database/relationships/foreign-keys.md), which functions similarly to foreign keys in traditional relational databases.

In the previous left join example, you linked the `trade` and `master` tables on the fly using the `sym` column. You can make this relationship permanent by [casting](../ref/cast.md) the `sym` column in the `trade` table to the `master` table (which is keyed on `sym`):

```q
q)update `master$sym from `trade
`trade
```

!!! note
    The backtick before the table name (`` `trade ``) indicates that the update happens in place, modifying the actual table rather than returning a new copy.

Once a foreign key is established, you no longer need to perform explicit joins to access information from the parent table. You can use dot notation to "reach through" the link.

In the query below, notice how you access `description` of the master table through `sym.description`:

<div class="code-compare" markdown>
<div markdown>

**q**

```q
q)select o: first price, c: last price by sym.description from trade
description                          | o      c
-------------------------------------| -------------
"AT&T Inc."                          | 27.6   28.42
"Advanced Micro Devices"             | 165.58 171.86
"Agenus Inc."                        | 3.99   4.35
"Alphabet Inc. Class C Capital Stock"| 245.52 258.78
"Amazon.Com Inc"                     | 221.98 229.88
..
```

</div>
<div markdown>

**SQL**

```sql
SELECT m.description, FIRST(t.price) AS o, LAST(t.price) AS c
FROM trade t JOIN master m ON t.sym = m.sym
GROUP BY m.description
```

</div>
</div>

Beyond **cleaner syntax**, foreign keys offer two major advantages. Queries are **faster** because the mapping between the two tables is resolved once, when the foreign key is created, instead of being recalculated on every join; and they have a **smaller memory footprint** because no intermediate joined table has to be materialized.

## Persistence

This tutorial has worked exclusively with in-memory objects so far. If you close your q session, these objects vanish. To keep your data, use the [set](basics/work_with_files/kdb-files.md#set-and-get) function to persist it to disk.

### Save objects to disk

q represents file paths as symbols prefixed with a colon (e.g. `` `:kdbdata ``). You can [save any q object](basics/work_with_files/kdb-files.md) — variables, dictionaries, or even functions — directly to a file.

```q
q)contacts:([Alice: "555-0101"; Bob: "555-0723"; Mike: "555-6666"])
q)`:kdbdata/contacts set contacts   / Save a dictionary
q)`:kdbdata/callRandomFriend set {f: rand key contacts; "Calling ", string[f], " at ", contacts f}
q)t: ([] name: `Alice`Bob`Mike; phone: ("555-0101"; "555-0723"; "555-6666"); age: 23 32 22)
q)`:kdbdata/t set t                 / Save a table
```

q saves these objects in a binary format. From a new q session, you can bring them back using `get`:

```q
q)get `:kdbdata/contacts
Alice| "555-0101"
Bob  | "555-0723"
Mike | "555-6666"
q)get `:kdbdata/t
name  phone      age
--------------------
Alice "555-0101" 23
Bob   "555-0723" 32
Mike  "555-6666" 22
```

If a directory contains multiple kdb+ files, you can [load the entire directory](../database/loading-db.md) at once using the `\l` command. This automatically assigns the file names as variable names in your session:

```q
q)\l kdbdata    / Load everything in the 'kdbdata' folder
q)contacts      / 'contacts' is now available in the workspace
Alice| "555-0101"
Bob  | "555-0723"
Mike | "555-6666"
q)callRandomFriend[]
"Calling Alice at 555-0101"
q)t
name  phone      age
--------------------
Alice "555-0101" 23
Bob   "555-0723" 32
Mike  "555-6666" 22
```

### Scaling up: splaying and partitioning

While the approach above is fine for small objects, it has an important limitation: it copies the entire file into your RAM (with the exception of homogeneous list files). For analysts working with gigabytes or terabytes of data, this isn't feasible.

For better performance, you [_splay_](../database/splayed-tables.md) a table — meaning q saves each column as its own individual file. This allows q to perform columnar I/O: if you only want to calculate the average price, q only reads the price file and ignores size, time, and ex.

To handle massive datasets, you divide tables into [_partitions_](../database/partition.md), typically by `date`.

This example uses `.capmkts.buildPersistedDB` from `core.q` to build a multi-day, partitioned database on disk. It generates market data for business days only, so choose a range of trading days:

```q
q).capmkts.buildPersistedDB["/tmp/kdbdb"; ([tradesPerDay: 10000; start: 2026.02.02; end: 2026.02.03])]
```

The file system shows a hierarchical structure:

```treeview
$ tree /tmp/kdbdb
/tmp/kdbdb
├── 2026.02.02
│   ├── nbbo
│   │   ├── asize
│   │   ├── ask
│   │   ├── bid
│   │   ├── bsize
│   │   ├── sym
│   │   └── time
│   ├── quote
│   │   ├── asize
│   │   ├── ask
│   │   ├── bid
│   │   ├── bsize
│   │   ├── ex
│   │   ├── mode
│   │   ├── sym
│   │   └── time
│   └── trade
│       ├── cond
│       ├── ex
│       ├── price
│       ├── size
│       ├── stop
│       ├── sym
│       └── time
├── 2026.02.03
│   ├── nbbo
│   │   ├── asize
│   │   ├── ask
│   │   ├── bid
│   │   ├── bsize
│   │   ├── sym
│   │   └── time
│   ├── quote
│   │   ├── asize
│   │   ├── ask
│   │   ├── bid
│   │   ├── bsize
│   │   ├── ex
│   │   ├── mode
│   │   ├── sym
│   │   └── time
│   └── trade
│       ├── cond
│       ├── ex
│       ├── price
│       ├── size
│       ├── stop
│       ├── sym
│       └── time
├── daily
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
└── sym

10 directories, 53 files
```

When you load a partitioned database with `\l`, kdb+ does not _load_ the data — instead, it [memory-maps](../database/loading-db.md#what-l-maps) it.

??? note "Memory mapping"
    [Memory mapping](https://en.wikipedia.org/wiki/Memory-mapped_file) is a technique that maps on-disk files directly into a process's address space, bypassing the usual copy from disk into process memory buffers. This eliminates copying overhead and lets the OS manage data access efficiently through its virtual memory subsystem. For a deeper dive, see the [KX blog on memory mapping](https://kx.com/blog/memory-mapping-in-kdb/), or [memory mapping and the heap](basics/work_with_files/kdb-files.md#memory-mapping-and-the-heap) for how it differs from data on the heap.

```q
q)\l /tmp/kdbdb
```

You can run q-sql queries on the mapped database. kdb+ reads only the data your query needs.

```q
q)select sum size by 0D00:10 xbar time from trade where date=last date
time                | size
--------------------| -------
0D09:30:00.000000000| 1936273
0D09:40:00.000000000| 1066173
0D09:50:00.000000000| 896620
0D10:00:00.000000000| 802629
0D10:10:00.000000000| 737780
0D10:20:00.000000000| 712917
..
```

In the above query:

- q only looks inside the 2026.02.03 folder (ignoring all other days)
- q only reads the `size` and `time` files (ignoring `price`, `ex`, etc.)

This technique lets you analyze datasets much larger than your physical memory. For example, you can query a 10 TB database on a laptop with 16 GB of RAM if you aggregate the data or request only a subset of columns or dates at a time.

### Open formats

kdb+ is not limited to its native, highly optimized binary format. The **[KX Fusion](../interfaces/index.md) libraries** provide connectors to open and industry-standard formats, including Apache Arrow and Parquet (through [arrowkdb](https://github.com/KxSystems/arrowkdb)), Avro, and HDF5, among others.

## Performance

kdb+ isn't just a database; it is fundamentally a _vector processing engine_. Its performance comes from its ability to treat data as contiguous blocks of memory, allowing it to leverage modern CPU features and massive parallelization.

### Hardware acceleration (single instruction, multiple data)

At its core, q is optimized for SIMD. This allows the CPU to perform the same operation (like addition or multiplication) on multiple data points with a single instruction. When you add two columns in q, you aren't just looping; you are engaging the hardware's vector lanes.

### Parallel processing

kdb+ can distribute workloads across multiple CPU cores. By starting your q process with the `-s` flag, you enable secondary threads:

```bash
q /tmp/kdbdb -s 4     # Enable 4 secondary threads for parallel execution
```

When you run an aggregation like `sum` or `avg` on a long vector, q automatically [splits the vector into chunks](../kb/mt-primitives.md#peach-vs-implicit-parallelism), processes them in parallel across your cores, and combines the result (a map-reduce pattern). This also applies to **partitioned data**: kdb+ can scan multiple days of data simultaneously.

For even larger scales, you can use [segmented databases](../database/segment.md) to spread data across multiple physical disks. This enables parallel I/O, allowing you to read terabytes of data at the speed of your hardware's combined throughput — all without changing a single line of your q-sql code.

### Attributes

In traditional databases, you create indexes. In q, you apply _attributes_. These are metadata labels that tell the q engine about the structure of your data, allowing it to choose the fastest possible algorithm for a query, as these two examples show:

- **Sorted** (`s#`): Applied to an ordered column like `time`. It enables binary search, $O(\log n)$ rather than a scan of the whole column.
- **Parted** (`p#`): Typically used for the main identifier column like `sym` in on-disk databases. It tells q that all identical symbols are stored in contiguous blocks. This allows q to jump straight to the start of a symbol's data and read it in one burst.

You can check the attributes of a table using the `meta` keyword. The `a` column below shows the `parted` attribute for `sym`:

```q
q)meta trade
c    | t f a
-----| -----
date | d
sym  | s   p
time | n
price| f
size | j
stop | b
cond | c
ex   | s
```

By using the parted (`p`) attribute on `sym`, a query for specific tickers like ``select from trade where sym in `AAPL`GOOG`` doesn't need to scan the whole `sym` vector; it knows exactly where `AAPL` and `GOOG` data start and end on the disk. Less I/O means faster queries.

### KX Benchmarking

Performance claims are only useful if you can check them. KX therefore publishes its benchmarks and open sources the code, so you can reproduce the results on your own hardware. The [NYSE TAQ benchmark](https://github.com/KxSystems/NYSETAQBenchmarks) compares kdb+ with Polars, DuckDB, and Pandas on real capital-markets data: a full day of NYSE trades and quotes, with over two billion quote rows. Its queries go beyond simple filter-and-aggregate, covering as-of joins, pivots, and window-style logic, so the benchmark tests expressiveness as well as speed. Browse the results at [benchmark.kx.com](https://benchmark.kx.com).

kdb+ has also long been recognized by the capital markets industry for its results in the [STAC-M3](https://docs.stacresearch.com/m3) benchmark, which was specified with the participation of financial institutions.

Benchmarks can also help you tune your own system. KX Nano measures storage and CPU performance from kdb+'s perspective. Use it together with the hardware comparison and thread scaling pages of [benchmark.kx.com](https://benchmark.kx.com) to see how your machine stacks up before you size a deployment.

## Acting as a database

While this guide so far has used q primarily as a standalone analysis tool, it can also act as a [high-performance database server](../database/hdb.md). By specifying a port with the `-p` parameter, you can enable [network connectivity](io_and_communication/overview.md):

```bash
q /tmp/kdbdb -s 4 -p 5100
```

Once the process is listening, anyone with network access can connect to your session and query your data. Common ways to connect include:

- Another q process
- A web browser (via built-in HTTP support)
- VS Code (using the [kdb VS Code extension](https://code.kx.com/vscode/))
- [KX Developer](https://code.kx.com/developer/) or [KX Analyst](https://code.kx.com/analyst/)
- [KX Dashboard](https://code.kx.com/dashboards/)
- Third-party IDEs (like [Kdb Studio](https://github.com/finos/kdb-studio))

The following sections begin exploring the first two options (but only scratch the surface of what is possible).

### Connect from another q process

In a separate terminal, start a second q session. Use the `hopen` function to create a connection handle to the server:

```q
q)h: hopen 5100     / Opens a connection to localhost:5100. 'h' is the handle.
```

You can [send commands](io_and_communication/overview.md#send-requests) through that handle. The simplest way is to pass a query as a string:

```q
q)h "select nr: count i by sym from trade"
sym | nr
----| -----
AAPL| 20107
AGEN| 19790
AIG | 19785
AMD | 19548
AMTM| 19964
..
q)
```

Sending strings is concise, but can be inconvenient, especially when you pass parameters. q also lets you send the call as a **list**: the function name followed by its arguments. You define the function on the server, and the client invokes it by name.

On the **Server**:

```q
/ Define a "Stored Procedure" to get basic stats for a specific symbol
q)getTradeStatOf: {[x] select nr: count i, sum size, avgprice: avg price from trade where sym=x}
```

On the **Client**:

```q
q)h (`getTradeStatOf; `TSLA)    / Simpler and safer than string manipulation
nr    size    avgprice
----------------------
19587 1068211 469.5217
```

### Connect from a web browser

Every q process started with `-p` is also a lightweight web server. This is useful for quick inspections. If you navigate to `http://localhost:5100` in your browser, you can see all the variables in memory. Select a variable to see its content.

![Connecting to q process from a browser](img/qFromBrowser.png)

You can even run queries directly from the URL bar by appending a `?` followed by your q code:

![Executing a query in a browser](img/queryViaBrowser.png)

### The advantage of a unified architecture

Traditional enterprise architectures suffer from _impedance mismatch_. In these systems, a relational database holds the data while a separate application layer holds the business logic, written in a language like Java, Rust, or Python.

That separation creates friction in two ways:

- **Translation costs.** A substantial amount of engineering effort goes into Object-Relational Mapping (ORM) and data serialization, which converts database rows into programming objects and back.
- **Split logic.** To improve performance, developers often divide logic between the two layers using brittle stored procedures. The result is a fragile environment that is hard to synchronize, test, and maintain.

kdb+ eliminates this overhead by providing a unified framework. In the q ecosystem, there is no distinction between the database and the programming language; the table is a native data structure.

Business logic lives directly alongside the data, so q runs complex calculations where the data resides rather than moving massive datasets across a network to an application server. That proximity minimizes data traversal, which is where the performance gains over a multi-tier architecture come from.

This architectural simplicity translates into a lower Total Cost of Ownership (TCO). Collapsing the stack into a single layer reduces the hardware footprint and simplifies deployment pipelines, and maintenance is more straightforward because data and logic share one environment.

Ultimately, this allows smaller teams of _dev-analysts_ to build and support systems that typically require large, specialized departments in a traditional software stack.

## From language to architecture: kdb+ tick

Everything described so far — the vector engine, columnar tables, q-sql, memory-mapped partitions, and the database server — forms the q programming language and its runtime. But q is not just a tool for analysts; it is a platform for building production-grade systems. The canonical example is [kdb+ tick](../architecture/index.md), the most widely used architecture ever implemented in q.

[Released](https://github.com/KxSystems/kdb-tick) in the early 2000s, kdb+ tick is a complete, production-grade streaming data architecture for capturing, storing, and querying high-frequency time-series data in real time.

Its most remarkable feature is its size: the tickerplant at its heart, [`tick.q`](../architecture/tickq.md), is roughly **34 lines of q code**, plus the small [`u.q`](../architecture/uq.md) publish-subscribe library it loads. There is no boilerplate and no scaffolding — only the essential logic required to ingest and publish real-time data.

Despite its brevity, kdb+ tick has been deployed at many of the world's leading investment banks and financial institutions for over two decades. It processes **billions of financial events — trades, quotes, order book updates — every single trading day**, making it one of the most heavily used real-time data systems built for electronic trading.

### Three processes, one architecture

kdb+ tick separates responsibility across three specialized q processes, each optimized for a specific function.

- **The Tickerplant (TP)** is a low-latency, high-volume publish-subscribe hub that decouples data publishers from their subscribers.
- **The Real-Time Database (RDB)** subscribes to the tickerplant and collects today's data entirely in memory. New records become queryable within milliseconds, and the columnar in-memory layout enables complex analytical queries over millions of intraday rows to run in milliseconds.
- **The Historical Database (HDB)** stores all previous days' data using the splayed, partitioned layout described earlier in the [persistence](#persistence) section. It memory-maps this data rather than loading it into RAM, allowing the system to address **petabytes of historical time series** while reading only the columns and partitions required for a query.

The architecture addresses **failure scenarios**. For example, if the RDB process exits unexpectedly — because of hardware faults, operating-system signals, or unbounded queries — it automatically recovers on restart.

The HDB scales horizontally to support hundreds of concurrent users through **TCP socket sharding**, a technique built into the q runtime: several HDB processes listen on the same port and the kernel load-balances incoming connections across them. Because q's memory-mapped data is inherently read-only and shared between those processes by the operating system, the system requires no locking and performs no data copying. Increasing capacity is purely a configuration change, not a code change.

kdb+ tick is the clearest demonstration of what the q ecosystem was designed to enable. The language is not just a query tool bolted onto a database; it is a substrate from which entire systems can be composed. Those few dozen lines of code have processed an extraordinary volume of the world's financial data, precisely because q eliminates everything that does not directly contribute to solving the problem at hand.

## Visualization

Tables are great for ad-hoc data analysis, but often you need a visualization that tells a story rather than just presenting numbers. Below are two popular visualization solutions: code-driven charts for analysts working in a terminal or notebook, and interactive dashboards for sharing live data with a wider audience.

### Charts in the terminal, Grammar of Graphics

The [Grammar of Graphics](https://code.kx.com/developer/ggplot/) library (`.qp`) lets you build charts in q by declaring how table columns map to positions and aesthetics, such as colour and size, instead of drawing step by step. You combine geometries like points, bars, lines, and segments into layers, stack or split them, and render the result with `.qp.go`. It ships with the [KX Developer libraries](https://code.kx.com/developer/libraries/): set the `AXLIBRARIES_HOME` environment variable to the folder you installed them in, then load the library into q with `\l`.

The [example](https://code.kx.com/developer/gg-examples/#candlesticks) generates 20,000 random price movements, aggregates them into daily open-high-low-close values with q-sql, and draws a candlestick chart from two stacked layers: one for the open-to-close body and one for the high-to-low range:

```q
\l graphics.q_     / from $AXLIBRARIES_HOME/ws
...
.qp.go[700;300]
    .qp.theme[.gg.theme.clean]
    .qp.title["Candlestick chart"]
    candlestick ohlc
```

![Candlestick chart of simulated daily prices, drawn with the Grammar of Graphics library](img/candlestick.png)

Because charts are ordinary q expressions over tables, you can wrap them in functions, reuse them, and layer them with other charts, for example adding moving averages or a second y axis.

### KX Dashboard

[KX Dashboards](https://code.kx.com/dashboards/latest/learn/about/) is a web-based tool for building interactive, real-time visualizations on top of kdb+. Data is pushed to the browser as it arrives, so charts and grids update live without polling. You can build views by drag and drop, or write your own queries, and access controls let you share them securely. It is widely used wherever teams need to watch high-volume data streams, such as trading and risk in capital markets, energy, manufacturing, and IoT.

The following demo dashboard combines a live FX rates grid, a streaming scatter chart, a fundamentals table with in-cell bars, a radar chart, and a price chart in a single view:

![KX Dashboards demo showing live FX rates, a streaming chart, a fundamentals table, a radar chart, and a price chart](img/demo-dash.jpg)

## Next steps

- Explore [q data structures](basics/data_structures/overview.md) to continue your learning journey.
