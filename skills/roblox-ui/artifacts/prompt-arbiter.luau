--!strict
-- PromptArbiter (client): the one owner of the instruction banner and the guide pointer or beam.
--   prompts never draw the banner. each one claims it while it wants to show, and the arbiter picks
--   the highest priority claim from one list. a different prompt waits out a quiet gap first.
--   claims expire unless renewed, so a controller that errors stops holding the banner.
--   a prompt blocked by a higher one is not queued: if it stops claiming (the player did the thing), it never shows.
--   while blocked (a menu or cinematic is open) the banner hides, and returns with its entrance pop after.
--
-- usage:
--   PromptArbiter.Init({ "Tutorial", "FirstUpgrade", "CanAfford", "DailyReward" }, view)
--   MenuStack.OnBlockedChanged(PromptArbiter.SetBlocked)
--   -- in each prompt controller, on its own events and at least every RENEW_SECONDS while it still wants to show:
--   PromptArbiter.Claim("CanAfford", { Text = "You can afford the Rocket Boots!", GuiTarget = shopButton })
--   PromptArbiter.Release("CanAfford") -- when the player did it or it no longer applies
-- the view draws the banner in the Theme.Instruct look: a world beam for WorldTarget, a pointer and cut-out
-- ring for GuiTarget. it only draws, it never decides.

export type Spec = {
	Text: string,
	WorldTarget: BasePart?, -- beam target in the world (counter, door, pad)
	GuiTarget: GuiObject?, -- pointer and ring target on screen (a button)
	MaxSeconds: number?, -- discovery nudges: total time shown before the prompt retires for the session
	OnRetired: ((id: string) -> ())?, -- save "seen" here so the nudge never fires again
}

export type View = {
	Show: (id: string, spec: Spec, pop: boolean) -> (), -- pop: play the entrance animation
	Hide: () -> (),
}

type Claim = {
	Spec: Spec,
	Expires: number,
}

local CLAIM_SECONDS = 3 -- a claim not renewed within this is dropped
local QUIET_GAP = 3 -- seconds of empty banner before a different prompt takes over

local PromptArbiter = {}

local priority: { [string]: number } = {}
local view: View? = nil
local claims: { [string]: Claim } = {}
local retired: { [string]: boolean } = {}
local shownSeconds: { [string]: number } = {}

local blocked = false
local current: string? = nil -- the prompt on the banner, or the one hidden by a block
local visible = false
local visibleSince = 0
local lastShown: string? = nil
local lastHiddenAt = -math.huge
local pending: thread? = nil

local evaluate: () -> ()

local function schedule(delay: number)
	if pending and pending ~= coroutine.running() then
		task.cancel(pending)
	end
	pending = task.delay(math.max(delay, 0.05), function()
		pending = nil
		evaluate()
	end)
end

-- adds the time the current prompt has been on screen to its total
local function bankShownTime(now: number)
	if visible and current then
		shownSeconds[current] = (shownSeconds[current] or 0) + (now - visibleSince)
		visibleSince = now
	end
end

local function hide(now: number)
	bankShownTime(now)
	if visible and view then
		view.Hide()
		lastHiddenAt = now
	end
	visible = false
end

local function show(id: string, spec: Spec, pop: boolean, now: number)
	if view then
		view.Show(id, spec, pop)
	end
	if not visible then
		visibleSince = now
	end
	visible = true
	current = id
	lastShown = id
end

local function best(): string?
	local winner: string? = nil
	for id in claims do
		if not retired[id] and (winner == nil or priority[id] < priority[winner]) then
			winner = id
		end
	end
	return winner
end

local function retire(id: string)
	local claim = claims[id]
	retired[id] = true
	claims[id] = nil
	if claim and claim.Spec.OnRetired then
		task.spawn(claim.Spec.OnRetired, id)
	end
end

function evaluate()
	local now = os.clock()
	bankShownTime(now)

	local nextCheck = math.huge
	for id, claim in claims do
		if claim.Expires <= now then
			claims[id] = nil
		else
			nextCheck = math.min(nextCheck, claim.Expires - now)
		end
	end

	-- a bounded prompt that used up its time gives the banner back
	if current and claims[current] then
		local maxSeconds = claims[current].Spec.MaxSeconds
		if maxSeconds and (shownSeconds[current] or 0) >= maxSeconds then
			retire(current)
		end
	end

	local winner = best()

	if blocked then
		hide(now)
		current = winner
	elseif winner == nil then
		hide(now)
		current = nil
	elseif winner == current and visible then
		-- same prompt still winning: refresh text and targets without a new pop
		show(winner, claims[winner].Spec, false, now)
	else
		if visible then
			hide(now)
		end
		current = nil
		local gapLeft = lastHiddenAt + QUIET_GAP - now
		if winner ~= lastShown and gapLeft > 0 then
			nextCheck = math.min(nextCheck, gapLeft)
		else
			show(winner, claims[winner].Spec, true, now)
		end
	end

	if visible and current and claims[current] then
		local maxSeconds = claims[current].Spec.MaxSeconds
		if maxSeconds then
			nextCheck = math.min(nextCheck, maxSeconds - (shownSeconds[current] or 0))
		end
	end

	if nextCheck < math.huge then
		schedule(nextCheck)
	end
end

-- order: highest priority first. every prompt id must be in the list.
function PromptArbiter.Init(order: { string }, bannerView: View)
	for index, id in order do
		priority[id] = index
	end
	view = bannerView
end

-- call again to renew. a claim that is not renewed within CLAIM_SECONDS is dropped.
function PromptArbiter.Claim(id: string, spec: Spec)
	assert(priority[id], `prompt {id} is not in the priority list`)
	if retired[id] then
		return
	end
	claims[id] = { Spec = spec, Expires = os.clock() + CLAIM_SECONDS }
	evaluate()
end

function PromptArbiter.Release(id: string)
	if claims[id] then
		claims[id] = nil
		evaluate()
	end
end

-- true while a menu, cinematic or loading screen is up
function PromptArbiter.SetBlocked(isBlocked: boolean)
	if blocked == isBlocked then
		return
	end
	blocked = isBlocked
	evaluate()
end

PromptArbiter.RENEW_SECONDS = CLAIM_SECONDS / 2

return PromptArbiter
