# performance

hot paths (per frame, per projectile, per npc, per packet) are tuned and measured. cold paths (setup, menus, admin) are written for reading. budgets live in `roblox-verify`.

## measure first

no optimisation without a number before and after, taken the same way.
- MicroProfiler (Ctrl+F6, or the dev console on a device): where the frame goes. wrap each system's per-frame work in `debug.profilebegin("Combat.Step")` / `debug.profileend()` so it shows as a named bar. labels are fixed strings (a built string allocates every frame), and every `profilebegin` has a `profileend` on every path, including early returns.
- Script Profiler (dev console): cpu time per function, recorded for Client or Server. it samples at 1 kHz by default, so pick 10 kHz for short functions. native functions show `<native>`.
- Luau heap (dev console): memory snapshots. take one, run a round (join, play, leave), take another, compare. `debug.setmemorycategory("Inventory")` at the start of a system's thread files its allocations under that name.
- micro benchmarks: [artifacts/bench.luau](artifacts/bench.luau) runs two versions alternately with warmup and reports medians. pure code can run it in lune, engine code in a Studio playtest. final numbers come from a playtest, never the edit-mode command bar.

## fix the algorithm first

- events over polling: react to `Changed`, attribute signals, `CollectionService` tags or a state change instead of checking every frame.
- constraints over loops: a part kept at a fixed offset from another (a marker above a head, a held item) is welded or attached (`WeldConstraint`, `RigidConstraint`, an `Attachment`, a `BillboardGui` adornee), not moved every frame.
- one ordered step: per-frame systems that read each other's output run from one shared step with fixed priorities (movement drivers, then animation state that reads their speed, then camera), or `RunService:BindToRenderStep` priorities on the client. separate Heartbeat connections run in no promised order.
- one Heartbeat connection per system that loops over its entities, never one connection per entity.
- spatial lookups (a grid or `GetPartBoundsInRadius`) over all-pairs distance checks.
- spread work across frames: update a quarter of the npcs each frame, recompute paths on a timer, not on every step.
- the frame events (`RunService.PreAnimation`, `PreRender`, `PreSimulation`, `PostSimulation`, `Heartbeat`) fire every frame. expensive work tied to them without a rate limit repeats every frame; put it on an accumulator or an event.
- cache what does not change: service references at the top of the module, instance references once (not `FindFirstChild` per frame), config rows by id.
- the biggest bar in the MicroProfiler first. leave cold code alone.

## hot path rules

- no allocation per frame per entity: no new tables, closures or strings in the loop. reuse a scratch table with `table.clear`, hoist closures out of the loop, preallocate arrays with `table.create(n)`.
- pool instances that spawn often (projectiles, hit markers, damage numbers): reparent and reset instead of `Instance.new` and `Destroy`.
- `Vector3` is a value type and its math does not allocate. `CFrame` math allocates a new object each operation. do vector math in the loop and build the `CFrame` once at the end.
- instance property reads and writes cost far more than table reads. read a property into a local once per frame, keep simulation state in tables and write to instances once.
- move many parts with `workspace:BulkMoveTo(parts, cframes)` instead of setting `CFrame` part by part.
- build a table with all its fields in one constructor and keep the same fields for its whole life. do not mix array and dictionary use in one hot table.
- `__index` points at the class table, not a function, so method lookups stay cached.
- string building in a loop: collect pieces in an array and `table.concat` once, or write into a buffer. `..` in a loop copies the whole string every time.
- call builtins by their full name (`math.floor(x)`). they are already fast paths, and a local alias gains nothing. `getfenv`, `setfenv` and `loadstring` turn those fast paths off for the whole script.
- an `assert` with a built message (`` assert(ok, `bad cell {x},{y}`) ``) builds that string on every call, pass or fail. in a hot loop write `if not ok then error(...) end`, so it is only built on failure.
- attributes and remotes carry changes only, at a fixed rate, batched (see `roblox-engine`). a per-frame write replicates every frame.

## numbers and packed data

- integer-valued math stays exact up to 2^53. use `//` and `%` instead of `math.floor(a / b)`.
- flags: `bit32.band`/`bor`/`btest` on one number instead of a table of booleans.
- big grids, voxel data, replays and save blobs go in a `buffer` (one byte per cell with `writeu8`, bit-packed with `writebits`). far smaller than a table of tables, and a buffer sent through a remote costs about its byte length.
- write fixed-size fields at fixed offsets. keep the layout (offsets, sizes, a version byte) in one module next to its encode and decode functions, with a lune round-trip test.

## native codegen

- `--!native` on line 1 compiles every function in a script to machine code. `@native` before a function compiles only that function, and not the functions defined inside it. it runs on the server, and on the client only on Android devices: everywhere else the same code is interpreted, so client hot paths cannot lean on it.
- good fits: numeric loops, buffer work, vector math, procedural generation, grid pathfinding, custom physics or hit checks.
- poor fits: code that mostly calls roblox apis, cold code, every script "just in case". native code costs compile time at server start, memory, and counts against a per-experience size limit.
- annotate parameters, especially `Vector3` ones. without types the compiler guesses table and adds checks.
- things that drop a function back to the interpreter: `getfenv`/`setfenv`, calling a typed function with the wrong type, a breakpoint inside it.
- measure with and without in the Script Profiler. `debug.dumpcodesize()` in the command bar (server view) lists native code size per script against the limit.

## parallel luau

for heavy work that splits into independent pieces: many npc paths, chunk generation, batches of raycast checks. it costs a restructure, so reach for it after the algorithm and the hot path rules, with a profiler number that still misses budget.
- scripts run in parallel only under an `Actor`, and only after `task.desynchronize()` or inside a `signal:ConnectParallel(...)` callback. `task.synchronize()` returns to the serial phase.
- in the parallel phase, read and compute only. writing instance properties and calling most engine methods is blocked: each api member has a thread safety tag in the reference, and no tag means unsafe. collect results, `task.synchronize()`, then write.
- `require` is not allowed while desynchronized. require everything at the top, in the serial phase.
- actors share nothing. send work in with `Actor:SendMessage(topic, ...)`, received by `BindToMessage` or `BindToMessageParallel`, and share big data through a `SharedTable`.
- cut actors by unit of work (one per npc, one per chunk worker). more small actors balance across cores better than a few big ones, and a long unyielding job still stalls the frame even in parallel.

## memory

- leaks come from connections never disconnected, per-player tables never cleared on leave, and caches with strong keys on instances. use a cleanup object per owner and weak-keyed caches.
- a connected callback, and everything it references, is never collected while connected. it ends by `:Disconnect()`, by destroying the instance that owns the event, or by destroying the script.
- `playerInfo[player]` style tables are removed on `PlayerRemoving`. `Workspace.PlayerCharacterDestroyBehavior` destroys player objects and characters after leaving (`roblox-engine` performance.md).
- `Destroy()` what you create. a destroyed instance still held in a table stays in memory.
- check with heap snapshots after several join and leave cycles. memory that only grows is a leak.
