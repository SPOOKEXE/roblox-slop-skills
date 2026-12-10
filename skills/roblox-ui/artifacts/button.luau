--!strict
-- Button: themed button with hover, press, selected (gamepad) and disabled states, a press pop and a click sound.
-- Activated covers mouse, touch and gamepad. a new tween cancels the old one, so spam clicking never sticks.
--
-- usage:
--   local buy = Button.new({ Text = "Buy 50 Coins", Parent = frame, OnActivated = function() ... end })
--   buy.SetEnabled(false)
--   buy.Destroy()

local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Theme = require((script.Parent :: Instance):WaitForChild("Theme"))

export type Props = {
	Text: string,
	Parent: Instance,
	OnActivated: () -> (),
	Size: UDim2?,
	Position: UDim2?,
	AnchorPoint: Vector2?,
}

export type Button = {
	Instance: TextButton,
	SetEnabled: (enabled: boolean) -> (),
	Destroy: () -> (),
}

local clickSound = Instance.new("Sound")
clickSound.Name = "UIClick"
clickSound.SoundId = Theme.Sounds.Click
clickSound.Parent = SoundService

local Button = {}

function Button.new(props: Props): Button
	local enabled = true
	local hovered = false
	local connections: { RBXScriptConnection } = {}
	local scaleTween: Tween? = nil
	local colorTween: Tween? = nil

	local button = Instance.new("TextButton")
	button.AutoButtonColor = false
	button.Text = props.Text
	button.FontFace = Theme.Fonts.Heading
	button.TextSize = Theme.TextSize.Body
	button.TextColor3 = Theme.Colors.Text
	button.BackgroundColor3 = Theme.Colors.Panel
	button.Size = props.Size or UDim2.fromScale(0.25, 0.08)
	button.Position = props.Position or UDim2.new()
	button.AnchorPoint = props.AnchorPoint or Vector2.zero
	button.Selectable = true

	local corner = Instance.new("UICorner")
	corner.CornerRadius = Theme.CornerRadius
	corner.Parent = button

	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = Theme.StrokeThickness
	stroke.Color = Theme.Colors.Stroke
	stroke.Parent = button

	local scale = Instance.new("UIScale")
	scale.Parent = button

	local function tweenScale(target: number, time: number)
		if scaleTween then
			scaleTween:Cancel()
		end
		local tween = TweenService:Create(scale, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Scale = target })
		scaleTween = tween
		tween:Play()
	end

	local function tweenColor(target: Color3)
		if colorTween then
			colorTween:Cancel()
		end
		local tween = TweenService:Create(button, TweenInfo.new(Theme.Motion.Hover), { BackgroundColor3 = target })
		colorTween = tween
		tween:Play()
	end

	local function refresh()
		if not enabled then
			tweenColor(Theme.Colors.Disabled)
			tweenScale(1, Theme.Motion.Hover)
		elseif hovered then
			tweenColor(Theme.Colors.PanelHover)
			tweenScale(1.05, Theme.Motion.Hover)
		else
			tweenColor(Theme.Colors.Panel)
			tweenScale(1, Theme.Motion.Hover)
		end
	end

	local function setHovered(value: boolean)
		hovered = value
		refresh()
	end

	table.insert(connections, button.MouseEnter:Connect(function() setHovered(true) end))
	table.insert(connections, button.MouseLeave:Connect(function() setHovered(false) end))
	table.insert(connections, button.SelectionGained:Connect(function() setHovered(true) end))
	table.insert(connections, button.SelectionLost:Connect(function() setHovered(false) end))

	table.insert(connections, button.MouseButton1Down:Connect(function()
		if enabled then
			tweenScale(0.94, Theme.Motion.Press)
		end
	end))

	table.insert(connections, button.Activated:Connect(function()
		if not enabled then
			return
		end
		clickSound:Play()
		tweenScale(hovered and 1.05 or 1, Theme.Motion.Press)
		props.OnActivated()
	end))

	button.Parent = props.Parent

	local self: Button = {
		Instance = button,
		SetEnabled = function(value: boolean)
			enabled = value
			button.Active = value
			button.TextColor3 = if value then Theme.Colors.Text else Theme.Colors.TextMuted
			refresh()
		end,
		Destroy = function()
			for _, connection in connections do
				connection:Disconnect()
			end
			button:Destroy()
		end,
	}
	return self
end

return Button
