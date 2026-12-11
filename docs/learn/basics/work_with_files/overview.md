---
title: How to work with files
description: How q names files with handles, how it resolves relative paths, and where to read about each file format q can read and write.
date: December 2026
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: [kdb+, q, files, file handles, hsym, relative paths, QHOME]
---

# Working with files

_This page explains how q names files and resolves paths. The formats themselves — text, binary, native kdb+, and those reached through interfaces — each have their own page._

Every file operation in q starts from a _file handle_: a symbol that names a file or directory. The same handle serves read and write, and the shape of the data you pass decides which format you get.

## File handles

A file handle is a symbol whose name begins with a colon. For example, this is the handle for the file `new.txt` in the current directory:

```q
`:new.txt
```

The name after the colon is an optional relative or absolute path followed by the file name. Handles are a [special form of symbol](../../../basics/datatypes.md#filepaths), distinguished only by that leading colon. Use [`hsym`](../../../ref/hsym.md) to convert an existing symbol into a handle rather than assembling the name by hand:

```q
q)hsym `$"/tmp/test.txt"
`:/tmp/test.txt
```

Applying `hsym` twice gives the same result, so it is safe to apply to a name that might already be a handle — useful when the path is assembled at run time:

```q
q)hsym hsym `$"/tmp/test.txt"
`:/tmp/test.txt
```

q always displays `/` as the path separator, even on Windows, where you can type either `/` or `\`.

### Resolving relative paths

q reads files from relative or absolute paths. When it resolves a relative path, it searches these locations in order:

1. The current directory
2. The directory named by the `QHOME` environment variable
3. The directory named by the `QLIC` environment variable

q finds a file `new.txt` that exists only under `QHOME` from any working directory:

```q
q)getenv `QHOME                       / location where new.txt is stored
"/Users/myuser/Development/q"
q)\pwd                                / current directory, which has no new.txt
"/tmp"
q)read0 `:new.txt
"I'm stored in QHOME!!"
```

Because q searches the current directory first, a file with the same name there takes precedence:

```q
q)\pwd
"/tmp"
q)read0 `:new.txt
"I'm stored in the current directory!!!"
```

!!! tip "Absolute paths for anything long-lived"

    Search-order resolution is convenient when you use q interactively but also means a script result depends on where it runs from. Use [`hsym`](../../../ref/hsym.md) on an absolute path in code you intend to keep.

## The formats

Each format has its own page:

- [Text files](text-files.md) — delimited and fixed-width records, key-value text, JSON, and streaming an input too large to hold in memory.
- [Binary files](binary-files.md) — raw bytes and fixed-width binary records, with no type information of their own.
- [kdb+ files](kdb-files.md) — q's own format, which records type and attributes so you can map a file straight back into memory.
- [External file formats](external-files.md) — the interfaces that reach Arrow, Parquet, ODBC, and HDF5 data.
- [File utilities](utilities.md) — size, directory listing, existence, deletion, and shell commands.

## Next steps

- Build an on-disk database from an input too large for memory by [streaming into a database](text-files.md#stream-into-a-database).
- Read the operator references in full: [`0:` File Text](../../../ref/file-text.md) and [`1:` File Binary](../../../ref/file-binary.md).
- Persist data in the native format with [kdb+ files](kdb-files.md).
- See how tables live on disk as [splayed](../../../database/splayed-tables.md), [partitioned](../../../database/partition.md), and [segmented](../../../database/segment.md) databases, and the shape of a whole [database](../../../database/index.md).
- Tune [file compression](../../../database/file-compression.md) and set up [encryption at rest](../../../database/dare.md).
- Browse the [file system keywords](../../../basics/files.md) for the complete set of one-shot and handle-based operations.
