--!strict
-- server Script in ServerScriptService. sets up every player, including ones who joined before this script ran
-- (common in studio), and saves on leave and on shutdown.

local Players = game:GetService("Players")

local function onCharacterAdded(player: Player, character: Model)
	-- per-character server setup (spawn protection, loadout)
end

local function onPlayerAdded(player: Player)
	-- load data with your session-locked data module (e.g. ProfileStore), create leaderstats

	player.CharacterAdded:Connect(function(character)
		onCharacterAdded(player, character)
	end)
	if player.Character then
		task.spawn(onCharacterAdded, player, player.Character)
	end
end

local function onPlayerRemoving(player: Player)
	-- save and release the player's data
end

Players.PlayerAdded:Connect(onPlayerAdded)
Players.PlayerRemoving:Connect(onPlayerRemoving)

for _, player in Players:GetPlayers() do
	task.spawn(onPlayerAdded, player)
end

game:BindToClose(function()
	-- only needed for a custom data layer: ProfileStore saves and releases sessions on close by itself.
	-- the server gets about 30 seconds, so save every player in parallel, then wait for all of them.
	local pending = 0
	for _, player in Players:GetPlayers() do
		pending += 1
		task.spawn(function()
			onPlayerRemoving(player)
			pending -= 1
		end)
	end
	while pending > 0 do
		task.wait()
	end
end)
