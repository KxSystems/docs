---
title: How to develop scripts
description: How to write, load and manage q scripts — loading at startup and run time, keeping names in a namespace, printing output, multiline expressions, comments, shebang scripts, and obfuscating code for distribution.
date: December 2026
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: [kdb+, q, scripts, namespaces, command-line parameters, shebang, obfuscate]
---

# How to develop scripts

_This page explains how to write, load and manage q scripts: when each loading mechanism applies, how to keep a script's names out of the way of other code, how to print output, and how to prepare a script for distribution._

A script is a text file of q code. It lets you capture what you would otherwise enter interactively, define functions once and reuse them, and turn a q process into something specific — a real-time database, a historical database, a gateway, an analytics scheduler.

!!! tip "File extensions"

    `.q` denotes a script of q code. kdb+ also runs k code, which uses `.k`.

Any text editor works. There is a [KX extension for Visual Studio Code](https://marketplace.visualstudio.com/items?itemName=KX.kdb), and [Vim](https://www.vim.org/) and [Emacs](https://www.gnu.org/software/emacs/) both have q modes.

## Load a script

### At startup

Pass the filename as the **first** command-line argument. Any [command-line options](../../basics/cmdline.md) come after it, not before:

```bash
q testscript.q
q testscript.q -q        # load the script in quiet mode
```

### At run time

Use the [`\l`](../../basics/syscmds.md#l-load-file-or-directory) system command:

```q
q)\l test.q
```

Paths can be absolute or relative. With no path, q looks in the current directory and then in `QHOME`.

To build a path at run time, use the [`system`](../../ref/system.md) form so the argument can be computed — here from an environment variable read with [`getenv`](../../ref/getenv.md):

```q
q)system "l ",getenv[`TMPTEST],"/tmptest.q"
```

### From another script

A script is just q code, so one script can load another. This is the simplest way to share common code:

```q
\l utils.q
\l common.q

/ code goes here
```

It is also the mechanism with the fewest guarantees: `\l` re-runs the file every time it is called, so a script loaded twice defines its variables twice, and any initialization it performs happens again. Write a shared script so that loading it again is harmless, and keep its names in a [namespace](#keep-names-in-a-namespace).

## Keep names in a namespace

Everything a plain script defines lands in the root namespace, where it can collide with names from other scripts or overwrite the caller's own. To avoid name clashes, put the script's definitions in a custom [namespace](../../basics/namespaces.md).

Refer to a namespace to create it:

```q
q).mycode.myvar:22
q).mycode.myfunc:{.mycode.myvar+x}
q).mycode.myfunc[22]
44
```

Or set the current namespace with [`\d`](../../basics/syscmds.md#d-directory), returning to root at the end of the script:

```q
\d .mycode
myvar:22
myfunc:{myvar+x}
\d .
```

Namespaces are dictionaries, so entering the name shows the contents:

```q
q).mycode
      | ::
myvar | 22
myfunc| {.mycode.myvar+x}
```

Two things to know: namespaces can nest, and **single-character namespaces are reserved for KX**, so do not define your own.

## Write a script

### Execution order

q executes a script as it loads it, top to bottom. This `basic.q` prints markers around its definitions:

```q
-1"first line";
a:33
myfunc:{x+x}
-1"last line";
```

Loading it runs both prints and leaves the variable and function defined:

```q
q)\l basic.q
first line
last line
q)a
33
q)myfunc[22]
44
```

### When a script has a bad line

q stops at the first error and does not run the rest of the file. Given `bad.q`:

```q
-1"about to run some bad code";
bad_code_here
-1"running after bad code";
```

the third line never runs. q reports where it failed and suspends; `\` returns to the normal prompt:

```q
q)\l bad.q
about to run some bad code
'bad_code_here
  [3]  /private/tmp/bad.q:2: bad_code_here
                             ^
q))\
q)
```

## Handle command-line parameters

A script loaded at startup usually needs configuration — which database to open, which port to listen on, how much to log. q exposes the command line in two forms, and `.Q` provides the parsing.

### `.z.x` and `.z.X`

[`.z.f`](../../ref/dotz.md#zf-file) holds the script name. [`.z.x`](../../ref/dotz.md#zx-argv) holds the arguments that follow it, with the script name **and q's own single-letter options** removed:

```q
$ q test.q -P 0 -abc 123
q).z.f
`test.q
q).z.x
"-abc"
"123"
```

