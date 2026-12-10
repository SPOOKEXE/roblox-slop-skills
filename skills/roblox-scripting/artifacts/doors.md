# door system example

a door system looks simple, but a game can have many kinds of doors. this is the bar from `roblox-scripting` on a small system: three files that pass [check.sh](check.sh) as written.

the door chassis, set once so every kind works the same way:
- a door is a Model tagged `Door`, with a PrimaryPart and a `Kind` attribute naming a row in the config.
- each leaf's parts are welded to an anchored hinge part, so moving the hinge moves the leaf.
- the server owns one fact, the `IsOpen` attribute. it replicates and streams in with the door, so there is no remote.
- the client draws that fact. it tweens hinges locally, so the server pays nothing for motion. the server's copy of the door never moves: a game whose npcs or server physics must pass an open door also switches the leaves' collision group in `TryToggle`.
- `IsLocked` is read if a game sets it. who may lock a door, friends-only doors and keys are gameplay, added when the design asks.

## DoorsConfig (shared, `src/shared/DoorsConfig.luau`)

```luau
--!strict
-- DoorsConfig: every door kind as a frozen data row, plus the one reader both sides share.
-- a new swinging or sliding door is one row here, no code.

export type Motion = "Swing" | "Slide"
export type Kind = {
	Motion: Motion,
	Hinges: { string }, -- hinge part names inside the door model. the second hinge mirrors the first
	Amount: number, -- degrees for Swing, studs for Slide
	Seconds: number,
	Reach: number, -- studs. the prompt distance, rechecked on the server
}

local DoorsConfig = {}

DoorsConfig.Tag = "Door"
DoorsConfig.ReachSlack = 4 -- studs of latency allowance on the server's reach check

local kinds: { [string]: Kind } = {
	Single = { Motion = "Swing", Hinges = { "Hinge" }, Amount = 95, Seconds = 0.35, Reach = 10 },
	Double = { Motion = "Swing", Hinges = { "HingeLeft", "HingeRight" }, Amount = 100, Seconds = 0.45, Reach = 12 },
	Sliding = { Motion = "Slide", Hinges = { "HingeLeft", "HingeRight" }, Amount = 4, Seconds = 0.3, Reach = 12 },
}
-- freeze is shallow, so each row and its list are frozen too
for _, kind in kinds do
	table.freeze(kind.Hinges)
	table.freeze(kind)
end
DoorsConfig.Kinds = table.freeze(kinds)

-- the Kind attribute is authored in Studio, so it is unknown until checked
function DoorsConfig.KindOf(door: Instance): Kind?
	local name = door:GetAttribute("Kind")
	return if type(name) == "string" then DoorsConfig.Kinds[name] else nil
end

return table.freeze(DoorsConfig)
```

## Doors (server, `src/server/Systems/Doors.luau`)

```luau
--!strict
-- Doors (server): owns door state. state is the IsOpen attribute on the door model, so it replicates
-- and streams in with the door and needs no remote. public: TryToggle, Start.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local DoorsConfig = require(ReplicatedStorage.Shared.DoorsConfig)

local Doors = {}

local bound: { [Model]: { Prompt: ProximityPrompt, BusyUntil: number } } = {}

-- the one way a door changes state: prompts, admin commands and specs all call this.
-- refuses with a reason code and changes nothing.
function Doors.TryToggle(player: Player, door: Model): (boolean, string?)
	local kind, record = DoorsConfig.KindOf(door), bound[door]
	if not kind or not record then
		return false, "NotADoor"
	end
	-- Triggered is client input and can be fired from anywhere, so reach is checked again here
	local root = player.Character and player.Character.PrimaryPart
	local reach = kind.Reach + DoorsConfig.ReachSlack
	if not root or (root.Position - door:GetPivot().Position).Magnitude > reach then
		return false, "TooFar"
	end
	if door:GetAttribute("IsLocked") == true then
		return false, "Locked"
	end
	local now = os.clock()
	if now < record.BusyUntil then
		return false, "Busy"
	end
	record.BusyUntil = now + kind.Seconds
	door:SetAttribute("IsOpen", door:GetAttribute("IsOpen") ~= true)
	return true, nil
end

local function bind(door: Instance)
	if not door:IsA("Model") or bound[door] then
		return
	end
	local kind = DoorsConfig.KindOf(door)
	if not kind or not door.PrimaryPart then
		warn(`[Doors] {door:GetFullName()} needs a Kind attribute from DoorsConfig and a PrimaryPart`)
		return
	end
	if door:GetAttribute("IsOpen") == nil then
		door:SetAttribute("IsOpen", false)
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Use"
	prompt.MaxActivationDistance = kind.Reach
	prompt.Triggered:Connect(function(player)
		Doors.TryToggle(player, door)
	end)
	prompt.Parent = door
	bound[door] = { Prompt = prompt, BusyUntil = 0 }
end

local function unbind(door: Instance)
	if not door:IsA("Model") then
		return
	end
	local record = bound[door]
	if record then
		record.Prompt:Destroy()
		bound[door] = nil
	end
end

function Doors.Start()
	CollectionService:GetInstanceAddedSignal(DoorsConfig.Tag):Connect(bind)
	CollectionService:GetInstanceRemovedSignal(DoorsConfig.Tag):Connect(unbind)
	for _, door in CollectionService:GetTagged(DoorsConfig.Tag) do
		bind(door)
	end
end

return Doors
```

