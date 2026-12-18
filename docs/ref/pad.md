---
title: Pad strings to a specified length | Reference | kdb+ and q documentation
description: Pad is a q operator that pads a string or list of strings with spaces to a specified length.
author: KX Systems, Inc., a subsidiary of KX Software Limited
---
# `$` Pad

```syntax
x$y    $[x;y]
```

Where

- `x` is a long
- `y` is a string

returns `y` padded with spaces to length `x`, on the right if `x` is positive and on the left if `x` is negative. If `y` is longer than `x`, Pad truncates it.

```q
q)9$"foo"
"foo      "
q)-9$"foo"
"      foo"
q)2$"foo"
"fo"
```

## Implicit iteration

Pad is [string-atomic](../basics/atomic.md#string-atomic) and also applies to dictionaries and tables.

```q
q)9$("The";("fox";("jumps";"over"));("the";"dog"))      / string-atomic
"The      "
("fox      ";("jumps    ";"over     "))
("the      ";"dog      ")

q)-9$`a`b`c!("quick";"brown";"fox")                     / dictionary
a| "    quick"
b| "    brown"
c| "      fox"

q)-9$string([]a:`quick`brown`fox;b:`jumps`over`the)     / table
a           b
-----------------------
"    quick" "    jumps"
"    brown" "     over"
"      fox" "      the"
```

!!! warning "With a short left argument, `$` is Cast, not Pad."

    The type of the left argument selects the operation: a long pads, and a short casts to the type with that number.

```q
q)9$("quick";"brown";"fox")
"quick    "
"brown    "
"fox      "

q)9h$("quick";"brown";"fox")
113 117 105 99 107f
98 114 111 119 110f
102 111 120f
```

----

[Overloads of dollar](overloads.md#dollar)
<br>

[Strings](../basics/by-topic.md#strings)  
