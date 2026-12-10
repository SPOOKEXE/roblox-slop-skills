--!strict
-- SafeTeleport (server ModuleScript): TeleportAsync with retries for both failure kinds:
-- the call throwing (pcall + backoff), and the call succeeding but the hop failing later (TeleportInitFailed).
--   SafeTeleport.Start()                                  -- once, connects TeleportInitFailed
--   SafeTeleport.ToPlace(placeId, players)                -- public server
--   local code = SafeTeleport.ToNewReserved(placeId, players, { matchId = id })
-- teleport data is visible to and editable by the client. send ids, never rewards or currency.
-- teleports do not run in studio playtests; test in a published place.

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

-- reserves a new server for a group that is all on this server (max 50) and sends them there.
-- returns the access code so the caller can store it (memory store, match record) for late joiners.
-- for groups spread over several servers, reserve first with ReserveServerAsync and share the code instead.
function SafeTeleport.ToNewReserved(placeId: number, players: { Player }, teleportData: { [string]: any }?): string?
	assert(#players <= MAX_PER_CALL, "one reserved server takes at most 50 players per call")
	local options: any = Instance.new("TeleportOptions")
	options.ShouldReserveServer = true
	if teleportData then
		options:SetTeleportData(teleportData)
	end
	local result, err = teleportBatch(placeId, players, options)
	if not result then
		for _, player in players do
			SafeTeleport.onGaveUp(player, err or "teleport failed")
		end
		return nil
	end
	return result.ReservedServerAccessCode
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
