--!strict
-- Theme: the single source for every ui token: colors, fonts, type scale, spacing, radius, stroke, motion,
-- display orders and ui sounds. every screen and component reads from here, so restyling the game is one edit.
-- values are placeholders. set them from the style brief and the approved mockup's tokens, and keep the names.
--
-- usage:
--   label.TextSize = Theme.TextSize.Body
--   TweenService:Create(panel, Theme.Tween("Open"), { Position = target }):Play()

local GuiService = game:GetService("GuiService")

export type Motion = {
	Time: number,
	Style: Enum.EasingStyle,
	Direction: Enum.EasingDirection,
}

export type Rarity = {
	Color: Color3,
	Shape: string, -- icon shown with the color, so rarity never relies on hue alone
}

local Theme = {}

-- semantic colors. screens use these names, never raw Color3 values.
Theme.Colors = {
	Background = Color3.fromRGB(16, 16, 20),
	Panel = Color3.fromRGB(30, 30, 36),
	PanelRaised = Color3.fromRGB(42, 42, 50),
	PanelHover = Color3.fromRGB(52, 52, 62),
	Text = Color3.fromRGB(242, 242, 245),
	TextMuted = Color3.fromRGB(165, 165, 175),
	Accent = Color3.fromRGB(240, 180, 40), -- only interactable and important things
	AccentHover = Color3.fromRGB(255, 200, 70),
	TextOnAccent = Color3.fromRGB(20, 16, 8),
	Danger = Color3.fromRGB(225, 70, 60),
	Success = Color3.fromRGB(90, 200, 110),
	Warning = Color3.fromRGB(240, 150, 40),
	Disabled = Color3.fromRGB(80, 80, 88),
	Stroke = Color3.fromRGB(0, 0, 0),
	Scrim = Color3.fromRGB(0, 0, 0),
}

-- the instruction look: tutorial captions, the prompt banner, guide pointers and cut-out rings.
-- kept apart from shop and reward colors, so this look always means "do this".
Theme.Instruct = {
	Panel = Color3.fromRGB(10, 10, 12),
	Text = Color3.fromRGB(255, 255, 255),
	Accent = Color3.fromRGB(80, 220, 255),
	Stroke = Color3.fromRGB(0, 0, 0),
}

Theme.Rarity = {
	Common = { Color = Color3.fromRGB(170, 170, 180), Shape = "Circle" },
	Rare = { Color = Color3.fromRGB(70, 150, 240), Shape = "Diamond" },
	Epic = { Color = Color3.fromRGB(170, 90, 230), Shape = "Hexagon" },
	Legendary = { Color = Color3.fromRGB(245, 175, 40), Shape = "Star" },
} :: { [string]: Rarity }

-- the one rarity lookup for every surface (reel, card, billboard, podium, odds panel).
-- unknown names fall back to Common so a missing tier never renders blank.
function Theme.RarityOf(name: string?): Rarity
	return (name and Theme.Rarity[name]) or Theme.Rarity.Common
end

Theme.Fonts = {
	Display = Font.fromName("BuilderSans", Enum.FontWeight.ExtraBold),
	Heading = Font.fromName("BuilderSans", Enum.FontWeight.Bold),
	Body = Font.fromName("BuilderSans", Enum.FontWeight.Regular),
	Numbers = Font.fromName("RobotoMono", Enum.FontWeight.Bold), -- even-width digits for counters and timers
}

-- about a 1.33 ratio at the 1920x1080 reference. a root UIScale adapts it per device.
Theme.TextSize = {
	Caption = 12,
	Label = 14,
	Body = 18,
	Heading = 24,
	Title = 32,
	Display = 42,
}

-- 4 px base scale. gaps between groups are at least twice the gaps inside them.
Theme.Spacing = {
	XXS = 4,
	XS = 8,
	S = 12,
	M = 16,
	L = 24,
	XL = 32,
	XXL = 48,
	XXXL = 64,
}

Theme.Radius = {
	S = UDim.new(0, 4),
	M = UDim.new(0, 8),
	L = UDim.new(0, 16),
	Pill = UDim.new(0.5, 0),
}

Theme.StrokeThickness = 2
Theme.TextStrokeThickness = 1.5
Theme.MinTouchTarget = 44
Theme.PanelTransparency = 0.08 -- authored value, multiplied by GuiService.PreferredTransparency at runtime
Theme.ScrimTransparency = 0.45

-- times in seconds. exits run faster than entries.
Theme.Motion = {
	Press = { Time = 0.08, Style = Enum.EasingStyle.Quad, Direction = Enum.EasingDirection.Out },
	Hover = { Time = 0.12, Style = Enum.EasingStyle.Quad, Direction = Enum.EasingDirection.Out },
	Open = { Time = 0.25, Style = Enum.EasingStyle.Cubic, Direction = Enum.EasingDirection.Out },
	Close = { Time = 0.18, Style = Enum.EasingStyle.Cubic, Direction = Enum.EasingDirection.In },
	Screen = { Time = 0.35, Style = Enum.EasingStyle.Cubic, Direction = Enum.EasingDirection.InOut },
	Toast = { Time = 0.3, Style = Enum.EasingStyle.Quad, Direction = Enum.EasingDirection.Out },
	Count = { Time = 0.6, Style = Enum.EasingStyle.Quad, Direction = Enum.EasingDirection.Out },
} :: { [string]: Motion }

Theme.Stagger = 0.03
Theme.StaggerMaxItems = 8
Theme.ToastSeconds = 4

-- ScreenGui.DisplayOrder per layer. the menu stack adds to Menu for each open menu.
Theme.DisplayOrder = {
	Hud = 10,
	Prompt = 50, -- the instruction banner, hidden while menus are open
	Menu = 100,
	Toast = 500,
	Loading = 1000,
}

Theme.Sounds = {
	Click = "rbxassetid://0",
	Hover = "rbxassetid://0",
	Open = "rbxassetid://0",
	Close = "rbxassetid://0",
	Error = "rbxassetid://0",
	Reward = "rbxassetid://0",
}

-- TweenInfo for a motion token. with the player's reduced motion setting on, the time drops to 0 so ui snaps.
function Theme.Tween(kind: string): TweenInfo
	local motion = Theme.Motion[kind]
	assert(motion, `unknown motion token {kind}`)
	local time = if GuiService.ReducedMotionEnabled then 0 else motion.Time
	return TweenInfo.new(time, motion.Style, motion.Direction)
end

return Theme
