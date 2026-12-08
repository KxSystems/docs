---
title: next, prev, xprev – immediate or near neighbors of the items of a list | Reference | kdb+ and q documentation
description: next, prev, and xprev are q keywords that return the immediate or near neighbors of the items of a list.
author: KX Systems, Inc., a subsidiary of KX Software Limited
---
# `next`, `prev`, `xprev`

_Immediate or near neighbors_

<style>.epigraph{float: right; font-size: .985em; margin-left: 2em;}</style>

What if just under this layer of life you could<br>
find the old one, moving forward just the same,<br>
and just above, what’s yet to come<br>
— Emily Berry, _Unexhausted Time_
{: .epigraph}

## `next`

_Next items in a list_

```syntax
next x      next[x]
```

Where `x` is a list or table, for each item in `x`, returns the next item.

For the last item, `next` returns a null if `x` is a vector; otherwise, it returns an empty list.
For a table, the last row is null.

```q
q)next 2 3 5 7 11
3 5 7 11 0N
q)next (1 2;"abc";`ibm)
"abc"
`ibm
`long$()
```

Duration of a quote:

```q
q)quote:([]sym:`a`b`a`b;time:09:30:00 09:30:01 09:30:03 09:30:07)
q)update dur:(next time)-time by sym from quote
sym time     dur
---------------------
a   09:30:00 00:00:03
b   09:30:01 00:00:06
a   09:30:03
b   09:30:07
```

`next` is a uniform function.

## `prev`

_Immediately preceding items in a list_

```syntax
prev x     prev[x]
```

Where `x` is a list or table, for each item, returns the previous item.

For the first item, `prev` returns a null if `x` is a vector; otherwise, it returns an empty list.
For a table, the first row is null.

```q
q)prev 2 3 5 7 11
0N 2 3 5 7
q)prev (1 2;"abc";`ibm)
`long$()
1 2
"abc"
```

Shift the times in a table:

```q
q)update time:prev time by sym from quote
sym time
------------
a
b
a   09:30:00
b   09:30:01
```

`prev` is a uniform function.

## `xprev`

_Nearby items in a list_

```syntax
x xprev y     xprev[x;y]
```

Where `x` is a long atom and `y` is a list, returns, for each item of `y`, the item `x` positions before it.

The first `x` items of the result are null, empty, or blank as appropriate.

!!! tip "There is no `xnext` function."

    Use `xprev` with a negative left argument instead.

```q
q)2 xprev 2 7 5 3 11
0N 0N 2 7 5
q)-2 xprev 2 7 5 3 11
5 3 11 0N 0N
q)1 xprev "abcde"
" abcd"
```

`xprev` is a [right-uniform](../basics/glossary.md#right-uniform) function.

----

[Each Prior](maps.md#each-prior)
<br>

[Selection](../basics/by-topic.md#selection)

