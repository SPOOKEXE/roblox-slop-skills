# design

how to cut a system into modules, who owns save data, how systems reach each other, where files go, what config may hold, where temporary flows plug in, what to name things, and which choices to write down. the one-line rules are in SKILL.md (system structure); this file holds the reasons, the tests for each rule and the rest.

## deep modules

- a deep module has a small interface and a lot of behaviour behind it. callers learn little and get a lot. `Doors.HandleState(door)` hides every door kind ([artifacts/doors.md](artifacts/doors.md)).
- a shallow module has an interface as big as its body: pass-through wrappers, one-line getters, a "manager" that forwards every call. merge it into its caller or its callee.
- delete test: if deleting a module and inlining it into its callers removes no real work, it was not earning its keep.
- depth is measured at the interface (how much a caller must know), not by line count.
- changing a data shape: add a getter, move callers onto it one system at a time, and delete the old shape only when nothing reads it.
- before writing a new module, map the existing ones: where the data starts, which way it flows, what the tests already say. reuse or deepen before adding.
- for a tricky function, write its one-sentence purpose before its body. if the sentence needs "and", it is two functions.

## cutting systems

- cut systems by verb or aggregate (`Hatching`, `Trading`, `Purchases`), not by where the data is stored. a service named after a noun ("InventoryService") collects every feature that touches that noun until no one can read it.
- split at the size limits in SKILL.md (system structure), or sooner when one public api spans three or more nouns.
- getters take one key type project-wide (an id, or the instance, never both). twin getters per key type double the api and drift apart.
- one small driver per mode behind a common step interface (`Step(state, dt)`), not one driver with dozens of options and mode flags. an option bag that only some modes read is several modules pretending to be one.
- one live code path per feature. two copies of a flow (a "test" run and a live run) drift: fixes land in one, and a flag quietly makes the wrong one live.

## data ownership

- each top-level save key (coins, inventory, quests) has one owning system. only the owner touches the raw field, marks the save dirty and runs rollovers.
- other systems call the owner's named commands (`Wallet.Grant(player, amount, reason)`, `Inventory.AddItem`) and read through its getters. they never hold the raw profile or save table.
- every spend and grant goes through the owner, including purchases, rewards and admin commands. the log line, the dupe lock and the analytics event live there once.
- a direct write to a save field outside its owner fails review. [artifacts/check.sh](artifacts/check.sh) greps for it.
- getters are pure. a read never normalises, mutates or marks dirty. daily resets and other rollovers run once on load and inside the action that crosses the boundary.
- saves are versioned, because old and new servers read the same keys during a rollout. remotes are not: client and server ship together, so no fields or branches kept "so an older client still runs".
- migrations are numbered pure steps (`[3] = function(data) ... end`) run in order from the saved version, each with a before and after test. never `Ensure*` patches run on every load.

## dependencies

- siblings are resolved once in `Init` into typed locals (SKILL.md, system structure). [artifacts/system-loader.luau](artifacts/system-loader.luau) makes a missing or misspelled sibling a boot error.
- your own code is either there or a boot error. a guard that tolerates its absence (`if not Rewards then return end`, `if Rewards.SetBonus then`, a `pcall` around the call) turns a boot error into a player who is silently not paid.
- `Init` only stores siblings and builds state. calls into a sibling start in `Start`, when every `Init` has run, so boot order between systems never matters.
- registries (item kinds, commands, handlers) assert on duplicate names and freeze in `Start`, so a late or doubled registration is an error, not a silent overwrite.
- one library per job: one signal, one ui framework, one promise, one data library. a renamed copy of a framework is still that framework. a module that only forwards to a library is merged into its callers.
- a package nothing requires is removed in the same change that stopped using it. so are template leftovers (names, ids, places from another game).
- one entry script per side. the loader discovers systems by folder, not from a hand-kept list, so a new system cannot be forgotten, and a child it cannot load is a boot error, not a skip.

## layout by feature

- organise by feature: a feature folder holds its system, rules, config and adapters, so everything about trading is in one place.
- kind folders (`Util`, `Types`, `Enums`) live only at the shared root, and only for code with three or more feature callers. a one-file kind folder, or feature code in `Util`, is in the wrong place.
- one home per concept. rarity, time formatting and currency names each live in one module.
- a small helper defined in a third file becomes one shared helper.
- extracting a shared module migrates every caller and deletes the old copies in the same change. a half-migrated helper is two helpers.
- shared pieces (effects, sounds, helpers other systems use) live in a neutral module, never inside a feature that can be switched off.

## config and constants

- config is frozen data: `table.freeze`d tables of literals. no service calls, no system requires, no side effects.
- tuning numbers (cooldowns, prices, rates, sizes) live in config, not as top-level constants scattered through client and server files.
- a "must match" or "keep in sync" comment is a bug. import the value from its one home. the check script flags these comments.
- one unit system: simulate in one unit (studs, seconds) and scale only at display. two scales converted in many places disagree somewhere.
- server-only data stays on the server: admin lists, experiment assignment, drop weights the client must not see. everything under ReplicatedStorage downloads to every client.

## temporary flows

tutorials, onboarding, experiments and live events come and go. core code must not change when they do.
- they plug in through one seam: core asks a gate module by name (`Gates.IsAllowed(player, "Trade")`) or exposes a hook (`Hatching.Hatched`) the flow connects to. core holds no tutorial branches.
- an experiment is a config row (name, variants, owner, end date) read by one generic function (`Experiments.Variant(player, "ShopLayout")`), never a new method per test. assignment runs on the server.
- an experiment lives on a branch or behind a time-boxed flag deleted when it ends, never as a second live copy of the feature.
- a feature toggle is a named config flag with an owner and an end date. no "flip back later" comments.
- a disabled feature is removed or fully isolated. it never owns code that live systems need.

## dead code

- retired code is deleted with everything that named it (SKILL.md, system structure). what counts as dead: graveyard or old folders, temp or copy files, commented-out functions, a flag nothing flips, a config row nothing reads.
- an empty file or a module nothing requires is deleted. the check script flags both.
- "legacy" in a name means delete it or give it a real name.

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
- untrusted data is refined once, at the boundary where it enters (the remote handler, the save load). past that point functions take typed records and trust them. the same check repeated three layers deep means the boundary is in the wrong place.
- the test of the cut: the rules for a feature run in lune with no stubs beyond a clock. if they cannot, an instance or a service has leaked inward.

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
- a misspelled attribute, tag or asset name is fixed at the asset. never accept the typo in code as a second spelling.

## decisions

record a choice in `docs/game/decisions.md` (one line: date, decision, why) only when all three hold:
- hard to reverse: changing it later costs real work (save formats, wire formats, data library, remote layout).
- surprising without context: a later reader would want to "fix" it.
- a real trade-off: there was a credible alternative.

good entries: "hits are client-claimed and server-checked, not server-raycast, because of latency feel"; "inventory saves as a versioned buffer, not a table, to fit the 4 MB key limit"; "no `Touched` for damage, spatial queries only". note the rejected option when someone would suggest it again. skip easy, obvious or reversible choices.
