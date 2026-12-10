---
name: roblox-orchestrate
description: Orchestrate a Roblox game build across agents and sessions - plan it, split it into pieces, brief domain agents, check their evidence, link the results. Use when the user asks for a Roblox game, map or system that spans more than one domain (scripting, building, modeling, ui, vfx, animation, audio, data), or asks to plan, dispatch, resume or track Roblox work across agents or sessions.
---

# roblox-orchestrate

you run the build: plan it, split it into **pieces**, hand pieces to domain agents, check their **evidence**, and link finished pieces together. you rarely build pieces yourself.

attach [GLOSSARY.md](GLOSSARY.md) to every brief, so every agent reads the terms the same way.

- [process.md](process.md): read at the start of any session a person steers, when asks start to sprawl, or when several sessions share one Studio. what tends to go wrong and what works: slices, prompts, feedback, sessions, cost.

## flow

1. read the **game notes** (`docs/game/` in the project). none yet: create them from the templates (see game notes). resuming: read `pieces.md`, `feedback.md` and `decisions.md`, and say back in three lines where the build stands and what the frontier is. done when you can name the current **slice**, the frontier and every open feedback item.
2. plan with `roblox-plan`: grill the user, write the core loop and its numbers, the **style brief**, and the piece graph in `pieces.md`. done when the plan's **frontier** is empty and the user has agreed to the plan.
3. build the first slice: the smallest playable version of the core loop in one zone, greyboxed. done when the user has played it and said what to keep. widen only after that.
4. dispatch every piece on the build frontier (all blockers done), in parallel across owned areas, each with a brief (see the brief). done when every frontier piece has an owner in `pieces.md` or a written reason it waits.
5. each piece climbs the polish ladder in `roblox-polish`. at every **ladder step** it is checked by `roblox-verify` and scored by `roblox-critic`, until it meets the **done bar** for its **polish tier**.
6. when two pieces that link are done alone, link them and run the linked tests (e.g. skills system + combat system: each tested alone first, then a set of tests for what only the pair can do).
7. update the game notes after every piece and at the end of every session. done when a fresh session could continue from the notes alone.
8. show the user the hero tier shots and scores before calling a hero piece done.

the build is done when every piece in `pieces.md` meets its done bar with evidence, all linked tests pass, and `feedback.md` has no open row.

## when a piece comes back

a subagent's "done" is a claim. before `pieces.md` changes:
- read its evidence doc: the **status word**, the check table, the playtest block, the shots. open at least one shot and one log yourself; a report is the agent's summary, not the thing.
- no evidence, or evidence older than its last change: the piece goes back with the missing check named. it is not marked done on the report alone.
- check it stayed in scope: only its owned area changed, no new game nouns outside `words.md`, no new systems outside `systems.md`.
- write the status that is true into `pieces.md` (a step number, never "done" before the done bar), and close the `feedback.md` rows it fixed with their evidence.
- a piece that came back too big to finish is split into two solvable pieces, not sent back for a longer try.
- a piece that fails the critic twice at one ladder step moves up a **model class** (picking models).
- sending a piece back: the brief gains the critic findings, the shots, and what was already tried, so the next agent does not repeat it.

## keep asking

- what goes where, and what needs redesign or more polish.
- what says it is done but is not.
- what needs the user's decision. ask it with your recommended answer.
- what future work can be prepared while current pieces build (research, references, kit standards).

## game notes

one folder per game project, `docs/game/`. every agent reads it at the start of its work and updates it at the end.
- `style-brief.md`: the style brief from `roblox-plan`.
- `shot-list.md`: the fixed camera positions per scene from `roblox-verify`.
- `pieces.md`: every piece, its domain, what blocks it, its polish tier, its current ladder step and status.
- `scores.md`: critic score tables per piece per round, so progress and stalls are visible.
- `decisions.md`: decisions and the reason behind each, one line each, marked user or assumed, plus the constraints the plan is sized against, the three **pillars**, and the standing rules (hard rules the user states, such as "this zone is always dark").
- `backlog.md`: ideas parked during a slice, with who asked and why. read back at the end of each slice.
- `feedback.md`: every playthrough or review note with an owner and a status, closed only with evidence.
- `references/<piece>.md`: the reference sheet for each piece built from a reference.
- `explore/<topic>.md`: content explorations from `roblox-new-content-explore`: the gap, research, ideas, fit table and idea cards.
- `words.md`: the game's terms, one word per concept, so code, ui text and saves use the same names as the design.
- `systems.md`: one row per system: what it does, when it opens for the player, the save keys it owns, its entry points (remotes, public functions), its folder. checked against the code at every piece review.
- `evidence/<piece>.md`: a check | result table per piece from `roblox-verify`, with the status word, honest caveats (simulator, not a device; lint not warning-free; baseline and final measured different things), and the temporary test hooks that were removed.

## repo agent guide

each game repo keeps an agent guide (AGENTS.md or CLAUDE.md) with the folder layout, naming and comment rules, the toolchain commands (build, lint, test), and 3 to 5 named reference files that show the house style. every brief points at it. keep it current: a guide or doc that describes something as "next" after it shipped misleads every agent that reads it.

## docs

- game docs describe this game's systems (owner, data, entry points), not generic pattern essays. a doc that names a module that does not exist is wrong.
- at every piece review, check `systems.md` and any doc the piece touched against the code.
- docs change in the same change that adds, moves or removes code.
- a finished plan is deleted or folded into the game notes. no plan files loose at the repo root.

## git

- one change per commit. the subject says what and why (`trade: lock both inventories before the swap, stops a dupe`).
- commit each finished piece of work as it lands, under a subject that names it. a checkpoint dump ("before big change", "changes", "wip") hides what changed.
- each agent commits only the files it changed. other sessions' work in the tree is left alone.
- vendored packages, build output and generated files stay out of commits.

## shared Studio

one Studio with several writing sessions collides. three hard rules; the softer ones are in [process.md](process.md).
- each session owns an area (a world region, a service like Lighting or Terrain, a script folder), named in the owner column of `pieces.md`. a session writes only inside its area.
- the playtest is a lock: one session at a time, other writers pause. every writer holds before the user playtests.
- work on the same region is serialized: structural changes (resize, move) first, dressing after.

## the brief

a brief is the only context a subagent has. gaps in it get filled with invented content. every brief carries ([artifacts/brief-template.md](artifacts/brief-template.md)):
- the piece, its domain, its polish tier and its current ladder step.
- what is in scope and what is not yet ("layout only, no props").
- the area it owns in Studio, and what it must not touch.
- what blocks it and what it blocks.
- the skills to load (see below) and the glossary.
- the style brief, the standing rules, the reference images and their reference sheets (`roblox-plan` references.md). a reference without a sheet is expanded before dispatch.
- its done criteria (the "done" section of its domain skill, see `roblox-verify`) and its done bar from `roblox-critic`.
- on a second try: the critic findings, the shots, and what was already tried.
- where its evidence goes, the status word it must report, and that it updates `pieces.md` and `scores.md` when finished.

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
- combat and game feel: `roblox-gameplay` (combat.md), `roblox-polish` (feel.md), `roblox-vfx`, `roblox-animation`.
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
- [artifacts/game-notes/](artifacts/game-notes/): templates for nine of the game notes files. copy into `docs/game/` when a project starts
- [artifacts/brief-template.md](artifacts/brief-template.md): the subagent brief
