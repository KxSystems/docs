---
title: Dynamic Load | Reference | kdb+ and q documentation
description: Dynamic Load is a q operator that loads C shared objects for use in q programs.
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: c, dynamic, kdb+, load, object, q, shared
---
# `2:` Dynamic Load

_Load C shared objects_

```syntax
fs 2: (cfn;rnk)    2:[fs;(cfn;rnk)]
```

Where

- `fs` is a [file symbol](../basics/glossary.md#file-symbol)
- `cfn` is the name of a C function (symbol)
- `rnk` is its [rank](../basics/glossary.md#rank) (int)

returns a function that calls it.

Suppose a C function in `cpu.so` has the prototype

```C
K q_read_cycles_of_this_cpu(K x);
```

You can assign it to `read_cycles`:

```q
read_cycles:`cpu 2:(`q_read_cycles_of_this_cpu;1)
```

If the shared library, as passed, does not exist, kdb+ tries to load it from `$QHOME/os`, where `os` is the operating system and architecture acronym, such as `l64` or `w64`.

If using a relative path which does not resolve to reside under `$QHOME/os`, ensure that `LD_LIBRARY_PATH` contains the required absolute search path for that library. (On Windows, use `PATH` instead of `LD_LIBRARY_PATH`.)

Since 3.6 2018.08.24, loading shared libraries via `2:` resolved the library path to its canonical form before loading it through the OS. This caused problems for libraries whose run-time path is relative to a symbolic link. From 4.1t 2024.01.11, `2:` resolves the path to an absolute path only, without resolving symbolic links.

----

[File system](../basics/files.md)
<br>

[Using C/C++ functions](../interfaces/c-client-for-q.md)
