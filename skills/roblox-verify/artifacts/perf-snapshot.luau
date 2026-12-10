--!strict
-- prints the numbers for the performance budget check.
-- run during a playtest with the studio mcp execute_luau, once with datamodel_type Server and once with Client.
-- the Stats time values use the units in the Stats class docs. the fps and worst frame numbers are measured here.

local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")

local parts, meshParts, lights, emitters = 0, 0, 0, 0
for _, descendant in workspace:GetDescendants() do
	if descendant:IsA("BasePart") then
		parts += 1
		if descendant:IsA("MeshPart") then
			meshParts += 1
		end
	elseif descendant:IsA("Light") then
		lights += 1
	elseif descendant:IsA("ParticleEmitter") then
		emitters += 1
	end
end

-- average frame rate and worst frame over 3 seconds
local frames, total, worst = 0, 0, 0
local connection = RunService.Heartbeat:Connect(function(dt)
	frames += 1
	total += dt
	worst = math.max(worst, dt)
end)
task.wait(3)
connection:Disconnect()

print(string.format(
	"[perf %s] fps %.1f | worst frame %.1f ms | heartbeat time %.2f | physics step time %.2f | parts %d (mesh %d) | lights %d | emitters %d | instances %d | send %.1f kbps | recv %.1f kbps | memory %.0f mb",
	if RunService:IsServer() then "server" else "client",
	frames / total,
	worst * 1000,
	Stats.HeartbeatTime,
	Stats.PhysicsStepTime,
	parts,
	meshParts,
	lights,
	emitters,
	Stats.InstanceCount,
	Stats.DataSendKbps,
	Stats.DataReceiveKbps,
	Stats:GetTotalMemoryUsageMb()
))
