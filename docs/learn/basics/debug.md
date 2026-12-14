---
title: How to debug q code
description: How to diagnose runtime errors in q — reading a suspension, navigating the call stack, inspecting locals frame by frame, resuming or abandoning the call, and trapping errors in production.
date: December 2026
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: [kdb+, q, debugging, debugger, stack, backtrace, .Q.bt, .Q.trp, .Q.sbt, .z.ex, error trap]
---

# How to debug q code

_This page explains how to diagnose a [runtime error](../../basics/errors.md#runtime-errors) in q: what the debugger gives you when execution suspends, and how to move between call-stack frames and read the locals in each. It also covers resuming or abandoning the call, and capturing the same information in production, where there is nobody at a prompt._

When an expression typed at the console signals, q does not return an error — it **suspends** at the point of failure and gives you a prompt inside the failed frame. The whole call stack is still alive, so you can inspect every argument and local variable where it stands.

## When q enters the debugger

At a console you need no setup. The error-trap mode is **1 (suspend)** for console input by default, so an error drops you straight into the debugger:

```q
q)calculate:{[v] base:10; v+base}
q)main:{[m] calculate m}
q)main `type_error
'type
  [2]  calculate:{[v] base:10; v+base}
                                ^
q))
```

The extra `)` in the prompt is the signal that you are suspended.

Other contexts behave differently, and that is what [`\e`](../../basics/syscmds.md#e-error-trap-clients) is for. The mode is set per context:

| Mode | Behavior                                       | Applies to                                                                  |
|------|------------------------------------------------|-----------------------------------------------------------------------------|
| `0`  | clear the stack, unwinding to the nearest trap | sync message processing, and inside [`@`/`.` trap](../../ref/apply.md#trap) |
| `1`  | suspend and run the debugger                   | **console input**, by default                                               |
| `2`  | collect a stack trace, then clear the stack    | set by [`.Q.trp`](../../ref/dotq.md#trp-extend-trap-at), and for scripts loaded without a terminal |

!!! note "`\e` does not change your console session"

    `\e` sets the mode used **before async and HTTP callbacks run** — not for what you type. `\e 1` makes those handlers break into the debugger; `\e 2` dumps the backtrace to the server console for an async message, or into the socket for HTTP. See [error-trap modes](../../ref/signal.md#error-trap-modes).

    Because console input is already mode 1, adding `\e 1` before debugging interactively changes nothing.

For a **sync** request the mode is 0, so an error clears the stack and returns to the caller rather than suspending the server. To capture diagnostics there, use [a programmatic trap](#trap-errors-in-production).

## Read a suspension

Three things identify where you are:

- **The prompt.** Each trailing `)` is one level of suspension — `q))` is one, `q)))` is two.
- **The caret.** `^` points at the primitive that failed.
- **The frame index.** `[2]` is the stack frame, counting up from `[0]`, the expression you entered.

If the function was loaded from a script, the frame also shows the file and line number, for example `[1]  /home/me/test.q:5: myfun:{2+x}`. An anonymous lambda nested inside a named function takes the enclosing function's name with an `@` suffix:

```q
q)f0:{{("hi";x+y)}[x*2;"there"]}
q)f0[2]
'type
  [2]  f0@:{("hi";x+y)}
                   ^
