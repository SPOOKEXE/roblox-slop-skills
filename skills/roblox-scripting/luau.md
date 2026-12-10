# luau

the language rules for every roblox script. luau is lua 5.1 plus its own syntax, types, libraries and a faster vm. lua 5.2+ features are absent: no `goto`, no integer type, no bitwise operators (use `bit32`), no `<const>` or `<close>`.

## syntax to use

- `--!strict` on line 1 of every new file. see [types.md](types.md).
- generalized iteration: `for key, value in t do`. `pairs`/`ipairs` are not needed and not faster. a plain numeric `for i = 1, #t do` when the index matters, and `for i = #t, 1, -1 do` when removing.
- if expressions: `local speed = if sprinting then 24 else 16`. they replace `a and b or c`, which returns `c` whenever `b` is false or nil.
- string interpolation: `` `{player.Name} has {coins} coins` ``. use `string.format` when you need a format spec (`%.2f`, `%q`, padding).
- compound assignment: `+=`, `-=`, `*=`, `/=`, `//=`, `%=`, `^=`, `..=`. the left side is evaluated once.
- `continue` in loops, guard clauses with early `return`, instead of nesting.
- `//` is floor division (`7 // 2 == 3`, `-7 // 2 == -4`).
- local everything. a global is a bug. module state is `local` at the top of the module.
- `const Name = value` is a `local` that cannot be reassigned, for services, requires and module constants. the table it holds can still change, so config is also frozen. if the pinned tools or the Studio build reject it, write `local`.
- call plain functions with `.` and methods with `:`. a method called with `.` gets the wrong `self`. define methods as `function Class.Method(self: Class)` so `self` is typed (see [types.md](types.md)).

## standard library worth knowing

- `table.create(n, value)` preallocates an array. `table.clear(t)` empties it but keeps its capacity (reuse it).
- `table.clone(t)` is a shallow copy. `table.freeze(t)` makes it read-only (shallow, so freeze nested tables too). writes to a frozen table error.
- `table.find(t, v)` is a linear search. for repeated lookups build a set `{ [value] = true }`.
- `table.remove(t, i)` shifts everything after `i`. when order does not matter, swap-remove: `t[i] = t[#t]; t[#t] = nil`.
- `table.move`, `table.concat`, `table.pack` (sets `n`), `table.unpack`.
- `string.split(s, sep)`, `string.pack`/`string.unpack` for binary, `utf8.graphemes` for user text length (emoji and accents count as one). `#s` counts bytes.
- `math.clamp`, `math.round`, `math.sign`, `math.lerp`, `math.map`, `math.noise`.
- `math.isfinite(x)` is false for nan and infinities (`math.isnan`, `math.isinf` test one each). use it on every number a client sends.
- `buffer`: a fixed-size mutable byte block with typed reads and writes (`buffer.writeu16`, `buffer.readf32`, `buffer.writebits`). use it for compact network payloads, save blobs and big numeric grids. it is copied, not shared, when sent through a remote.
- `vector`: `vector.create`, `vector.magnitude`, `vector.normalize`, `vector.dot`, `vector.cross`. roblox `Vector3` values are this type.
- clocks: `os.clock()` for durations, `workspace:GetServerTimeNow()` for times both sides compare, `os.time()` for wall-clock saves, `DateTime` for formatting dates.

## numbers

- every number is a 64-bit float. integers are exact up to 2^53, so ids, coins and counters are safe as plain numbers until then.
- `0.1 + 0.2 ~= 0.3`. compare floats with a tolerance, store money as whole numbers.
- `bit32` works on 32-bit unsigned values. pack flags into one number with `bit32.bor`/`bit32.band`, or into a buffer with `writebits`.
- nan is never equal to itself, and `nan < x` and `nan > x` are both false, so a range check alone lets nan through. check `math.isfinite` first.
- a client "count" or "index" is also checked for a whole number (`n % 1 == 0`). 2.5 passes a range check and then indexes nothing.

## truthiness and tables

