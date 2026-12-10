--!strict
-- Responsive (client): one place for screen scale, display size, input type, orientation and the player's
-- background transparency setting. screens read Responsive.Get() to pick a layout and rebuild on OnChanged.
--
-- usage:
--   Responsive.Init()
--   Responsive.Register(rootUIScale, Vector2.new(1920, 1080)) -- the screen's design reference frame
--   Responsive.Register(phoneRootUIScale, Vector2.new(844, 390))
--   local stop = Responsive.OnChanged(function(context) if context.Layout == "Phone" then ... end end)
--   Responsive.SetUserScale(1.1) -- from the in-game hud scale setting
-- tag panels "PreferredTransparency" so their authored BackgroundTransparency follows the player's setting.
-- do not tween BackgroundTransparency on tagged panels: fade them with a CanvasGroup or their content instead.

local CollectionService = game:GetService("CollectionService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

export type Layout = "Phone" | "Desktop" | "TV"

export type Context = {
	Viewport: Vector2,
	DisplaySize: Enum.DisplaySize,
	Input: Enum.PreferredInput,
	Layout: Layout,
	Portrait: boolean,
}

local Config = {
	MinScale = 0.5,
	MaxScale = 2,
	LargeDisplayBoost = 1.3, -- TV players sit 2.5 to 3 m away
	UserScaleRange = NumberRange.new(0.8, 1.2),
	TransparencyTag = "PreferredTransparency",
}

local Responsive = {}
Responsive.Config = Config

local registered: { [UIScale]: Vector2 } = {}
local listeners: { [number]: (Context) -> () } = {}
local nextListenerId = 0
local userScale = 1
local cameraConnection: RBXScriptConnection? = nil
local started = false

local function viewportSize(): Vector2
	local camera = workspace.CurrentCamera
	return if camera then camera.ViewportSize else Vector2.new(1920, 1080)
end

local function layoutFor(displaySize: Enum.DisplaySize): Layout
	if displaySize == Enum.DisplaySize.Small then
		return "Phone"
	elseif displaySize == Enum.DisplaySize.Large then
		return "TV"
	end
	return "Desktop"
end

function Responsive.Get(): Context
	local viewport = viewportSize()
	local displaySize = GuiService.ViewportDisplaySize
	return {
		Viewport = viewport,
		DisplaySize = displaySize,
		Input = UserInputService.PreferredInput,
		Layout = layoutFor(displaySize),
		Portrait = viewport.Y > viewport.X,
	}
end

local function scaleFor(reference: Vector2, context: Context): number
	local fit = math.min(context.Viewport.X / reference.X, context.Viewport.Y / reference.Y)
	local boost = if context.DisplaySize == Enum.DisplaySize.Large then Config.LargeDisplayBoost else 1
	return math.clamp(fit * boost * userScale, Config.MinScale, Config.MaxScale)
end

local function applyScales(context: Context)
	for uiScale, reference in registered do
		if uiScale.Parent then
			uiScale.Scale = scaleFor(reference, context)
		else
			registered[uiScale] = nil
		end
	end
end

local function refresh()
	local context = Responsive.Get()
	applyScales(context)
	for _, listener in listeners do
		task.spawn(listener, context)
	end
end

-- keeps a root UIScale fitted to the viewport. reference is the frame the screen was designed at.
function Responsive.Register(uiScale: UIScale, reference: Vector2)
	registered[uiScale] = reference
	uiScale.Scale = scaleFor(reference, Responsive.Get())
end

function Responsive.Unregister(uiScale: UIScale)
	registered[uiScale] = nil
end

-- returns a function that stops listening
function Responsive.OnChanged(listener: (Context) -> ()): () -> ()
	nextListenerId += 1
	local id = nextListenerId
	listeners[id] = listener
	return function()
		listeners[id] = nil
	end
end

function Responsive.SetUserScale(value: number)
	userScale = math.clamp(value, Config.UserScaleRange.Min, Config.UserScaleRange.Max)
	applyScales(Responsive.Get())
end

local function applyTransparency(object: Instance)
	if not object:IsA("GuiObject") then
		return
	end
	local authored = object:GetAttribute("AuthoredTransparency")
	if typeof(authored) ~= "number" then
		authored = object.BackgroundTransparency
		object:SetAttribute("AuthoredTransparency", authored)
	end
	object.BackgroundTransparency = (authored :: number) * GuiService.PreferredTransparency
end

local function applyAllTransparency()
	for _, object in CollectionService:GetTagged(Config.TransparencyTag) do
		applyTransparency(object)
	end
end

local function watchCamera()
	if cameraConnection then
		cameraConnection:Disconnect()
		cameraConnection = nil
	end
	local camera = workspace.CurrentCamera
	if camera then
		cameraConnection = camera:GetPropertyChangedSignal("ViewportSize"):Connect(refresh)
	end
end

function Responsive.Init()
	if started then
		return
	end
	started = true

	watchCamera()
	workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
		watchCamera()
		refresh()
	end)
	GuiService:GetPropertyChangedSignal("ViewportDisplaySize"):Connect(refresh)
	UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(refresh)

	applyAllTransparency()
	CollectionService:GetInstanceAddedSignal(Config.TransparencyTag):Connect(applyTransparency)
	GuiService:GetPropertyChangedSignal("PreferredTransparency"):Connect(applyAllTransparency)
end

return Responsive
