---
title: Conformable data objects – Basics – kdb+ and q documentation
description: Many q operators and keywords iterate implicitly through the items of list arguments that are conformable; this page explains what it means for data objects to conform.
author: Stephen Taylor
keywords: argument, conform, conformable, kdb+, keyword, list, operator, q
---
# Conformable data objects

Many q operators and keywords iterate implicitly through the items of their list arguments, provided that the arguments are conformable. This page describes what it means for data objects to conform.

The idea of conformable objects is tied to atomic functions such as Add, to functions such as Cast that behave much like atomic functions, and to functions derived with Each.

For example, you can apply the primitive function Add to vectors of the same count:

```q
q)1 2 3+4 5 6
5 7 9
```

Applied to vectors of different counts, Add signals a `length` error:

```q
q)1 2 3 + 4 5 6 7
'length
  [0]  1 2 3 + 4 5 6 7
             ^
```

The vectors `1 2 3` and `4 5 6` are conformable, while `1 2 3` and `4 5 6 7` are not.

Add applies to conformable vectors item by item. For example, `1 2 3+4 5 6` equals `(1+4),(2+5),(3+6)`, or `5 7 9`. Add of an atom and a list adds the atom to each item of the list. For example, `1 2 3+5` equals `(1+5),(2+5),(3+5)`, or `6 7 8`.

If the argument lists of Add have additional structure below the first level, Add applies item by item recursively. For these lists to be conformable, they must be conformable at every level; otherwise Add signals a `length` error. For example, the arguments in the following expression are conformable at the top level (both are lists of count 2) but not at every level.

```q
q)(1 2 3;(4;5 6 7 8)) + (10;(11 12;13 14 15))
'length
  [0]  (1 2 3;(4;5 6 7 8)) + (10;(11 12;13 14 15))
                           ^
```

Add applies to these arguments item by item, so q evaluates both `1 2 3+10` and `(4;5 6 7 8)+(11 12;13 14 15)`, also item by item. Evaluating the latter requires `5 6 7 8+13 14 15`, and since `5 6 7 8` and `13 14 15` are not conformable, the evaluation fails.

!!! note "Type and length"

    All atoms in the arguments to Add must be numeric, or Add signals a `type` error. The types of the atoms in two lists have no bearing on conformability, which concerns only the lengths of pairs of sublists from the two arguments.

The following function tests for conformability. It returns 1 if its arguments conform at every level, and 0 otherwise.

```q
q)conform:{$[max 0>type each(x;y);1;count[x]=count[y];min 1,x conform'y;0]}
q)conform[1 2 3;4 5 6]
1
q)conform[1 2 3;4 5 6 7]
0
q)conform[(1 2 3;(4;5 6 7 8));(10;(11 12;13 14 15))]
0
```

Atoms conform to everything, and two lists conform if they have equal counts and are conformable item by item.

Two objects `x` and `y` _conform at the top level_ if they are atoms or lists, and have the same count when both are lists. For example, if `f` is a binary function, the arguments of `f'` (`f`-Each) must conform at the top level. By extension, `x` and `y` _conform at the top two levels_ if they conform at the top level and, when both are lists, the items `x[i]` and `y[i]` also conform at the top level for every index `i`; and so on.

These conformability concepts are not restricted to pairs of objects. For example, three objects `x`, `y`, and `z` conform if the pairs `x,y`, `y,z`, and `x,z` are all conformable.
