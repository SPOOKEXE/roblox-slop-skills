--!strict
-- TycoonUnlocks (shared ModuleScript): the buy tree of a tycoon as pure data and pure functions, so it unit-tests
-- without a place. the server owns cash and owned ids and calls CanBuy at buy time, not only when a button appears.
-- the client calls Available to show buttons and Next to point the guidance beam at the cheapest one.
-- persistence (owned ids, rebirths) belongs to the platform skill. save ids, never instances.
--
-- usage:
--   local ITEMS: { [string]: TycoonUnlocks.Item } = {
--       Dropper1  = { Cost = 0,   Income = 1 },
--       Conveyor1 = { Cost = 25,  Requires = { "Dropper1" } },
--       Dropper2  = { Cost = 60,  Requires = { "Conveyor1" }, Income = 3 },
--       Upgrader1 = { Cost = 400, Requires = { "Dropper2" }, Rebirths = 1, Multiplier = 1.5 },
--   }
--   assert(#TycoonUnlocks.Validate(ITEMS) == 0)          -- in a test, so a broken tree never ships
--   local ok, reason = TycoonUnlocks.CanBuy(ITEMS, id, owned, rebirths, cash)

export type Item = {
	Cost: number,
	Requires: { string }?,
	Rebirths: number?, -- rebirth count needed before it appears
	Income: number?, -- cash per second this item adds
	Multiplier: number?, -- multiplies all income (upgraders)
}

export type Owned = { [string]: true }

local REBIRTH_BONUS = 0.1 -- each rebirth adds 10% income

local TycoonUnlocks = {}

local function unlocked(item: Item, owned: Owned, rebirths: number): boolean
	if (item.Rebirths or 0) > rebirths then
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

function TycoonUnlocks.CanBuy(
	items: { [string]: Item },
	id: string,
	owned: Owned,
	rebirths: number,
	cash: number
): (boolean, string?)
	local item = items[id]
	if not item then
		return false, "unknown"
	elseif owned[id] then
		return false, "owned" -- makes a double tap or a replayed remote harmless
	elseif not unlocked(item, owned, rebirths) then
		return false, "locked"
	elseif cash < item.Cost then
		return false, "cash"
	end
	return true, nil
end

-- every id with a visible button: unlocked and not yet owned.
function TycoonUnlocks.Available(items: { [string]: Item }, owned: Owned, rebirths: number): { string }
	local out = {}
	for id, item in items do
		if not owned[id] and unlocked(item, owned, rebirths) then
			table.insert(out, id)
		end
	end
	table.sort(out, function(a, b)
		return items[a].Cost < items[b].Cost
	end)
	return out
end

-- the cheapest available id, for guidance. nil when the tree is finished for this rebirth.
function TycoonUnlocks.Next(items: { [string]: Item }, owned: Owned, rebirths: number): string?
	return TycoonUnlocks.Available(items, owned, rebirths)[1]
end

function TycoonUnlocks.IncomePerSecond(items: { [string]: Item }, owned: Owned, rebirths: number): number
	local base, multiplier = 0, 1 + rebirths * REBIRTH_BONUS
	for id in owned do
		local item = items[id]
		if item then
			base += item.Income or 0
			multiplier *= item.Multiplier or 1
		end
	end
	return base * multiplier
end

-- config errors: unknown requirements and cycles. an empty list means the tree is sound.
function TycoonUnlocks.Validate(items: { [string]: Item }): { string }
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

	for id in items do
		visit(id, {})
	end
	return errors
end

return TycoonUnlocks
