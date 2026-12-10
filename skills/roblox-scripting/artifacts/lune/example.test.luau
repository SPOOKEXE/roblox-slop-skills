--!strict
-- example Lune test for a pure module with timers. run from the repo root: lune run lune/tests/timed-state.test.luau
-- point the paths at where the harness and module live in your project.

local Harness = require("./harness")
local TimedState = Harness.Load("src/shared/TimedState.luau")
local States = TimedState.States

local function fakeModel()
	local attributes = {}
	return {
		SetAttribute = function(_, name, value)
			attributes[name] = value
		end,
		GetAttribute = function(_, name)
			return attributes[name]
		end,
	}
end

Harness.Test("state expires back to idle", function()
	local model = fakeModel()
	TimedState.Set(model, States.Hitstun, 0.5)
	Harness.Equal(TimedState.Get(model), States.Hitstun)
	Harness.Advance(0.6)
	Harness.Equal(TimedState.Get(model), States.Idle)
	Harness.Equal(model:GetAttribute("State"), States.Idle)
end)

Harness.Test("an old timer cannot end a newer state", function()
	local model = fakeModel()
	TimedState.Set(model, States.Hitstun, 0.5)
	Harness.Advance(0.3)
	TimedState.Set(model, States.Staggered, 1)
	Harness.Advance(0.3) -- the hitstun timer fires here and must do nothing
	Harness.Equal(TimedState.Get(model), States.Staggered)
end)

Harness.Test("lower priority cannot replace higher", function()
	local model = fakeModel()
	TimedState.Apply(model, States.Staggered, 1)
	Harness.Equal(TimedState.Apply(model, States.Hitstun, 1), false)
	Harness.Equal(TimedState.Get(model), States.Staggered)
end)

Harness.Test("knockdown is not refreshed", function()
	local model = fakeModel()
	TimedState.Apply(model, States.Knockdown, 1)
	Harness.Equal(TimedState.Apply(model, States.Knockdown, 1), false)
end)

Harness.Finish()
