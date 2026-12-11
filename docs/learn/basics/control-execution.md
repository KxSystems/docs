---
title: How to control execution
description: How to manage conditional logic and iteration in q — if, the conditional and vector conditional operators, do and while, iterators, early return, and trapping errors.
date: December 2026
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: [kdb+, q, control flow, conditionals, loops, vector conditional, over, scan, early return, trap, signal]
---

# How to control execution

_This page explains how to express conditional logic and iteration in q: the branching constructs, the two conditional operators and the difference between them, the loop keywords, the iterators that usually replace them, early return, and trapping errors._

q applies an operation to a whole list at once, so most logic that other languages write as a loop over elements is written in q without any control flow at all. That is both simpler and faster, and it is the first thing to reach for.

The classic constructs — [`if`](../../ref/if.md), [`do`](../../ref/do.md), [`while`](../../ref/while.md), and the conditional operators — are all there for the cases that genuinely need them. But note that _each iteration depends on the previous one_ is not one of those cases: that is what the [iterators](#prefer-an-iterator-to-a-loop) `over` and `scan` are for.

## `if`

The [`if`](../../ref/if.md) keyword evaluates one or more expressions when a condition is true. Here [`any`](../../ref/all-any.md#any) reduces a vector to the single boolean the condition needs:

```q
q)sizes:100 250 0 75
q)if[any sizes=0; show "warning: zero-size trades"]
"warning: zero-size trades"
```

Note where the element-wise work happens. `sizes=0` compares the whole vector in one operation and `any` collapses the result, rather than iterating over the list one element at a time. When nothing matches, the condition is false and `if` evaluates nothing:

```q
q)sizes:100 250 50 75
q)if[any sizes=0; show "warning: zero-size trades"]
q)
```

`if` does not introduce a scope. A name assigned inside the brackets is visible outside them, and a name in a branch that does not run is never created at all:

```q
q)if[1b; x:33; show "true"]
"true"
q)x
33
q)if[0b; y:33; show "true"]
q)y
'y
  [0]  y
       ^
```

`if` returns the [generic null](../../ref/identity.md#null), so it is a statement rather than an expression — use `$` below when you want a value:

```q
q)r:if[1b; x:33; x:55]
q)r~(::)                      / compare the result with the generic null
1b
```

## Conditional evaluation with `$`

One of the [overloads](../../ref/overloads.md#dollar) of `$` is [conditional evaluation](../../ref/cond.md).

### Three expressions

With three arguments, `$` is q's `if-then-else` _as an expression_: it returns the value of whichever branch runs.

```q
q)x:0
q)$[x=0; "x is zero"; "x is not zero"]
"x is zero"
q)x:1
q)$[x=0; "x is zero"; "x is not zero"]
"x is not zero"
```

Testing a number against zero is redundant, because a number is itself a valid condition. Swapping the branches lets you drop the comparison:

```q
q)x:0
q)$[x; "x is not zero"; "x is zero"]
"x is zero"
```

As with `if`, the brackets are not a scope:

```q
q)x:0
q)$[x=0; y:22; z:33]
22
q)y
22
q)z
'z
  [0]  z
       ^
```

### More than three expressions

Nested conditionals flatten: write `$[q;a;$[r;b;c]]` as `$[q;a;r;b;c]`, and repeat for further branches. So `$[q;a;$[r;b;$[s;c;d]]]` becomes:

```q
$[q;a;    / if q, a
  r;b;    / else if r, b
  s;c;    / else if s, c
  d]      / else d
```

With an **even** number of expressions there is no final else, and `$` returns a value only if some condition holds — otherwise you get the generic null:

```q
q)$[1b; `true; 1b; `foo]
`true
q)$[0b; `true; 1b; `foo]
`foo
q)$[0b; `true; 0b; `foo]        / no condition held
q)$[0b; `true; 0b; `foo]~(::)   / so the result is the generic null
1b
```

### What counts as true

A condition need not be a boolean. Any atom of an integral or floating type works, and **zero is false while anything else is true**:

```q
q)$[2; `nonzero; `zero]
`nonzero
q)$[0; `nonzero; `zero]
`zero
```

Two cases are worth knowing. A **null is not false** — it is a non-zero value and so takes the true branch:

```q
q)$[0N; `nonzero; `zero]
`nonzero
```

And q rejects a type with no notion of zero rather than coercing it:

```q
q)$[`sym; `a; `b]
'type
  [0]  $[`sym; `a; `b]
         ^
```

!!! warning "A null condition is true"

    `$[0N; ...]` and `if[0N; ...]` take the **true** branch, which is rarely what a test on possibly-missing data intends. Test explicitly — `$[not null v; ...]` — rather than relying on the value itself.

### `$` evaluates only the branch it takes

`$` is lazy: the branch not taken is never evaluated. That is what makes it safe to guard an expression that might fail:

```q
q)note:{show "ran ",x; x}
q)$[1b; note"then"; note"else"]
"ran then"
"then"
```

Only `then` ran. This matters when comparing `$` with the vector conditional below, which behaves differently.

## Vector conditional `?`

[`?`](../../ref/vector-conditional.md) with three arguments chooses element by element between two alternatives, driven by a boolean vector. Where the condition is true, the second argument supplies the element; where false, the third does. Either can be an atom, which is reused for every position.

```q
q)?[111000b; 1 2 3 4 5 6; 10 20 30 40 50 60]
1 2 3 40 50 60
q)?[111000b; 1 2 3 4 5 6; 10]
1 2 3 10 10 10
q)?[111000b; 1; 10 20 30 40 50 60]
1 1 1 40 50 60
q)?[111000b; 1; 10]
1 1 1 10 10 10
```

Any vector argument must match the length of the condition:

```q
q)?[111b; 1 2 3 4 5 6; 10]
'length
  [0]  ?[111b; 1 2 3 4 5 6; 10]
       ^
