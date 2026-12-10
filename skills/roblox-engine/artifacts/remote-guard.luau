--!strict
-- RemoteGuard: wraps a RemoteEvent's OnServerEvent with a per-player rate limit and an argument check.
-- the handler only runs for requests that pass both. rejections are logged with the reason.
--
-- usage:
--   RemoteGuard.Connect(remotes.Interact, {
--       RateLimit = { Count = 5, Window = 1 }, -- at most 5 calls per second per player
--       Validate = function(player, door)
--           if typeof(door) ~= "Instance" or not door:IsA("Model") then return false, "BadDoor" end
--           return true
--       end,
--   }, function(player, door)
--       Doors.PlayerAttemptInteraction(player, door)
--   end)

local Players = game:GetService("Players")

export type Options = {
	RateLimit: { Count: number, Window: number },
	Validate: (player: Player, ...any) -> (boolean, string?),
}

local RemoteGuard = {}

-- true for real numbers only (rejects nan, inf, strings, booleans)
function RemoteGuard.IsFiniteNumber(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

function RemoteGuard.Connect(remote: RemoteEvent, options: Options, handler: (Player, ...any) -> ()): RBXScriptConnection
	local history: { [Player]: { number } } = {}

	Players.PlayerRemoving:Connect(function(player)
		history[player] = nil
	end)

	return remote.OnServerEvent:Connect(function(player: Player, ...: any)
		local now = os.clock()
		local recent: { number } = {}
		local previous = history[player]
		if previous then
			for _, time in previous do
				if now - time < options.RateLimit.Window then
					table.insert(recent, time)
				end
			end
		end
		if #recent >= options.RateLimit.Count then
			history[player] = recent
			return
		end
		table.insert(recent, now)
		history[player] = recent

		local ok, reason = options.Validate(player, ...)
		if not ok then
			warn(string.format("[RemoteGuard] %s rejected for %s: %s", remote.Name, player.Name, reason or "Invalid"))
			return
		end

		handler(player, ...)
	end)
end

return RemoteGuard