`-P 0` is one of q's options, so q consumed it and your script never sees it. [`.z.X`](../../ref/dotz.md#zx-raw-command-line) gives the unfiltered line instead, including the executable and q's own options:

```q
$ q somefile.q -customarg 42 -p localhost:17200
q).z.X
,"q"
"somefile.q"
"-customarg"
"42"
"-p"
"localhost:17200"
```

!!! warning "Do not name a parameter after one of q's options"

    q claims the single-letter options it recognizes before the script runs, so a parameter called `-p`, `-s`, or `-q` never reaches `.z.x` — it silently changes how q itself starts. Give your own parameters multi-character names.

### Parse with `.Q.opt`

[`.Q.opt`](../../ref/dotq.md#opt-command-parameters) turns `.z.x` into a dictionary keyed by parameter name, with the leading `-` stripped:

```q
$ q script.q -param1 val1 -param2 val2
q).Q.opt .z.x
param1| "val1"
param2| "val2"
```

A parameter's value is whatever follows it up to the next `-`. Every value is a _list of strings_, whatever its length: none gives the empty list, one gives a one-item list, several give one item each.

```q
$ q script.q -flag -one val1 -many aaa bbb
q).Q.opt .z.x
flag| ()
one | ,"val1"
many| ("aaa";"bbb")
```

!!! warning "A single value is still a list"

    The console renders a one-item list of strings in a way that is easy to misread as a plain string, so check rather than assume:

    ```q
    q)o:.Q.opt .z.x
    q)(type o`one; count o`one)    / general list, one item
    0h 1
    q)10h = type o`one             / not a string
    0b
    ```

    So unwrap it — ``first o`one``, not ``o`one`` — or use `.Q.def` below, which does that for you.

### Add defaults and types with `.Q.def`

[`.Q.def`](../../ref/dotq.md#def-command-defaults) takes a dictionary of defaults and the output of `.Q.opt`, fills in anything the caller omitted, and **casts each supplied value to the type of its default**. That is what removes the string handling:

```q
/ start.q
cfg:.Q.def[([db:`:/tmp/hdb; port:5000i; verbose:0b])] .Q.opt .z.x
-1"db      : ",.Q.s1 cfg`db;
-1"port    : ",.Q.s1 cfg`port;
-1"verbose : ",.Q.s1 cfg`verbose;
```

With nothing supplied, every value is the default:

```bash
$ q start.q -q
db      : `:/tmp/hdb
port    : 5000i
verbose : 0b
```

Supplied values arrive already converted — `port` is an int and `verbose` a boolean, not strings:

```bash
$ q start.q -q -db /data/hdb -port 5010 -verbose 1
db      : `/data/hdb
port    : 5010i
verbose : 1b
```

Defaults must be atoms, since q infers the type from them. A value that cannot be converted becomes a null rather than an error, so validate anything that matters.

!!! warning "A file-symbol default does not produce a file symbol"

    Look closely at `db` above: the default is `` `:/tmp/hdb `` but the override came back as `` `/data/hdb `` — a plain symbol. `.Q.def` casts to the default's *type*, which is symbol, and the leading colon is not part of the type.

    Normalize the path yourself. [`hsym`](../../ref/hsym.md) is idempotent, so it is safe to apply either way:

    ```q
    cfg[`db]:hsym cfg`db
    ```

    ```bash
    $ q start.q -q -db /data/hdb
    db (hsym'd): `:/data/hdb
    ```

### Positional arguments with `.Q.x`

Arguments without a leading `-` are not parameters. [`.Q.x`](../../ref/dotq.md#x-non-command-parameters) collects them, and calling `.Q.opt` sets it as a side effect — pass `.z.X` rather than `.z.x` to include the executable and the positional arguments:

```q
$ q taq.k path/to/source path/to/destn
q)cla:.Q.opt .z.X          / also populates .Q.x
q).Q.x
"/Users/me/q/m64/q"
"path/to/source"
"path/to/destn"
```

## Print output

Write to `stdout`, `stderr`, or a file using the corresponding [file handle](../../basics/handles.md). Negative handles append a newline; positive ones do not:

```q
-1 "this prints with a return character appended to stdout";
-2 "this prints with a return character appended to stderr";
1 "this prints without a return character appended to stdout";
```

```q
q)\l output.q
this prints with a return character appended to stdout
this prints with a return character appended to stderr
this prints without a return character appended to stdoutq)
```

Because the argument is a string, compose it as one. [`.Q.s1`](../../ref/dotq.md#s1-string-representation) renders any value as its console representation, which is what you want for a timestamp from [`.z.P`](../../ref/dotz.md#zp-local-timestamp):

```q
-1 "Current time ",.Q.s1 .z.P;
```

```q
q)\l output.q
Current time 2025.05.28D11:29:57.452093632
```

!!! tip "Printing is not logging"

    `-1` and `-2` are right for a progress message or a one-off diagnostic. They are not a logging framework: there are no severity levels, no structure, no way to route or filter messages, and every caller invents its own format. For anything a process emits in production, define one logging function that adds a timestamp and a severity level, and call it everywhere.

## Multiline expressions

A script can split a long expression across lines. Continuation lines must be **contiguous** — no blank lines — and indented by at least one space:

```q
jt:([forename: "Jacques";
  family:      "Tati";
  dob:         1907.10.09;
  dod:         1982.11.05;
  spouse:      "Micheline Winter";
  children:    3;
  pic:         "https://en.wikipedia.org/wiki/Jacques_Tati#/media/File:Jacques_Tati.jpg" ])

portrait:{
  n:" "sv x`forename`family;              / name
  i:.h.htac[`img;`alt`href!(n;x`pic);""]; / img
  a:"age ",string .[-;x`dod`dob]div 365;  / age
  c:", "sv(n;"d. ",4#string x`dod;a);     / caption
  i,"<br>",.h.htac[`p;([style:"font-style:italic"]);c] }
```

Both definitions use the bracketed dictionary syntax, which names each entry inline and keeps a long dictionary readable down the page.

!!! note "Reserved words cannot be dictionary keys"

    The bracketed syntax derives each key from the name before the colon, so a name that is already a q keyword is an assignment error:

    ```q
    q)([first: "Jacques"])
    'assign
      [0]  ([first: "Jacques"])
                  ^
    ```

    That is why the entry above is `forename`. Where you need a key that collides with a keyword, build the dictionary from explicit symbols instead — `` (`first`family)!("Jacques";"Tati") ``.

## Exit from a script

A script often runs as a batch job: it parses a CSV file, transforms the data, sends the result to another q process that stores it, and ends. Whatever starts the job — a shell, a scheduler, a pipeline — learns the outcome only from the script's _exit code_. By convention, `0` means success and a positive number means failure.

[`exit`](../../ref/exit.md) ends the q process with the code you give it:

```q
exit 0      / success
```

Exit codes range from 0 to 255. Use a different positive code for each kind of failure so that the caller can tell them apart.

### Fail with a wrapper

It is typical to introduce a small `fail` function that writes a message to stderr and exits with a positive code:

```q
fail:{[code;msg] -2 msg; exit code}
...
if[not count data; fail[2;"no rows in input"]]
```

Call it wherever a step can fail. Do not rely on q to end with a failure code on its own: when q hits an uncaught error during startup, it prints the error and suspends at a debug prompt, as described in [when a script has a bad line](#when-a-script-has-a-bad-line). A script run from a terminal then waits for input and never finishes. Trap errors with [`@`](../../ref/apply.md) and pass them to `fail`.

### Keep the script open while you develop

End the script with `exit 0` so the job completes when the work is done. During development, you want to stay in the q session to inspect variables, so a common practice is to wrap the final exit in a check for a `-debug` parameter, read with [`.Q.opt`](#parse-with-qopt):

```q
cfg:.Q.opt .z.x

/ ... the work of the script ...

if[not `debug in key cfg; exit 0];
```

Run `q load.q -debug` to keep the session open after the script finishes, and `q load.q` to run it as a job.

## Comments

A `/` starts a comment, either on its own line or after an expression:

```q
a:22 / this is a comment
```

Scripts additionally support comment blocks.

### Multiline comments

Open with a line containing only `/` and close with a line containing only `\`:

```q
/
  This is a comment block.
  q ignores everything in it.

  And I mean everything.
  2+2
\
```

### Trailing comments

A lone `\` that does not close a block starts a **trailing** comment: q ignores everything after it, and there is no way to end it.

That makes it a useful way to keep a script's entry point out of the load. Here the script defines its functions when loaded, leaving the session available to explore. The `\` parks the two lines that run and exit:

```q
foo:42
bar:"quick brown fox"
main:{x,y}

\
main[foo;bar]
exit 0
```

## Find information about a script

### The name of the initial script

[`.z.f`](../../ref/dotz.md#zf-file) holds the filename passed to q on the command line. A `myscript.q` containing `-1"Executing script ",string .z.f;` prints:

```q
$ q myscript.q -q
Executing script myscript.q
```

### Find where a function is defined

[`value`](../../ref/value.md#lambda) on a lambda returns its internals, including the script it came from:

```q
q)value f
0x6261410003
`x`y
`symbol$()
,`
5 3 4 2 2
"..f"
"/private/tmp/test.q"
1
"{x+y}"
```

The script path is the third element from the end. The number of elements varies between functions, so take it relative to the length rather than at a fixed index:

```q
q)first -3# value f
"/private/tmp/test.q"
```

A function defined at a prompt rather than in a file has an empty string there. The same idiom works inside the debugger on [`.z.s`](../../ref/dotz.md#zs-self), to find out where the function you are suspended in came from — see [the function you are inside](debug.md#see-the-function-you-are-inside).

## Run a script as a shebang

To make a script a standalone executable, give it a [shebang](https://en.wikipedia.org/wiki/Shebang_(Unix)) line:

```bash
$ more ./test.q
#!/usr/bin/env q
2+3
\\

$ chmod +x ./test.q

$ ./test.q
KDB+ 4.1 2026.10.23 Copyright (C) 1993-2026 Kx Systems
...
5
```

## Obfuscate code for distribution

To distribute code without shipping readable source, [`\_`](../../basics/syscmds.md#_-hide-q-code) writes an obfuscated copy of a script. Given `hide.q`:

```q
hiddenFunc:{val+x+y};
val:55;
```

Loaded normally, the source is there for anyone to read, in the file and at run time:

```q
q)\l hide.q
q)hiddenFunc
{val+x+y}
```

`\_` produces a new file with a trailing underscore:

```q
q)\_ hide.q
`hide.q_
```

