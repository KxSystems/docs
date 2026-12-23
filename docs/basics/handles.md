---
title: Handles to files and processes | Basics | q and kdb+ documentation
description: kdb+ communicates with the console, stdout, stderr, file system, and other processes through handles.
author: Stephen Taylor
date: April 2020
---
# Connection handles


kdb+ communicates with the console, stdout, stderr, file system, and other processes through connection _handles_.

There are three permanent _system handles_:

```txt
0  console
1  stdout
2  stderr
```

You create file and process handles with [`hopen`](../ref/hopen.md) and destroy them with `hclose`. To make a file symbol from a path, use [`hsym`](../ref/hsym.md).

## Write

Syntax:

```txt
    h  x
neg[h] x
```

where `h` is a handle, writes `x` to its target as described below and returns itself.

A handle is an int atom but is [variadic](glossary.md#variadic).
Syntactically, it can be an int atom or a unary function.

```q
q)1           / one is one
1
q)1 "abc\n"   / or stdout
abc
1
```

A handle is an [applicable value](glossary.md#applicable-value). You can apply it and its negation to an argument, and iterate them.

### Console

Where `h` is 0 and `x` is an object, evaluates [`.z.ps`](../ref/dotz.md#zps-set) (which defaults to [`value`](../ref/value.md)) on `x` and returns the result.

```q
q)0 "1 \"hello\""   /string
hello1

q)0 (+;2;2)         /application in list form
4
```

In kdb+ versions up to 4.0, the expression is evaluated in the current thread, which means it is subject to the restrictions on secondary threads when used in [`peach`](../ref/each.md). Starting from kdb+ version 4.1, attempting to use handle 0 in a thread other than the main thread results in a [`nosocket`](errors.md#nosocket) error.

:fontawesome-solid-book:
[`.z.ps`](../ref/dotz.md#zps-set), [`value`](../ref/value.md)

### File, stdout, stderr

Where `h` is 1 (stdout), 2 (stderr), or a handle to a file opened with [`hopen`](../ref/hopen.md)

- `h x` appends string `x` to the target
- `neg[h] x` appends `x,"\n"` where `x` is a string, or `x,'"\n"` where `x` is a list of strings

```q
q)a:1 "quick brown fox\n"
quick brown fox
q)a
1

q)a:-1 ("quick";"brown";"fox")
quick
brown
fox
q)a
-1

q)f:`:tmp.txt
q)hopen f
3i
q)3 "quick brown fox"
3
q)-3 ("quick";"brown";"fox")
-3
q)hclose 3
q)read0 f
"quick brown foxquick"
"brown"
"fox"

q)h:hopen `:new.txt
q)h                        /handle is an integer
3i
q)type h                   /atom
-6h
q)h "now is the time"      /but can be applied as a unary
3i
q)/and iterated
q)h each (" for all good men";" to come to the aid of the party")
3 3i
q)hclose h
q)read0 `:new.txt         /hopen created the file
"now is the time for all good men to come to the aid of the party"
```

[File system](files.md)

### Process

- `h x` sends string `x` as a sync request (get)
- `neg[h] x` sends string `x` as an async request (set)

[Interprocess communication](../learn/io_and_communication/overview.md)

## Read

### Console

Reading from the console with [`read0`](../ref/read0.md#system-or-process-handle) permits interactive input.

```q
q)s:{1 x;read0 0}"Next track: "
Next track: Bewlay Brothers
q)s
"Bewlay Brothers"
```

### File

[`read0`](../ref/read0.md),
[File Text](../ref/file-text.md)
<br>

[`read1`](../ref/read1.md),
[File Binary](../ref/file-binary.md)
