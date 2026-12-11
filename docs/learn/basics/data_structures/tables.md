---
title: How to work with tables
description: How to create, manipulate, and query tables in q.
date: December 2026
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: [kdb+, q, tables]
---

# How to work with tables

_This page introduces tables in q and demonstrates how to create and manipulate them efficiently._

Tables are first-class objects in q, meaning they are data structures that live in memory just like lists or [dictionaries](dictionaries.md).

You can view a table from two perspectives:

1. **A list of rows/records**: where each record is a dictionary with identical keys.
1. **A list of columns**: where each column is a named list of equal length.

Internally, q implements a table as a flipped dictionary. Because operations on columns are vectorized, this structure runs a calculation across millions of records in a single pass over contiguous memory. A downside of this design is that row deletion is relatively expensive, as all the column lists must be compacted to close the resulting gap.

The column elements are called _items_ or _fields_.

## Table creation

There are four primary ways to initialize a table in memory.

### 1. From a list of dictionaries

q automatically interprets a list of conforming dictionaries (sharing the same keys) as a table.

```q
q)d1: ([name: `Alice; phone: "555-0101"; age: 23])
q)d2: ([name: `Bob; phone: "555-0723"; age: 32])
q)d3: ([name: `Mike; phone: "555-6666"; age: 22])
q)(d1; d2; d3)
name  phone      age
--------------------
Alice "555-0101" 23
Bob   "555-0723" 32
Mike  "555-6666" 22
```

### 2. By flipping a column dictionary

Since a table is a flipped dictionary, you can create one by applying [flip](../../../ref/flip.md) to a dictionary of lists of the same size:

```q
q)flip ([name: `Alice`Bob`Mike; phone: ("555-0101"; "555-0723"; "555-6666"); age: 23 32 22])
name  phone      age
--------------------
Alice "555-0101" 23
Bob   "555-0723" 32
Mike  "555-6666" 22
```

### 3. From a list of lists

The column dictionary in the previous method can also be built from a list of rows. Each row is a list of values in column order. Transposing the rows with [flip](../../../ref/flip.md) gives a list of columns, and the `!` operator pairs them with the column names. Flipping the resulting dictionary gives the table.

```q
q)flip `name`phone`age!flip ((`Alice; "555-0101"; 23); (`Bob; "555-0723"; 32); (`Mike; "555-6666"; 22))
name  phone      age
--------------------
Alice "555-0101" 23
Bob   "555-0723" 32
Mike  "555-6666" 22
```

This layout keeps each record on one line, which is convenient for small hand-written tables such as reference data.

### 4. Table definition syntax (recommended)

This is the most concise and idiomatic way to define a table. The `[]` brackets denote an unkeyed (simple) table.

```q
q)([] name: `Alice`Bob`Mike; age: 23 32 22; city:`Dublin)
name  age city
----------------
Alice 23  Dublin
Bob   32  Dublin
Mike  22  Dublin
```

!!! note
    If a column is provided as an atom (like ```city:`Dublin``` above), q automatically extends it to match the length of the other columns.

### Implicit column names

Table definition also makes it convenient to create a table from variables.

```q
q)name: `Alice`Bob`Mike
q)phone: ("555-0101"; "555-0723"; "555-6666")
q)age: 23 32 22
q)([] name; phone; age)
name  phone      age
--------------------
Alice "555-0101" 23
Bob   "555-0723" 32
Mike  "555-6666" 22
```

q assigns default column names when you omit them.

```q
q)([] 1 2; `a`b)
x x1
----
1 a
2 b
```

### Empty tables

You can create empty tables from empty lists:

```q
q)([] name: `$(); phone: (); age: `long$())
name phone age
--------------
```

Specify the type of each column in an empty table. You can use the [each-left iterator](../../../ref/maps.md#each-left-and-each-right) and [type characters](../../../ref/index.md#datatypes) to avoid repeating empty list specifications for each column:

```q
q)flip `name`phone`age!"s*j"$\:()
name phone age
--------------
```

For wider tables, it is more convenient to define a schema dictionary:

```q
q)schema: ([name:"s"; phone:"*"; age: "j"])
q)flip schema$\:()
name phone age
--------------
```

## Table metadata

Understanding the structure of your data is critical for debugging and optimization.

- [cols](../../../ref/cols.md): Returns the column names as a list of symbols.
- [meta](../../../ref/meta.md): Returns a keyed table describing column types, foreign keys, and attributes.
- [tables](../../../ref/tables.md): Lists all tables defined in the namespace provided.

```q
q)t:([] name: `Alice`Bob`Mike; phone: ("555-0101"; "555-0723"; "555-6666"); age: 23 32 22)
q)meta t
c    | t f a
-----| -----
name | s
phone| C
age  | j
```

| Column | Description |
| :--- | :--- |
| `c` | column names |
| `t` | data type character (lowercase for atoms, uppercase for nested lists) |
| `f` | foreign key link (if any) |
| `a` | applied [attributes](../../../ref/attr.md) (e.g., `s` for sorted, `u` for unique) |

### Renaming and reordering columns

Rename columns with [`xcol`](../../../ref/cols.md#xcol) and reorder them with [`xcols`](../../../ref/cols.md#xcols):

```q
q)([name: `nickname]) xcol t
nickname phone      age
-----------------------
Alice    "555-0101" 23
Bob      "555-0723" 32
Mike     "555-6666" 22
q)`name`age xcols t
name  age phone
--------------------
Alice 23  "555-0101"
Bob   32  "555-0723"
Mike  22  "555-6666"
```

## Appending records

Functions [insert](../../../ref/insert.md) and [upsert](../../../ref/upsert.md) append a single record or a batch of records to a table in place. `insert` throws an error if the table does not exist.

```q
q)t:([] name: `Alice`Bob`Mike; phone: ("555-0101"; "555-0723"; "555-6666"); age: 23 32 22)
q)`t insert (`George`David; ("555-4000"; "555-4001"); 18 19)  / in-place batch append
3 4
q)`t upsert ((`Phil;"555-2341"; 44); (`Ryan;"555-6267";55))
`t
q)t
name   phone      age
---------------------
Alice  "555-0101" 23
Bob    "555-0723" 32
Mike   "555-6666" 22
George "555-4000" 18
David  "555-4001" 19
Phil   "555-2341" 44
Ryan   "555-6267" 55
```

Because tables are lists, you can append data with list concatenation ([`,`](../../../ref/join.md)), the most basic form of a [join](../../../basics/joins.md). Combined with variable assignment, concatenation also lets you [omit the keys](../../../ref/join.md#append):

```q
q)t,:(`John; "555-5382"; 40)  / append a single row
```

## List operations

Since tables are lists, most list operations apply to tables. For a full reference, see [list operations](lists.md#operations); this page lists only the most frequently used operations.

### Number of rows: `count`

The [count](../../../ref/count.md) function returns the number of rows in a table:

```q
q)t:([] name: `Alice`Bob`Mike; phone: ("555-0101"; "555-0723"; "555-6666"); age: 23 32 22)
q)count t
3
```

### Indexing

Tables support both positional and label-based indexing:

```q
q)t:([] name: `Alice`Bob`Mike; phone: ("555-0101"; "555-0723"; "555-6666"); age: 23 32 22)
q)t 2         / get the third record
name | `Mike
phone| "555-6666"
age  | 22

q)t `name     / get the 'name' column
`Alice`Bob`Mike



