--!strict
-- CameraShake (client ModuleScript): trauma shake for explosions, quakes, heavy landings and boss slams.
-- Add() stacks trauma from 0 to 1. strength is trauma squared, so small hits stay subtle and big ones read big.
-- the last offset is removed before the camera scripts run and the new one applied after them,
-- so the default camera never drifts. it is bound to render step only while trauma is above 0.
-- reduced motion cuts the shake to a quarter. for a light hit, use the discrete kick in roblox-polish feel.md.
--
-- usage:
--   CameraShake.Add(0.6)                          -- nearby explosion
--   CameraShake.Add(0.3 * (1 - distance / 60))    -- falloff with distance
--   CameraShake.Stop()                            -- cutscene start, death, menu open

local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")

local MAX_OFFSET = 0.5 -- studs at trauma 1
local MAX_ANGLE = math.rad(2.5) -- pitch, yaw and roll at trauma 1
local DECAY = 1.5 -- trauma lost per second
local FREQUENCY = 16 -- noise steps per second
local REDUCED_SCALE = 0.25

local UNDO_STEP = "CameraShakeUndo"
local APPLY_STEP = "CameraShakeApply"

local trauma = 0
local clock = 0
local applied = CFrame.identity
local bound = false
local seed = Random.new():NextNumber(0, 1000)

local CameraShake = {}

local function noise(channel: number): number
	return math.clamp(math.noise(seed + channel * 17.31, clock) * 2, -1, 1)
end

local function unbind()
	if bound then
		bound = false
		RunService:UnbindFromRenderStep(UNDO_STEP)
		RunService:UnbindFromRenderStep(APPLY_STEP)
	end
end

local function undo()
	local camera = workspace.CurrentCamera
	camera.CFrame *= applied:Inverse()
	applied = CFrame.identity
end

local function apply(dt: number)
	trauma = math.max(trauma - DECAY * dt, 0)
	if trauma == 0 then
		unbind()
		return
	end
	clock += dt * FREQUENCY
	local strength = trauma * trauma * (if GuiService.ReducedMotionEnabled then REDUCED_SCALE else 1)
	local offset = MAX_OFFSET * strength
	local angle = MAX_ANGLE * strength
	applied = CFrame.new(noise(1) * offset, noise(2) * offset, 0)
		* CFrame.Angles(noise(3) * angle, noise(4) * angle, noise(5) * angle)
	local camera = workspace.CurrentCamera
	camera.CFrame *= applied
end

function CameraShake.Add(amount: number)
	trauma = math.clamp(trauma + amount, 0, 1)
	if trauma > 0 and not bound then
		bound = true
		RunService:BindToRenderStep(UNDO_STEP, Enum.RenderPriority.Camera.Value - 1, undo)
		RunService:BindToRenderStep(APPLY_STEP, Enum.RenderPriority.Camera.Value + 1, apply)
	end
end

function CameraShake.Stop()
	trauma = 0
	if bound then
		undo()
	end
	unbind()
end

return CameraShake