## Doors (client, `src/client/Systems/Doors.luau`)

```luau
--!strict
-- Doors (client): draws door state. HandleState is the one entry point and hides every door kind.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local DoorsConfig = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("DoorsConfig"))

local Doors = {}

-- one adapter per motion: the closed hinge CFrame in, the open one out. a new motion is one entry here.
local MOTIONS: { [DoorsConfig.Motion]: (closed: CFrame, amount: number) -> CFrame } = {
	Swing = function(closed: CFrame, amount: number): CFrame
		return closed * CFrame.Angles(0, math.rad(amount), 0)
	end,
	Slide = function(closed: CFrame, amount: number): CFrame
		return closed * CFrame.new(amount, 0, 0)
	end,
}

-- closed CFrame per hinge, read once before the hinge first moves. weak keys: a destroyed door is not kept alive
local closedCFrames: { [BasePart]: CFrame } = setmetatable({}, { __mode = "k" }) :: any
local connections: { [Model]: RBXScriptConnection } = {}

-- moves the door to match its IsOpen attribute. instant for a door that just streamed in.
function Doors.HandleState(door: Model, instant: boolean?)
	local kind = DoorsConfig.KindOf(door)
	if not kind then
		return
	end
	local open = door:GetAttribute("IsOpen") == true
	local info = TweenInfo.new(kind.Seconds, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	for index, hingeName in kind.Hinges do
		local hinge = door:FindFirstChild(hingeName)
		if not hinge or not hinge:IsA("BasePart") then
			continue
		end
		local closed = closedCFrames[hinge] or hinge.CFrame
		closedCFrames[hinge] = closed
		local amount = if index % 2 == 0 then -kind.Amount else kind.Amount
		local goal = if open then MOTIONS[kind.Motion](closed, amount) else closed
		if instant then
			hinge.CFrame = goal
		else
			-- a new tween on the same property replaces the running one, so spam never leaves a door half open
			TweenService:Create(hinge, info, { CFrame = goal }):Play()
		end
	end
end

local function bind(door: Instance)
	if not door:IsA("Model") or connections[door] then
		return
	end
	connections[door] = door:GetAttributeChangedSignal("IsOpen"):Connect(function()
		Doors.HandleState(door)
	end)
	Doors.HandleState(door, true)
end

local function unbind(door: Instance)
	if not door:IsA("Model") then
		return
	end
	local connection = connections[door]
	if connection then
		connection:Disconnect()
		connections[door] = nil
	end
end

function Doors.Start()
	-- tag signals also fire on stream in and out, so doors far from the player cost nothing
	CollectionService:GetInstanceAddedSignal(DoorsConfig.Tag):Connect(bind)
	CollectionService:GetInstanceRemovedSignal(DoorsConfig.Tag):Connect(unbind)
	for _, door in CollectionService:GetTagged(DoorsConfig.Tag) do
		bind(door)
	end
end

return Doors
```

## why it looks like this

- deep module: callers know `TryToggle(player, door)` and `HandleState(door)`. kinds, hinges, tweens and prompts stay inside.
- nature rules: a new door kind is one config row. a new motion (a rising gate) is one `MOTIONS` entry plus its word in the `Motion` type, and that is the only place a second implementation plugs in.
- the server trusts nothing from the prompt: `TryToggle` rechecks reach, lock and timing, and every refusal returns a reason code before any write.
- one way in: the prompt, an admin command and a Studio spec all call `TryToggle`, so a spec can assert that a toggle from 50 studs returns `"TooFar"` and leaves `IsOpen` unchanged.
- outside data is refined once: `KindOf` turns the authored attribute into a typed row or nil, and nothing past it reads the raw attribute.
- edges: tag signals bind and unbind on stream in and out, a door that streams in snaps to its state instead of replaying the swing, a replaced tween cannot leave a door half open, and every connection and prompt made in `bind` is removed in `unbind`.
- the systems have no `Init` because they need no siblings. the loader calls `Start` once every system is loaded.
- comments say what each piece is for and where the design decided something. none repeats the line under it.
