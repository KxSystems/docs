---
title: inter – intersection | Reference | kdb+ and q documentation
description: inter is a q keyword that returns the intersection of two lists or dictionaries.
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: inter, intersection, kdb+, q, select
---
# `inter`

_Intersection of two lists or dictionaries_

```syntax
x inter y    inter[x;y]
```

Where `x` and `y` are lists or dictionaries, uses the result of `x in y` to return items or entries from `x`. This is equivalent to set intersection only if the items of `x` are unique. If `x` contains duplicated items that are also found in `y`, they remain duplicated in the result.

```q
q)1 3 4 2 inter 2 3 5 7 11
3 2
q)1 2 3 1 4 inter 4 1 4
1 1 4
```

With dictionaries, `inter` returns the values of `x` that are also values of `y`.

```q
q)show x:(`a`b)!(1 2 3;`x`y`z)
a| 1 2 3
b| x y z
q)show y:(`a`b`c)!(1 2 3;2 3 5;`x`y`z)
a| 1 2 3
b| 2 3 5
c| x y z
q)x inter y
1 2 3
x y z
```

With simple tables, `inter` returns the rows of `x` that are also rows of `y`.

```q
q)show x:([]a:`x`y`z`t;b:10 20 30 40)
a b
----
x 10
y 20
z 30
t 40
q)show y:([]a:`y`t`x;b:50 40 10)
a b
----
y 50
t 40
x 10
q)x inter y
a b
----
x 10
t 40
```

----

[`in`](in.md), [`within`](within.md)
<br>

[Selection](../basics/by-topic.md#selection)
