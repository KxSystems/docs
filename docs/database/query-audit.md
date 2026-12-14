---
title: Log and audit queries | kdb+ and q documentation
description: How to log every query a kdb+ database serves, for auditing and to find slow or memory-intensive queries, by overriding .z.pg with a small logger.
date: December 2026
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: kdb+, q, query audit, audit log, query log, logging, .z.pg, .z.po, .z.pc, slow queries, performance
---

# Log and audit queries

_This page explains why an enterprise database logs the queries it serves, and how to log each synchronous query, with its timing, memory use, and result size, by overriding `.z.pg`._

A database that serves many users needs a record of what it was asked. Two needs drive this in an enterprise environment:

- **Auditing.** Regulators, security teams, and data owners ask who ran which query, and when. A query log answers that without relying on the client to report it.
- **Performance optimization.** A q process [serves one query at a time](hdb.md#one-query-at-a-time), so one slow or memory-intensive query delays every other client. A log that records how long each query took and how much memory it used shows you which queries to fix, rewrite, or move to another process.

q does not log queries by default. Every synchronous request a client sends over interprocess communication (IPC) passes through the [`.z.pg`](../ref/dotz.md#zpg-get) callback, whose default behavior is to evaluate the request with [`value`](../ref/value.md). Replace `.z.pg` with a function that logs the request, evaluates it, logs the outcome, and returns the result. The function then records every synchronous query.

The example on this page writes the log with a small logger defined in the same script. It adds a timestamp, a severity level, the host, and the process name to each message, and writes each message to the console and to a file.

## Prerequisites

- kdb+ 4.1
- [Datagen](https://github.com/KxSystems/datagen/blob/main/docs/references/capmkts.md#q-41-compatibility) (`core.q`), to build the sample database in [Verify results](#verify-results)
- Familiarity with [IPC basics](../learn/io_and_communication/overview.md): opening a handle and sending a synchronous request

## Define a logger

The logger is a namespace, `.log`, with one function per level: `.log.info`, `.log.warn`, and `.log.error`. Each writes one line: the timestamp from [`.z.p`](../ref/dotz.md#zp-utc-timestamp), the level, the host from [`.z.h`](../ref/dotz.md#zh-host), the process name, and the message. In an enterprise deployment, many q processes run on each host, and the process ID changes every time a process restarts. A stable process name, such as `hdb_eu_gov_3`, passed on the command line, tells you which process served a query. In the code below, `o` holds the command-line options, as parsed by [`.Q.opt`](../ref/dotq.md#opt-command-parameters) at the top of the script in [Verify results](#verify-results).

```q
/ a minimal logger: .log.info, .log.warn and .log.error write one line per message
.log.proc:$[`name in key o;first o`name;"q"]   / process name written in every line
.log.handles:`int$()                           / file handles that receive every line
.log.addFile:{.log.handles,:hopen x;}
/ a message is a string, or a list of strings, symbols and other values, written as .Q.s1 shows them
.log.text:{$[10h=type x;x;raze {$[10h=type x;x;-11h=type x;string x;.Q.s1 x]} each x]}
.log.write:{[fd;lvl;msg]
  line:" " sv (string .z.p;string lvl;"host[",string[.z.h],"]";"proc[",.log.proc,"]";.log.text msg);
  fd line;
  {neg[x] y}[;line] each .log.handles;}
.log.info:.log.write[-1;`info]
.log.warn:.log.write[-1;`warn]
.log.error:.log.write[-2;`error]
```

`.log.info` and `.log.warn` write to standard output, and `.log.error` to standard error. To keep a permanent audit trail, also send every message to a file. `hopen` on a file opens it for appending, and a [negative handle](../basics/handles.md) writes each line followed by a newline:

```q
.log.addFile `:audit.log
```

A message is either a string, or a list that mixes strings with other values. The logger writes strings and symbols as they are, and every other value as [`.Q.s1`](../ref/dotq.md#s1-string-representation) shows it, so ``.log.info ("query end: rows ";3;", ";0 0N)`` writes `query end: rows 3, 0 0N`.

!!! tip "A full-featured logger"

    This logger is deliberately small. A production logger usually also filters messages by level, rotates its files, and formats messages to a configurable pattern. In KDB-X, the [Logging module](https://code.kx.com/kdb-x/modules/logging/overview.html) provides these.

## Override `.z.pg`

The following handler does four things for each synchronous query:

1. Logs the query and the handle it arrived on (the logger adds the timestamp).
2. Evaluates the query with [`.Q.ts`](../ref/dotq.md#ts-time-and-space), which returns the result together with the time in milliseconds and the space in bytes (the same as [`\ts`](../basics/syscmds.md#ts-time-and-space)). The handler keeps the result in a variable.
3. Logs that the query finished, with the result's row and column counts, the time, and the space.
4. Returns the result to the client.

```q
/ rows and columns of a result; columns are null when the result is not a table
shape:{(count x;$[.Q.qt x;count cols x;0N])}

/ query as text: strings in full, other queries as .Q.s1 shows them
qtext:{$[10h=type x;x;.Q.s1 x]}

.z.pg:{[query]
  .log.info ("query start: handle ";.z.w;": ";qtext query);
  r:@[{(1b;.Q.ts[value;enlist x])};query;{(0b;x)}];
  if[not first r;
    .log.error ("query failed: handle ";.z.w;": '";r 1;": ";qtext query);
    'r 1];
  ((ms;bytes);res):r 1;
  (rows;columns):shape res;
  .log.info ("query end: handle ";.z.w;": rows ";rows;", columns ";columns;", ";ms;" ms, ";bytes;" bytes");
  res}
```

A few details of the handler:

- A client can send a query as a string, such as `"select from trade"`, or as a list that calls a function on the server, such as ``(`vwap;2026.11.03;`IBM)``. `value` evaluates both.
- `qtext` logs a string query as it is. `.Q.s1` truncates its output to the console width set by [`\c`](../basics/syscmds.md#c-console-size), so a long query logged through `.Q.s1` would end in `..` and the audit trail would lose the end of it. A query sent as a list has no text of its own, so `qtext` uses `.Q.s1` for it, and a very long one is still truncated. Raise the width with `\c`, up to 2000 characters, if your clients send long lists.
- [Trap](../ref/apply.md#trap) catches an error in the query, so that the handler can log the failure. The handler then signals the same error, so the client sees the error it would have seen without the handler.
- [`.Q.qt`](../ref/dotq.md#qt-is-table) is true for tables and keyed tables. For any other result, such as an atom or a list, the handler logs the item count as the rows and a null for the columns.
- A process serves one synchronous query at a time, so each `query end` line belongs to the `query start` line before it.

## Verify results

To try the handler, you need a database to query. [Datagen](https://github.com/KxSystems/datagen/blob/main/docs/references/capmkts.md#q-41-compatibility) can build a date-partitioned Capital Markets database with `trade`, `quote`, and `nbbo` tables. For this demonstration, build one in `/tmp/eugovhdb`. In a q session, load `core.q` and build the database:

```q
q)\l core.q
q).capmkts.buildPersistedDB `:/tmp/eugovhdb
```

With the default parameters, the database covers the trading days of the last month, with about 50,000 trades and 500,000 quotes a day, and takes about 800 MB of disk.

Save the code from [Define a logger](#define-a-logger) and [Override `.z.pg`](#override-zpg) as `hdb.q`, with code that loads the database given by the `-db` command-line parameter and a function for clients to call. [`.Q.lo`](../ref/dotq.md#lo-load-without) loads the database without changing the working directory, so `audit.log` is written where you start the process:

```q
o:.Q.opt .z.x
if[not `db in key o; -2 "usage: q hdb.q -db DIR [-name NAME]"; exit 1]

.Q.lo[hsym `$first o`db;0b;0b]

/ a minimal logger: .log.info, .log.warn and .log.error write one line per message
.log.proc:$[`name in key o;first o`name;"q"]   / process name written in every line
.log.handles:`int$()                           / file handles that receive every line
.log.addFile:{.log.handles,:hopen x;}
/ a message is a string, or a list of strings, symbols and other values, written as .Q.s1 shows them
.log.text:{$[10h=type x;x;raze {$[10h=type x;x;-11h=type x;string x;.Q.s1 x]} each x]}
.log.write:{[fd;lvl;msg]
  line:" " sv (string .z.p;string lvl;"host[",string[.z.h],"]";"proc[",.log.proc,"]";.log.text msg);
  fd line;
  {neg[x] y}[;line] each .log.handles;}
.log.info:.log.write[-1;`info]
.log.warn:.log.write[-1;`warn]
.log.error:.log.write[-2;`error]

.log.addFile `:audit.log

shape:{(count x;$[.Q.qt x;count cols x;0N])}

/ query as text: strings in full, other queries as .Q.s1 shows them
qtext:{$[10h=type x;x;.Q.s1 x]}

.z.pg:{[query]
  .log.info ("query start: handle ";.z.w;": ";qtext query);
  r:@[{(1b;.Q.ts[value;enlist x])};query;{(0b;x)}];
  if[not first r;
    .log.error ("query failed: handle ";.z.w;": '";r 1;": ";qtext query);
    'r 1];
  ((ms;bytes);res):r 1;
  (rows;columns):shape res;
  .log.info ("query end: handle ";.z.w;": rows ";rows;", columns ";columns;", ";ms;" ms, ";bytes;" bytes");
  res}

/ business logic:
vwap:{[d;s] select vwap:size wavg price by sym from trade where date=d, sym in s}
```

Start the HDB process with a process name and the database:

```bash
q hdb.q -name hdb_eu_gov_3 -db /tmp/eugovhdb -p 5000
```

From a second q session, send some queries, including one that fails:

```q
q)h:hopen `::5000
q)h"select avg price by sym from trade where date=last date, sym in `AAPL`MSFT`IBM"
sym | price
----| --------
AAPL| 249.3074
IBM | 309.2741
MSFT| 558.8151
q)d:h"last date"
q)h"count trade"
1074789
q)h"select from trades where date=last date"
'2026.12.10T21:05:21.091 trades
  [0]  h"select from trades where date=last date"
       ^
