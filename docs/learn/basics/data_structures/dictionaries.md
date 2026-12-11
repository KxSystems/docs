---
title: How to work with dictionaries
description: How to create, manipulate, and use dictionaries in q.
date: December 2026
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: [kdb+, q, tables, dictionaries]
---

# How to work with dictionaries

_This page explains how to create and work with dictionaries in q._

A dictionary is an association between a list of keys and a list of values. You can also think of it as key-value pairs, but q always stores it as a pair of lists.

## Dictionary creation

A [dictionary](../../../ref/dict.md) maps a list of keys to a corresponding list of values. The two lists must have the same count, and the key list must be a unique collection. `k!v` returns a dictionary, where `k` is the key and `v` is the value. Use [`key`](../../../ref/key.md) and [`value`](../../../ref/value.md) to decompose a dictionary into its key and value lists.

Example:

```q
q)show d1:`Alice`Bob`Mike!30 25 43
Alice| 30
Bob  | 25
Mike | 43
q)key d1
`Alice`Bob`Mike
q)value d1
30 25 43
q)type d1
99h
```

!!! note
    Dictionary keys should be unique (no duplicates), but q raises no error if duplicates are present. However, operations on dictionaries with duplicate keys are **undefined**.

Both the keys and the values can be nested:

```q
q)(`a`b; 1 2 3; "Alice")!3 cut til 8
`a`b   | 0 1 2
1 2 3  | 3 4 5
"Alice"| 6 7
```

If the keys are known to be unique, you can apply the [`u` attribute](../../../ref/set-attribute.md) to them, as below. The dictionary then functions as a hash table, and indexing is faster. The hash table uses storage and adds some overhead to the creation.

```q
q)show d1:(`u#`Alice`Bob`Mike)!30 25 43
Alice| 30
Bob  | 25
Mike | 43
q)key d1
`u#`Alice`Bob`Mike
```

### Dictionary literal syntax

[kdb+ 4.1](../../../releases/ChangesIn4.1.md#dictionary-literal-syntax) introduced dictionary literal syntax. You can concisely define dictionaries if the keys are symbols. It presents the mapping in a more human-readable way:

```q
q)([Alice: 30; Bob: 25; Mike: 43])
Alice| 30
Bob  | 25
Mike | 43
```

Literal syntax is particularly useful for singleton dictionaries:

```q
q)enlist[`Alice]!enlist 30  / 4.0 syntax
Alice| 30
q)((), `Alice)!(), 30       / to save some typing
Alice| 30

q)([Alice:30])              / literal syntax
Alice| 30
```

Seeing keys and values next to each other is useful when creating larger dictionaries. Dictionary literal syntax works only with symbol keys, but you can use the [`over`](../../../ref/over.md) accumulator with [`!`](../../../ref/dict.md) for other types:

```q
q)(!/) flip (("Alice"; 30); ("Bob"; 25); ("Mike"; 43))
"Alice"| 30
"Bob"  | 25
"Mike" | 43
```

### Empty dictionaries

You can create a general empty dictionary using general empty lists:

```q
q)()!()     / general empty dictionary
```

In production, use typed dictionaries to prevent type promotion:

```q
q)(`symbol$())!`float$()    / typed empty dictionary
q)([])~(`symbol$())!()      / empty dictionary with symbol keys
```

### Projection from a dictionary literal syntax

Similar to list literal syntax `(;..)`, omitting a value creates a projection:

```q
q)d:([a:101; b:])    / missing values create projections
q)d 102
a| 101
b| 102
```

```q
q)d each `AA`BB`CC  / create a list of dictionaries (table) via projection
a   b
------
101 AA
101 BB
101 CC
```

### Implicit key names

Dictionary definition also makes it convenient to create a dictionary from variables.

```q
q)Alice: 30
q)Bob: 25
q)([Alice; Bob])
Alice| 30
Bob  | 25
```

q assigns default key names when you omit them.

```q
q)([0;1;2])
x | 0
x1| 1
x2| 2
```

## Operations

### Existence of a key

Use [`in`](../../../ref/in.md) to check the existence of a key.

```q
q)d:([Alice: 30; Bob: 25; Mike: 43])
q)`Alice in key d
1b
q)`John in key d
0b
```

### Lookup and indexing

To find the output value corresponding to an input key, you _look up_ the key. Lookup uses the same notation as indexing into a list:

```q
q)d:([Alice: 30; Bob: 25; Mike: 43])
q)d[`Bob]           / indexing
25
q)d `Bob            / brackets not necessary for indexing
25
q)d @ `Bob          / using 'index at'
25
q)d `Mike`Alice     / index by list
43 30
q)d `John           / indexing out of domain returns a null of the same type as the first value
0N
```

### Indexed assignment

You can edit the value of any key:

```q
q)d:([Alice: 30; Bob: 25; Mike: 43])
q)d[`Alice]: 40     / update
q)d
Alice| 40
Bob  | 25
Mike | 43
q)d[`John]: 30     / insert
q)d
Alice| 40
Bob  | 25
Mike | 43
John | 30
q)d[`Alice`Bob]: 50
q)d
Alice| 50
Bob  | 50
Mike | 43
John | 30
q)d[`Alice`Bob]: 60 70
q)d
Alice| 60
Bob  | 70
Mike | 43
John | 30
```

You can also use [general amend at](../../../ref/amend.md), if the dictionary name is provided as a symbol:

```q
q)d:([Alice: 30; Bob: 25; Mike: 43])
q)@[`d;`Alice;:;50]
`d
q)d
Alice| 50
Bob  | 25
Mike | 43
```

