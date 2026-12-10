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

## tests

test every part of the code, plus a few compound tests per module that try to break it: trigger race conditions, check it behaves as it should, check the right data goes in and comes out.
- test through the module's public functions, the same ones other code calls. a test that pokes internals breaks on every refactor.
- expected values are known literals (deposit 100 into 50 = 150), never recomputed the way the code computes them.
- race conditions: fire the same request many times in one frame with `task.spawn` (double purchase, double trade, double equip) and assert the end state equals what one request gives.
- remotes: send bad data on purpose (wrong types, nil, huge numbers, nan, other players' instances) and assert the server rejects it with a reason.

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