q)h(`vwap;d;`AAPL`MSFT)
sym | vwap
----| --------
AAPL| 249.3131
MSFT| 558.7565
q)count h"select spread:avg ask-bid by sym from quote"
51
```

The client sees the same results and errors as without the handler. The HDB process writes these lines to its console and to `audit.log`:

```text
2026.12.10D21:05:21.090113515 info host[hdb-server-01] proc[hdb_eu_gov_3] query start: handle 7i: select avg price by sym from trade where date=last date, sym in `AAPL`MSFT`IBM
2026.12.10D21:05:21.090394718 info host[hdb-server-01] proc[hdb_eu_gov_3] query end: handle 7i: rows 3, columns 2, 0 ms, 22928 bytes
2026.12.10D21:05:21.090919120 info host[hdb-server-01] proc[hdb_eu_gov_3] query start: handle 7i: last date
2026.12.10D21:05:21.090962080 info host[hdb-server-01] proc[hdb_eu_gov_3] query end: handle 7i: rows 1, columns 0N, 0 ms, 704 bytes
2026.12.10D21:05:21.091046910 info host[hdb-server-01] proc[hdb_eu_gov_3] query start: handle 7i: count trade
2026.12.10D21:05:21.091555224 info host[hdb-server-01] proc[hdb_eu_gov_3] query end: handle 7i: rows 1, columns 0N, 0 ms, 4864 bytes
2026.12.10D21:05:21.091811327 info host[hdb-server-01] proc[hdb_eu_gov_3] query start: handle 7i: select from trades where date=last date
2026.12.10D21:05:21.091827071 error host[hdb-server-01] proc[hdb_eu_gov_3] query failed: handle 7i: 'trades: select from trades where date=last date
2026.12.10D21:05:21.091935754 info host[hdb-server-01] proc[hdb_eu_gov_3] query start: handle 7i: (`vwap;2026.12.09;`AAPL`MSFT)
2026.12.10D21:05:21.092083311 info host[hdb-server-01] proc[hdb_eu_gov_3] query end: handle 7i: rows 2, columns 2, 0 ms, 52064 bytes
2026.12.10D21:05:21.092169306 info host[hdb-server-01] proc[hdb_eu_gov_3] query start: handle 7i: select spread:avg ask-bid by sym from quote
2026.12.10D21:05:21.154283806 info host[hdb-server-01] proc[hdb_eu_gov_3] query end: handle 7i: rows 51, columns 2, 62 ms, 30194928 bytes
```

Your data, dates, timestamps, host, handle, times, and sizes differ. The `vwap` line shows the date the client sent as a value, not the variable `d`, because the client evaluates `d` before it sends the list. The last query has no `date` constraint, so it reads every partition of `quote`: it used about 30 MB and the most time of any query to return 51 rows. That is the kind of line to look for when you hunt for slow or memory-intensive queries.

## Log connections

An audit trail usually also records who connected, from where, and when they left. The [`.z.po`](../ref/dotz.md#zpo-open) callback runs when a client opens a connection, and [`.z.pc`](../ref/dotz.md#zpc-close) when the connection closes. Add these lines to `hdb.q`:

```q
/ IPv4 address as text, such as "127.0.0.1"
ip:{"." sv string "i"$0x0 vs x}

/ user of each open handle; .z.u in .z.pc is the server's own user, not the client's
conns:(`int$())!`$()
.z.po:{conns[x]:.z.u; .log.info ("connect: handle ";x;", user ";.z.u;", address ";ip .z.a)}
.z.pc:{.log.info ("disconnect: handle ";x;", user ";conns x); conns::enlist[x] _ conns}
```

The log then brackets each client's queries with lines like these:

```text
2026.12.10D21:05:21.090078464 info host[hdb-server-01] proc[hdb_eu_gov_3] connect: handle 7i, user kx, address 127.0.0.1
2026.12.10D21:05:21.154618644 info host[hdb-server-01] proc[hdb_eu_gov_3] disconnect: handle 7i, user kx
```

When `.z.pc` runs, the connection has already closed, and [`.z.u`](../ref/dotz.md#zu-user-id) is the user that runs the server. The handler therefore records each user against its handle in `.z.po`, and looks the user up again when the handle closes.

A rejected login never reaches `.z.po`. If the process authenticates with a [`-u` or `-U`](../basics/cmdline.md#-u-usr-pwd) password file, q rejects bad credentials before any of your code runs, and a rejected login leaves no trace in the log. To record rejected logins, authenticate in [`.z.pw`](../ref/dotz.md#zpw-validate-user) instead, and log there. In this example, `authenticate` stands for your own check, for example against a directory service:

```q
.z.pw:{[u;p] ok:authenticate[u;p]; if[not ok; .log.warn ("login rejected: user ";u;", address ";ip .z.a)]; ok}
```

## Considerations for production

- **Other entry points.** `.z.pg` sees only synchronous IPC requests. Asynchronous messages arrive through [`.z.ps`](../ref/dotz.md#zps-set), HTTP requests through [`.z.ph`](../ref/dotz.md#zph-http-get) and [`.z.pp`](../ref/dotz.md#zpp-http-post), and WebSocket messages through [`.z.ws`](../ref/dotz.md#zws-websockets). Wrap each one your process accepts, or the audit trail has gaps. A `.z.ps` handler follows the same pattern, but has no result to return.
- **Combine with access control.** If the process also restricts what clients can run through `.z.pg`, for example by evaluating queries with [`reval`](../ref/eval.md#reval), do both in one handler: log the query first, so that rejected queries are recorded too. If the process runs with `-u`, or evaluates queries with `reval`, clients can read files only under the working directory. `hdb.q` calls `.Q.lo` with its `cd` argument set to `0b`, so the working directory stays where the process started, and every query would fail with `'access`. Set `cd` to `1b`, as in ``.Q.lo[`$first o`db;1b;0b]``, so that the database root becomes the working directory. Then open `audit.log` with an absolute path, so that the log is not written inside the database.
- **Sensitive data.** The log contains each query in full, including any values a client passes as arguments. Protect the log file as you would the data, and consider what your retention rules allow.
- **Log volume.** A query that carries large argument values writes a long log line. On a process that serves many small queries, logging every one at `info` adds I/O for every request. Log only queries above a time or space threshold, or silence a level, for example with `.log.info:{[x]}`.
- **Restore the default.** Run `\x .z.pg` to remove the handler and return to the default behavior.

## Next steps

- [Handling concurrent queries](concurrency.md): run more than one historical database (HDB) process when slow queries delay other users.
- [Callbacks in `.z`](../ref/dotz.md): the other callbacks a process can override to monitor its clients.
