--!strict
-- LoadingScreen (ModuleScript in ReplicatedFirst, run from a LocalScript there): the join screen.
--   the watchdog is armed before any yield, so the screen always closes within HARD_CAP seconds,
--   and a backstop destroys the gui even if the close animation errors.
--   the bar eases toward CREEP_TARGET and never fills while waiting. when truly done it jumps to full,
--   then the root closes like an iris (its UIScale to 0).
--   preload is two waves: the first screen's assets in one PreloadAsync call while the screen is up,
--   the rest after it drops.
--   "done" is latched: WhenDone runs at once for late listeners, and the local player gets a
--   ClientLoaded attribute (local only) for scripts that do not require this module.
--
-- usage (LocalScript in ReplicatedFirst):
--   local LoadingScreen = require(script.Parent.LoadingScreen)
--   local gui = script.Parent.LoadingGui -- DisplayOrder set to Theme.DisplayOrder.Loading in the template
--   LoadingScreen.Run({
--       Gui = gui, Root = gui.Root, Fill = gui.Root.Bar.Fill,
--       FirstAssets = { hudIcons, firstMenuImages, clickSound },
--       Ready = function() ClientData.WaitForFirstSnapshot() end,
--       OnDone = function() LoadedRemote:FireServer() end, -- server sets player:SetAttribute("Loaded", true)
--   })
--   -- elsewhere: LoadingScreen.WhenDone(DailyReward.MaybeShow)

local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedFirst = game:GetService("ReplicatedFirst")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

export type Options = {
	Gui: ScreenGui,
	Root: GuiObject, -- the panel that closes. make it a circle (UICorner 0.5) larger than the screen for a true iris.
	Fill: GuiObject, -- the bar fill, sized by its X Scale
	FirstAssets: { any }, -- instances or content ids the first screen needs
	LaterAssets: { any }?, -- everything else, loaded after the screen drops
	Ready: (() -> ())?, -- yields until the game's own setup is done (first data snapshot, character)
	OnDone: (() -> ())?, -- tell the server, so other players stop seeing "still loading"
}

local HARD_CAP = 15 -- seconds before the screen closes whatever is still loading
local BACKSTOP = 3 -- extra seconds before the gui is destroyed even if closing failed
local CREEP_TARGET = 0.92
local CREEP_RATE = 0.6 -- higher approaches CREEP_TARGET faster
local FILL_SECONDS = 0.25
local CLOSE_SECONDS = 0.45

local LoadingScreen = {}

local done = false
local listeners: { () -> () } = {}

local function latch()
	if done then
		return
	end
	done = true
	local player = Players.LocalPlayer
	if player then
		player:SetAttribute("ClientLoaded", true)
	end
	for _, listener in listeners do
		task.spawn(listener)
	end
	table.clear(listeners)
end

-- runs callback once the loading screen has dropped, at once if it already has
function LoadingScreen.WhenDone(callback: () -> ())
	if done then
		task.spawn(callback)
	else
		table.insert(listeners, callback)
	end
end

function LoadingScreen.IsDone(): boolean
	return done
end

function LoadingScreen.Run(options: Options)
	ReplicatedFirst:RemoveDefaultLoadingScreen()

	local gui = options.Gui
	local fill = options.Fill
	gui.ResetOnSpawn = false
	gui.ScreenInsets = Enum.ScreenInsets.None

	local closing = false
	local progress = 0

	local function setFill(value: number)
		-- keep the Y part and every Offset, only the X Scale moves
		local size = fill.Size
		fill.Size = UDim2.new(value, size.X.Offset, size.Y.Scale, size.Y.Offset)
	end

	local creep = RunService.RenderStepped:Connect(function(dt: number)
		progress += (CREEP_TARGET - progress) * (1 - math.exp(-dt * CREEP_RATE))
		setFill(progress)
	end)

	local function afterClose()
		if gui.Parent then
			gui:Destroy()
		end
		local wasDone = done
		latch()
		if not wasDone then
			if options.OnDone then
				task.spawn(options.OnDone)
			end
			local later = options.LaterAssets
			if later then
				task.spawn(function()
					pcall(ContentProvider.PreloadAsync, ContentProvider, later)
				end)
			end
		end
	end

	local function close()
		if closing then
			return
		end
		closing = true
		creep:Disconnect()
		task.spawn(function()
			pcall(function()
				if GuiService.ReducedMotionEnabled or not gui.Parent then
					return
				end
				local filled = TweenService:Create(fill, TweenInfo.new(FILL_SECONDS, Enum.EasingStyle.Quad), {
					Size = UDim2.new(1, fill.Size.X.Offset, fill.Size.Y.Scale, fill.Size.Y.Offset),
				})
				filled:Play()
				filled.Completed:Wait()

				local scale = options.Root:FindFirstChildOfClass("UIScale")
				if not scale then
					local created = Instance.new("UIScale")
					created.Parent = options.Root
					scale = created
				end
				local shrink = TweenService:Create(
					scale :: UIScale,
					TweenInfo.new(CLOSE_SECONDS, Enum.EasingStyle.Back, Enum.EasingDirection.In),
					{ Scale = 0 }
				)
				shrink:Play()
				shrink.Completed:Wait()
			end)
			afterClose()
		end)
	end

	-- armed before any yield below
	task.delay(HARD_CAP, close)
	task.delay(HARD_CAP + BACKSTOP, afterClose)

	local player = Players.LocalPlayer
	local playerGui = player:WaitForChild("PlayerGui")
	if not closing then
		gui.Parent = playerGui
	end

	task.spawn(function()
		local ok, err = pcall(function()
			if not game:IsLoaded() then
				game.Loaded:Wait()
			end
			ContentProvider:PreloadAsync(options.FirstAssets)
			if options.Ready then
				options.Ready()
			end
		end)
		if not ok then
			warn("[LoadingScreen] load step failed, closing anyway:", err)
		end
		close()
	end)
end

return LoadingScreen
