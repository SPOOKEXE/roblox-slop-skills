---
name: roblox-scripting
description: Write Roblox Luau code to a high bar, the home for language, types, performance, module design, project tooling and tests. Use when writing, structuring, typing, optimising, testing or reviewing any Roblox script or module (client, server or shared), including ui logic and gameplay systems, or when setting up rojo, luau-lsp, selene, stylua or lune.
---

# roblox-scripting

how to write luau for roblox. engine behaviour (services, client-server, remotes, streaming, physics, RunService) is in `roblox-engine`, load it with this skill. data stores, purchases and cross-server are in `roblox-platform`. playtest evidence is in `roblox-verify`.

## read when

- [luau.md](luau.md): writing any luau. modern syntax, standard library, numbers, errors, threads, requires, old patterns to avoid.
- [types.md](types.md): typing a public api, a class or a state machine, handling untrusted data, or fighting the type checker.
- [performance.md](performance.md): a hot path (per frame, per projectile, per npc), a profiler number over budget, buffers, or before reaching for `--!native`.
- [design.md](design.md): cutting a system into modules, save-data ownership, dependencies between systems, folder layout, config, tutorials and experiments, dead code, placing a seam, naming things, recording a decision.
- [tooling.md](tooling.md): setting up or fixing rojo, sourcemaps, luau-lsp, selene, stylua, packages, lune.
- [testing.md](testing.md): deciding what to test and where (lune, Studio specs, playtest), and writing fakes.

## the bar

- build for the future: modular, expandable, readable in one pass.
- deep modules: a small public surface with lots of behaviour behind it. the door example has one `HandleState` call hiding every door kind.
- add an interface/adapter split when two real implementations vary across it (live vs in-memory datastore, two door kinds). one implementation = plain module. add the split when the second one shows up.
- profiling labels and logging on expensive paths, each behind an enable flag.
- match the structure to the job:
  - projectile system: data in flat tables, one update loop, built for speed.
  - banking or economy: clear interfaces, validation, logging, locks against dupes, race handling, queues.
- ui code meets the same bar: state lives apart from the view, screens are built from shared components (see `roblox-ui`).

## code rules

the short list. reasons and the rest are in [luau.md](luau.md) and [types.md](types.md).
- `--!strict` on every file. zero type errors and zero selene warnings before done.
- type every public function's parameters and returns. data from outside (remote args, saves, attributes) is `unknown` until refined.
- `task.*` only. never `wait`, `spawn`, `delay`, `tick`, `getfenv`, `setfenv`, `loadstring`.
- generalized iteration (`for k, v in t do`), `if` expressions, string interpolation, compound assignment.
- every client number passes `math.isfinite` before a range check.
- expected failures return `(false, reasonCode)`. bugs `error` or `assert`. `pcall` only around calls that can fail for outside reasons.
- config and enum tables are frozen data (`table.freeze`, no service calls) and the only home of their values. tuning numbers live there. a "must match" comment is a bug: import the value.
- set properties before `Parent`. `Destroy` what you create. disconnect what you connect.

## design lenses in code

- depth layers: core logic (pure rules, no instances), service layer (owns state, talks to remotes and data), adapters (instances, ui, effects). dependencies point inward only.
- one focal point: each module has one main job and one main public function or a small set (`HandleState`, `TryPurchase`). if a module needs two paragraphs to explain, split it.
- leading lines: data flows one way (input -> validate -> apply -> replicate -> render). no module reaches backwards.
- rhythm: every module has the same shape (types, config, private helpers, public functions, Init/Start) and the same naming style.
- every light has a source: every state change has a cause, logged on major branches (who, what, why, from which remote).
- warm against cool: hot paths are tuned and profiled. cold paths (setup, menus, admin) are written for reading.
- landmark ring: a core system arrives with its supporting systems planned (see `roblox-plan`).
- edges hold detail: the most code and tests go to boundaries: remotes, respawn, streaming in and out, data failure, player leaving mid-action, server shutdown.
- nature rules: behaviour comes from config tables (door kinds, weapon stats, spawn tables), so new content is data, not new code.
- locked facts: public types and function signatures are locked before internals. changing a locked interface updates every caller and its tests in the same change.

## system structure

