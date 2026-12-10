--!strict
-- VfxFade (client): the one fade-out helper. fades everything visible under a root over a time, then destroys it.
--   emitters, beams and trails: their Transparency NumberSequence is scaled, each keypoint's value toward 1
--   and its envelope toward 0, so live particles and ribbons fade instead of popping out. emitters and
--   trails also stop making new ones.
--   parts, decals and textures: Transparency tweened to 1. lights: Brightness to 0.
--   one Heartbeat connection per fade, disconnected when it ends.
--
-- usage:
--   VfxFade.FadeOut(auraModel, 0.4) -- returns at once, destroys auraModel when faded
--   VfxFade.FadeOut(beam, 0.2, false) -- fade without destroying. a pool restores Transparency on return.

local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

type SequenceTarget = {
	Instance: Instance,
	Original: NumberSequence,
	Set: (NumberSequence) -> (),
}

local VfxFade = {}

-- amount 0 is the original sequence, 1 is fully transparent
local function scaleSequence(sequence: NumberSequence, amount: number): NumberSequence
	local keypoints = {}
	for index, keypoint in sequence.Keypoints do
		keypoints[index] = NumberSequenceKeypoint.new(
			keypoint.Time,
			keypoint.Value + (1 - keypoint.Value) * amount,
			keypoint.Envelope * (1 - amount)
		)
	end
	return NumberSequence.new(keypoints)
end

local function track(
	list: { SequenceTarget },
	item: Instance,
	original: NumberSequence,
	set: (NumberSequence) -> ()
)
	table.insert(list, { Instance = item, Original = original, Set = set })
end

local function collect(root: Instance): { Instance }
	local all = root:GetDescendants()
	table.insert(all, root)
	return all
end

function VfxFade.FadeOut(root: Instance, seconds: number, destroy: boolean?)
	local shouldDestroy = destroy ~= false
	seconds = math.max(seconds, 1 / 60)
	local sequences: { SequenceTarget } = {}
	local tweenInfo = TweenInfo.new(seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

	for _, item in collect(root) do
		if item:IsA("ParticleEmitter") then
			item.Enabled = false
			track(sequences, item, item.Transparency, function(sequence)
				item.Transparency = sequence
			end)
		elseif item:IsA("Trail") then
			item.Enabled = false
			track(sequences, item, item.Transparency, function(sequence)
				item.Transparency = sequence
			end)
		elseif item:IsA("Beam") then
			track(sequences, item, item.Transparency, function(sequence)
				item.Transparency = sequence
			end)
		elseif item:IsA("BasePart") or item:IsA("Decal") then
			-- Texture is a Decal subclass, so this covers both
			TweenService:Create(item, tweenInfo, { Transparency = 1 }):Play()
		elseif item:IsA("Light") then
			TweenService:Create(item, tweenInfo, { Brightness = 0 }):Play()
		end
	end

	local elapsed = 0
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(dt: number)
		elapsed += dt
		local amount = math.clamp(elapsed / seconds, 0, 1)
		for _, target in sequences do
			if target.Instance.Parent then
				target.Set(scaleSequence(target.Original, amount))
			end
		end
		if amount >= 1 then
			connection:Disconnect()
			if shouldDestroy then
				root:Destroy()
			end
		end
	end)
end

return VfxFade
