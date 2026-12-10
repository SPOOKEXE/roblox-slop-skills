--!strict
-- AbilityTimeline (client ModuleScript): runs an ability's vfx, sound and camera cues on animation markers.
-- each cue has a fallback time, so a missing marker never stalls the effect. a cue fires once, whichever comes first.
-- the track stopping before every cue fired counts as a cancel: pending cues drop, cancel handlers run, cleanup runs.
--
-- usage:
--   local timeline = AbilityTimeline.new(slamTrack)
--   timeline.At("Windup", 0.1, function() charge = VfxPlayer.Play("IceCharge", hand.WorldCFrame, { Follow = handPart }) end)
--   timeline.At("Hit", 0.65, function() VfxPlayer.Play("IceSlam", CFrame.new(hitPosition)); SoundPlayer.Play("Slam") end)
--   timeline.OnCancel(function() if charge then charge.Stop() end end)
--   timeline.Cleanup(function() ... end) -- runs on finish and on cancel
--   timeline.Play() -- plays the track too; markers are connected before it starts

local FALLBACK_GRACE = 0.15 -- the marker normally wins; the fallback is a safety net, not the timing

export type Timeline = {
	At: (marker: string, fallbackTime: number, run: () -> ()) -> (),
	OnCancel: (run: () -> ()) -> (),
	Cleanup: (run: () -> ()) -> (),
	Play: (fadeTime: number?) -> (),
	Cancel: () -> (),
}

type Cue = {
	Marker: string,
	FallbackTime: number,
	Run: () -> (),
	Fired: boolean,
}

local AbilityTimeline = {}

-- track may be nil for effects with no animation; then every cue runs on its fallback time
function AbilityTimeline.new(track: AnimationTrack?): Timeline
	local cues: { Cue } = {}
	local cancelHandlers: { () -> () } = {}
	local cleanupHandlers: { () -> () } = {}
	local connections: { RBXScriptConnection } = {}
	local threads: { thread } = {}
	local ended = false

	local function runAll(handlers: { () -> () })
		for _, handler in handlers do
			-- one failing cue must not leave the rest of the effect alive
			local ok, err = pcall(function()
				handler()
			end)
			if not ok then
				warn("AbilityTimeline handler failed:", err)
			end
		end
	end

	local function stop(cancelled: boolean)
		if ended then
			return
		end
		ended = true
		for _, connection in connections do
			connection:Disconnect()
		end
		for _, thread in threads do
			if coroutine.status(thread) ~= "dead" then
				task.cancel(thread)
			end
		end
		if cancelled then
			runAll(cancelHandlers)
		end
		runAll(cleanupHandlers)
	end

	local function allFired(): boolean
		for _, cue in cues do
			if not cue.Fired then
				return false
			end
		end
		return true
	end

	local function fire(cue: Cue, fromFallback: boolean)
		if cue.Fired or ended then
			return
		end
		cue.Fired = true
		if fromFallback and track then
			warn(`AbilityTimeline: marker "{cue.Marker}" missing on {track.Animation and track.Animation.AnimationId}, used fallback`)
		end
		runAll({ cue.Run })
		if not track and allFired() then
			stop(false)
		end
	end

	local timeline = {}

	function timeline.At(marker: string, fallbackTime: number, run: () -> ())
		table.insert(cues, { Marker = marker, FallbackTime = fallbackTime, Run = run, Fired = false })
	end

	function timeline.OnCancel(run: () -> ())
		table.insert(cancelHandlers, run)
	end

	function timeline.Cleanup(run: () -> ())
		table.insert(cleanupHandlers, run)
	end

	function timeline.Play(fadeTime: number?)
		-- fallbacks follow the track speed, so attack-speed buffs keep the cues in sync
		local speed = if track then math.max(track.Speed, 0.01) else 1
		for _, cue in cues do
			if track then
				table.insert(connections, track:GetMarkerReachedSignal(cue.Marker):Connect(function()
					fire(cue, false)
				end))
			end
			local delay = if track then cue.FallbackTime / speed + FALLBACK_GRACE else cue.FallbackTime
			table.insert(threads, task.delay(delay, fire, cue, track ~= nil))
		end
		if track then
			table.insert(connections, track.Stopped:Connect(function()
				stop(not allFired())
			end))
			track:Play(fadeTime)
		elseif #cues == 0 then
			stop(false)
		end
	end

	function timeline.Cancel()
		if track and track.IsPlaying then
			track:Stop(0.1)
		end
		stop(true)
	end

	return timeline
end

return AbilityTimeline
