---
title: Equal | Reference | kdb+ and q documentation
description: Equal is a q operator that flags where its arguments are equal.
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: equal, kdb+, q
---
# `=` Equal

_Flag where two values are equal_

```syntax
x=y    =[x;y]
```

Returns `1b` where the atoms of `x` and `y` are equal.

```q
q)(3;"a")=(2 3 4;"abc")
010b
100b
```

Equal is an [atomic function](../basics/atomic.md).

----

[Not Equal `<>`](not-equal.md)
<br>
 
[Comparison](../basics/comparison.md)
<br>
 
_Q for Mortals_: [§4.3.1 Equality = and Inequality <>](/q4m3/4_Operators/#431-equality-and-disequality)
