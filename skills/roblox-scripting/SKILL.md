---
name: roblox-scripting
description: Write Roblox Luau code to a high bar. Use when writing, structuring, testing or reviewing any Roblox script or module (client, server or shared), including ui logic and gameplay systems.
---

# roblox-scripting

engine facts (services, client-server, remotes, datastores, quirks) are in `roblox-engine`. load it with this skill.

## the bar

- build for the future: modular, expandable, readable in one pass.
- aim for deep modules: a small public surface with lots of behaviour behind it. the door example has one `HandleState` call hiding every door kind.
- add an interface/adapter split when two real implementations vary across it (live datastore vs mock datastore, two door kinds). one implementation = plain module. add the split when the second one shows up.
- profiling hooks and logging on expensive paths, each with an enable/disable option.
- per-module configuration where useful.
- match the structure to the job:
  - projectile system: ecs-style data, built for speed.
  - banking or economy: clear interfaces, verification, logging, locks against dupes, race-condition handling, queues.
- ui code meets the same bar: state lives apart from the view, screens are built from shared components (see `roblox-ui`).

## design lenses in code

- depth layers: core logic (pure rules, no roblox instances), service layer (owns state, talks to remotes and datastores), adapters (instances, ui, effects). dependencies point inward only.
- one focal point: each module has one main job and one main public function or a small set (`HandleState`, `TryPurchase`). if a module needs two paragraphs to explain, split it.
- leading lines: data flows one way (input -> validate -> apply -> replicate -> render). no module reaches backwards.
- rhythm: every module has the same shape (types, config, private helpers, public functions, Init/Start) and the same naming style.
- every light has a source: every state change has a cause, logged on major branches (who, what, why, from which remote).
- warm against cool: hot paths (per frame, per projectile) are tuned and profiled. cold paths (setup, menus, admin) are written for readability.
- landmark ring: a core system arrives with its supporting systems planned (see `roblox-plan`).
- edges hold detail: the most code and tests go to boundaries: remotes, respawn, streaming in and out, datastore failure, player leaving mid-action, server shutdown.
- clusters of mixed size: modules are as deep as their job needs. a few deep core modules, many small helpers.
- nature rules: behaviour comes from config tables (door kinds, weapon stats, spawn tables), so new content is data, not new code.
- level of development locks facts: public types and function signatures are locked before internals. changing a locked interface updates every caller and its tests in the same change.

## system structure

- systems never require each other directly. a loader requires every module in a folder, errors on duplicate names, calls `Init(siblings)` on all, then defers every `Start`. tests pass fakes into `Init`.
- one RemoteEvent per system. the first argument is a numeric action enum, and unknown actions are rejected. enum numbers never change once saved or sent. leave gaps per domain for growth.
- rules both sides need live in one shared module. the client uses them to gate buttons, the server re-runs them before changing anything.
- validators are pure functions (no instances) that return a reason code. they build a fresh record from known fields and never store the client's table.
- a `task.delay` that ends a state checks a revision counter, so a stale timer cannot overwrite newer state.
- per-model caches use weak keys. per-player tables are keyed by the Player or UserId (never the name) and cleared on PlayerRemoving.
- use `os.clock()` for durations and `workspace:GetServerTimeNow()` for times both sides compare. `tick()` is deprecated.
- keep files small enough to read in one sitting. a widget or system past roughly 800 lines is several modules.

## debug commands and audits

- admin and debug commands live in one folder per domain. each is a definition plus a thin server handler that calls the same public function gameplay uses and returns the result as text. one hook gates admin access.
- commands double as test hooks: spawn an enemy, set a boss phase, fire a telegraph, grant an item.
- a boot audit checks authored config: referenced assets exist, every kind has a handler, required fields are present. one summary line, re-runnable from an admin command.

## tests

test every part of the code, plus a few compound tests per module that try to break it: trigger race conditions, check it behaves as it should, check the right data goes in and comes out.
- test through the module's public functions, the same ones other code calls. a test that pokes internals breaks on every refactor.
- expected values are known literals (deposit 100 into 50 = 150), never recomputed the way the code computes them.
- race conditions: fire the same request many times in one frame with `task.spawn` (double purchase, double trade, double equip) and assert the end state equals what one request gives.
- remotes: send bad data on purpose (wrong types, nil, huge numbers, nan, other players' instances) and assert the server rejects it with a reason.
- pure modules (rules, validators, timers, prediction) also run outside studio in lune with a fake clock, so they test in seconds on every change.
- content lint tests check authored config against design rules (e.g. every enemy attack has at least 0.45s of startup so it can be read and dodged).

## comments

comments state intent, gameplay context, or TODOs. the code explains what it does on a quick read, so no line-by-line comments.
- skip comments that repeat the code. they rot and get removed.
- use comments for tricky behaviour, the why behind a choice, or as a docstring on a higher-level manager, interface, adapter or module that calls many smaller functions (e.g. a data pipeline: what each stage extracts and what it passes on).

## readable over clever

strike the balance between code standards and readability: the dev must be able to read it, and it must make sense. a slightly unusual layout is fine when it makes code easy to find and manage. enums shared from one module keep naming consistent everywhere, even though everything depends on that module.

see [artifacts/doors.md](artifacts/doors.md) for a full client/server/shared example of this bar.

## done

done = tests pass, then a playtest in studio with output read: no errors, no unexpected warnings. evidence goes to the orchestrator.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/doors.md](artifacts/doors.md): full client/server/shared example of the bar
- [artifacts/module-template.luau](artifacts/module-template.luau): module shape with config, debug logging and profiling hooks
- [artifacts/tests-example.luau](artifacts/tests-example.luau): public-function tests, a race test and a bad-data test with a tiny harness
- [artifacts/system-loader.luau](artifacts/system-loader.luau): Init(siblings) then deferred Start for every system in a folder
- [artifacts/definition-audit.luau](artifacts/definition-audit.luau): boot audit of config rows: assets, handlers, required fields
- [artifacts/lune/harness.luau](artifacts/lune/harness.luau): run pure modules in lune with a fake clock and a tiny test runner
- [artifacts/lune/example.test.luau](artifacts/lune/example.test.luau): example lune tests for a module with timers
