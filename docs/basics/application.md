---
title: Application, projection, and indexing | Basics | kdb+ and q documentation
description: Almost every value in q can be applied to other values; this page covers application, projection (partial application), and indexing.
author: Stephen Taylor
---
# Application, projection, and indexing

## Values

Everything in q is a value, and almost all values can be applied.

- A list can be applied to its indices to get its items.
- A list with an elided item or items can be applied to a fill item or list of items.
- A dictionary can be applied to its keys to get its values.
- A matrix can be applied to its row indices to get its rows, or to its row and column indices to get its items.
- A table can be applied to its row indices to get its tuples, to its column names to get its columns, or to its row indices and column names to get its items.
- A function (operator, keyword, or lambda) can be applied to its arguments to get a result.
- A file or process handle can be applied to a string or parse tree.

The _domain_ of a function is all valid values of its arguments; its _range_ is all its possible results. For example, the domain of Add is numeric and temporal values, as is its range. By extension,

- the domain of a list is its indices; its range, its items
- the domains of a matrix are its row and column indices
- the domain of a dictionary is its keys; its range is its values
- the domains of a table are its row indices and column names

!!! info "Atoms need not apply"

    The only values that you cannot apply are atoms that are not file or process handles, nor the name of a variable or lambda.

    In what follows, _value_ means _applicable value_.