### Subdictionaries

You can extract subdictionaries with the [`take`](../../../ref/take.md) operator. The inverse operator is [`cut`](../../../ref/cut.md):

```q
q)d:([Alice: 30; Bob: 25; Mike: 43])
q)`Mike`Alice#d         / subdictionary
Mike | 43
Alice| 30
q)(enlist `Alice)#d
Alice| 30
q)`Mike`Alice cut d     / underscore is also accepted
Bob| 25
```

### Arithmetic operations

Dictionaries are a generalization of lists: the keys are predefined values rather than sequential integers. Most operators that work on lists also work on dictionaries.

Unary and binary arithmetic operations apply element-wise:

```q
q)d:([Alice: 30; Bob: 25; Mike: 43])
q)2*d
Alice| 60
Bob  | 50
Mike | 86
q)d + ([Alice: 10; Bob: 5; John: 30])
Alice| 40
Bob  | 30
Mike | 43
John | 30
q)neg d
Alice| -30
Bob  | -25
Mike | -43
q)sums d
Alice| 30
Bob  | 55
Mike | 98
q)asc d
Bob  | 25
Alice| 30
Mike | 43
q)iasc d
`Bob`Alice`Mike
q)f: {2*x+1}
q)f d
Alice| 62
Bob  | 52
Mike | 88
```

Aggregations, some set functions, and some other functions only consider the values:

```q
q)d:([Alice: 30; Bob: 25; Mike: 43])
q)count d
3
q)sum d
98
q)d except 25
30 43
```

Recall that the keys are ordered, so you can reverse a dictionary, or take or drop its first or last elements:

```q
q)reverse ([Alice: 30; Bob: 25; Mike: 43])
Mike | 43
Bob  | 25
Alice| 30
q)2 sublist ([Alice: 30; Bob: 25; Mike: 43])
Alice| 30
Bob  | 25
q)-2 _ ([Alice: 30; Bob: 25; Mike: 43])     / drop elements
Alice| 30
```

### Iteration

Explicit iteration is rarer in q than in other languages, because many operators and functions already iterate for you. Where iteration does earn its place is with a function that is not [atomic](../../../basics/atomic.md) — one with a side effect, or one that needs to see a whole value at a time. [`each`](../../../ref/each.md) applies such a function to the **values**:

```q
q)d:([Alice: 30; Bob: 25; Mike: 43])
q){show "the value is ", string x} each d;
"the value is 30"
"the value is 25"
"the value is 43"
```

!!! note "Do not reach for `each` when the operator already iterates"

    An atomic function applies through a dictionary on its own, and doing it directly is both shorter and faster. Write `2*d`, not `` {x*2} each d ``.

When the function is not atomic, `each` returns a dictionary with the keys preserved. [`count`](../../../ref/count.md) is a common case, since it must see each value whole:

```q
q)show kids:([Alice: enlist `Bill; Bob: `$(); Mike: `Maggie`Jack`Ellie])
Alice| ,`Bill
Bob  | `symbol$()
Mike | `Maggie`Jack`Ellie
q)count each kids
Alice| 1
Bob  | 0
Mike | 3
```

