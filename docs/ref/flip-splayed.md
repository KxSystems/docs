---
title: Flip Splayed or Partitioned – Reference – kdb+ and q documentation
description: Flip Splayed or Partitioned is a q operator that returns the flip of a splayed or partitioned table.
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: flip, flip splayed, kdb+, partitioned, q, splayed, table
---
# `!` Flip Splayed or Partitioned

```syntax
x!y    ![x;y]
```

kdb+ uses this operation internally to represent the flip of a memory-mapped splayed table. When you load a database with [`\l`](../basics/syscmds.md#l-load-file-or-directory), kdb+ adds the tables in the database to the root namespace in this representation.

Where `x` is a symbol list containing the names of the table columns and `y` is

- a file symbol atom denoting the path to a **splayed** table
- a symbol atom that is not a file symbol, denoting the name of a **partitioned** table

returns an object that you must [flip](flip.md) to use it as a table. After flipping, queries use the memory-mapped on-disk table. Certain operations on a partitioned table, including the extra-argument overloads of [`select`](select.md), signal a `par` or `nyi` error.

```q
q)`:db/t/ set ([]a:1 2)
`:db/t/
q)\l db
q).Q.s1 t
"+(,`a)!`:./t/"
q)t
a
-
1
2
```

You can create this representation manually:

```q
q)enlist[`a]!`:./t/
(,`a)!`:./t/
q)flip enlist[`a]!`:./t/
a
-
1
2
```

The equivalent for a partitioned table:

```q
q)`:db/2001.01.01/t/ set ([]a:1 2)
`:db/2001.01.01/t/
q)`:db/2001.01.02/t/ set ([]a:3 4)
`:db/2001.01.02/t/
q)\l db
q).Q.s1 t
"+(,`a)!`t"
q)enlist[`a]!`t
(,`a)!`t
q)flip enlist[`a]!`t
date       a
------------
2001.01.01 1
2001.01.01 2
2001.01.02 3
2001.01.02 4
q)select[1] from flip enlist[`a]!`t
'nyi
  [0]  select[1] from flip enlist[`a]!`t
                      ^
```

If the table doesn't exist on disk, the expression stays unresolved and any query on it fails:

```q
q)flip enlist[`a]!`:./s/
+(,`a)!`:./s/
q)select from flip enlist[`a]!`:./s/
'./s/a. OS reports: No such file or directory
  [0]  select from flip enlist[`a]!`:./s/
                      ^
q)flip enlist[`a]!`s
+(,`a)!`s
q)select from flip enlist[`a]!`s
's
  [0]  select from flip enlist[`a]!`s
       ^
```

----

[Dictionaries and tables](../basics/dictsandtables.md)