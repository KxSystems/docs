---
title: Namespaces | Basics | kdb+ and q documentation
description: Namespaces are containers within the kdb+ workspace. Namespaces are a convenient way to divide an application between modules.
author: Stephen Taylor
---
# Namespaces

Namespaces are containers within the kdb+ workspace. Names defined in a namespace are unique only within the namespace.

Namespaces are a convenient way to divide an application, and to build and share library code.

A leading dot identifies a namespace in a name.


## System namespaces

kdb+ includes the following namespaces.

namespace       | contents
----------------|------------------------------------------------
[`.h`](../ref/doth.md) | Functions for converting files into various formats and for web-console display
[`.j`](../ref/dotj.md) | Functions for converting between JSON and q dictionaries
[`.m`](../ref/dotm.md#memory-backed-files) | Objects in memory domain 1
[`.Q`](../ref/dotq.md) | Utility functions
[`.q`](../ref/dotq.md) | Definitions of q keywords
[`.z`](../ref/dotz.md) | System variables and functions, and hooks for callbacks

The linked pages document some of the objects in these namespaces. Undocumented objects are part of the namespace infrastructure; don't use them in kdb+ applications.

!!! warning "These and all single-character namespaces are reserved for use by KX."


## Names

Apart from the leading dot, namespace names follow the same rules as names for q objects.

Outside its containing namespace, you refer to an object by the full name of its containing namespace, then a dot, then its own name.

Namespaces can contain other namespaces.

For example, `.fee.fi.fo` is the name of object `fo` within namespace `fi` within namespace `fee`.


## Dictionaries

Namespaces are implemented as dictionaries. To list the objects in namespace `.foo`:

```q
key `.foo
```

To list all the namespaces in the root:

```q
key `
```


## Construction

Referring to a namespace is sufficient to create it.

```q
q)key `
`q`Q`h`j`o
q).fee.fi.fo:42
q)key `
`q`Q`h`j`o`fee
q)key `.fee
``fi
q)key `.fee.fi
``fo
```

----
:fontawesome-solid-book-open:
[`\d`](syscmds.md#d-directory)
<br>
:fontawesome-solid-street-view:
_Q for Mortals_
[§12 Workspace Organization](/q4m3/12_Workspace_Organization/)