Iterate over one side on its own by taking it as a plain list with `key` or `value`. The result is then a list, not a dictionary:

```q
q)key d
`Alice`Bob`Mike
q)value d
30 25 43
q){x+1} each value d
31 26 44
```

To visit each key together with its value, apply a binary function with the [each-both](../../../ref/maps.md#each) iterator (`'`):

```q
q){string[x], ": ", string y}'[key d; value d] / or (key d) {...}' value d
"Alice: 30"
"Bob: 25"
"Mike: 43"
```

Filtering a dictionary is a lookup rather than a loop. [`where`](../../../ref/where.md) returns the keys that satisfy a condition, and taking those keys with `#` gives back a dictionary:

```q
q)where d > 28
`Alice`Mike
q)(where d > 28) # d
Alice| 30
Mike | 43
```

### Reverse lookup

Use [`find`](../../../ref/find.md) for a reverse lookup on a dictionary:

```q
q)d:([Alice: 30; Bob: 25; Mike: 43; John: 30])
q)d?25          / find
`Bob
q)d?40          / value not found works as for lists
`               / returns a null of the same type as the first key
q)d?30          / only returns the first match
`Alice
```

You can also use vector operation `=` and keyword [`where`](../../../ref/where.md):

```q
q)where d=25
,`Bob
q)where d=40
`symbol$()
q)where d=30
`Alice`John
```

### Joins

The Join operator [(`,`)](../../../ref/join.md) merges two dictionaries.

Join on dictionaries has upsert semantics for common keys. If a key exists in both dictionaries, the value from the right operand overwrites the value from the left operand. New keys are appended to the end.

Example:

```q
q)([Alice: 30; Bob: 25; Mike: 43]), ([Alice: 10; Bob: 5; John: 30])
Alice| 10
Bob  | 5
Mike | 43
John | 30
```

### Reordering keys

Use [`xcols`](../../../ref/cols.md#xcols) to move the named keys to the front of a dictionary. The remaining keys keep their relative order.

```q
q)d: ([Alice: 30; Bob: 25; Mike: 43])
q)`Mike xcols d
Mike | 43
Alice| 30
Bob  | 25
```

### Null replacement with Coalesce (`^`)

The [`coalesce`](../../../ref/coalesce.md) operator `^` uses upsert semantics to merge two dictionaries, with the right operand prevailing over the left on common keys. The difference from `,` is that null values in the right operand do not prevail over the left.

```q
q)left: ([Alice: 30; Bob: 0N; Mike: 43])
q)right: ([Alice: 10; Bob: 5; Mike: 0N])
q)left ^ right
Alice| 10
Bob  | 5
Mike | 43
```

## Column dictionaries

A dictionary whose value items are all same-length lists is a _column dictionary_. Column dictionaries are the foundation for tables.

Example:

```q
q)show friends:([name:`Alice`Bob`Mike; dob: 1982.09.15 1984.07.05 1990.11.16; sex: "mfm"])
name| Alice      Bob        Mike
dob | 1982.09.15 1984.07.05 1990.11.16
sex | m          f          m
q)count each friends
name| 3
dob | 3
sex | 3
```

A column dictionary looks like a matrix, but you index by a key:

```q
q)friends[`name; 1]
`Bob
q)friends . (`name;1)
`Bob
```

Flip a column dictionary and the result is a [table](tables.md):

```q
q)flip friends
name  dob        sex
--------------------
Alice 1982.09.15 m
Bob   1984.07.05 f
Mike  1990.11.16 m
```

## Step dictionaries

A step dictionary is a dictionary with the sorted attribute applied. When a key is not present, it returns the value associated with the nearest preceding key instead of a null value.

!!! note

    The sorted attribute needs to be applied to the keys of the dictionary, as well as to the dictionary as a whole for it to function as a step dictionary. If the keys are unsorted, q throws `'s-fail` when you try to create a step dictionary.

An as-of join is an example of a step dictionary: it joins the prevailing value to the time field in the join.

Example:

```q
q)d:(00:00:00; 04:00:00; 09:00:00)!`closed`preopen`open
q)ds:`s#d
q)d 06:00:00
`
q)ds 06:00:00
`preopen
```

## Next steps

- See [tables](tables.md), which are lists of dictionaries.
