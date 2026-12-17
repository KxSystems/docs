---
title: Enumerations – Basics – kdb+ and q documentation
description: An enumeration stores a list of symbols as integer indices into a list of distinct symbols, its domain. How to create, extend, resolve and compare enumerations, how to re-enumerate against another domain, and how several domains interact.
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: enumerate, enumeration, enumerations, domain, extend, re-enumerate, sym, sym file, kdb+, q
---
# Enumerations

_This page explains what an enumeration is, how to create and resolve one, how enumerations behave in expressions, how to move one to another domain, and what changes when data is enumerated against more than one domain._

An **enumeration** stores a list of symbols as integer indices into a list of distinct symbols, called its **domain**. The domain holds each symbol once, and the enumeration holds one index per item. Together they carry the same information as the original list.

This is what you could do by hand with [Find](../ref/find.md) and [Index](../ref/apply.md#index):

```q
q)y:`a`b`c`b`a`b`c`c`c`c`c`c`c
q)x:distinct y
q)show i:x?y                    / the indices an enumeration stores
0 1 2 1 0 1 2 2 2 2 2 2 2
q)x i                           / the domain and the indices give back y
`a`b`c`b`a`b`c`c`c`c`c`c`c
```

An enumeration packages the two: it records the **name** of the domain together with the indices, and displays the symbols they stand for.

```q
q)`x$y
`x$`a`b`c`b`a`b`c`c`c`c`c`c`c
```

Each item of an enumeration is a 64-bit integer, however long the symbol, and changing a symbol in the domain changes every item that refers to it. q requires the symbol columns of splayed and partitioned tables to be enumerated. See [the sym file](../database/index.md#the-sym-file) for why, and how databases use it.

## Create an enumeration

Three operators create enumerations:

operator | name                          | semantics
---------|-------------------------------|------------------------------------------------------------------
`$`      | [Enumerate](../ref/enumerate.md)     | enumerate symbols that are all in the domain
`?`      | [Enum Extend](../ref/enum-extend.md) | add missing symbols to the domain, then enumerate
`!`      | [Enumeration](../ref/enumeration.md) | build an enumeration from indices

The left argument is the name of the domain, a global variable (in the root or another namespace) holding a list of distinct symbols. A local variable cannot be a domain.

```q
q)sym:`a`b`c
q)`sym$`a`c`a                   / every symbol must be in sym
`sym$`a`c`a
q)`sym$`d
'cast
q)`sym?`a`d                     / adds `d to sym
`sym$`a`d
q)sym
`a`b`c`d
q)`sym!0 2 3                    / from indices
`sym$`a`c`d
```

Given a file symbol, Enum Extend reads the domain from the file, adds the missing symbols, writes the file back, and loads it as a variable of the same name. This is how [`.Q.en`](../ref/dotq.md#en-enumerate-varchar-cols) maintains a database's sym file. See [Enum Extend](../ref/enum-extend.md#filepath).

The null symbol enumerates to a null index, whether or not the domain contains it:

```q
q)`sym$``a
`sym$``a
q)`long$`sym$``a
0N 0
```

The operators apply to a symbol atom or a simple symbol list. To enumerate a nested list, apply them to each item, for example `` `sym$'(`a`b;`c`a) ``.

## Inspect and resolve an enumeration

An enumeration over any domain has type `20h` (`-20h` for an atom). [`key`](../ref/key.md) returns the name of the domain, [`value`](../ref/value.md) the symbols, and a cast to long the indices:

```q
q)e:`sym$`a`b`a`c
q)(type e; type first e)
20 -20h
q)key e
`sym
q)value e
`a`b`a`c
q)`long$e
0 1 0 2
```

`value` de-enumerates.

The domain is resolved by name each time the enumeration is used. Without the domain variable, the enumeration shows as bare indices:

