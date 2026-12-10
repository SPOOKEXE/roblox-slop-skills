---
name: roblox-verify
description: Collect evidence that Roblox work actually works and looks right, with tests, playtests, screenshots, comparison boards and performance numbers. Use whenever a Roblox piece or ladder step is finished, before calling anything done.
---

# roblox-verify

a thing is done only with **evidence**: output logs, test results, profiler numbers, or screenshots you actually looked at. "it should work" is not evidence. this skill collects the evidence. `roblox-critic` scores it.

## status words

report every change with the strongest word that is true, and never round up:
- written: the code or build exists, not run.
- compiles: loads with no errors, passes type check and lint, not played.
- played: exercised in a playtest, with the evidence.
- seen: the user played or reviewed it.

"every fix is in and compiles, none has been played" is a good report. a fix report names the `feedback.md` items it closes and says which status each reached.

- facts about the world (what lies past the end of a road, whether a spawn is clear, how far apart two places are) come from a query, a measurement or a shot taken now, never from memory of what was built.
- feel the agent judges poorly (driving, movement, camera, difficulty, scariness) goes to the user as a short list of what to try, in the report.
- before a human playtest, every writing session holds. a playtest during edits tests a half-built world.

## done criteria

each domain skill has a "done" section: `roblox-scripting`, `roblox-environment` (building and models), `roblox-ui`, `roblox-animation`, `roblox-audio`, `roblox-gameplay`, `roblox-vfx`. meet it and attach its evidence.

## playtest

any piece with code gets a playtest. read [playtest.md](playtest.md) before running one: mode per claim, the mcp loop, multi-client tests, the evidence block.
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

every round records part count, triangle count where relevant, and frame rate in a playtest. default budgets, unless the game notes set others:
- 60 fps on desktop
- 30+ fps on a low-end phone in the Device Emulator
- under about 5 ms of server frame time per system (MicroProfiler)
- remote traffic kept small (network stats in the developer console)

fill the map to its worst case early (every plot built, every spawn active) and measure. re-measure after every dense content pass (a forest, a scatter, a new biome): mass placement is where frame rate goes.

after a content pass, run [artifacts/render-audit.luau](artifacts/render-audit.luau) in edit mode and paste its summary line: duplicate MeshIds that block batching, shadows on tiny or invisible parts, non-Box collision on non-collide meshes, CanTouch left on with collision off, Precise meshes, layered transparency, stray unanchored parts, oversized Models and leftover AnimSaves. what each one means: `roblox-engine` performance.md.

detail that breaks a budget is swapped for cheaper detail (decals over parts, meshes over unions, fewer shadow-casting lights, CastShadow off on small and invisible parts, streaming-friendly grouping, simpler collision fidelity, impostors for distant mass). triangle count is not the whole cost: many tiny or thin triangles on screen cost far more than the same count of big ones (`roblox-environment` modeling.md, triangle size). to find a cause, change one setting per test and measure before and after.

## checklists

### optimistic ui and remotes

- inject a 0.6s server delay: the change shows at once and stays after acceptance.
- inject a refusal: the ui rolls back to the saved value.
- two rapid edits: the newest wins, the older reply cannot overwrite it.
- a lost reply expires at its deadline.
- an ack followed by a stale snapshot does not undo the change.
- a no-op write does not bump the revision.
- a reset invalidates old request ids.

### ui performance

- measure ms and new gui instances over about 1s after a data update. compare baseline to final, and say so when the two measured different operations.

### phone and menus

run in the Device Emulator, and say it is the emulator, not a physical device.
- small phone landscape and portrait, a notched phone (safe area), a tablet, then back to desktop.
- on each device, check every element's AnchorPoint, Position and Size together: it stays pinned to its edge, keeps its shape, stays inside the safe area, and does not shrink below a tappable size or grow into a wall.
- scroll to the bottom of every page.
- lists with empty data, zero quantity, duplicates and invalid rows.
- switch between touch and desktop mid-flow: drafts survive and menus stay open.
- put a temporary button behind each modal: 0 clicks reach it while covered, 1 when uncovered.
- opening a menu hides gameplay and touch controls. closing the last menu restores them, closing one of two keeps them hidden.
- hold a control, then open a menu: the held action is released.
- the close button works through the full-screen backing frame.
- one pass with the player's text size at Largest, one with reduced motion on, and one grayscale screenshot (state never shown by color alone).

### streaming and frame rate

- with StreamingEnabled, play on a low-memory emulator device and walk away and back: ui, camera targets, tagged components and npc paths survive stream out and in.
- code that uses frame time runs at 30 and 240 fps (frame rate cap in Studio settings) with the same speeds, cooldowns and distances.

### backend

- teleports, analytics and live secrets do not run in a Studio playtest. evidence for them comes from a published test place with two accounts, and says so (`roblox-platform`).

### combat

- scripted input sequences against test dummies, logging positions, health, state and server-accepted actions every frame.
- a scenario matrix: each combo, dodge through a charge, parry, poise stagger, and "a group of enemies cannot flinch-lock the player".
- pose captures of every limb and the weapon tip from front, side and top.

### static checks

- the `roblox-scripting` check script: format check, lint with the real warning count, type check, lune tests, rojo build, `git diff --check`. paste its last lines into the evidence.

### generated builds

after any procedural, scatter or swarm-built pass, run [artifacts/world-audit.luau](artifacts/world-audit.luau) in edit mode and paste its summary line:
- nothing floating: props, roots, posts and rocks meet the ground.
- paths clear: no props, roots, lamps or low canopy in the clearance box over roads and trails.
- no terrain poking through road parts.
- spawns clear, including vehicle spawns sized for the vehicle.
- no coplanar overlaps (z-fighting).

then walk and drive the main routes at player eye height in the shot list.

### cleanup

- remove fault-injection hooks, gate bypasses and test buttons, and turn the emulator off.
- restore anything changed during testing. server-changing tests use a fixture save, never a live one.
- list what was removed in the feature's evidence doc.

## hand off

put the evidence where the orchestrator expects it, then call `roblox-critic` for scores.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [playtest.md](playtest.md): playtest modes, the mcp loop, multi-client tests with StudioTestService, the evidence block
- [artifacts/capture-steps.md](artifacts/capture-steps.md): the capture run with the studio mcp tools
- [artifacts/playtest-check.luau](artifacts/playtest-check.luau): execute_luau snippet: waits for systems, runs checks, counts output errors and warnings, returns one summary line
- [artifacts/render-audit.luau](artifacts/render-audit.luau): execute_luau snippet for edit mode: scene settings that cost frame time for nothing (instancing, shadows, collision, touch, Precise, overdraw, unanchored, big models, AnimSaves), as one summary line
- [artifacts/world-audit.luau](artifacts/world-audit.luau): execute_luau snippet for edit mode: floating models, blocked paths and spawns, terrain through roads, z-fighting blocks, as one summary line
- [artifacts/perf-snapshot.luau](artifacts/perf-snapshot.luau): prints frame rate, frame times, counts and network for the budget check
- [artifacts/compare-board.py](artifacts/compare-board.py): builds a labelled comparison board (rows of before and after, rounds or variants) from captured shots, run with uv and pillow
