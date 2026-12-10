---
name: roblox-scripting
description: Luau code for Roblox to a high bar - language, types, module and system design, performance, tests and the rojo toolchain. Use when writing, reviewing, typing, optimising or testing any Roblox script or module (client, server, shared, ui logic, gameplay systems), or setting up rojo, luau-lsp, selene, stylua, wally or lune.
---

# roblox-scripting

how to write luau for roblox. engine behaviour (services, client-server, remotes, streaming, physics, RunService) is in `roblox-engine`, load it with this skill. data stores, purchases and cross-server are in `roblox-platform`. playtest evidence is in `roblox-verify`.

## read when

- [luau.md](luau.md): before the first luau of a session. modern syntax, standard library, numbers, sorting and strings, errors, threads and yields, requires, old patterns to replace.
- [types.md](types.md): typing a public api, a class or a state machine, refining untrusted data, sharing api types between systems, or fighting the type checker.
- [performance.md](performance.md): a hot path (per frame, per projectile, per npc), a profiler number over budget, buffers, parallel luau, or before reaching for `--!native`.
- [design.md](design.md): cutting a system into modules, save-data ownership, dependencies between systems, folder layout, config, tutorials and experiments, dead code, placing a seam, naming things, recording a decision.
- [tooling.md](tooling.md): setting up or fixing rojo, sourcemaps, luau-lsp, selene, stylua, packages, lune, or when unsure whether code is edited on disk or in Studio.
- [testing.md](testing.md): deciding what to test and where (lune, Studio specs, playtest), the exploit tests, writing fakes.
- [artifacts/doors.md](artifacts/doors.md): before the first system in a project, or when unsure what the bar looks like in code. one small system written to it, client, server and shared.

## order of work

1. find where the code lives and who owns what. a `*.project.json` means the files on disk are the source: edit them there, never through Studio ([tooling.md](tooling.md)). read the repo's agent guide and, in a game, `systems.md` and `words.md` in the game notes. done when every save key, remote and shared value the change touches has a named owner module, or is marked new.
2. lock the interface before the insides: exported types, public function signatures, reason codes, the action enum, the config rows. done when a caller and a test could be written against it.
3. build the **tracer bullet**: the thinnest path that runs end to end, one action from input to render, run in Studio. done when its output shows the action arriving and the state changing. widen one behaviour at a time after that.
4. write the tests each behaviour needs as it lands ([testing.md](testing.md)). anything a client can reach gets its exploit tests.
5. run the check script, fix until it exits 0, then meet "done" below.

## the bar

- deep modules: a small public surface with lots of behaviour behind it. the door example has one `HandleState` call hiding every door kind.
- add an interface/adapter split when two real implementations vary across it (live vs in-memory datastore, a swinging and a sliding door). one implementation = plain module. add the split when the second one shows up.
- match the structure to the job:
  - projectile system: data in flat tables, one update loop, built for speed.
  - banking or economy: clear interfaces, validation, logging, locks against dupes, race handling, queues.
- logging on major branches and profiling labels on expensive paths, each behind an enable flag that defaults off.
- ui code meets the same bar: state lives apart from the view, screens are built from shared components (see `roblox-ui`).
- a dev who did not write it can read a module top to bottom once and say what it does. a slightly unusual layout is fine when it makes code easier to find: one shared enums module keeps names the same on both sides, even though everything depends on it.

## code rules

