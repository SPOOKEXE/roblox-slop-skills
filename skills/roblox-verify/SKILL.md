---
name: roblox-verify
description: Evidence that Roblox work works and looks right - static checks, playtests, screenshots, comparison boards, world and render audits, performance numbers and honest status words. Use when a Roblox piece or ladder step is finished, before calling anything done or reporting a fix, or when asked whether something works.
---

# roblox-verify

a thing is done only with **evidence**: output logs, test results, profiler numbers, or screenshots you actually looked at. "it should work" is not evidence. this skill collects the evidence. `roblox-critic` scores it.

side files:
- [playtest.md](playtest.md): read before running any playtest. the mode per claim, the mcp loop, multi-client tests, timing, the evidence block.
- [checklists.md](checklists.md): read the sections step 1 names for the piece. optimistic ui and remotes, ui performance, phone and menus, streaming and frame rate, backend, combat, generated builds.
- [artifacts/capture-steps.md](artifacts/capture-steps.md): read before a capture run with the studio mcp.

## status words

report every change with the strongest **status word** that is true, and never round up:
- written: the code or build exists, not run.
- compiles: loads with no errors, passes type check and lint, not played.
- played: exercised in a playtest, with the evidence.
- seen: the user played or reviewed it.

"every fix is in and compiles, none has been played" is a good report. a fix report names the `feedback.md` items it closes and says which status each reached.

## what counts as evidence

- it is from the current build. a check run before the last edit to the piece is stale: run it again.
- it could have failed. a bug fix is shown by the same steps that showed the bug: reproduce it first, then run those steps on the fix. a new check that has never been seen red is broken once on purpose (a fault hook, a wrong value) to see it fail, then restored.
- it was read. every screenshot gets one line: what it shows and any defect in it. every log is read to its end. an unread shot or log is an attachment, not evidence.
- facts about the world (what lies past the end of a road, whether a spawn is clear, how far apart two places are) come from a query, a measurement or a shot taken now, never from memory of what was built.
- it says what it did not prove: the device was an emulator, the place was not published, one client was used. the gap is named, never left for the reader to guess.
- feel the agent judges poorly (driving, movement, camera, difficulty, scariness, how a mix sounds) goes to the user as a short list of what to try, in the report.

## order of work

1. list the claims. write what the piece claims (it works, it looks right, it holds its budget), copy the "done" list of its domain skill, and pick the checklists from the table below. done when every claim has a named check that can fail.
2. static checks, for any code: the `roblox-scripting` check script (format, lint with the real warning count, types, lune tests, rojo build, `git diff --check`). done when it exits 0 and its last lines are in the evidence.
3. playtest, for any code and anything that moves ([playtest.md](playtest.md)). done when the evidence block is filled: mode, clients and device named, specs passed, zero errors, every warning explained.
4. shots and boards, for anything seen (see screenshots). done when every **shot list** row is captured in the game's real lighting, each shot has its one-line note, and a **comparison board** shows this round next to the last.
5. performance (see performance). done when the numbers are measured in a playtest at the worst case and sit inside the budgets, or the over-budget cause is named.
6. clean up (see cleanup). done when every hook, bypass and test change is removed and listed.
7. write the evidence and hand off (see hand off).

every writing session holds before a human playtest. a playtest during edits tests a half-built world.

| the piece | steps | [checklists.md](checklists.md) sections |
|---|---|---|
| code and systems | 2, 3, 5 | optimistic ui and remotes (any client prediction), streaming and frame rate, backend (any platform service) |
| combat | 2, 3, 4, 5 | combat, streaming and frame rate |
| ui | 2, 3, 4, 5 | phone and menus, ui performance, optimistic ui and remotes |
| maps, buildings, terrain, scatter | 4, 5 | generated builds, streaming and frame rate |
| models | 4, 5 | none: facing shots for normals (`roblox-environment` modeling.md, normals), shots alone and in context, the render audit after import |
| animation, vfx | 3, 4, 5 | none: frame strips, the domain's done list |
| audio | 3 | none: the playtest log, the audio audit, the user's listening pass |

## done criteria

each domain skill has a "done" section: `roblox-scripting`, `roblox-engine`, `roblox-platform`, `roblox-environment` (scenes and models), `roblox-ui`, `roblox-animation`, `roblox-audio`, `roblox-gameplay`, `roblox-vfx`, `roblox-polish`. each line of it is one row of the evidence, met or named as not met.

## playtest

any piece with code gets a playtest. read [playtest.md](playtest.md) before running one.
- specs pass in the playtest (`TESTS passed=N failed=0`).
- [artifacts/playtest-check.luau](artifacts/playtest-check.luau) on Server and on Client: ready, checks pass, zero errors, every warning explained.
- anything two players share (shops, trades, doors, combat) runs with 2+ clients.
- the evidence names the mode, clients and device, and what Studio could not prove.

## screenshots

for buildings, models, animations, ui and vfx, the screenshot is the test.

### shot list

save fixed camera positions per scene in the game notes (`shot-list.md`), and reuse them every round so before and after shots show the same view. with the studio mcp, `screen_capture` takes a camera position and look-at target, so each shot is repeatable.
- player eye height with the real game FOV
- top-down layout
- far skyline / silhouette
- close-ups on detail areas

