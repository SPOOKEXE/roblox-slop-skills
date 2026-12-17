# Plan template

Copy the block. Keep the order: a reader who stops after Decisions can still judge it. Delete guidance lines. A section that does not apply keeps its heading and one line saying why.

Say each fact once. Known rows have numbers; Joins, Goes away and Slices point at `K3` and add only what is new.

Names that do not exist yet are written `Name` (new) the first time, recipes too: `just crates` (new). Something the history removed, cited as evidence, is `Name` (gone). The checker and the reader can then tell proposal, fact and past apart.

```markdown
# <System> plan

**Status: proposed.** Branch: new | modernise | faster | harden. Checked against <commit> on <date>.

## Goal

One sentence on what people will see. Then the budgets:

| budget | limit | scene, size, machine, build | today |
|---|---|---|---|

Real uses: ... References: what we take, what we leave, the scene and count that proves it.

## Decisions for you

| # | question | recommended | if not |
|---|---|---|---|

Assumed, say if wrong: ...

## Known

| # | part | where | gives | must change |
|---|---|---|---|---|

## Unknown

| # | question | matters because | probe | settles | answer |
|---|---|---|---|---|---|

## Joins

| kind | from | to | what crosses | owner | when | if missing or stale |
|---|---|---|---|---|---|---|

Not touched: ...

## Model

**Rule:** one sentence.

Shape: a small text diagram, or a few lines. Rivals and why they lose.

### Use and avoid

| use | pays when | avoid | because |
|---|---|---|---|

## Placement

| data | lives | who marks change | crosses, bytes a frame | decides or only shown |
|---|---|---|---|---|

| stage | thread or queue | may wait for | grain |
|---|---|---|---|

## Instruments

| counter or span | at which dispatch point | unit | proves |
|---|---|---|---|

Cost off, cost on, where the late analysis runs, the command that prints the report.

## Goes away

| old part | keep, modernise, replace, delete | proof | in slice |
|---|---|---|---|

## Slices

| id | what | done when | command | cost limit | stop when |
|---|---|---|---|---|---|

Per visible slice: actors, settings with ranges, the walk.

## Not doing

## Changed from the note

Only for harden: what the note said, what the plan says, why.

## Tried and rejected

| idea | number | why | reopen when |
|---|---|---|---|
```

## What a filled row looks like

Weak, and why:

- Known: "replication handles this". No place, no name: it was never checked.
- Unknown: "GPU performance". Not a question, so nothing can answer it.
- Slice: "X2 packed state, done when it works well". Nobody can fail it.

Strong:

| id | what | done when | command | cost limit | stop when |
|---|---|---|---|---|---|
| S3 | world colliders sent to the device, changed rows only | P5: 200 boxes rest on floor, ramp and hull, none deeper than 3 cm. P6: 0 bytes sent in a still scene | `just gpu-body-field-bench` | 3 ms a step at 100,000 bodies | upload over 1 MB a frame with 1 % moving |

| # | question | matters because | probe | settles |
|---|---|---|---|---|
| U2 | how many of 8,500 tables a frame are new content? | a cache only pays on repeats | count by content hash for 100 frames | under 30 % repeats: drop slice S4 |

## As it is built

The same file becomes the record: status per slice in one table and nowhere else, numbers replace targets, "Changed from the plan" says what and why, rejected ideas move to their table with a number. Finished plans shrink to what is true, or are deleted when the code and its docs say it all.
