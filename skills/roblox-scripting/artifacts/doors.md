# door system example

a door system looks simple, but a game can have many kinds of doors. this example shows the bar from `roblox-scripting` on a small system.

- client and server are separate. the client does visuals. the server owns state and writes it as attributes on the door model, so it replicates and streams in with the door.
- CollectionService tags handle doors streaming in and out.
- a standard "door chassis": the door is a Model with a hinge part. it is moved with `:GetPivot()` and `:PivotTo()` and a configurable opening angle, so every door kind works the same way.
- door kinds are shared enums. each kind gets a handler table with Open and Close, so adding a door kind is one new table entry.
- IsLocked and FriendsOnly are gameplay features added only when the game design needs them (e.g. roleplay games like cops and criminals or city rp).

## DoorsConfigs (shared, ReplicatedStorage in a standard spot)

```luau
--!strict
local Module = {}

Module.DoorKindEnums = {
	SINGLE_VAR_A = 1,
	DOUBLE_VAR_A = 2,
}

Module.DoorConfigs = {}

function Module.GetDoorKindConfig(kind: number)
	-- TODO
end

return Module
```

## DoorsServer (server)

```luau
--!strict
-- IsLocked / FriendsOnly are gameplay features added only when the design needs them (e.g. roleplay games).
-- when enabled, the server checks them in CanPlayerInteractWithDoor.
export type DoorDataServer = {Kind: number, Model: Model, IsOpen: boolean, IsLocked: boolean, FriendsOnly: boolean}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SharedDoorsConfigs = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("DoorsConfigs"))

local WOCache: {[string]: boolean} = {}
local function WarnOnceStr(msg: string)
	if WOCache[msg] then
		return
	end
	warn(msg)
	WOCache[msg] = true
end

-- Module code assumes a framework here
local Module = {}

-- returns a reason string so the client can say why the door cannot be used
function Module.CanPlayerInteractWithDoor(player: Player, door: Model): (boolean, string)
	-- check locked (only the owner can open it), friends only (is the player a friend), etc.
	return false, "NotImplemented"
end

function Module.PlayerAttemptInteraction(player: Player, door: Model): (boolean, string)
	-- flip the state via door:SetAttribute("IsOpen", not door:GetAttribute("IsOpen"))
	-- attributes replicate to clients by themselves, no remote needed for state
	return false, "NotImplemented"
end

--function Module.SetupDoorInstance(door: Model)
-- local door_kind = door:GetAttribute("Kind")
-- if not door_kind then
-- WarnOnceStr(string.format("Invalid door at: %s", door:GetFullName()))
-- return
-- end
-- local door_config = SharedDoorsConfigs.GetDoorKindConfig(door_kind)
-- TODO
--end

--function Module.CleanupDoorInstance(door: Model)

--end

function Module.Init(_)

end

function Module.Start()
	-- use collection service (GetTagged + GetInstanceAddedSignal/GetInstanceRemovedSignal) to call SetupDoorInstance and CleanupDoorInstance
	-- SetupDoorInstance sets the default "IsOpen" attribute and creates the proximity prompt that calls PlayerAttemptInteraction
end

return Module
```

## DoorsClient (client, a standard spot in StarterPlayerScripts)

```luau
--!strict
-- IsLocked / FriendsOnly are gameplay features added only when the design needs them (e.g. roleplay games).
-- the client shows them via a billboard or whatever the ui design chose.
export type DoorDataClient = {Kind: number, Model: Model, IsOpen: boolean, IsLocked: boolean, FriendsOnly: boolean}

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SharedDoorsConfigs = require(ReplicatedStorage:WaitForChild("Modules"):WaitForChild("DoorsConfigs"))

local WOCache: {[string]: boolean} = {}
local function WarnOnceStr(msg: string)
	if WOCache[msg] then
		return
	end
	warn(msg)
	WOCache[msg] = true
end

local Module = {}

Module.DOOR_HANDLERS = {
	[SharedDoorsConfigs.DoorKindEnums.SINGLE_VAR_A] = {
		Open = function(data: DoorDataClient)
			-- TODO: hinge + door model pivot + tween
		end,
		Close = function(data: DoorDataClient)
			-- TODO: hinge + door model pivot + tween
		end,
	},
	[SharedDoorsConfigs.DoorKindEnums.DOUBLE_VAR_A] = {
		Open = function(data: DoorDataClient)
			-- TODO: two hinges + two separate door models + two tweens
		end,
		Close = function(data: DoorDataClient)
			-- TODO: two hinges + two separate door models + two tweens
		end,
	}
}

function Module.HandleState(data: DoorDataClient)
	local door_handler = Module.DOOR_HANDLERS[data.Kind]
	if not door_handler then
		WarnOnceStr(string.format("Door of kind %s does not have a handler!", tostring(data.Kind)))
		return
	end

	if data.IsOpen then
		door_handler.Open(data)
	else
		door_handler.Close(data)
	end
end

function Module.Init(_)

end

function Module.Start()
	-- use collection service (GetTagged + GetInstanceAddedSignal/GetInstanceRemovedSignal) so doors streaming in and out are handled
	-- on added: build DoorDataClient from the model attributes, call HandleState, connect GetAttributeChangedSignal("IsOpen") to HandleState
	-- on removed: disconnect that door's connections
end

return Module
```

## why it looks like this

- the handler tables split the code up instead of one big table. finding the handler for a door kind is quick, and it reads well once you start reading.
- the comments only state intent, gameplay context and TODOs.
- the shared enums keep door kinds consistent on client and server.