- only `false` and `nil` are falsy. `0` and `""` are truthy.
- arrays start at 1. `#t` on an array with holes is unreliable. never store `nil` in an array, use a sentinel or a dictionary.
- dictionary iteration order is not defined. sort the keys when order matters (ui lists, saves, tests).
- inside a `for k, v in t do` loop, only the current key may be written (a new value, or `nil` to remove it). adding or removing any other key is unspecified: collect those changes and apply them after the loop.
- tables compare by reference. `{} == {}` is false.
- a table literal with every field set up front (`{ Health = 100, State = "Idle" }`) is cheaper and clearer than adding fields later.
- weak tables: `setmetatable({}, { __mode = "k" })` for caches keyed by instances or objects that should not keep them alive.

## sorting and strings

- a `table.sort` comparator is a strict "comes before": `a.Score > b.Score`, never `>=`. one that returns true for equal items throws "invalid order function for sorting" on some inputs and not others.
- the sort is not stable. break ties with a second key (`if a.Score ~= b.Score then return a.Score > b.Score end return a.Id < b.Id`), or equal rows shuffle between runs and clients.
- `string.find`, `match`, `gsub` and `gmatch` take lua patterns, not plain text or regex. to search for text that came from a player or config, pass `string.find(s, text, 1, true)`: unescaped, `.` matches anything and `%` or `-` change the meaning or throw.

## typeof and type

- `typeof(x)` knows roblox types (`"Instance"`, `"Vector3"`, `"EnumItem"`, `"RBXScriptConnection"`). `type(x)` says `"userdata"` for all of them.
- `instance:IsA("BasePart")` for class checks. `instance.ClassName == "Part"` misses MeshPart and every other subclass.

## errors

- expected failures (bad input, not enough coins, on cooldown) return `(false, reason)`. the reason is a short stable code (`"NotEnoughCoins"`) the ui can map to text.
- bugs and broken invariants `error(...)` or `assert(...)`. let them surface in output, do not swallow them.
- `error(message, 2)` blames the caller, for argument checks in public functions.
- an error stops only the thread it is in (a `task.spawn`, a `task.delay` callback, a signal handler). writes made before it stay, so the state is half-changed and the caller never hears. check first, change last.
- `pcall` only around calls that can fail for outside reasons: datastores, http, marketplace, teleports. retry with backoff where the call allows it. a require or call of your own module runs bare: a broken module is a bug to surface, and a swallowed one silently skips work (a reward never paid).
- `xpcall(fn, debug.traceback)` when the stack trace matters (runners, top-level loops).
- structured logs: `LogService:Info` and `:Warn` take a plain-string template and a context table (`LogService:Warn("trade failed {reason}", { reason = reason })`), and the console keeps the context as data. `LogService:GetLogger("Trading")` returns a named logger with the same methods. `LogService:Error` logs and then throws, so it replaces `error`, not `warn`.
- a warning is fixed at its cause. `pcall` is never the way to quiet one.

## threads

- `task.spawn` runs now, `task.defer` runs at the end of this resumption cycle, `task.delay` runs later, `task.wait` yields. `task.cancel` stops a thread from `task.delay`/`task.spawn`.
- a function that yields is named `...Async` or documented as yielding. callers in a loop or a ui handler must expect it.
- shared state across yields is a race. re-read state after every yield, or guard with a revision counter or a lock flag.
- a request that yields takes its lock before the first yield and releases it on every exit path: `if busy[player] then return false, "Busy" end; busy[player] = true`, then the work, then `busy[player] = nil`. checked after the yield, twenty requests in one frame all pass.
- a loop that yields inside its body iterates a snapshot (`table.clone(list)`), and re-checks each item after the yield: the player may have left, the item may be gone.
- run token for every scheduled callback (the rule is in SKILL.md, system structure): `local run = currentRun; task.delay(t, function() if run ~= currentRun then return end ... end)`. without it, a timer from the last round ends the next one.
- deadline from authoritative state: compute it once (`endsAt = startedAt + Config.RoundLength`) and `task.delay(endsAt - now, ...)`, instead of summing estimates (`pan + estimate + hold * 3`) or polling `while true do task.wait(0.25)`.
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
| `math.floor(x + 0.5)`, `x ~= x` | `math.round(x)`, `math.isnan(x)` |
| `while wait() do` polling | an event, or `task.delay` to a known deadline |
| `SetPrimaryPartCFrame` | `PivotTo` / `GetPivot` |
| `Instance.new("Part", parent)` | set properties, then set `Parent` last |
| `Humanoid:LoadAnimation` | `Animator:LoadAnimation` |

check the deprecated api list (`roblox-engine` references) before using an api remembered from older code.