the short list. reasons and the rest are in [luau.md](luau.md) and [types.md](types.md).
- `--!strict` on every file. zero type errors and zero selene warnings before done.
- type every public function's parameters and returns. data from outside (remote args, saves, attributes) is `unknown` until refined.
- an api name not already used in this repo is looked up before it is written (`roblox-engine` references). a guessed method fails at runtime, not at review.
- `task.*` only. never `wait`, `spawn`, `delay`, `tick`, `getfenv`, `setfenv`, `loadstring`.
- generalized iteration (`for k, v in t do`), `if` expressions, string interpolation, compound assignment.
- every client number passes `math.isfinite` before a range check.
- expected failures return `(false, reasonCode)`. bugs `error` or `assert`. `pcall` only around calls that can fail for outside reasons.
- check first, change last: every refusal returns before the first write, and no yield sits between the first write and the last.
- config and enum tables are frozen data (`table.freeze`, no service calls) and the only home of their values. tuning numbers live there. a "must match" comment is a bug: import the value.
- `os.clock()` for durations, `workspace:GetServerTimeNow()` for times both sides compare.
- set properties before `Parent`. `Destroy` what you create. disconnect what you connect.

## design lenses in code

- depth layers: core logic (pure rules, no instances), service layer (owns state, talks to remotes and data), adapters (instances, ui, effects). dependencies point inward only.
- one focal point: each module has one main job and one main public function or a small set (`HandleState`, `TryPurchase`). if a module needs two paragraphs to explain, split it.
- leading lines: data flows one way (input -> validate -> apply -> replicate -> render). no module reaches backwards.
- rhythm: every module has the same shape (types, config, private helpers, public functions, Init/Start) and the same naming style.
- every light has a source: every state change has a cause, logged on major branches (who, what, why, from which remote).
- warm against cool: hot paths are tuned and profiled. cold paths (setup, menus, admin) are written for reading.
- landmark ring: a core system arrives with its supporting pieces planned: config rows, the remote and its validator, an admin command, a boot audit, tests, log lines (see `roblox-plan`).
- edges hold detail: the most code and tests go to boundaries: remotes, respawn, streaming in and out, data failure, player leaving mid-action, server shutdown.
- nature rules: behaviour comes from config tables (door kinds, weapon stats, spawn tables), so new content is data, not new code.
- level of development locks facts: public types and function signatures are locked before internals. changing a locked interface updates every caller and its tests in the same change.

## system structure

the rules every system follows. reasons, examples and the rest are in [design.md](design.md).
- systems never require each other directly. one entry script per side runs a loader that requires every module in a folder, errors on duplicate names and on children it cannot load, calls `Init(siblings)` on all, then defers every `Start`. tests pass fakes into `Init`.
- resolve siblings once in `Init` into typed locals. a missing sibling errors at boot. never look one up by string inside a method, `pcall` it or feature-detect it. a system needing more than ~6 siblings is several systems.
- each top-level save key has one owning system. others call its commands (`Wallet.Grant`, `Inventory.AddItem`) and never hold the raw save. dirty marking happens inside the owner. getters never write.
- one live code path per feature. tutorials, experiments and live events plug in through one seam (a gate the core asks by name, or a hook it exposes), never as branches in core.
- retiring code deletes it and every caller, config row, test and doc in the same change. git is the graveyard.
- one RemoteEvent per system. the first argument is a numeric action enum, and unknown actions are rejected. enum numbers never change once saved or sent. leave gaps per domain for growth.
- rules both sides need live in one shared module. the client uses them to gate buttons, the server re-runs them before changing anything.
- validators are pure functions (no instances) that return a reason code. they build a fresh record from known fields and never store the client's table ([types.md](types.md) has the shape).
- every scheduled callback (`task.delay`, tween completion) checks a run token or revision counter, so a stale timer cannot touch newer state or the next round. schedule at a deadline computed from authoritative state, never a sum of estimated delays, and never poll in a `task.wait` loop for a time already known.
- per-model caches use weak keys. per-player tables are keyed by the Player or UserId (never the name) and cleared on PlayerRemoving.
- size limits: a file past ~800 lines, a function past ~150, or a public api past ~20 functions is several modules. cut by verb or aggregate, not by the data touched.

## debug commands and audits

