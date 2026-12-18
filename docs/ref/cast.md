---
title: Cast converts data to another datatype | Reference | kdb+ and q documentation
description: Cast is a q operator that converts a data argument to another datatype.
author: KX Systems, Inc., a subsidiary of KX Software Limited
---
# `$` Cast

_Convert to another datatype_

```syntax
x$y     $[x;y]
```

Where `x` is:

- a **positive short, lower-case letter, or symbol** from the following table, returns `y` cast according to `x`

    ```txt
    1h  "b" `boolean
    2h  "g" `guid
    4h  "x" `byte
    5h  "h" `short
    6h  "i" `int
    7h  "j" `long
    8h  "e" `real
    9h  "f" `float
    10h "c" `char
    12h "p" `timestamp
    13h "m" `month
    14h "d" `date
    15h "z" `datetime
    16h "n" `timespan
    17h "u" `minute
    18h "v" `second
    19h "t" `time
    ```

- a symbol from the list **`` `year`month`mm`week`dd`hh`uu`ss``** and `y` is a temporal type, returns that part of `y` as [tabulated below](#temporal)

- **`0h` or `"*"`**, and `y` is not a string, returns `y` ([Identity](#identity))

- an **upper-case letter** or a **negative short** interprets the value from a string; see [Tok](tok.md)

`$` (Cast) is a [multithreaded primitive](../kb/mt-primitives.md).

## Iteration

Cast is an [atomic function](../basics/atomic.md).

```q
q)12 13 14 15 16 17 18 19h$42
2000.01.01D00:00:00.000000042
2003.07m
2000.02.12
2000.02.12T00:00:00.000
0D00:00:00.000000042
00:42
00:00:42
00:00:00.042

q)(12h;"m";`date)$42
2000.01.01D00:00:00.000000042
2003.07m
2000.02.12

q)(12h;"m";`date)$42 43 44
2000.01.01D00:00:00.000000042
2003.08m
2000.02.14

q)(12h;13 14h)$(42;42 42)
2000.01.01D00:00:00.000000042
(2003.07m;2000.02.12)
```

## Integer

Cast to integer:

```q
q)"i"$10
10i
q)(`int;"i";6h)$10
10 10 10i
q)`int$(neg\)6.1 6.6
6  7
-6 -7
```

## Boolean

Cast to boolean:

```q
q)1h$(neg\)1 0 2
101b
101b
```

Characters are cast to True.

```q
q)" ",.Q.an
" abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ_0123456789"
q)"b"$" ",.Q.an
1111111111111111111111111111111111111111111111111111111111111111b
```

## Byte

```q
q)"x"$3 4 5
0x030405
q)"x"$"abc"
0x616263
```

Casting an integer outside the range 0 to 255 to byte keeps only the low-order byte.

```q
q)"x"$255 256 257 -1
0xff0001ff
```

## Temporal

Use these symbols to extract parts of a temporal value:

- `year` returns the year as an integer
- `month` returns the month as a `month` value
- `mm` returns the month as an integer, where January is `1i`
- `week` returns the `date` that starts the week containing the value. By default, weeks start on Monday; see [`\W`](../basics/syscmds.md#w-week-offset). A date that is already the first day of a week is unchanged.
- `dd` returns the day of the month as an integer, where the 1st is `1i`
- `hh` returns the hour as an integer
- `uu` returns the minute as an integer
- `ss` returns the second as an integer

For example:

```q
q)`hh`uu`ss$03:55:58.11
3 55 58i
q)`year`dd`mm`hh`uu`ss$2015.10.28D03:55:58
2015 28 10 3 55 58i
```

The following table shows which parts you can extract from each temporal [datatype](../basics/datatypes.md).

```txt
          | year | month | mm | week | dd | hh | uu | ss
--------------------------------------------------------
timestamp |  x   |   x   | x  |  x   | x  | x  | x  | x
month     |  x   |   x   | x  |      |    |    |    |
date      |  x   |   x   | x  |  x   | x  |    |    |
datetime  |  x   |   x   | x  |  x   | x  | x  | x  | x
timespan  |      |       |    |      |    | x  | x  | x
minute    |      |       |    |      |    | x  | x  | x
second    |      |       |    |      |    | x  | x  | x
time      |      |       |    |      |    | x  | x  | x

```

!!! detail "Casting to narrower temporal type truncates rather than rounds"

    Such conversions use floor, because day, hour, minute and second are all half-open intervals: they answer "which hour are we in?" and "which millisecond are we in?"

    For example, `"d"$2017.08.23T23:50:12` is `2017.08.23` even though the datetime is closer to `2017.08.24`.

    As a consequence, `.z.t-.z.n` is typically negative.

You can also extract part of a temporal value with arithmetic on its underlying number, for example with the [`mod`](mod.md) keyword:

```q
q)"i"$01:00:00.100 mod 1000                        / milliseconds of a time
100i
q)"i"$mod[;1000]"t"$2000.01.01T12:00:00.500        / milliseconds of a datetime
500i
q)"i"$2014.11.22D17:43:40.123456789 mod 1000000000  / nanoseconds of a timestamp
123456789i
```

## Identity

```q
q)("*";0h)$1
1 1
```

For string values of `y`, see [Tok](tok.md).

## Infinities and beyond

!!! danger "Casting an infinity from a narrower to a wider datatype returns a finite value"

When you cast an integral infinity to a wider type, q reinterprets the same underlying bit pattern. That bit pattern is a legitimate value in the wider type, so the cast returns a finite value.

```q
q)`float$0Wh
32767f
```

!!! tip "To get the infinity of the type of numeric `x`, use `min 0#x`."

----

[Tok](tok.md)
<br>

[Overloads of `$`](overloads.md#dollar)
<br>

_Q for Mortals_
[§7.2 Cast](/q4m3/7_Transforming_Data/#72-cast)
