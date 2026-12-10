--!strict
-- LocalScript in StarterPlayerScripts. it runs once per session, but the character is a new model on every spawn,
-- so everything tied to the character is rebound on CharacterAdded and cleaned up on removal or death.

local Players = game:GetService("Players")

local player = Players.LocalPlayer
local connections: { RBXScriptConnection } = {}

local function cleanup()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
end

-- bind per-character systems here (animation player, camera, tool handling)
local function bindCharacterSystems(character: Model, humanoid: Humanoid, animator: Animator)
	-- e.g. AnimationPlayer.Bind(animator)
	-- put every connection made here into `connections` so cleanup removes it
end

local function onCharacterAdded(character: Model)
	cleanup()
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local animator = humanoid:WaitForChild("Animator") :: Animator

	table.insert(connections, humanoid.Died:Connect(cleanup))
	bindCharacterSystems(character, humanoid, animator)
end

player.CharacterAdded:Connect(onCharacterAdded)
player.CharacterRemoving:Connect(cleanup)

-- the character can exist before this script connects
if player.Character then
	task.spawn(onCharacterAdded, player.Character)
end
