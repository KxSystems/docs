---
title: How to configure listening ports
description: How to configure a q listening port, including service names, ephemeral and ranged ports, load balancing, multi-threaded input mode, and Unix domain sockets.
date: September 2026
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: [q, IPC, listening port, ephemeral port, multi-threaded input, load balancing, socket, Unix domain socket]
---

# How to configure listening ports

_This page explains how to configure a q listening port, from a single port number to service names, ephemeral and ranged ports, load balancing, multi-threaded input mode, and Unix domain sockets._

A listening port lets a q process accept inbound connections for interprocess communication (IPC), over TCP/IP or Unix domain sockets (UDS). By default a q process doesn't listen for connections at all.

## Port syntax

Use the [`-p` command-line option](../../basics/cmdline.md#-p-listening-port) or the [`\p` system command](../../basics/syscmds.md#p-listening-port) to tell q to listen on a port. Both take the same parameters:

```txt
\p [rp,][host:][portnumber|servicename]
-p [rp,][host:](portnumber|servicename)
```

Where:

- `rp` (optional) is a prefix that enables [load balancing](#load-balancing)
- `host` (optional) is a hostname or IP address; omit it and q listens on all interfaces
- `portnumber` is an integer TCP port
- `servicename` is a service name defined in `/etc/services`

The process needs permission to use the port, and the port must be free.

!!! tip "Bind to localhost when only local clients need access"

    If every client runs on the same host, use `localhost:port`. q then accepts connections only from that host, which is the narrowest exposure you can configure with `-p` alone.

## Start and stop listening

To start listening, give a port number. Called with no parameter, the system command reports the current port:

```q
q)\p 81
q)\p
81i
```

The default listening port is `0i`, which means the process is not listening:

```q
q)\p
0i
```

To stop accepting new connections, set the port to `0`:

```q
q)\p 0
```

## Other ways to name a port

Beyond a single integer, q offers several ways to specify a listening port.

### Service names

Given a service name, q looks its port number up in `/etc/services`:

```q
q)\p commplex-main   / a service name
q)\p
5000i
```

### Ephemeral ports

A `portnumber` of `0W` picks an available port at random:

```q
q)\p 5010     / an explicit port
q)\p
5010i
q)\p 0W       / let the operating system pick a free port
q)\p
45512i
q)\p 0        / stop listening
```

The operating system chooses the port from its own ephemeral port range, so the number you get depends on the host. On Linux that range defaults to 32,768–60,999; other systems use different ranges.

### Port ranges

You can give an inclusive range of ports. q tries ports in the range at random until it binds one:

```q
q)\p 2000/2010   / a free port between 2000 and 2010
q)\p
2003i
```

Port ranges are available since v3.5/3.6 2023.03.13, v4.0 2022.10.26, and v4.1 2022.11.01.

## Specialized port modes

These modes change how q handles incoming connections.

### Load balancing

The optional `rp` prefix enables the `SO_REUSEPORT` socket option, available on Linux from kernel 3.9 and on other recent operating systems. It lets several sockets — and so several q processes — listen on the same address and port. The kernel then balances incoming connections across those processes. Available since v3.5.

Enable it on the [command line](../../basics/cmdline.md#-p-listening-port) when you start a process:

```bash
q -p rp,5000
```

Or from [within a q session](../../basics/syscmds.md#p-listening-port):

```q
q)\p rp,5000
```

For a worked implementation, see [a load-balancing q server](../../kb/load-balancing.md).

### Multi-threaded input mode

A negative port puts q into multi-threaded input mode, in which each IPC connection gets a thread of its own. Set this mode at startup; you can't change it at runtime, so don't switch between a positive and a negative port in a running process.

The mode serves fairly static in-memory data, which is updated infrequently, to a bounded number of clients. It is not meant for a gateway. A process that ingests a feed, such as a real-time database (RDB) fed by a tickerplant, can use it, but needs extra care: see [how queries and updates affect each other](#how-queries-and-updates-affect-each-other).

Each connection uses its own heap, of at least 64 MB; the real figure depends on the working space the query needs. Use [`\ts`](../../basics/syscmds.md#ts-time-and-space) to measure a query's memory requirement.

```bash
q -p -5001/5010
```

These restrictions apply in multi-threaded input mode:

- A query on a connection thread can't update a global, and signals a `'no update` error
- [`.z.po`](../../ref/dotz.md#zpo-open) is not called on connect
- [`.z.pc`](../../ref/dotz.md#zpc-close) is not called on disconnect
- [`.z.W`](../../ref/dotz.md#zw-handles) reports main-thread sockets only
- A connection thread can't send an asynchronous message
- Only the main thread recalculates views
- Threads do not share uncompressed memory pages, as though each request had its own HDB
- Secondary threads are not available. q refuses to start with both [`-s`](../../basics/cmdline.md#-s-secondary-threads) and a negative port, and refuses a negative port at runtime once secondary threads are set. Queries therefore can't use [multithreaded primitives](../../kb/mt-primitives.md): a query such as `avg` or `sum` over a long vector, which runs in parallel in the default mode with `-s`, runs on its connection's thread only

The main thread keeps its usual responsibilities: console input, running scripts, the [`.z.ts`](../../ref/dotz.md#zts-timer) timer on [timer expiry](../../basics/syscmds.md#t-timer), and updating globals. An update from the main thread takes a multiple-read/single-write lock. The main thread gets the lock only when no connection thread is running a query, and while it holds the lock no connection thread processes input. Connection threads can still start new queries while the main thread is waiting for the lock.

!!! tip "Frequent updates cost throughput in this mode"

    Every main-thread update stops all connection threads for its duration. The more often you update, the less of the time the connection threads spend serving queries.

To update globals in response to IPC traffic, have the main thread watch its own connections for callbacks, such as an [asynchronous callback](async.md#asynchronous-callbacks), and apply the updates there.

#### How queries and updates affect each other

Queries and updates compete for the same process in both modes, but they hold each other back in different ways.

- **Default mode (positive port):** q processes one message at a time, so queries and updates take turns. An update waits only for the query that is running when it arrives. Queries from a slow client queue up like any other message, so they delay updates but can't stop the process applying them. Secondary threads ([`-s`](../../basics/cmdline.md#-s-secondary-threads)) shorten queries that use multithreaded primitives, and so shorten how long updates wait.
- **Multi-threaded input mode:** an update runs only when no query is running. If a client sends slow queries back to back, or several clients send queries that overlap, at least one query is running almost all the time. The main thread then applies updates only in the brief gaps between queries, and it falls behind the publisher for as long as that load lasts. The backlog drains once the load eases. Fast queries keep running without delay throughout, so the process looks healthy to most clients while the data they get grows stale.

!!! warning "A slow client can delay ingestion for the whole process"

    In multi-threaded input mode, the query load decides when the main thread can apply updates. One client sending slow queries can hold back every update for as long as that load lasts. In the default mode, the same client only makes its own queries queue up.

Whether this matters depends on the use case. Multi-threaded input mode can suit an RDB when you know its query load, for example when:

- The clients are systems that send known queries with known run times, rather than users sending ad hoc queries.
- The tickerplant batches updates, for example publishing every few seconds, so the main thread needs the lock only occasionally.
- The queries are fast. An RDB holds only the current day's data, so its queries usually finish much faster than queries on a historical database (HDB) that can span years.

Before you choose this mode for a process that ingests a feed, check that the process has idle time between queries at peak load. Then monitor how far behind it is, for example by comparing a time stamped by the publisher with the time each update is applied, and raise an alarm when the delay exceeds what your application tolerates. The publisher's [`.z.W`](../../ref/dotz.md#zw-handles) is a late signal: the backlog first fills the operating system's socket buffers on both ends of the connection, and only then shows up in `.z.W`.

Feature support in this mode:

- **HTTP and WebSockets**: supported since 4.1t 2021.03.30, without TLS. Use a [`.z.ph`](../../ref/dotz.md#zph-http-get) that does not update global state.
- **Outgoing sockets**: one-shot synchronous requests and HTTP client requests are permitted, though each opens and closes a socket, which is inefficient. q blocks other socket use and signals a `'nosocket` error. TLS support arrived in v4.1t 2023.11.10.

The seed for the random number generator on a connection thread derives from that connection's socket descriptor. These threads are transient: q destroys one when its socket closes, and carries no context over to a new thread or connection.

### Unix domain sockets (UDS)

A UDS connection bypasses the network stack, so it uses fewer system resources and gives you lower latency and higher throughput than an equivalent TCP connection between processes on the same host. Because a UDS is a file-system object rather than a network endpoint, both processes must run on that host — a UDS can't reach a process on another machine.

Setting the listening port with `-p 5000` opens TCP port 5000 and also creates a UDS at `/tmp/kx.5000`. The `QUDSPATH` environment variable controls that path, and setting it empty disables the UDS. Set it before you set the port:

```q
q)/ disable listening on the Unix domain socket
q)system"p 0"; setenv[`QUDSPATH; ""]; system"p 6000"
q)/ use /home/kdbuser as the path
q)system"p 0"; setenv[`QUDSPATH; "/home/kdbuser"]; system"p 6000"
```

Connect over a UDS with [`hopen`](../../ref/hopen.md):

```q
q)hopen `:unix://5000
```

!!! note "v3.5 and later are incompatible with v3.4 over UDS"

    Since v3.5, q on Linux uses an abstract UDS namespace, which avoids file permission problems but can't interoperate with v3.4.

q doesn't create the directory that `QUDSPATH` names. On macOS:

```q
q)\p 5000
q)\ls /tmp/kx*
"/tmp/kx.5000"
q)system"p 0"; setenv[`QUDSPATH; ""]; system"p 5000"
q)\ls /tmp/kx*
ls: /tmp/kx*: No such file or directory
'os
q)system"p 0"; setenv[`QUDSPATH; "/tmp/kxuds"]; system"p 5000"
'cannot listen on uds /tmp/kxuds/kx.5000. OS reports: No such file or directory
  [0]  system"p 0"; setenv[`QUDSPATH; "/tmp/kxuds"]; system"p 5000"
                                                     ^
q)\mkdir /tmp/kxuds
q)system"p 0"; setenv[`QUDSPATH; "/tmp/kxuds"]; system"p 5000"
q)\ls /tmp/kxuds
"kx.5000"
```

## Security

An open port makes a q process reachable over the network, including by HTTP requests. Secure any process that listens, and especially any process that listens in production: without a permission layer, a client that can connect can run arbitrary q.

## Next steps

- [Secure and monitor IPC connections](security.md) — authentication, authorization, connection tracking, and interrupts.
- [IPC basics](overview.md) — connect to a listening port, send synchronous requests, and close connections.
- [Asynchronous communication](async.md) — asynchronous messages, broadcasts, and callbacks.
- [Encrypt connections with SSL/TLS](ssl.md) — serve a port over TLS instead of plain TCP.
- [Permissions with q](https://code.kx.com/q/wp/permissions/) — a white paper on building a permission layer.
