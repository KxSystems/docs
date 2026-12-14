---
title: Control user access
description: How to grant users different levels of access, from calling named functions to running read-only free-form queries, with reval, function grants, and row-level filters applied to every IPC and HTTP request.
date: December 2026
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: [q, entitlements, permissions, access control, authorization, reval, read-only, stored procedures, row-level security, .z.u, .z.pg, .z.ps, .h.val]
---

# Control user access

_This page explains how to give each user of a q server the access their role needs: calling only the functions they are granted, seeing only the rows they are entitled to, or running read-only free-form queries. It builds a small entitlement layer in q and applies it to IPC and HTTP requests._

[Authentication](security.md#authentication) decides who may connect. Once a client is connected, a q server by default evaluates whatever it sends, with the same rights as the process itself. A client can read every variable, overwrite tables, run shell commands through [`system`](../../ref/system.md), or stop the process with [`exit`](../../ref/exit.md). Entitlements decide what each authenticated user may do.

This page sorts users into three classes, a common split in enterprise q systems:

| Class | May |
| --- | --- |
| **user** | Call only the server functions they are granted, with their own arguments |
| **poweruser** | Run free-form queries that read data, and call granted functions, but change nothing on the server |
| **superuser** | Run any q code, within the limits the process sets at startup |

The page also restricts the rows that a function returns to the symbols each user is entitled to see.

## Prerequisites

- kdb+ 4.1 or later
- [Datagen](https://github.com/KxSystems/datagen/blob/main/docs/references/capmkts.md#q-41-compatibility) (`core.q`), for sample data
- Familiarity with [IPC basics](overview.md): opening a handle and sending a synchronous request
- Familiarity with [parse trees](../../basics/parsetrees.md), the form in which q represents a query before it evaluates it

## Authenticate users

Entitlements key on [`.z.u`](../../ref/dotz.md#zu-user-id), the name of the user who sent the current request. Without authentication, `.z.u` is whatever name the client puts in its connection string: a client that opens ``hopen `::5000:carol`` is `carol`, whoever is running it. Always start an entitled server with authentication.

The simplest form is a password file, one `user:password` line per user. Never store passwords in plain text. q also accepts MD5 hashes, but MD5 is not safe, so store SHA-1 hashes. [`-33!`](../../basics/internal.md#-33x-sha-1-hash) calculates the hash:

```q
q)`:users.txt 0: {x,":",raze string -33!y}'[("alice";"bob";"carol");("apw";"bpw";"cpw")]
```

```bash
$ cat users.txt
alice:b4658fdd7fbd645c2859b0e39d71018f32058d12
bob:d477e7be8bafb75fa41e43f4ce75081b10f27d87
carol:ee7f92c2340d75c28a753294f7a9f57a3233aa67
```

Start the server with [`-u users.txt`](../../basics/cmdline.md#-u-usr-pwd-local), and q rejects any connection whose username and password don't match the file, before any of your code runs. The hashes in the file are not salted, so restrict who can read the file.

`-u` with a file also applies the restrictions of [`-u 1`](../../basics/cmdline.md#-u-disable-syscmds) to every client, superusers included. Clients cannot run system commands, stop the process with [`exit`](../../ref/exit.md) or `\\`, or open, read, or delete files outside the working directory. Your entitlement code then runs inside these limits, so a gap in it cannot reach the shell or the file system. Start the server with [`-U users.txt`](../../basics/cmdline.md#-u-usr-pwd) instead only if superusers must run system commands.

To check credentials against a directory service, such as Lightweight Directory Access Protocol (LDAP), define [`.z.pw`](../../ref/dotz.md#zpw-validate-user) instead of using a password file, and start the server with `-u 1` to keep the same restrictions.

!!! warning "Passwords travel in clear text"

    Whichever way the server checks credentials, a client sends its password over the connection in clear text. Anyone who can watch the network can read it. Use [TLS](ssl.md) for every connection that leaves the host.

## Define the entitlements

Keep the entitlements as ordinary q data, so that you can load them from a file or a reference database and change them without changing code. This example uses three dictionaries:

```q
/ entitlements: the class of each user, who may call each function, and the symbols each user may see
.perm.class:([alice:`user; bob:`poweruser; carol:`superuser])
.perm.fns:([vwap:`alice`bob; lastPrice:enlist`bob])
.perm.syms:([alice:`AAPL`MSFT; bob:`$()])
```

- `alice` is a user. She may call `vwap`, and only for `AAPL` and `MSFT`.
- `bob` is a poweruser. He may call `vwap` and `lastPrice`, and an empty symbol list means he sees every symbol.
- `carol` is a superuser and needs no grants.

A user who has authenticated but is not in `.perm.class` has a null class, and the server denies all of their requests.

## Make free-form queries read-only

A poweruser sends queries as text, such as ``"select from trade where sym=`IBM"``. Checking such text for anything that writes is close to impossible: q can build a name at run time, as in ``value "tr","ade"``, or hide an assignment inside a lambda in a `where` clause. Instead, evaluate the parsed query with [`reval`](../../ref/eval.md#reval).

`reval` evaluates a parse tree as if the process had been started with [`-u 1`](../../basics/cmdline.md#-u-disable-syscmds) and [`-b`](../../basics/cmdline.md#-b-blocked). A server started with `-u` already has the first set of restrictions, and `reval` adds the second for the requests you pass to it. For any request that arrives through a client handle, it:

- blocks every change to a global variable, however deeply it is nested in the query
- blocks [`system`](../../ref/system.md) and other system commands, [`exit`](../../ref/exit.md), and writes to the file system, such as [`hdel`](../../ref/hdel.md)
- allows reads of files only in the working directory and below

```q
c=`poweruser; $[10h=type x; reval parse x; .perm.call x]
```

A string is parsed and evaluated with `reval`. Anything else that a poweruser sends is a function call, which goes through the same checks as a user's.

!!! warning "Make the database root the working directory when you use `reval` or `-u`"

    `reval` and `-u` allow clients to read files only under the working directory, so a historical database (HDB) must make its database root the working directory when it loads, or every query fails with `'access`. See [Authorization](security.md#authorization).

## Allow only granted functions

A user may call only the functions they are granted. Require the request to be a function call in list form, ``(`name;arg1;arg2;...)``, rather than a string. In list form, the arguments arrive as data: q passes them to the function as they are and never evaluates them as names or code. There is nothing for a user to inject, and no string to parse.

```q
/ evaluate a function call (`name;arg1;...) if the current user is entitled to it
.perm.call:{[x]
  if[not (type[x] in 0 11h) and -11h=type f:first x; '"send a function call: (`name;arg1;...)"];
  if[not .z.u in .perm.fns f; '"not entitled: ",string f];
  reval (value;enlist x)}
```

- A call whose arguments are all symbols, such as ``(`vwap;`AAPL)``, arrives as a symbol vector (type `11h`), and any other call as a general list (type `0h`).
- The function name must be a granted key of `.perm.fns`. A name that is not a key, such as `.perm.run`, has no grants.
- The call runs under `reval` too, so a granted function cannot change server state on a user's behalf. If a function must write, for example to cache a result, call it with [`value`](../../ref/value.md) instead, and review that function as carefully as the entitlement code.

## Filter rows by user

A granted function can still return data that a user is not entitled to see. Apply row-level entitlements inside the function, where your code, not the client, decides what to read. The function looks up the current user with `.z.u`:

```q
/ the symbols in s that the current user may see; an empty list means all symbols
.perm.entitled:{[s] s:(),s; $[count e:.perm.syms .z.u; s inter e; s]}

/ business logic clients call
vwap:{[s] select vwap:size wavg price by sym from trade where sym in .perm.entitled s}
lastPrice:{[s] select last price by sym from trade where sym in .perm.entitled s}
```

`(),s` turns a single symbol into a list, so that [`inter`](../../ref/inter.md) accepts it. The same pattern works for any column that carries an entitlement, such as a region, a desk, or a client account.

## Route every entry point through one check

A request can reach the server through several callbacks. Define one function that applies the entitlements by class, and install it on each entry point the process accepts:

```q
/ evaluate a request according to the class of the current user
.perm.run:{[x]
  c:.perm.class .z.u;
  $[c=`superuser; value x;
    c=`poweruser; $[10h=type x; reval parse x; .perm.call x];
    c=`user; .perm.call x;
    '"access denied"]}

.z.pg:.perm.run
.z.ps:.perm.run
.h.val:.perm.run
```

| Callback | Requests |
| --- | --- |
| [`.z.pg`](../../ref/dotz.md#zpg-get) | Synchronous IPC requests. The client receives any error. |
| [`.z.ps`](../../ref/dotz.md#zps-set) | Asynchronous IPC messages. There is no reply, so a rejected message produces an error on the server console only. |
| [`.h.val`](../../ref/doth.md#hval-value) | Queries in URLs, such as `http://host:5000/?count trade`, which the default HTTP handler [`.z.ph`](../../ref/dotz.md#zph-http-get) evaluates through `.h.val`. HTTP clients authenticate with [basic access authentication or `.z.ac`](http.md#authenticate-requests), which sets `.z.u`. |

If you define [`.z.pp`](../../ref/dotz.md#zpp-http-post) for HTTP POST requests or [`.z.ws`](../../ref/dotz.md#zws-websockets) for WebSocket messages, route their requests through `.perm.run` too. An entry point that skips the check gives every user superuser rights.

## Verify results

Save the following script as `entitlements.q`. It combines the code from the sections above with in-memory sample tables from Datagen. Download `core.q` to the directory that holds `entitlements.q`:

```q
\l core.q
(trade; ; ): .capmkts.getInMemoryTables ([tbls: `trade])

/ entitlements: the class of each user, who may call each function, and the symbols each user may see
.perm.class:([alice:`user; bob:`poweruser; carol:`superuser])
.perm.fns:([vwap:`alice`bob; lastPrice:enlist`bob])
.perm.syms:([alice:`AAPL`MSFT; bob:`$()])

/ the symbols in s that the current user may see; an empty list means all symbols
.perm.entitled:{[s] s:(),s; $[count e:.perm.syms .z.u; s inter e; s]}

/ business logic clients call
vwap:{[s] select vwap:size wavg price by sym from trade where sym in .perm.entitled s}
lastPrice:{[s] select last price by sym from trade where sym in .perm.entitled s}

/ evaluate a function call (`name;arg1;...) if the current user is entitled to it
.perm.call:{[x]
  if[not (type[x] in 0 11h) and -11h=type f:first x; '"send a function call: (`name;arg1;...)"];
  if[not .z.u in .perm.fns f; '"not entitled: ",string f];
  reval (value;enlist x)}

/ evaluate a request according to the class of the current user
.perm.run:{[x]
  c:.perm.class .z.u;
  $[c=`superuser; value x;
    c=`poweruser; $[10h=type x; reval parse x; .perm.call x];
    c=`user; .perm.call x;
    '"access denied"]}

.z.pg:.perm.run
.z.ps:.perm.run
.h.val:.perm.run
```

Start the server with the password file from [Authenticate users](#authenticate-users):

```bash
q entitlements.q -p 5000 -u users.txt
```

In another q session, connect as `alice`. She can call `vwap`, but it returns only her symbols. She cannot call `lastPrice` or send a free-form query, and a name passed as an argument is data, not a variable reference:

```q
q)h:hopen `::5000:alice:apw
q)h(`vwap;`AAPL`IBM`MSFT)
sym | vwap
----| --------
AAPL| 270.8899
MSFT| 539.7139
q)h(`lastPrice;`AAPL)
'not entitled: lastPrice
q)h"select from trade"
'send a function call: (`name;arg1;...)
q)h(`vwap;`.perm.class)
sym| vwap
---| ----
```

Connect as `bob`. He can call `lastPrice` for any symbol and run free-form queries, but `reval` blocks every attempt to change the server, run a system command, or delete a file. His asynchronous `delete` is rejected on the server, so `trade` is unchanged:

```q
q)h:hopen `::5000:bob:bpw
q)h(`lastPrice;`AAPL`IBM)
sym | price
----| ------
AAPL| 285.48
IBM | 296.93
q)h"count trade"
2619
q)h"trade:0#trade"
'noupdate: `. `trade
q)h"system\"ls\""
'sys
q)h"hdel `:users.txt"
'access: users.txt
q)neg[h]"delete from `trade"
q)h"count trade"
2619
```

The server console shows the rejected asynchronous message:

```txt
'noupdate: `. `trade
```

The same rules apply over HTTP. A query in a URL works for `bob`, but `alice` gets an error:

```bash
$ curl -u alice:apw 'http://localhost:5000/?count%20trade'
'send a function call: (`name;arg1;...)
```

A wrong password, or a user who is not in the password file, cannot connect at all:

```q
q)hopen `::5000:carol:wrong
'access
```

Your values differ, because the sample data differs from run to run.

## Considerations for production

- **Free-form access is read access to everything.** `reval` stops a poweruser from changing anything, but not from reading anything the process holds, including the entitlement dictionaries and the source of every function. There is no robust way to validate which tables or functions a free-form query uses, so don't rely on inspecting the query text or its parse tree. Give free-form access only on processes that hold nothing the user may not see, and serve data that needs row-level or table-level entitlements through granted functions.
- **Keep secrets out of the process.** Anything in a variable is readable by a superuser, and by a poweruser. Keep passwords in the password file or the directory service, not in q variables.
- **Apply entitlements in the gateway.** In a system where clients query a gateway rather than each HDB directly, the gateway is the natural single place to check entitlements. See [gateway design](../../wp/gateway-design/index.md).
- **Prefer named endpoints for HTTP.** Free-form queries in URLs suit only trusted powerusers. For HTTP clients, expose named endpoints through a [`.z.ph`](../../ref/dotz.md#zph-http-get) handler that accepts only function calls, which you can grant as you grant functions.
- **Log what users do.** Combine the entitlement check with a [query audit log](../../database/query-audit.md), and log the request before you check it, so that the log records rejected requests too.
- **Limit resources.** An entitled query can still be expensive. Cap the time a query runs with [`-T`](../../basics/cmdline.md#-t-timeout) and the memory the process uses with [`-w`](../../basics/cmdline.md#-w-workspace).
- **Restore the defaults.** Run `\x .z.pg` and `\x .z.ps` to remove the handlers, and set `.h.val:value` to restore the default HTTP evaluation.

## Next steps

- [Secure and monitor IPC connections](security.md): authentication, function allowlists, and connection monitoring.
- [Serve data over HTTP](http.md#authenticate-requests): authenticate HTTP requests with `.z.ac`.
- [Encrypt connections with SSL/TLS](ssl.md): protect credentials and data in transit.
- [Log and audit queries](../../database/query-audit.md): record every query a database serves.
