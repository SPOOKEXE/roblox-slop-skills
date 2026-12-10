--!strict
-- Migrations (pure ModuleScript, no roblox services): upgrades a saved player record one schema version at a time.
-- runs on load, before defaults are reconciled. testable in lune with plain tables.
--   local status = Migrations.Run(profile.Data)
--   if status == "TooNew" then player:Kick("This server is out of date. Please rejoin.") end
-- rules: never edit a published step, only append. a step must be safe on partial data (missing fields).

export type Status = "Current" | "Migrated" | "TooNew"

local Migrations = {}

-- STEPS[n] upgrades a record from version n to n + 1. CURRENT is the version new records are written at.
local STEPS: { (data: { [string]: any }) -> () } = {
	-- 1 -> 2: Coins renamed to Cash
	function(data)
		data.Cash = (data.Cash or 0) + (data.Coins or 0)
		data.Coins = nil
	end,
	-- 2 -> 3: owned items moved from an array of names to a set of item ids
	function(data)
		local set = {}
		for _, name in data.Items or {} do
			set[string.lower(name)] = true
		end
		data.OwnedItems = set
		data.Items = nil
	end,
}

Migrations.CURRENT = #STEPS + 1

-- mutates data in place. records with no version are treated as version 1.
-- "TooNew" means the record was written by a newer deploy: do not load or save it on this server.
function Migrations.Run(data: { [string]: any }): Status
	local version = data.SchemaVersion or 1
	if version > Migrations.CURRENT then
		return "TooNew"
	end
	if version == Migrations.CURRENT then
		return "Current"
	end
	for v = version, Migrations.CURRENT - 1 do
		STEPS[v](data)
		data.SchemaVersion = v + 1
	end
	return "Migrated"
end

return Migrations
