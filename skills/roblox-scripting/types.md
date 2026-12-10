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
- siblings arrive from the loader as `any`. cast each once in `Init` to its exported api type (`Wallet = siblings.Wallet :: Types.WalletApi`), so every call after that is checked. a system that keeps siblings as `any` has no type checking at its seams.
- `::` narrows a type the checker cannot see (`clone :: Model` after cloning a known template). never cast to silence an error you do not understand. `x :: any :: T` is a lie with extra steps.
- after `FindFirstChild`, check for nil. after `WaitForChild` or `FindFirstChild`, use `IsA` to narrow instead of a blind cast.

## refinement

the checker narrows a type inside a branch:
- `if x then` and `assert(x)` remove `nil`.
- `typeof(x) == "number"`, `type(x) == "table"` narrow `unknown` and unions.
- `inst:IsA("BasePart")` narrows an `Instance`.
- a literal field narrows a tagged union: `if result.ok then` (see below).
- early `return` narrows everything after it, which keeps code flat.

## shapes that model state

- string literal unions are enums the checker enforces: `type DoorState = "Closed" | "Opening" | "Open"`. use them in code. use numeric enums (one shared frozen table) on the wire and in saves, where size and stability matter.
- tagged unions for state machines and results, with one literal field as the discriminant:

```luau
type Result<T> = { ok: true, value: T } | { ok: false, reason: string }
type Enemy = { Kind: "Melee", Reach: number } | { Kind: "Ranged", Projectile: string }
```

  a union with no discriminant cannot be narrowed safely. add the field.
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
- do not add a generic "for flexibility". one concrete type is easier to read and to fix.

## new type solver features

these need the new type solver. confirm it is on in Studio and in luau-lsp (the `LuauSolverV2` fflag) before using them, or the old solver reports them as syntax errors.
- read-only properties: `type Config = { read MaxHealth: number }`. callers can read but not write. pair with `table.freeze` for a runtime guarantee. `write` makes a write-only property.
- `keyof<T>` and `index<T, K>`: derive types from data. `type ItemId = keyof<typeof(Items)>` makes every key of the frozen `Items` config a valid id, and a typo a type error. content stays data and the type follows it.
- type functions: `type function Name(t) ... end` runs luau on types at check time (the `types` library builds tables, unions and singletons). use them to derive a type from another type when a hand-written copy would drift. keep them rare and short.

## attributes

- `@native` marks one function for native codegen (see [performance.md](performance.md)).
- `@deprecated` on a function makes every call site warn. use it while migrating callers, then delete the function.
