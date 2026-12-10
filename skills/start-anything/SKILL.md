---
name: start-anything
description: Pick the few skills and docs a task needs before starting it. Use at the start of any task, when the work moves to a new stage (idea, plan, build, verify, polish, ship), when it crosses environments (Roblox, Blender, a game engine, web), or when unsure which skills apply.
---

# start-anything

a router. it reads where the work happens and what stage it is at, then loads the few skills that stage needs, and says which part of each applies. it does not do the work.

loading every skill that might apply buries the ones that matter. a **route** is short: one primary skill, up to two supporting ones, and reference skills only when a question needs them.

## 1. read the environment

- the repo's agent guide first: `AGENTS.md` (or `CLAUDE.md`), then the `AGENTS.md` of every folder about to be touched. folder guides hold the rules that catch real mistakes; skipping them is how a change compiles, passes and is wrong.
- the docs it points at: the read-first list, the command reference (`RUNNING.md` or the task runner), the roadmap and its current version, the deferred register, the game notes (`docs/game/`).
- the signals of each environment present ([routes.md](routes.md) environment table).

done when you can name: the environment (or environments), the domain of the work, and where its rules live. a repo with no agent guide is noted; [docs-layout.md](docs-layout.md) says what a good one holds, for when the user wants one set up.

## 2. name the stage

| stage | the question it answers |
|---|---|
| explore | what could we make or add? |
| plan | what exactly, in what order, decided with the user? |
| build | make the piece |
| verify | does it work, with evidence? |
| critique | how good is it, and what is the next fix? |
| polish | lift it to its tier |
| ship and live | publish, sell, measure, update |

done when the stage is one word. a task that spans stages is routed one stage at a time: the route changes when the stage does.

## 3. pick the route

use the tables in [routes.md](routes.md): environment by domain gives the candidates, the stage picks among them.
- primary: the skill whose steps you follow now.
- supporting: at most two whose rules the work must meet (a scripting bar, a verify step).
- reference: loaded only when a specific question comes up (engine facts, platform limits).

done when the route lists each skill with its role, and the skills you considered and left out.

## 4. write a focus line for each skill

a skill written for one environment still holds lessons for another. a **focus line** says which part applies and which to skip:
- "roblox-environment: the blender section, composition and nature rules. skip Studio, terrain and Roblox mesh limits." (a Blender model for another engine)
- "roblox-ui: design.md hierarchy, states and accessibility. skip UDim2, layout objects and Roblox safe areas." (a web game menu)
- "roblox-gameplay: currency-loop.md and replayability.md. skip the server-owns-the-wallet code rules." (designing a board game economy)

follow the focus line while working. a borrowed rule that only exists because of a Roblox limit is dropped; a rule about players, eyes or code design usually carries over.

done when every skill in the route has a focus line.

## 5. load lazily

- read each SKILL.md in the route. open a side file only when its "read when" matches what you are doing now.
- a stage change, a new domain, or a blocker that the route cannot answer means routing again from step 2. the old route is dropped, not stacked.
- the project's own docs outrank any skill. where a skill and the repo's agent guide disagree, follow the repo and say so.

## 6. say the route

tell the user the route in a few lines before working:

```
route: roblox project, modeling stage build
- primary: roblox-environment (blender section, 3d models; skip terrain)
- supporting: roblox-polish (ladder step 1), roblox-verify (model shots)
- reference: roblox-engine (mesh import limits, when importing)
- skipped: roblox-gameplay, roblox-platform (no systems or sales in this piece)
- reading: AGENTS.md, docs/game/style-brief.md, docs/game/references/sword.md
```

then start. if the user corrects the route, re-route and continue.

## side files

- [routes.md](routes.md): environment signals, domain and stage tables, and focus lines for borrowing skills across environments. read at step 1 and step 3.
- [docs-layout.md](docs-layout.md): how a repo's agent docs are laid out and kept true: guides, rule docs, command reference, roadmap, deferred register, plans. read when a repo has no agent guide, or when adding or moving a doc.
