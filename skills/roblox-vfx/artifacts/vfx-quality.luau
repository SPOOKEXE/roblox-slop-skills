--!strict
-- VfxQuality (client ModuleScript): one multiplier for effect counts, from the player's graphics level,
-- an in-game effects setting and reduced motion. VfxPlayer and UiParticles scale Emit counts and Rates by it.
--
-- usage:
--   emitter:Emit(VfxQuality.Scale(12)) -- 12 on high, at least 1 on low
--   VfxQuality.SetOverride("Low") -- from the settings menu, nil returns to automatic
--   VfxQuality.OnChanged(function(multiplier) ... end)

local GuiService = game:GetService("GuiService")

export type Setting = "Low" | "Medium" | "High"

local LOW, MEDIUM, HIGH = 0.4, 0.7, 1
local AUTOMATIC_MULTIPLIER = MEDIUM -- the real level on Automatic is unknown

local userGameSettings = UserSettings():GetService("UserGameSettings")

local VfxQuality = {}

local override: Setting? = nil
local listeners: { (number) -> () } = {}

local function fromGraphicsLevel(): number
	local level = userGameSettings.SavedQualityLevel.Value -- 0 is Automatic, then 1 to 10
	if level == 0 then
		return AUTOMATIC_MULTIPLIER
	elseif level <= 3 then
		return LOW
	elseif level <= 6 then
		return MEDIUM
	end
	return HIGH
end

function VfxQuality.Get(): number
	if override == "Low" then
		return LOW
	elseif override == "Medium" then
		return MEDIUM
	elseif override == "High" then
		return HIGH
	end
	return fromGraphicsLevel()
end

-- true when shakes, big bursts and slides should be dropped
function VfxQuality.ReducedMotion(): boolean
	return GuiService.ReducedMotionEnabled
end

-- scales a count, keeping at least `minimum` so core layers never vanish
function VfxQuality.Scale(count: number, minimum: number?): number
	return math.max(minimum or 1, math.round(count * VfxQuality.Get()))
end

local function notify()
	local multiplier = VfxQuality.Get()
	for _, listener in listeners do
		task.spawn(listener, multiplier)
	end
end

function VfxQuality.SetOverride(setting: Setting?)
	override = setting
	notify()
end

function VfxQuality.OnChanged(listener: (number) -> ()): () -> ()
	table.insert(listeners, listener)
	return function()
		local index = table.find(listeners, listener)
		if index then
			table.remove(listeners, index)
		end
	end
end

userGameSettings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(notify)

return VfxQuality
