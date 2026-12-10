# testing

test behaviour at the cheapest place that still tells the truth. a test that would not fail when the feature breaks is deleted.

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
  - hostile (server-facing code): nan, infinities, wrong types, nil, huge strings, nested tables, another player's instance, a stale revision, a client-declared outcome.
- races: fire the same request many times in one frame with `task.spawn` and assert the end state equals one request.
- dependency failure: the data adapter throws, throttles or returns old data; a reply never arrives. the module ends in a known state.
- content lint: authored config against design rules (every attack has at least 0.45s of startup, every shop item has a price and an icon).
- every bug fixed gets one test that failed before the fix.
- migrations: each numbered step gets a test from a literal old save to the expected new save, plus one test that runs the whole chain from the oldest version.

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
- [artifacts/lune/harness.luau](artifacts/lune/harness.luau) loads a module with a stubbed `script`, `require`, `task.delay` and a fake clock (`Harness.Advance(seconds)`).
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
