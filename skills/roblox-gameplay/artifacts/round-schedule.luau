--!strict
-- RoundSchedule (shared ModuleScript): the phase and round index of a repeating timed event, computed from the
-- shared clock. pure, so it unit-tests without a place. the server never sends a deadline: every server and every
-- client calls At with workspace:GetServerTimeNow() and gets the same answer, so late joiners never see a stale
-- timer and two servers agree on which round is live.
--
-- one cycle = Active seconds of play, then Cycle - Active seconds of frozen podium. the level for the next round is
-- built during the podium (BuildRound already points at it), behind a wall or countdown, so players never see a swap.
--
-- usage:
--   local CONFIG: RoundSchedule.Config = { Cycle = 125, Active = 120, Epoch = 0 }
--   assert(#RoundSchedule.Validate(CONFIG) == 0)                -- in a test
--   local state = RoundSchedule.At(CONFIG, workspace:GetServerTimeNow())
--   if state.Phase == "Active" then ... end                   -- accept scores keyed by state.Round only
--   timerLabel.Text = string.format("%d", math.ceil(state.SecondsLeft))
--   local rng = Random.new(RoundSchedule.Seed(state.BuildRound, COURSE_SALT)) -- same course on every machine

export type Config = {
	Cycle: number, -- seconds from one round start to the next (active + podium)
	Active: number, -- seconds of play at the start of each cycle
	Epoch: number?, -- clock offset in seconds, so two events on the same cycle length do not line up
}

export type Phase = "Active" | "Podium"

export type State = {
	Phase: Phase,
	Round: number, -- round index, the same on every machine. key scores and payouts by it
	SecondsLeft: number, -- until this phase ends
	PhaseEndsAt: number, -- clock time this phase ends, for attributes or tweens
	RoundStartedAt: number,
	BuildRound: number, -- the round whose level should exist now: Round while active, Round + 1 during the podium
}

local RoundSchedule = {}

-- problems with a config, empty when it is usable
function RoundSchedule.Validate(config: Config): { string }
	local problems = {}
	if not (config.Cycle > 0 and config.Cycle < math.huge) then
		table.insert(problems, "Cycle must be a positive finite number")
	end
	if not (config.Active > 0 and config.Active <= config.Cycle) then
		table.insert(problems, "Active must be above 0 and at most Cycle")
	end
	local epoch = config.Epoch or 0
	if epoch ~= epoch or math.abs(epoch) == math.huge then
		table.insert(problems, "Epoch must be finite")
	end
	return problems
end

-- the schedule at clock time `now` (seconds, from workspace:GetServerTimeNow())
function RoundSchedule.At(config: Config, now: number): State
	local t = now - (config.Epoch or 0)
	local round = math.floor(t / config.Cycle)
	local roundStart = round * config.Cycle
	local into = t - roundStart
	local epoch = config.Epoch or 0
	if into < config.Active then
		return {
			Phase = "Active",
			Round = round,
			SecondsLeft = config.Active - into,
			PhaseEndsAt = epoch + roundStart + config.Active,
			RoundStartedAt = epoch + roundStart,
			BuildRound = round,
		}
	end
	return {
		Phase = "Podium",
		Round = round,
		SecondsLeft = config.Cycle - into,
		PhaseEndsAt = epoch + roundStart + config.Cycle,
		RoundStartedAt = epoch + roundStart,
		BuildRound = round + 1,
	}
end

local MODULUS = 2147483647 -- 2^31 - 1, so every product below stays exact in a double

-- a deterministic seed for Random.new from a round index and an optional salt (one salt per thing seeded:
-- course, weather, bot names). two Lehmer steps, so neighbouring rounds get unrelated seeds.
function RoundSchedule.Seed(round: number, salt: number?): number
	local x = (round + (salt or 0) * 7919) % MODULUS
	if x == 0 then
		x = 1
	end
	x = (x * 48271) % MODULUS
	x = (x * 48271) % MODULUS
	return x
end

return RoundSchedule
