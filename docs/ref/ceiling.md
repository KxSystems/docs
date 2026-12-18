---
title: ceiling | Reference | kdb+ and q documentation
description: ceiling is a q keyword that returns the least integer greater than or equal to its numeric argument.
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: ceiling, kdb+, math, mathematics, minimum, q
---
# `ceiling`

_Round up_

```syntax
ceiling x      ceiling[x]
```

Returns the least integer greater than or equal to boolean, byte, char, or numeric `x`. Short, int, and long arguments are returned unchanged; a boolean, byte, or char returns an int.

```q
q)ceiling -2.1 0 2.1
-2 0 3
q)ceiling 01b
0 1i
```

The result of `ceiling` on a real or float is a long. Values outside the range of a long return a null.

```q
q)ceiling 2.5 0n
3 0N
q)ceiling 1e20
0N
```

`ceiling` is a [multithreaded primitive](../kb/mt-primitives.md).

## Implicit iteration

`ceiling` is an [atomic function](../basics/atomic.md).

```q
q)ceiling(1.2;3.4 5.6)
2
4 6

q)ceiling`a`b!(1.2;3.4 5.6)
a| 2
b| 4 6

q)ceiling([]a:1.2 3.4;b:5.6 7.8)
a b
---
2 6
4 8
```

## Prior to V3.0

Prior to V3.0, `ceiling` 

-    used [comparison tolerance](../basics/precision.md#comparison-tolerance)
-    accepted datetime (Since V3.0, use `"d"$23:59:59.999+` instead.)

```q
q)ceiling 2 + 10 xexp -12 -13
3 2

q)ceiling 2010.05.13T12:30:59.999 /type error since V3.0
2010.05.14
q)"d"$23:59:59.999+ 2010.05.13T12:30:59.999
2010.05.14
```

## Domain and range

The following shows the resulting output (range) type given the input (domain) type of `x`.
For the character codes of the datatypes, refer to [Datatypes](../basics/datatypes.md).

```txt
domain b g x h i j e f c s p m d z n u v t
range  i . i h i j j j i . . . . . . . . .
```

----

[`floor`](floor.md)
<br>

[Mathematics](../basics/math.md)
