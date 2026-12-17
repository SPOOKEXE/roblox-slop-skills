---
name: dense-planner
description: Plan a complex system before it is built. Use when asked to plan, design, remake, modernise or optimise a system, to turn a roadmap line, idea note or old plan into a build plan, or to "plan before work". Covers knowns and unknowns, joins, CPU/GPU and threads, profiling, dead code. For Roblox games use roblox-plan.
---

# Dense planner

The result is one **plan file** that a fresh agent can build from without asking, and the user can judge in five minutes. Dense means every line is a sourced fact, a decision, a number or a gate. 7 to 25 KB is the size that gets built.

Plan only. Reading, counting and short probes are planning; product code is not. Building starts when the user says so.

**Tags.** Every claim the plan leans on carries its source:

| tag | means |
|---|---|
| `[M]` | measured here: name the run or command |
| `[C]` | read in code: `file:line` |
| `[U]` | the user said it |
| `[W]` | a paper, video or web page says it |
| `[G]` | guess: it goes in Unknown with a probe |

## 1. Route

Pick the branch. It decides what you read and which steps carry the weight.

| ask | branch | read now | weight on |
|---|---|---|---|
| a new system, or "remake X as Y" | **new** | [coverage.md](coverage.md) | steps 4, 5 |
| update, clean up, consolidate, "modernise" | **modernise** | [modernise.md](modernise.md) | steps 3, 7 |
| too slow, too big, too many | **faster** | [performance.md](performance.md) | steps 3, 6 |
| an idea note, pasted list or old plan | **harden** | [coverage.md](coverage.md) | steps 2, 3 |

This is the first read; steps 4 and 6 say when another file is earned. Two branches may apply; name the primary. Work that fits in one sitting gets a plan in chat (goal, what exists, what changes, gate) and no file.

Done when the branch is named and you know the repo's own place and rules for plans (its roadmap, plan folder, agent guide). With none, use `docs/system-plans/<name>.md`.

## 2. Intent

The ask is usually 1 to 10 lines: wants, "generalise", a video. It leaves out the same things each time, so write them down yourself, each tagged:

- **Goal** in one sentence, in terms of what a player, user or developer sees.
- **Real uses**: two or three concrete ones. They shape the data model more than any list of features.
- **References** turned into a scene and a count: "50 cloths, 0 crossings", not "like the video". One line each: what we take, what we leave.
- **Budgets**: ms, bytes, build time, at a named scene, size, machine and build type. A goal with no number has no end.
- **Assumptions** in the user's terms: what survives a restart, who can do it, what a script sees, what happens at the edge.

Search the history too: `git log --all` over the area, old plans, rejected tables. A rejected idea is a verdict on one attempt at one time; note what would reopen it.

Done when each of the five has an entry, and nothing in them was only implied.

## 3. Survey: known, unknown

Fill two tables from the code as it is today, not from docs.

**Known**: number (`K1`), part, where (`file:line`), what it gives, what must change. Later sections refer to `K1` and add only what is new there: each fact is written once.

- Before a name enters the plan, find it in the code. The asked-for thing often exists already, in pieces: search for what it does, not only for its name.
- Before a thing is changed or deleted, list its callers.
- Before a data model is chosen, count the real data (43,644 parts had 33 distinct materials; that count changed a design). Write the counting command beside each count and run it again before step 9: the checker counts only `names` blocks ([modernise.md](modernise.md)).
- An existing counter or report is Known only when its number is filled in on the path that ships. One engine's byte counts read 0 on its default transport, and a plan built on them would have measured nothing.

**Unknown**: question, why it matters, the cheapest probe that settles it, what each answer changes. Run the probes that take minutes now and write the result in the answer column. A probe does the exact operation the design will do: one that skipped the reset said 2 to 5 ms, the real thing took 11 to 18.

Baseline numbers come from the repo's own profiler or benches: few runs, quiet machine, work counts beside times. When a number is suspicious, audit the profiler first ([profiling.md](profiling.md), self checks).

Read it yourself when it is under about 15 files. Over that, send up to four read-only readers, one area each, that return table rows with `file:line`, not prose. Without helpers, do one area at a time and write its rows before the next.

Done when every name is verified, every `[G]` the design leans on has a probe, and another read would not change a row.

## 4. Joins

Most plans fail between systems, not inside them. List every place where two things meet:

| kind | means | must state |
|---|---|---|
| **join** | two systems share data or a step | who owns it, who writes, when (tick, frame, late), what happens when one side is missing |
| **link** | one thing refers to another | the handle, its lifetime, how a stale one is caught |
| **map** | one form becomes another | both forms, exact or lossy, the version, what old data does |

Branches new and harden walk the areas in [coverage.md](coverage.md) once: one line per area, and "not touched" is a fine answer. Modernise and faster follow the callers of each changed part instead.

Done when every system in the Known table is in a join or marked not touched, and each join has one owner.

