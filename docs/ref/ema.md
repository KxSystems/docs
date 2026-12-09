---
title: Exponential moving average | Reference | kdb+ and q documentation
description: ema is a q keyword that returns the exponential moving average of its arguments.
author: KX Systems, Inc., a subsidiary of KX Software Limited
---
# `ema`

_Exponential moving average_

```syntax
x ema y    ema[x;y]
```

Where

- `y` is a long or float list
- `x` is a numeric atom or list of length `count y`

returns the [exponentially weighted moving averages](https://en.wikipedia.org/wiki/Moving_average#Exponential_moving_average "Wikipedia") (EWMA) of `y`, also known as the _exponential moving average_ (EMA), with `x` as the smoothing parameter.

For a result `r` and an atom `x`, `r[0]` is `y[0]`, and each later item `r[i]` is `(x*y[i])+(1-x)*r[i-1]`.

`ema` is a uniform function.

The following example shows an impulse response with a decay of &frac13;.

```q
q)ema[1%3;1,10#0]
1 0.6666667 0.4444444 0.2962963 0.1975309 0.1316872 0.0877915 0.05852766 0.03901844 0.02601229 0.01734153
```

The following example calculates a 10-day EMA of a price series, as in the StockCharts article [Moving averages – simple and exponential](https://chartschool.stockcharts.com/table-of-contents/technical-indicators-and-overlays/technical-overlays/moving-averages-simple-and-exponential). The smoothing parameter for an EMA over $N$ points is $\frac{2}{1+N}$.

```q
q)p:22.27 22.19 22.08 22.17 22.18 22.13 22.23 22.43 22.24 22.29 22.15 22.39 22.38 22.61 23.36 24.05 23.75 23.83 23.95 23.63 23.82 23.87 23.65 23.19 23.1 23.33 22.68 23.1 22.4 22.17
q)(2%1+10)ema p
22.27 22.25545 22.22355 22.21382 22.20767 22.19355 22.20017 22.24196 22.2416 22.2504 22.23215 22.26085 22.28251 22.34206 22.52714 22.80402 22.97602 23.13129 23.28014 23.34375 23.43034 23.51028 23.53568 23.47283 23.40505 23.3914 23.26206 23.23259 23.08121 22.91554
```

A null in `y` makes that item and all later items of the result null.

```q
q)ema[0.5;1 2 0N 4]
1 1.5 0n 0n
```

Other numeric types of `y` signal a `rank` error, so convert them to float first.

```q
q)ema[0.5;1 2 4i]
'rank
  [0]  ema[0.5;1 2 4i]
       ^
q)ema[0.5;"f"$1 2 4i]
1 1.5 2.75
```

----

[`avg`, `avgs`, `mavg`, `wavg`](avg.md)
<br>

[Mathematics](../basics/math.md)

