--!strict
-- CommandIntake (server): one RemoteEvent per system. the first argument is a numeric action, the second a payload table
-- with a CommandId that only goes up per session. every request gets a correlated reply, including refusals.
-- malformed payloads are counted per window and warned about once, not per payload (log floods are lag spikes).
-- pairs with remote-guard.luau for simpler remotes.
--
-- usage:
--   CommandIntake.Connect(remote, ResultAction, {
--       [Actions.Equip] = {
--           MinInterval = 0.1,
--           Validate = function(payload) ... return true, "" end, -- pure: types, ranges, known ids
--           Handle = function(player, payload) ... return accepted, reason, authoritativeValue end,
--       },
--   })
-- client side: send { CommandId = nextId, ... }, match the reply by CommandId, roll back on refusal.

local Players = game:GetService("Players")

export type Route = {
	MinInterval: number,
	Validate: (payload: any) -> (boolean, string),
	Handle: (player: Player, payload: any) -> (boolean, string, any?),
}

type Budget = { LastCommandId: number, LastByAction: { [number]: number }, Bad: number, BadSince: number }

local BAD_WINDOW = 10
local BAD_BUDGET = 20

local CommandIntake = {}

function CommandIntake.Connect(remote: RemoteEvent, resultAction: number, routes: { [number]: Route }): RBXScriptConnection
	local budgets: { [Player]: Budget } = {}

	local function budgetFor(player: Player): Budget
		local budget = budgets[player]
		if not budget then
			budget = { LastCommandId = 0, LastByAction = {}, Bad = 0, BadSince = 0 }
			budgets[player] = budget
		end
		return budget :: Budget
	end

	local function noteMalformed(player: Player, reason: string)
		local budget = budgetFor(player)
		local now = os.clock()
		if now - budget.BadSince > BAD_WINDOW then
			budget.BadSince = now
			budget.Bad = 0
		end
		budget.Bad += 1
		if budget.Bad == BAD_BUDGET then
			warn(string.format("[%s] %d sent %d malformed payloads in %ds, last: %s", remote.Name, player.UserId, budget.Bad, BAD_WINDOW, reason))
		end
	end

	local function reply(player: Player, commandId: number, accepted: boolean, reason: string, value: any?)
		remote:FireClient(player, resultAction, { CommandId = commandId, Accepted = accepted, Reason = reason, Value = value })
	end

	Players.PlayerRemoving:Connect(function(player)
		budgets[player] = nil
	end)

	return remote.OnServerEvent:Connect(function(player: Player, action: any, payload: any)
		local route = if type(action) == "number" then routes[action] else nil
		if not route then
			noteMalformed(player, "UnknownAction")
			return
		end
		if type(payload) ~= "table" or type(payload.CommandId) ~= "number" or payload.CommandId ~= payload.CommandId then
			noteMalformed(player, "BadCommandId")
			return
		end
		local valid, why = route.Validate(payload)
		if not valid then
			noteMalformed(player, why)
			return
		end

		local budget = budgetFor(player)
		if payload.CommandId <= budget.LastCommandId then
			reply(player, payload.CommandId, false, "Replayed")
			return
		end
		budget.LastCommandId = payload.CommandId

		local now = os.clock()
		if now - (budget.LastByAction[action] or 0) < route.MinInterval then
			reply(player, payload.CommandId, false, "RateLimited")
			return
		end
		budget.LastByAction[action] = now

		local accepted, reason, value = route.Handle(player, payload)
		reply(player, payload.CommandId, accepted, reason, value)
	end)
end

return CommandIntake
