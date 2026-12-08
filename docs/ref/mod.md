---
title: mod | Reference | kdb+ and q documentation
description: mod is a q keyword that returns the modulus of a number.
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: kdb+, math, mathematics, modulus, q
---
# `mod`

_Modulus_

```syntax
x mod y    mod[x;y]
```

Where `x` and `y` are numeric, returns the remainder of `x%y`.
The result has the same sign as `y`.

```q
q)-3 -2 -1 0 1 2 3 4 mod 3
0 1 2 0 1 2 0 1

q)7 mod 2 3 4
1 1 3

q)-7 7 mod/:\:-2.5 -2 2 2.5
-2   -1 1 0.5
-0.5 -1 1 2
```

`mod` is a [multithreaded primitive](../kb/mt-primitives.md).

## Implicit iteration

`mod` is an [atomic function](../basics/atomic.md).

```q
q)(10;20 30)mod(7 13;-12)
3  10
-4 -6
```

It applies to [dictionaries and keyed tables](../basics/math.md#dictionaries-and-tables).

```q
q)kt:`k xkey update k:`abc`def`ghi from t:flip d:`a`b!(10 -21 3;4 5 -6)

q)d mod 5
a| 0 4 3
b| 4 0 4

q)5 mod d
a| 5 -16 2
b| 1 0   -1

q)kt mod 5
k  | a b
---| ---
abc| 0 4
def| 4 0
ghi| 3 4
```

## Domain and range

The following table shows the result type for each combination of the type of `x` (rows) and the type of `y` (columns).
For the character codes of the datatypes, refer to [Datatypes](../basics/datatypes.md).

```txt
    b g x h i j e f c s p m d z n u v t
----------------------------------------
b | i . i i i j e f . . p m d z n u v t
g | . . . . . . . . . . . . . . . . . .
x | i . i i i j e f . . p m d z n u v t
h | i . i i i j e f . . p m d z n u v t
i | i . i i i j e f . . p m d z n u v t
j | j . j j j j e f . . p m d z n u v t
e | f . f f f f f f f . f f z z f f f f
f | f . f f f f f f f . f f z z f f f f
c | . . . . . . . f . . p m d z n u v t
s | . . . . . . . . . . . . . . . . . .
p | n . n n n n n f n . . . . . . . . .
m | i . i i i i i f i . . . . . . . . .
d | i . i i i i i . i . . . . . . . . .
z | f . f f f f f f f . . . . . . . . .
n | n . n n n n n f n . . . . . . . . .
u | u . u u u u u f u . . . . . . . . .
v | v . v v v v v f v . . . . . . . . .
t | t . t t t t t f t . . . . . . . . .
```

Range: `defijmnptuvz`

----

[`%` Divide](divide.md), [`div`](div.md), [`reciprocal`](reciprocal.md)
<br>

[Mathematics](../basics/math.md)
<br>

_Q for Mortals_: [§4.8.1 Integer Division `div` and Modulus `mod`](/q4m3/4_Operators/#481-integer-division-div-and-modulus-mod)
