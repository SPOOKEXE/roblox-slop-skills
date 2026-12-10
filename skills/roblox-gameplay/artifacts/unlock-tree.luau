--!strict
-- UnlockTree (shared ModuleScript): the unlocks of a currency loop as pure data and pure functions, so it
-- unit-tests without a place. works for any source: passive generators, production chains, clicks, kills, territory.
-- the server owns the wallet and owned ids and calls CanBuy at buy time, not only when a button appears.
-- the client calls Available to show buttons or shop rows and Next to point guidance at the cheapest one.
-- persistence (owned ids, prestige) belongs to roblox-platform. save ids, never instances.
--
-- usage:
--   local ITEMS: { [string]: UnlockTree.Item } = {
--       Generator1 = { Cost = 0, Effects = { { Source = "Passive", Add = 1 } } },
--       BetterTool = { Cost = 50, Requires = { "Generator1" }, Effects = { { Source = "Click", Add = 2 } } },
--       Sharpen    = { Cost = 300, Requires = { "BetterTool" }, Effects = { { Source = "Kill", Multiply = 1.5 } } },
--       Hat        = { Cost = 5, Currency = "Gems" }, -- status only, no effect
--       Factory    = { Cost = 2000, Requires = { "Generator1" }, Prestige = 1, Effects = { { Source = "Passive", Add = 40 } } },
--   }
--   assert(#UnlockTree.Validate(ITEMS) == 0)                       -- in a test, so a broken tree never ships
--   local ok, reason = UnlockTree.CanBuy(ITEMS, id, owned, prestige, wallet)
--   local perSecond = UnlockTree.Rate(ITEMS, owned, prestige, "Passive")
--   local perClick = UnlockTree.Rate(ITEMS, owned, prestige, "Click")

export type Effect = {
	Source: string, -- which earn source it changes: "Passive", "Click", "Kill", "Territory", ...
	Add: number?, -- added to that source's base yield
	Multiply: number?, -- multiplies that source's yield
}

export type Item = {
	Cost: number,
	Currency: string?, -- defaults to DEFAULT_CURRENCY
	Requires: { string }?,
	Prestige: number?, -- prestige (rebirth) count needed before it appears
	Effects: { Effect }?,
}

export type Owned = { [string]: true }
export type Wallet = { [string]: number }

local DEFAULT_CURRENCY = "Cash"
local PRESTIGE_BONUS = 0.1 -- each prestige multiplies every source by another 10%

local UnlockTree = {}

local function unlocked(item: Item, owned: Owned, prestige: number): boolean
	if (item.Prestige or 0) > prestige then
		return false
	end
	local requires: { string } = item.Requires or {}
	for _, need in requires do
		if not owned[need] then
			return false
		end
	end
	return true
end

function UnlockTree.CurrencyOf(item: Item): string
	return item.Currency or DEFAULT_CURRENCY
end

function UnlockTree.CanBuy(
	items: { [string]: Item },
	id: string,
	owned: Owned,
	prestige: number,
	wallet: Wallet
): (boolean, string?)
	local item = items[id]
	if not item then
		return false, "unknown"
	elseif owned[id] then
		return false, "owned" -- makes a double tap or a replayed remote harmless
	elseif not unlocked(item, owned, prestige) then
		return false, "locked"
	elseif (wallet[UnlockTree.CurrencyOf(item)] or 0) < item.Cost then
		return false, "funds"
	end
	return true, nil
end

-- every id that can be shown: unlocked and not yet owned, cheapest first.
function UnlockTree.Available(items: { [string]: Item }, owned: Owned, prestige: number): { string }
	local out = {}
	for id, item in items do
		if not owned[id] and unlocked(item, owned, prestige) then
			table.insert(out, id)
		end
	end
	table.sort(out, function(a, b)
		return items[a].Cost < items[b].Cost
	end)
	return out
end

-- the cheapest available id, for guidance. nil when the tree is finished for this prestige.
function UnlockTree.Next(items: { [string]: Item }, owned: Owned, prestige: number): string?
	return UnlockTree.Available(items, owned, prestige)[1]
end

-- yield of one source: sum of Add from owned effects, times every Multiply on that source, times the prestige bonus.
-- "Passive" reads as per second, "Click" as per action, "Kill" as per kill, and so on.
function UnlockTree.Rate(items: { [string]: Item }, owned: Owned, prestige: number, source: string): number
	local base, multiplier = 0, 1 + prestige * PRESTIGE_BONUS
	for id in owned do
		local item = items[id]
		local effects: { Effect } = if item then item.Effects or {} else {}
		for _, effect in effects do
			if effect.Source == source then
				base += effect.Add or 0
				multiplier *= effect.Multiply or 1
			end
		end
	end
	return base * multiplier
end

-- config errors: unknown requirements, cycles, bad costs. an empty list means the tree is sound.
function UnlockTree.Validate(items: { [string]: Item }): { string }
	local errors = {}
	local state: { [string]: "visiting" | "done" } = {}

	local function visit(id: string, path: { string })
		if state[id] == "done" then
			return
		elseif state[id] == "visiting" then
			table.insert(errors, `cycle: {table.concat(path, " -> ")} -> {id}`)
			return
		end
		state[id] = "visiting"
		table.insert(path, id)
		local requires: { string } = items[id].Requires or {}
		for _, need in requires do
			if items[need] then
				visit(need, path)
			else
				table.insert(errors, `{id} requires unknown {need}`)
			end
		end
		table.remove(path)
		state[id] = "done"
	end

	for id, item in items do
		if not (item.Cost >= 0 and math.isfinite(item.Cost)) then
			table.insert(errors, `{id} has a bad cost`)
		end
		visit(id, {})
	end
	return errors
end

return UnlockTree
