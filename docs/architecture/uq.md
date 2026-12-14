---
title: u.q | Documentation for q and kdb+
description: u.q provides publish and subscribe functions that tickerplants and other kdb+ processes use to send data to subscribing clients.
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: kdb+, q, tick, tickerplant, streaming
---
# u.q

`u.q` is available from :fontawesome-brands-github:[KxSystems/kdb-tick](https://github.com/KxSystems/kdb-tick)

## Overview

`u.q` contains functions that let clients subscribe to all or subsets of the available data, publish to interested clients, and alert clients to events such as end-of-day. It tracks client subscription interest and removes a client's subscription details when the client disconnects.

This script is loaded by other processes, for example [a tickerplant](tickq.md).

## Usage

To publish data to any process:

- load `u.q`
- declare the tables to be published in the top level namespace. Each table must contain a column called `sym`, which acts as the single key field to which subscribers subscribe
- initialize by calling [`.u.init[]`](#uinit)
- publish data by calling [`.u.pub[table name; table data]`](#upub)

The list of tables that can be published and the processes currently subscribed are held in [`.u.w`](#variables).

Subscriber processes must open a connection to the publisher and call [`.u.sub[tablename;list_of_symbols_to_subscribe_to]`](#usub).

If a subscriber calls `.u.sub` again, the current subscription is overwritten either for all tables (if a wildcard is used) or the specified table.
To add to a subscription, for example to add more `syms` to a current subscription, the subscriber can call [`.u.add`](#uadd).

Clients should define a [`upd`](rq.md#upd) function to receive updates, and [`.u.end`](rq.md#uend) function for end-of-day events.

## Variables

| Name | Description |
| ---- | ---- |
| .u.w | Dictionary of registered client interest in data being processed (for example, tables->(handle;syms) |
| .u.t | Table names |

## Functions

The functions are open source, and you can customize them.

### .u.init

Initialize the variables used to track registered clients.

```q
.u.init[]
```

Initializes the [variables](#variables) by retrieving all tables defined in the root namespace. Used to track client interest in data being published.

### .u.del

Delete a subscriber from the dictionary of known subscribers ([`.u.w`](#variables)) for a given table.

```q
.u.del[x;y]
```

Where

- `x` is a table name
- `y` is the connection handle

### .u.sel

Select from a table, given an optional sym filter. Use it to filter the table for clients who don't want everything in it.

```q
.u.sel[x;y]
```

Where

- `x` is a table
- `y` is a list of syms, or the null symbol `` ` `` for all syms

returns the table `x`, filtered by `y`.

### .u.pub

Publish updates to subscribers.

```q
.u.pub[x;y]
```

Where

- `x` is table name (sym type)
- `y` is new data for table `x` (table type)

Actions performed:

- find interested client handles for table `x` and any filter they may have (using [`.u.w`](#variables))
- for each client
    - filter `y` using [`.u.sel`](#usel) (if client specified a filter at subscription time)
    - publish [asynchronously](../learn/io_and_communication/async.md) to client, calling their `upd` function with parameters _table name_ and _table data_.

### .u.add

Add a client's subscription interest in a table, with an optional filter.

```q
.u.add[x;y]
```

Where

- `x` is a table name (sym)
- `y` is list of syms used to filter table data, with empty sym representing for all table data

Actions performed:

- uses [`.z.w`](../ref/dotz.md#zw-handle) to get the current client handle
- find any existing subscriptions to table `x` for client (using [`.u.w`](#variables))
    - if existing, update filter with union on `y`
    - else a new entry is added to [`.u.w`](#variables) with client handle, `x` and `y`.

Returns 2 element list. The first element is the table name. The second element depends on whether `x` refers to a keyed table.

- If `x` is a keyed table, [`.u.sel`](#usel) is used to select from the keyed table the required syms
- otherwise returns an empty table `x` (schema definition of table), with the [grouped attribute](../ref/set-attribute.md#grouped-and-parted) applied to the sym column.

### .u.sub

Clients use this function to register subscription interest.

```q
.u.sub[x;y]
```

Where

- `x` is a table name (sym)
- `y` is list of syms used to filter table data, with empty sym representing for all table data

If `x` is empty symbol, client is subscribed to all known tables using `y` criteria. This is achieved by calling .u.sub for each table in [`.u.t`](#variables).
For the subscribing client, any previous registrations in the given tables are removed before the new criteria are applied, by calling [`.u.del`](#udel).
Calls [`.u.add`](#uadd) to record the client subscription.

Returns

- a two-item list if `x` is an individual table name: the table name subscribed to as a symbol, and an empty table (the table schema)
- a list of such two-item lists, one for each table, if `x` is the empty symbol (subscribe to all tables)
- an error if the table does not exist

### .u.end

Inform all registered clients that end of day has occurred.

```q
.u.end[x]
```

Where `x` is a date, representing the day that is ending.

Iterates over all client handles via [`.u.w`](#variables) and asynchronously calls their `.u.end` function passing `x`.

### .z.pc

Implementation of [`.z.pc`](../ref/dotz.md#zpc-close) callback for connection close.

Called when a client disconnects. The client handle provided is used to call [`.u.del`](#udel) for all tables. This ensures all subscriptions are removed for that client.

## Example

[`tick.q`](tickq.md) is an example of a tickerplant that uses `u.q` for pub/sub.

In addition, the example scripts below demonstrate pub/sub in a standalone publisher and subscriber.
They can be downloaded from :fontawesome-brands-github:[KxSystems/cookbook/pubsub](https://github.com/KxSystems/cookbook/tree/master/pubsub).
Each script should be run from the OS command prompt as shown in the following example.

```bash
$ q publisher.q
$ q subscriber.q
```

The publisher generates some random data and publishes it periodically on a timer.

The subscriber receives data from the publisher and displays it on the screen. You can modify the subscription request and the `upd` function of the subscriber as required. You can run multiple subscribers at once.
