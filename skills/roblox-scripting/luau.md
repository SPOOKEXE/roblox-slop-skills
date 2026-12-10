# luau

the language rules for every roblox script. luau is lua 5.1 plus its own syntax, types, libraries and a faster vm. never assume lua 5.2+ features (no `goto`, no integer subtype, no `<const>`).

## syntax to use

- `--!strict` on line 1 of every new file. see [types.md](types.md).
- generalized iteration: `for key, value in t do`. `pairs`/`ipairs` are not needed and not faster. a plain numeric `for i = 1, #t do` when the index matters or you iterate backwards to remove.
- if expressions: `local speed = if sprinting then 24 else 16`. never `a and b or c` (it breaks when `b` is false or nil).
- string interpolation: `` `{player.Name} has {coins} coins` ``. use `string.format` when you need a format spec (`%.2f`, `%q`, padding).
- compound assignment: `+=`, `-=`, `*=`, `/=`, `//=`, `%=`, `^=`, `..=`. the left side is evaluated once.
- `continue` in loops, guard clauses with early `return`, instead of nesting.
- `//` is floor division (`7 // 2 == 3`, `-7 // 2 == -4`).
- local everything. a global is a bug. module state is `local` at the top of the module.
- call plain functions with `.` and methods with `:`. a method called with `.` gets the wrong `self`. define methods as `function Class.Method(self: Class)` so `self` is typed (see [types.md](types.md)).

## standard library worth knowing

- `table.create(n, value)` preallocates an array. `table.clear(t)` empties it but keeps its capacity (reuse it).
- `table.clone(t)` is a shallow copy. `table.freeze(t)` makes it read-only (shallow, so freeze nested tables too). writes to a frozen table error. freeze config and enum tables so nothing edits them at runtime.
- `table.find(t, v)` is a linear search. for repeated lookups build a set `{ [value] = true }`.
- `table.move`, `table.concat`, `table.pack` (sets `n`), `table.unpack`.
- `string.split(s, sep)`, `string.pack`/`string.unpack` for binary, `utf8.graphemes` for user text length (emoji and accents count as one).
- `math.clamp`, `math.round`, `math.sign`, `math.lerp`, `math.map`, `math.noise`.
- `math.isfinite(x)` is false for nan and infinities. use it on every number a client sends.
- `buffer`: a fixed-size mutable byte block with typed reads and writes (`buffer.writeu16`, `buffer.readf32`, `buffer.writebits`). use it for compact network payloads, save blobs and big numeric grids. it is copied, not shared, when sent through a remote.
- `vector`: `vector.create`, `vector.magnitude`, `vector.normalize`, `vector.dot`, `vector.cross`. roblox `Vector3` values are this type.
- `os.clock()` for durations, `workspace:GetServerTimeNow()` for times both sides compare, `os.time()` for wall-clock saves. `DateTime` for formatting dates.

## numbers

- every number is a 64-bit float. integers are exact up to 2^53, so ids, coins and counters are safe as plain numbers until then.
- `0.1 + 0.2 ~= 0.3`. compare floats with a tolerance, store money as whole numbers.
- `bit32` works on 32-bit unsigned values. pack flags into one number with `bit32.bor`/`bit32.band`, or into a buffer with `writebits`.
- nan is never equal to itself, and `nan < x` and `nan > x` are both false, so a range check alone lets nan through. check `math.isfinite` first.

## truthiness and tables

- only `false` and `nil` are falsy. `0` and `""` are truthy.
- arrays start at 1. `#t` on an array with holes is unreliable. never store `nil` in an array, use a sentinel or a dictionary.
- dictionary iteration order is not defined. sort the keys when order matters (ui lists, saves, tests).
- tables compare by reference. `{} == {}` is false.
- a table literal with every field set up front (`{ Health = 100, State = "Idle" }`) is cheaper and clearer than adding fields later.
- weak tables: `setmetatable({}, { __mode = "k" })` for caches keyed by instances or objects that should not keep them alive.

