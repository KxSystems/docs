---
title: exp, xexp – raise to a power | Reference | kdb+ and q documentation
description: exp and xexp are q keywords. exp raises e to the power of its argument; xexp raises its left argument to the power of its right.
author: KX Systems, Inc., a subsidiary of KX Software Limited
---
# `exp`, `xexp`

_Raise to a power_

## `exp`

_Raise $e$ to a power_

```syntax
exp x     exp[x]
```

Where

- `x` is numeric
- $e$ is the base of natural logarithms

returns as a float $e^x$, or null if `x` is null.

```q
q)exp 1
2.718282

q)exp 0.5
1.648721

q)exp -4.2 0 0.1 0n 0w
0.01499558 1 1.105171 0n 0w

q)exp 00:00:00 00:00:12 12:00:00
1 162754.8 0w
```

`exp` is a [multithreaded primitive](../kb/mt-primitives.md).

### Implicit iteration

`exp` is an [atomic](../basics/atomic.md) function.
It applies to [dictionaries and tables](../basics/math.md#dictionaries-and-tables).

```q
q)exp(1;2 3)
2.718282
7.389056 20.08554

q)kt:`k xkey update k:`abc`def`ghi from t:flip d:`a`b!(10 -21 3;4 5 -6)

q)exp d
a| 22026.47 7.58256e-10 20.08554
b| 54.59815 148.4132    0.002478752

q)exp t
a           b
-----------------------
22026.47    54.59815
7.58256e-10 148.4132
20.08554    0.002478752

q)exp kt
k  | a           b
---| -----------------------
abc| 22026.47    54.59815
def| 7.58256e-10 148.4132
ghi| 20.08554    0.002478752
```

### Domain and range

The following shows the resulting output (range) type given the input (domain) type of `x`.
For the character codes of the datatypes, refer to [Datatypes](../basics/datatypes.md).

```txt
domain b g x h i j e f c s p m d z n u v t
range  f . f f f f f f f . f f f z f f f f
```

Range: `fz`

## `xexp`

_Raise x to a power_

```syntax
x xexp y    xexp[x;y]
```

Where `x` and `y` are numeric, returns $x^y$ as a float.
The result is null if `x` or `y` is null, or if `x` is negative and `y` is not a whole number.

```q
q)2 xexp 8
256f

q)-2 2 xexp .5
0n 1.414214

q)-2 -8 xexp 3
-8 -512f

q)1.5 xexp -4.2 0 0.1 0n 0w
0.1821448 1 1.04138 0n 0w
```

!!! warning "Floating-point precision"

    `xexp` computes the result in floating point. Where `y` is an integer, the result can differ in the last digits from `prd y#x`.

    ```q
    q)\P 0
    q)1.1 xexp 100
    13780.612339822381
    q)prd 100#1.1
    13780.612339822379
    q)\P 7
    ```

`xexp` is a [multithreaded primitive](../kb/mt-primitives.md).

### Implicit iteration

`xexp` is an [atomic](../basics/atomic.md) function.
It applies to [dictionaries and tables](../basics/math.md#dictionaries-and-tables).

```q
q)3 xexp(1;2 3)
3f
9 27f

q)kt:`k xkey update k:`abc`def`ghi from t:flip d:`a`b!(10 -21 3;4 5 -6)

q)3 xexp d
a| 59049 9.559907e-11 27
b| 81    243          0.001371742

q)3 xexp kt
k  | a            b
---| ------------------------
abc| 59049        81
def| 9.559907e-11 243
ghi| 27           0.001371742
```

### Domain and range

The following table shows the result type for each combination of the type of `x` (rows) and the type of `y` (columns).
For the character codes of the datatypes, refer to [Datatypes](../basics/datatypes.md).

```txt
xexp| b g x h i j e f c s p m d z n u v t
----| -----------------------------------
b   | f . f f f f f f . . . . . . . . . .
g   | . . . . . . . . . . . . . . . . . .
x   | f . f f f f f f . . . . . . . . . .
h   | f . f f f f f f . . . . . . . . . .
i   | f . f f f f f f . . . . . . . . . .
j   | f . f f f f f f . . . . . . . . . .
e   | f . f f f f f f . . . . . . . . . .
f   | f . f f f f f f . . . . . . . . . .
c   | . . . . . . . . . . . . . . . . . .
s   | . . . . . . . . . . . . . . . . . .
p   | . . . . . . . . . . . . . . . . . .
m   | . . . . . . . . . . . . . . . . . .
d   | . . . . . . . . . . . . . . . . . .
z   | . . . . . . . . . . . . . . . . . .
n   | . . . . . . . . . . . . . . . . . .
u   | . . . . . . . . . . . . . . . . . .
v   | . . . . . . . . . . . . . . . . . .
t   | . . . . . . . . . . . . . . . . . .
```

Range: `f`

----

[`log`, `xlog`](log.md)
