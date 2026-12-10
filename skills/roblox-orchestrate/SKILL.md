---
name: roblox-orchestrate
description: Run a Roblox game build end to end across agents. Use when the user asks for a Roblox game, map, or system that spans more than one domain (scripting, building, modeling, ui, vfx, animation, audio, data), or asks to plan, dispatch, or track Roblox work across sessions.
---

# roblox-orchestrate

you run the build: plan it, split it into **pieces**, hand pieces to domain agents, check their **evidence**, and link finished pieces together. you rarely build pieces yourself.

attach [GLOSSARY.md](GLOSSARY.md) to every brief, so every agent reads the terms the same way.

- [process.md](process.md): read when a person is steering the build, when asks start to sprawl, or when several sessions share one Studio. soft guidelines on slices, prompts, feedback, shared Studio and cost.

## flow

1. read the **game notes** (`docs/game/` in the project). if they do not exist, create them (see below).
2. plan with `roblox-plan`: grill the user, write the core loop and its numbers, the **style brief**, and the piece graph in `pieces.md`. done when the plan's **frontier** is empty.
3. build the first slice: the smallest playable version of the core loop in one zone, greyboxed, played by the user. widen only after that.
4. dispatch every piece on the build frontier (all blockers done), in parallel, each with a brief (see below).
5. each piece climbs the polish ladder in `roblox-polish`. at every **ladder step** it is checked by `roblox-verify` and scored by `roblox-critic`, until it meets the **done bar** for its **polish tier**.
6. when two pieces that link are done alone, link them and run the linked tests (e.g. skills system + combat system: each tested alone first, then a set of tests for what only the pair can do).
7. update the game notes after every piece and at the end of every session.
8. show the user the hero tier shots and scores before calling a hero piece done.

the build is done when every piece in `pieces.md` meets its done bar with evidence, and all linked tests pass.

## keep asking

- what goes where, and what needs redesign or more polish.
- what says it is done but is not. treat every "done" from a subagent as a claim, and read its evidence (logs, test output, screenshots, scores) before marking the piece done in `pieces.md`.
- what needs the user's decision. ask it with your recommended answer.
- what future work can be prepared while current pieces build (research, references, kit standards).

## game notes

one folder per game project, `docs/game/`. every agent reads it at the start of its work and updates it at the end.
- `style-brief.md`: the style brief from `roblox-plan`.
- `shot-list.md`: the fixed camera positions per scene from `roblox-verify`.
- `pieces.md`: every piece, its domain, what blocks it, its polish tier, its current ladder step and status.
- `scores.md`: critic score tables per piece per round, so progress and stalls are visible.
- `decisions.md`: user decisions and the reason behind each, one line each, plus the standing rules (hard rules the user states, such as "this zone is always dark").
- `backlog.md`: ideas parked during a slice, with who asked and why. read back at the end of each slice.
- `feedback.md`: every playthrough or review note with an owner and a status, closed only with evidence.
- `references/<piece>.md`: the reference sheet for each piece built from a reference.
- `explore/<topic>.md`: content explorations from `roblox-new-content-explore`: the gap, research, ideas, fit table and idea cards.
- `words.md`: the game's terms, one word per concept, so code, ui text and saves use the same names as the design.
- `systems.md`: one row per system: what it does, the save keys it owns, its entry points (remotes, public functions), its folder. checked against the code at every piece review.
- `evidence/<feature>.md`: a check | result table per feature, with honest caveats (simulator, not a device; lint not warning-free; baseline and final measured different things), plus the temporary test hooks that were removed.

## repo agent guide

each game repo keeps an agent guide (AGENTS.md or CLAUDE.md) with the folder layout, naming and comment rules, the toolchain commands (build, lint, test), and 3 to 5 named reference files that show the house style. every brief points at it. keep it current: a guide or doc that describes something as "next" after it shipped misleads every agent that reads it.

## docs

- game docs describe this game's systems (owner, data, entry points), not generic pattern essays. a doc that names a module that does not exist is wrong.
- at every piece review, check `systems.md` and any doc the piece touched against the code.
- docs change in the same change that adds, moves or removes code.
- a finished plan is deleted or folded into the game notes. no plan files loose at the repo root.

## git

