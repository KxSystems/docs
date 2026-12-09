---
title: covariance and sample covariance | Reference | kdb+ and q documentation
description: cov and scov are q keywords that return, respectively, the covariance and sample covariance of two conforming numeric lists.
---
# `cov`, `scov`

_Covariance_

## `cov`

```syntax
x cov y    cov[x;y]
```

Where `x` and `y` are [conforming](../basics/conformable.md) numeric lists, returns their [covariance](https://en.wikipedia.org/wiki/Covariance "Wikipedia") as a floating-point number. Applies to all numeric data types. Nulls, along with their pairs, are ignored.

```q
q)2 3 5 7 cov 3 3 5 9
4.5
q)t:([]a:2 3 5 7;b:4 3 0 2)
q)exec a cov b from t
-1.8125
```

`cov` is an aggregate function.

For lists without nulls, the function `cov` is equivalent to `{avg[x*y]-avg[x]*avg y}`.

### Domain and range

The following table shows the result type for each combination of the type of `x` (rows) and the type of `y` (columns).
For the character codes of the datatypes, refer to [Datatypes](../basics/datatypes.md).

```txt
    B G X H I J E F C S P M D Z N U V T
----------------------------------------
B | f . f f f f f f f . f f f f f f f f
G | . . . . . . . . . . . . . . . . . .
X | f . f f f f f f f . f f f f f f f f
H | f . f f f f f f f . f f f f f f f f
I | f . f f f f f f f . f f f f f f f f
J | f . f f f f f f f . f f f f f f f f
E | f . f f f f f f f . f f f f f f f f
F | f . f f f f f f f . f f f f f f f f
C | f . f f f f f f f . f f f f f f f f
S | . . . . . . . . . . . . . . . . . .
P | f . f f f f f f f . f f f f f f f f
M | f . f f f f f f f . f f f f f f f f
D | f . f f f f f f f . f f f f f f f f
Z | f . f f f f f f f . f f f f f f f f
N | f . f f f f f f f . f f f f f f f f
U | f . f f f f f f f . f f f f f f f f
V | f . f f f f f f f . f f f f f f f f
T | f . f f f f f f f . f f f f f f f f
```

Range: `f`

`cov` is a [multithreaded primitive](../kb/mt-primitives.md).

## `scov`

_Sample covariance_

```syntax
x scov y    scov[x;y]
```

Where `x` and `y` are conforming numeric lists, returns their [sample covariance](https://en.wikipedia.org/wiki/Covariance#Calculating_the_sample_covariance "Wikipedia") as a float atom.

$$\mathrm{scov}(x,y)=\frac{n}{n-1} \mathrm{cov}(x,y)$$

Nulls, along with their pairs, are ignored. `scov` signals a `type` error where `x+y` is not defined, for example for symbols, or for a char list with a non-float list.

```q
q)2 3 5 7 scov 3 3 5 9
6f
q)t:([]a:2 3 5 7;b:4 3 0 2)
q)exec a scov b from t
-2.416667
```

`scov` is an aggregate function.

The function `scov` is equivalent to `{cov[x;y]*n%-1+n:count[x]-sum null x+y}`, where `n` is the number of pairs without nulls.

### Domain and range

The following table shows the result type for each combination of the type of `x` (rows) and the type of `y` (columns).
For the character codes of the datatypes, refer to [Datatypes](../basics/datatypes.md).

```txt
    B G X H I J E F C S P M D Z N U V T
----------------------------------------
B | f . f f f f f f . . f f f f f f f f
G | . . . . . . . . . . . . . . . . . .
X | f . f f f f f f . . f f f f f f f f
H | f . f f f f f f . . f f f f f f f f
I | f . f f f f f f . . f f f f f f f f
J | f . f f f f f f . . f f f f f f f f
E | f . f f f f f f . . f f f f f f f f
F | f . f f f f f f f . f f f f f f f f
C | . . . . . . . f . . f f f f f f f f
S | . . . . . . . . . . . . . . . . . .
P | f . f f f f f f f . f . . . f f f f
M | f . f f f f f f f . . f . . f f f f
D | f . f f f f f f f . . . f . f f f f
Z | f . f f f f f f f . . . . f f f f f
N | f . f f f f f f f . f f f f f f f f
U | f . f f f f f f f . f f f f f f f f
V | f . f f f f f f f . f f f f f f f f
T | f . f f f f f f f . f f f f f f f f
```

Range: `f`

`scov` is a [multithreaded primitive](../kb/mt-primitives.md).

----

[`var`, `svar`](var.md)
<br>

[Mathematics](../basics/math.md)
