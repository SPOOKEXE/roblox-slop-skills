# Modernise and remove

Modernise the idea, not only the code. A clean port of something nobody needs any more is wasted work.

## Four questions for each old part

1. Is its problem already solved elsewhere, or gone?
2. Have the types, owners or boundaries around it changed?
3. Would keeping it make two ways to do one thing?
4. What does it know that the new one must keep? Read its history and comments: odd code is often a fix.

## Dispositions

| | when | proof in the plan |
|---|---|---|
| **keep** | does its job, on no budget's list | one line |
| **modernise** | right idea, old form | what changes, behaviour held by which test, what it gains in a number |
| **replace** | goal holds, design does not | the new part, callers moved in which slice, what old data does |
| **delete** | superseded or unreachable | the dead-code proof below |

## Dead-code proof

Static search alone misses half of it in both directions. Use what applies:

- callers: none in code, scripts, configs, examples, tools, generated files
- names built at run time: reflection, string lookups, registries, serialised type names
- **a fired counter** at zero across the real scenes, not just tests
- only its own tests hold it up: they go with it
- saved or sent data that still contains it: keep the reader, with the version at which it goes
- settled switches: the losing path of a decision older than a week or so. One repo had 595 documented switches, each doubling paths for every reader and test

Delete in its own commit, in the slice that made it dead. Git is the archive: no commented-out code, no "legacy" folder, no test that asserts the thing stays gone. Update comments and docs that name it.

## Hundreds of like items

For switches, settings, handlers, formats or copies, a table row each is unreadable and hand sorting is wrong. Write a small census script:

1. One line per item with facts a script can read: where, default, age, callers, last time its value differed in a stored run.
2. Rules that put each item in exactly one class. The classes add up to the total, and the plan shows the sum.
3. The plan has a row per class: count, rule, disposition, proof, slice. The names go in a list at the end, in a block opened with ```` ```names 184 ````, which the checker looks up and counts.
4. Read five of each class by hand. One wrong means the rule is wrong, not the item.
5. Delete in batches of about ten names a commit, so a bad one is found by bisect.

**Move defaults before deleting.** When a script or config turns the shipping path on, the tests run the old one: 80 of 184 settled switches in one repo were on only through the launch script. First make the code's own default the shipped one and run the tests, then delete.

## What to look for

| smell | modern form | gate |
|---|---|---|
| work redone each frame | version or dirty bit at the write | the counter shows skips |
| poll or sleep loop | event, or wait with a deadline | wakes a second |
| one lock round a big structure | owner thread with a queue, shards, or a snapshot | wait time, not lock count |
| scan by name, branch chain on strings | enum, table, index | |
| pointer-linked nodes in a hot loop | dense arrays and handles | cache misses on the chain |
| allocation each tick | reuse, arena per frame | allocations a tick: 0 warm |
| one call per item across a boundary (GPU, script, network, disk) | batch with one header | calls a frame |
| CPU rebuilds what the GPU could keep | resident buffer, changed rows | bytes a frame, still scene |
| blocking readback, blocking file or net I/O | late result, async I/O | longest stall |
| global state that exists once | per-context struct | two instances in one test |
| hand-made copy of a library or engine part | the shared one | behaviour test |
| timing code spread around | dispatch-point hooks | [profiling.md](profiling.md) |
| feature made for one caller | composition of general parts | two unrelated users |

**Newer is not faster by default.** Wide SIMD noise lost to scalar, GPU-resident bones lost frames, one runner for every graph cost 7 to 60 times a plain loop. A hot path gets an exemption from unifying: share the compile step and the hooks, keep the inner loop. Any "modern" swap on a hot path has a gate written before it is built and a stop rule.

## Moving without breaking

- Small steps, each shippable; risky one alone.
- Header and file moves in their own commits, with no behaviour change.
- Parity class per change: **exact** (same output), **equivalent** (same end state, other order), **divergent** (changed on purpose, within stated limits). The class picks the proof: hash, state compare, measured limit. Run the old against itself first: some systems disagree with themselves.
- New path behind a switch only while it is unproven, and the plan names the slice where the switch and the old path go.
- A format change states version, reader for the old one, and one real old file as the test.
- Platform limits found on the way go in the plan: they decide the next design.
