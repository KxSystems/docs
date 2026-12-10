---
title: floor | Reference | kdb+ and q documentation
description: floor is a q keyword that returns the greatest integer less than or equal to its argument.
author: Stephen taylor
keywords: floor, kdb+, math, mathematics, maximum, q
---

# `floor`

_Round down_

```syntax
floor x    floor[x]
```

Returns the greatest integer less than or equal to numeric `x`.

```q
q)floor -2.1 0 2.1
-3 0 2
q)floor 1.5 -1.5e
1 -2
```

Short and int arguments are returned unchanged.
For chars and symbols, `floor` is the same as [`lower`](lower.md).

```q
q)floor "aB"
"ab"
q)floor `Ab
`ab
```

`floor` signals an error on a datetime. To get its date, use `"d"$`.

```q
q)floor 2009.10.03T13:08:00.222
'use "d"$
  [0]  floor 2009.10.03T13:08:00.222
       ^
q)"d"$2009.10.03T13:08:00.222
2009.10.03
```

`floor` is a [multithreaded primitive](../kb/mt-primitives.md).

## Implicit iteration

`floor` is an [atomic function](../basics/atomic.md).

```q
q)floor(1.2;3.4 5.6)
1
3 5

q)floor`a`b!(1.2;3.4 5.6)
a| 1
b| 3 5

q)floor([]a:1.2 3.4;b:5.6 7.8)
a b
---
1 5
3 7
```

## Prior to V3.0

Prior to V3.0, `floor`

- used [comparison tolerance](../basics/precision.md#comparison-tolerance)
- accepted datetime (Since V3.0, use `"d"$` instead.)

```q
q)floor 2 - 10 xexp -12 -13
1 2

q)floor 2009.10.03T13:08:00.222  /type error since V3.0
2009.10.03
q)"d"$2009.10.03T13:08:00.222
2009.10.03
```

## Domain and range

The following shows the resulting output (range) type given the input (domain) type of `x`.
For the character codes of the datatypes, refer to [Datatypes](../basics/datatypes.md).

```txt
domain: b g x h i j e f c s p m d z n u v t
range:  . . . h i j j j c s . . . . . . . .
```

Range: `hijcs`

----

[`ceiling`](ceiling.md),
[`lower`](lower.md)
<br>

[Mathematics](../basics/math.md)