```

The debugger restores the namespace and the language (q or k) of each frame as you move to it.

!!! note "Keywords can suspend too"

    Many q keywords are defined as lambdas or projections, so an error inside one of them suspends in a frame of its own, like an error in your own function.

## Navigate the call stack

[`.Q.bt[]`](../../ref/dotq.md#bt-backtrace) prints the whole stack, innermost first, with `>>` marking the frame you are in. On entry that is the **innermost** frame — where the error happened:

```q
q)calculate:{[v] base:10; v+base}
q)process:{[p] tag:`inner; calculate p}
q)main:{[m] label:`outer; process m}
q)main `type_error
'type
  [3]  calculate:{[v] base:10; v+base}
                                ^
q)).Q.bt[]
>>[3]  calculate:{[v] base:10; v+base}
                                ^
  [2]  process:{[p] tag:`inner; calculate p}
                                ^
  [1]  main:{[m] label:`outer; process m}
                               ^
  [0]  main `type_error
       ^
```

Two single-character commands move between frames, and each prints the frame it lands on:

| Command | Moves                                   |
|---------|-----------------------------------------|
| `` ` `` | **up** — to the caller, an older frame  |
| `.`     | **down** — to the callee, a newer frame |
| `&`     | redisplays the current frame            |

Walking up from the failure toward the call you made:

```q
q))`
  [2]  process:{[p] tag:`inner; calculate p}
                                ^
q))`
  [1]  main:{[m] label:`outer; process m}
                               ^
```

And back down again:

```q
q)).
  [2]  process:{[p] tag:`inner; calculate p}
                                ^
```

`` ` `` at the outermost frame and `.` at the innermost have nothing to move to, so the frame stays where it is.

## Inspect the locals in a frame

This is what the navigation is for. Each frame has its own arguments and local variables, and _naming one reads it from the frame you are in_. The frame is the scope.

Starting at the failure in `calculate`, its argument and local are both in view:

```q
q))v
`type_error
q))base
10
```

Move up one frame and the names change with it — `process` has its own argument `p` and local `tag`:

```q
q))`
  [2]  process:{[p] tag:`inner; calculate p}
                                ^
q))tag
`inner
```

Up again, into `main`:

```q
q))`
  [1]  main:{[m] label:`outer; process m}
                               ^
q))label
`outer
```

So the way to find where a bad value came from is to walk up the stack reading the same conceptual value at each level, until you reach the frame where it was still correct.

Two more variables describe the failure itself, wherever you are in the stack:

```q
q).z.ex        / the primitive that failed
+
q).z.ey        / the arguments it was applied to
`type_error
10
```

[`.z.ex`](../../ref/dotz.md#zex-failed-primitive) and [`.z.ey`](../../ref/dotz.md#zey-argument-to-failed-primitive) together often identify the bug without any navigation at all: here `+` was applied to a symbol and a long.

### See the function you are inside

[`.z.s`](../../ref/dotz.md#zs-self) is the function running in the **current frame**, returned as a value. It follows you as you navigate, so walking the stack hands you each definition in turn:

```q
q))`
  [2]  middle:{[p] inner p}
                        ^
q)).z.s
{[p] inner p}
```

That matters because the source is not always available. The function might have been defined at a prompt, sent over interprocess communication ([IPC](../io_and_communication/overview.md)), or generated at runtime. You might also be on a machine that does not have the repository checked out. The backtrace shows a source line only when q can find the file — `.z.s` gives you the definition regardless.

Being a value, it composes. [`value`](../../ref/value.md#lambda) on it exposes the internals, of which the most useful is the defining script — the **third element from the end**, so take it relative to the length rather than by a fixed index:

```q
q))first -3# value .z.s
"/home/me/proj/analytics.q"
```

For a function defined at a prompt rather than in a file, that element is empty:

```q
q))first -3# value .z.s
""
```

??? note "An obfuscated function stays obfuscated"

    `.z.s` does not recover source that was removed. In a frame belonging to a function loaded from an [obfuscated script](use-scripts.md#obfuscate-code-for-distribution), the backtrace shows only the name and `.z.s` reports `locked`:

    ```q
    q)hidden `boom
    'type
      [1]  (hidden)

    q)).z.s
    locked
    ```

    The frame's locals are still readable, though, which is often enough to work out what went in.

## Run any expression, not just variable names

A frame is not a read-only view. The debugger prompt is a **full q prompt** positioned inside the suspended frame, so anything you can enter in a session works there — arithmetic on the locals, calls to other functions, even assignments:

```q
q))base*2
20
q))type v
-11h
q))tmp:base*7      / a new name, for the rest of the session
q))tmp
70
```

That makes the debugger well suited to **understanding code you did not write**. q lines are dense, and a nested expression is far easier to understand by evaluating it outward from the middle than by reading it. Suspended inside the frame, you have the real arguments in scope, so you can take the expression apart a piece at a time.

### Set a breakpoint by signaling an error

There is no breakpoint command, but you do not need one: any error suspends the frame, so _inserting a deliberate error where you want to stop_ gives you a breakpoint. A bare undefined name is the usual choice, because it is quick to enter and obvious in a diff:

```q
score:{[xs]
  'break;                            / breakpoint: remove when finished
  sum {x*x} xs where xs > avg xs }
```

