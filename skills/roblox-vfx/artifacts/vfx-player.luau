--!strict
-- VfxPlayer (client ModuleScript): plays effect templates by name, scales them by VfxQuality,
-- and cleans up or pools them after their max lifetime. the server never calls this, it sends an event.
--
-- templates: ReplicatedStorage.VFX.<Name>, a Model with an invisible, anchored PrimaryPart and
-- Attachments holding the emitters, beams, trails, lights and sounds. attributes:
--   ParticleEmitter EmitCount (number): burst size, emitted once. author these with Enabled = false.
--   ParticleEmitter EmitDelay (number): seconds after Play before the burst or stream starts.
--   ParticleEmitter EmitDuration (number): stream for this long, then Enabled = false.
--   Model MaxLifetime (number): overrides the computed lifetime.
--   Model PoolSize (number): keep up to this many copies for reuse (frequent effects only).
-- emitters with neither EmitCount nor EmitDuration keep their authored Enabled and run until Stop or the end.
--
-- usage:
--   local handle = VfxPlayer.Play("IceSlam", CFrame.new(hitPosition))
--   local aura = VfxPlayer.Play("ChargeAura", root.CFrame, { Follow = root })
--   aura.Stop() -- streams stop, live particles fade, then cleanup

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local VfxQuality = require((script.Parent :: Instance):WaitForChild("VfxQuality"))

local CLEANUP_MARGIN = 0.2

export type Options = {
	Follow: BasePart?, -- welds the effect to this part, so it moves with it
}

export type Handle = {
	Stop: () -> (),
}

local templates = ReplicatedStorage:WaitForChild("VFX")
local effectsFolder = Instance.new("Folder")
effectsFolder.Name = "ClientEffects"
effectsFolder.Parent = workspace

local VfxPlayer = {}

local lifetimes: { [string]: number } = {}
local pools: { [string]: { Model } } = {}

local function numberAttribute(instance: Instance, name: string): number?
	local value = instance:GetAttribute(name)
	return if typeof(value) == "number" then value else nil
end

-- longest time any part of the template can stay visible
local function computeLifetime(template: Model): number
	local override = numberAttribute(template, "MaxLifetime")
	if override then
		return override
	end
	local longest = 0
	for _, descendant in template:GetDescendants() do
		if descendant:IsA("ParticleEmitter") then
			local start = (numberAttribute(descendant, "EmitDelay") or 0) + (numberAttribute(descendant, "EmitDuration") or 0)
			longest = math.max(longest, start + descendant.Lifetime.Max)
		elseif descendant:IsA("Trail") then
			longest = math.max(longest, descendant.Lifetime)
		elseif descendant:IsA("Sound") then
			longest = math.max(longest, descendant.TimeLength)
		end
	end
	return longest + CLEANUP_MARGIN
end

local function longestParticle(model: Model): number
	local longest = 0
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("ParticleEmitter") then
			longest = math.max(longest, descendant.Lifetime.Max)
		elseif descendant:IsA("Trail") then
			longest = math.max(longest, descendant.Lifetime)
		end
	end
	return longest + CLEANUP_MARGIN
end

-- remembers authored values once per copy, so pooled copies can be reset
local function prepare(model: Model)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("ParticleEmitter") then
			descendant:SetAttribute("BaseRate", descendant.Rate)
			descendant:SetAttribute("AuthoredEnabled", descendant.Enabled)
		elseif descendant:IsA("Beam") then
			descendant:SetAttribute("AuthoredEnabled", descendant.Enabled)
		end
	end
end

local function take(name: string): Model
	local pool = pools[name]
	if pool and #pool > 0 then
		return table.remove(pool) :: Model
	end
	local template = templates:FindFirstChild(name)
	assert(template and template:IsA("Model") and template.PrimaryPart, `VFX template {name} must be a Model with a PrimaryPart`)
	if not lifetimes[name] then
		lifetimes[name] = computeLifetime(template)
	end
	local model = template:Clone()
	prepare(model)
	return model
