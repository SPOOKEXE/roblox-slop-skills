--!strict
-- UiParticles (client ModuleScript): 2D particle bursts on ScreenGuis, since ParticleEmitter does not render in ui.
-- pooled ImageLabels and one shared RenderStepped loop, connected only while particles are alive.
-- units are pixels: Speed px/s, Size px, Acceleration px/s² with +Y down the screen.
--
-- usage:
--   local layer = screenGui.ParticleLayer -- full-screen Frame, Active = false, high ZIndex, transparent
--   UiParticles.Burst(layer, UiParticles.CenterOf(buyButton, layer), UiParticles.Presets.ButtonBurst)
--   UiParticles.Clear(layer) -- when the menu closes

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local VfxQuality = require((script.Parent :: Instance):WaitForChild("VfxQuality"))

export type BurstDef = {
	Image: string,
	Count: number,
	Lifetime: NumberRange,
	Speed: NumberRange,
	Angle: NumberRange?, -- degrees, 0 is right, -90 is up (default all directions)
	Size: NumberRange, -- start size in px
	EndSize: number?, -- end size as a fraction of the start (default 0)
	Acceleration: Vector2?,
	Drag: number?, -- exponential slow-down per second
	RotSpeed: NumberRange?, -- degrees per second
	Color: Color3?,
	SpawnRadius: number?, -- px around the origin
}

type Particle = {
	Label: ImageLabel,
	Layer: GuiObject,
	Position: Vector2,
	Velocity: Vector2,
	Acceleration: Vector2,
	Drag: number,
	Age: number,
	Lifetime: number,
	StartSize: number,
	EndSize: number,
	RotSpeed: number,
}

local MAX_LIVE = if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled then 150 else 300

local UiParticles = {}

UiParticles.Presets = {
	ButtonBurst = {
		Image = "rbxassetid://0", -- soft glow dot with transparent edges
		Count = 12,
		Lifetime = NumberRange.new(0.3, 0.5),
		Speed = NumberRange.new(150, 300),
		Size = NumberRange.new(6, 12),
		Drag = 4,
	} :: BurstDef,
	Confetti = {
		Image = "rbxassetid://0",
		Count = 40,
		Lifetime = NumberRange.new(1.2, 2),
		Speed = NumberRange.new(200, 400),
		Angle = NumberRange.new(-120, -60),
		Size = NumberRange.new(8, 14),
		EndSize = 0.8,
		Acceleration = Vector2.new(0, 800),
		Drag = 1,
		RotSpeed = NumberRange.new(-360, 360),
		SpawnRadius = 20,
	} :: BurstDef,
}

local random = Random.new()
local live: { Particle } = {}
local pool: { ImageLabel } = {}
local connection: RBXScriptConnection? = nil

local function release(particle: Particle)
	local label = particle.Label
	-- a destroyed layer takes its labels with it; only live labels go back to the pool
	if label.Parent == particle.Layer then
		label.Visible = false
		label.Parent = nil
		table.insert(pool, label)
	end
end

local function step(dt: number)
	for i = #live, 1, -1 do
		local p = live[i]
		p.Age += dt
		if p.Age >= p.Lifetime or p.Label.Parent ~= p.Layer then
			release(p)
			live[i] = live[#live]
			live[#live] = nil
			continue
		end
		p.Velocity = p.Velocity * math.exp(-p.Drag * dt) + p.Acceleration * dt
		p.Position += p.Velocity * dt
		local alpha = p.Age / p.Lifetime
		local size = p.StartSize + (p.EndSize - p.StartSize) * alpha
		local label = p.Label
		label.Position = UDim2.fromOffset(p.Position.X, p.Position.Y)
		label.Size = UDim2.fromOffset(size, size)
		label.Rotation += p.RotSpeed * dt
		label.ImageTransparency = alpha * alpha -- holds bright, then fades fast at the end
	end
	if #live == 0 and connection then
		connection:Disconnect()
		connection = nil
	end
end

local function getLabel(): ImageLabel
	local label = table.remove(pool)
	if label then
		return label
	end
	local new = Instance.new("ImageLabel")
	new.BackgroundTransparency = 1
	new.AnchorPoint = Vector2.new(0.5, 0.5)
	new.Active = false
	return new
end

-- center of a gui object in the layer's pixel space
function UiParticles.CenterOf(gui: GuiObject, layer: GuiObject): Vector2
	return gui.AbsolutePosition + gui.AbsoluteSize / 2 - layer.AbsolutePosition
end

function UiParticles.Burst(layer: GuiObject, origin: Vector2, def: BurstDef)
	local count = VfxQuality.Scale(def.Count)
	if VfxQuality.ReducedMotion() then
		count = math.min(count, 3)
	end
	count = math.min(count, MAX_LIVE - #live)

	local angle = def.Angle or NumberRange.new(0, 360)
	local rotSpeed = def.RotSpeed or NumberRange.new(0, 0)
	for _ = 1, count do
		local direction = math.rad(random:NextNumber(angle.Min, angle.Max))
		local unit = Vector2.new(math.cos(direction), math.sin(direction))
		local startSize = random:NextNumber(def.Size.Min, def.Size.Max)
		local label = getLabel()
		label.Image = def.Image
		label.ImageColor3 = def.Color or Color3.new(1, 1, 1)
		label.ImageTransparency = 0
		label.Rotation = random:NextNumber(0, 360)
		label.ZIndex = layer.ZIndex + 1
		label.Size = UDim2.fromOffset(startSize, startSize)
		label.Visible = true
		label.Parent = layer
		table.insert(live, {
			Label = label,
			Layer = layer,
			Position = origin + unit * random:NextNumber(0, def.SpawnRadius or 0),
			Velocity = unit * random:NextNumber(def.Speed.Min, def.Speed.Max),
			Acceleration = def.Acceleration or Vector2.zero,
			Drag = def.Drag or 0,
			Age = 0,
			Lifetime = random:NextNumber(def.Lifetime.Min, def.Lifetime.Max),
			StartSize = startSize,
			EndSize = startSize * (def.EndSize or 0),
			RotSpeed = random:NextNumber(rotSpeed.Min, rotSpeed.Max),
		})
	end

	if #live > 0 and not connection then
		connection = RunService.RenderStepped:Connect(step)
	end
end

-- removes every particle on a layer at once, e.g. when its menu closes
function UiParticles.Clear(layer: GuiObject)
	for i = #live, 1, -1 do
		local p = live[i]
		if p.Layer == layer then
			release(p)
			live[i] = live[#live]
			live[#live] = nil
		end
	end
end

return UiParticles
