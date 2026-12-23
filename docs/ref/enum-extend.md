---
title: Enum Extend | Reference | kdb+ and q documentation
description: Enum Extend is a q operator that extends an enumeration.
author: KX Systems, Inc., a subsidiary of KX Software Limited
---
# `?` Enum Extend




_Extend an enumeration_


```syntax
x?y    ?[x;y]
```

Where

- `y` is a list
- `x` is a symbol atom that names a variable, or a file symbol

fills in any missing items in `x` and returns `y` as an enumeration of it. Unlike [Enumerate](enumerate.md), Enum Extend adds the missing items to `x`.

## Variable

Where `x` names a variable, Enum Extend extends the symbol vector in that variable.

```q
q)foo:`a`b
q)`foo?`a`b`c`b`a`b`c`c`c`c`c`c`c
`foo$`a`b`c`b`a`b`c`c`c`c`c`c`c
q)foo
`a`b`c
```

Enum Extend preserves the attributes of its right argument; Enumerate (`$`) does not.

```q
q)y:`a`b`c`b`a`b`c`c`c`c`c`c`c
q)`foo?`g#y
`g#`foo$`g#`a`b`c`b`a`b`c`c`c`c`c`c`c
q)`foo$`g#y
`foo$`a`b`c`b`a`b`c`c`c`c`c`c`c
```


## Filepath

Where `x` is a file symbol, Enum Extend fills in any missing items in the file, loads it into the session as a variable of the same name, and returns `y` as an enumeration of it.

```q
q)bar:`c`d  /about to be overwritten
q)`:bar?`a`b`c`b`a`b`c`c`c`c`c`c`c
`bar$`a`b`c`b`a`b`c`c`c`c`c`c`c
q)get`:bar
`a`b`c
q)bar
`a`b`c
```

In detail: 

```q
`:enumname ?`a`b`c
```

executes the following steps:

1.  opens the file `enumname` and locks it (see note)
1.  reads contents of the file `enumname`, interning each symbol, and binds the resulting symbol vector to `enumname`
1.  enumerates according to `` `enumname ?`a`b`c``
1.  appends any new symbols to the file `` `:enumname``
1.  closes file `enumname`, which automatically unlocks it

!!! note "Locking the file"

    The file is locked at a **process** level for **writing** during `.Q.en` only. 
    Avoid reading from any file which may be being written to. 

    The system call used is <https://linux.die.net/man/3/lockf>.

To verify that the file system supports the write lock, run the following q script `locktest.q` under `strace` on the file system that your machines share:

```q
`:dummysym?`a`b
\\
```

```bash
$ strace q locktest.q 2>&1 | grep F_SETLKW
fcntl(1024, F_SETLKW, {type=F_WRLCK, whence=SEEK_CUR, start=0, len=0}) = 0
```

If that return value is not 0, then the lock failed and may not be supported by the chosen filesystem.
kdb+ does not report an error if that lock call fails.

Enum Extend is a uniform function. 

----
 
[Enumerate](enumerate.md),
[Enumeration](enumeration.md),
[`.Q.en` (enumerate varchar cols)](dotq.md#en-enumerate-varchar-cols),
[`?` query overloads](overloads.md#query)
<br>

[Enumerations](../basics/enumerations.md),
[File system](../basics/files.md)
<br>

[Enumerating symbol columns in a table](../database/splayed-tables.md#enumerating-symbol-columns)
<br>
 
_Q for Mortals_
[§7.5 Enumerations](/q4m3/7_Transforming_Data/#75-enumerations)  

