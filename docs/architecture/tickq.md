---
title: tick.q | Documentation for q and kdb+
description: How to construct a tickerplant process with tick.q.
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: hdb, kdb+, q, tick, tickerplant, streaming
---
# Tickerplant (TP) using tick.q

`tick.q` is available from :fontawesome-brands-github:[KxSystems/kdb-tick](https://github.com/KxSystems/kdb-tick)

## Overview

A kdb+ process acting as a tickerplant processes all incoming streaming data.
A tickerplant writes all data to a tickerplant log, which permits data recovery, and publishes data to subscribed clients, for example an RDB.

### Customization

`tick.q` is a starting point for most environments. The source code is freely available, and you can tailor it to your needs.

### Schema file

A tickerplant requires a schema file.
A schema file describes the data you plan to capture by specifying the tables the tickerplant populates.
The file denotes the [datatypes](../basics/datatypes.md) and [attributes](../ref/set-attribute.md), as in this example:

```q
quote:([]time:`timespan$(); sym:`g#`symbol$(); bid:`float$(); ask:`float$(); bsize:`long$(); asize:`long$(); mode:`char$(); ex:`char$())
trade:([]time:`timespan$(); sym:`g#`symbol$(); price:`float$(); size:`int$(); side:`char$())
```

The default setup requires the first two columns to be `time` and `sym`.

### Real-time and batch mode

The [`-t`](#usage) command-line parameter sets the mode.
Batch mode groups multiple ticks within the timer interval before sending or writing them, which can reduce CPU use on both the tickerplant and its subscribers.
The trade-off is more tickerplant memory to hold several ticks, and extra latency between adding a tick to the batch and sending it.
No single setting suits every deployment, because the best choice depends on how often ticks arrive.
Real-time mode processes every tick as soon as it arrives.

!!! note "Feed handlers can send batches"

    A feed handler can send messages that contain multiple ticks to a tickerplant. In that case, real-time mode already processes batches of messages.

### End-of-day

The tickerplant watches for a change in the current day.
As the day ends, the tickerplant creates a new tickerplant log and informs all subscribed clients through their `.u.end` function.
For example, an RDB can implement [`.u.end`](rq.md#uend) to write all in-memory tables to disk, where an HDB can then read them.

### Tickerplant logs

The tickerplant creates [log files](../kb/logging.md#manual-handling) named `<tickerplant log dir>/<schema filename><date>`, for example `tplog/sym2022.02.02`.
They record all published messages, so downstream clients can recover by replaying the messages they missed.
The directory must have enough space to record all published data.

End-of-day rolls the log file, so set up a process to remove old log files you no longer need.

!!! note "Clients replay the log"

    The tickerplant does not replay log files for clients. It exposes [log file details](#variables) so clients can access the current log file.

### Publishing to a tickerplant

Feed handlers publish ticks to the tickerplant using [IPC](../learn/io_and_communication/overview.md). A feed handler can be a kdb+ process or a client written in any language that has a client API.
Each feed sends data to the tickerplant by calling the [`.u.upd`](#uupd) function. A call can include one or many ticks. For example, to publish from kdb+:

```q
q)h:hopen 5010                                                               / connect to TP on port 5010 of same host
q)neg[h](".u.upd";`trade;(.z.n;`AAPL;35.65;100;`B))                          / async publish single tick to a table called trade
q)neg[h](".u.upd";`trade;(10#.z.n;10?`MSFT`AMZN;10?10000f;10?100i;10?`B`S))  / async publish 10 ticks of some random data to a table called trade
...
```

### Subscribing to a tickerplant

Clients, such as an RDB or real-time engine (RTE), can subscribe by calling [`.u.sub`](uq.md#usub) over [IPC](../learn/io_and_communication/overview.md).

```q
q)h:hopen 5010                          / connect to TP on port 5010 of same host
q)h".u.sub[`;`]"                        / subscribe to all updates
```

```q
q)h:hopen 5010                          / connect to TP on port 5010 of same host
q)h".u.sub[`trade;`MSFT.O`IBM.N]"       / subscribe to updates to trade table that contain sym value of MSFT.O or IBM.N only
```

Clients should implement [`upd`](rq.md#upd) to receive updates, and [`.u.end`](rq.md#uend) to perform any end-of-day actions.

## Usage

```bash
q tick.q SRC DST [-p 5010] [-t 1000] [-o hours]
```

| Parameter | Description | Default |
| --- | --- | --- |
| SRC | schema filename, loaded as `tick/<SRC>.q` | sym |
| DST | directory for tickerplant logs. The tickerplant creates no log if you specify no directory. | &lt;none&gt; |
| -p  | [listening port](../basics/cmdline.md#-p-listening-port) for client communications | 5010 |
| -t  | [timer period](../basics/cmdline.md#-t-timer-ticks) in milliseconds. A value of zero enables real-time mode; any other value enables batch mode. | real-time mode (with timer of 1000 ms) |
| -o  | [UTC offset](../basics/cmdline.md#-o-utc-offset) | local time |

!!! note "Command-line options"

    You can also pass the standard kdb+ [command-line options](../basics/cmdline.md).

## Variables

| Name | Description |
| ---- | ---- |
| .u.w | Dictionary of the data each registered client has subscribed to, mapping table to (handle;syms) |
| .u.i | Message count in the log file |
| .u.j | Total message count (log file plus those held in the buffer), used in batch mode |
| .u.t | Table names |
| .u.L | Tickerplant log file name |
| .u.l | Handle to the tickerplant log file |
| .u.d | Current date |

## Functions

The functions are open source, and you can customize them.

### .u.endofday

Performs end-of-day actions.

```q
.u.endofday[]
```

Actions performed:

* informs all subscribed clients, for example an RDB or RTE, that the day is ending by calling [`.u.end`](uq.md#uend)
* increments the current date ([`.u.d`](#variables)) to the next day
* rolls the log if you use a tickerplant log
    * closes the current tickerplant log ([`.u.l`](#variables))
    * creates a new tickerplant log file: sets [`.u.l`](#variables) by calling [`.u.ld`](#uld) with the new date

### .u.tick

Performs the initialization actions for the tickerplant.

```q
.u.tick[x;y]
```

Where

* `x` is the name of the schema file without the `.q` extension, from the [`SRC`](#usage) command-line parameter
* `y` is the directory for tickerplant logs, from the [`DST`](#usage) command-line parameter

Actions performed:

* calls [`.u.init[]`](uq.md#uinit) to initialize the table information, [`.u.t`](#variables) and [`.u.w`](#variables)
* checks that the first two columns of every table in the schema are `time` and `sym`, and signals a `timesym` error if not
* applies the [grouped](../ref/set-attribute.md#grouped-and-parted) attribute to the `sym` column of every table in the schema
* sets [`.u.d`](#variables) to the current local date, using [`.z.D`](../ref/dotz.md#zt-zt-zd-zd-timedate-shortcuts)
* if you provided a tickerplant log file name
    * sets [`.u.L`](#variables) to the temporary value `` `:<log filename>/<schema filename>.......... ``, to which the next step adds the date
    * creates or initializes the log file by calling [`.u.ld`](#uld) with [`.u.d`](#variables), the current local date
    * sets [`.u.l`](#variables) to the log file handle

### .u.ld

Initializes a log file, or reopens an existing one.

```q
.u.ld[x]
```

Where `x` is the current date, returns the handle of the log file for that date.

Actions performed:

* uses [`.u.L`](#variables), replacing its last 10 characters with the date, and creates the log file if it does not exist
* sets [`.u.i`](#variables) and [`.u.j`](#variables) to the count of valid messages currently in the log file
* signals an error if the log file is corrupt, that is, if it is larger than the valid messages it contains
* opens the new or existing log file

### .u.ts

Runs the end-of-day procedure if a new day has started.

```q
.u.ts[x]
```

Where `x` is a date.

Compares `x` with [`.u.d`](#variables). If they are the same, it does nothing.
If `x` is one day later, it calls [`.u.endofday`](#uendofday).
If `x` is more than one day later, it signals an error and cancels the kdb+ timer.

### .u.upd

Sends data to the tickerplant to process. External processes call it to input data into the tickerplant.

```q
.u.upd[x;y]
```

Where

* `x` is the table name, as a symbol
* `y` is the data for table `x`, a list of column data in which each item can be an atom or a list

#### Batch mode

Adds each received message to the batch and records it in the tickerplant log. The batch is published on the running timer.

Actions performed:

* If the first item of `y` is not a timespan or list of timespans
    * checks [`.u.d`](#variables), and if a new day has started calls [`.z.ts`](#batch-mode-timer)
    * adds a timespan column that contains the current local time ([`.z.P`](../ref/dotz.md#zp-local-timestamp)). If there are multiple rows, all rows get the same time.
* Adds the data to the current batch, that is, inserts `y` into table `x`. The batch timer [`.z.ts`](#batch-mode-timer) publishes it.
* If a tickerplant log file exists, writes the `upd` call and its parameters to the log and increments [`.u.j`](#variables), so an RDB can replay the original calls during recovery.

#### Real-time mode

Publishes each received message to all interested clients and records it in the tickerplant log.

Actions performed:

* Checks whether to run the end-of-day procedure by calling [`.u.ts`](#uts) with the current date
* If the first item of `y` is not a timespan or list of timespans, adds a timespan column that contains the current local time ([`.z.P`](../ref/dotz.md#zp-local-timestamp)). If there are multiple rows, all rows get the same time.
* Retrieves the column names of table `x`
* Publishes the data to all interested clients by calling [`.u.pub`](uq.md#upub) with table name `x` and a table built from `y` and the column names
* If a tickerplant log file exists, writes the `upd` call and its parameters to the log and increments [`.u.i`](#variables), so an RDB can replay the original calls during recovery

### .z.ts

Defines the action of the kdb+ timer callback function [`.z.ts`](../ref/dotz.md#zts-timer).

You set the timer frequency on the [command line](#usage) with the [`-t`](../basics/cmdline.md#-t-timer-ticks) option, or with the [`\t`](../basics/syscmds.md#t-timer) system command.

#### Batch mode timer

Runs on the system timer at the specified interval.

Actions performed:

* For every table in [`.u.t`](#variables)
    * publishes the data to all interested clients by calling [`.u.pub`](uq.md#upub) with the table name and a table built from the batched data and column names
    * reapplies the grouped attribute to the `sym` column
* Updates the count of processed messages by setting [`.u.i`](#variables) to [`.u.j`](#variables), the number of batched messages
* Checks whether to run the end-of-day procedure by calling [`.u.ts`](#uts) with the current date

#### Real-time mode timer

If you do not specify a batch timer, the system timer runs every 1000 milliseconds to check whether end-of-day has occurred.
It checks by calling [`.u.ts`](#uts) with the current local date ([`.z.D`](../ref/dotz.md#zt-zt-zd-zd-timedate-shortcuts)).

### Pub/Sub functions

`tick.q` also loads [`u.q`](uq.md) which enables all of its features within the tickerplant.