- systems never require each other directly. one entry script per side runs a loader that requires every module in a folder, errors on duplicate names and on children it cannot load, calls `Init(siblings)` on all, then defers every `Start`. tests pass fakes into `Init`.
- resolve siblings once in `Init` into typed locals. a missing sibling errors at boot. never look one up by string inside a method, `pcall` it or feature-detect it. a system needing more than ~6 siblings is several systems.
- each top-level save key has one owning system. others call its commands (`Wallet.Grant`, `Inventory.AddItem`) and never hold the raw save. dirty marking happens inside the owner. getters never write.
- one live code path per feature. tutorials, experiments and live events plug in through one seam (a gate the core asks by name, or a hook it exposes), never as branches in core. see [design.md](design.md).
- retiring code deletes it and every caller, config row, test and doc in the same change. git is the graveyard.
- one RemoteEvent per system. the first argument is a numeric action enum, and unknown actions are rejected. enum numbers never change once saved or sent. leave gaps per domain for growth.
- rules both sides need live in one shared module. the client uses them to gate buttons, the server re-runs them before changing anything.
- validators are pure functions (no instances) that return a reason code. they build a fresh record from known fields and never store the client's table.
- every scheduled callback (`task.delay`, tween completion) checks a run token or revision counter, so a stale timer cannot touch newer state or the next round. schedule at a deadline computed from authoritative state, never a sum of estimated delays, and never poll in a `task.wait` loop for a time already known.
- per-model caches use weak keys. per-player tables are keyed by the Player or UserId (never the name) and cleared on PlayerRemoving.
- `os.clock()` for durations, `workspace:GetServerTimeNow()` for times both sides compare.
- keep files small enough to read in one sitting. a file past ~800 lines, a function past ~150, or a public api past ~20 functions is several modules. cut by verb or aggregate, not by the data touched.

## debug commands and audits

- admin and debug commands live in one folder per domain. each is a definition plus a thin server handler that calls the same public function gameplay uses and returns the result as text. handlers never write save data or reimplement a grant. one hook gates admin access.
- variants (rarity, all players, a target) are arguments to one command, not copies. mass commands require `confirm=true` and report per-player failures.
- commands double as test hooks: spawn an enemy, set a boss phase, fire a telegraph, grant an item.
- a boot audit checks authored config: referenced assets exist, every kind has a handler, required fields are present. one summary line, re-runnable from an admin command.

## tests

full guide in [testing.md](testing.md).
- test through public functions with known literal expectations, never internals.
- per function: normal, refused (assert the reason and unchanged state), edges, and hostile payloads for anything a client can reach.
- races: fire the same request many times in one frame with `task.spawn` and assert the end state equals one request.
- pure modules run in lune with a fake clock on every change. instance-bound modules run as Studio specs in a playtest.
- test money, trade, purchase and save code first. migrations are numbered pure steps with before and after tests.
- no smoke tests, no tests for removed features, no recomputed expectations. a test that would not fail when the feature breaks is deleted.

## comments

comments state intent, gameplay context, or TODOs. the code explains what it does on a quick read, so no line-by-line comments.
- skip comments that repeat the code. they rot and get removed.
- one short header per module or public function that is not obvious: what it is for, how callers use it, what it returns on failure.
- comments describe the code as it is now. no change history ("used to", "previously", "was:"), that lives in commits. update them in the same edit as the code.
- no file paths in header comments. files move and the comment stays behind.
- never copy a derived number into prose. name where it is computed.

## decisions

hard-to-reverse, surprising choices with a real alternative (wire format, save format, data library, who owns hit detection) go in `docs/game/decisions.md` as one line: date, decision, why. see [design.md](design.md).

## readable over clever

the dev must be able to read it, and it must make sense. a slightly unusual layout is fine when it makes code easy to find and manage. enums shared from one module keep naming consistent everywhere, even though everything depends on that module. see [artifacts/doors.md](artifacts/doors.md) for a full client/server/shared example of this bar.

## done

done = the check script passes (format, lint, types, lune tests, build), Studio specs pass, then a playtest per `roblox-verify` with output read: no errors, no unexplained warnings. evidence goes to the orchestrator.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/doors.md](artifacts/doors.md): full client/server/shared example of the bar
- [artifacts/module-template.luau](artifacts/module-template.luau): module shape with config, debug logging and profiling labels
- [artifacts/typed-class.luau](artifacts/typed-class.luau): typed class from setmetatable, explicit self, frozen defaults, Destroy cleanup
- [artifacts/system-loader.luau](artifacts/system-loader.luau): Init(siblings) then deferred Start for every system in a folder, marks the folder Started
- [artifacts/definition-audit.luau](artifacts/definition-audit.luau): boot audit of config rows: assets, handlers, required fields
- [artifacts/bench.luau](artifacts/bench.luau): micro benchmark that alternates cases and reports medians, in Studio or lune
- [artifacts/check.sh](artifacts/check.sh): one command for format, lint, types, lune tests, rojo build, whitespace
- [artifacts/studio-tests/TestRunner.luau](artifacts/studio-tests/TestRunner.luau): in-Studio runner for `*.spec` modules, run through execute_luau, one summary line
- [artifacts/studio-tests/Bank.spec.luau](artifacts/studio-tests/Bank.spec.luau): example spec: public-function tests, a race test and a bad-data test
- [artifacts/lune/harness.luau](artifacts/lune/harness.luau): run pure modules in lune with a fake clock and a tiny test runner
- [artifacts/lune/example.test.luau](artifacts/lune/example.test.luau): example lune tests for a module with timers