- admin and debug commands live in one folder per domain. each is a definition plus a thin server handler that calls the same public function gameplay uses and returns the result as text. handlers never write save data or reimplement a grant. one hook gates admin access.
- variants (rarity, all players, a target) are arguments to one command, not copies. mass commands require `confirm=true` and report per-player failures.
- commands double as test hooks: spawn an enemy, set a boss phase, fire a telegraph, grant an item.
- a boot audit checks authored config: referenced assets exist, every kind has a handler, required fields are present. one summary line, re-runnable from an admin command.

## tests

the short list. the matrix, fakes and where each test runs are in [testing.md](testing.md).
- test through public functions with known literal expectations, never internals.
- per function: normal, refused (assert the reason and unchanged state), edges. anything a client can reach also gets the exploit tests: hostile payloads, the same request many times in one frame, replays.
- pure modules run in lune with a fake clock on every change. instance-bound modules run as Studio specs in a playtest.
- test money, trade, purchase and save code first. migrations are numbered pure steps with before and after tests.
- every new test is seen failing once. a test that would not fail when the feature breaks is deleted, and so are smoke tests, tests for removed features and recomputed expectations.

## comments

comments state intent, gameplay context, or TODOs. the code says what it does, so a comment says what it is for.
- one short header per module and per public function that is not obvious: what it is for, how callers use it, what it returns on failure.
- inside a function, comment only the line a reader would want to "fix": a deliberate order, a workaround, a rule from the design.
- comments describe the code as it is now, and change in the same edit as the code. history ("used to", "previously", "was:") lives in commits.
- name where a derived number is computed instead of copying it into prose, and leave file paths out of headers: both go stale when the code moves.

## decisions

hard-to-reverse, surprising choices with a real alternative (wire format, save format, data library, who owns hit detection) go in `docs/game/decisions.md` as one line: date, decision, why. see [design.md](design.md).

## done

done = every line below, each with its evidence:
- the check script ([artifacts/check.sh](artifacts/check.sh), or the repo's own) exits 0: format, lint with zero warnings, structure, types with zero errors, lune tests, rojo build. its last lines are pasted.
- Studio specs pass in a playtest: `TESTS passed=N failed=0`.
- a playtest per `roblox-verify` with the output read on every side the code runs: zero errors, every warning explained.
- every function a client can reach has its exploit tests ([testing.md](testing.md)).
- debug prints, test hooks and temporary bypasses are removed, and debug and profile flags default off.
- in a game with game notes, the system's row in `systems.md` (save keys, entry points, folder) matches the code.
- the report uses the `roblox-verify` status word that is true, and goes to the orchestrator with the evidence.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/doors.md](artifacts/doors.md): one small system written to the bar: shared config, server state, client drawing
- [artifacts/module-template.luau](artifacts/module-template.luau): module shape with debug logging and profiling labels behind flags
- [artifacts/typed-class.luau](artifacts/typed-class.luau): typed class from setmetatable, explicit self, frozen defaults, Destroy cleanup
- [artifacts/system-loader.luau](artifacts/system-loader.luau): Init(siblings) then deferred Start for every system in a folder, marks the folder Started
- [artifacts/definition-audit.luau](artifacts/definition-audit.luau): boot audit of config rows: assets, handlers, required fields
- [artifacts/bench.luau](artifacts/bench.luau): micro benchmark that alternates cases and reports medians, in Studio or lune
- [artifacts/check.sh](artifacts/check.sh): one command for format, lint, structure checks, types, lune tests, rojo build, whitespace
- [artifacts/studio-tests/TestRunner.luau](artifacts/studio-tests/TestRunner.luau): in-Studio runner for `*.spec` modules, run through execute_luau, one summary line
- [artifacts/studio-tests/Bank.spec.luau](artifacts/studio-tests/Bank.spec.luau): example spec: public-function tests, a race test and a bad-data test
- [artifacts/lune/harness.luau](artifacts/lune/harness.luau): run pure modules in lune with a fake clock and a tiny test runner
- [artifacts/lune/example.test.luau](artifacts/lune/example.test.luau): example lune tests for a module with timers