q)t[2; `name]   / get the 'name' value of the third row
`Mike
q)t . (2;`name) / index at depth by a list
`Mike
q)t 2 0         / index by list
name  phone      age
--------------------
Mike  "555-6666" 22
Alice "555-0101" 23
q)first t
name | `Alice
phone| "555-0101"
age  | 23
```

### Indexed assignment

You can overwrite any item by indexing:

```q
q)t:([] name: `Alice`Bob`Mike; phone: ("555-0101"; "555-0723"; "555-6666"); age: 23 32 22)
q)t[1]: (`John; "555-5382"; 40)
q)t
name  phone      age
--------------------
Alice "555-0101" 23
John  "555-5382" 40
Mike  "555-6666" 22
```

or by using [general amend at](../../../ref/amend.md):

```q
q)@[t;2;:;(`Phil;"555-2341"; 44)]
name  phone      age
--------------------
Alice "555-0101" 23
John  "555-5382" 40
Phil  "555-2341" 44
```

Typically, you use an [update statement](../../../ref/update.md) to modify a table or get a new copy of it. Combining an update with a `where` clause provides a convenient and readable solution.

### Subtables

You can extract subtables using the [sublist](../../../ref/sublist.md) function and the [take](../../../ref/take.md) operator. The inverse operator is [`_` Drop](../../../ref/drop.md):

```q
q)t:([] name: `Alice`Bob`Mike; phone: ("555-0101"; "555-0723"; "555-6666"); age: 23 32 22)
q)2 sublist t       / subtable
name  phone      age
--------------------
Alice "555-0101" 23
Bob   "555-0723" 32
q)-2 sublist t      / last two records
name phone      age
-------------------
Bob  "555-0723" 32
Mike "555-6666" 22
q)2 _ t             / delete first two records
name phone      age
-------------------
Mike "555-6666" 22
q)`name`age cut t   / delete columns
phone
----------
"555-0101"
"555-0723"
"555-6666"
q)t _ 1             / delete records at index 1
name  phone      age
--------------------
Alice "555-0101" 23
Mike  "555-6666" 22
```

[Delete statements](../../../ref/delete.md) are another convenient way to delete rows from a table.

The [take](../../../ref/take.md) function is similar to `sublist`, but wraps around if the requested count exceeds the table length:

```q
q)5#t
name  phone      age
--------------------
Alice "555-0101" 23
Bob   "555-0723" 32
Mike  "555-6666" 22
Alice "555-0101" 23
Bob   "555-0723" 32
```

You can also take selected columns:

```q
q)`name`age#t
name  age
---------
Alice 23
Bob   32
Mike  22
```

### Arithmetic operations

All arithmetic operations apply to tables containing numeric columns. q applies operators element-wise.

```q
q)show t1: flip `a`b!3 cut til 6
a b
---
0 3
1 4
2 5
q)2*t1
a b
----
0 6
2 8
4 10
q)show t2: flip `a`b!3 cut 6?20
a  b
-----
12 1
8  9
10 11
q)t1 + t2
a  b
-----
12 4
9  13
12 16
q)neg t1
a  b
-----
0  -3
-1 -4
-2 -5
```

q runs aggregations column-wise and result in ordinary dictionaries:

```q
q)avg t1
a| 1
b| 4
```

### Iteration

A table is a list of records, so [`each`](../../../ref/each.md) hands your function one _row_ at a time, as a dictionary:

```q
q)t:([] name: `Alice`Bob`Mike; phone: ("555-0101"; "555-0723"; "555-6666"); age: 23 32 22)
q)first t                   / a row is a dictionary
name | `Alice
phone| "555-0101"
age  | 23
q){show x`name} each t;     / one row at a time
`Alice
`Bob
`Mike
```