Load it from a script, here `score.q`. Calling the function now stops on that line, with the argument in scope:

```q
q)score 1 8 3 9 4 7
'break
  [1]  /home/me/score.q:2: score:{[xs]
  'break;
   ^
  sum {x*x} xs where xs > avg xs }
```

From here, build the next line up one piece at a time and watch what each step produces:

```q
q))xs
1 8 3 9 4 7
q))avg xs
5.333333
q))xs > avg xs
010101b
q))xs where xs > avg xs
8 9 7
q)){x*x} xs where xs > avg xs
64 81 49
q))sum {x*x} xs where xs > avg xs
194
```

Six evaluations and the line explains itself: it squares the above-average elements and totals them. Reading it cold is harder than that.

!!! warning "Signal a bare name, not a string or symbol"

    The error has to be raised *inside* the function for the frame to survive. A bare undefined name does that. An explicit signal of a string or a symbol unwinds to the top instead, and the locals are gone:

    ```q
    q)score 1 8 3 9 4 7      / with '"break"; or '`break; on that line
    'break
      [0]  score 1 8 3 9 4 7
           ^
    q)xs
    'xs
      [0]  xs
           ^
    ```

    Note the frame index: `[0]` is the call you entered, not the function body — there is nothing to inspect. Any genuine error works too, so ``1+`a`` is an equally good breakpoint if you prefer something that cannot be mistaken for a deliberate signal.

### Instrument the line instead

Where you can edit the source, there is a lighter alternative that needs no suspension at all. [`0N!`](../../ref/display.md) _displays its argument and returns it_, so inserting it into an expression prints the value passing through that point while leaving the result unchanged.

Instrument the same line at each stage:

```q
score:{[xs] sum 0N! {x*x} 0N! xs where 0N! xs > 0N! avg xs }
```

One call now reports every step, and still returns the answer:

```q
q)score 1 8 3 9 4 7
5.333333
010101b
8 9 7
64 81 49
194
```

Those are the same five values the debugger produced, in the same order — q evaluates right to left, so the printing runs from the innermost expression outwards. The last line is the function's result, not a trace.

Which to reach for:

- **`0N!`** when you can edit the source and want the whole sequence at once, or when the code runs somewhere a prompt is no use to you — inside [`peach`](../../ref/each.md), in a production process, or on every row of a long loop where stopping once tells you little.
- **A breakpoint** when you do not know in advance what to look at. The frame lets you ask questions you only think of after seeing the state, which a fixed set of `0N!` calls cannot.

Either way, take the instrumentation out when you are done: `0N!` left in code writes to `stdout` on every call.

## Resume or abandon the call

A suspension is a paused call, so you can either supply a value and let it continue, or throw it away.

```q
q)):20         / resume, returning 20 from the failed expression
q)):           / resume, returning the generic null
q))\           / abandon the call and clear one level of suspension
```

Resuming really does complete the original call, which makes it a quick way to test a fix:

```q
q)r:main `type_error
'type
  [3]  calculate:{[v] base:10; v+base}
                                ^
q)):20
q)r
20
```

Resuming supplies a value for the failed operation only. It does not return from the enclosing function, which carries on from that point:

```q
q){0N!"x+1 is ",string x+1;x}`asd
'type
  [1]  {0N!"x+1 is ",string x+1;x}
                             ^
q)):17
"x+1 is 17"
`asd
```

To abandon the frame you are in without leaving the debugger, signal an error from the prompt. `'myerror` destroys the deepest frame and suspends in its caller:

```q
q)f:{g[x;2#y]}
q)g:{a:x*2;a+y}
q)f[3;"hello"]
'type
  [2]  g:{a:x*2;a+y}
                 ^
q))'myerror
'myerror
  [1]  f:{g[x;2#y]}
          ^
```