## typeof and type

- `typeof(x)` knows roblox types (`"Instance"`, `"Vector3"`, `"EnumItem"`, `"RBXScriptConnection"`). `type(x)` says `"userdata"` for all of them.
- `instance:IsA("BasePart")` for class checks, never `instance.ClassName == "Part"` (misses MeshPart and other subclasses).

## errors

- expected failures (bad input, not enough coins, on cooldown) return `(false, reason)`. the reason is a short stable code (`"NotEnoughCoins"`) the ui can map to text.
- bugs and broken invariants `error(...)` or `assert(...)`. let them surface in output, do not swallow them.
- `error(message, 2)` blames the caller, for argument checks in public functions.
- `pcall` only around calls that can fail for outside reasons: datastores, http, marketplace, teleports. retry with backoff where the call allows it. never around a require or call of your own module: a broken module is a bug to surface, and a swallowed one silently skips work (a reward never paid).
- `xpcall(fn, debug.traceback)` when the stack trace matters (runners, top-level loops).
- `LogService:Info`, `:Warn` and `:Error` take a context table (`LogService:Warn("trade failed {reason}", { reason = reason })`) and keep it as structured data in the console.
- never `pcall` a function just to hide a warning. fix the cause.

## threads

- `task.spawn` runs now, `task.defer` runs at the end of this resumption cycle, `task.delay` runs later, `task.wait` yields. `task.cancel` stops a thread from `task.delay`/`task.spawn`.
- a function that yields is named `...Async` or documented as yielding. callers in a loop or a ui handler must expect it.
- shared state across yields is a race. re-read state after every yield, or guard with a revision counter or a lock flag (see system structure in SKILL.md).
- every scheduled callback captures a run token and returns early if it changed (`local run = currentRun; task.delay(t, function() if run ~= currentRun then return end ... end)`). without it, a timer from the last round ends the next one.
- schedule from authoritative state: compute the end time once (`endsAt = startedAt + Config.RoundLength`) and `task.delay(endsAt - now, ...)`. never sum estimated durations (`pan + estimate + hold * 3`), and never poll `while true do task.wait(0.25)` for a deadline already known.
- coroutines are for generators and custom schedulers. use `task` for everything time-based.

## modules and requires

- a module returns one table (or one function). no side effects at require time beyond building that table: connections and loops start in `Start` (see the system loader).
- no yields and no per-life instance captures at module top. `workspace.CurrentCamera`, `LocalPlayer.Character`, its Humanoid and PlayerGui children go stale on respawn or camera change. resolve them in `Start` and again on `CharacterAdded` or the camera's change signal. the one wait allowed at the top is `WaitForChild` on a shared module about to be required.
- string requires: `require("./Sibling")`, `require("../Shared/Rules")`, `require("@self/Child")`, `require("@game/ReplicatedStorage/Shared/Rules")`. they do not wait for the module to exist. on the client use `WaitForChild` for anything that may not have replicated yet.
- a module runs once per side. client and server each get their own copy of a shared module's state.
- circular requires deadlock or error. break the cycle with the loader's `Init(siblings)` instead of requiring each other.

## old patterns, never write

| old | use |
|---|---|
| `wait`, `spawn`, `delay` | `task.wait`, `task.spawn`, `task.delay` |
| `tick()` | `os.clock()` or `workspace:GetServerTimeNow()` |
| `getfenv`, `setfenv`, `loadstring` | modules and config tables (they also turn off vm optimisations for the whole script) |
| `table.getn`, `table.foreach`, `table.foreachi` | `#t`, generalized iteration |
| global `unpack` | `table.unpack` |
| `a and b or c` | `if a then b else c` |
| `SetPrimaryPartCFrame` | `PivotTo` / `GetPivot` |
| `Instance.new("Part", parent)` | set properties, then set `Parent` last |

check the deprecated api list (`roblox-engine` references) before using an api remembered from older code.
