--!strict
-- WheelSpin (client): shows a wheel landing on a result the server already chose and stored.
--   three beats: wind back, throw several turns stopping just short, settle onto the result.
--   the result is announced exactly once: when the wheel stops, or when Finish is called early
--   (a skip tap or the ui closing). a new spin on the same wheel finishes the old one first.
--   icons are placed with WedgeAngle, the same function that picks the stop angle, so the pointer
--   always lands on the icon shown.
--
-- usage:
--   for index, prize in prizes do WheelSpin.PlaceIcon(icons[index], index, #prizes, 0.36) end
--   local result = SpinRemote:InvokeServer() -- server picks, grants and saves before anything moves
--   local spin = WheelSpin.Spin({ Wheel = disc, Count = #prizes, Result = result, OnResult = showPrize })
--   skipButton.Activated:Connect(spin.Finish)
--   closeButton.Activated:Connect(spin.Finish) -- closing early still announces the prize
-- the pointer sits at the top of the wheel. OnResult plays the prize flourish (lift to centre, ring, hold).

local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

export type Options = {
	Wheel: GuiObject, -- the disc that rotates. icons are its descendants.
	Count: number, -- number of equal wedges
	Result: number, -- wedge index from the server, 1 to Count
	OnResult: (index: number) -> (),
}

type Beat = {
	Rotation: number,
	Info: TweenInfo,
}

export type Handle = {
	Finish: () -> (),
	IsDone: () -> boolean,
}

local WIND_BACK_DEGREES = 14
local WIND_BACK_SECONDS = 0.28
local TURNS = 7
local THROW_SECONDS = 4.2
local STOP_SHORT_DEGREES = 2.5
local SETTLE_SECONDS = 0.45

local WheelSpin = {}

local active: { [GuiObject]: Handle } = {}

-- clockwise degrees from the top to the centre of a wedge. wedge 1 starts at the top.
function WheelSpin.WedgeAngle(index: number, count: number): number
	return (index - 0.5) * 360 / count
end

-- places an icon on its wedge. radius is a fraction of the wheel's size (0.5 is the rim).
function WheelSpin.PlaceIcon(icon: GuiObject, index: number, count: number, radius: number)
	local angle = math.rad(WheelSpin.WedgeAngle(index, count))
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5 + radius * math.sin(angle), 0.5 - radius * math.cos(angle))
end

function WheelSpin.Spin(options: Options): Handle
	local wheel = options.Wheel
	local previous = active[wheel]
	if previous then
		previous.Finish()
	end

	-- normalise so Rotation never grows without bound across spins
	local start = wheel.Rotation % 360
	wheel.Rotation = start
	-- GuiObject.Rotation turns clockwise, so the wedge reaches the top pointer at -angle
	local landing = (-WheelSpin.WedgeAngle(options.Result, options.Count)) % 360
	local target = TURNS * 360 + landing

	local announced = false
	local tween: Tween? = nil

	local handle = {} :: Handle

	local function announce()
		if announced then
			return
		end
		announced = true
		if active[wheel] == handle then
			active[wheel] = nil
		end
		options.OnResult(options.Result)
	end

	function handle.Finish()
		if announced then
			return
		end
		local running = tween
		if running then
			running:Cancel()
		end
		wheel.Rotation = target
		announce()
	end

	function handle.IsDone(): boolean
		return announced
	end

	active[wheel] = handle

	if GuiService.ReducedMotionEnabled then
		handle.Finish()
		return handle
	end

	local beats: { Beat } = {
		{
			Rotation = start - WIND_BACK_DEGREES,
			Info = TweenInfo.new(WIND_BACK_SECONDS, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		},
		{
			Rotation = target - STOP_SHORT_DEGREES,
			Info = TweenInfo.new(THROW_SECONDS, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		},
		{
			Rotation = target,
			Info = TweenInfo.new(SETTLE_SECONDS, Enum.EasingStyle.Sine, Enum.EasingDirection.Out),
		},
	}

	task.spawn(function()
		for _, beat in beats do
			-- Finish (skip, close or a newer spin) ends the sequence at the next beat
			if announced or not wheel.Parent then
				break
			end
			local step = TweenService:Create(wheel, beat.Info, { Rotation = beat.Rotation })
			tween = step
			step:Play()
			step.Completed:Wait()
		end
		handle.Finish()
	end)

	return handle
end

return WheelSpin
