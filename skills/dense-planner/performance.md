# Performance

For the **faster** branch and the optimisation rounds. Order matters: most lost time in the source projects came from building a speed-up before finding out whether the thing it sped up was being waited for.

## Order of work

1. **Reproduce the user's number** in the user's setting (windowed, their scene, their build type). Two headless sets read 4 ms for a lag the user saw at 24.8; fixes built on those were guesses. Not reproduced means no fix yet.
2. **Check the scene is correct.** A bug that kept parked bodies falling was 17 % of one tick.
3. **Audit the profiler** (self checks in [profiling.md](profiling.md)).
4. **Read what is stored.** Old timelines answered "why are slow frames slow" with no new run.
5. **Find the limiting side** by a switch that moves one side only, such as resolution. A side's own meter cannot prove it.
6. **Follow the chain**: one work item from request to result, with its wait and run time at each link. Include an "unexplained" row and split that first.
7. **Price the ideas** (below), then build the best one alone, then measure, then price again.
8. After each fix that lands, retest ideas dropped earlier: the limit has moved.

## Seven questions, in this order

Nearly every large confirmed win was an early answer. Threads, SIMD and GPU come last.

| # | ask | fix | seen |
|---|---|---|---|
| 1 | Is the answer the same as last time? | keep it, keyed on a version that is stable | skipped unchanged stores: 10.6 to 0.002 ms |
| 2 | Does anyone need it now, or at all? | drop it, or do it on demand | unused tree: frame 176.8 to 102.1 ms |
| 3 | Is it found by scanning? | index, sorted range, bitset | 12,887 checks, 278 distinct: up to 150 s to 4-5 s |
| 4 | Is it sent, copied or drawn again unchanged? | send changed rows, one shared packet | position upload 22.6 to 2.3 MB/s |
| 5 | Is someone waiting on a timer, a poll, or one slow item? | signal, reorder, let others pass | crate label 115 to 13-16 ms |
| 6 | Does the producer see its own backlog? | bound the queue, shed old, stop catch-up steps | 1.7 to 13.4 ticks a second at 256 players |
| 7 | Only then: other thread, SIMD, GPU | [placement.md](placement.md) | a third of the main thread's work moved |

Cost should follow what changed, not what exists.

## Pricing an idea

One row each, before code:

| idea | counter or span | size today | most it can give | link of the chain it shortens | what waits next | kill number |
|---|---|---|---|---|---|---|

- Most it can give = span share times the best believable speedup, less conversion cost. Under the error you can measure: drop it now, with the number.
- Not on the chain: say so. Page faults went from 430 to 10 a frame and the frame did not follow. A submit thread went from 39 to 10 % busy and the frame got slower.
- For a cache: count repeats first. For threads: count items that collide, and list state that exists once. For the GPU: count bytes and the fixed cost.
- List suspects, not a build list. In the best run half the planned items were dropped with a number, and most of the big wins were not on the first list.

## Measuring

- **A/A first.** Two runs with the same settings. Their distance is the smallest effect a pair can show.
- **Load-proof numbers first**: instructions, counts, bytes, calls. They hold on a busy machine; times do not. Each processor taken by other programs cost 4.9 % of one frame.
- **On and off inside one process** when the switch can act live: off, on, on, off, so drift cancels. Several switches at once, each with its own pattern, beat one run a switch.
- **Otherwise five paired runs**, interleaved, mean with lowest and highest, and p99. That is the size the user asked for; a longer protocol annoyed them and found no more.
- **Mean for frame rate.** Medians hid 5 ms. Say "no effect past ±x %", never "no effect".
- **The fast path must be shown to run**: its counter moves, its output hash matches, someone looked at the picture. Two shortcuts shipped that never ran outside tests.
- **Name** preset, backend, scene, size, settings beside each number. Debug builds misplace cost by 30 to 80 times; rank in optimised ones.
- **Record and replay**: capture real inputs of a few frames, run them through the real code, demand the same bytes. Instructions repeat within 0.3 % where game runs spread 40 %; 28 switches were raced in 35 minutes. Plan it in the first slices when a run takes over a minute. Its mix differs from the product, so confirm winners there.
- **Time box.** By the third failed theory, stop, read the history, and consider designing the fault away.

## Techniques: when they paid, when they lost

| technique | paid | lost |
|---|---|---|
| precompute into a texture or table | about 100 dependent reads a sample: 20 to 0.24 ms | |
| skip by version | stable key | key moved every tick, never hit |
| incremental structure | few movers: 3 to 0.1 ms at 200 | all move: 45.7 to 49.2 ms; 5 to 40 % changing cells cost the same as the rebuild |
| batch insert | one merge: 10.7 to 5 ms, with 5 times the rows | row by row into a sorted set: 10.7 to 43 ms |
| workers | over about 30 us of serial work, even split: 87.5 to 69 ms | short or uneven; command recording 6.7 to 11.2 ms |
| cheaper dispatch | many small dispatches: 69 to 46.8 ms | |
| SIMD | data already in lanes: 1.36 to 0.12 ms with a skip | pack and unpack: 19.4 to 21.7 ms; gathers: 200 to 247 ns |
| GPU simulation | over 1,024 particles, only shown: 10.5 to about 1 ms of host time | small groups: fixed 0.5 ms each |
| GPU batched queries | 65,536 a batch, late answer fine: 30 against 4.4 million rays a second | an answer needed this tick |
| smaller GPU state | | 246 against 249 MB, same time: work buffers dominate |
| GPU-resident bones | | 53 % fewer uploads, still 210 to 184 FPS |
| profile-guided build | 14 % of own threads' time | either half alone: 0 to 4 % |
| work before the lock, not under it | 3.4 to 0.6 ms | |

Numbers are from one machine and three projects: use them for direction, and probe your own case.

## The rejected table

Each loser is kept: idea, number, reason, what would reopen it, and the design it was tried on. Verdicts go stale both ways: one switch lost because of a one-line bug and later became a default; another won and was costing 2 fps four days later.
