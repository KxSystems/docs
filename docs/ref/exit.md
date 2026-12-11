---
title: exit – Reference – kdb+ and q documentation
description: exit is a q keyword that ends a kdb+ process with a specified exit code.
author: KX Systems, Inc., a subsidiary of KX Software Limited
---
# `exit`


_Terminate kdb+_

```syntax
exit x    exit[x]
```

Where `x` is a non-negative integer, ends the kdb+ process with `x` as the exit code.

```q
q)exit 42
```

```bash
$ echo $?
42
```

The operating system keeps only the lowest 8 bits of the exit code, so `exit 256` exits with status 0.
A non-integer argument, such as a float or a symbol, signals a `type` error.

!!! warning "`exit` does not ask for confirmation at the console"

    Before exiting, q calls [`.z.exit`](dotz.md#zexit-action-on-exit) if it is defined.

[`reval`](eval.md#reval) and [`-u 1` on the command line](../basics/cmdline.md#-u-disable-syscmds) block `exit` for messages from clients. A blocked `exit` signals an `access` error. (Since V4.1t 2021.07.12.)

----

[`.z.exit`](dotz.md#zexit-action-on-exit) (action on exit)
<br>

[Controlling evaluation](../basics/control.md),
[Debugging](../learn/basics/debug.md)
