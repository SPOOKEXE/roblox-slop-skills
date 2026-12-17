# Placement: CPU, GPU, threads

## First question: does it decide, or is it only shown?

- **Decides** (gameplay, physics that scripts read, anything saved, replicated or replayed): CPU, fixed tick, same answer for any worker count. It never reads a GPU result, because those arrive late and differ by vendor, and a server may have no GPU.
- **Only shown** (debris, cloth nobody touches, particles, clouds, far crowds): a GPU candidate.

## Residency table

One row per piece of data. This is the question the user kept raising ("as much resident on the gpu as we can... only send updates"), so answer it before slices.

| column | rule |
|---|---|
| lives | one home; every other copy is a cache with a version |
| who marks change | the writer, at the write. Finding changes by comparing costs the full read: 82 % of 5,115 refreshes a frame copied nothing, 74 MB moved for 5 to 6 changed |
| crosses | bytes and calls a frame, still scene and busy scene. Target for a still scene: 0 |
| upload trigger | changed rows, coalesced, into a ring sized for frames in flight |
| comes back | nothing, or a bounded list read late with a count of what was lost |

## GPU

Plan all of these, or leave it on the CPU:

1. **The whole chain moves**: input, work, draw from the same buffer, no readback between. Half a chain pays the bus twice. Device bodies drawn from the simulated buffer: 100,000 at 1.3 ms falling, 6.4 piled.
2. **A threshold with hysteresis.** There is a fixed host cost (about 0.5 ms for a cloth group). Enter at N, leave at N/2. Batch small groups.
3. **GPU-driven counts**: cull and count on the device, indirect dispatch and draw; cells by counting sort; sleeping things cost nothing.
4. **Never wait.** Readback and timestamps are polled; results carry the frame they belong to. Give up after a set number of frames, counted.
5. **Back pressure**: frames in flight, allocations a frame (0 once warm), resizes a frame, and what an uncapped headless run does. One grew 2 GB a second; another put 794 command buffers in flight.
6. **Overlap is proven, not assumed.** "Async eligible" on a backend with one queue is serial. Say which queue, and show it in a capture.
7. **Passes**: what ends a render pass, which barriers order nothing, whether early depth survives (losing it cost 1.5 to 2 fps).
8. **A CPU path** for no GPU, and the check that both agree within a stated tolerance.

Techniques to weigh for a use row, each with its gate: indirect draws (many draws from few pipelines), two-phase occlusion culling (high overdraw, stable camera), meshlets (dense meshes, supported hardware), virtual textures (memory bound), half resolution with depth-aware upsample (low-frequency effects; the user likes both levels as options), temporal reuse (needs motion vectors and a reset rule). Check what the repo's graphics API exposes first; a plan once wanted hardware ray tracing that its layer did not offer.

## Threads

- **Remove, remember, batch, then move.** In the mod project threads took a third of the work off the main thread; not repeating work gave 4 to over 100 times.
- **Grain is time, not rows**: below about 30 us of serial work, run inline. Memory-bound loops stop near 1.3 times at any count.
- **One owner of the pool per moment.** Nested parallel loops inside lanes ran serial while 22 workers idled. Name which level splits.
- **Start with fork-join where the caller helps.** Nothing else runs meanwhile, so no snapshot is needed; 58 lines were enough for a whole mod. Build jobs that outlive a tick when the first one needs it.
- **Before two of anything**, list the state that exists once, and how often two items touch the same page, pool or lock.
- **Locks hold only a copy.** Do the work before taking it. Per-thread data sits on its own cache line: shared lines made a 4.4 ns append cost 170 to 250.
- **Waits are work too**: many short wakes cost more than the jobs. Measure wait, run, and time without a processor apart.

### Async work that outlives a tick

1. **Snapshot** on the owner: copy only what is needed, with its version.
2. **Compute** on a worker: no live objects, no locks the owner can hold.
3. **Publish** to a bounded queue. Full: the caller takes the plain path, counted.
4. **Apply** on the owner, inside a time budget, in request order, after checking the version. Stale: drop or retry, counted.

The owner polls state and never waits. Suspension (save, shutdown, reload) is honoured by each worker. Show per job: queue depth, wait, run, stale rate.

### Determinism

Bodies write only their own range; results join in serial order; ties break by a full order; budgets charge the same at any worker count. Gate: a state hash equal at 1, 3 and all workers.

## Layout

Structure of arrays by what is read together; dense indexes with generation handles; dirty bits or version per chunk; no allocation in a tick once warm. SIMD is planned only where data already lies in lanes, or the conversion is in the price.
