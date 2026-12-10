--!strict
-- TimedState (server ModuleScript): one combat state per character, with priority, an expiry in server time,
-- and revision-guarded timers so an old timer can never end a newer state.
-- the state and its end time are written as attributes, so clients show remaining time with no extra traffic:
--   remaining = model:GetAttribute("StateUntil") - workspace:GetServerTimeNow()

local States = {
	Idle = 0,
	Attacking = 1,
	Dodging = 2,
	Hitstun = 3,
	Staggered = 4,
	Knockdown = 5,
	Dead = 6,
}

local PRIORITY: { [number]: number } = {
	[States.Idle] = 0,
	[States.Attacking] = 10,
	[States.Dodging] = 20,
	[States.Hitstun] = 30,
	[States.Staggered] = 40,
	[States.Knockdown] = 60,
	[States.Dead] = 100,
}

type Row = { State: number, Until: number, Revision: number }

local rows: { [Model]: Row } = setmetatable({}, { __mode = "k" }) :: any

local TimedState = {}
TimedState.States = States

local function now(): number
	return workspace:GetServerTimeNow()
end

function TimedState.Get(model: Model): number
	local row = rows[model]
	if row and row.Until > now() then
		return row.State
	end
	return States.Idle
end

-- sets the state unconditionally. duration nil = until replaced.
function TimedState.Set(model: Model, state: number, duration: number?)
	local row = rows[model]
	if not row then
		row = { State = States.Idle, Until = 0, Revision = 0 }
		rows[model] = row
	end
	local current = row :: Row
	current.State = state
	current.Until = if duration then now() + duration else math.huge
	current.Revision += 1

	model:SetAttribute("State", state)
	model:SetAttribute("StateUntil", if duration then current.Until else nil)

	if duration and state ~= States.Idle then
		local revision = current.Revision
		task.delay(duration, function()
			if rows[model] == current and current.Revision == revision then
				TimedState.Set(model, States.Idle)
			end
		end)
	end
end

-- crowd control: only replaces equal or lower priority. knockdown is never refreshed, only outranked.
function TimedState.Apply(model: Model, state: number, duration: number): boolean
	local current = TimedState.Get(model)
	if PRIORITY[state] < PRIORITY[current] then
		return false
	end
	if state == current and state == States.Knockdown then
		return false
	end
	TimedState.Set(model, state, duration)
	return true
end

return TimedState