!!! warning "Row-by-row iteration is the slow path"

    A table stores each column as a contiguous list, so work expressed over columns runs vectorized while work expressed over rows does not. Reach for a column expression or a [qSQL query](#querying) first.

Because a table is a flipped dictionary, [`flip`](../../../ref/flip.md) turns it back into a column dictionary. Iterating that is then just [dictionary iteration](dictionaries.md#iteration), one whole column at a time:

```q
q)type each flip t
name | 11
phone| 0
age  | 7
```

To walk two columns in step, index them out and apply a binary function with the [each-both](../../../ref/maps.md#each) iterator (`'`):

```q
q){x, " is ", string y}'[string t`name; t`age]
"Alice is 23"
"Bob is 32"
"Mike is 22"
```

Most of the time, though, the iteration you want is a [query](../../../basics/qsql.md).

### Null replacement with `coalesce` (`^`)

The [coalesce](../../../ref/coalesce.md) operator `^` is related to `,` in that it employs upsert semantics to merge two tables with right prevailing over left. The difference is that null values in the right operand do not prevail over those in the left.

```q
q)show t:([] a: 1 0N; b: 0N 4)
a b
---
1
  4
q)0^t
a b
---
1 0
0 4
q)([] a: 10 2; b: 3 10) ^ t
a b
---
1 3
2 4
```

### Reordering

Tables are lists, and there are multiple ways to reorder a list:

```q
q)t:([] name: `Alice`Bob`Mike; phone: ("555-0101"; "555-0723"; "555-6666"); age: 23 32 22)
q)reverse t
name  phone      age
--------------------
Mike  "555-6666" 22
Bob   "555-0723" 32
Alice "555-0101" 23
q)0N?t    / random permutation
name  phone      age
--------------------
Bob   "555-0723" 32
Alice "555-0101" 23
Mike  "555-6666" 22
```

Functions [asc](../../../ref/asc.md) and [desc](../../../ref/desc.md) sort lexicographically by all columns:

```q
q)asc ([]a:4 3 4; b:`s`a`d)
a b
---
3 a
4 d
4 s
```

To sort by selected columns, use [xasc](../../../ref/asc.md#xasc) and [xdesc](../../../ref/desc.md#xdesc):

```q
q)`a xasc ([]a:4 3 4; b:`s`a`d)
a b
---
3 a
4 s
4 d
```

The sort in q is stable: it preserves the relative order of equal elements.

Because the sort is stable, you can sort by several columns in different directions by applying the sorts one after another, starting with the minor column. For example, to sort by `a` in ascending order and, for equal values of `a`, by `b` in descending order:

```q
q)`a xasc `b xdesc ([]a:4 3 4 3; b:`d`a`s`c)
a b
---
3 c
3 a
4 s
4 d
```

### Grouping and set operations

Grouping by a field or multiple fields is a basic operation in data analysis:

```q
q)t:([] name: `Alice`Bob`Mike; kids: (1#`Bill; (); `Maggie`Jack`Ellie))
q)show nt: ungroup t     / convert to normal table, "flatten" list fields
name  kids
------------
Alice Bill
Mike  Maggie
Mike  Jack
Mike  Ellie
q)`name xgroup nt       / group by name
name | kids
-----| ------------------
Alice| ,`Bill
Mike | `Maggie`Jack`Ellie
```

Set operations like [inter](../../../ref/inter.md), [union](../../../ref/union.md), [except](../../../ref/except.md), and [distinct](../../../ref/distinct.md) handle tables as expected — the set items are table records. Furthermore, there are multiple ways to [join tables](../../../basics/joins.md).

## Querying

q supports an SQL-like syntax for querying tables. See [qSQL queries](../../../basics/qsql.md) for examples and more details.

## Next steps

- Learn how to create [keyed tables](keyed-tables.md) from two tables.
- To load a CSV as a table, refer to [Load CSV](../../../ref/file-text.md#load-csv).
- Move your in-memory data to the filesystem — see the [database overview](../../../database/index.md).
- Improve the performance of table operations by applying [attributes](../../../ref/attr.md).
