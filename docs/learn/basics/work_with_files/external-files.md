---
title: External file formats
description: The interfaces that reach Arrow, Parquet, ODBC, and HDF5 data from q.
date: December 2026
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: [kdb+, q, Parquet, Arrow, ODBC, HDF5, JSON, interfaces]
---

# External file formats

_This page covers the formats q reaches beyond its own: the interfaces that open up what Arrow, Parquet, ODBC, and HDF5 can read._

q reads and writes text formats such as CSV, XML, and JSON natively — see [text files](text-files.md), including [JSON with the `.j` namespace](text-files.md#converting-between-text-formats). For other formats, use an interface.

## Arrow and Parquet

[Parquet](https://parquet.apache.org/) is a compressed columnar format widely used for interchange with tools such as Spark, pandas, and Arrow. The :fontawesome-brands-github: [arrowkdb](https://github.com/KxSystems/arrowkdb) interface reads and writes both the Arrow and Parquet formats.

## ODBC

Many Open Database Connectivity (ODBC) drivers expose files as well as database servers — there are drivers for Microsoft Access databases, Parquet, Microsoft Excel, and more. Install the [q client for ODBC](../../../interfaces/q-client-for-odbc.md), then open a source with `.odbc.open`. To read an Access database:

```q
q)h:.odbc.open "driver=Microsoft Access Driver (*.mdb, *.accdb);dbq=C:\\mydb.mdb"
```

!!! note "Driver names vary by installation"

    Use the name of the driver actually installed on your machine, which might differ from the example above.

[`.odbc.tables`](../../../interfaces/q-client-for-odbc.md#tables) lists what the connection offers:

```q
q).odbc.tables h
`aa`bb`cc`dd`ii`nn
```

[`.odbc.eval`](../../../interfaces/q-client-for-odbc.md#eval) runs SQL over the connection:

```q
q).odbc.eval[h;"select * from aa"]
```

Alternatively [`.odbc.load`](../../../interfaces/q-client-for-odbc.md#load) pulls the whole database into kdb+, after which you query it in q rather than SQL.

## HDF5

The :fontawesome-brands-github: [HDF5 interface](https://github.com/KxSystems/hdf5) reads and writes Hierarchical Data Format version 5 (HDF5) files.

## Custom interfaces

Where no interface exists, [extend kdb+ with C code](../../../interfaces/using-c-functions.md) to integrate a third-party format directly. To check what already exists, see the full [list of interfaces](../../../interfaces/index.md).

## Next steps

- Read the delimited and fixed-width formats q handles natively in [text files](text-files.md).
- Browse the [interfaces](../../../interfaces/index.md) to other languages and systems.