end

local function release(name: string, model: Model)
	local pool = pools[name] or {}
	pools[name] = pool
	local poolSize = numberAttribute(model, "PoolSize") or 0
	if #pool >= poolSize then
		model:Destroy()
		return
	end
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("ParticleEmitter") then
			descendant.Enabled = false
			descendant:Clear()
		elseif descendant:IsA("Trail") then
			descendant.Enabled = false
			descendant:Clear()
		elseif descendant:IsA("Sound") then
			descendant:Stop()
		elseif descendant:IsA("WeldConstraint") and descendant.Name == "VfxFollowWeld" then
			descendant:Destroy()
		end
	end
	model.Parent = nil
	table.insert(pool, model)
end

local function setStreams(model: Model, on: boolean)
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("ParticleEmitter") then
			descendant.Enabled = on
		elseif descendant:IsA("Trail") then
			descendant.Enabled = on
		elseif descendant:IsA("Beam") then
			descendant.Enabled = on
		end
	end
end

function VfxPlayer.Play(name: string, cframe: CFrame, options: Options?): Handle
	local model = take(name)
	local root = model.PrimaryPart :: BasePart
	local threads: { thread } = {}
	local finished = false
	local followConnection: RBXScriptConnection? = nil

	model:PivotTo(cframe)
	local follow = options and options.Follow
	if follow then
		root.Anchored = false
		root.Massless = true
		local weld = Instance.new("WeldConstraint")
		weld.Name = "VfxFollowWeld"
		weld.Part0 = root
		weld.Part1 = follow
		weld.Parent = root
	else
		root.Anchored = true
	end
	model.Parent = effectsFolder

	local multiplier = VfxQuality.Get()
	for _, descendant in model:GetDescendants() do
		if descendant:IsA("ParticleEmitter") then
			local emitter = descendant
			local delay = numberAttribute(emitter, "EmitDelay") or 0
			local count = numberAttribute(emitter, "EmitCount")
			local duration = numberAttribute(emitter, "EmitDuration")
			emitter.Rate = (numberAttribute(emitter, "BaseRate") or emitter.Rate) * multiplier
			if count then
				emitter.Enabled = false
				table.insert(threads, task.delay(delay, function()
					emitter:Emit(math.max(1, math.round(count * multiplier)))
				end))
			elseif duration then
				emitter.Enabled = false
				table.insert(threads, task.delay(delay, function()
					emitter.Enabled = true
					task.wait(duration)
					emitter.Enabled = false
				end))
			else
				emitter.Enabled = emitter:GetAttribute("AuthoredEnabled") == true
			end
		elseif descendant:IsA("Trail") then
			descendant:Clear()
			descendant.Enabled = true
		elseif descendant:IsA("Beam") then
			descendant.Enabled = descendant:GetAttribute("AuthoredEnabled") == true
		elseif descendant:IsA("Sound") then
			descendant:Play()
		end
	end

	local function finish()
		if finished then
			return
		end
		finished = true
		if followConnection then
			followConnection:Disconnect()
		end
		for _, thread in threads do
			if coroutine.status(thread) ~= "dead" then
				task.cancel(thread)
			end
		end
		release(name, model)
	end

	local endThread = task.delay(lifetimes[name], finish)

	local handle = {}
	function handle.Stop()
		if finished then
			return
		end
		task.cancel(endThread)
		for _, thread in threads do
			if coroutine.status(thread) ~= "dead" then
				task.cancel(thread)
			end
		end
		table.clear(threads)
		setStreams(model, false)
		-- live particles fade on their own before the copy is released
		endThread = task.delay(longestParticle(model), finish)
	end

	if follow then
		-- the followed part is gone (character died, target streamed out): park the effect and stop it
		followConnection = follow.Destroying:Connect(function()
			root.Anchored = true
			handle.Stop()
		end)
	end
	return handle
end

return VfxPlayer
