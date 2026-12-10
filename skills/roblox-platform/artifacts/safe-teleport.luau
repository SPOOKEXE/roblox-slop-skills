--!strict
-- SafeTeleport (server ModuleScript): TeleportAsync with retries for both failure kinds:
-- the call throwing (pcall + backoff), and the call succeeding but the hop failing later (TeleportInitFailed).
--   SafeTeleport.Start()                                  -- once, connects TeleportInitFailed
--   SafeTeleport.ToPlace(placeId, players)                -- public server
--   local serverId = SafeTeleport.ToReserved(placeId, players, nil, { matchId = id })  -- new reserved server
--   SafeTeleport.ToReserved(placeId, latePlayers, serverId, { matchId = id })           -- same server again
-- teleport data is visible to and editable by the client. send ids, never rewards or currency.
-- TeleportAsync runs in a Studio Test playtest and in Team Test; JobId and PrivateServerId differ there.

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local TeleportService = game:GetService("TeleportService")

local MAX_PER_CALL = 50 -- TeleportAsync rejects larger groups
local CALL_ATTEMPTS = 4
local INIT_RETRIES = 3 -- per player, for failures after the call returned
local FLOOD_DELAY = 15

local SafeTeleport = {}

-- set by the game to show the player a message when every retry failed.
SafeTeleport.onGaveUp = function(player: Player, reason: string)
	warn(`[Teleport] gave up on {player.Name}: {reason}`)
end

local initRetries: { [Player]: number } = {}

local function teleportBatch(placeId: number, players: { Player }, options: TeleportOptions?): (TeleportAsyncResult?, string?)
	local delay = 1
	local lastError = ""
	for attempt = 1, CALL_ATTEMPTS do
		local live = {}
		for _, player in players do
			if player.Parent == Players then
				table.insert(live, player)
			end
		end
		if #live == 0 then
			return nil, "every player left"
		end
		local ok, result = pcall(function()
			return TeleportService:TeleportAsync(placeId, live, options)
		end)
		if ok then
			return result, nil
		end
		lastError = tostring(result)
		if attempt < CALL_ATTEMPTS then
			task.wait(delay * (0.75 + math.random() * 0.5))
			delay *= 2
		end
	end
	return nil, lastError
end

-- splits into groups of 50 and drops players who already left. returns false if any group failed every try.
function SafeTeleport.Teleport(placeId: number, players: { Player }, options: TeleportOptions?): boolean
	local present = {}
	for _, player in players do
		if player.Parent == Players then
			table.insert(present, player)
		end
	end
	local allOk = true
	for first = 1, #present, MAX_PER_CALL do
		local batch = table.move(present, first, math.min(first + MAX_PER_CALL - 1, #present), 1, {})
		local result, err = teleportBatch(placeId, batch, options)
		if not result then
			allOk = false
			for _, player in batch do
				SafeTeleport.onGaveUp(player, err or "teleport failed")
			end
		end
	end
	return allOk
end

function SafeTeleport.ToPlace(placeId: number, players: { Player }): boolean
	return SafeTeleport.Teleport(placeId, players, nil)
end

-- sends players to a reserved server named by reservedServerId: a GUID made by the caller, or a fresh one
-- when nil. the first teleport with a new id creates the server, and any server reusing the id reaches the
-- same one, so a match spread over several lobby servers shares the id through its match record.
-- returns the id, or nil when every try failed.
function SafeTeleport.ToReserved(
	placeId: number,
	players: { Player },
	reservedServerId: string?,
	teleportData: { [string]: any }?
): string?
	local serverId = reservedServerId or HttpService:GenerateGUID(false)
	local options: any = Instance.new("TeleportOptions") -- any: older type definitions lack ReservedServerId
	options.ReservedServerId = serverId
	if teleportData then
		options:SetTeleportData(teleportData)
	end
	if not SafeTeleport.Teleport(placeId, players, options) then
		return nil
	end
	return serverId
end

local function onInitFailed(player: Player, result: Enum.TeleportResult, message: string, placeId: number, options: TeleportOptions)
	local count = (initRetries[player] or 0) + 1
	initRetries[player] = count
	local retryable = result == Enum.TeleportResult.Flooded or result == Enum.TeleportResult.Failure
	if not retryable or count > INIT_RETRIES then
		SafeTeleport.onGaveUp(player, `{result.Name}: {message}`)
		initRetries[player] = nil
		return
	end
	-- the options passed here are rebuilt by roblox to reach the same destination, including reserved servers
	task.wait(if result == Enum.TeleportResult.Flooded then FLOOD_DELAY else 1 + count)
	SafeTeleport.Teleport(placeId, { player }, options)
end

function SafeTeleport.Start()
	TeleportService.TeleportInitFailed:Connect(onInitFailed)
	Players.PlayerRemoving:Connect(function(player)
		initRetries[player] = nil
	end)
end

return SafeTeleport
