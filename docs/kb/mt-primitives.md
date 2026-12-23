---
title: Multithreaded primitives, implicit parallelism and improved performance in kdb+ | Knowledge base | Documentation for q and kdb+
description: kdb+ primitives implicitly use opportunities for parallel processing, so some existing q code runs significantly faster.
author: Pierre Kovalev
date: March 2020
keywords: kdb+, multithreaded, parallel, peach, primitives, q, threads
---
# :fontawesome-solid-bolt: Multithreaded primitives

To complement existing explicit parallel computation facilities ([`peach`](../ref/each.md)), kdb+ 4.0 introduced implicit, within-primitive parallelism. It is able to exploit internal parallelism of the hardware: in memory, with modern multi-channel memory architectures, and on disk, for example by making use of SSD internal parallelism.

```q
/ count words, in-cpu cache
q)a:read1`:big.txt;st:{value"\\s ",string x;value y}
q)f:{sum 0b>':max 0x0a0d0920=\:x}
q)(s;r[0]%r;r:st[;"\\t:100 f a"]each s:1 4 16 32)
1    4   16  32 / threads
1    4.1 8.3 11 / speedup
1082 262 131 95 / time, ms
```

## Supported primitives

The following primitives use multiple threads where appropriate:

```txt
atomics:   abs acos and asin atan ceiling cos div exp floor
           log mod neg not null or reciprocal signum sin sqrt
           tan within xbar xexp xlog + - * % & | < > = >= <= <>
aggregate: all any avg cor cov dev max min scov sdev sum svar var wavg
lookups*:  ?(Find) aj asof bin binr ij in lj uj
index:     @(Apply At) select .. where delete
misc:      $(Cast) #(Take) _(Drop/Cut) ,(Join) deltas differ distinct
           next prev sublist til where xprev
           select ... by**
```

\* For lookups, only the probe phase (the work on the right-hand side) is parallelized.
<br>
\** Internally, but aggregate functions other than `count`, `sum`, `min`, `max`, and `avg` execute single-threaded.


## Practicalities

Multithreaded primitives execute in the same secondary threads as `peach`, and similar limitations apply. The system command [`\s`](../basics/syscmds.md#s-number-of-secondary-threads) controls the maximum number of threads.

!!! tip "Launch q with the [`-s`](../basics/cmdline.md#-s-secondary-threads) command-line option to allow primitives to multithread."

Since 4.1, a multithreaded primitive uses the secondary threads also when it is called inside [`peach`](../ref/each.md): threads that are idle pick up its work through the same work-stealing scheduler. For example, with `v:100000000?10000`, `max v` and `{max x} peach (0#0; v)` take about the same time. Before 4.1, a multithreaded primitive inside `peach` ran on a single thread.

To keep overhead in check, the number of execution threads is limited by the minimum amount of data processed per thread. This is in the order of 10<sup>5</sup> vector items, depending on the primitive.

```q
q)a:100 1000000#0;b:2000 50000#0;
q)system"s 2";system each("t a+a";"t b+b")
85 169
q)system"s 0";system each("t a+a";"t b+b")
170 173
```


## Performance

Many q primitives issue lots of reads and writes to memory for relatively little compute. For example, for sufficiently large `a`, `b`, and `c` in

```q
a+b*c
```

both `+` and `*` would read and write from/to slow main memory, effectively making the entire computation memory bandwidth-bound. Depending on system architecture, bandwidth available to multiple cores can be much higher, but this is not always the case. Total aggregate bandwidth of a single CPU is proportional to number of memory channels available and memory speed. For example, one socket of a cascade-lake based machine has 6 memory channels of 2666MT/s RAM, which translates to practically attainable 110GB/s, almost 6 times the typical single-core bandwidth of <20GB/s. On a typical laptop with dual-channel memory, all-core bandwidth is at most 1.5× of single-core and common kdb+ operations are not expected to benefit from implicit parallelism.

It is therefore important to make sure your memory setup is optimal. A tool like [Intel MLC](https://software.intel.com/en-us/articles/intelr-memory-latency-checker) can help with comparing different RAM configurations.

In a multiple-socket system, under NUMA, non-local memory access is much slower. kdb+ is not NUMA-aware, and decisions of memory placement and scheduling across sockets are left to the operating system. That prevents scaling out to multiple sockets, and performance can fluctuate unpredictably. If possible, restrict the working set to a single socket by running q under `numactl --preferred=` or even `--membind=`.

## Peach and implicit parallelism

Since 4.1, parallelism nests: a `peach` inside a `peach`, or a multithreaded primitive inside a `peach`, can use the secondary threads, and a work-stealing scheduler lets idle threads take tasks from busy ones. Earlier versions pre-allocated a chunk of work to each thread, and parallelism was single-level: a computation had to choose one axis to parallelize, implicitly with multithreaded primitives or explicitly with `peach`. See [peach and parallel processing enhancements](../releases/ChangesIn4.1.md#peachparallel-processing-enhancements), and [work stealing](../learn/performance/code-optimization.md#work-stealing) for how to use it.

Within-primitive parallelism still has the advantage that it avoids the overhead of splitting and joining large vectors. For simple functions, direct execution can be much faster than [`.Q.fc`](../ref/dotq.md#fc-parallel-on-cut):

```q
q)system"s 24";a:100000000?100;
q)\t a*a
28
q)\t .Q.fc[{x*x};a]
130
```

However, the vectors must be large enough to benefit. Nested structures and matrices still need hand-crafted `peach`. Well-optimized code already making use of `peach` is unlikely to benefit.
