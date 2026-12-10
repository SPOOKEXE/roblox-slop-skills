--!strict
-- VfxQuality (client ModuleScript): one multiplier for effect counts, from the game's own effects
-- setting (Low, Medium, High) and reduced motion. VfxPlayer and UiParticles scale Emit counts and Rates by it.
-- the engine already thins particles by the player's graphics quality level, so this module never reads
-- that level: the multiplier is the player's choice in the settings menu, on top of what the engine does.
--
-- usage:
--   emitter:Emit(VfxQuality.Scale(12)) -- 12 on High, at least 1 on Low
--   VfxQuality.Set("Low") -- from the settings menu, saved with the player's settings
--   VfxQuality.OnChanged(function(multiplier) ... end)

local GuiService = game:GetService("GuiService")

export type Setting = "Low" | "Medium" | "High"

local MULTIPLIERS: { [Setting]: number } = table.freeze({
	Low = 0.4,
	Medium = 0.7,
	High = 1,
})

local VfxQuality = {}

local setting: Setting = "High"
local listeners: { (number) -> () } = {}

function VfxQuality.Get(): number
	return MULTIPLIERS[setting]
end

-- true when shakes, big bursts and slides should be dropped
function VfxQuality.ReducedMotion(): boolean
	return GuiService.ReducedMotionEnabled
end

-- scales a count, keeping at least `minimum` so core layers never vanish
function VfxQuality.Scale(count: number, minimum: number?): number
	return math.max(minimum or 1, math.round(count * VfxQuality.Get()))
end

function VfxQuality.Set(newSetting: Setting)
	if newSetting == setting then
		return
	end
	setting = newSetting
	local multiplier = VfxQuality.Get()
	for _, listener in listeners do
		task.spawn(listener, multiplier)
	end
end

-- returns a function that removes the listener
function VfxQuality.OnChanged(listener: (number) -> ()): () -> ()
	table.insert(listeners, listener)
	return function()
		local index = table.find(listeners, listener)
		if index then
			table.remove(listeners, index)
		end
	end
end

return VfxQuality
