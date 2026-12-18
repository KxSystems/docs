---
title: abs – absolute value | Reference | kdb+ and q documentation
description: abs is a q keyword that returns the absolute value of its argument.
author: KX Systems, Inc., a subsidiary of KX Software Limited
---
# `abs`

_Absolute value_

```syntax
abs x    abs[x]
```

Where `x` is a numeric or temporal, returns the absolute value of `x`. For temporals, `abs` operates on the underlying numeric value. A null `x` returns null.

```q
q)abs -1.0
1f
q)abs 10 -43 0N
10 43 0N
q)abs 1999.01.01          / 365 days before the epoch, 2000.01.01
2000.12.31
q)"j"$1999.01.01 2000.12.31   / the underlying values are opposites
-365 365
```

`abs` is a [multithreaded primitive](../kb/mt-primitives.md).

## Implicit iteration

`abs` is an [atomic function](../basics/atomic.md).

```q
q)abs(10;20 -30)
10
20 30
```

It applies to [dictionaries and tables](../basics/math.md#dictionaries-and-tables).

## Domain and range

The following shows the resulting output (range) type given the input (domain) type of `x`.
For the character codes of the datatypes, see [Datatypes](../basics/datatypes.md).

```txt
domain b g x h i j e f c s p m d z n u v t
range  i . i h i j e f i . p m d z n u v t
```

Range: `ihjefpmdznuvt`

----

[`signum`](signum.md)
<br>

[Mathematics](../basics/math.md)
