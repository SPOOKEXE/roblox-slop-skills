# types

types are for two things: autocomplete that shows what a value can do, and catching wrong calls before a playtest. type the edges hard, let inference do the middle.

## modes

- `--!strict` on every new file. `--!nonstrict` (the default) treats unannotated values as `any` and misses most bugs. `--!nocheck` only for generated or vendored code.
- set `Workspace.LuauTypeCheckMode` to Strict so scripts without a mode comment are still checked strictly.
- a type error is a failing check. zero type errors before done, same as zero test failures.

## what to annotate

- public functions: every parameter and the return type. `function Bank.Deposit(account: Account, amount: number): (boolean, string?)`.
- exported shapes: `export type Item = { Id: string, Damage: number }`. consumers do `local Items = require(...)` then `type Item = Items.Item`. there is no `import type`.
- a module holding only types returns `{}`.
- empty tables that will grow: `local byPlayer: { [Player]: Session } = {}`.
- locals with an obvious value need no annotation. inference is right and the noise hides the parts that matter.

## any, unknown and casts

- data from outside (remote arguments, datastore loads, attributes, http) is `unknown`. refine it with `typeof`/`type` checks before use. the type checker then forces the validation the server needs anyway.
- `any` only at a deliberate boundary (a loosely typed require, a generic loader), with a one-line comment saying why.
- `::` narrows a type the checker cannot see (`clone :: Model` after cloning a known template). a cast is a claim you can back: when the error is not understood, fix the code or the type. `x :: any :: T` is a lie with extra steps.
- after `FindFirstChild`, check for nil. after `WaitForChild` or `FindFirstChild`, use `IsA` to narrow instead of a blind cast.

### refining a payload

a validator takes `unknown` and returns a fresh typed record, or nil with a reason. `type(x) == "table"` proves a table but not its fields, so the one cast is to a table of unknowns, and every field is then checked:

```luau
type BuyRequest = { ItemId: string, Count: number }

local function parseBuy(payload: unknown): BuyRequest?
	if type(payload) ~= "table" then
		return nil
	end
	local fields = payload :: { [string]: unknown }
	local itemId, count = fields.ItemId, fields.Count
	if type(itemId) ~= "string" or type(count) ~= "number" then
		return nil
	end
	if not math.isfinite(count) or count % 1 ~= 0 or count < 1 or count > 99 then
		return nil
	end
	return { ItemId = itemId, Count = count }
end
```

code past the validator takes `BuyRequest` and never sees the client's table. strings also get a length cap, and ids are looked up in config before use.

## api types between systems

- a system's public api is one exported type in a types-only module that requires no system, so siblings can name each other's api without a require cycle:

```luau
-- Shared/Types.luau
export type WalletApi = {
	Grant: (player: Player, amount: number, reason: string) -> (boolean, string?),
	GetBalance: (player: Player) -> number,
}
```

- the system declares itself against it: `local Wallet = {} :: Types.WalletApi`. a function with the wrong signature, or one the type does not list, is then a type error in the system's own file.
- siblings arrive from the loader as `any`. cast each once in `Init` to its api type (`Wallet = siblings.Wallet :: Types.WalletApi`), so every call after that is checked. a system that keeps siblings as `any` has no type checking at its seams.

## refinement

the checker narrows a type inside a branch:
- `if x then` and `assert(x)` remove `nil`.
- `typeof(x) == "number"`, `type(x) == "table"` narrow `unknown` and unions.
- `inst:IsA("BasePart")` narrows an `Instance`.
- a literal field narrows a tagged union: `if result.ok then` (see below).
- early `return` narrows everything after it, which keeps code flat.
- a dictionary lookup is typed as always present: with `rows: { [string]: Row }` the checker passes `rows[id].Run()` on an id that is not there. read every lookup by an outside id into a local and nil-check it (`local row = rows[id]; if not row then return false, "UnknownId" end`). `rows[id]` itself is never narrowed, only the local is.

## shapes that model state

- string literal unions are enums the checker enforces: `type DoorState = "Closed" | "Opening" | "Open"`. use them in code. use numeric enums (one shared frozen table) on the wire and in saves, where size and stability matter.
- tagged unions for state machines and results, with one literal field as the discriminant:

```luau
type Result<T> = { ok: true, value: T } | { ok: false, reason: string }
type Enemy = { Kind: "Melee", Reach: number } | { Kind: "Ranged", Projectile: string }
```

  a union with no discriminant cannot be narrowed safely. add the field.
- make a branch over a union exhaustive, so a new member with no handler is a type error instead of a silent fall-through:

```luau
if state == "Closed" then ... elseif state == "Opening" then ... elseif state == "Open" then ...
else
	local unhandled: never = state
	error(`unhandled state {unhandled}`)
end
```

- optional fields (`Cooldown: number?`) only when absence means something. if every row has it, make it required so missing data is a type error.

## classes

derive the instance type from `setmetatable`, so methods and fields stay in one type. see [artifacts/typed-class.luau](artifacts/typed-class.luau).

```luau
local Turret = {}
Turret.__index = Turret
export type Turret = typeof(setmetatable({} :: { Range: number, Target: Model? }, Turret))

function Turret.new(range: number): Turret
	return setmetatable({ Range = range, Target = nil }, Turret)
end

function Turret.SetTarget(self: Turret, target: Model?)
	self.Target = target
end
```

- annotate `self` explicitly in methods defined with `.`. it keeps every method on the same self type.
- keep the class shallow: one metatable, no inheritance chains. compose (a turret has a targeting module) instead of inheriting.

## generics

- use a generic when the output type depends on the input type: containers, pools, signals, `Result<T>`, `find<T>(list: { T }, pred: (T) -> boolean): T?`.
- one concrete type is easier to read and to fix. a generic added "for flexibility" with one caller is removed.

## new type solver features

these need the new type solver, and the old solver reports them as syntax or type errors. confirm it is on everywhere the code is checked before using them: Studio, the editor (`luau-lsp.fflags.enableNewSolver`), and the check script (`luau-lsp analyze --flag:LuauSolverV2=true`).
- read-only properties: `type Config = { read MaxHealth: number }`. callers can read but not write. pair with `table.freeze` for a runtime guarantee. `write` makes a write-only property.
- `keyof<T>` and `index<T, K>`: derive types from data. `type ItemId = keyof<typeof(Items)>` makes every key of the frozen `Items` config a valid id, and a typo a type error. content stays data and the type follows it.
- type functions: `type function Name(t) ... end` runs luau on types at check time (the `types` library builds tables, unions and singletons). use them to derive a type from another type when a hand-written copy would drift. keep them rare and short: selene reports `types` as undefined inside them, so each needs an allow comment.

## attributes

- `@native` marks one function for native codegen (see [performance.md](performance.md)).
- `@deprecated` on a function makes every call site warn. use it while migrating callers, then delete the function.
