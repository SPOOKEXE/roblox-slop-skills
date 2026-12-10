--!strict
-- Zones: named areas that drive both rules and presentation from one source.
-- Shared module. Each zone is a part tagged "Zone" with attributes:
--   Zone: string (the zone name, from words.md; defaults to the part name)
--   Priority: number? (higher wins where zones overlap, e.g. an arena inside a biome)
-- Zone parts are invisible, CanCollide/CanTouch/CanQuery off, and kept on the client
-- (a Persistent model under streaming), since the client reads them too.
--
-- Server: Zones.ZoneAt(root.Position) before any zone-only action (start a wave only at home).
-- Client: Zones.Track() once, then each presentation layer watches:
--   Zones.Watch(function(zone, previous) Music.Play(MUSIC[zone] or MUSIC.World) end)
--   Zones.Watch(function(zone) Hud.SetVisible("StartWave", zone == "Home") end)
--   Zones.Watch(function(zone) Look.Tween(LOOKS[zone] or LOOKS.World, 1.5) end)

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local TAG = "Zone"
local DEFAULT = "World"
local TICK = 0.2 -- seconds between checks
local CONFIRM_TICKS = 2 -- a new zone must hold this many checks, so border walking never flickers

export type Watcher = (zone: string, previous: string) -> ()

local Zones = {}

local current = DEFAULT
local watchers: { Watcher } = {}

local function inside(part: BasePart, position: Vector3): boolean
	local rel = part.CFrame:PointToObjectSpace(position)
	local half = part.Size / 2
	return math.abs(rel.X) <= half.X and math.abs(rel.Y) <= half.Y and math.abs(rel.Z) <= half.Z
end

-- The highest-priority zone containing the position, or "World". Works on server and client.
function Zones.ZoneAt(position: Vector3): string
	local best, bestPriority = DEFAULT, -math.huge
	for _, inst in CollectionService:GetTagged(TAG) do
		if inst:IsA("BasePart") and inside(inst, position) then
			local priority = inst:GetAttribute("Priority")
			local p = if typeof(priority) == "number" then priority else 0
			if p > bestPriority then
				local name = inst:GetAttribute("Zone")
				best = if typeof(name) == "string" then name else inst.Name
				bestPriority = p
			end
		end
	end
	return best
end

-- The local player's confirmed zone. Client only, after Track().
function Zones.Current(): string
	return current
end

-- Calls fn now with the current zone, then on every change. Returns a function that stops watching.
function Zones.Watch(fn: Watcher): () -> ()
	table.insert(watchers, fn)
	task.spawn(fn, current, current)
	return function()
		local index = table.find(watchers, fn)
		if index then
			table.remove(watchers, index)
		end
	end
end

local function set(zone: string)
	if zone == current then
		return
	end
	local previous = current
	current = zone
	for _, fn in table.clone(watchers) do
		task.spawn(fn, zone, previous)
	end
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	if not character then
		return nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if not humanoid or humanoid.Health <= 0 then
		return nil
	end
	local root = character:FindFirstChild("HumanoidRootPart")
	return if root and root:IsA("BasePart") then root else nil
end

-- Client only. Follows the local character; dead or missing characters fall back to "World". Call once.
function Zones.Track()
	assert(RunService:IsClient(), "Zones.Track is client only")
	local player = Players.LocalPlayer
	local elapsed = 0
	local pending, held = DEFAULT, 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed < TICK then
			return
		end
		elapsed = 0
		local root = rootOf(player)
		local seen = if root then Zones.ZoneAt(root.Position) else DEFAULT
		if seen ~= pending then
			pending, held = seen, 0
		end
		held += 1
		-- death and respawn switch at once; walking across a border waits for confirmation
		if held >= CONFIRM_TICKS or not root then
			set(pending)
		end
	end)
end

return Zones
