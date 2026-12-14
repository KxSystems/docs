---
title: Secure and monitor IPC connections
description: How to authenticate q IPC clients, make their requests read-only with -u, -b, and reval, and track and interrupt their connections.
date: December 2026
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: [q, IPC, security, authentication, authorization, password file, -u, -b, reval, read-only, .z.pw, .z.pg, .z.ps, monitoring]
---

# Secure and monitor IPC connections

_This page explains how to secure a q server: authenticate the clients that connect, restrict what they can run, and monitor and interrupt their connections in production._

A q process with an open port accepts whatever a client that can connect chooses to send. Interprocess communication (IPC) has no security of its own. By default the server evaluates that input with the full rights of the process: a client can read and overwrite any variable, run shell commands through [`system`](../../ref/system.md), delete files, or stop the process with [`exit`](../../ref/exit.md). Authentication and authorization are what stand between a listening port and arbitrary code execution.

## Authentication and authorization

Authentication decides who may connect. Authorization decides what a connected client may do. q provides command-line options for both, and callbacks in the [`.z` namespace](../../ref/dotz.md) for your own logic.

### Authentication

For username and password authentication, start the q process with a password file, which lists one `user:password` pair per line. q checks each client's credentials against the file as it connects, and rejects a mismatch before any of your code runs.

| Option | Effect |
| --- | --- |
| [`-u file`](../../basics/cmdline.md#-u-usr-pwd-local) | Checks passwords, and also applies the restrictions of `-u 1` (see [Authorization](#authorization)) to every client |
| [`-U file`](../../basics/cmdline.md#-u-usr-pwd) | Checks passwords only |

Prefer `-u`. Store passwords in the file as SHA-1 hashes, never as plain text. q also accepts MD5 hashes, but MD5 is not safe. [Control user access](entitlements.md#authenticate-users) shows how to create the file.

To check credentials another way, such as against Lightweight Directory Access Protocol (LDAP) or Kerberos, define the [`.z.pw`](../../ref/dotz.md#zpw-validate-user) callback instead of using a password file. It receives the username and password, and returns a boolean that admits or rejects the connection.

After authentication, [`.z.u`](../../ref/dotz.md#zu-user-id) is the name of the user who sent the current request. Without authentication, it is whatever name the client puts in its connection string.

!!! warning "Passwords travel in clear text"

    A client sends its password over the connection in clear text, whichever way the server checks it. Use [TLS](ssl.md) for every connection that leaves the host.

### Authorization

There is no robust way to tell from the text or the [parse tree](../../basics/parsetrees.md) of a query what it will do when it runs: q can build names and code at run time, for example with ``value "tr","ade"``. Don't authorize free-form queries by inspecting them. Restrict what they can do while they run instead.

Two command-line options restrict every request from every client:

| Option | Blocks |
| --- | --- |
| [`-u 1`](../../basics/cmdline.md#-u-disable-syscmds) | System commands, including `\\`, the [`exit`](../../ref/exit.md) and [`hdel`](../../ref/hdel.md) keywords, and access to files outside the working directory. A password file given with `-u` applies the same restrictions. |
| [`-b`](../../basics/cmdline.md#-b-blocked) | Any change to a global variable |

A historical database (HDB) that no client should change can run with both, and needs no code:

```bash
q hdb.q -p 5000 -u users.txt -b
```

!!! warning "Make the database root the working directory when you use `-u` or `reval`"

    Both allow clients to read files only under the working directory. If an HDB loads its database without changing into the database directory, as ``.Q.lo[db;0b;0b]`` does, every query fails with `'access`. Load the database with [`\l`](../../basics/syscmds.md#l-load-file-or-directory), or with [`.Q.lo`](../../ref/dotq.md#lo-load-without) and its `cd` argument set to `1b`, such as ``.Q.lo[`$"/data/hdb";1b;0b]``. Either way, the database root becomes the working directory.

`-b` blocks writes from every client, so a process that must accept some writes cannot use it. A real-time database (RDB), for example, receives its updates from a tickerplant as client messages. To make individual requests read-only, evaluate them with [`reval`](../../ref/eval.md#reval) in the [`.z.pg`](../../ref/dotz.md#zpg-get) (synchronous) and [`.z.ps`](../../ref/dotz.md#zps-set) (asynchronous) callbacks. `reval` evaluates a request as if `-u 1` and `-b` were in force:

```q
q)\p 5000
q)t:([]sym:`a`b`c; p:1 2 3.)
q)f:{[s] select from t where sym in s}
q).z.pg:.z.ps:{reval (value;enlist x)}
```

`(value;enlist x)` is a parse tree that applies [`value`](../../ref/value.md) to the request, so the handler accepts both forms a client can send: a string, and a function call in list form, such as ``(`f;`a`b)``. A client can still read and call anything, but cannot change anything, however the change is written:

```q
q)h:hopen `::5000
q)h(`f;`a`b)
sym p
-----
a   1
b   2
q)h"t:0#t"
'noupdate: `. `t
q)h"{`t set 0#t}[]"
'noupdate: `. `t
q)h"value \"t:0#t\""
'noupdate: `. `t
q)h"system\"ls\""
'sys
```

A rejected asynchronous message has no reply, so its error appears on the server console only.

To give different users different rights, check the user in the handler before you evaluate the request. [Control user access](entitlements.md) grants named functions to users, makes free-form queries read-only for some users and not others, and filters the rows each user sees.

## Monitor connections

### Track open connections

To inspect the connections a server holds:

- [`.z.H`](../../ref/dotz.md#zh-active-sockets) returns the active socket handles
- [`-38!x`](../../basics/internal.md#-38x-socket-table) returns a dictionary describing the open sockets in detail

For your own tracking, maintain a table of connected clients from the [`.z.po`](../../ref/dotz.md#zpo-open) (open) and [`.z.pc`](../../ref/dotz.md#zpc-close) (close) callbacks. [Log connections](../../database/query-audit.md#log-connections) shows how to log each connection with its user and address.

### Interrupt a request

To abandon a long-running synchronous query, send an interrupt signal to the **client** process, such as `kill -s INT <PID>`. The client receives an `'rcv handle` error, and the handle becomes unusable:

```q
q)h"system\"sleep 30\""   / a long-running query blocks the client
```

Interrupting the client process from another terminal ends the wait, and the client console reports:

```q
'rcv handle: 4. OS reports: Interrupted system call
  [0]  h"system\"sleep 30\""
       ^
```

The handle is broken from that point on, so reconnect before you send anything else:

```q
q)h"1+1"
'Cannot write to handle 4. OS reports: Bad file descriptor
  [0]  h"1+1"
       ^
```

!!! note "The interrupt stops the client waiting, not the server working"

    The server carries on evaluating the query it was sent, so the interrupt doesn't free the server. To cap server-side work, start the server with the [`-T` timeout option](../../basics/cmdline.md#-t-timeout), which abandons a query that runs too long.

## Next steps

- [IPC basics](overview.md) — connections, synchronous requests, and the `.z` server callbacks.
- [Asynchronous communication](async.md) — why an unprotected server that runs client-supplied functions is a particular risk.
- [Configure listening ports](listening-port.md) — narrow a process's exposure by binding to localhost.
- [Encrypt connections with SSL/TLS](ssl.md) — protect credentials and data in transit.
- [Control user access](entitlements.md) — user classes, function grants, read-only queries with `reval`, and row-level entitlements.
- [Log and audit queries](../../database/query-audit.md) — record every query and connection a process serves.
