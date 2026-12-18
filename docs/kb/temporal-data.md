---
title: Temporal data – Knowledge Base – kdb+ and q documentation
description: How to use stepped dictionaries and tables to handle temporal data in q.
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: data, kdb+, q, temporal
---
# How to handle temporal data in q

## Stepped attribute

In traditional RDBMSs, temporal changes in data are often represented by adding valid-time-interval information to each relationship, usually achieved by adding start and end columns to the relational tables. This approach is often wasteful because in many cases the end of each interval is the start of the next, which leads to a lot of repetition. Q offers a better alternative. Adding an `` `s `` attribute to a dictionary makes it behave as a step function.

Compare

```q
q)d:(10*til 10)!til 10
q)d 5 10 15
0N 1 0N
```

and

```q
q)s:`s#d
q)s 5 10 15
0 1 1
```

Since keyed tables in q are a special case of a dictionary, adding an `` `s `` attribute to a keyed table has a similar effect. For example, consider a table that records changes in a phone book:

```q
q)ph:2!([]name:`Bill`John`John;date:2000.01.01 2000.01.01 2000.06.10;phone:4444 5555 4444)
q)show ph
name date      | phone
---------------| -----
Bill 2000.01.01| 4444
John 2000.01.01| 5555
John 2000.06.10| 4444
```

Without an `` `s `` attribute, this table produces John's phone number on the date of the change, but any other date produces a null.

```q
q)show ph ((`John;2000.01.01);(`John;2000.03.01);(`John;2000.06.10))
phone
-----
5555

4444
```

With the attribute, the result changes to

```q
q)ph:`s#ph
q)show ph ((`John;2000.01.01);(`John;2000.03.01);(`John;2000.06.10))
phone
-----
5555
5555
4444
```

You can use such tables with [`lj`](../ref/lj.md):

```q
q)x:2!([]name:5#`John;date:2000.06.08+til 5;x:til 5)
q)show x
name date      | x
---------------| -
John 2000.06.08| 0
John 2000.06.09| 1
John 2000.06.10| 2
John 2000.06.11| 3
John 2000.06.12| 4
q)show x lj ph
name date      | x phone
---------------| -------
John 2000.06.08| 0 5555
John 2000.06.09| 1 5555
John 2000.06.10| 2 4444
John 2000.06.11| 3 4444
John 2000.06.12| 4 4444
```

### Upsert into a stepped dictionary

Upserting into a dictionary that has the `` `s `` attribute signals a `step` error.

```q
q)d:`s#`a`b!1 2;
q)`d upsert `c`d!3 4
'step
```

To update such a dictionary, remove the `` `s `` attribute, upsert, and set the `` `s `` attribute again.

## Comparing temporals

See the [comparison of ordinal with cardinal datatypes](../basics/comparison.md#temporal-values), particularly when the types differ.

:fontawesome-solid-book-open:
[Comparison](../basics/comparison.md)
