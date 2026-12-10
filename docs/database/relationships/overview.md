---
title: Relationships between tables | kdb+ and q documentation
description: Why declare a permanent relationship between two kdb+ tables instead of joining at query time, and how to choose between a foreign key and a link column.
date: December 2026
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: kdb+, q, foreign key, link column, linked column, join, dot notation, keyed table, splayed, partitioned
---

# Relationships between tables

_This page explains why to declare a relationship between two tables rather than join them in each query, and how to choose between the two mechanisms kdb+ offers: foreign keys and link columns._

## Why declare a relationship at all

Useful queries rarely live in one table. Trade records carry a symbol; the name, round lot, and listing exchange of the instrument that symbol identifies live somewhere else. Answering "average trade size by security type" means bringing the two together.

q has a [rich set of joins](../../basics/joins.md) for doing that per query, and for a one-off question a join is the right tool. But where the relationship is permanent and well defined — every trade refers to exactly one instrument, for the life of the database — joining repeatedly is wasted work. A [`lj`](../../ref/lj.md) has to build the mapping and expand the parent to the child's length on every run, however many times you ask the same question.

Declaring the relationship once moves that work to write time. The child table stores, for each row, a reference to the matching row of the parent, and queries then read the parent's columns through _dot notation_:

```q
q)select vwap:size wavg price, name:first sym.description by sym from trade
```

No join appears in that query, and q performs none. The benefits compound:

- **Speed.** A reference is an index lookup. The [foreign keys white paper](../../wp/foreign-keys.md) measures a single-column relationship resolving in roughly half the time of the equivalent `lj`, and a two-column one around 37 times faster.
- **Less memory.** q expands nothing to produce the result, and touches only the parent columns a query names.
- **Normalization.** Reference data lives once, in the parent. Children hold references rather than copies, so there is no redundancy to keep consistent.
- **Integrity.** Only one of the two mechanisms enforces it — see the following section.

## Two mechanisms

kdb+ offers two ways to express the same idea. They read identically in a query; they differ in how q stores the reference, and that difference decides where you can use each.

| Property  | [Foreign key](foreign-keys.md)               | [Link column](linking-columns.md)         |
|-----------|----------------------------------------------|-------------------------------------------|
| Parent    | must be a keyed table                        | any table                                 |
| Mechanism | enumeration over the parent's key column     | row _indexes_ into an arbitrary column    |
| Integrity | enforced — an unmatched value signals `cast` | none — an unmatched value reads as null   |
| On disk   | cannot persist with a splayed table          | works with splayed and partitioned tables |

A **[foreign key](foreign-keys.md)** is an enumeration over the key column of a keyed table. Because it is an enumeration, q validates every value as you write it: q rejects a symbol absent from the parent rather than storing it. That's real protection against orphaned data, and it is the reason to prefer a foreign key wherever one works.

A **[link column](linking-columns.md)** holds plain row indexes into an arbitrary column of an arbitrary table. Nothing validates them, so q stores an index that points nowhere without complaint and reads it back as null — the correctness of a link is yours to maintain.

## Choosing between them

The deciding factor is usually not integrity but where the data lives.

Keyed tables cannot be splayed, so a foreign key survives a write to disk only when both tables are saved as flat files, which suits small reference tables that are read whole into memory. Since any on-disk database of consequence is [splayed](../splayed-tables.md) or [partitioned](../partition.md), that rules foreign keys out of exactly the place most data sits.

- **In memory**, with a keyed parent, use a [foreign key](foreign-keys.md) and take the referential integrity.
- **On disk** — or wherever the parent has no key column at all — use a [link column](linking-columns.md).

A link column is also the only option for a relationship that has no key to enumerate over, including a table that links to itself to represent a parent-child hierarchy.

## Next steps

- Create and query an in-memory relationship with [foreign keys](foreign-keys.md), including compound and chained keys.
- Persist a relationship on disk with [linking columns](linking-columns.md), in splayed and partitioned tables and across separate databases.
- Compare with joining at query time in [joins](../../basics/joins.md).
- Read the [foreign keys white paper](../../wp/foreign-keys.md), which covers both mechanisms and their performance in full.
