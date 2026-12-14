---
title: The .z namespace | Reference | kdb+ and q documentation
description: The .z namespace contains objects that return or set system information, and callbacks for IPC.
last_updated: January 2026
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: callbacks, environment, kdb+, q
---
# The `.z` namespace

_Environment and callbacks_

<div markdown="1" class="typewriter">
Environment                              Callbacks
 [.z.a    IP address](#za-ip-address)                       [.z.bm    msg validator](#zbm-msg-validator)
 [.z.b    view dependencies](#zb-view-dependencies)                [.z.exit  action on exit](#zexit-action-on-exit)
 [.z.c    cores](#zc-cores)                            [.z.pc    close](#zpc-close)
 [.z.f    file](#zf-file)                             [.z.pd    peach handles](#zpd-peach-handles)
 [.z.h    host](#zh-host)                             [.z.pg    get](#zpg-get)
 [.z.i    PID](#zi-pid)                              [.z.pi    input](#zpi-input)
 [.z.K    version](#zk-version)                          [.z.po    open](#zpo-open)
 [.z.k    release date](#zk-release-date)                     [.z.pq    qcon](#zpq-qcon)
 [.z.l    license](#zl-license)                          [.z.r     blocked](#zr-blocked)
 [.z.M    module namespace name](#zm-module-namespace-name)            [.z.ps    set](#zps-set)
 [.z.m    module namespace](#zm-module-namespace)                 [.z.pw    validate user](#zpw-validate-user)
 [.z.o    OS version](#zo-os-version)                       [.z.ts    timer](#zts-timer)
 [.z.q    quiet mode](#zq-quiet-mode)                       [.z.vs    value set](#zvs-value-set)
 [.z.s    self](#zs-self)
 [.z.u    user ID](#zu-user-id)
 [.z.X/x  raw/parsed command line](#zx-raw-command-line)
                                         Callbacks (HTTP)
Environment (Compression/Encryption)      [.z.ac    HTTP auth](#zac-http-auth)
 [.z.zd   compression/encryption defaults](#zzd-compressionencryption-defaults)  [.z.ph    HTTP get](#zph-http-get)
                                          [.z.pm    HTTP methods](#zpm-http-methods)
Environment (Connections)                 [.z.pp    HTTP post](#zpp-http-post)
 [.z.e    TLS connection status](#ze-tls-connection-status)
 [.z.H    active sockets](#zh-active-sockets)                  Callbacks (WebSockets)
 [.z.W/w  handles/handle](#zw-handles)                   [.z.wc    WebSocket close](#zwc-websocket-close)
                                          [.z.wo    WebSocket open](#zwo-websocket-open)
Environment (Debug)                       [.z.ws    WebSockets](#zws-websockets)
 [.z.ex   failed primitive](#zex-failed-primitive)
 [.z.ey   arg to failed primitive](#zey-argument-to-failed-primitive)

Environment (Time/Date)
 [.z.D/d  date shortcuts](#zt-zt-zd-zd-timedate-shortcuts)
 [.z.N/n  local/UTC timespan](#zn-local-timespan)
 [.z.P/p  local/UTC timestamp](#zp-local-timestamp)
 [.z.T/t  time shortcuts](#zt-zt-zd-zd-timedate-shortcuts)
 [.z.Z/z  local/UTC datetime](#zz-local-datetime)
</div>

The `.z` [namespace](../basics/namespaces.md) contains environment variables and functions, and hooks for callbacks.
!!! warning "The `.z` namespace is reserved for use by KX, as are all single-letter namespaces."

    Consider all undocumented functions in the namespace as exposed infrastructure – and do not use them.

!!! tip "By default, callbacks are not defined in the session"

    After they have been assigned, you can restore the default using [`\x`](../basics/syscmds.md#x-expunge) to delete the definition that was made.

Prior to kdb+, `.z` was a pseudo-namespace that could not be retrieved or enumerated using the language features (such as ```key `.z``` or ```value `.z```). In kdb+, `.z` is a proper namespace that acts like all other namespaces.

[Callbacks](../learn/io_and_communication/async.md#asynchronous-callbacks)
[Using `.z`](../kb/using-dotz.md)
<br>

_Q for Mortals:_
[§11.8 Interprocess Communication](/q4m3/11_IO/#116-interprocess-communication)

## `.z.a` (IP address)

The IP address as a 32-bit integer.

```q
q).z.a
-1408172030i
```

You can get the dotted-decimal string representation from the integer with [`vs`](vs.md#integer-based-ip-address).

The return value depends on whether it is invoked in an IPC callback or not.

* **Outside an IPC callback**
   <br>Returns the current IP address associated with the hostname.
   <br>This pre-populated value is equivalent to passing [`.z.h`](#zh-host) to [`.Q.addr`](dotq.md#host-ip-to-hostname) to find the IP address of the current host.
   ```q
   q).z.a
   -1408172030i
   q).Q.addr .z.h
   -1408172030i
   ```

* **Inside an IPC callback**
   <br>Inside a `.z.p*` callback on a TCP/IP connection, it is the IP address of the client session, not the current session.
   For example, connecting from a remote machine:
   ```q
   q)h:hopen myhost:1234
   q)h"\"i\"$0x0 vs .z.a"
   192 168 65 1i
   ```
   or from the same machine:
   ```q
   q)h:hopen 1234
   q)h"\"i\"$0x0 vs .z.a"
   127 0 0 1i
   ```
   On a Unix domain socket, it is 0.
   ```q
   q)h:hopen `:unix://1234
   q)h".z.a"
   0i
   ```

[`.z.h`](#zh-host) (host), [`.Q.host`](dotq.md#host-ip-to-hostname) (IP to hostname)

## `.z.ac` (HTTP auth)

```syntax
.z.ac:(requestText;requestHeaderAsDictionary)
```

Lets you define custom code to authorize or authenticate an HTTP request, for example by inspecting HTTP headers that carry OAuth tokens or cookies.
Your code can then return different values based on what it finds.

`.z.ac` is a unary function. Its single argument is a 2-item list of the request text and header.

!!! note "If `.z.ac` is not defined, it uses basic access authentication as per `(4;"")` below"

The function returns a 2-item list. The possible return values are:

* User not authorized or authenticated

```q
(0;"")
```

The user is not authorized. The client receives the default 401 HTTP unauthorized response.
An HTTP callback to handle the request will not be called.

* User authorized or authenticated

```q
(1;"username")
```

The provided username sets [`.z.u`](#zu-user-id), and the HTTP callback for the request is allowed to run.

* User not authorized or authenticated (custom response)

```q
(2;"response text")
```

Put the response to send in the "response text" item. It must be a valid HTTP response message, for example a 401 response with a customized message.
The HTTP callback for the original request is not called.

* Fallback to basic authentication

```q
(4;"")
```

Falls back to [basic access authentication](https://en.wikipedia.org/wiki/Basic_access_authentication#Client_side), where q base64-decodes the username and password and processes them with the [`-u`](../basics/cmdline.md#-u-usr-pwd-local) or [`-U`](../basics/cmdline.md#-u-usr-pwd) file and [`.z.pw`](#zpw-validate-user) (if defined).
If the user is not permitted, the client receives the default 401 HTTP unauthorized response. Since V4.0 2021.07.12.

[HTTP](../learn/io_and_communication/http.md)

[](){#zb-dependencies}

## `.z.b` (view dependencies)

The dependency dictionary.

```q
q)a::x+y
q)b::x+1
q).z.b
x| `a`b
y| ,`a
```

[`\b`](../basics/syscmds.md#b-views) (views)
<br>

[Views](../learn/views.md)

## `.z.bm` (msg validator)

```syntax
.z.bm:x
```

Where `x` is a unary function.

kdb+ before V2.7 was sensitive to being fed malformed data structures, sometimes resulting in a crash, but now validates incoming IPC messages to check that data structures are well formed, reporting `'badmsg` and disconnecting senders of malformed data structures. The raw message is captured for analysis via the callback `.z.bm`. The sequence upon receiving such a message is

1. calls `.z.bm` with a 2-item list: `(handle;msgBytes)`
2. closes the handle and calls `.z.pc`
3. signals `'badmsg`

For example, with the callback defined

```q
q).z.bm:{`msg set (.z.p;x);}
```

after a bad message arrives, the global variable `msg` contains the timestamp, the handle and the full message. The check validates only the data structures, not the data itself.

## `.z.c` (cores)

The number of logical CPUs that the q process may run on. With simultaneous multithreading (Hyper-Threading), each hardware thread counts, so a host with 64 physical cores and 2 threads per core reports 128.

The count reflects the CPU affinity that q starts with, for example from `taskset`, `numactl --physcpubind`, or a container cpuset:

```bash
$ taskset -c 0-5 q -q
q).z.c
6i
```

It does not reflect a CPU quota, such as a container started with `--cpus=4`, or a license limit on secondary threads. With a license that allows 4 secondary threads, `.z.c` still reports every CPU, and starting q with `-s 8` fails with `Max number of secondary threads 4`. `.Q.lim` shows the license limits.

## `.z.e` (TLS connection status)

TLS details of the current connection handle.
Returns an empty dictionary if the connection is not TLS-enabled.

The dictionary has the following keys:

- `CIPHER` is the name of cipher used for the connection
- `PROTOCOL` is the name of the protocol used for the connection, for example `` `TLSv1.2 ``
- `CERT` is the X.509 certificate the peer presented, with `VERIFIED` and `VERIFYERROR` entries for the verification result. It is not present if the peer did not provide a certificate.
- `LOCAL_CERT` contains information on the local certificate, if one is selected during the connection handshake. It contains a dictionary with the keys `SUBJECT`, `ISSUER`, `SERIALNUMBER`, `NOTVALIDBEFORE`, and `NOTVALIDAFTER`.

The following connects to a server, then runs `.z.e` on the server to get information on the TLS connection handle that the client used. `CERT` is therefore the client certificate (the peer of the server).
If [`SSL_VERIFY_CLIENT`](../learn/io_and_communication/ssl.md#ssl_verify_client) is not enabled on the server, the server does not request the client certificate, so `CERT` is not shown.

```q
q)h:hopen `:tcps://localhost:5000
q)h".z.e"
CIPHER  | `AES128-GCM-SHA256
PROTOCOL| `TLSv1.2
CERT    | `SUBJECT`ISSUER`SERIALNUMBER`NOTVALIDBEFORE`NOTVALIDAFTER`VERIFIED`VERIFYERROR!("/C=US/ST=New York/L=Brooklyn/O=Example Brooklyn Company/CN=myname.com";"/C=US/ST=New York/L=Brooklyn/O=Example Brooklyn Company/CN=examplebrooklyn.com";,"1";"Jul  6 10:08:57 2021 GMT";"May 15 10:08:57 2031 GMT";1b;0)
```

The following shows the client sending a message to the server, which in turn sends `.z.e` to the client (using the current connection handle [`.z.w`](#zw-handle)), displaying the server certificate that the client connection used.

```q
q)h:hopen `:tcps://localhost:5000
q)h".z.w\".z.e\""
CIPHER    | `TLS_AES_256_GCM_SHA384
PROTOCOL  | `TLSv1.3
CERT      | `SUBJECT`ISSUER`SERIALNUMBER`NOTVALIDBEFORE`NOTVALIDAFTER`VERIFIED`VERIFYERROR!("/C=US/ST=CA/L=Somewhere/O=Someone/CN=Foobar";"/C=US/ST=CA/L=Somewhere/O=Someone/CN=FoobarCA";"1399A138267E9EB69529717C24FDA451932AE3FD";"Jan 12 17:20:10 2026 GMT";"Jan 12 17:20:10 2027 GMT";1b;0)
```

Called from a client callback function, it returns TLS information on the client connection.
For example, the following defines the connection open callback ([`.z.po`](#zpo-open)) to print TLS information each time a client connects.

```q
.z.po:{show"SSL server connection info:";show .z.e;show"SSL client connection info:";show .z.w".z.e"}
```

`.z.w".z.e"` runs `.z.e` on the client, through a [sync request](../learn/io_and_communication/overview.md#synchronous-requests) over the connection that [`.z.w`](#zw-handle) provides.

Since V3.4 2016.05.16. `CERT` details of `VERIFIED`,`VERIFYERROR` available since 4.1t 2024.02.07.

[`-26!` TLS settings](../basics/internal.md#-26x-ssl)

## `.z.ex` (failed primitive)

In a [debugger](../learn/basics/debug.md) session, `.z.ex` is set to the failed primitive.

[`.z.ey`](#zey-argument-to-failed-primitive) (argument to failed primitive)

## `.z.exit` (action on exit)

```syntax
.z.exit:f
```

Where `f` is a unary function, `f` is called with the exit parameter as its argument just before the kdb+ session exits.

The exit parameter is the argument to the [`exit`](exit.md) function, or 0 for a manual exit with [`\\` quit](../basics/syscmds.md#quit).

!!! important "The handler cannot cancel the exit."

`.z.exit` can be unset with `\x .z.exit`, which restores the default behavior.

The default behavior is equivalent to setting `.z.exit` to `{}`, which does nothing.

```q
q).z.exit
'.z.exit
q).z.exit:{-1"exiting with ",string x}
q)\\
exiting with 0
```

```q
q).z.exit:{-1"exiting with ",string x}
q)exit 42
exiting with 42
```

If `.z.exit` signals an error (for example, the disk is full when it tries to save the current state), the session is suspended and exits after completion or a manual exit from the suspension.

```q
q).z.exit:{`thiswontwork+x}
q)\\
{`thiswontwork+x}
'type
+
`thiswontwork
0
q))x
0

q))'`up
'up
```

[`.z.pc`](#zpc-close) (port close)
<br>

[`exit`](exit.md)
<br>

[`\\` quit](../basics/syscmds.md#quit)

## `.z.ey` (argument to failed primitive)

In a [debugger](../learn/basics/debug.md) session, `.z.ey` is set to the argument of the failed primitive.

Since V3.5 2017.03.15.

[`.z.ex`](#zex-failed-primitive) (failed primitive)

## `.z.f` (file)

Name of the q script as a symbol.

```q
$ q test.q
q).z.f
`test.q
```

[`.z.x`](#zx-argv) (argv)

## `.z.H` (active sockets)

Active sockets as a list (a low-cost method). Since v4.0 2020.06.01.

List has [sorted attribute](set-attribute.md#sorted) applied since v4.1 2024.07.08.

```q
q).z.H~key .z.W
1b
```

[`.z.W`](#zw-handles) (handles), [`.z.w`](#zw-handle) (handle), [`-38!`](../basics/internal.md#-38x-socket-table) (socket table)

## `.z.h` (host)

The host name as a symbol.

```q
q).z.h
`demo.kx.com
```

If you need a fully qualified domain name and `.z.h` returns only the host name (with no domain name), ask your system administrator to configure the host.

**Linux**

On Linux, `.z.h` returns the same value as the shell command `hostname`.
Linux stores the current host name in `/proc/sys/kernel/hostname`. The operating system reads the host name from `/etc/hostname`.

**macOS**

On macOS, `.z.h` returns the same value as `sysctl kern.hostname` or `scutil --get HostName`.

**Microsoft Windows**

On Windows, `.z.h` returns the same value as `hostname` in `cmd.exe` or PowerShell, which typically gets the host name from the registry entry `HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\ComputerName\ActiveComputerName`.
The `reg query` command retrieves the current value.

```bat
reg query HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control\ComputerName\ActiveComputerName
```

You can also view and change the value in the Control Panel.

[`.z.a`](#za-ip-address) (IP address), [`.Q.addr`](dotq.md#addr-iphost-as-int) (IP/host as int)

## `.z.i` (PID)

The process ID as an integer.

```q
q).z.i
23219
```

## `.z.K` (version)

The major version number, as a float, of the kdb+ version in use.
(A test version of 2.4t is reported as 2.4)

```q
q).z.K
4.1
q).z.k
2026.10.23
```

[`.z.k`](#zk-release-date) (release date)

## `.z.k` (release date)

Release date of the kdb+ version in use.

```q
q).z.k
2026.10.23
```

At startup, kdb+ checks this value against `.Q.k` to make sure that the executable and the version of `q.k` in use are compatible.

[`.z.K`](#zk-version) (version)

## `.z.l` (license)

License information as a list of strings; `()` for non-commercial 32-bit versions.

```q
q)`maxCoresAllowed`expiryDate`updateDate`````bannerText`!.z.l
maxCoresAllowed| ""
expiryDate     | "2021.05.27"
updateDate     | "2021.05.27"
               | ,"1"
               | ,"1"
               | ,"1"
               | ,"0"
bannerText     | "name@example.com #59875"
               | ,"0"
```

`bannerText` is the custom text displayed at startup, and always contains the license number as the last token.

## `.z.M` (module namespace name)

Since V5.0.

While loading a module, `.z.M` contains the name of the local namespace of the module as a symbol. Furthermore, `.z.M` suffixed with any name returns that name joined to the module namespace name.

```q
q)-1 system "cat ~/.kx/mod/foo/init.q";
f:{.z.M}
g:{.z.M.f}
export:([f;g])

q).z.M
`.
q)foo:use`foo
q)foo.f[]
`.m.foo
q)foo.g[]
`.m.foo.f
```

## `.z.m` (module namespace)

Since V5.0.

While loading a module, `.z.m` represents the local namespace of the module as a dictionary. Elements can be added, removed and retrieved just like with any dictionary. Functions retain the information about which namespace `.z.m` refers to, as opposed to it resolving to the current module at the point of invocation.

```q
q)-1 system "cat ~/.kx/mod/foo/init.q";
// log:{-1 string[.z.P]," ",x}  // doesn't work, since log is a reserved name
.z.m.log:{-1 string[.z.P]," ",x}
f:{x+1}
// upd:{.z.m.log"updating";select f a from ([]a:1 2 3)}  // would look for `f` in the user's namespace
upd:{.z.m.log"updating";select .z.m.f a from ([]a:1 2 3)}
export:([upd])

q).z.m,:use`foo
q).z.m
upd| `.m.foo.export.upd[]
q)upd[]
2025.10.08D12:36:17.579634206 updating
a
-
2
3
4
```

## `.z.N` (local timespan)

System local time as a timespan in nanoseconds.

```q
q).z.N
0D23:30:10.827156000
```

[`.z.n`](#zn-utc-timespan) (UTC timespan), [`.z.P`](#zp-local-timestamp) (local timestamp), [`.z.p`](#zp-utc-timestamp) (UTC timestamp), [`.z.Z`](#zz-local-datetime) (local datetime), [`.z.z`](#zz-utc-datetime) (UTC datetime)

## `.z.n` (UTC timespan)

System UTC time as a timespan in nanoseconds.

```q
q).z.n
0D23:30:10.827156000
```

!!! note "Changes since 4.1t 2021.03.30,4.0 2022.07.01"

    Linux clock source returns a nanosecond precision timespan

[`.z.N`](#zn-local-timespan) (local timespan), [`.z.P`](#zp-local-timestamp) (local timestamp), [`.z.p`](#zp-utc-timestamp) (UTC timestamp), [`.z.Z`](#zz-local-datetime) (local datetime), [`.z.z`](#zz-utc-datetime) (UTC datetime)

## `.z.o` (OS version)

Operating system version of the kdb+ executable, as a symbol.

```q
q).z.o
`m64
```

Values for V3.5+ are shown below in bold type.

os               | 32-bit  | 64-bit
-----------------|---------|--------
Linux            | **l32** | **l64**
Linux on ARM     |         | **l64** (reports **l64arm** since 4.1t 2022.09.02)
macOS            | **m32** | **m64**
Solaris          | s32     | s64
Solaris on Intel | **v32** | **v64**
Windows          | **w32** | **w64**

Note this is the version of the kdb+ executable, NOT the OS itself.
You might run both 32-bit and 64-bit versions of kdb+ on the same machine to support older external interfaces.

## `.z.P` (local timestamp)

System local-time timestamp in nanoseconds.

```q
q).z.P
2018.04.30D10:18:31.932126000
```

[`.z.p`](#zp-utc-timestamp) (UTC timestamp), [`.z.N`](#zn-local-timespan) (local timespan), [`.z.n`](#zn-utc-timespan) (UTC timespan), [`.z.Z`](#zz-local-datetime) (local datetime), [`.z.z`](#zz-utc-datetime) (UTC datetime)

## `.z.p` (UTC timestamp)

UTC timestamp in nanoseconds.

```q
q).z.p
2018.04.30D09:18:38.117667000
```

!!! note "Changes since 4.1t 2021.03.30,4.0 2022.07.01"

    Linux clock source returns a nanosecond precision timestamp

[`.z.P`](#zp-local-timestamp) (local timestamp), [`.z.N`](#zn-local-timespan) (local timespan), [`.z.n`](#zn-utc-timespan) (UTC timespan), [`.z.Z`](#zz-local-datetime) (local datetime), [`.z.z`](#zz-utc-datetime) (UTC datetime)

## `.z.pc` (close)

```syntax
.z.pc:f
```

Where `f` is a unary function, `.z.pc` is called _after_ a connection has closed.

The connection is closed by the time `f` is called, so there are no remote values for [`.z.a`](#za-ip-address), [`.z.u`](#zu-user-id) or [`.z.w`](#zw-handle). They return the local values.

To let you clean up things like tables of users keyed by handle, kdb+ passes the handle that _was_ in use to `.z.pc` as its argument.

```q
q).z.pc
'.z.pc
q).z.pc:{0N!(.z.a;.z.u;.z.w;x);x}
q)\p 2021
q)(2130706433i;`simon;0i;4i)

q).z.a
2130706433i
q).z.u
`simon
q).z.w
0i
q)
```

!!! info "`.z.pc` is not called by `hclose`."

[`.z.po`](#zpo-open) (port open)

## `.z.pd` (peach handles)

```syntax
.z.pd: x
```

Where q has been [started with secondary processes for use in parallel processing](../basics/cmdline.md#-s-secondary-threads),  `x` is

* an int vector of handles to secondary processes
* a function that returns a list of handles to those secondary processes

To evaluate the function passed to `peach` or `':`, kdb+ gets the handles to the secondary processes by calling [`.z.pd[]`](#zpd-peach-handles).

!!! danger "The processes with these handles must not be used for other messaging."

    `peach` closes them if it receives anything other than a response message.

```q
q)/ Open connections to 4 processes on the localhost
q).z.pd:`u#hopen each 20000+til 4
```

The int vector that `x` returns _must_ have the [unique attribute](set-attribute.md#unique) set.

A more comprehensive setup is

```q
q).z.pd:{n:abs system"s";$[n=count handles;handles;[hclose each handles;:handles::`u#hopen each 20000+til n]]}
q).z.pc:{handles::`u#handles except x;}
q)handles:`u#`int$();
```

Note that (since V3.1) the worker processes are not started automatically by kdb+.

!!! warning "Disabled in V4.1t"

    Using handles within `peach` signals a `nosocket` error.

        q)H:hopen each 4#4000;{x""}peach H
        'nosocket

    Use one-shot IPC requests within `peach` instead.

[Load balancing](../kb/load-balancing.md)

## `.z.pg` (get)

```syntax
.z.pg:f
```

Where `f` is a unary function, called with the object that is passed to the q session via a synchronous request. The return value, if any, is returned to the calling task.

`.z.pg` can be unset with `\x .z.pg`, which restores the default behavior.

The default behavior is equivalent to setting `.z.pg` to [`value`](value.md) and executes in the root context.

[`.z.ps`](#zps-set) (set), [`-30!(x)`](../basics/internal.md#-30x-deferred-response) (deferred response)

## `.z.ph` (HTTP get)

```syntax
.z.ph:f
```

Where `f` is a unary function, it is evaluated when the kdb+ session receives a synchronous HTTP request.

`.z.ph` is passed a single argument, a 2-item list `(requestText;requestHeaderAsDictionary)`:

* `requestText` is parsed in `.z.ph`, which detects special cases such as requests for CSV or XLS output, and the result is returned to the calling task.
* `requestHeaderAsDictionary` contains a dictionary of [HTTP header](https://en.wikipedia.org/wiki/List_of_HTTP_header_fields) names and values as sent by the client. You can use it to return content optimized for particular browsers.

The function returns a string representation of an HTTP response message, for example in [HTTP/1.1 response message format](https://en.wikipedia.org/wiki/HTTP#HTTP/1.1_response_messages).

Since V3.6 and V3.5 2019.11.13, the default implementation calls [`.h.val`](doth.md#hval-value) with `requestText` as the argument, instead of [`value`](value.md), so that you can interpose your own valuation code.

[`.z.pp`](#zpp-http-post) (HTTP post), [`.z.pm`](#zpm-http-methods) (HTTP methods), [`.z.ac`](#zac-http-auth) (HTTP auth)
<br>

[`.h` namespace](doth.md)
<br>

[HTTP](../learn/io_and_communication/http.md)
<br>

_Q for Mortals_
[§11.10.1 HTTP Connections](/q4m3/11_IO/#1171-http-connections)

## `.z.pi` (input)

```syntax
.z.pi:f
```

Where `f` is a unary function, it is evaluated as the default handler for input.

`.z.pi` is called on every line of input, so you can use it to log all console input, or even to modify the output. For example, if you prefer the more compact [V2.3 way of formatting tables](../releases/ChangesIn2.4.md#zpi), you can reset the output handler.

```q
q)aa:([]a:1 2 3;b:11 22 33)
q)aa
a b
----
1 11
2 22
3 33
q).z.pi:{0N!value x;}
q)aa
+`a`b!(1 2 3;11 22 33)
q)
```

To return to the default display, delete your custom handler.

```q
q)\x .z.pi
```

## `.z.pm` (HTTP methods)

```syntax
.z.pm:f
```

Where `f` is a unary function, `.z.pm` is evaluated when the kdb+ session receives one of the following HTTP request methods.

* OPTIONS
* PATCH (since V4.1t 2021.03.30)
* PUT (since V4.1t 2021.03.30)
* DELETE (since V4.1t 2021.03.30)

kdb+ passes each method to `f` as a 3-item list, for example

```q
(`OPTIONS;requestText;requestHeaderDict)
```

For the POST method use [`.z.pp`](#zpp-http-post), and for GET use [`.z.ph`](#zph-http-get).

[`.z.ph`](#zph-http-get) (HTTP get), [`.z.pp`](#zpp-http-post) (HTTP post), [`.z.ac`](#zac-http-auth) (HTTP auth)
<br>
[HTTP](../learn/io_and_communication/http.md)

## `.z.po` (open)

```syntax
.z.po:f
```

Where `f` is a unary function, `.z.po` is evaluated when a connection to a kdb+ session has been initialized, that is, after it has been validated against any [`-u`](../basics/cmdline.md#-u-usr-pwd-local) or [`-U`](../basics/cmdline.md#-u-usr-pwd) file and `.z.pw` checks.

Its argument is the handle. It is typically used to build a dictionary of handles to session information, such as the values of `.z.a` and `.z.u`.

[`.z.pc`](#zpc-close) (port close),
[`.z.pw`](#zpw-validate-user) (validate user)
<br>

_Q for Mortals_
[§11.8 Interprocess Communication](/q4m3/11_IO/#116-interprocess-communication)

## `.z.pp` (HTTP post)

```syntax
.z.pp:f
```

Where `f` is a unary function, `.z.pp` is evaluated when the kdb+ session receives an HTTP POST request.

There is no default implementation. For example, you could call [`value`](value.md) on the first item of its argument and return the result to the calling task.

See [`.z.ph`](#zph-http-get) for details of the argument and return value.

Allows empty requests since 4.1t 2021.03.30 (previously signalled `length` error).

[`.z.ph`](#zph-http-get) (HTTP get), [`.z.pm`](#zpm-http-methods) (HTTP methods), [`.z.ac`](#zac-http-auth) (HTTP auth)
<br>

[`.h` namespace](doth.md)
<br>

[HTTP](../learn/io_and_communication/http.md)
<br>

_Q for Mortals_
[§11.10.1 HTTP Connections](/q4m3/11_IO/#1171-http-connections)

## `.z.pq` (qcon)

```syntax
.z.pq:f
```

Remote connections using the ‘qcon’ text protocol are routed to `.z.pq`, which defaults to calling `.z.pi`. (Since V3.5+3.6 2019.01.31.)

This lets you handle remote qcon connections (through `.z.pq`) without defining special handling for console processing (through `.z.pi`).

[Firewalling](../kb/firewalling.md) for locking down message handlers

## `.z.ps` (set)

```syntax
.z.ps:f
```

Where `f` is a unary function, `.z.ps` is evaluated with the object that an asynchronous request passes to this kdb+ session. The return value is discarded.

`.z.ps` can be unset with `\x .z.ps`, which restores the default behavior.

The default behavior is equivalent to setting `.z.ps` to [`value`](value.md).

`.z.ps` is used in preference to `.z.pg` when messages are sent to the local process using handle 0.

```q
q).z.ps:{[x]0N!(`zps;x);value x}
q).z.pg:{[x]0N!(`zpg;x);value x}
q)0 "2+2"
(`zps;"2+2")
4
```

[`.z.pg`](#zpg-get) (get)

## `.z.pw` (validate user)

```syntax
.z.pw:f
```

Where `f` is a binary function, `.z.pw` is evaluated _after_ the [`-u`](../basics/cmdline.md#-u-usr-pwd-local)/[`-U`](../basics/cmdline.md#-u-usr-pwd) checks, and _before_ `.z.po` when opening a new connection to a kdb+ session.

The arguments are the user ID (as a symbol) and password (as a string) to be verified; the result is a boolean atom.

As `.z.pw` is a function, you can use it to implement rules such as “ordinary users can sign on only between 0800 and 1800 on weekdays”, or to call external resources like an LDAP directory.

If `.z.pw` returns `0b`, the task that is establishing the connection gets an `'access` error.

The default definition is `{[user;pswd]1b}`.

[`.z.po`](#zpo-open) (port open)
<br>

[Changes in 2.4](../releases/ChangesIn2.4.md#zpw)

## `.z.q` (quiet mode)

`1b` if Quiet Mode is set, else `0b`.

[Command-line option `-q`](../basics/cmdline.md#-q-quiet-mode)

## `.z.r` (blocked)

A boolean, indicating whether an update in the current context would be blocked.

Returns `1b`

* in `reval`
* where the [`-b` command-line option](../basics/cmdline.md#-b-blocked) has been set
* in a thread other than the main event thread

Since V4.1t 2021.04.16.

## `.z.s` (self)

A reference to the current function.

```q
q){.z.s}[]
{.z.s}
```

Use it to make recursive function calls.

```q
q)fact:{$[x<=0;1;x*.z.s x-1]}
q)fact[5]
120
```

## `.z.ts` (timer)

```syntax
.z.ts:f
```

Where `f` is a unary function, `.z.ts` is evaluated at the interval set by the system command `\t`. Its argument is the scheduled timestamp, in UTC.

```q
q)/ Set the timer to 1000 milliseconds
q)\t 1000
q)/ Argument x is the timestamp scheduled for the callback
q)/ .z.ts is called once per second and returns the timestamp
q).z.ts:{0N!x}
q)2010.12.16D17:12:12.849442000
2010.12.16D17:12:13.849442000
2010.12.16D17:12:14.849442000
2010.12.16D17:12:15.849442000
2010.12.16D17:12:16.849442000
```

When kdb+ has finished executing a script passed as a command-line argument, and there are no open sockets and no console, kdb+ exits. The timer alone does not keep the process running. It needs an event source that is a file descriptor: a socket, the console, or a plugin that registers a file descriptor and callback through the C API function `sd1`.

[`\t`](../basics/syscmds.md#t-timer)

## `.z.u` (user ID)

User ID, as a symbol, of the current handle.

```q
q).z.u
`demo
```

For

* handle 0 (console) returns the user ID under which the process is running.
* handles > 0 returns either:
  * on the server end of a connection, the user ID that the client passed to `hopen`
  * on the client end of a connection, the null symbol `` ` ``

```q
q).z.u                  / console is handle 0
`charlie
q)0".z.u"               / explicitly using handle 0
`charlie
q)h:hopen`:localhost:5000:geoffrey:geffspasswd
q)h".z.u"               / server side .z.u is as passed by the client to hopen
`geoffrey
q)h({.z.w".z.u"};::)    / client side returns null symbol
`
```

## `.z.vs` (value set)

```syntax
.z.vs:f
```

Where `f` is a binary function, `.z.vs` is evaluated _after_ a value is set globally in the default namespace (for example, `a` or `a.b`).

For function `f[x;y]`, `x` is the symbol of the modified variable and `y` is the index.

!!! detail "Applies only to globals in the default namespace"

    It is not triggered for function-local variables, nor for globals outside the default namespace, such as those prefixed with a dot (`.a.b`).

    This is the same restriction that applies to [logging](../kb/logging.md).

The following example sets `.z.vs` to display the symbol, the index and the value of the variable.

```q
q).z.vs:{0N!(x;y;value x)}
q)m:(1 2;3 4)
(`m;();(1 2;3 4))
q)m[1;1]:0
(`m;1 1;(1 2;3 0))
```

## `.z.W` (handles)

Dictionary of IPC handles with the number of bytes waiting in their output queues, of type `I!J`.
[`.z.H`](#zh-active-sockets) is a lower-cost method if you don't need the size of the output queue.

The following demonstrates a client connection that has sent [async requests](../learn/io_and_communication/async.md), leaving pending data in its connection output queue.

```q
q)h:hopen ...
q)h
6i
q)neg[h]({};til 1000000); neg[h]({};til 10); .z.W
6| 8000140
```

Since 4.1 2023.09.15, this returns `handles!bytes` as `I!J`, instead of the former `handles!list` of individual msg sizes. Use `sum each .z.W` if writing code targeting 4.0 and 4.1

To query known handles you can also use [`-38!`](../basics/internal.md#-38x-socket-table), which can be faster than using `.z.W` to return all the handles.

```q
q)h:hopen 5000
q)neg[h]"11+1111111";.z.W h
24
q)neg[h]"11+1111111";(-38!h)`m
24
```

[`.z.H`](#zh-active-sockets) (active sockets), [`.z.w`](#zw-handle) (handle), [`-38!`](../basics/internal.md#-38x-socket-table) (socket table)

## `.z.w` (handle)

The current connection handle. From the console of the current session, it returns `0i`.

```q
q).z.w
0i
```

Called from a client callback function such as [`.z.pg`](#zpg-get), it returns the handle of the client connection.
Use it to send a [sync or async request](../learn/io_and_communication/overview.md#send-requests) to the client, or to record the handle on which to fulfill a request later.

[`.z.H`](#zh-active-sockets) (active sockets), [`.z.W`](#zw-handles) (handles), [`-38!`](../basics/internal.md#-38x-socket-table) (socket table)

## `.z.wc` (WebSocket close)

```syntax
.z.wc:f
```

Where

* `f` is a unary function
* `h` is the handle to a WebSocket connection to a kdb+ session

`f[h]` is evaluated _after_ a WebSocket connection has closed.
(Since V3.3t 2014.11.26.)

The connection is closed by the time `.z.wc` is called, so there are no remote values for `.z.a`, `.z.u` or `.z.w`. They return the local values.

Use it to clean up things like tables of users keyed by handle.

[`.z.wo`](#zwo-websocket-open) (WebSocket open),
[`.z.ws`](#zws-websockets) (WebSockets),
[`.z.ac`](#zac-http-auth) (HTTP auth)

## `.z.wo` (WebSocket open)

```syntax
.z.wo:f
```

Where

* `f` is a unary function
* `h` is the handle to a WebSocket connection to a kdb+ session

`f[h]` is evaluated when the connection has been initialized, that is, _after_ it has been validated against any `-u` or `-U` file and `.z.pw` checks.
(Since V3.3t 2014.11.26)

`f` typically uses the handle argument to build a dictionary of handles to session information, such as the values of `.z.a` and `.z.u`.

[`.z.wc`](#zwc-websocket-close) (WebSocket close),
[`.z.ws`](#zws-websockets) (WebSockets),
[`.z.ac`](#zac-http-auth) (HTTP auth)

## `.z.ws` (WebSockets)

```syntax
.z.ws:f
```

Where `f` is a unary function, it is evaluated on a message arriving at a WebSocket. If the incoming message is a text message the argument is a string; if it is a binary message, a byte vector.

You can send WebSocket messages only asynchronously (sync is `'nyi`). A string is sent as a text message; a byte vector as a binary message.

[`.z.wo`](#zwo-websocket-open) (WebSocket open),
[`.z.wc`](#zwc-websocket-close) (WebSocket close),
[`.z.ac`](#zac-http-auth) (HTTP auth)
<br>

[WebSockets](../learn/io_and_communication/websockets.md)

## `.z.X` (raw command line)

```syntax
.z.X
```

Returns a list of strings of the raw, unfiltered command line with which kdb+ was invoked, including the name under which q was invoked and single-letter arguments.
(Since V3.3 2015.02.12)

```bash
q somefile.q -customarg 42 -p localhost:17200
```

```q
q).z.X
,"q"
"somefile.q"
"-customarg"
"42"
"-p"
"localhost:17200"
```

[`.z.x`](#zx-argv) (argv), [`.z.f`](#zf-file) (file), [`.z.q`](#zq-quiet-mode) (quiet mode), [`.Q.opt`](dotq.md#opt-command-parameters) (command parameters), [`.Q.def`](dotq.md#def-command-defaults) (command defaults), [`.Q.x`](dotq.md#x-non-command-parameters) (non-command parameters)

## `.z.x` (argv)

Command-line arguments as a list of strings.

```q
$ q test.q -P 0 -abc 123
q).z.x
"-abc"
"123"
```

!!! note "The script name and the single-letter options used by q itself are not included."

Convert command-line options to a dictionary with [`.Q.opt`](dotq.md#opt-command-parameters).

[`.z.X`](#zx-raw-command-line) (raw command line), [`.z.f`](#zf-file) (file), [`.z.q`](#zq-quiet-mode) (quiet mode), [`.Q.opt`](dotq.md#opt-command-parameters) (command parameters), [`.Q.def`](dotq.md#def-command-defaults) (command defaults), [`.Q.x`](dotq.md#x-non-command-parameters) (non-command parameters)

## `.z.Z` (local datetime)

Local time as a datetime atom.

```q
q).z.Z
2006.11.13T21:16:14.601
```

kdb+ gets the offset from UTC from the OS. It does not have its own time-offset database.

[`.z.z`](#zz-utc-datetime) (UTC datetime), [`.z.P`](#zp-local-timestamp) (local timestamp), [`.z.p`](#zp-utc-timestamp) (UTC timestamp), [`.z.N`](#zn-local-timespan) (local timespan), [`.z.n`](#zn-utc-timespan) (UTC timespan)

## `.z.z` (UTC datetime)

UTC time as a datetime atom.

```q
q).z.z
2006.11.13T21:16:14.601
```

!!! detail "`.z.z` calls `gettimeofday` and so has microsecond precision"

[`.z.Z`](#zz-local-datetime) (local datetime), [`.z.P`](#zp-local-timestamp) (local timestamp), [`.z.p`](#zp-utc-timestamp) (UTC timestamp), [`.z.N`](#zn-local-timespan) (local timespan), [`.z.n`](#zn-utc-timespan) (UTC timespan)

[](){#zzd-zip-defaults}

## `.z.zd` (compression/encryption defaults)

```syntax
.z.zd:(lbs;alg;lvl)
.z.zd:dict
```

Integers `lbs`, `alg`, and `lvl` are [compression parameters](../database/file-compression.md) and/or [encryption parameters](../kb/dare.md#configuration).
They set the default logical block size, compression or encryption algorithm, and compression level that apply when saving to files.
Encryption available since 4.0 2019.12.12.

```q
q).z.zd:17 2 4            / enable compression
q)`:fileA set til 1000    / create file, now compressed as .z.zd set
`:fileA
q)`:fileB set til 1000    / create file, now compressed as .z.zd set
`:fileB
q)-21!`:fileA             / check that file is compressed
compressedLength  | 1611
uncompressedLength| 8016
algorithm         | 2i
logicalBlockSize  | 17i
zipLevel          | 4i
q)-21!`:fileB             / check that file is compressed
compressedLength  | 1611
uncompressedLength| 8016
algorithm         | 2i
logicalBlockSize  | 17i
zipLevel          | 4i
```

`.z.zd` does not apply when saving to a file with an extension (a file with a `.` in its name).
To compress a file with an extension, use [`set`](get.md#compressionencryption) and pass the compression settings.

```q
q).z.zd:17 2 4                            / enable compression
q)`:file.something til 1000               / create file with extension while .z.zd set
`:file.something
q)-21!`:file.something                    / file not compressed, no compression info
q)(`:file.something;17;2;4) set til 1000  / create file with extension, pass compression settings on creation
`:file.something
q)-21!`:file.something                    / file is compressed
compressedLength  | 1611
uncompressedLength| 8016
algorithm         | 2i
logicalBlockSize  | 17i
zipLevel          | 4i
```

You can assign a dictionary to `.z.zd`. Its keys are column names or the null symbol `` ` ``.
The value of each entry is an integer vector: `lbs`, `alg`, and `lvl`.
The null symbol key sets the default for columns that do not match the other keys.

```q
q)show dict:``a`b!(17 5 3;17 2 6;17 2 6)  / default compression is `zstd` with level 3
 | 17 5 3
a| 17 2 6
b| 17 2 6
q).z.zd:dict
```

Clear the settings with the [`\x`](../basics/syscmds.md#x-expunge) system command.

```q
q).z.zd:17 2 6        / set zip defaults
q)\x .z.zd            / clear zip defaults
```

[`-21!x`](../basics/internal.md#-21x-compressionencryption-stats) (compression/encryption stats), [`set`](get.md#set) (per file/dir compression)

[File compression](../database/file-compression.md)
<br>

[Data at rest encryption (DARE)](../kb/dare.md)

## `.z.T` `.z.t` `.z.D` `.z.d` (time/date shortcuts)

Shorthand forms:

```syntax
.z.T  `time$.z.Z     .z.D  `date$.z.Z
.z.t  `time$.z.z     .z.d  `date$.z.z
```

[`.z.Z`](#zz-local-datetime) (local datetime), [`.z.z`](#zz-utc-datetime) (UTC datetime)

---

[Callbacks](../learn/io_and_communication/async.md#asynchronous-callbacks),
[Using `.z`](../kb/using-dotz.md)
<br>

_Q for Mortals:_
[§11.8 Interprocess Communication](/q4m3/11_IO/#116-interprocess-communication)
