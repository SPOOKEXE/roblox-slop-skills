# Evidence

Where the rules come from: a retrospective on 2026-12-18 over three projects' agent logs (about 4 GB, 291 sessions, 2026-11-18 to 12-18) and their repos. Six readers took a slice each; human messages were read in full, long sessions were sampled around turning points. Read this when a rule seems wrong for the case in hand.

**How strong.** One user, one machine, a month of logs. Many timings come from a desktop loaded at 9 to 60, so trust direction over size. "Landed" mostly means agents, git and docs said so. The prompts behind the engine's oldest, largest plans are not on the machine.

## The projects

| project | what it shows | result |
|---|---|---|
| atomic-game-engine (C++) | 36 system plans, ROADMAP with its own planning rules, long multi-agent goals | v0.27 closed twelve physics and streaming lines in about three days; most 50 KB plans unbuilt |
| victory-fork (Rust) | profiling a title from outside, a profiler that lied, hundreds of switches | 5 to about 23 fps; 30 not reached |
| EverythingOptimisations (C#) | one prompt to a shipped mod, 73 hooks, rig, profiler, dashboard | first plan 1.1 hours in, first hooks 2.9, release build 32.4 |

## What the user's prompts hold

Short: 1 to 10 lines. A capability list, "generalise", scripting access, "adapt current implementations", a video or paper, profiling, tests and demos, subagents, commit as you go. Rare: numbers, limits on scope, failure behaviour. Their own rules are in the engine's `ROADMAP.md`: plan the generalisation, plan first, show, tweak until happy, build once told, three rounds of optimisation, prune when done.

The best prompt was the mod's: a numbered priority list with profiling at 0, named areas, a workflow (local server, test all systems in one go), hooks that switch off, "deterministic" and "non-deterministic" modes, and "write a plan".

Where they had to step in, counted by hand over the engine and its plugin:

| cause | about | rule |
|---|---|---|
| tests pass, real use broken | 22 | step 8 actors, ranges, the walk |
| leftovers pasted back, deferral overruled | 17 | running.md, leftovers |
| too slow, no target was set | 14 | step 2 budgets |
| does not match a look shown late | 11 | step 2 references |
| process stuck or overdone | 10 | time boxes, five runs |
| intent nobody asked about | 8 | step 2 assumptions |
| not general enough | 6 | step 5 generality gate |

Of 92 questions put to them, the recommended answer was picked 49 times and another offered one 4 times. Free text answers changed the most.

## Good

- **Compact plans from a fresh survey landed**: a rule that settles new cases, slices with a number, decisions with a recommendation, cost limits with "stop and rethink", "changed from the notes". The plan they called very good did all of these.
- **Measure, plan, build the judge, then build.** The mod's rig came before its hooks.
- **Living record**: 29 commits touched the mod's plan, and dropped ideas kept their number.
- **A changed model beat a careful repair**: wormholes ended the seam problem that a strict portal plan had not; heaps that outlive their textures ended a four-day hunt in 40 minutes.
- **The user's own ideas**: counters for frequent spans, raw capture with later analysis, replay with bit parity, grouped switches, "why are we doing compute in submit?".

## Bad

- **Speculative size.** Plans of 50 to 87 KB fixed API names long before a build. The weak point in this evidence: plans that a goal pointed at were built whatever their size, so size may be a sign and not the cause.
- **Build before count.** 12,700 ported lines gave one proved gain, and 22 runs ranked nothing.
- **A named risk with no gate.** The node graph plan said "measure before migrating"; it was migrated first and cost 7 to 60 times a plain loop.
- **Text rules with no check.** Generality, "no tests during runs", and the runner's name were all written down and all broken. Hence a script for the plan's facts.
- **Profilers believed.** Over 20 separate lies over the three projects, all found by someone who disbelieved a number.
- **Verdicts from a bad instrument.** "30 fps is not reachable, the card tops out near 15" was said 19 days before 23.4 was measured.
- **`/tmp` as storage, one shared tree with a whole-tree hook, seven helpers at once.**

## Disagreements settled here

- *Profiler first or fixes first?* The user lists profiling first. The mod shipped 22 hooks off an outside profiler before its own was built, and that worked. So: outside tools on day one, your own counters in slice 1, the full dashboard when outside tools stop answering.
- *Deferred capture?* It was asked for and built. Counting made profiling cheap; deferring moved the analysis off the frame (107 to 2 us) but made capture no cheaper. The skill asks for both, in that order.
- *Keep grain and thresholds as constants?* The numbers here are starting points. Each plan probes its own.
