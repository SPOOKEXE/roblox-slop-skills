# design

how to cut a system into modules, where to put seams, what to name things, and which choices to write down.

## deep modules

- a deep module has a small interface and a lot of behaviour behind it. callers learn little and get a lot. `Doors.HandleState(door, action)` hides every door kind.
- a shallow module has an interface as big as its body: pass-through wrappers, one-line getters, a "manager" that forwards every call. merge it into its caller or its callee.
- delete test: if deleting a module and inlining it into its callers removes no real work, it was not earning its keep.
- depth is measured at the interface (how much a caller must know), not by line count.
- changing a data shape: add a getter, move callers onto it one system at a time, and delete the old shape only when nothing reads it.
- before writing a new module, map the existing ones: where the data starts, which way it flows, what the tests already say. reuse or deepen before adding.
- for a tricky function, write its one-sentence purpose before its body. if the sentence needs "and", it is two functions.

## seams and adapters

a seam is a place where behaviour can be swapped without editing the caller. an adapter is one implementation plugged into it.
- one adapter is a guess at a seam. two adapters (usually live and test) make it real. do not add the seam until the second one exists.
- classify each dependency before choosing how to test across it:

| dependency | roblox examples | how to handle |
|---|---|---|
| in-process | rules, validators, formulas, state machines, encoders | no seam. merge and test through the public functions directly, in lune. |
| local stand-in exists | time (`os.clock`, `task.delay`), random | inject a fake clock or seeded `Random` through `Init` or a parameter. |
| owned but across a boundary | remotes, attributes, another system | pass the sibling or a send function into `Init`. tests pass a recording fake. |
| true external | DataStoreService, MarketplaceService, MessagingService, HttpService | one thin adapter module per service. tests use an in-memory adapter with failure injection. |

- internal seams (private helpers the module's own tests use) stay private. do not widen the public interface because a test wanted in.
- the engine itself (instances, physics, replication) is not faked. test it in Studio (see [testing.md](testing.md)).

## layers

- core rules are pure: no instances, no services, no yields. they take plain data and return plain data or `(ok, reason)`.
- the service layer owns state, calls the rules, talks to remotes and data adapters.
- adapters touch instances, ui and effects. dependencies point inward only. a rule module that requires a service is a layering bug.

## design it twice

for a module many others will call (inventory, combat, data), sketch two or three different interfaces before building one:
- the smallest possible: one to three entry points.
- the one that makes the most common caller trivial.
- the one with the most flexibility.

compare them by how much a caller must know, where future changes would land, and where the seam sits. pick one, or combine the best parts, and say why in one line.

## domain language

- code uses the game's words. if the design calls it a "run", the module is `Run`, not `Session`, `Match` or `Round`. one word per concept, everywhere: code, remotes, ui text, saves, tests.
- when a word is fuzzy ("account": the player or their save?), settle it before writing code, and rename the code when the word changes.
- check code against the words. if the design says a trade can be partly cancelled but the code cancels all of it, one of them is wrong.
- invent edge cases to sharpen a term: "can a player be in a party of one?" answers decide data shapes.

## decisions

record a choice in `docs/game/decisions.md` (one line: date, decision, why) only when all three hold:
- hard to reverse: changing it later costs real work (save formats, wire formats, data library, remote layout).
- surprising without context: a later reader would want to "fix" it.
- a real trade-off: there was a credible alternative.

good entries: "hits are client-claimed and server-checked, not server-raycast, because of latency feel"; "inventory saves as a versioned buffer, not a table, to fit the 4 MB key limit"; "no `Touched` for damage, spatial queries only". note the rejected option when someone would suggest it again. skip easy, obvious or reversible choices.
