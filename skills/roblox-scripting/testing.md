# testing

test behaviour at the cheapest place that still tells the truth. a test earns its place by failing when the feature breaks: see every new test fail once (write it before the fix, or break the line it guards, run, restore). one that stays green is deleted.

## where each test runs

| claim | where | proves |
|---|---|---|
| rules, validators, formulas, state machines, encoders | lune, [artifacts/lune/harness.luau](artifacts/lune/harness.luau) | the logic only. runs in seconds on every change |
| a module's contract with real instances and services | Studio specs, [artifacts/studio-tests/](artifacts/studio-tests/) | the module in the engine, not networking |
| client-server, replication, input, physics, several players | playtest, `roblox-verify` [playtest.md](../roblox-verify/playtest.md) | what Studio observed |
| teleports, real purchases, policy, cross-server messaging | a published test place | Studio cannot simulate these |

name the claim before picking the place. never report a lune pass as proof that networking works.

## what to test

- public functions, the same ones other code calls, with known literal expectations (deposit 100 into 50 = 150).
- a matrix per public function:
  - normal: each valid use.
  - refused: bad input, not allowed, not enough, on cooldown, failed dependency. assert the reason code and that state did not change.
  - edges: 0, 1, max, empty, duplicate id, unknown id, expired, exactly at the limit.
- anything a client can reach: the exploit tests below.
- invariants for value code (wallet, trade, crafting, inventory): run a few hundred commands from a seeded `Random` and assert after each one what must always hold: no balance below 0, a trade moves items and creates none, the total across both players is unchanged. the seed goes in the failure message so the run repeats.
- dependency failure: the data adapter throws, throttles or returns old data; a reply never arrives. the module ends in a known state.
- content lint: authored config against design rules (every attack has at least 0.45s of startup, every shop item has a price and an icon).
- every bug fixed gets one test that failed before the fix.
- migrations: each numbered step gets a test from a literal old save to the expected new save, plus one test that runs the whole chain from the oldest version.

## exploit tests

every function a client can reach (a remote handler, a prompt, a command) gets these, and every reward source gets them before it ships. each asserts the reason code and that state did not change.
- hostile payloads: nan, infinities, negative and fractional counts, wrong types, nil, a missing argument, an extra argument, a 100,000 character string, a table nested 50 deep, a table where an id belongs.
- someone else's things: another player's instance, item id, plot or pet; an instance that is not in the place the server expects; an id that exists in config but is not owned.
- a client-declared outcome: a price, a damage number, a hit position, "i won". the server's own value is the one used.
- out of state: the action while dead, mid-trade, on cooldown, in the wrong zone or round phase, before data has loaded, after the round ended.
- races: the same request 20 times in one frame with `task.spawn`. the end state equals one request ([artifacts/studio-tests/Bank.spec.luau](artifacts/studio-tests/Bank.spec.luau)).
- replays: the same request id, or a stale revision, sent again. the second is refused or is a no-op.
- floods: past the rate limit the handler refuses without doing the work, and warns once per window, not once per call.
- leaving mid-action: the player is removed between the first yield and the grant. nothing is granted to a gone player and nothing is lost from the save.

## test first

where a bug costs players real things: currency, trade, shop purchase, inventory, save load and migration. these get the full matrix, races and dependency failure before onboarding flows and funnels get any.

## what not to test

- smoke tests that check a module loads, a function exists or a value is not nil. they pass while the feature is broken.
- tests for removed features. a deletion is checked once (grep, a playtest), not guarded forever.
- private helpers and internal fields. a test that breaks on a refactor that kept behaviour is testing the wrong thing.
- expected values computed the way the code computes them.
- whole-table snapshots when one field matters. assert the field.
- trivial getters, config literals, engine behaviour (that `Destroy` destroys).
- the same behaviour at three layers. when shallow modules are merged into a deep one, delete their old tests and test the new interface once.

a handful of sharp tests per module beats a long list of shallow ones.

## fakes

- fake only at a seam (see [design.md](design.md)): clock, random, data store adapter, remote sender, another system passed into `Init`.
- a fake implements only the methods the module calls, plus failure switches (`fake.FailNext = "Throttled"`).
- recording fakes for outputs: a fake remote stores each `FireClient` call so the test asserts what was sent.
- no fake Roblox. if a fake needs more than a few instance methods, the test belongs in Studio.
- seeded `Random.new(seed)` passed in, so random outcomes repeat.

## lune tests

- for modules with no `game`, `Instance`, services or yields at require time. keep rules that way so they stay testable here.
- [artifacts/lune/harness.luau](artifacts/lune/harness.luau) loads a module with a stubbed `script` and `require`, and a fake clock: `task.delay`, `task.defer` and `workspace:GetServerTimeNow()` only move on `Harness.Advance(seconds)`. `os.clock` stays real, so a module tested here takes its clock from those or as a parameter.
- a module that calls `game:GetService` or `Instance.new` at load is not pure. pull the logic into a pure module and keep the shell thin.
- run them on every change: `lune run lune/tests/<name>.test.luau`. a failure exits non-zero.

## Studio specs

- spec files are ModuleScripts named `<Module>.spec` under `ServerScriptService.Tests`, synced only by the test project file. each returns `function(t)` and calls `t.test(name, fn)`.
- run during a playtest with the studio mcp `execute_luau` (Server, or Client for client modules): `return require(game.ServerScriptService.Tests.TestRunner).Run(game.ServerScriptService.Tests)`. it returns and prints one summary line.
- each spec builds what it needs under its own folder and registers `t.cleanup` to destroy it. no spec depends on another's leftovers or order.
- module state persists across runs in one playtest. build fresh state per test (`Bank.NewAccount`) or restart the playtest.
- a framework only when the project already has one or needs async matchers and mocks: use jest-lua. the runner artifact covers the rest.

## order

lune tests on every change, Studio specs before calling a piece done, then the playtest from `roblox-verify`.
