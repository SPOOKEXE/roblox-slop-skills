--!strict
-- audio audit: paste into the studio mcp execute_luau on the Client during a playtest, at the worst case
-- (every player acting, music and ambience on). it reads Sound instances, so it covers the Sound and SoundGroup
-- path. it reads settings and what is playing right now; how the mix sounds still needs a listener.
--   notloaded: sounds with an id that have not loaded (a bad id, or the experience has no permission for the asset)
--   nogroup:   sounds routed to no SoundGroup, so no volume slider reaches them
--   rolloff:   positional sounds left on the engine's default max distance, heard across the map
--   stacked:   more than MAX_OVERLAP copies of one SoundId playing at once
-- also reports how many sounds are playing and the loudest of them (PlaybackLoudness, 0 to 1000).

local Players = game:GetService("Players")

local MAX_OVERLAP = 6
local MAX_LISTED = 25
local LOUDEST_LISTED = 5

local roots: { Instance } = { workspace, game:GetService("SoundService"), game:GetService("ReplicatedStorage") }
local localPlayer = Players.LocalPlayer
if localPlayer then
	local playerGui = localPlayer:FindFirstChildOfClass("PlayerGui")
	if playerGui then
		table.insert(roots, playerGui)
	end
end

local defaultMaxDistance = Instance.new("Sound").RollOffMaxDistance

local problems: { string } = {}
local counts = { notloaded = 0, nogroup = 0, rolloff = 0, stacked = 0 }

local function report(kind: string, text: string)
	counts[kind] += 1
	if #problems < MAX_LISTED then
		table.insert(problems, `{kind}: {text}`)
	end
end

local total = 0
local playing: { Sound } = {}
local playingById: { [string]: number } = {}

for _, root in roots do
	for _, inst in root:GetDescendants() do
		if inst:IsA("Sound") then
			total += 1
			if inst.SoundId ~= "" and not inst.IsLoaded then
				report("notloaded", `{inst:GetFullName()} {inst.SoundId}`)
			end
			if not inst.SoundGroup then
				report("nogroup", inst:GetFullName())
			end
			local parent = inst.Parent
			local positional = parent ~= nil and (parent:IsA("BasePart") or parent:IsA("Attachment"))
			if positional and inst.RollOffMaxDistance >= defaultMaxDistance then
				report("rolloff", inst:GetFullName())
			end
			if inst.IsPlaying then
				table.insert(playing, inst)
				playingById[inst.SoundId] = (playingById[inst.SoundId] or 0) + 1
			end
		end
	end
end

for soundId, count in playingById do
	if count > MAX_OVERLAP then
		report("stacked", `{soundId} x{count}`)
	end
end

table.sort(playing, function(a, b)
	return a.PlaybackLoudness > b.PlaybackLoudness
end)
local loudest: { string } = {}
for index = 1, math.min(LOUDEST_LISTED, #playing) do
	local sound = playing[index]
	table.insert(loudest, `{sound.Name}={math.round(sound.PlaybackLoudness)}`)
end

local summary = string.format(
	"AUDIO notloaded=%d nogroup=%d rolloff=%d stacked=%d | sounds=%d playing=%d loudest: %s",
	counts.notloaded,
	counts.nogroup,
	counts.rolloff,
	counts.stacked,
	total,
	#playing,
	if #loudest > 0 then table.concat(loudest, " ") else "none"
)
return summary .. (if #problems > 0 then "\n" .. table.concat(problems, "\n") else "")