Its contents are no longer legible:

```bash
$ cat hide.q_
016 262 207 313 } 226 331 306 020 335 016 303 374 , , \r ...
```

Load that instead and the function still works, but its definition reads as `locked` and `value` yields no source and no script path:

```q
q)\l hide.q_
q)hiddenFunc
locked
q)hiddenFunc[2;5]
62
q)value hiddenFunc
`byte$()
`x`y
`symbol$()
``val
`long$()
"..hiddenFunc"
""
-1
"locked"
```

!!! warning "This is obfuscation, not encryption"

    There is no key and nothing is decrypted at load time — `\_` removes the source text and scrambles the bytecode so it cannot be read back. It raises the effort needed to inspect your logic; it is not a security control, so do not rely on it to protect a secret.

    Its scope is narrow, too. Only the **bodies of functions** become unreadable:

    - **Data is untouched.** `val` is still there to read and to change:

        ```q
        q)val
        55
        q)val:0
        q)hiddenFunc[2;5]
        7
        ```

    - **You can still redefine a locked function**, so the behavior is not protected either:

        ```q
        q)hiddenFunc:{y-x}
        q)hiddenFunc[2;5]
        3
        ```

!!! danger "Keep the original"

    `\_` does not keep a readable copy. Delete `hide.q` and the source is gone — treat the obfuscated file as a build artifact and keep the original in version control.

## Next steps

- Diagnose a script that fails with [debug q code](debug.md).
- Write the functions the script holds: [how to work with functions](work-with-functions.md).
- Read the references: the [`\l` load command](../../basics/syscmds.md#l-load-file-or-directory), the [`\d` directory command](../../basics/syscmds.md#d-directory), the [`\_` hide-code command](../../basics/syscmds.md#_-hide-q-code), [command-line options](../../basics/cmdline.md), [namespaces](../../basics/namespaces.md), and for parameters [`.z.x`](../../ref/dotz.md#zx-argv), [`.Q.opt`](../../ref/dotq.md#opt-command-parameters), and [`.Q.def`](../../ref/dotq.md#def-command-defaults).