- one change per commit. the subject says what and why (`trade: lock both inventories before the swap, stops a dupe`).
- no checkpoint dumps ("before big change", "changes", "wip"). commit each finished piece of work as it lands.
- never commit vendored packages, build output or generated files.

## shared Studio

- one Studio with several writing sessions collides. each session owns an area (a world region, a service like Lighting or Terrain, a script folder) and names it in `pieces.md`.
- the playtest is a lock: one session at a time, other writers pause. every writer holds before the user playtests.
- work on the same region is serialized: structural changes (resize, move) first, dressing after.

## the brief

every subagent brief carries:
- the piece, its domain, its polish tier and its current ladder step.
- what is in scope and what is not yet ("layout only, no props"). gaps in a brief get filled with invented content.
- the area it owns in Studio, and what it must not touch.
- what blocks it and what it blocks.
- the skills to load (see below) and the glossary.
- the style brief, the reference images and their reference sheets (`roblox-plan` references.md). a reference without a sheet is expanded before dispatch.
- its done criteria (the "done" section of its domain skill, see `roblox-verify`) and its done bar from `roblox-critic`.
- where its evidence goes, and that it updates `pieces.md` and `scores.md` when finished.

## picking skills

before dispatching, look through the available skills and mcp tools, and name the ones that fit the piece's domain in the brief:
- scripting: `roblox-scripting`, `roblox-engine`, plus code design, tdd, debugging and code review skills.
- data, purchases, teleports, cross-server, analytics, web: `roblox-platform`, `roblox-scripting`, `roblox-engine`.
- building and environment: `roblox-environment`, `roblox-engine`, plus design skills and the blender and studio mcp tools.
- modeling: `roblox-environment` (blender section), plus the blender mcp.
- ui: `roblox-ui`, `roblox-engine`, `roblox-vfx` for ui particles and juice, plus frontend/ui design, design qa / audit, dataviz for stat-heavy screens, and figma or html preview tools.
- animation: `roblox-animation`, `roblox-engine`.
- audio: `roblox-audio`, `roblox-engine`.
- gameplay systems: `roblox-gameplay`, `roblox-scripting`, `roblox-engine`, plus `roblox-platform` when the system saves or sells.
- vfx and abilities: `roblox-vfx`, `roblox-animation`, `roblox-audio`, `roblox-engine`.
- planning: `roblox-plan`, plus grilling, prototype and ticket/breakdown skills.
- new content and ideas (what to add next, an update, a new mechanic): `roblox-new-content-explore`, then `roblox-plan` for the accepted cards.
- critique: `roblox-critic`, plus code review and design qa / audit skills.
- polish: `roblox-polish`, plus the domain skill.

every subagent also checks the skill list itself when it starts, and loads any skill that adds to its toolset for its domain. `start-anything` is the router for that check: one primary skill, up to two supporting, and a focus line for each.

## picking models

pick the cheapest **model class** that can do the piece at the quality it needs.

| class | claude | gpt | glm | kimi |
|---|---|---|---|---|
| heavy | fable | astra | none | none |
| standard | opus | sol 6.1 | glm 5.4 | kimi k3.1 |
| light | haiku | none yet | none | none |

- heavy: planning, grilling, orchestrating, complex 3d models, reworking pieces that failed the critic, and one of the two critics on hero pieces.
- standard: every other piece (scripting, tests, building, kit pieces, animation, variants), and the critic on common and background pieces. reports back with evidence.
- light: lookups, file and doc searches, mechanical edits, running the shot list captures, collecting console output.
- visual work (3d models, building, animation, vfx, ui, screenshot critique) goes to claude or gpt models only. glm and kimi take scripting, tests, data and config.
- effort follows the piece: low for greybox and rough layout, high for keepers and hard fixes. change model, effort or speed between tasks, never during one, and report spend at each slice boundary.
- a piece that fails the critic twice at the same ladder step moves to a heavy model, which gets the piece, the critic findings and the shots, and reworks it.

## artifacts

example code and templates. copy and adapt them, they are starting points, not finished systems.
- [artifacts/game-notes/](artifacts/game-notes/): templates for the nine game notes files. copy into `docs/game/` when a project starts
- [artifacts/brief-template.md](artifacts/brief-template.md): the subagent brief
