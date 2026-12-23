---
title: Command line options | Basics | kdb+ and q documentation
description: Command-line syntax for invoking q and list of the command-line options
author: Stephen Taylor
keywords: command, file, kdb+, line, option, q
---
# :fontawesome-solid-terminal: Command line options




The command line for invoking kdb+ has the form:

<div markdown="1" class="typewriter">
q [[file](#file)] [-option [parameters] … ]

**Options**
 [-b blocked](#-b-blocked)                    [-q quiet mode](#-q-quiet-mode)
 [-c console size](#-c-console-size)               [-r replicate](#-r-replicate)
 [-C HTTP size](#-c-http-size)                  [-s secondary threads](#-s-secondary-threads)
 [-e error traps](#-e-error-traps)                [-S random seed](#-s-random-seed)
 [-E TLS Server Mode](#-e-tls-server-mode)            [-t timer ticks](#-t-timer-ticks)
 [-g garbage collection](#-g-garbage-collection)         [-T timeout](#-t-timeout)
 [-l log updates](#-l-log-updates)                [-u disable syscmds](#-u-disable-syscmds)
 [-L log sync](#-l-log-sync)                   [-u usr-pwd local](#-u-usr-pwd-local)
 [-m memory domain](#-m-memory-domain)              [-U usr-pwd](#-u-usr-pwd)
 [-o UTC offset](#-o-utc-offset)                 [-w workspace](#-w-workspace)
 [-p listening port](#-p-listening-port)             [-W start week](#-w-start-week)
 [-P display precision](#-p-display-precision)          [-z date format](#-z-date-format)                                     
</div>

:fontawesome-solid-book:
[`.z.x`](../ref/dotz.md#zx-argv) (argv),
[`.z.X`](../ref/dotz.md#zx-raw-command-line) (raw command line)


## file

This is either the script to load (\*.q, \*.k, \*.s), or a file or a directory.

```bash
$ q sp.q
KDB+ 3.5t 2017.02.28 Copyright (C) 1993-2017 Kx Systems
m32/ 4()core 8192MB sjt mint.local 192.168.0.39 NONEXPIRE
```

```q
+`p`city!(`p$`p1`p2`p3`p4`p5`p6`p1`p2;`london`london`london`london`london`lon..
(`s#+(,`color)!,`s#`blue`green`red)!+(,`qty)!,900 1000 1200
+`s`p`qty!(`s$`s1`s1`s1`s2`s3`s4;`p$`p1`p4`p6`p2`p2`p4;300 200 100 400 200 300)
q)
```

!!! warning "Operating systems may create hidden files, such as `.DS_Store`, that block loading of a directory."


## `-b` (blocked)

```syntax
-b
```

Block write-access to a kdb+ database, for any handle context ([`.z.w`](../ref/dotz.md#zw-handle)) other than 0.
Blocks the [`hdel`](../ref/hdel.md) keyword (since V4.1t 2021.10.13, V4.0 2023.08.11) and [`hopen`](../ref/hopen.md) of a file (since 4.1t 2021.10.13, 4.0 2023.08.11).

```bash
~/q$ q -b
```

```q
q)aa:([]bb:til 4)
q)\p 5001
q)
```

and in another task

```q
q)h:hopen 5001
q)h"count aa"
4
q)h"aa:10#aa"
'noupdate
q)
```

Use [`\_`](syscmds.md#_-hide-q-code) to check if client write-access is blocked:

```q
~/q$ q -b
..
q)\_
1b
```



## `-c` (console size)

```syntax
-c r c
```

Sets the maximum console rows and columns. The default is 25 80.

:fontawesome-solid-book-open:
[`\c` system command](syscmds.md#c-console-size) for detail


## `-C` (HTTP size)

```syntax
-C r c
```

Sets the maximum HTTP display rows and columns.

:fontawesome-solid-book-open:
[`\C` system command](syscmds.md#c-http-size) for detail



## `-e` (error traps)

```syntax
-e [0|1|2]
```

Sets error-trapping mode. The default is 0 (off).

:fontawesome-solid-book-open:
[`\e` system command](syscmds.md#e-error-trap-clients) for detail



## `-E` (TLS Server Mode)

```syntax
-E 0        / plain
-E 1        / plain & TLS
-E 2        / TLS only
```

Since V3.4.

:fontawesome-solid-book-open:
[`\E` system command](syscmds.md#e-tls-server-mode)
<br>
:fontawesome-solid-graduation-cap:
[SSL/TLS](../learn/io_and_communication/ssl.md#step-2-configure-and-start-the-server)


## `-g` (garbage collection)

```syntax
-g 0        / deferred (default)
-g 1        / immediate
```

Sets garbage-collection mode.

:fontawesome-solid-book-open:
[`\g` system command](syscmds.md#g-garbage-collection-mode) for detail



## `-l` (log updates)

```syntax
-l
```

Logs updates to the file system.

:fontawesome-solid-graduation-cap:
[Logging](../kb/logging.md)


## `-L` (log sync)

```syntax
-L
```

As [`-l`](#-l-log-updates), but sync logging.

:fontawesome-solid-graduation-cap:
[Logging](../kb/logging.md)


## `-m` (memory-domain)

```syntax
-m path
```

Memory can be backed by a filesystem, allowing use of DAX-enabled filesystems (e.g. AppDirect) as a non-persistent memory extension for kdb+.

This command-line option directs kdb+ to use the filesystem path specified as a separate memory domain. This splits every thread’s heap into two:

```txt
domain description
--------------------------------------------------------------------------
0      regular anonymous memory, active and used for all allocs by default
1      filesystem-backed memory
```

The [`.m` namespace](../ref/dotm.md#memory-backed-files) is reserved for objects in memory domain 1, however names from other namespaces can reference them too, e.g. `a:.m.a:1 2 3`



## `-o` (UTC offset)

```syntax
-o N
```

Sets the local time offset as `N` hours from UTC, or minutes if `abs[N]>23`. It affects [`.z.Z`](../ref/dotz.md#zz-local-datetime).

:fontawesome-solid-book-open:
[`\o` system command](syscmds.md#o-offset-from-utc) for detail


## `-p` (listening port)

_Set listening port_

```syntax
-p [rp,][hostname:](portnumber|servicename)
```

See 
:fontawesome-solid-book-open:
[Listening port](../learn/io_and_communication/listening-port.md) for detail.

:fontawesome-solid-book:
[`hopen`](../ref/hopen.md)
<br>
:fontawesome-solid-book-open:
[`\p` system command](syscmds.md#p-listening-port)
<br>
:fontawesome-solid-graduation-cap:
[Multithreaded input mode](../learn/io_and_communication/listening-port.md#multi-threaded-input-mode),
[Changes in 3.5](../releases/ChangesIn3.5.md#socket-sharding)
<br>
:fontawesome-regular-map:
[Socket sharding with kdb+ and Linux](../wp/socket-sharding/index.md)



## `-P` (display precision)

```syntax
-P N
```

Display precision for floating-point numbers, that is, the number of digits shown.

:fontawesome-solid-book-open:
[`\P` system command](syscmds.md#p-precision) for detail


## `-q` (quiet mode)

```syntax
-q
```

Quiet mode: no startup banner text or session prompts. Typically used where no console is required.

```bash
~/q$ q
KDB+ 3.5t 2017.02.28 Copyright (C) 1993-2017 Kx Systems
…
```

```q
q)2+2
4
q)
```

and with `-q`

```bash
~/q$ q -q
```

```q
2+2
4
```

:fontawesome-solid-book:
[`.z.q`](../ref/dotz.md#zq-quiet-mode) (quiet mode)


## `-r` (replicate)

```syntax
-r :host:port[:user[:password]]
```

Replicate from `:host:port`.

:fontawesome-solid-book-open:
[`\r` system command](syscmds.md#r-replication-primary)

:fontawesome-solid-book-open:
[Replication](../kb/logging.md#replication)


## `-s` (secondary threads)

```syntax
-s N
```

Number of secondary threads or processes available for parallel processing.

:fontawesome-solid-book-open:
[`\s` system command](syscmds.md#s-number-of-secondary-threads) for detail


## `-S` (random seed)

```syntax
-S N
```

Sets `N` as value of random seed.

:fontawesome-solid-book-open:
[`\S` system command](syscmds.md#s-random-seed) for detail
<br>
:fontawesome-solid-book:
[Roll, Deal](../ref/deal.md#seed)


## `-t` (timer ticks)

```syntax
-t N
```

Period in milliseconds between timer ticks. Default is 0, for no timer.

:fontawesome-solid-book-open:
[`\t` system command](syscmds.md#t-timer) for detail


## `-T` (timeout)

```syntax
-T N
```

Timeout in seconds for client queries, that is, the maximum time a client call can execute. Default is 0, for no timeout.

:fontawesome-solid-book-open:
[`\T` system command](syscmds.md#t-timeout) for detail


## `-u` (disable syscmds)
## `-u` (usr-pwd local)
## `-U` (usr-pwd)

```syntax
-u 1        / blocks system functions and file access
-U file     / sets password file, blocks \x
-u file     / both the above
```

`-u 1` disables 

- system commands from a remote (signals `'access`), including exit via `"\\"`
- access to files outside the current directory for any handle context ([`.z.w`](../ref/dotz.md#zw-handle)) other than 0. You can enable segmented database partitions that use directories outside the current working directory with the method in [Using symlinks](../database/segment.md#using-symlinks).
- [`hopen`](../ref/hopen.md) on a FIFO (since 4.1t 2021.10.13, 4.0 2023.08.11)
- [`hopen`](../ref/hopen.md) of a file (since 4.1t 2021.10.13, 4.0 2023.08.11)
- the [`exit`](../ref/exit.md) keyword (since 4.1t 2021.07.12)
- the [`hdel`](../ref/hdel.md) keyword (since V4.1t 2021.10.13, V4.0 2023.08.11)

??? danger "Only a simple protection against “wrong” queries"

    For example, setting a system command in `.z.ts` and starting the timer still works. The right system command could expose a terminal, so the user running the database could be fully impersonated and compromised from then on.

`-U file`

-   sets a password file
-   disables [`\x`](syscmds.md#x-expunge) (even on the local console)

The password file is a text file with one credential on each line, and no trailing blank lines.

```txt
user1:password1
user2:password2
```

The password can be

- plain text
- an MD5 hash of the password
- an SHA-1 hash of the password (since V4.0 2020.03.17)

```q
q)raze string md5 "this is my password"
"210d53992dff432ec1b1a9698af9da16"
q)raze string -33!"mypassword" / -33! calculates sha1
"91dfd9ddb4198affc5c194cd8ce6d338fde470e2"
```

:fontawesome-solid-book-open:
Internal function [`-33!`](internal.md#-33x-sha-1-hash)

`-u file` combines the above: it is equivalent to `-u 1 -U file`.


## `-w` (workspace)

```syntax
-w N
```

Workspace limit in MB for the heap across threads for [memory domain](../ref/dotm.md#memory-backed-files) 0.
Default is 0: no limit.

:fontawesome-solid-book-open:
[`\w` system command](syscmds.md#w-workspace) for detail
<br>
:fontawesome-solid-book-open:
[`.Q.w`](../ref/dotq.md#w-memory-stats)

!!! detail "Before V4.0 2020.03.17 this command set the limit for the heap per thread."

!!! tip "Other ways to limit resources"

    On Linux systems, administrators might prefer [cgroups](https://en.wikipedia.org/wiki/Cgroups) as a way of limiting resources.

    On Unix systems, you can constrain memory usage with `ulimit`. For example:

    ```bash
    ulimit -v 262144
    ```

    limits virtual address space to 256MB.


## `-W` (start week)

```syntax
-W N
```

Set the start-of-week offset, where 0 is Saturday. The default is 2, which is Monday.

:fontawesome-solid-book-open:
[`\W` system command](syscmds.md#w-week-offset) for detail


## `-z` (date format)

```syntax
-z [0|1]
```

Set the format for `"D"$` date parsing.

:fontawesome-solid-book-open:
[`\z` system command](syscmds.md#z-date-parsing) for detail


[![xkcd comic about the tar command](../img/xkcd.tar.png)](https://xkcd.com/1168/)
_xkcd.com_