```q
q)delete sym from `.
`.
q)e
`sym!0 1 0 2
```

## Use an enumeration like symbols

Enumerations work in place of the symbols they stand for. Comparisons, searches and sorts use the symbols, not the indices:

```q
q)sym:`c`b`a
q)e:`sym$`a`b`c
q)`long$e
2 1 0
q)e=`b
010b
q)e<`b
100b
q)e in `a`c
101b
q)e?`c
2
q)asc `sym$`c`a`b
`s#`sym$`s#`a`b`c
```

[Match](../ref/match.md) also compares the type, so an enumeration never matches the plain symbols, even when every item is equal:

```q
q)all e=`a`b`c
1b
q)e~`a`b`c
0b
```

To add items to an enumerated list, the new symbols must already be in the domain. Extend the domain first, with `?`:

```q
q)e,:`d
'cast
q)e,:`sym?`d
q)e
`sym$`a`b`c`d
```

## Change the domain

Because an enumeration stores indices, changing a symbol in the domain changes every item that refers to it, while the indices stay the same:

```q
q)sym:`a`b`c
q)e:`sym$`a`b`a`c
q)sym[0]:`x
q)e
`sym$`x`b`x`c
q)`long$e
0 1 0 2
```

For a database's sym file this means that changing, reordering or removing an entry silently changes every column that refers to it. See [managing sym files](../database/symfiles.md).

## Re-enumerate against another domain

To move an enumeration to another domain, resolve it to symbols with `value` and enumerate the symbols against the new domain. The items stand for the same symbols, but the indices are those of the new domain:

```q
q)sym:`a`b`c`d
q)new:`d`c`b`a
q)e:`sym$`a`b`a`d
q)f:`new$value e
q)f
`new$`a`b`a`d
q)(`long$e;`long$f)
0 1 0 3
3 2 3 0
q)e=f
1111b
q)e~f
0b
```

Use [Enum Extend](../ref/enum-extend.md) instead of Enumerate if the new domain may lack some of the symbols.

Don't reuse the indices. [Enumeration](../ref/enumeration.md) builds an enumeration from indices without checking what they meant, so the old indices over the new domain give other symbols, without an error:

```q
q)`new!`long$e
`new$`d`c`d`a
```

The indices carry over only if the new domain is an exact copy of the old one.

Re-enumerating keeps the order of the items, so an attribute of the enumeration stays valid, but Enumerate doesn't carry it over. Apply it again:

```q
q)g:`p#`sym$`a`a`b
q)attr `new$value g
`
q)attr (attr g)#`new$value g
`p
```

Enumerate applies to a simple list, so re-enumerate a nested list item by item:

```q
q)n:(`sym$`a`b;`sym$enlist`c)
q)`new$'value each n
`new$`a`b
`new$,`c
```

`value` needs the old domain, so define both domains before you re-enumerate. Without the old domain, `value` returns the bare indices, and enumerating them fails:

```q
q)delete sym from `.
`.
q)value e
0 1 0 3
q)`new$value e
'type
```

A column on disk records the name of its domain in its file, so moving a database column to another domain means writing its files again. Readers must have the new domain before they read the new files, and every partition of the column must be moved. See [switching the domain of a column](../database/atomicity.md#switching-the-domain-of-a-column).

## Several domains

Enumerations over different domains compare and join by symbol:

```q
q)s1:`a`b`c; s2:`c`b`a
q)e1:`s1$`a`b`c; e2:`s2$`a`b`c
q)e1=e2
111b
q)e1 in e2
111b
q)t:([] k:e1; v:1 2 3)
q)t lj ([k:e2] w:10 20 30)
k v w
------
a 1 10
b 2 20
c 3 30
```

They differ where the type matters:

- [Match](../ref/match.md) returns `0b`: `e1~e2` is `0b`.
- [Join](../ref/join.md) of two lists over different domains de-enumerates: `e1,e2` is a symbol list (`11h`).
- A list that mixes domains is a general list of enumerated atoms. Grouping treats the same symbol over two domains as two values.

So a column of a table must use one domain throughout. See [keep each column on one domain](../database/symfiles.md#keep-each-column-on-one-domain).

## Keyed tables as domains

The domain can also be a keyed table. The enumeration then maps each item to a row of the table, which is how q implements a foreign key. See [foreign keys](../database/relationships/foreign-keys.md).

---

[Enumerate](../ref/enumerate.md),
[Enum Extend](../ref/enum-extend.md),
[Enumeration](../ref/enumeration.md),
[`.Q.en`](../ref/dotq.md#en-enumerate-varchar-cols),
[`.Q.ens`](../ref/dotq.md#ens-enumerate-against-domain)
<br>

[Managing sym files](../database/symfiles.md),
[Splayed tables](../database/splayed-tables.md#enumerating-symbol-columns),
[Foreign keys](../database/relationships/foreign-keys.md)

:fontawesome-solid-street-view: _Q for Mortals_
[§7.5 Enumerations](/q4m3/7_Transforming_Data/#75-enumerations)
