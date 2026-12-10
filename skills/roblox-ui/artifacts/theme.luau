--!strict
-- Theme: the single source for every ui color, font, size, spacing, motion time and ui sound.
-- every screen and component reads from here, so restyling the game is one edit.
-- values below are placeholders. set them from the style brief and the approved mockup's design tokens.

local Theme = {
	Colors = {
		Background = Color3.fromRGB(18, 18, 20),
		Panel = Color3.fromRGB(34, 34, 38),
		PanelHover = Color3.fromRGB(48, 48, 54),
		Text = Color3.fromRGB(240, 240, 240),
		TextMuted = Color3.fromRGB(170, 170, 175),
		Accent = Color3.fromRGB(230, 170, 40), -- only for interactable and important things
		Danger = Color3.fromRGB(220, 70, 60),
		Success = Color3.fromRGB(90, 200, 110),
		Disabled = Color3.fromRGB(90, 90, 95),
		Stroke = Color3.fromRGB(0, 0, 0),
	},

	Fonts = {
		Heading = Font.fromEnum(Enum.Font.GothamBold),
		Body = Font.fromEnum(Enum.Font.Gotham),
	},

	TextSize = {
		Title = 36,
		Heading = 24,
		Body = 18,
		Small = 14,
	},

	Spacing = {
		XS = 4,
		S = 8,
		M = 16,
		L = 24,
		XL = 32,
	},

	CornerRadius = UDim.new(0, 8),
	StrokeThickness = 2,

	Motion = {
		Press = 0.08,
		Hover = 0.12,
		Open = 0.2,
		Close = 0.15,
	},

	Sounds = {
		Click = "rbxassetid://0",
		Open = "rbxassetid://0",
		Error = "rbxassetid://0",
		Reward = "rbxassetid://0",
	},
}

return Theme
