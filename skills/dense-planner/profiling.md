# Profiling

What the user asked for, in their words: "only count what we need then we'll compute averages and whatnot on a separate thread", "a simple counter", "timestamps so we can order". This file is how that ends up working, after several versions that did not.

## Use the repo's own first

Extend the profiler that exists. Two sets of timing code disagree. Only with none, start from [kit/probe.hpp](kit/probe.hpp) (C++), or port its shape; in this user's repos `defer.rs` and `timeline.rs` (victory-fork, Rust), `HookRing.hpp`, `Hooks.hpp`, `FrameGraph.hpp` and `Occupancy.hpp` (atomic-game-engine, C++), and `src/Profiler` (EverythingOptimisations, C#) are the worked forms.

An outside profiler (perf, Tracy, RenderDoc, a vendor tool) comes on day one. Your own is for what those cannot see: bytes, repeats, owners, ticks, queues.

## Automatic means: hook the dispatch points

Instrument the few places all work already passes through, and each system is measured with no code of its own:

| dispatch point | gives |
|---|---|
| scheduler or system runner | time and count per system |
| job dispatch | wall, busy, longest, join, time without a processor, per call site |
| allocator | live, churn, per scope |
| upload, download, draw submission | bytes, calls, repeats, GPU time per pass |
| packet write and read | bytes and count per type, per peer |
| lock and wait wrappers | who waits, for whom |
| asset and cache lookups | hit, miss, evict |

A new system registers to run, so it appears by itself; one with no category fails a check. A fixed scene command writes the numbers as JSON and compares **work counts** against a stored baseline, so a regression is found by a command, not by a person. Counts make a stable gate on a busy machine, times do not.

Third-party or closed code: intercept instead (patches, wrapped function tables). Off means no patch at all. Refuse to patch when the target's fingerprint changed or another patch rewrites it, with the reason shown. Guard against inlining, which makes a patch silently never run. A fired counter at zero in its own scene means it is not working.

## Capture: in this build order

Each step was much cheaper than the next is useful. Stop when the question is answered.

1. **Counters, always on.** Plain per-thread adds, no lock, no clock. Exact.
2. **Frame and machine line.** Frame time, a counter snapshot and the machine's load, as one JSON line each 100 ms from a low priority thread. Scripts sum and compare them later, across runs.
3. **One-frame time line**, CPU and GPU on one axis, waits included, with an "unexplained" row. It settled in minutes what cost tables had not.
4. **Sampled time.** A site over about 500 calls a frame is counted each time and timed 1 in N, N a power of two that adapts, the pick random so it cannot beat with the loop. The weight travels with the record.
5. **Full spans** only for stage-level work, or in a window someone asked for.
6. **Rings**: each thread writes small fixed records (16 to 24 bytes) to its own single-writer ring; a drain thread does sums, quantiles, text and files.

Counting gave the large saving, not deferring: 16.7 ms a frame, then 7.5 to 11.8 with 1 in 16, then 4 to 5.5 with counters; the rings added almost nothing after that. Work out bytes a second before keeping raw records: three seconds of one capture was 85 MB a second, so sums were kept instead.

GPU time: timestamps in one command list of N, read only when ready, in their own buffer, never placed on the CPU axis at a made-up time. A pair at each pipeline change drained the card about 3,000 times a frame and added 6.7 ms. Keep one run with the meter off as the truth.

## Contract

- **Off** costs one relaxed load and a branch; no clock, memory or thread. **On** stays within 1 % of the frame. Both are gates, measured, and each report prints the profiler's own cost. One project believed "at most 5 %" and measured 25.
- **Defaults are off** in anything that times. A trace left on by default sat in 53 runs.
- **Bounded, never waits.** Full: drop, count, show the count. Say how old a reading is. Tests get a synchronous flush.
- **Read to report.** Nothing steers by it. Gate: same state hash with capture on and off.
- **Owned values**: names, numbers, copies. A field not measured says so; it is never 0.
- **Hook at stage edges**, counts in bulk, none inside an inner loop.
- Each consumer has its own mask, so one leaving does not switch off another. Fault-injection hooks are compiled out of release.
- Every label gives unit, window, and **summed over threads** or **wall**.

## Self checks

Every profiler in the source projects lied, some for weeks. A plan whose numbers come from one starts here: pairs that must agree, checked in each report.

| pair | catches |
|---|---|
| spans + idle + unexplained = frame | lost tails, double counts |
| dropped = 0, or shown beside the figure | a full buffer hid half of one cost |
| busy time of a thread ≤ its processor time | waits and sleep counted as work |
| sampled estimate ≈ exact counter | one kind read 10 times too high |
| parts ≤ parent | overlaps, wrong window |
| worker time apart from owner time | one tick shown as 1,100 ms, really 2 |
| links of the chain = item's total | clock drift made a false 6 ms gap |
| A/A run: equal | noise read as effect |
| a planted 5 ms sleep tops the list, right owner | the whole path, end to end |
| startup left out of steady figures | one boot frame ranked as steady cost |

A test that could not run says "skipped". Tests that "passed" in 0.00 s with no GPU hid real faults twice.

## In the plan

Name the counters each slice must move, the dispatch points, the report command, the cost gates, the self checks that apply, and the one planted fault. Set coverage too: share of the tick covered by spans (95 % is reachable).
