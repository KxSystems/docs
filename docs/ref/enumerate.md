---
title: Enumerate | Reference | kdb+ and q documentation
description: Enumerate is a q operator that returns one list as an enumeration of another.
author: KX Systems, Inc., a subsidiary of KX Software Limited
---
# `$` Enumerate

_Return a list as an enumeration of another_

```syntax
x$y    $[x;y]
```

Where

- `x` is a symbol atom naming a global variable `d`
- `d` is a list of distinct items (`d~distinct d`)
- `y` is a list, all of whose items are in `d`

returns `y` as an enumeration of `d`, using `x` as the name of the enumeration domain.

For example:

```q
q)d:`a`b`c
q)y:`a`b`c`b`a`b`c`c`c`c`c`c`c
q)show e:`d$y;
`d$`a`b`c`b`a`b`c`c`c`c`c`c`c
```

The enumeration stores indices into `d`, so it needs less space.

```q
q)"i"$e
0 1 2 1 0 1 2 2 2 2 2 2 2i
```

Changing a value in `d` changes the corresponding values in the enumeration. The indices that back `e` stay the same.

```q
q)d[0]:`o
q)e
`d$`o`b`c`b`o`b`c`c`c`c`c`c`c
q)"i"$e
0 1 2 1 0 1 2 2 2 2 2 2 2i
```

To get `x` and `y` back from `e`:

```q
q)key e
`d
q)value e
`o`b`c`b`o`b`c`c`c`c`c`c`c
```

!!! tip "Make sure all items of `y` are in `d`"

    If any item of `y` is not in `d`, Enumerate signals a `cast` error.

In this example, `` `c`` is not in `x`:

```q
q)y:`a`b`c`b`a`b`c`c`c`c`c`c`c
q)x:`a`b
q)`x$y
'cast
```

To add items to the domain, use [`?` Enum Extend](enum-extend.md) instead of `$`.


## Errors

error | cause
------|--------------------------
cast  | item/s of `y` not in `d`

----

[Enum Extend](enum-extend.md),
[Enumeration](enumeration.md),
[`$` dollar](overloads.md#dollar)
<br>

[Enumerations](../basics/enumerations.md)
<br>

_Q for Mortals_
[§7.5 Enumerations](/q4m3/7_Transforming_Data/#75-enumerations) ,
[§8.5 Foreign Keys and Virtual Columns](/q4m3/8_Tables/#85-foreign-keys-and-virtual-columns)
