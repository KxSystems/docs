---
title: Dict | Reference | kdb+ and q documentation
description: Dict is a q operator that returns a dictionary from vectors of keys and values. 
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: bang, dict, dictionaries, dictionary, kdb+, q
---
# `!` Dict

_Make a dictionary or keyed table; remove a key from a table_

```syntax
x!y    ![x;y]
```

Where

- `x` and `y` are same-length lists, returns a dictionary in which `x` is the key and `y` is the value
- `y` is a simple table and `x` is a member of `1_til count y`, returns a keyed table with the first `x` columns as its key
- `y` is a table and `x` is 0, returns a simple table; that is, it removes the key

Dictionary keys should be distinct (that is, `{x~distinct x}key dict` should return `1b`), but q does not signal an error if they are not.

Items of `x` and `y` can be of any datatype, including dictionaries and tables.

```q
q)`a`b`c!1 2 3
a| 1
b| 2
c| 3

q)show kt:2!([]name:`Tom`Jo`Tom; city:`NYC`LA`Lagos; eye:`green`blue`brown; sex:`m`f`m)
name city | eye   sex
----------| ---------
Tom  NYC  | green m
Jo   LA   | blue  f
Tom  Lagos| brown m

q)show ku:([]name:`Tom`Jo`Tom; city:`NYC`LA`Lagos)!([]eye:`green`blue`brown; sex:`m`f`m)
name city | eye   sex
----------| ---------
Tom  NYC  | green m
Jo   LA   | blue  f
Tom  Lagos| brown m
q)kt~ku
1b

q)0!kt
name city  eye   sex
--------------------
Tom  NYC   green m
Jo   LA    blue  f
Tom  Lagos brown m
```

Dict is a uniform function on its right domain.

## Errors

error  | cause
-------|--------------------------------------
length | `x` and `y` are not same-length lists
length | `x` is not in `1_ til count y`
type   | `y` is not a simple table

----

[`key`](key.md),
[`value`](value.md)
<br>

[Dictionaries & tables](../basics/dictsandtables.md)
<br>

_Q for Mortals_
[§5 Dictionaries](/q4m3/5_Dictionaries/)
