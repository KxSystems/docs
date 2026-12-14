---
title: Precision | Reference | kdb+ and q documentation
description: Floats are binary approximations to real numbers, so q compares them with a tolerance; this page explains float precision and comparison tolerance.
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: comparison, float, precision, tolerance
---
# Precision

## Float precision

Floats (known as _doubles_ in other programming languages) are binary rational approximations of real numbers, which makes their precision a complex issue. If you are concerned with precision, set [`\P 0`](syscmds.md#p-precision) before you do anything else. It shows what is really happening with your data.

Because the binary representation of floating-point numbers has finite accuracy, the last decimal digit of a float is not reliable. This is not peculiar to kdb+.

```q
q)\P 0
q)1%3
0.33333333333333331
```

Efficient algorithms for complex calculations such as `log` and `sin` introduce imprecision, and even basic calculations raise issues of rounding. The IEEE floating-point specification addresses many such issues, but the topic is complex.

q takes this into account in its implementation of the equality operator [`=`](comparison.md), which you should read as “tolerantly equal.” Roughly speaking, this means that the difference is small relative to an acceptable representation error. As a result, the following holds:

```q
q)r7:1%7
q)sum 7#r7
0.99999999999999978
q)1.0=sum 7#r7
1b
```

Only zero is tolerantly equal to zero, so you can test any two numbers for strict equality with `0=x-y`. For example:

```q
q)0=1.0-sum 7#r7
0b
```

The following example appears inconsistent with this, but it is not:

```q
q)r3:1%3
q)1=r3+r3+r3
1b
q)0=1-r3+r3+r3
1b
```

The quantity `r3+r3+r3` is exactly 1.0. This comes from the IEEE specification, not from q, and relates to the rounding conventions for binary floating-point operations.

The `=` operator uses tolerant equality. [Not all primitives do.](#use)

```q
q)96.100000000000009 = 96.099999999999994
1b
q)0=96.100000000000009-96.099999999999994
0b
q)deltas 96.100000000000009 96.099999999999994
96.100000000000009 -1.4210854715202004e-14
q)differ 96.100000000000009 96.099999999999994
10b
q)96.100000000000009 96.099999999999994 ? 96.099999999999994
1
q)group 96.100000000000009 96.099999999999994
96.100000000000009| 0
96.099999999999994| 1
```

!!! note "Not transitive"

    Tolerant equality does not obey transitivity:

    ```q
    q)a:96.099999999999994
    q)b:96.10000000001
    q)c:96.10000000002
    q)a
    96.099999999999994
    q)b
    96.100000000009999
    q)c
    96.100000000020003
    q)a=b
    1b
    q)b=c
    1b
    q)a=c
    0b
    ```

The moral is to think of floats as “fuzzy” real values. Never use them as keys, or where you require precise equality, for example in `group` or `?`.

For an in-depth exposition of these issues, see David Goldberg’s [“What Every Computer Scientist Should Know About Floating-Point Arithmetic”](https://docs.oracle.com/cd/E19957-01/806-3568/ncg_goldberg.html).

### Q SIMD sum

The Linux 64-bit builds of kdb+ have a faster SIMD [`sum`](../ref/sum.md) implementation that uses SSE. Because floating-point addition is not associative, its results can differ from those of the direct implementation.

Consider the task of calculating the sum of `1e-10*til 10000000`.

With [`\P 0`](syscmds.md#p-precision), the SIMD code is equivalent to:

```q
q){x+y}over{x+y}over 0N 8#1e-10*til 10000000
4999.9995000000017
```

The direct code yields:

```q
q){x+y}over 1e-10*til 10000000
4999.9994999999635
```

The difference arises because the order of addition differs.

The left-to-right order is not more correct than any other: reversing the order of the elements also changes the result:

```q
q){x+y}over reverse 1e-10*til 10000000
4999.9995000000026
```

To sum numbers with the greatest precision, use a suitable algorithm, such as those discussed in [“Accurate floating point summation”](https://people.eecs.berkeley.edu/~demmel/AccurateSummation.pdf) by Demmel et al.

## Comparison tolerance

Comparison tolerance is the precision with which two numbers are determined to be equal. It applies only where one or both are finite floating-point numbers, that is, types real, float, and datetime (see [Dates](#dates)). It allows for the fact that such numbers may be approximations to the exact values. Comparisons of any other numbers are exact.

Formally, there is a _comparison tolerance_ `t` such that if `x` or `y` is a finite floating-point number, then `x=y` is 1 if the magnitude of `x-y` does not exceed `t` times the larger of the magnitudes of `x` and `y`. `t` is 2<sup>-43</sup> and you cannot change it. In practice, the implementation is an efficient approximation to this test.

A non-zero value cannot equal 0, because for any non-zero `x`, the magnitude of `x` is greater than `t` times the magnitude of `x`. Thus `0=a-b` tests for strict equality between `a` and `b`.

Comparison tolerance is not transitive, and can cause problems for [Find](../ref/find.md) and [`distinct`](../ref/distinct.md). Do not use floats as database keys.

For example, with `\P 0`:

```q
q)t:2 xexp -43   / comparison tolerance

q)a:1e12
q)a=a-1          / a is not equal to a-1
0b
q)t*a            / 1 is greater than t*a
0.11368683772161603

q)a:1e13
q)a=a-1          / a equals a-1
1b
q)t*a            / 1 is less than t*a
1.1368683772161603
q)0=a-(a-1)      / a is not strictly equal to a-1
0b
```

To see how this works, first use [`\P`](syscmds.md#p-precision) to set the print precision so that all digits of floating-point numbers are displayed.

```q
\P 18
```

The result of the following computation is mathematically 1.0, but the computed value is different because the addend 0.001 cannot be represented exactly as a floating-point number.

```q
q)x: 0                  / initialize x to 0
q)do[1000;x+:.001]      / increment x one thousand times by 0.001
q)x                     / the resulting x is not quite 1.000
1.0000000000000007
q)x=1                   / does x equal 1?
1b
```

The expression `x = 1` has the value `1b`, so `x` is tolerantly equal to 1. Similarly, two distinct floating-point values `x` and `y` for which `x = y` is 1 are _tolerantly equal_. Formally, two non-zero values $a$ and $b$ are tolerantly equal if:

$|a-b| ≤ E × max(|a|, |b|)$

where $E$ is the comparison tolerance. In practice, the implementation is an efficient approximation to this test. According to this inequality, no non-zero value is tolerantly equal to 0: if `a=0` is 1 then `a` must be 0. To see this, substitute 0 for $b$ and the inequality becomes:

$| a | ≤ E ×| a |$

which, since $E$ is less than 1, can hold only if `a` is 0.

### Use

Besides Equal, comparison tolerance is used in the operators:

`=` `<` `<=` `>=` `>` `~`

`differ` `within`

And prior to V3.0

`floor` `ceiling`

The iterators [Converge, Do and While](../ref/accumulators.md#unary-values) also use it.

Other keywords that test for equality do _not_ use it:

`?`

`distinct` `except` `group` `in` `inter` `union` `xgroup`

Sort keywords: `asc` `desc` `iasc` `idesc` `rank` `xasc` `xdesc`

### Examples

```q
q)a:1f
q)b:a-10 xexp -13
```

In the following examples, `b` is treated as equal to `a`, which is 1:

```q
q)a=b
1b
q)a~b
1b
q)a>b
0b
q)floor b /before V3.0, returned 1
0
```

In the following examples, `b` is treated as not equal to `a`:

```q
q)(a,a)?b
2
q)(a,a) except b
1 1f
q)distinct a,b
1 0.99999999999989997
q)group a,b
1                  | 0
0.99999999999989997| 1
q)iasc a,b
1 0
```

### Dates

The datetime type is based on float, and hence uses comparison tolerance, for example:

```q
q)a:2000.01.02 + sum 1000#1%86400     / add 1000 seconds to a date
q)a
2000.01.02T00:16:40.000
q)b:2000.01.02T00:16:40.000           / enter same datetime
q)a=b                                 / values are tolerantly equal
1b
q)0=a-b                               / but not strictly equal
0b
```

The other temporal types, including the timestamp and timespan types introduced in V2.6, are based on int or long. They do not use comparison tolerance, and are therefore appropriate for database keys.

----

:fontawesome-regular-hand-point-right: 
[Comparison](comparison.md),
[`differ`](../ref/differ.md),
[Match](../ref/match.md)