!!! note "Nested suspensions unwind one level at a time"

    An error raised _inside_ the debugger suspends again, giving `q)))`. `\` pops a single level, so repeat it until the prompt returns to `q)`.

    ```q
    q))base
    10
    q)){x+y}[base;`a]
    'type
      [5]  {x+y}
             ^
    q)))\
    q))\
    q)
    ```

## Trap errors in production

Interactive debugging needs somebody at a prompt. A production process instead has to record what happened and carry on, which is what [`.Q.trp`](../../ref/dotq.md#trp-extend-trap-at) is for: it applies a function, and on failure calls your handler with the error string and a backtrace object. [`.Q.sbt`](../../ref/dotq.md#sbt-string-backtrace) formats that object for logging.

```q
/ safe.q
safeRun:{[f;x]
  .Q.trp[f;x;{[err;bt]
    -2"Captured Runtime Error: ",err;
    -2"Stack Trace:";
    -2 .Q.sbt bt;}]};

```

Load `safe.q` and run a function with the trap:

```q
q)safeRun[{x+`a};1]
```

```txt
Captured Runtime Error: type
Stack Trace:
  [3]  {x+`a}
         ^
  [2]  (.Q.trp)

  [1]  /home/me/safe.q:3: safeRun:{[f;x]
  .Q.trp[f;x;{[err;bt]
  ^
    -2"Captured Runtime Error: ",err;
  [0]  safeRun[{x+`a};1]
       ^
```

The handler takes two arguments:

- `err` — the error string, exactly as `'` signaled it
- `bt` — the backtrace object, which `.Q.sbt` renders as text

!!! note "`.Q.trp` catches parse errors too"

    Errors from [`parse`](../../ref/parse.md) also reach a `.Q.trp` handler with location information, so a syntax error in dynamically built code reports like any other runtime error.

!!! tip "Send the log somewhere useful"

    `-2` writes to `stderr`, which is fine for a worked example. For a process whose logs are actually collected, write the error through a logging function that adds a timestamp and a severity level. See [print output](use-scripts.md#print-output).

## Debug a remote process

To diagnose a failure on a server you cannot attach to, wrap its request handler so the backtrace comes back with the response. [`.z.pg`](../../ref/dotz.md#zpg-get) handles synchronous requests, where the mode is otherwise 0 and the error clears the stack.

### Server

Save this script as `server.q` and start it with `q server.q`:

```q
/ start server on port 5001
\p 5001

/ return (0;result) on success, (1;backtrace) on failure
.z.pg:{[x]
  .Q.trp[
    {(0;value x)};                                     / try: run the request
    x;                                                 / arg: the incoming query
    {[err;bt] (1;"Remote Error: ",err,"\n",.Q.sbt bt)} / catch: return the log
  ]
 }

/ a function that fails
f:{{x*y}[x;3#x]}
```

The two-element reply is a convention, not a protocol q imposes: the first element says which case it is, so the client can tell a result from a diagnosis.

### Client

```q
q)h:hopen 5001
q)r:h"f `a"
q)r 0                  / 1 means the call failed
1
q)-1 r 1;              / the formatted backtrace
Remote Error: type
  [5]  /home/me/server.q:14: f@:{x*y}
                                  ^
  [4]  /home/me/server.q:14: f:{{x*y}[x;3#x]}
                                ^
  [3]  f `a
       ^
  [2]  /home/me/server.q:7: .z.pg@:{(0;value x)}
                                       ^
  [1]  (.Q.trp)

  [0]  /home/me/server.q:6: .z.pg:{[x]
  .Q.trp[
  ^
    {(0;value x)};                                     / try: run the request
```

!!! warning "Returning backtraces exposes your source"

    A backtrace contains the text of the functions it passed through. That is exactly what makes it useful in development, and exactly why you would not return it to an untrusted client. Log it server-side instead, and reply with an error identifier the caller can quote.

## Next steps

- Understand what the error names mean in [errors](../../basics/errors.md).
- Trap errors as ordinary control flow with [`@`/`.` Trap](../../ref/apply.md#trap) — see [how to trap errors with protected evaluation](protected-evaluation.md).
- Read the references: [`.Q.bt`](../../ref/dotq.md#bt-backtrace), [`.Q.sbt`](../../ref/dotq.md#sbt-string-backtrace), [`.Q.trp`](../../ref/dotq.md#trp-extend-trap-at), [`.z.ex`](../../ref/dotz.md#zex-failed-primitive), [`.z.ey`](../../ref/dotz.md#zey-argument-to-failed-primitive), [`\e`](../../basics/syscmds.md#e-error-trap-clients), and [error-trap modes](../../ref/signal.md#error-trap-modes).
