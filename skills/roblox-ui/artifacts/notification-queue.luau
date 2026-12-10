--!strict
-- NotificationQueue (client): the one spot where notices appear. systems push, the queue decides.
--   the same Key merges into one card (count shown as "(x3)", timer refreshed) instead of stacking.
--   at most MAX_VISIBLE cards. the rest wait by priority, then age. waiting Info goes stale and is dropped.
--   Critical shows at once and pushes out the lowest-priority visible card when the spot is full.
--   while blocked (a menu or cinematic is open) only Critical shows; the rest wait.
--
-- usage:
--   NotificationQueue.Init(view)
--   MenuStack.OnBlockedChanged(NotificationQueue.SetBlocked)
--   NotificationQueue.Push({ Key = "coins", Text = "+50 Coins", Priority = "Info", Icon = coinIcon })
--   NotificationQueue.Push({ Key = "zone-danger", Text = "Deadly zone: turn back", Priority = "Critical" })
-- the view only draws: Show adds a card, Update changes its text or count, Hide removes it.

local RunService = game:GetService("RunService")

export type Priority = "Critical" | "Important" | "Info"

export type Notice = {
	Key: string, -- one meaning, one key: repeats merge into the shown card
	Text: string,
	Priority: Priority,
	Icon: string?,
	Seconds: number?, -- time on screen; defaults to reading time
}

export type View = {
	Show: (key: string, notice: Notice, count: number) -> (),
	Update: (key: string, notice: Notice, count: number) -> (),
	Hide: (key: string) -> (),
}

type Entry = { Notice: Notice, Count: number, Since: number, Ends: number }

local MAX_VISIBLE = 3
local STALE_SECONDS = 8 -- waiting Info older than this no longer matters
local STEP_SECONDS = 0.1
local RANK: { [Priority]: number } = { Critical = 3, Important = 2, Info = 1 }
local MIN_SECONDS: { [Priority]: number } = { Critical = 5, Important = 4, Info = 2.5 }

local NotificationQueue = {}

local view: View? = nil
local visible: { Entry } = {}
local waiting: { Entry } = {}
local blocked = false

local function now(): number
	return os.clock()
end

-- about 0.3 s per word, never under the priority's floor
local function secondsFor(notice: Notice): number
	if notice.Seconds then
		return notice.Seconds
	end
	local _, words = string.gsub(notice.Text, "%S+", "")
	return math.max(MIN_SECONDS[notice.Priority], words * 0.3)
end

local function find(list: { Entry }, key: string): number?
	for index, entry in list do
		if entry.Notice.Key == key then
			return index
		end
	end
	return nil
end

local function hide(index: number)
	local entry = table.remove(visible, index)
	if entry and view then
		view.Hide(entry.Notice.Key)
	end
end

local function show(entry: Entry, at: number)
	entry.Ends = at + secondsFor(entry.Notice)
	table.insert(visible, entry)
	if view then
		view.Show(entry.Notice.Key, entry.Notice, entry.Count)
	end
end

-- the visible card that gives way to a Critical one: lowest priority, then oldest
local function weakestVisible(): number?
	local weakest: number? = nil
	for index, entry in visible do
		local current = weakest and visible[weakest]
		if entry.Notice.Priority ~= "Critical" then
			if
				not current
				or RANK[entry.Notice.Priority] < RANK[current.Notice.Priority]
				or (entry.Notice.Priority == current.Notice.Priority and entry.Since < current.Since)
			then
				weakest = index
			end
		end
	end
	return weakest
end

local function pump()
	local t = now()
	for index = #visible, 1, -1 do
		if visible[index].Ends <= t then
			hide(index)
		end
	end
	for index = #waiting, 1, -1 do
		local entry = waiting[index]
		if entry.Notice.Priority == "Info" and t - entry.Since > STALE_SECONDS then
			table.remove(waiting, index)
		end
	end
	table.sort(waiting, function(a, b)
		local ra, rb = RANK[a.Notice.Priority], RANK[b.Notice.Priority]
		if ra ~= rb then
			return ra > rb
		end
		return a.Since < b.Since
	end)
	while waiting[1] do
		local nextEntry = waiting[1]
		local critical = nextEntry.Notice.Priority == "Critical"
		if blocked and not critical then
			break
		end
		if #visible >= MAX_VISIBLE then
			local weakest = if critical then weakestVisible() else nil
			if not weakest then
				break
			end
			hide(weakest)
		end
		table.remove(waiting, 1)
		show(nextEntry, t)
	end
end

-- Adds a notice, or merges it into the card or queued entry with the same Key.
function NotificationQueue.Push(notice: Notice)
	local t = now()
	local shown = find(visible, notice.Key)
	if shown then
		local entry = visible[shown]
		entry.Notice = notice
		entry.Count += 1
		entry.Ends = t + secondsFor(notice)
		if view then
			view.Update(notice.Key, notice, entry.Count)
		end
		return
	end
	local queued = find(waiting, notice.Key)
	if queued then
		local entry = waiting[queued]
		entry.Notice = notice
		entry.Count += 1
	else
		table.insert(waiting, { Notice = notice, Count = 1, Since = t, Ends = 0 })
	end
	pump()
end

-- Removes a notice now, shown or waiting (the warning no longer applies).
function NotificationQueue.Dismiss(key: string)
	local shown = find(visible, key)
	if shown then
		hide(shown)
	end
	local queued = find(waiting, key)
	if queued then
		table.remove(waiting, queued)
	end
	pump()
end

-- Blocked while a menu or cinematic is open: only Critical shows.
function NotificationQueue.SetBlocked(isBlocked: boolean)
	blocked = isBlocked
	pump()
end

-- Call once with the view that draws the cards.
function NotificationQueue.Init(drawer: View)
	view = drawer
	local elapsed = 0
	RunService.Heartbeat:Connect(function(dt)
		elapsed += dt
		if elapsed >= STEP_SECONDS then
			elapsed = 0
			pump()
		end
	end)
end

return NotificationQueue
