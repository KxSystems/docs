---
title: How to optimize kdb+ performance
description: A measurement-first workflow for optimizing kdb+ latency and throughput across data layout, hardware, the operating system, and q code.
date: November 2026
author: KX Systems, Inc., a subsidiary of KX Software Limited
keywords: [q, performance, optimization, tuning, benchmark, latency, throughput, storage, memory, CPU, network, profiling]
---

# How to optimize kdb+ performance

_This page gives a measurement-first workflow for optimizing kdb+. Use it to define the workload, find the limiting resource, and decide whether to change the data layout, hardware, operating system, or q code._

A query on a partitioned database reads column files from storage through the operating system's page cache, processes the data on the CPU, and sends a result over the network. The slowest stage limits the query. Making another stage faster does not improve the result and can make it worse: compression consumes CPU to save I/O, and parallelism consumes more cores and memory bandwidth to reduce elapsed time.

q has no query planner that reorders constraints or rewrites an expression for you. It evaluates the query in the form you write, while individual primitives and partitioned queries can use internal optimizations. This makes measurement and the shape of the code important.

Use this order:

1. [Define the target and workload](#define-the-target-and-workload).
1. [Establish a repeatable baseline](#establish-a-baseline).
1. [Find the bottleneck](#find-the-bottleneck).
1. Use the evidence to change the [data layout](data-layout.md), [q code](code-optimization.md), [operating system](os.md), or [hardware](hardware.md). Prefer removing unnecessary work before adding capacity.
1. Repeat the same test, and verify latency and throughput under representative concurrency.

## Define the target and workload

"Make it faster" is not a measurable target. Decide which outcome matters before changing the system:

| Goal | Measure |
| --- | --- |
| Interactive query latency | Median and tail latency, such as p50, p95, and p99 |
| Query throughput | Queries or rows processed per second at a stated concurrency |
| Ingestion | Sustained rows or bytes per second, including logging and end-of-day work |
| Batch work | Completion time and whether it overlaps the next scheduled run |
| Resource efficiency | CPU time, peak resident memory, storage I/O, and network bytes per unit of work |

Optimizing one goal can hurt another. Giving one query every core can reduce its latency but lower the throughput of a server with many clients. Batching updates raises throughput but adds delay to each update. Record both the primary target and the limits that must not regress.

Build a representative workload with:

- production data volumes, types, cardinalities, skew, and order;
- the usual date ranges, symbols, columns, joins, and aggregations;
- the expected number of simultaneous clients and updates; and
- both frequently accessed data and data that is not already in the page cache.

## Establish a baseline

Keep the test conditions constant. Record the kdb+ version, command-line options, secondary-thread count, host type, storage and file system, data snapshot, and whether the data was warm or cold. Warm up code and data that are warm in production, run enough repetitions to expose variation, and check that every candidate returns the same result.

For an isolated expression, [read the timer](#time-an-expression). For an end-to-end service, measure at the client so that queueing, IPC serialization, network transfer, and result deserialization are included. Report a distribution or percentiles, not only an average: a good average can hide long pauses.

Change one variable at a time. Compare the result with the baseline and retain the change only if it improves the target without violating another limit.

## Find the bottleneck

Measure q and the operating system at the same time. A slow query with a busy CPU needs a different change from one whose CPU is idle while storage requests queue.

### Time an expression

[`\t`](../../basics/syscmds.md#t-timer) reports elapsed time in milliseconds. [`\ts`](../../basics/syscmds.md#ts-time-and-space) reports elapsed time and the bytes allocated by the calling thread:

```q
q)\ts:100 til 1000000         / total for 100 runs
9 8395184
```

The timer has millisecond resolution. Repeat a short expression with `\t:n` or `\ts:n` until the total is large enough to compare. Do not time console display as part of the expression unless display performance is the target.

The allocation number is not the retained size of the result. [`.Q.ts`](../../ref/dotq.md#ts-time-and-space) also returns the result, and is useful inside a function.

!!! warning "`\ts` reports the calling thread only"

    Memory allocated by secondary threads during [`peach`](code-optimization.md#peach) does not appear in `\ts` or the main thread's `.Q.w`. Measure the resident set of a parallel computation from the operating system. See [memory in secondary threads](../../ref/each.md#memory-in-secondary-threads).

### Check process memory

[`.Q.w`](../../ref/dotq.md#w-memory-stats) reports the memory statistics of the calling thread, including memory in use, heap size, peak heap size, the workspace limit, and mapped files:

```q
q).Q.w[]
used| 546992
heap| 67108864
peak| 67108864
wmax| 0
mmap| 0
mphy| 38654705664
syms| 925
symw| 43966
```

Use operating-system metrics for the total process, including secondary-thread heaps and resident mapped pages. See [memory management](../basics/memory-management.md#memory-utilities) for the meaning and limits of each q statistic.

### Profile a running process

To find hot q functions without stopping the process, sample its call stack from another q process with [`.Q.prf0`](../../ref/dotq.md#prf0-code-profiler). At the same time, use operating-system tools to identify the saturated resource:

| Resource | Linux tools | Evidence to look for |
| --- | --- | --- |
| CPU | `top -H`, `htop`, `pidstat`, `perf top` | One thread continuously busy indicates a serial limit; many busy cores indicate compute or memory-bandwidth work. |
| Memory | `vmstat`, `free`, `numastat -p` | Swap activity, major page faults, allocation failures, or remote NUMA memory. |
| Storage | `iostat -xz`, `pidstat -d`, `iotop` | Rising request latency and queue depth while throughput stops increasing. `%util` alone is not a reliable saturation measure for parallel devices. |
| Network | `sar -n DEV`, `ss -ti` | Link throughput, retransmissions, drops, or growing socket queues. |

Low CPU use is not proof that a process has spare capacity: it can be blocked on storage, the network, a lock, or another q process. Likewise, all cores being busy does not distinguish useful computation from memory stalls. Correlate several metrics over the same interval.

### Compare cold and warm reads

The first query on a column can fault pages in from storage. A repeated query can find the data in the operating system's page cache and run much faster. Measure both when both occur in production:

- **Cold or storage-backed latency** shows the cost of data that is not cached.
- **Warm latency** shows the cost of computation and memory access after the working set is resident.

To measure cold reads, remove the database's pages from the page cache before each run. The usual approach on Linux drops the page cache for the whole host:

```bash
sync; echo 3 | sudo tee /proc/sys/vm/drop_caches
```

This requires root access and evicts cached data for every process on the host, not only for the database under test. It is often more than a benchmark needs.

!!! danger "Use a dedicated benchmark host"

    Do not drop caches on a production or shared host. It evicts useful data for unrelated processes and can cause a large, immediate I/O load. Prefer a fresh benchmark instance or a data set larger than the available cache when you cannot isolate the host.

#### Evict only the files under test

GNU `dd` can ask the kernel to drop the cached pages of a single file. It needs no root access, only read permission on the file:

```bash
dd if="$file" iflag=nocache count=0 status=none
```

With `count=0`, `dd` reads no data and applies the advice to the whole file. Name the file with `if=`, not `of=`: `iflag` applies to the input file, and `of=` without `conv=notrunc` truncates the file to zero bytes.

To evict a whole database directory, run `dd` once per file:

```bash
find /path/to/db -type f -exec dd if={} iflag=nocache count=0 status=none \;
```

For a database with many files, run several `dd` processes in parallel:

```bash
find /path/to/db -type f -print0 |
  xargs -0 -P8 -I{} dd if={} iflag=nocache count=0 status=none
```

If [`vmtouch`](https://hoytech.com/vmtouch/) is installed, it does the same in one command and searches directories recursively:

```bash
vmtouch -e /path/to/db
```

The kernel discards only clean pages. Pages of a file that was written recently can still be dirty, that is, not yet written to storage, and they stay in the cache. Flush the files first, then evict them:

```bash
sync /path/to/db/2025.01.02/trade/*    # or sync -f /path/to/db for the whole file system
dd if="$file" iflag=nocache count=0 status=none
```

The kernel also keeps pages that a running process has memory-mapped. Close the q processes that have the database open, or restart them, before you evict.

To check the result, use `fincore` (from util-linux) or `vmtouch` to report how much of each file is still cached:

```bash
fincore /path/to/db/2025.01.02/trade/*
vmtouch /path/to/db
```

### Interpret the result

Use the evidence to choose the next page:

| Observation | Likely next step |
| --- | --- |
| Many partitions or columns opened for a selective query | Fix [partitioning, sort order, attributes, and column selection](data-layout.md). |
| Storage queueing on cold reads | Improve the [layout](data-layout.md#design-for-on-disk-queries), compression, storage, or page-cache capacity. |
| One core is busy | [Vectorize or remove serial work](code-optimization.md#vectorize), or split independent work safely. |
| Several cores are busy and scaling stops | Measure [memory bandwidth, storage, and thread scaling](code-optimization.md#thread-scaling). |
| Heap or resident memory spikes | Reduce intermediate results, copies, concurrency, or [secondary-thread working sets](code-optimization.md#limits-of-peach). |
| Requests wait behind a long query | Change the [concurrency architecture](code-optimization.md#concurrent-queries). |
| Large results saturate the connection | Aggregate on the server, return fewer columns or rows, and review [network and IPC](hardware.md#network). |
| Latency varies by CPU socket | Review [NUMA placement](os.md#numa). |

## Benchmark the system

Benchmarks answer different questions:

- **[`nano`](https://github.com/KxSystems/nano)** measures low-level CPU, memory, storage, and file-system operations from a q process. Use it to compare hosts and configurations.
- **[NYSE TAQ benchmarks](https://github.com/KxSystems/NYSETAQBenchmarks)** run representative financial queries on public TAQ data. Use them to compare query execution, attributes, and secondary-thread counts. KX publishes results at [benchmark.kx.com](https://benchmark.kx.com).
- **[STAC-M3](https://docs.stacresearch.com/m3)** is an audited industry benchmark for time-series analytics on market data. Its reports are useful when comparing complete hardware and storage solutions.

These benchmarks complement, but do not replace, the representative workload defined above. A configuration that wins a sequential scan can lose a selective, latency-sensitive query.

## Next steps

- Design the [data layout](data-layout.md): types, partitioning, sorting, attributes, segmentation, tiering, and compression.
- [Optimize q code](code-optimization.md): vectorize, parallelize, cache, and avoid unnecessary work.
- [Tune Linux and the BIOS](os.md) after measuring the host defaults.
- [Choose hardware](hardware.md): storage, memory, CPU, and network.
- Follow the [query performance guidelines](../querying/select.md#performance) for constraint order, columns, and attributes.
