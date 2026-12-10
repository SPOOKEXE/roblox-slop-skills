--!strict
-- Prediction: optimistic ui edits (slots, toggles, settings) with request ids and a save revision.
-- the ui shows the change at once, the server confirms or refuses, and stale data can never undo a confirmed edit.
--
-- flow:
--   1. on click: id = Prediction.Predict(state, key, value, now + 3), send { CommandId = id, ... } to the server
--   2. on reply: Prediction.Confirm(state, id, key, authoritativeValue, revision). refusals carry the saved value.
--   3. on replicated data: Prediction.Reconcile(state, data.Revision)
--   4. every frame or on a timer: Prediction.Expire(state, key, id, now) for lost replies
--   5. the view always renders Prediction.Get(state, savedData, key)
-- the server bumps the revision only on real changes, so a no-op write never invalidates anything.

type Pending = { RequestId: number, Value: any?, Deadline: number }
type Confirmed = { Value: any?, Revision: number }

export type State = {
	NextId: number,
	Pending: { [string]: Pending },
	Confirmed: { [string]: Confirmed },
}

local Prediction = {}

function Prediction.New(): State
	return { NextId = 0, Pending = {}, Confirmed = {} }
end

function Prediction.Predict(state: State, key: string, value: any?, deadline: number): number
	state.NextId += 1
	state.Pending[key] = { RequestId = state.NextId, Value = value, Deadline = deadline }
	return state.NextId
end

-- returns false for a reply to an older request: the newer click wins
function Prediction.Confirm(state: State, requestId: number, key: string, value: any?, revision: number): boolean
	local pending = state.Pending[key]
	if not pending or pending.RequestId ~= requestId then
		return false
	end
	state.Pending[key] = nil
	state.Confirmed[key] = { Value = value, Revision = revision }
	return true
end

-- drops confirmed overlays once replicated data has caught up to them
function Prediction.Reconcile(state: State, savedRevision: number)
	for key, confirmed in state.Confirmed do
		if savedRevision >= confirmed.Revision then
			state.Confirmed[key] = nil
		end
	end
end

function Prediction.Expire(state: State, key: string, requestId: number, now: number): boolean
	local pending = state.Pending[key]
	if not pending or pending.RequestId ~= requestId or now < pending.Deadline then
		return false
	end
	state.Pending[key] = nil
	return true
end

function Prediction.Get(state: State, saved: { [string]: any }, key: string): any?
	local overlay: (Pending | Confirmed)? = state.Pending[key] or state.Confirmed[key]
	if overlay then
		return overlay.Value
	end
	return saved[key]
end

-- clears overlays (e.g. on a full resync). ids keep rising, so replies to old requests stay ignored.
function Prediction.Reset(state: State)
	table.clear(state.Pending)
	table.clear(state.Confirmed)
end

return Prediction
