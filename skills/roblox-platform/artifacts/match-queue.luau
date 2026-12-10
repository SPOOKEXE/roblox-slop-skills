--!strict
--!nolint DeprecatedApi
-- MatchQueue (lobby server ModuleScript): cross-server queue that fills reserved match servers.
-- flow: Join adds a ticket to a MemoryStore queue. every lobby server runs the matcher; ReadAsync hides the
-- tickets it took (invisibility timeout) so two servers never fill a match with the same tickets.
-- the matcher reserves a server and writes one assignment per user to a hash map. each player's own server
-- picks up the assignment (on a MessageBus nudge, or by polling) and teleports its player. the hash map is
-- the truth, the message only says "look now".
--   MatchQueue.Start()
--   MatchQueue.Join(player)  -- from a validated remote
--   MatchQueue.Leave(player)
-- the match place reads TeleportData.matchId and re-checks everything server side. tickets of players who
-- left can still be matched, so the match server handles missing players (start short or backfill).
-- ReserveServerAsync is the only way to get an access code before anyone teleports; some type definitions
-- flag it in favour of TeleportAsync + ShouldReserveServer, which only works when the group shares one server.

local HttpService = game:GetService("HttpService")
local MemoryStoreService = game:GetService("MemoryStoreService")
local Players = game:GetService("Players")

local MessageBus = require((script.Parent :: Instance):WaitForChild("MessageBus"))
local SafeTeleport = require((script.Parent :: Instance):WaitForChild("SafeTeleport"))

local MATCH_PLACE_ID = 0 -- replace with the match place id
local MATCH_SIZE = 4
local TICKET_TTL = 120 -- seconds; a ticket nobody matched expires on its own
local ASSIGNMENT_TTL = 60
local INVISIBLE_FOR = 30 -- reserve + write assignments must finish inside this, or tickets reappear
local MATCH_EVERY = 2
local POLL_EVERY = 5

type Ticket = { u: number, t: string, at: number }
type Assignment = { m: string, c: string, t: string }

local queue = MemoryStoreService:GetQueue("mm_default_v1", INVISIBLE_FOR)
local assignments = MemoryStoreService:GetHashMap("mm_assign_v1")

local pending: { [Player]: string } = {} -- player -> ticket id, only for players on this server

local MatchQueue = {}

function MatchQueue.Join(player: Player): boolean
	if pending[player] then
		return true
	end
	local ticket: Ticket = { u = player.UserId, t = HttpService:GenerateGUID(false), at = os.time() }
	local ok, err = pcall(function()
		queue:AddAsync(ticket, TICKET_TTL)
	end)
	if not ok then
		warn(`[MatchQueue] join failed for {player.Name}: {err}`)
		return false
	end
	pending[player] = ticket.t
	return true
end

-- local cancel only: the ticket stays in the queue until it expires, and an assignment for it is ignored.
function MatchQueue.Leave(player: Player)
	pending[player] = nil
end

local function claimAssignment(player: Player)
	local ticketId = pending[player]
	if not ticketId then
		return
	end
	local ok, assignment = pcall(function()
		return assignments:GetAsync(`u{player.UserId}`)
	end)
	if not ok or type(assignment) ~= "table" or assignment.t ~= ticketId then
		return -- nothing yet, or an assignment for an older ticket
	end
	pending[player] = nil
	pcall(function()
		assignments:RemoveAsync(`u{player.UserId}`)
	end)
	local options: any = Instance.new("TeleportOptions")
	options.ReservedServerAccessCode = assignment.c
	options:SetTeleportData({ matchId = assignment.m })
	SafeTeleport.Teleport(MATCH_PLACE_ID, { player }, options)
end

local function runMatcherOnce()
	local ok, items, readId = pcall(function()
		return queue:ReadAsync(MATCH_SIZE, true, 0) -- all or nothing: only take a full match
	end)
	if not ok or type(items) ~= "table" or #items < MATCH_SIZE then
		return
	end

	local matchId = HttpService:GenerateGUID(false)
	local reserved, accessCode = pcall(function()
		return game:GetService("TeleportService"):ReserveServerAsync(MATCH_PLACE_ID)
	end)
	if not reserved or type(accessCode) ~= "string" then
		return -- do not remove: tickets become visible again after INVISIBLE_FOR
	end

	local userIds = {}
	for _, ticket: Ticket in items do
		local assignment: Assignment = { m = matchId, c = accessCode, t = ticket.t }
		pcall(function()
			assignments:SetAsync(`u{ticket.u}`, assignment, ASSIGNMENT_TTL)
		end)
		table.insert(userIds, ticket.u)
	end
	pcall(function()
		queue:RemoveAsync(readId)
	end)
	MessageBus.Publish("MatchReady", { u = userIds })
	for _, userId in userIds do
		local player = Players:GetPlayerByUserId(userId)
		if player then
			task.spawn(claimAssignment, player) -- the bus skips this server's own messages
		end
	end
end

function MatchQueue.Start()
	Players.PlayerRemoving:Connect(function(player)
		pending[player] = nil
	end)

	MessageBus.On("MatchReady", function(data)
		local userIds: { number } = if type(data) == "table" and type(data.u) == "table" then data.u else {}
		for _, userId in userIds do
			local player = Players:GetPlayerByUserId(userId)
			if player then
				task.spawn(claimAssignment, player)
			end
		end
	end)

	task.spawn(function()
		while true do
			runMatcherOnce()
			task.wait(MATCH_EVERY)
		end
	end)

	-- fallback for lost messages
	task.spawn(function()
		while true do
			task.wait(POLL_EVERY)
			for player in pending do
				task.spawn(claimAssignment, player)
			end
		end
	end)
end

return MatchQueue
