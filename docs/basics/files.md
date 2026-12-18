---
title: File system | Reference | kdb+ and q documentation
description: The operators and keywords that read, write, and manage files, either as one-shot operations or through persistent connections.
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: file, kdb+, q
---
# :fontawesome-solid-database: File system


kdb+ communicates with the file system through

-   one-shot operations
-   handles to persistent connections

Handles are more efficient for multiple operations on a file.

!!! info "kdb+ displays file paths with forward slashes, regardless of the operating system."


## :fontawesome-solid-thumbs-up: One-shot operations

<div markdown="1" class="typewriter">
[get set](../ref/get.md)       read/write or memory-map a data file¹
[value](../ref/value.md)         read a data file¹

[hcount](../ref/hcount.md)        file size
[hdel](../ref/hdel.md)          delete a file or folder
[hsym](../ref/hsym.md)          symbol/s to file symbol/s¹

[0: File Text](../ref/file-text.md)      read/write chars¹       [read0](../ref/read0.md)  read chars¹
[1: File Binary](../ref/file-binary.md)    read/write bytes¹       [read1](../ref/read1.md)  read bytes¹
[2: Dynamic Load](../ref/dynamic-load.md)   load shared object

[save](../ref/save.md#save)   [load](../ref/load.md)   a variable
[rsave](../ref/save.md#rsave)  [rload](../ref/load.md#rload)  a splayed table
[dsave](../ref/dsave.md)         tables
[?  Enum Extend](../ref/enum-extend.md#filepath)
</div>

¹ Has application beyond the file system.


### Setting and getting

The keywords [`set` and `get`](../ref/get.md) let you treat files as variables that persist in the file system.

```q
q)`:data/foo`:data/bar set'(42;"thin white duke")
`:data/foo`:data/bar
q)get `:data/foo
42
q)get `:data/bar
"thin white duke"
```


### File utilities

<div markdown="1" class="typewriter">
[hcount](../ref/hcount.md)        file size
[hdel](../ref/hdel.md)          delete a file or folder
[hsym](../ref/hsym.md)          symbol/s to file symbol/s
</div>


### Writing and reading

You can read or write any file as bytes (binary). Text-file primitives handle text files.

`0` associates with text; `1` with bytes.

<div markdown="1" class="typewriter">
[read0](../ref/read0.md)               [read1](../ref/read1.md)
[0: Load CSV](../ref/file-text.md#load-csv)         [1: Read Binary](../ref/file-binary.md#read-binary)
[0: Load Fixed](../ref/file-text.md#load-fixed)

[0: Save Text](../ref/file-text.md#save-text)        [1: Save Binary](../ref/file-binary.md#save-binary)
</div>

!!! tip "The [File Text operator `0:`](../ref/file-text.md) can also format a table as strings, and parse key-value pairs."


### Tables

<div markdown="1" class="typewriter">
[save](../ref/save.md#save)   [load](../ref/load.md)   a table
[rsave](../ref/save.md#rsave)  [rload](../ref/load.md#rload)  a splayed table
[dsave](../ref/dsave.md)         tables
[?  Enum Extend](../ref/enum-extend.md#filepath)
</div>

kdb+ uses files and directories to persist database tables.
[Partitioning a table](../database/partition.md) divides its rows across multiple directories.
[Splaying a table](../database/splayed-tables.md) stores each column as a separate file.


## :fontawesome-solid-handshake-angle: Connections

A persistent connection lets you perform multiple operations on a file without repeatedly opening and closing it.

Opening a connection to a file returns a [handle](handles.md) to the connection. The handle is an int that is also an applicable value.

The system handles 0, 1, and 2 refer to the console, stdout, and stderr. They are always open.

<div markdown="1" class="typewriter">
0 console          [hopen](../ref/hopen.md)   open a file¹
1 stdout           [hclose](../ref/hopen.md#hclose)  close a file¹
2 stderr
</div>

Opening a connection to a file that doesn't exist creates it and any missing ancestor directories.

Applying the handle to data appends the data to the file as bytes. Applying the `neg` of the handle to char data appends it as text. The result of a successful operation is the positive or negative handle.

### Text

```q
q)key `:foo/                            / does not exist
q)show h:hopen `:foo/bar.txt
5i
q)key `:foo/                            / file and directory created
`s#,`bar.txt

q)neg[h] "hear the lark and hearken"
-5i
q)-5i "to the barking of the dog fox"
-5i
q)neg[h] "gone to ground"
-5i

q)hclose h
q)hcount `:foo/bar.txt
71
q)read0 `:foo/bar.txt
"hear the lark and hearken"
"to the barking of the dog fox"
"gone to ground"

q)read0 (`:foo/bar.txt;10;20)
"ark and hearken"
"to t"
```


### Bytes

```q
q)hopen ":foo/hello.dat"
5i
q)5i 0x68656c6c6f776f726c64
5i
q)hclose 5i
q)read1 `:foo/hello.dat
0x68656c6c6f776f726c64
```

## Relative file paths

kdb+ looks for a relative file path in the following locations, in order:

1. the current directory
1. [`QHOME`](by-topic.md#environment)

---
:fontawesome-solid-database:
[File compression](../database/file-compression.md)
<br>
:fontawesome-solid-street-view:
_Q for Mortals_
[§14 Introduction to kdb+](https://code.kx.com/q4m3/14_Introduction_to_Kdb%2B/)
