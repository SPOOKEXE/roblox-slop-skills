--!strict
-- SpawnTable: config-driven enemy waves. each wave mixes sizes (one big, a few medium, many small),
-- picks enemies by weight, unlocks enemies with progress, and scales with player count.
-- new enemies are new rows in ENTRIES, not new code.

export type Size = "Big" | "Medium" | "Small"

export type Entry = {
	Enemy: string,
	Size: Size,
	Weight: number,
	MinProgress: number, -- 0 to 1, how far into the game before it can spawn
}

local ENTRIES: { Entry } = {
	{ Enemy = "Walker", Size = "Small", Weight = 10, MinProgress = 0 },
	{ Enemy = "Runner", Size = "Small", Weight = 4, MinProgress = 0.2 },
	{ Enemy = "Bloater", Size = "Medium", Weight = 3, MinProgress = 0.1 },
	{ Enemy = "Brute", Size = "Big", Weight = 1, MinProgress = 0.3 },
}

local WAVE_MIX: { [Size]: number } = { Big = 1, Medium = 3, Small = 8 }

local SpawnTable = {}

local function pickWeighted(candidates: { Entry }, random: Random): Entry?
	local total = 0
	for _, entry in candidates do
		total += entry.Weight
	end
	if total <= 0 then
		return nil
	end
	local roll = random:NextNumber(0, total)
	for _, entry in candidates do
		roll -= entry.Weight
		if roll <= 0 then
			return entry
		end
	end
	return candidates[#candidates]
end

-- returns the enemy names for one wave
function SpawnTable.BuildWave(progress: number, playerCount: number, random: Random): { string }
	local playerScale = 1 + 0.25 * math.max(playerCount - 1, 0)
	local wave: { string } = {}

	for size, baseCount in WAVE_MIX do
		local candidates: { Entry } = {}
		for _, entry in ENTRIES do
			if entry.Size == size and entry.MinProgress <= progress then
				table.insert(candidates, entry)
			end
		end

		local count = math.ceil(baseCount * playerScale)
		for _ = 1, count do
			local entry = pickWeighted(candidates, random)
			if entry then
				table.insert(wave, entry.Enemy)
			end
		end
	end
	return wave
end

return SpawnTable
