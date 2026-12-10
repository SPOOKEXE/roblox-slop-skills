--!strict
-- SoundPlayer (client ModuleScript): plays sounds with pitch and volume variation, caps overlapping copies,
-- and routes each sound to its SoundGroup (SFX, Ambience, Music, UI) so settings sliders work.
-- parent a sound to a part for positional audio, or leave parent nil for a 2D sound.

local SoundService = game:GetService("SoundService")

export type SoundDef = {
	Ids: { string }, -- several takes of the same sound, picked at random
	Group: string,
	Volume: number,
	PitchRange: NumberRange,
	VolumeRange: NumberRange,
	MaxOverlap: number,
}

local SOUNDS: { [string]: SoundDef } = {
	Gunshot = {
		Ids = { "rbxassetid://0", "rbxassetid://0", "rbxassetid://0" },
		Group = "SFX",
		Volume = 0.8,
		PitchRange = NumberRange.new(0.95, 1.05),
		VolumeRange = NumberRange.new(0.9, 1),
		MaxOverlap = 6,
	},
}

local SoundPlayer = {}

local random = Random.new()
local groups: { [string]: SoundGroup } = {}
local playing: { [string]: number } = {}

local function getGroup(name: string): SoundGroup
	local cached = groups[name]
	if cached then
		return cached
	end

	local group: SoundGroup
	local existing = SoundService:FindFirstChild(name)
	if existing and existing:IsA("SoundGroup") then
		group = existing
	else
		group = Instance.new("SoundGroup")
		group.Name = name
		group.Parent = SoundService
	end
	groups[name] = group
	return group
end

function SoundPlayer.Play(name: string, parent: Instance?): Sound?
	local def = SOUNDS[name]
	if not def then
		warn("[SoundPlayer] unknown sound", name)
		return nil
	end

	local count = playing[name] or 0
	if count >= def.MaxOverlap then
		return nil
	end
	playing[name] = count + 1

	local sound = Instance.new("Sound")
	sound.SoundId = def.Ids[random:NextInteger(1, #def.Ids)]
	sound.Volume = def.Volume * random:NextNumber(def.VolumeRange.Min, def.VolumeRange.Max)
	sound.PlaybackSpeed = random:NextNumber(def.PitchRange.Min, def.PitchRange.Max)
	sound.SoundGroup = getGroup(def.Group)
	sound.Parent = parent or SoundService

	local released = false
	local function release()
		if released then
			return
		end
		released = true
		playing[name] -= 1
	end
	sound.Destroying:Connect(release)
	sound.Ended:Connect(function()
		release()
		sound:Destroy()
	end)

	sound:Play()
	return sound
end

-- volume sliders call this with 0 to 1
function SoundPlayer.SetGroupVolume(groupName: string, volume: number)
	getGroup(groupName).Volume = math.clamp(volume, 0, 1)
end

return SoundPlayer
