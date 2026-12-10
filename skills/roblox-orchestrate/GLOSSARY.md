# Roblox Slop Skills

Skills that take a Roblox game idea from plan to polished, verified build, split across agents by domain.

## Work

**Piece**:
One unit of work on the dependency graph, in one domain.
_Avoid_: task, ticket, job

**Solvable piece**:
A **Piece** small enough to build in one agent session and check alone against its own **Done bar**.
_Avoid_: atomic task

**Frontier**:
Every **Piece** or open decision whose blockers are all done, so it can start now.

**Tracer bullet**:
The thinnest end-to-end version of a system that works, built before anything is widened.
_Avoid_: MVP, prototype

**Route**:
The few skills a task loads for its current stage: one primary, up to two supporting, reference on demand, each with a **Focus line**. Re-picked when the stage changes.
_Avoid_: loadout, skill list

**Focus line**:
One line naming which part of a skill applies to this work and which to skip, so a skill from another environment can be borrowed.
_Avoid_: filter, scope note

**Slice**:
The smallest playable version of the core loop in one **Zone**, greyboxed and played by the user before the game widens.
_Avoid_: demo, MVP

**Standing rule**:
A hard rule the user stated ("this zone is always dark"), written in the decisions note and checked against every **Piece**.
_Avoid_: preference, note

**Pillar**:
One of a game's three design choices, written as one thing over another ("cosmetics over paid power") in the decisions note. Every system serves at least one and breaks none.
_Avoid_: goal, value

**Gap**:
The one shortfall a content exploration serves (first session, progression, drought, a motivation, a loop step, social), named with its evidence.
_Avoid_: opportunity, need

**Idea card**:
One proposed piece of new content written as the player meets it and as the team builds it, with its gap, loop step and kill test.
_Avoid_: pitch, feature request

**Evidence**:
Logs, test output, screenshots or profiler numbers that prove a **Piece** works. A claim without it is not done.
_Avoid_: proof, confirmation

## Play

**Zone**:
A named area that changes rules and presentation together (ui, music, lighting, spawns), read from one module.
_Avoid_: region, area

**Screen map**:
The ui's zones (center keep-clear, top center, notification spot, edges, bottom center), each with one owner and a slot limit. A full zone queues or collapses, never overlaps.
_Avoid_: hud layout, safe zone

## Polish

**Ladder step**:
One of the three stages every **Piece** climbs: blockout, detail and vary, combine and layer.
_Avoid_: pass, level, phase

**Polish tier**:
How much polish a **Piece** gets, set by how much the player sees it: hero, common or background.
_Avoid_: priority, quality level

**Style brief**:
The short written description of theme, palette, materials, lighting, detail level and ui style that all visual work is judged against.
_Avoid_: art direction doc, mood board

**Reference sheet**:
The written expansion of a reference image, game or asset: concrete details big to small, palette, style rules, signature details, what is good and bad, and the user's change. The spec a piece is built and scored against.
_Avoid_: moodboard, inspiration

**Landmark ring**:
The surroundings or supporting systems a central thing needs to work and to look believable.

**Beat sheet**:
The timed list of an effect or ability's stages (anticipation, travel, impact, dissipation), with what shows and what the gameplay does at each time.
_Avoid_: storyboard, timeline

## Verification

**Shot list**:
The fixed camera positions reused every round, so before and after screenshots show the same view.

**Comparison board**:
One image of labelled panels side by side: before and after, round by round, or variants of one setting, all from the same **Shot list** camera.
_Avoid_: collage, montage

**Critic**:
A fresh subagent that scores a **Piece** from its **Evidence**, the **Style brief** and a rubric, without the builder's notes.
_Avoid_: reviewer, judge

**Status word**:
The strongest true word for a change: written, compiles, played, or seen by the user. Never rounded up.
_Avoid_: done, working

**Done bar**:
The minimum **Critic** score per metric for a **Polish tier**, with no major findings left.
_Avoid_: acceptance criteria, quality gate

## Models

**Model class**:
A group of AI models matched to work by difficulty: heavy, standard or light.
_Avoid_: model tier

**Game notes**:
The per-project folder of lasting state (**Style brief**, **Shot list**, the **Piece** graph, scores, decisions with the **Pillars** and **Standing rules**, the game's words, the idea backlog, the feedback log) that every agent reads at the start and updates at the end.
_Avoid_: memory, scratchpad
