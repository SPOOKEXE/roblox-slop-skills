---
name: roblox-verify
description: Collect evidence that Roblox work actually works and looks right, with tests, playtests, screenshots and performance numbers. Use whenever a Roblox piece or ladder step is finished, before calling anything done.
---

# roblox-verify

a thing is done only with **evidence**: output logs, test results, profiler numbers, or screenshots you actually looked at. "it should work" is not evidence. this skill collects the evidence. `roblox-critic` scores it.

## done criteria

each domain skill has a "done" section: `roblox-scripting`, `roblox-environment` (building and models), `roblox-ui`, `roblox-animation`, `roblox-audio`, `roblox-gameplay`. meet it and attach its evidence.

vfx has no skill of its own: done = a frame strip of the effect from the player's view and one close-up, in real lighting, plus particle and light counts within the budgets below.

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

place the reference images (or the approved ui mockup) next to the matching screenshots in one image, so the critic compares them directly.

## performance

every round records part count, triangle count where relevant, and frame rate in a playtest. default budgets, unless the game notes set others:
- 60 fps on desktop
- 30+ fps on a low-end phone in the Device Emulator
- under about 5 ms of server frame time per system (MicroProfiler)
- remote traffic kept small (network stats in the developer console)

detail that breaks a budget is swapped for cheaper detail (decals over parts, meshes over unions, fewer shadow-casting lights, streaming-friendly grouping). to find a cause, change one setting per test and measure before and after.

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
- scroll to the bottom of every page.
- lists with empty data, zero quantity, duplicates and invalid rows.
- switch between touch and desktop mid-flow: drafts survive and menus stay open.
- put a temporary button behind each modal: 0 clicks reach it while covered, 1 when uncovered.
- opening a menu hides gameplay and touch controls. closing the last menu restores them, closing one of two keeps them hidden.
- hold a control, then open a menu: the held action is released.
- the close button works through the full-screen backing frame.

### combat

- scripted input sequences against test dummies, logging positions, health, state and server-accepted actions every frame.
- a scenario matrix: each combo, dodge through a charge, parry, poise stagger, and "a group of enemies cannot flinch-lock the player".
- pose captures of every limb and the weapon tip from front, side and top.

### static checks

- unit tests (lune for pure modules), type check, lint with the real warning count, a rojo build, `git diff --check`.

### cleanup

- remove fault-injection hooks, gate bypasses and test buttons, and turn the emulator off.
- restore anything changed during testing. server-changing tests use a fixture save, never a live one.
- list what was removed in the feature's evidence doc.

## hand off

put the evidence where the orchestrator expects it, then call `roblox-critic` for scores.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/capture-steps.md](artifacts/capture-steps.md): the capture run with the studio mcp tools
- [artifacts/perf-snapshot.luau](artifacts/perf-snapshot.luau): prints frame rate, frame times, counts and network for the budget check