```

### `?` and `$` are not interchangeable

They differ in two ways that matter in practice.

**`$` needs an atom condition.** Handing it a vector is an error, which is the usual reason to reach for `?`:

```q
q)$[10b; 1; 2]
'type
  [0]  $[10b; 1; 2]
         ^
```

**`?` evaluates both branches, in full.** Unlike `$`, it computes each alternative for every element and then selects:

```q
q)?[10b; note"A"; note"B"]
"ran B"
"ran A"
"AB"
```

So `?` selects between two results that are both already computable; you cannot use it to _avoid_ work or to guard against a failure in one branch. This guard does not guard:

```q
q)xs:4 0 2 0
q)strict:{if[x=0; '"divide by zero"]; 10 % x}
q)?[xs<>0; strict each xs; 0n]
'divide by zero
  [2]  strict:{if[x=0; '"divide by zero"]; 10 % x}
                       ^
  [0]  ?[xs<>0; strict each xs; 0n]
                       ^
```

q attempts the division for every element, including the zeros the condition was meant to exclude. Where the operation merely produces a null or an infinity rather than signaling, the wasted work is silent:

```q
q)10 % xs           / no error, but 0w computed for the zeros
2.5 0w 5 0w
q)?[xs<>0; 10 % xs; 0n]
2.5 0n 5 0n
```

## Loops

`do` and `while` exist, but are rarely the right answer — prefer to vectorize, or to use an [iterator](#prefer-an-iterator-to-a-loop).

### `do`

[`do`](../../ref/do.md) repeats expressions a fixed number of times.

```q
q)do[2; show "loop"]
"loop"
"loop"
q)x:0
q)do[2; x:x+1; show "loop ", string x]
"loop 1"
"loop 2"
```

To repeat code for timing rather than for effect, use [`\t`](../../basics/syscmds.md#t-timer), which takes a repeat count of its own.

### `while`

[`while`](../../ref/while.md) repeats expressions for as long as a condition stays non-zero.

```q
q)f:5
q)while[f:f-1; show "loop", string f]
"loop4"
"loop3"
"loop2"
"loop1"
```

Neither keyword introduces a scope, and both return the generic null:

```q
q)do[2; x:33; show "loop"]
"loop"
"loop"
q)x
33
q)r:do[2; x:33]
q)r~(::)
1b
```

!!! note "There is no `break` or `continue`"

    q has no way to leave a `do` or `while` early. The nearest equivalents are to fold the exit condition into the `while` test, to [return early from the enclosing function](#return-early-from-a-function), or to use the [converge](#prefer-an-iterator-to-a-loop) form of `scan`, which stops on a condition by construction.

### Prefer an iterator to a loop

An iteration in which each step depends on the one before is the case people reach for `while` to express — and it is exactly what [`over` and `scan`](../../ref/over.md) do, without the bookkeeping. `scan` keeps every intermediate result; `over` keeps only the last.

```q
q)(+\) 1 2 3 4 5        / running total
1 3 6 10 15
q)(+/) 1 2 3 4 5        / final total
15
q){x*1.05}\[3;100f]     / 3 years of 5% growth
100 105 110.25 115.7625
```

The [converge](../../ref/over.md#converge) forms replace a `while` loop directly: give `scan` a condition instead of a count and it iterates until the condition fails, returning each step.

```q
q){x%2}\[{x>1};100f]    / halve while greater than 1
100 50 25 12.5 6.25 3.125 1.5625 0.78125
```

See [`over`, `scan`](../../ref/over.md) and [accumulators](../../ref/accumulators.md) for the full set of forms.

## Return early from a function

A bare `:` returns from the enclosing function immediately. This is what replaces the guard-clause style that other languages write with `return`:

```q
classify:{[n]
  if[n<0; :`negative];
  if[n=0; :`zero];
  `positive }
```

```q
q)classify each -5 0 7
`negative`zero`positive
```

!!! warning "`:` at the top level assigns, it does not return"

    `:` only returns from inside a function. Typed at the console or in a script outside a function, `x:1` is an assignment — so a stray `:expr` in a script is a syntax error rather than an early exit.

## Trap errors

Errors are control flow too. [`'`](../../ref/signal.md) signals one, and [`@`](../../ref/apply.md) and `.` have trap forms that catch it — q's equivalent of `try`/`except`.

`@[f; x; handler]` applies `f` to the single argument `x`; if it signals, q calls `handler` with the error string instead:

```q
q)@[{1+x}; 41; {"caught: ",x}]
42
q)@[{1+x}; `notanumber; {"caught: ",x}]
"caught: type"
```

Use `.[f; args; handler]` for a function of more than one argument, and signal your own errors with `'`:

