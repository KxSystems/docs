---
title: Function notation – Basics – kdb+ and q documentation
description: Function notation, also called lambda notation, defines functions in q; the functions it defines are called lambdas.
author: Stephen Taylor
keywords: abort, control, expression, function, kdb+, lambda, multiline, notation, q, rank, signal, signed, unsigned
---
# Function notation

Function notation defines functions. It is also known as _lambda notation_, and the functions it defines are _lambdas_.

!!! note "Anonymity"

    The term _lambda_ originated elsewhere as a name for an anonymous function. In q, it denotes any function defined with lambda notation, so a lambda that you assign a name is still a lambda. For example, if `plus:{x+y}`, then `plus` is a lambda.

    Lambdas have datatype 100.

A lambda is defined as a pair of braces (curly brackets) enclosing an optional _signature_ (a list of up to 8 argument names) followed by zero or more expressions separated by semicolons.

## Signature

```q
q){[a;b] a2:a*a; b2:b*b; a2+b2+2*a*b}[20;4]  / binary function
576
```

A function with three or fewer arguments can omit the signature and use the default argument names `x`, `y`, and `z`.

A lambda with a signature is _signed_; a lambda without one is _unsigned_.

```q
q){[x;y](x*x)+(y*y)+2*x*y}[20;4]  / signed lambda
576
q){(x*x)+(y*y)+2*x*y}[20;4]       / unsigned lambda
576
```

!!! tip "Use `x`, `y`, and `z` only as names of the first three arguments"

    Other names for the first arguments of a lambda often help the reader, but using `x`, `y`, or `z` for any other argument causes confusion.

### Pattern matching

The function signature can include patterns. See [pattern matching](pattern.md#function-parameters).

## Rank

The [rank](glossary.md#rank) of a function is the number of arguments it takes.

The rank of a signed lambda is the number of names in its signature.

The rank of an unsigned lambda is the number of the highest-numbered default argument name used in its definition: `x` (1), `y` (2), or `z` (3).

```q
{[h;l;o;c].5*(h-l;c-o)}      / rank 4
{x+y*10}                     / rank 2
{x+z*10}                     / rank 3
```

## Result

The result of a lambda is the result of the last statement evaluated. If the last statement is empty, the result is the generic null, which q doesn't display.

```q
q)f:{2*x;}      / last statement is empty
q)f 10          / no result shown
q)(::)~f 10     / matches generic null
1b
```

## Explicit return

To end evaluation successfully and return a value, use an empty assignment: `:` with a value to its right and no variable to its left.

```q
q)c:0
q)f:{a:6;b:7;:a*b;c::98}
q)f 0
42
q)c
0
```

:fontawesome-regular-hand-point-right:
[Evaluation control](control.md)


## Abort

To abort evaluation immediately, use Signal: `'` with a value to its right.

```q
q)c:0
q)g:{a:6;b:7;'`TheEnd;c::98}
q)g 0
{a:6;b:7;'`TheEnd;c::98}
'TheEnd
q)c
0
```

:fontawesome-regular-hand-point-right:
[Error handling](errors.md)


## Name scope

Within a function,

- assignments with `:` are _local_ and end after evaluation
- assignments with `::` are _global_ (in the session root) and persist after evaluation, _unless_ the name is an argument or already defined as a local

```q
q)a:b:0                      / set globals a and b to 0
q)f:{a:10+3*x;b::100+a;}     / f sets local a, global b
q)f 1 2 3                    / apply f
q)a                          / global a is unchanged
0
q)b                          / global b is updated
113 116 119

q)b:42
q){[a;b]b::99;a+b}[10;20]    / assignment is local
109
q)b
42
q){b:x=y;b::99;x+b}[10;20]   / assignment is local
109
q)b
42
```

A reference to a name that the function doesn't assign locally resolves in the session root. Local assignments are _strictly local_: functions that the lambda applies can't see them.

```q
q)a:42           / assigned in root
q)f:{a+x}
q)f 1            / f reads a in root
43
q){a:1000;f x}1  / f reads a in root
43
```

Local variables are identified on parsing and initialized as `()` (empty list). Assignments within code branches (never recommended) can produce unexpected results.

```q
q)t:([]0 1)
q){select from t}[]                       / global t
x
-
0
1
q){if[x;t:([]`a`b)];select from t} 1b     / local t
x
-
a
b
q) {if[x;t:([]`a`b)];select from t} 0b     / local t is ()
'type
  [4]  {if[x;t:([]`a`b)];select from t}
                         ^
```

!!! tip "Within lambdas, read and set global variables with `get` and `set`"

:fontawesome-solid-book:
[`get`, `set`](../ref/get.md)


## Multiline definition

In scripts, a function definition can span multiple lines.

```q
sqsum:{[a;b]   / square of sum
  a2:a*a;
  b2:b*b;
  a2+b2+2*a*b  / implicit result
  }
```


:fontawesome-solid-book-open:
[Multiline expressions](syntax.md#multiline-expressions)


## Variables and constants

A lambda definition can include up to:

&nbsp;    | in use | current     | V3.5  | <V3.5
----------|--------|-------------|-------|------
arguments |        | 8           | 8     | 8
locals    | $m$    | 110         | 23    | 23
globals   | $n$    | 110         | 31    | 31
constants |        | $239-(m+n)$ | 95    | 96

Exceeding a limit signals a parse error. See [Parse errors](errors.md#parse-errors).
