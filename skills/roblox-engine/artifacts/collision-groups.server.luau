--!strict
-- Script in ServerScriptService. defines every collision group and its matrix in one table, registers them once
-- at startup, and keeps every player character in the Players group (all parts, accessories added later, every respawn).
-- other systems set `part.CollisionGroup = "Projectiles"` etc. on the parts they spawn.
-- edit GROUPS and NO_COLLIDE, nothing else. pairs not listed collide.

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")

local GROUPS = { "Players", "Npcs", "Projectiles", "Pickups", "Debris" }

-- pairs that pass through each other
local NO_COLLIDE: { { string } } = {
	{ "Players", "Players" },
	{ "Players", "Pickups" },
	{ "Projectiles", "Projectiles" },
	{ "Projectiles", "Pickups" },
	{ "Debris", "Players" },
	{ "Debris", "Npcs" },
}

for _, name in GROUPS do
	if not PhysicsService:IsCollisionGroupRegistered(name) then
		PhysicsService:RegisterCollisionGroup(name)
	end
end
for _, pair in NO_COLLIDE do
	PhysicsService:CollisionGroupSetCollidable(pair[1], pair[2], false)
end

local function setGroup(instance: Instance, group: string)
	if instance:IsA("BasePart") then
		instance.CollisionGroup = group
	end
end

local function onCharacterAdded(character: Model)
	for _, descendant in character:GetDescendants() do
		setGroup(descendant, "Players")
	end
	-- accessories and tools arrive after CharacterAdded. the connection dies with the character model.
	character.DescendantAdded:Connect(function(descendant)
		setGroup(descendant, "Players")
	end)
end

local function onPlayerAdded(player: Player)
	player.CharacterAdded:Connect(onCharacterAdded)
	if player.Character then
		onCharacterAdded(player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)
for _, player in Players:GetPlayers() do
	onPlayerAdded(player)
end
