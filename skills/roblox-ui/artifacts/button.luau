--!strict
-- Button: themed button with hover, selected (gamepad), pressed and disabled states, a press pop and a click sound.
-- Activated covers mouse, touch and gamepad. a new tween cancels the old one, so spam clicking never sticks.
-- disabled uses Interactable, so the engine blocks presses and GuiState reads NonInteractable.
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
	Primary: boolean?, -- accent colored, for the screen's main action
	Size: UDim2?,
	Position: UDim2?,
	AnchorPoint: Vector2?,
	LayoutOrder: number?,
}

export type Button = {
	Instance: TextButton,
	SetEnabled: (enabled: boolean) -> (),
	SetText: (text: string) -> (),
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

	local baseColor = if props.Primary then Theme.Colors.Accent else Theme.Colors.Panel
	local hoverColor = if props.Primary then Theme.Colors.AccentHover else Theme.Colors.PanelHover
	local textColor = if props.Primary then Theme.Colors.TextOnAccent else Theme.Colors.Text

	local button = Instance.new("TextButton")
	button.AutoButtonColor = false
	button.Text = props.Text
	button.FontFace = Theme.Fonts.Heading
	button.TextSize = Theme.TextSize.Body
	button.TextColor3 = textColor
	button.BackgroundColor3 = baseColor
	button.AutomaticSize = Enum.AutomaticSize.X -- grows for longer translated text
	button.Size = props.Size or UDim2.fromOffset(160, 48)
	button.Position = props.Position or UDim2.new()
	button.AnchorPoint = props.AnchorPoint or Vector2.zero
	button.LayoutOrder = props.LayoutOrder or 0
	button.Selectable = true

	local padding = Instance.new("UIPadding")
	padding.PaddingLeft = UDim.new(0, Theme.Spacing.M)
	padding.PaddingRight = UDim.new(0, Theme.Spacing.M)
	padding.Parent = button

	-- touch floor, so no theme or layout change makes the button too small to tap
	local sizeLimit = Instance.new("UISizeConstraint")
	sizeLimit.MinSize = Vector2.new(Theme.MinTouchTarget, Theme.MinTouchTarget)
	sizeLimit.Parent = button

	local corner = Instance.new("UICorner")
	corner.CornerRadius = Theme.Radius.M
	corner.Parent = button

	local stroke = Instance.new("UIStroke")
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Thickness = Theme.StrokeThickness
	stroke.Color = Theme.Colors.Stroke
	stroke.Parent = button

	local scale = Instance.new("UIScale")
	scale.Parent = button

	local function tweenScale(target: number, kind: string)
		if scaleTween then
			scaleTween:Cancel()
		end
		local tween = TweenService:Create(scale, Theme.Tween(kind), { Scale = target })
		scaleTween = tween
		tween:Play()
	end

	local function tweenColor(target: Color3)
		if colorTween then
			colorTween:Cancel()
		end
		local tween = TweenService:Create(button, Theme.Tween("Hover"), { BackgroundColor3 = target })
		colorTween = tween
		tween:Play()
	end

	local function refresh()
		if not enabled then
			tweenColor(Theme.Colors.Disabled)
			tweenScale(1, "Hover")
		elseif hovered then
			tweenColor(hoverColor)
			tweenScale(1.05, "Hover")
		else
			tweenColor(baseColor)
			tweenScale(1, "Hover")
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
			tweenScale(0.94, "Press")
		end
	end))

	table.insert(connections, button.Activated:Connect(function()
		if not enabled then
			return
		end
		clickSound:Play()
		tweenScale(if hovered then 1.05 else 1, "Press")
		props.OnActivated()
	end))

	button.Parent = props.Parent

	local self: Button = {
		Instance = button,
		SetEnabled = function(value: boolean)
			enabled = value
			button.Interactable = value
			button.TextColor3 = if value then textColor else Theme.Colors.TextMuted
			refresh()
		end,
		SetText = function(text: string)
			button.Text = text
		end,
		Destroy = function()
			for _, connection in connections do
				connection:Disconnect()
			end
			if scaleTween then
				scaleTween:Cancel()
			end
			if colorTween then
				colorTween:Cancel()
			end
			button:Destroy()
		end,
	}
	return self
end

return Button
