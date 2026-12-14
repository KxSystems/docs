---
title: Not Equal | Reference | kdb+ and q documentation
description: Not Equal is a q operator that flags where its arguments have different values.
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: compare, equal, kdb+, q
---
# `<>` Not Equal

_Flag where values differ_

```syntax
x<>y    <>[x;y]
```

Where `x` and `y` are [conformable](../basics/conformable.md), returns `1b` where the items of `x` and `y` are not equal, and `0b` elsewhere.

`<>` is an [atomic](../basics/atomic.md) binary operator.

```q
q)(3;"a")<>(2 3 4;"abc")
101b
011b
```

---
 
[Equal `=`](equal.md)
<br>
 
[Comparison](../basics/comparison.md)
<br>
 
_Q for Mortals_: [§4.3.1 Equality = and Inequality <>](/q4m3/4_Operators/#431-equality-and-disequality)
