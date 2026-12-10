--!strict
-- MessageBus (server ModuleScript): versioned cross-server messages over MessagingService.
-- messages are nudges: delivery is best effort, can repeat, arrive late or never. handlers re-read the real
-- state (data store, memory store) before acting, and must be harmless when run twice.
--   MessageBus.On("Announce", function(data, envelope) ... end)   -- subscribes on first use
--   MessageBus.Publish("Announce", { textId = "event_start" })
-- payloads over the 1 KB limit are refused here, before they cost a request.

local HttpService = game:GetService("HttpService")
local MessagingService = game:GetService("MessagingService")

local TOPIC = "bus_v1" -- one topic for all kinds keeps per-server subscription count at 1
local VERSION = 1
local MAX_BYTES = 950 -- MessagingService limit is 1 KB, leave room for its own wrapping
local SEEN_TTL = 120

export type Envelope = {
	v: number,
	id: string,
	kind: string,
	from: string, -- sender JobId
	at: number, -- os.time() when sent
	data: any,
}

type Handler = (data: any, envelope: Envelope) -> ()

local MessageBus = {}

-- when false, a server ignores messages it published itself (it already applied the change locally).
MessageBus.deliverToSelf = false

local handlers: { [string]: { Handler } } = {}
local seen: { [string]: number } = {}
local subscribed = false

local function onMessage(message: any)
	local envelope = message.Data
	if type(envelope) ~= "table" or envelope.v ~= VERSION or type(envelope.kind) ~= "string" then
		return -- old or foreign format: drop instead of guessing
	end
	if seen[envelope.id] then
		return
	end
	seen[envelope.id] = os.clock() + SEEN_TTL
	if envelope.from == game.JobId and not MessageBus.deliverToSelf then
		return
	end
	local list = handlers[envelope.kind]
	if not list then
		return
	end
	for _, handler in list do
		task.spawn(handler, envelope.data, envelope)
	end
end

local function subscribe()
	if subscribed then
		return
	end
	subscribed = true
	task.spawn(function()
		local delay = 2
		while true do
			local ok, err = pcall(function()
				MessagingService:SubscribeAsync(TOPIC, onMessage)
			end)
			if ok then
				return
			end
			warn(`[MessageBus] subscribe failed, retrying in {delay}s: {err}`)
			task.wait(delay)
			delay = math.min(delay * 2, 60)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(SEEN_TTL)
			local now = os.clock()
			for id, expires in seen do
				if expires < now then
					seen[id] = nil
				end
			end
		end
	end)
end

function MessageBus.On(kind: string, handler: Handler)
	local list = handlers[kind] or {}
	table.insert(list, handler)
	handlers[kind] = list
	subscribe()
end

-- returns false when the payload is too big or the publish failed. never retries in a tight loop.
function MessageBus.Publish(kind: string, data: any): boolean
	local envelope: Envelope = {
		v = VERSION,
		id = HttpService:GenerateGUID(false),
		kind = kind,
		from = game.JobId,
		at = os.time(),
		data = data,
	}
	local encoded = HttpService:JSONEncode(envelope)
	if #encoded > MAX_BYTES then
		warn(`[MessageBus] {kind} payload is {#encoded} bytes, over {MAX_BYTES}. send an id and let receivers read the rest.`)
		return false
	end
	local ok, err = pcall(function()
		MessagingService:PublishAsync(TOPIC, envelope)
	end)
	if not ok then
		warn(`[MessageBus] publish {kind} failed: {err}`)
	end
	return ok
end

return MessageBus
