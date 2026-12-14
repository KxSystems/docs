---
title: Enkey, Unkey | Reference | kdb+ and q documentation
description: Enkey and Unkey are q operators that convert a simple table to a keyed table and back.
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: bang, enkey, kdb+, keyed table, q, table, Unkey
---
# `!` Enkey, Unkey

_Simple to keyed table and back_

## `!` Enkey

_Make a keyed table from a simple table_

```syntax
i!t    ![i;t]
```

Where

- `i` is a positive integer
- `t` is a simple table, or a file symbol of one

returns `t` with the first `i` columns as its key.

```q
q)t:([]a:1 2 3;b:10 20 30;c:`x`y`z)
q)2!t
a b | c
----| -
1 10| x
2 20| y
3 30| z
```

## `!` Unkey

_Remove the keys from a table_

```syntax
0!t    ![0;t]
```

Where `t` is a keyed table, or a file symbol of one, returns `t` as a simple table, with no keys.

```q
q)t:([a:1 2 3]b:10 20 30;c:`x`y`z)
q)0!t
a b  c
------
1 10 x
2 20 y
3 30 z
```

## Amending in place

For both Enkey and Unkey, if `t` is the name of a table as a symbol, `!` amends the table in place and returns the name.

```q
q)t:([a:1 2 3]b:10 20 30;c:`x`y`z)
q)0!`t
`t
q)t
a b  c
------
1 10 x
2 20 y
3 30 z
```

----

[`key`](key.md)
<br>

[`keys`](keys.md),
[`xkey`](keys.md#xkey)
<br>

[`!` bang](overloads.md#bang) overloads
<br>

[Tables](../kb/faq.md)
