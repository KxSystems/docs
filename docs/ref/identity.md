---
title: Identity, Null | Reference | kdb+ and q documentation
description: Identity is a q operator that returns its argument unchanged. Null is a generic null value.
author: KX Systems, Inc., a subsidiary of KX Software Limited
---
# Identity, Null

When the generic null is applied to another value, it is the Identity function.

Indexing with the generic null has the same effect.


## `::` Identity

_Return a value unchanged_


### Applying null to a value

```syntax
(::) x     ::[x]
```

Where `x` is any value, returns `x`.

```q
q)(::)1
1
```

Apply multiple functions to the same data, with one of the operations as “do nothing”:

```q
q)(::;avg)@\:1 2 3
1 2 3
2f
```


### Applying a value to null

```syntax
x ::      x[::]
```

Indexing with `::` also returns the value unchanged.

```q
q)1 2 3 ::
1 2 3
```

You can use `::` in variants of this for amends, for example:

```q
q)@[til 10;(::;2 3);2+]
2 3 6 7 6 7 8 9 10 11
```

When prefix notation is used, `x` does not have to be an applicable value.

```q
q)q:3[::]       / not an applicable value
'type
  [0]  q:3[::]
         ^
q)q:3 ::
q)q~3
1b
```


## `::` Null

q does not have a dedicated null type. Instead, `::` denotes a generic null value. For example, functions that ‘return no value’, actually return `::`.

```q
q)enlist {1;}[]
::
```

!!! tip "The example uses `enlist` to force display of a null result. q doesn't display a pure `::`."

When a unary function is called with no arguments, `::` is passed in.

```q
q)enlist {x}[]
::
```

!!! tip "Use `::` to prevent a mixed list changing type."

Since `::` has a type for which no vector variant exists, it is useful to prevent a mixed list from being coerced into a vector when all items happen to be of the same type. (This is important when you need to preserve the ability to add non-conforming items later.)

```q
q)x:(1;2;3)
q)x,:`a
'type
```

but

```q
q)x:(::;1;2)
q)x,:`a  / ok
```

----


[`null`](null.md)
