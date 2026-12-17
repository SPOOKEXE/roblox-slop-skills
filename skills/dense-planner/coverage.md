# Coverage

A list to walk once, one line an area. Its job is to catch the join nobody mentioned. "Not touched" is a full answer; a section of speculative API for each row is the failure (the 50 to 87 KB plans that did so were still "future work" months on, and one of 1,209 lines was deleted the day work began).

## What the ask leaves out

These were unsaid in prompt after prompt and corrected after the build. Write the answer, or put it in Assumptions.

| unsaid | ask yourself | what happened |
|---|---|---|
| lifetime | what survives a restart, a crash, a rejoin, an unload? | persistence was built, then removed six hours later: "the world starts afresh" |
| actors | every kind that uses it: free, editor, scripted and spectator cameras; characters, parts, NPCs, scripts; a late joiner; a host and a guest | "Cameras flying into it do not traverse" |
| variants | which shapes, kinds and sizes follow from the first? | "i want different shaped wormholes" minutes after the draft |
| ranges | each setting: lowest, highest, zero, negative, not a number, two extremes together | "some combination of numbers crashes the engine" |
| effect | does each setting change the output? | "half of clouds properties did not actually do anything" |
| control | who may see it, who may change it, does it act live, at rejoin, at restart? | asked for after release: live config, operator-only options |
| mixed versions | new with old on each end, with and without the mod or plugin | "works fine when clients join without" was asked, not planned |
| generality | the two unrelated users | "you are not generalising this" |
| proof | tests and demos, including an extreme one | "what tests and demos can you make" |

## Areas

Core: data model and units; ownership and lifetime; order within a tick or frame; errors and recovery; determinism, replay.
Outside: save format and old data; network and replication; scripts and public API; tools, editor, undo; input; UI; audio.
Load: first start, warm start, one, typical, ten times typical; idle (an idle thing should cost nothing).
Trust: hostile input, size caps, permissions, who pays for a flood.
Platform: other OS, no GPU, other vendor, low memory, headless.
People: docs, examples, migration note, what a script author must change.
Run: build time, test time, the profiler, logs when a limit drops work.

## Joins that were missed

- **Shared helpers.** A function due for deletion was used by four other systems. Search callers of everything that moves.
- **Names from memory.** A plan had a reference on the wrong class and named a service that never existed. A read-only map before code caught both.
- **Order of arrival.** A child arrives before its parent, a position before the origin it is relative to. State what is applied together.
- **The edge.** Positions past the range the wire can hold were clamped, so things were drawn in the wrong place. State the range of each mapped form and what happens past it.
- **A group across a cut.** Anything partitioned (cells, shards, batches) needs the rule for a thing that lies on the line.
- **Two limits at once.** CPU and GPU fixes each hid the other's gain.

## Hardening a note

Idea notes are often pasted chat output: feature lists, "you already have X", remote images. They hold wants, not design.

1. Keep each want as one line, tagged `[U]` if the user wrote it, `[W]` if it was pasted.
2. Check every "you already have" against the code.
3. Drop what no real use needs. Say so in Not doing.
4. Write "Changed from the note": what platform or code makes impossible, what is replaced, why.
5. An old plan gets the same: re-check its open lines against the code, since status drifts both ways, and ask whether the goal still holds before its method.