!!! tip "Application and indexing"

    Most programming languages treat the indexing of arrays and the application of functions as separate. q conflates them. This is deliberate, and fundamental to the design of the language.

    It also provides useful alternatives to control structures. See [_Application and indexing_](#application-and-indexing).

    :fontawesome-solid-street-view:
    _Q for Mortals_
    [§6.5 Everything Is a Map](/q4m3/6_Functions/#everything-is-a-map)


## Application

To _apply a value_ means

- to evaluate a function on its arguments
- to select items from a list or dictionary
- to write to a file or process handle

The syntax provides several ways to apply a value.

## Bracket application

You can apply any value with bracket notation.

```q
q)"abcdef"[1 4 3]
"bed"
q)count[1 4 3]
3
q){x*x}[4]
16
q)+[2;3]
5
q)d:`cat`cow`dog`sheep!`chat`vache`chien`mouton
q)d[`cow`sheep]
`vache`mouton
q)ssr["Hello word!";"rd";"rld"]
"Hello world!"
q)m:("abc";"def";"ghi";"jkl")       / a matrix
q)m[3 1]                            / m is a list (unary)
"jkl"
"def"
q)m[0;2 0 1]                        / and also a matrix (binary)
"cab"
q)main:{"hello"}
q)main[]                            / nullary lambda
"hello"
```

## Infix application

You can also apply operators, some binary keywords, and derived functions infix.

```q
q)2+3                           / operator
5
q)2 3 4 5 mod 2                 / keyword
0 1 0 1
q)1000+\2 3 4                   / derived function
1002 1005 1009
```

## Apply operator

The [Apply](../ref/apply.md) operator applies any applicable value to a list of its arguments, with one item per argument.

```q
q)(+) . 2 3                         / apply + to a list of its 2 arguments
5
q).[+;2 3]                          / apply + to a list of its 2 arguments
5
q)ssr . ("Hello word!";"rd";"rld")  / apply ssr to a list of its 3 arguments
"Hello world!"
q)count . enlist 1 4 3              / apply count to a list of its 1 argument
3
```

## Apply At operator

The [Apply At](../ref/apply.md#apply-at-index-at) operator applies lists, dictionaries, and unary functions more conveniently.

```q
q)"abcdef"@1 4 3
"bed"
q)@[count;1 4 3]
3
q)d @ `cow`sheep                    / dictionary to its keys
`vache`mouton
q)@[d;`cow`sheep]                   / dictionary to its keys
`vache`mouton
```

Apply At is syntactic sugar: `x@y` is equivalent to `x . enlist y`.

## Prefix application

You can also apply lists, dictionaries, and unary keywords and lambdas prefix. This is equivalent to omitting the Apply At operator, so the `@` is mostly redundant.

```q
q)"abcdef" 1 4 3
"bed"
q)count 1 4 3
3
q){x*x}4
16
q)d`cow`sheep
`vache`mouton
```

## Postfix application

Iterators are unary operators that you can apply postfix, and almost always do. They derive functions from their value arguments.

Some derived functions are variadic: you can apply them either unary or binary.

```q
q)+\[2 3 4]                             / derived fn applied unary
2 5 9
q)+\[1000;2 3 4]                        / derived fn applied binary
1002 1005 1009
q)count'[("the";"quick";"brown";"fox")] / derived fn applied unary
3 5 5 3
```

!!! info "Postfix yields infix."

    Functions derived by applying an iterator postfix have infix syntax – _no matter how many arguments they take_.

The derived functions `+\` and `count'` have infix syntax. You can apply them unary by parenthesizing them.

```q
q)(+\)2 3 4
2 5 9
q)(count')("the";"quick";"brown";"fox")
3 5 5 3
```

## Application syntax

```txt
rank   bracket                                     other
of f   notation       Apply             Apply At   syntax        note 
................................................................................
0      f[]            f . enlist(::)    f@(::)               
1      f[x]           f . enlist x      f@x        f x,  x f     prefix, postfix
2      f[x;y]         f . (x;y)                    x f y         infix
3-8    f[x;y;z;…]     f . (x;y;z;…)                           
```

## Long right scope

Values applied prefix or infix have long right scope. In other words:

When you apply a unary value prefix, its argument is _everything to its right_.

```q
q)sqrt count "It's about time!"
4f
```

When you apply a binary value infix, its right argument is _everything to its right_.

```q
q)7 * 2 + 4
42
```

!!! info "Republic of values"

    There is no precedence among values. In `7*2+4`, the right argument of `*` is the result of evaluating the expression on its right.

    This rule applies without exception.

## Iterators

You almost always apply [iterators](../ref/iterators.md) postfix.

```q
q)+/[17 13 12]
42
```

Here the Over iterator `/` is applied postfix to its single argument `+` to derive the function `+/` (sum).

An iterator applied postfix has _short left scope_: its argument is the _value immediately to its left_. For the [Case](../ref/maps.md#case) iterator, that value is an int vector. An iterator’s argument can itself be a derived function.

```q
q)txt:(("Now";"is";"the";"time");("for";"all";"good";"folk"))
q)txt
"Now" "is"  "the"  "time"
"for" "all" "good" "folk"
q)count[txt]
2
q)count'[txt]
4 4
q)count''[txt]
3 2 3 4
3 3 4 4
```

In the last example, the derived function `count'` is the argument of the second `'` (Each).

Only iterators can be applied postfix.

See [Apply/Index and Apply/Index At](../ref/apply.md) for how to apply functions and index lists.

## Rank and syntax

The _rank_ of a value is the number of

- arguments it evaluates, if it is a function
- indices required to select an atom, if it is a list or dictionary

A value is _variadic_ if you can use it with more than one rank. All matrices and some derived functions are variadic.

```q
q)+/[til 5]           / unary
10
q)+/[1000000;til 5]   / binary
1000010
```

_Rank_ is a semantic property, and is _independent of syntax_. This is a common source of confusion.

## Postfix yields infix

The application that produced a derived function determines its syntax.

The derived function `+/` is variadic but has infix syntax. Applying it infix is straightforward.

```q
q)1000000+/til 5
1000010
```

How, then, do you apply it as a unary? Bracket notation overrides infix syntax.

```q
q)+/[til 5]           / unary
10
q)+/[1000000;til 5]   / binary
1000010
```

Or isolate it with parentheses. It remains variadic.

```q
q)(+/)til 5           / unary
10
q)(+/)[1000000;til 5] / binary
1000010
```

The potential for confusion is even greater when the argument of a unary operator is a unary function. Here the derived function is unary but still infix. Use parentheses or brackets.

```q
q)count'[txt]
4 4
q)(count')txt
4 4
```

Or a keyword.

```q
q)count each txt
4 4
```

Conversely, if you apply the unary operator not postfix but with bracket notation, the derived function is _not_ infix. But it can still be variadic.

```q
q)'[count]txt             / unary derived function, applied prefix
4 4
q)/[+]til 5               / oops, a comment
q);/[+]til 5              / unary derived function, applied prefix
10
q);\[+][til 5]            / variadic derived function: applied unary
0 1 3 6 10
q);\[+][1000;til 5]       / variadic derived function: applied binary
1000 1001 1003 1006 1010
q)1000/[+]til 5           / but not infix
'type
  [0]  1000/[+]til 5
             ^
```

!!! danger "Applying a unary operator with bracket notation is unusual and discouraged."

## Projection

When you apply a value of rank $n$ to $m$ arguments and $m<n$, the result is a _projection_ of the value onto the supplied arguments, now known as the _projected_ arguments.

In the projection, the values of the projected arguments are fixed.

The rank of the projection is $n-m$.

```q
q)double:2*
q)double 5                         / unary
10
q)halve:%[;2]
q)halve[10]                        / unary
5f
q)f:{x+y*z}                        / ternary
q)f[2;3;4]
14
q)g:f[2;;4]
q)g 3                              / unary
14
q)(f . 2 3) 4
14
q)l:("Buddy can you spare";;"?")
q)l "a dime"                       / unary
"Buddy can you spare"
"a dime"
"?"
q)m:("The";;;"fox")
q)m["quick";"brown"]               / binary
"The"
"quick"
"brown"
"fox"
```

The function definition in a projection is set at the time of projection. If you later redefine the function, the projection is unaffected.

```q
q)f:{x*y}
q)g:f[3;]   / triple
q)g 5
15
q)f:{x%y}
q)g 5       / still triple
15
```

!!! tip "Make projections explicit"

    When you project a function onto an argument list, make the argument list full-length. This is not always necessary, but it is good style because it makes clear that you are projecting the value, not applying it.

    ```q
    q)foo:{x+y+z}
    q)goo:foo[2]    / discouraged
    q)goo:foo[2;;]  / recommended
    ```

    You can reasonably make an exception for operators and keywords, whose rank is well known.

    ```q
    q)f:?["brown"]
    q)f "fox"
    5 2 5
    q)g:like["brown"]
    q)g "*ow*"
    1b
    ```

When you project a [variadic function](variadic.md), the argument list must always be full-length.

Since 4.1t 2021.12.07, projecting a lambda or foreign function onto more parameters than it has signals a `rank` error:

```q
q){x}[;1]
'rank
```

:fontawesome-solid-street-view:
_Q for Mortals_
[§6.4 Projection](/q4m3/6_Functions/#64-projection)
<br>
:fontawesome-brands-wikipedia-w:
[Currying](https://en.wikipedia.org/wiki/Currying)

## Applying a list with elided items

You can apply a list with elided items as if it were a function with a rank equal to the number of elided items.

```q
q)("the";"quick";;"fox")"brown"
"the"
"quick"
"brown"
"fox"

q)("the";"quick";;"fox") @ "brown"
"the"
"quick"
"brown"
"fox"

q)("the";;;"fox") . ("quick";"brown")
"the"
"quick"
"brown"
"fox"
```

This is subject to the same limitation as [function notation](function-notation.md): more than eight elided items signal a `rank` error.

## Indexing

Indexing a list uses the same syntax as applying a function to arguments, and works similarly.

```q
q)show m:4 3#.Q.a
"abc"
"def"
"ghi"
"jkl"

q)m[3][1]
"k"

q)m[3;1]
"k"

q)m[3 1;1]
"ke"

q)m[3 1;]       / eliding an index means all positions
"jkl"
"def"

q)m[3 1]        / trailing indexes can be elided
"jkl"
"def"

q)m 3 1         / brackets can be elided for a single index
"jkl"
"def"

q)m @ 3 1       / Index At (top level)
"jkl"
"def"

q)m . 3 1       / Index (at depth)
"k"

q)m . (3 1;1)   / Index (at depth)
"ke"
```

### Indexing out of bounds

Indexing a list at a position that doesn't exist returns a null of the type of the first items.

```q
q)(til 5) 99
0N
q)(`a`b`c!1.414214 2.718282 3.141593) `x
0n

q)t:([]name:`dick`jane;dob:1980.05.24 1990.09.03;sex:`m`f)
q)t
name dob        sex
-------------------
dick 1980.05.24 m
jane 1990.09.03 f
q)t 2
name| `
dob | 0Nd
sex | `

q)kt:([name:`Tom`Jo`Tom;city:`NYC`LA`Lagos]eye:`green`blue`brown;sex:`m`f`m)
q)kt
name city | eye   sex
----------| ---------
Tom  NYC  | green m
Jo   LA   | blue  f
Tom  Lagos| brown m
q)kt `Jack`London
eye|
sex|
```

## The thing and the name of the thing

> What’s in a name? That which we call a rose  
> By any other name would smell as sweet;  
> —_Romeo and Juliet_

In all of the above, you can use the name of a value (as a symbol) instead of the value.

```q
q)f:{x+y*3}
q)f[5;3]              / the rose
14
q)`f[5;3]             / the name of the rose
14
q)`f . 5 3
14
q)g:`f[5;]
q)`g 3
14
```

This applies to values you define in the default or other namespaces. It does not apply to system names, nor to names local to lambdas.

## Application and indexing

The conflation of application and indexing is deliberate and useful.

```q
q)(sum;dev;var)[1;til 5]
1.414214
```

Here the first argument indexes the list of three keywords, selecting `dev`, which is then applied to the second argument, `til 5`.

:fontawesome-solid-street-view:
_Q for Mortals_
[§6.8 General Application](/q4m3/6_Functions/#68-general-application)
