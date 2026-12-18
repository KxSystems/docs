---
title: Find | Reference | kdb+ and q documentation
description: Find is a q operator that finds the first occurrence of an item in a list.
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: find, kdb+, q, query, search
---
# `?` Find

_Find the first occurrence of an item in a list_

```syntax
x?y   ?[x;y]
```

Where `x` is a list or a null, returns for

- **atom** `y`, the smallest index of `y`
- **list** `y`, the smallest index of each item of `y`

Where `y` or an item of it is not found in `x`, the result is `count x`, the smallest integer that is not an index of `x`. Comparisons are exact and are not subject to [comparison tolerance](../basics/precision.md).

```q
q)w:10 -8 3 5 -1 2 3
q)w?-8
1
q)w[1]
-8
q)w?3              / the first occurrence of 3
2
q)w?17             / not found
7
q)w[7]
0N
q)"abcde"?"d"
3
```

`?` (Find) is a [multithreaded primitive](../kb/mt-primitives.md).

## Type-specific

Find is type-specific relative to `x`. Where `x` is a

- **simple list** and `y` is a list whose atoms are all the same type as `x` and whose first item is a list, the result corresponds to `y` item by item. That is, Find is right-atomic.

    ```q
    q)rt:(10 5 -1;-8;3 17)
    q)i:w?rt
    q)i
    0 3 4
    7
    2 7
    q)w[i]
    10 5 -1
    0N
    3 0N
    ```

    If the first item of `y` is an atom, Find signals a `type` error.

- **list of lists** and `y` is a **simple list**, items of `x` are matched with the whole of `y`.

    ```q
    q)u:("abcde";10 2 -6;(2 3;`ab))
    q)u?10 2 -6
    1
    q)u?"abcde"
    0
    ```

- **list of lists** and `y` is a **mixed list**, items of `x` are matched with items of `y`.

    ```q
    q)u?(2 3;`ab)
    3 3
    ```

    In this case Find matches items of `x` with `2 3` and `` `ab ``, not with ``(2 3;`ab)``.

The rank of `y` should match the rank of the items of `x`.

## Rank-sensitive

`x?y` cannot deal with a mixed-rank `x`. If the rank of `x` is _n_, `x?y` looks for objects of rank _n_-1.

```q
q)2 3?2 3#til 6           / looks for rank 0 objects
2 2 0
1 2 2
q)(0 1 2;4 5)?2 3#til 6   / looks for rank 1 objects
0 2
```

To find ``(2 3;`ab)`` in `u`, match it against each item:

```q
q)f:{where x~\:y}
q)f[u;(2 3;`ab)]
,2
```

## Searching tables

Where `x` is a table, `y` must be a compatible record (dictionary or list) or table. That is, each column of `x`, paired with the corresponding item of `y`, must be valid arguments of Find.

```q
q)sp:([]s:`s1`s1`s1`s1`s4`s1`s2`s2`s3`s4`s4`s4;p:`p1`p2`p3`p4`p5`p6`p1`p2`p2`p2`p4`p5;qty:300 200 400 200 100 100 300 400 200 200 300 400)
q)sp?(`s1;`p4;200)
3
q)sp?`s`p`qty!(`s2;`p5;450)   / not found
12
```

## Implicit Find

Find is implicit in the definitions of [`except`](except.md), [`in`](in.md), [`within`](within.md) and dictionary lookup.

----

[`bin`, `binr`](bin.md),
[`in`](in.md),
[`?` overloads](overloads.md#query)
