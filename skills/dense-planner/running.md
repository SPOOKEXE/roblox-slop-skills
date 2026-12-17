# Running a plan

For building, resuming or auditing a plan. The user runs goals over many agents and days, so most loss came from the run and not the design.

## Start of every run

Check each open line against the code before work: status drifts both ways. Of four items thought done, two were not; another plan listed eight steps and six were built. Fix the plan first, commit that, then begin.

## Slice 0: the run setup

Only for several agents. The first physics code of one goal landed 11 hours after seven helpers started, for want of this.

- **Landing**: how one agent commits only its own hunks in a shared tree, or its own worktree if the user allows the disk. A script in the repo, proven end to end by one agent before others start.
- **Builds**: locked or separate, low priority, few jobs. The fast loop for this work in seconds, named.
- **Ownership**: each file or module has one owner; neighbours are named in each brief.
- **Durable place** for briefs, scripts and results inside the repo's cache or data folder. `/tmp` is memory and dies at reboot, and it took scripts and briefs with it.
- **Machine rules** as a lock or a scheduler, not a sentence: four agents broke a written rule. One owner of the GPU, the game, the prefix.
- Start two or three helpers, see one landing each, then widen. First commit within about 20 minutes, and notes in the plan as you go: a usage limit arrives without warning.

## Machine limits

`nice` and few build jobs do not limit the GPU. Any GPU or game run has a frame cap, a small size, a time limit and a memory check before, and you look for leftover processes by the id you kept. Uncapped runs filled a 24 GB card and froze the desktop. Work that counts (hashes, bytes, instructions) may run in parallel; work that times runs alone.

## A brief

A shared rules file, then a short task: plan section and promise ids, files owned, neighbours, what exists, the fast command, the measuring method with its run count, stop rule, "check what exists first". The report answers each promise id: done with the command and result seen, or not done with the reason. Ask for what was not verified.

## Finishing a slice

1. The lead re-runs the gate itself before a box is ticked. Helpers' "done" was wrong often enough.
2. Round one of review: against the promise list, line by line. It found skipped audit logs, panels and measurements.
3. Round two: use the real product, look at the picture, listen. One look at the editor found two faults after 468 tests had passed.
4. Every bug found gets a test that fails before and passes after. A check also needs a minimum count of cases and one planted failure, or it can pass on nothing.
5. The replaced path is gone. The plan has the numbers. Commit names only your changes.

## Stuck

- A hard item gets a reproduction, a command in seconds, a pass number and a time box before theories.
- Three failed theories, or the box is spent: read history, ask what different model removes the problem, tell the user in two lines.
- The user's hunches were mostly right (race, batching, profiler cost, replay, making stale reads harmless). Test theirs first, cheaply.

## Leftovers

"Still open" lists were pasted back as the next goal time after time, and "defer or build?" was answered "build". So finish what can be finished. What stays open has one of three reasons: a missing outside thing, a user decision, a cost far above the gain with numbers. It goes where the repo keeps deferred work.

## Keeping the plan true

One status per item, in one table; other places link to it. Split a half-done item, do not annotate it. Tick and prune in the commit that closes it. Record what changed from the plan and why. When all is done the plan shrinks to the truth or goes, and the roadmap line says what was built and what it costs.