take every shot in the game's real lighting (time of day, fog, Atmosphere, ColorCorrection), never in studio's default lighting.

### three sizes

capture at three sizes, each with its own shots. one size hides problems at the other two.
- big: layout, skyline, silhouettes, open vs dense space
- medium: props, furniture, set dressing
- small: decals, debris, material detail, edges

### in context

- models: alone and in context (held by a character, placed in the level). a gun is judged in the hand, a car on the street.
- animations: a frame strip of every keyframe plus mid-tweens, from at least two angles, alone and layered with what else plays (walk + aim, idle + reload).
- ui: over real gameplay in real lighting (a busy, bright or dark scene), never over an empty baseplate. transitions as a frame strip.
- motion: freeze the camera and compare first and last frames. things that should move must show a change.

### reference side by side

place the reference images (or the approved ui mockup) next to the matching screenshots in one image, from the same angles, so the critic compares them directly. list the reference sheet's signature details under the image, each marked present or missing.

### comparison boards

a **comparison board** puts states of the same thing side by side in one image, each panel labelled. it shows progress the user can see at a glance, and lets the user pick instead of describe.
- before and after: the last round next to this one, for every changed piece. a step that looks no different on the board was not worth doing.
- progression: round 1, 2, 3 in a row, kept in the game notes, so the user sees the whole climb.
- variants: one setting tried several ways on the real asset (flat, smooth 60, smooth 80; three palettes; three fog densities), one row per asset, and the user or critic picks per row.
- every panel from the same shot list camera, the same lighting and the same framing. only the thing being compared changes. label each panel with the state and the value ("now (flat)", "smooth 60", "round 2").
- the board also shows leftovers: debug lines, helper parts and stray beams that one shot hides stand out next to a clean panel.
- build it with [artifacts/compare-board.py](artifacts/compare-board.py) from the captured shots.

## performance

every round records part count, triangle count where relevant, and frame rate in a playtest ([artifacts/perf-snapshot.luau](artifacts/perf-snapshot.luau) on Server and Client). default budgets, unless the game notes set others:
- 60 fps on desktop
- 30+ fps on a low-end phone in the Device Emulator
- under about 5 ms of server frame time per system (MicroProfiler)
- remote traffic kept small (network stats in the developer console)

fill the map to its worst case early (every plot built, every spawn active) and measure. re-measure after every dense content pass (a forest, a scatter, a new biome): mass placement is where frame rate goes.

after a content pass, run [artifacts/render-audit.luau](artifacts/render-audit.luau) in edit mode and paste its summary line: duplicate MeshIds that block batching, shadows on tiny or invisible parts, non-Box collision on non-collide meshes, CanTouch left on with collision off, Precise meshes, layered transparency, stray unanchored parts, oversized Models and leftover AnimSaves. what each one means: `roblox-engine` performance.md.

detail that breaks a budget is swapped for cheaper detail (decals over parts, meshes over unions, fewer shadow-casting lights, CastShadow off on small and invisible parts, streaming-friendly grouping, simpler collision fidelity, impostors for distant mass). triangle count is not the whole cost: many tiny or thin triangles on screen cost far more than the same count of big ones (`roblox-environment` modeling.md, triangle size). to find a cause, change one setting per test and measure before and after.

## cleanup

- remove fault-injection hooks, gate bypasses and test buttons, and turn the emulator off.
- restore anything changed during testing. server-changing tests use a fixture save, never a live one.
- list what was removed in the piece's evidence doc.

## hand off

write one evidence doc per piece where the brief says (default `docs/game/evidence/<piece>.md`):
- the **status word** the piece reached.
- a check | result table: every "done" line of the domain skill and every checklist row that applied.
- the playtest evidence block ([playtest.md](playtest.md)) and the pasted summary lines (check script, specs, audits, perf).
- shot and board paths, each with its one-line note.
- not proven here, and why.
- what was removed in cleanup.
- the feel list for the user to try.

then call `roblox-critic` for scores.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/capture-steps.md](artifacts/capture-steps.md): the capture run with the studio mcp tools
- [artifacts/playtest-check.luau](artifacts/playtest-check.luau): execute_luau snippet: waits for systems, runs checks, counts output errors and warnings, returns one summary line
- [artifacts/render-audit.luau](artifacts/render-audit.luau): execute_luau snippet for edit mode: scene settings that cost frame time for nothing (instancing, shadows, collision, touch, Precise, overdraw, unanchored, big models, AnimSaves), as one summary line
- [artifacts/world-audit.luau](artifacts/world-audit.luau): execute_luau snippet for edit mode: floating models, blocked paths and spawns, terrain through roads, z-fighting blocks, as one summary line
- [artifacts/perf-snapshot.luau](artifacts/perf-snapshot.luau): prints frame rate, frame times, counts and network for the budget check
- [artifacts/compare-board.py](artifacts/compare-board.py): builds a labelled comparison board (rows of before and after, rounds or variants) from captured shots, run with uv and pillow
