---
title: RDB (r.q) | Documentation for q and kdb+
description: How to construct a real-time database (RDB) process with r.q.
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: kdb+, q, rdb, streaming
---
# Real-time Database (RDB) using r.q

`r.q` is available from :fontawesome-brands-github:[KxSystems/kdb-tick](https://github.com/KxSystems/kdb-tick)

## Overview

A kdb+ process acting as an RDB stores the current day’s data in memory for client queries.
At end-of-day, it can write its contents to disk and clear its in-memory data to prepare for the next day.
After writing data to disk, it tells a historical database (HDB) to load the written data.

### Customization

`r.q` is a starting point for most environments. The source code is freely available, and you can tailor it to your needs. For example:

#### Memory use

The default RDB stores all of a day’s data in memory until it writes the data to disk at end-of-day. Make sure the host has enough resources for the demands on it, both today and in the future.
Depending on when you expect periods of low or no activity, you can run [garbage collection](../ref/dotq.md#gc-garbage-collect) after clearing tables at end-of-day, or add intra-day writedowns.

#### User queries

A gateway process should control user queries and authorization and authentication, and use RDBs, real-time engines (RTEs) and HDBs to retrieve the required information.
If you can design common queries in advance, the RDB can load additional scripts that predefine functions a gateway can call.

### End-of-day

![RDB_end-of-day](../img/rdb_end_of_day.svg)

The tickerplant governs the end-of-day event, and calls the RDB [`.u.end`](#uend) function when it occurs.
At end-of-day, the RDB saves the day’s data from memory to disk, clears its tables, and uses IPC to tell the HDB about the new day’s data.

!!! note "HDB directory"

    [`.u.rep`](#urep) sets the HDB directory to the tickerplant log file directory. You can edit it to use a different directory.

### Recovery

The RDB process uses IPC ([sync request](../learn/io_and_communication/overview.md#synchronous-requests)) to retrieve the current tickerplant log location from the [variables](tickq.md#variables) the tickerplant maintains.
The function [`.u.rep`](#urep) then [replays the log](../kb/logging.md#replaying-log-files) to repopulate the RDB.

!!! note "Run the RDB on the same machine as the tickerplant log"

    The RDB should be able to read the tickerplant log from a directory on its own machine. You can run the RDB and tickerplant on different hosts, but transmitting the log file contents over the network needs more resources.

The following diagram shows the steps taken by an RDB to recover from a TP log:

![RDB_end-of-day](../img/TP_log_recovery.svg)

## Usage

```bash
q tick/r.q [host1]:port1[:usr:pwd] [host2]:port2[:usr:pwd] [-p 5020]
```

| Parameter | Description | Default |
| ---- | ---- | --- |
| host1 | host of the kdb+ instance that the RDB subscribes to, for example the tickerplant host | localhost |
| port1 | port of the kdb+ instance that the RDB subscribes to, for example the tickerplant port | 5010 |
| host2 | host of the kdb+ instance to inform at end-of-day, after the data is saved to disk, for example the HDB host | localhost |
| port2 | port of the kdb+ instance to inform at end-of-day, after the data is saved to disk, for example the HDB port | 5012 |
| usr   | username | &lt;none&gt; |
| pwd   | password | &lt;none&gt; |
| -p    | [listening port](../basics/cmdline.md#-p-listening-port) for client communications | &lt;none&gt; |

!!! note "Command-line options"

    You can also pass the standard kdb+ [command-line options](../basics/cmdline.md).

## Variables

| Name | Description |
| ---- | ---- |
| .u.x | Connection list. The first item is populated by [`host1`](#usage) (tickerplant) and the second by [`host2`](#usage) (HDB). |

## Functions

The functions are open source, and you can customize them.

### upd

An external process calls `upd` to update table data. By default it uses [`insert`](../ref/insert.md) to append data to a table.

```q
upd[x;y]
```

Where

* `x` is a symbol atom naming a table
* `y` is the table data to add to table `x`, which can contain one or more rows

### .u.end

Performs the [end-of-day actions](#end-of-day): saves tables to disk, clears them, and runs reload on the HDB instance to make it aware of the new day’s data.

```q
.u.end[x]
```

Where `x` is the date that has ended, as a date atom.

Actions performed:

* finds all tables with the grouped attribute on the `sym` column
* calls [`.Q.dpft`](../ref/dotq.md#hdpf-save-tables) with
    * the HDB connection from [`.u.x`](#variables) (second item)
    * the current directory (changed in [`.u.rep`](#urep))
    * the date passed to this function (`x`), the day that is ending
    * `` `sym ``, the column to part by
* reapplies the grouped attribute to the `sym` column of the tables found in the first step, because clearing a table removes the attribute

### .u.rep

Initializes the RDB by creating tables, which it then [populates from any existing tickerplant log](#recovery). Sets the HDB directory to use at end-of-day.

```q
.u.rep[x;y]
```

Where

* `x` is a list of table details, each a 2-item list of
    * a symbol atom, the table name
    * the schema table
* `y` is a 2-item list of the tickerplant log details:
    * a long, the log count (null if there is no log)
    * a file symbol, the location of the current tickerplant log (null if there is no log)

Actions performed:

* creates the tables from `x`
* if a tickerplant log file is provided
    * replays the log file with [`-11!`](../basics/internal.md#-11-streaming-execute) to populate the tables
    * sets the HDB directory by changing the working directory to the directory of the log file (see [`tick.q`](tickq.md#usage) for how to change the log file directory)