```q
q)checkPositive:{if[x<=0; '"must be positive"]; sqrt x}
q)@[checkPositive; 16; {"caught: ",x}]
4f
q)@[checkPositive; -1; {"caught: ",x}]
"caught: must be positive"
q).[{x+y}; (1;`a); {"caught: ",x}]
"caught: type"
```

The handler need not be a function. q returns a plain value as the fallback, which is a compact way to supply a default:

```q
q)@[{1+x}; `bad; 0N]
0N
```

For handlers, re-signaling, cleanup and the limits of a trap, see [how to trap errors with protected evaluation](protected-evaluation.md). For production error handling that also captures a stack trace, see [`.Q.trp`](../../ref/dotq.md#trp-extend-trap-at) and [programmatic traps](debug.md#trap-errors-in-production).

## Next steps

- Write less control flow by vectorizing instead.
- Learn the iterators properly in [`over`, `scan`](../../ref/over.md) and [accumulators](../../ref/accumulators.md).
- Use [filter functions](work-with-functions.md#filter-functions) to validate arguments, rather than branching on them inside the body.
- Diagnose failures with [debug q code](debug.md), including remote debugging.
- Read the references: [`if`](../../ref/if.md), [`do`](../../ref/do.md), [`while`](../../ref/while.md), [`$` Cond](../../ref/cond.md), [`?` Vector Conditional](../../ref/vector-conditional.md), [`'` Signal](../../ref/signal.md), and [`.` `@` Trap](../../ref/apply.md).
