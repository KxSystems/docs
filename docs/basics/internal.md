---
title: Internal functions | Reference | kdb+ and q documentation
description: The operator ! with a negative integer as its left argument calls an internal function.
author: KX Systems, Inc., a subsidiary of KX Software Limited
---
# :fontawesome-solid-triangle-exclamation: Internal functions




The operator `!` with a negative integer as its left argument calls an internal function.

<div markdown="1" class="typewriter">
[0N!x](#0nx-show)        show                          Replaced:
[-4!x](#-4x-tokens)        tokens                        -1!   [hsym](../ref/hsym.md)
[-8!x](#-8x-to-bytes)        to bytes                      -2!   [attr](../ref/attr.md)
[-9!x](#-9x-from-bytes)        from bytes                    -3!   [.Q.s1](../ref/dotq.md#s1-string-representation)
[-10!x](#-10x-type-enum)       type enum                     -5!   [parse](../ref/parse.md)
[-11!](#-11-streaming-execute)        streaming execute             -6!   [eval](../ref/eval.md)
[-14!x](#-14x-quote-escape)       quote escape                  -7!   [hcount](../ref/hcount.md)
[-16!x](#-16x-ref-count)       ref count                     -12!  [.Q.host](../ref/dotq.md#host-ip-to-hostname)
[`-18!x`](#-18x-compress-bytes)       compress bytes                -13!  [.Q.addr](../ref/dotq.md#addr-iphost-as-int)
[-21!x](#-21x-compressionencryption-stats)       compression/encryption stats  -15!  [md5](../ref/md5.md)
[-22!x](#-22x-uncompressed-length)       uncompressed length           -19!  [set](../ref/get.md#set)
[-23!x](#-23x-memory-map)       memory map                    -20!  [.Q.gc](../ref/dotq.md#gc-garbage-collect)
[-25!x](#-25x-async-broadcast)       async broadcast               -24!  [reval](../ref/eval.md#reval)
[-26!x](#-26x-ssl)       SSL                           -29!  [.j.k](../ref/dotj.md#jk-deserialize)
[-27!(x;y)](#-27xy-ieee754-precision-format)   format                        -31!  [.j.jd](../ref/dotj.md#jjd-serialize-infinity)
[-30!x](#-30x-deferred-response)       deferred response             -32!  [.Q.btoa](../ref/dotq.md#btoa-b64-encode)
[-33!x](#-33x-sha-1-hash)       SHA-1 hash                    -34!  [.Q.ts](../ref/dotq.md#ts-time-and-space)
[-36!](#-36-load-master-key)        load master key               -35!  [.Q.gz](../ref/dotq.md#gz-gzip)
[-38!x](#-38x-socket-table)       socket table                  -37!  [.Q.prf0](../ref/dotq.md#prf0-code-profiler)
[-120!x](#-120x-memory-domain)      memory domain
</div>

!!! warning "Internal functions are for use by language implementors."

    They are [exposed infrastructure](exposed-infrastructure.md) and may be redefined in subsequent releases. They also allow new language features to be tried on a provisional basis.

    Where keywords or utilities replace them, **use the replacements**.

[![Neal Stephenson thinks it’s cute to name his labels 'dengo'](../img/goto.png "Neal Stephenson thinks it’s cute to name his labels 'dengo'")](https://xkcd.com/292/)
_xkcd.com_


## `0N!x` (show)

The identity function. Returns `x` after writing it to the console. An essential tool for debugging.


## `-4!x` (tokens)

Returns the list of q tokens found in string `x`. (Note how q parses names with embedded underscores.)

```q
q)-4!"select this from that"
"select"
," "
"this"
," "
"from"
," "
"that"

q)-5!"select this from that" / compare with -5!
?
`that
()
0b
(,`this)!,`this

q)-4!"a variable named aa_bb"
,"a"
," "
"variable"
," "
"named"
," "
"aa_bb"
```

!!! warning "Don't use `-4!` with input over 2 GB in length (`0Wi`)"

    It signals a `domain` error since 4.1 2022.04.15.

## `-8!x` (to bytes)

Returns the IPC byte representation of `x`.

```q
q)-8!1 2 3
0x0100000026000000070003000000010000000000000002000000000000000300000000000000
```

:fontawesome-solid-hand-point-right:
[`-9!x`](#-9x-from-bytes) (from bytes)


## `-9!x` (from bytes)

Creates data from IPC byte representation `x`.

```q
q)-9!-8!1 2 3
1 2 3
```

:fontawesome-solid-hand-point-right:
[`-8!x`](#-8x-to-bytes) (to bytes), [-18!x](#-18x-compress-bytes) (compress bytes)

## `-10!x` (type enum)

Resolves a [type](datatypes.md) number to an [enum](enumerations.md) vector and checks whether it is available.

```q
q)-10!20h
1b
q)ee:`a`b`c
q)vv:`ee$`a`a`b
q)type vv
20h
q)-10!20h
1b
```


## `-11!` (streaming execute)

Replays the q interpreter on messages stored in a log file.

```syntax
-11!x
-11!(-1;x)
-11!(-2;x)
-11!(n;x)
```

Where `n` is a non-negative integer and `x` is a file symbol of a log file,

`-11!x` and `-11!(-1;x)`

: replay `x` and return the number of chunks executed; if end of file is corrupted, signal `badtail`.

`-11!(-2;x)`

: returns the number of consecutive valid chunks in `x` and the length of the valid part of the file

`-11!(n;x)`

: replays `n` chunks from top of logfile and returns the number of chunks executed

kdb+ passes each chunk from a log to [`.z.ps`](../ref/dotz.md#zps-set) for execution. If the log file references an undefined function during replay, q signals the function name as an error.

:fontawesome-solid-graduation-cap:
[Log files](../kb/logging.md)


## `-14!x` (quote escape)

Escapes `"` characters in strings. Used to prepare data for CSV export.


## `-16!x` (ref count)

Returns the reference count for a variable.

```q
q)a:til 5
q)-16!a
1i
q)b:a
q)-16!a
2i
q)c:a;d:a
q)-16!a
4i
```


## `-18!x` (compress bytes)

Returns the IPC byte representation of `x` according to [`-8!x`](#-8x-to-bytes), applying compression based on [IPC compression rules](../learn/io_and_communication/ipc-protocol.md#compression):

* Uncompressed serialized data has a length greater than 2000 bytes
* Size of compressed data is less than &frac12; the size of uncompressed data

```q
q)count -8!til 1000     / uncompressed
8014
q)count -18!til 1000    / compressed
3276
```

You can use [`-9!x`](#-9x-from-bytes) to uncompress and deserialize.

```q
q)a:til 1000           / original data to convert
q)x:-18!a              / serialize and compress to bytes using IPC serialization
q)a~-9!x               / test whether the deserialized version matches the original
1b
```

:fontawesome-solid-hand-point-right:
[`-22!x`](#-22x-uncompressed-length) (uncompressed length), [`-9!x`](#-9x-from-bytes) (from bytes), [.Q.gz](../ref/dotq.md#gz-gzip) (gzip)

<!--
## `-19!` (compress file)

```txt
-19!(src;tgt;lbs;alg;lvl)
```

Where

- `src` is the source file (file symbol)
- `tgt` is the target file or folder (file symbol)
- `lbs` is logical block size (long)
- `alg` is compression algorithm (long)
- `lvl` is compression level (long)

reads `src`, writes it compressed to `tgt`, and returns `tgt`.

```q
q)`:test set asc 10000000?100; / create a test data file
`:test
q)/ compress input file test, to output file ztest
q)/ using a block size of 128kB (2 xexp 17), gzip level 6
q)-19!(`:test;`:ztest;17;2;6)
99.87667
q)/ check the compressed data is the same as the uncompressed data
q)get[`:test]~get`:ztest
1b
```

:fontawesome-solid-database:
[File compression](../database/file-compression.md)
<br>
:fontawesome-solid-book:
[`.z.zd` zip defaults](../ref/dotz.md#zzd-compressionencryption-defaults)
 -->

[](){#-21x-compression-stats}
## `-21!x` (compression/encryption stats)

Where `x` is a file symbol, returns a dictionary of compression and encryption statistics for it. The dictionary is empty if the file is not compressed or encrypted. Encryption is available since 4.0 2019.12.12.

```q
q)-21!`:ztest       / compressed
compressedLength  | 137349
uncompressedLength| 80000016
algorithm         | 2i
logicalBlockSize  | 17i
zipLevel          | 6i
q)-21!`:test        / not compressed
q)count -21!`:test
0
q)-21!`:ztest       / encrypted
compressedLength  | 40088
uncompressedLength| 40008
algorithm         | 16i
logicalBlockSize  | 17i
zipLevel          | 6i
```

:fontawesome-solid-book:
[`set`](../ref/get.md#set)
<br>
:fontawesome-solid-database:
[File compression](../database/file-compression.md)
<br>
:fontawesome-solid-database:
[Data at rest encryption (DARE)](../kb/dare.md)


## `-22!x` (uncompressed length)

An optimized shortcut to obtain the length of the uncompressed serialized `x`, equivalent to `count -8!x`.

```q
q)v:til 100000
q)-22!v
800014
q)(-22!v)=count -8!v
1b
```

:fontawesome-solid-hand-point-right:
[`-18!x`](#-18x-compress-bytes) (compress bytes)


## `-23!x` (memory map)

Since V3.1t 2013.03.04

Attempts to force the object `x` to be resident in memory by hinting to the OS, faulting the underlying memory pages, or both. Useful for triggering sequential access to the storage backing `x`.


## `-25!x` (async broadcast)

Since V3.4

Broadcasts data as an async message to the specified handles. The advantage of `-25!(handles;msg)` over `neg[handles]@\:msg` is that `-25!` serializes `msg` just once, which reduces CPU and memory load.

Use it as

```q
q)-25!(handles; msg)
```

`handles` must be a vector of positive ints or longs.

`msg` is serialized just once, to the lowest capability of the list of handles. For example, if the handles connect to a mix of versions of kdb+, it serializes only the types that the lowest version supports. If there is an error, no messages are sent, and `-25!` returns the handle whose capability caused the error.

As with `neg[handles]@\:msg`, `-25!x` queues the message as async on those handles. It isn't sent until the next spin of the main loop, or until you flush it with `neg[handles]@\:(::)`.

!!! tip "`-25!(handles;::)` also flushes the handles"

Possible error scenarios:

* You try to serialize data for a handle whose remote end doesn't support a type, or the size of the data. Signals `'type error serializing for handle n`, where `n` is the handle.

    ```q
    / connect to 2.8 and 3.4
    q)h:hopen each 5000 5001
    q)h
    5 6i
    q)(-5) 0Ng / 2.8 does not support guid
    'type
    q)(-6) 0Ng / 3.4 does support guid
    q)-25!(h;0Ng)
    'type error serializing for handle 5
    ```

* You pass an int that isn't a handle:

    ```q
    q)-25!(7 8;0Ng)
    '7 is not an ipc handle
    ```



## `-26!x` (SSL)

Shows the TLS settings of the current process. Since V3.4 2016.05.12.

```q
q)(-26!)[]
SSLEAY_VERSION   | OpenSSL 1.0.2g  1 Mar 2016
SSL_CERT_FILE    | /Users/kdb/certs/server-crt.pem
SSL_CA_CERT_FILE | /Users/kdb/certs/ca.pem
SSL_CA_CERT_PATH | /Users/kdb/certs/
SSL_KEY_FILE     | /Users/kdb/certs/server-key.pem
SSL_CIPHER_LIST  | ALL
SSL_VERIFY_CLIENT| NO
SSL_VERIFY_SERVER| YES
```

In the result, all keys except `SSLEAY_VERSION` are initialized from their corresponding environment variables.

:fontawesome-solid-hand-point-right:
[`.z.e` TLS connection status](../ref/dotz.md#ze-tls-connection-status)
<br>
:fontawesome-solid-graduation-cap:
[SSL](../learn/io_and_communication/ssl.md)


## `-27!(x;y)` (IEEE754 precision format)

Where

-   `x` is an int atom
-   `y` is a float

returns `y` as a string or strings formatted as a float to `x` decimal places. (Since V3.6 2018.09.26.) It is atomic and doesn’t take [`\P`](syscmds.md#p-precision) into account. For example:

```q
q)-27!(3i;0 1+123456789.4567)
"123456789.457"
"123456790.457"
```

This is a more precise, built-in version of [`.Q.f`](../ref/dotq.md#f-precision-format) but uses IEEE754 rounding:

```q
q)\P 17
q).045
0.044999999999999998
q)-27!(2i;.045)
"0.04"
q).Q.f[2;.045]
"0.05"
```

Consider rounding before you apply `-27!`.


## `-30!x` (deferred response)

Defers the response to a sync message. Since V3.6 2018.05.18.

`-30!(::)` 

: allows the currently-executing callback to complete without responding to the client, for example [`.z.pg`](../ref/dotz.md#zpg-get). The handle to use for the subsequent deferred reply can be obtained via [`.z.w`](../ref/dotz.md#zw-handle). The deferred reply should be provided later via one of the following methods:

`-30!(handle;1b;errorMsg)` 

: responds to the deferred sync call with an error message populated with the string/symbol provided in `errorMsg`

`-30!(handle;0b;msg)` 

: responds to the deferred sync call with the contents of `msg`

`-30!` signals a `domain` error if the handle isn't a member of [`.z.W`](../ref/dotz.md#zw-handles).

Using a handle that isn't expecting a response message also signals an error, for example:

```q
q)key .z.W / list of socket handles being monitored by kdb+ main thread
, 8i
q)-30!(8i;0b;`hello`world) / try to send a response of (0b;`hello`world)
'Handle 8 was not expecting a response msg
  [0]  -30!(8i;0b;`hello`world)
          ^
```

:fontawesome-solid-graduation-cap:
[Deferred response](../learn/io_and_communication/deferred-response.md)


## `-33!x` (SHA-1 hash)

```syntax
-33!x
```

Where `x` is a string, returns its SHA-1 hash as a byte list.

```q
q)raze string -33!"mypassword"
"91dfd9ddb4198affc5c194cd8ce6d338fde470e2"
```

:fontawesome-solid-book-open:
Command-line options [`-u`](cmdline.md#-u-usr-pwd-local) and [`-U`](cmdline.md#-u-usr-pwd)

## `-36!` (load master key)

```syntax
-36!(::)    / since 4.1 2024.03.12 and 4.0 2024.03.02
-36!(x;y)
-36!(x;y;z) / since 4.1 2024.03.12 and 4.0 2024.03.02
```

Where

-   `x` is a master-key file as a [file symbol](glossary.md#file-symbol)
-   `y` is a password as a string
-   `z` is whether to unlock/lock as a bool

`-36!(::)`

: returns `1b` if a key has already been loaded, otherwise `0b`.

`-36!(x;y)` and `-36!(x;y;z)`

: loads and validates the master key into memory as the key to use when decrypting or encrypting data on disk.

:fontawesome-solid-graduation-cap:
[Create master key](../kb/dare.md#configuration)

!!! warning "Iteration count"

    The iteration count of the key must be 50000, otherwise loading the key signals an `Invalid password` error.

This call takes about 500 milliseconds to execute. You can run it from handle 0 only.

Signals errors:
```txt
Encryption lib unavailable      failed to load OpenSSL libs
Invalid password
Main thread only                can be executed from the main thread only
PKCS5_PBKDF2_HMAC               library invocation failed
Restricted                      must be executed under handle 0
Unrecognized key format         master key file format unrecognized
```

`z` indicates unlock or lock. To reload with a new key, unlock with the current key, and then proceed with the new key. Attempting a load while locked signals `DARE key locked`.


## `-38!x` (socket table)
```syntax
-38!x
```

where `x` is a list of socket handles, returns a table with columns

-   `p` (protocol): `q` (IPC) or `w` (WebSocket)
-   `f` (family): `t` (TCP) or `u` (Unix domain socket)
-   `z` (compression enabled flag): since v4.1 2024.05.31
-   `n` (count unsent msgs): since v4.1 2024.05.31
-   `m` (total unsent bytes, like [.z.W](../ref/dotz.md#zw-handles)): since v4.1 2024.05.31

Since v4.0 2020.06.01.

```q
q)h:hopen 5000
q)-38!h
p| "q"
f| "t"
z| 0b
n| 0
m| 0
q){([]h)!-38!h:.z.H}[]
h| p f z n m
-| ---------
8| q u 0 0 0
9| q t 0 0 0
```

:fontawesome-solid-hand-point-right:
[`.z.H` active sockets](../ref/dotz.md#zh-active-sockets), [`.z.W` handles](../ref/dotz.md#zw-handles), [`.z.w` handle](../ref/dotz.md#zw-handle)

## `-120!x` (memory domain)

```syntax
-120!x
```

returns `x`’s memory domain (currently 0 or 1), e.g.

```q
q)-120!'(1 2 3;.m.x:1 2 3)
0 1
```

:fontawesome-solid-book:
[`.m` namespace](../ref/dotm.md#memory-backed-files)