## 5. Model

- **One deciding rule** that settles cases nobody listed. "A fixed tick never reads a GPU result" settled a whole tier of design.
- **Generality gate**: a request to a lower layer names what can be composed from what exists today, two unrelated users, and why composing falls short. Composition is the default route.
- **Rivals**: the two or three real alternatives, with why they lose. Where many parts must agree exactly, include one model that removes the need to agree.
- **Behaviour apart from method.** Gates are written on behaviour, so a better method can replace the first without a new plan.
- **Use / avoid**: existing parts, libraries and techniques to use, with the condition that makes each pay; those to avoid, with the number or reason. Check a library or API against its current docs before it goes under "use".

Done when the rule is one sentence and a new case can be answered from it.

## 6. Placement and instruments

First say whether there is a hot path: work per frame, per tick or per item in the thousands. With none, write that in one line, name the one or two counters that prove the result, and go to step 7.

With threads, a GPU or a budget in ms, read [placement.md](placement.md) and write the **residency table**: each piece of data, where it lives, who marks it changed, what crosses and how many bytes a frame, whether the result *decides* or is *only shown*. Then the thread table: each stage, its owner, what it may wait for.

When the repo's profiler cannot already answer the budgets, read [profiling.md](profiling.md). Instruments sit at the shared dispatch points, so a later slice is measured by what is already there: counters always on, time sampled, analysis on another thread. Slice 1 hooks the points its own question needs; each slice adds its own before its change.

Done when every stage has a place with a reason, a counter, and a cost limit, or the plan says there is no hot path.

## 7. What goes away

Every plan removes something. Give each old part a disposition: **keep, modernise, replace, delete** ([modernise.md](modernise.md) has the proof each needs). A slice that replaces something ends with the old path gone in the same slice. Two live ways to do one thing is an unfinished slice.

Done when every old part named in Known has a disposition, or the plan says the area is new.

## 8. Slices

- **Slice 0**, only when several agents will build: the run setup ([running.md](running.md)).
- **Slice 1**: the riskiest unknown, as the smallest thing that runs end to end, with only the counters that answer it.
- Then narrow slices, each leaving the tree working. One that covers "phases 0 to 4" needed three to six rounds; a narrow one needed one.
- **Last**: with budgets in ms or bytes, three optimisation rounds against them. Then prune the plan.

Each row: id, what, **done when** (a number or an observable fact, and the command that shows it), cost limit, stop rule. Number each promise (`P1`, `P2`) so a report must answer it. Words like "smooth", "rests" and "fast" get a number.

Each slice a person can see or touch also lists its actors, its settings with legal ranges and what zero and junk do, and one walk through the real product. Passing tests with a broken product was the most common reason the user had to step in.

Done when a stranger could tell, for each row, pass from fail.

## 9. Check, then ask

1. Write the plan with [plan-template.md](plan-template.md).
2. Run `python3 ~/.claude/skills/dense-planner/scripts/plan_check.py <plan.md> --repo <repo>`. It finds names, paths, `just`, `make` and `npm run` recipes that do not exist, gates with no number or command, unknowns with no probe. Fix every error; answer every warning. It cannot check counts or command options: run each command that exists today, or read its `--help`.
3. For a plan over about five slices, one cold reader (a fresh read-only agent given only the plan path and the repo) answers: what could you not start on, which claim is false in the code, which join is missing. Fix facts. Findings may not add scope.
4. Show the user: the goal, the rule, the slices, then up to six **decisions**, each with a recommendation and what changes if they say otherwise, then the **assumptions** to veto. Ask only what changes what people see, scope, publishing, or data kept; settle engine internals yourself and record them. Attach the picture when the question is about looks.
5. Stop. Tweak and show again until they are happy. A good plan ends with a ready `/goal` line.

Done when the checker passes, and the user has the plan and the questions.

## While it is built

The plan stays true or it is worse than none. [running.md](running.md) covers briefs, landing, machine limits, review rounds and pruning. Read it when asked to build, resume or check a plan. Leftovers are the next queue: an item stays open only for a missing outside thing, a user decision, or a cost far above its gain, with the numbers.

## Side files

| file | read when |
|---|---|
| [coverage.md](coverage.md) | branch new or harden; step 4 |
| [placement.md](placement.md) | anything runs per frame, per tick, on threads or on the GPU |
| [profiling.md](profiling.md) | instruments are planned, or a number looks wrong |
| [performance.md](performance.md) | branch faster; the optimisation rounds |
| [modernise.md](modernise.md) | old code is changed, replaced or removed |
| [running.md](running.md) | a plan is being built, resumed or audited |
| [evidence.md](evidence.md) | a rule here seems wrong for the case: what it came from, and how strong that is |
| [kit/probe.hpp](kit/probe.hpp) | a C++ project has no profiler: tested counters, sampled spans, background drain |
