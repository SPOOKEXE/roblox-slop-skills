# Roblox Slop Skills

Skills that take a Roblox game idea from plan to polished, verified build, split across agents by domain. `dense-planner` plans complex systems outside Roblox.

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

## System planning

Terms of `dense-planner`. Its files write **Plan slice** as "slice"; in every other skill "slice" is the playable **Slice**.

**Plan file**:
The one document a fresh agent can build a system from without asking, made of sourced facts, decisions, numbers and **Gates**.
_Avoid_: design doc, spec, notes

**Source tag**:
The mark on a claim saying where it came from: measured, read in code, said by the user, from the web, or a guess.
_Avoid_: citation, confidence

**Unknown**:
A question the design leans on that nobody has answered yet, written with its **Probe** and what each answer changes.
_Avoid_: risk, concern, open item

**Probe**:
The cheapest test that settles an **Unknown**, doing the same operation the design will do.
_Avoid_: spike, experiment, prototype

**Join**:
A place where two systems share data or a step, with one owner and a stated result when one side is missing.
_Avoid_: integration, dependency

**Link**:
A reference from one thing to another, with a lifetime and a way to catch a stale one.
_Avoid_: pointer, relation

**Map**:
The change of one form of data into another, stated as exact or lossy. Not a game map.
_Avoid_: conversion, transform

**Deciding rule**:
The one sentence in a **Plan file** that settles cases nobody listed.
_Avoid_: principle, guideline

**Residency**:
The one place a piece of data lives (processor, graphics card or disk), and what crosses when it changes.
_Avoid_: location, storage

**Disposition**:
The fate a **Plan file** gives each old part: keep, modernise, replace or delete.
_Avoid_: status, action

**Plan slice**:
One narrow step of a **Plan file** that leaves everything working and has its own **Gate** and **Stop rule**.
_Avoid_: phase, milestone, sprint

**Promise**:
A numbered result a **Plan slice** must deliver, answered one by one when the slice is reported.
_Avoid_: requirement, goal

**Gate**:
The number or observable fact, and the command that shows it, that a **Plan slice** passes or fails. Not a game gate that holds a player back.
_Avoid_: acceptance criteria, done when it works

**Stop rule**:
The result that ends work on a **Plan slice** and sends it back to planning.
_Avoid_: fallback, time limit

## Models

**Model class**:
A group of AI models matched to work by difficulty: heavy, standard or light.
_Avoid_: model tier

**Game notes**:
The per-project folder of lasting state (**Style brief**, **Shot list**, the **Piece** graph, scores, decisions with the **Pillars** and **Standing rules**, the game's words, the idea backlog, the feedback log) that every agent reads at the start and updates at the end.
_Avoid_: memory, scratchpad
