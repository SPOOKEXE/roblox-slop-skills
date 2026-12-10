--!strict
-- AnimationPlayer (client ModuleScript): loads each animation once per Animator and reuses the tracks.
-- call Bind(animator) on every CharacterAdded (see roblox-engine's character-lifecycle), then play by name.
-- priorities and weights live in the table below, so layering is set in one place.

export type AnimationDef = {
	Id: string,
	Priority: Enum.AnimationPriority,
	Looped: boolean,
}

local ANIMATIONS: { [string]: AnimationDef } = {
	-- replace the ids with animations owned by the experience owner (user or group)
	Run = { Id = "rbxassetid://0", Priority = Enum.AnimationPriority.Movement, Looped = true }, -- legs only, upper body free
	Aim = { Id = "rbxassetid://0", Priority = Enum.AnimationPriority.Action, Looped = true }, -- arms and torso only
	Reload = { Id = "rbxassetid://0", Priority = Enum.AnimationPriority.Action2, Looped = false },
}

local AnimationPlayer = {}

local tracks: { [string]: AnimationTrack } = {}

function AnimationPlayer.Bind(animator: Animator)
	for _, track in tracks do
		track:Stop(0)
	end
	table.clear(tracks)

	for name, def in ANIMATIONS do
		local animation = Instance.new("Animation")
		animation.AnimationId = def.Id
		local track = animator:LoadAnimation(animation)
		track.Priority = def.Priority
		track.Looped = def.Looped
		tracks[name] = track
	end
end

function AnimationPlayer.Play(name: string, fadeTime: number?, weight: number?, speed: number?)
	local track = tracks[name]
	if not track then
		warn("[AnimationPlayer] unknown or unbound animation", name)
		return
	end
	track:Play(fadeTime or 0.15, weight or 1, speed or 1)
end

function AnimationPlayer.Stop(name: string, fadeTime: number?)
	local track = tracks[name]
	if track then
		track:Stop(fadeTime or 0.15)
	end
end

-- blend two tracks at the same priority, e.g. aim straight vs aim leaning
function AnimationPlayer.SetWeight(name: string, weight: number, fadeTime: number?)
	local track = tracks[name]
	if track then
		track:AdjustWeight(weight, fadeTime or 0.15)
	end
end

-- time sounds, vfx and hit frames to markers set in the animation editor
function AnimationPlayer.OnMarker(name: string, marker: string, callback: (param: string) -> ()): RBXScriptConnection?
	local track = tracks[name]
	if not track then
		return nil
	end
	return track:GetMarkerReachedSignal(marker):Connect(callback)
end

return AnimationPlayer
