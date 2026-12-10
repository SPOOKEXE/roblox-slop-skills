--!strict
-- ThemeStyles (client): mirrors the Theme module into engine StyleSheet tokens and base rules, so studio's
-- Style Editor, built-in style queries (@ViewportDisplaySizeLarge, @PreferredInputGamepad) and Luau code share
-- one set of values. the Theme module stays the source: edit values there, never in the generated sheet.
--
-- usage:
--   ThemeStyles.Link(shopGui) -- once per ScreenGui
--   CollectionService:AddTag(buyButton, "ButtonPrimary") -- tags: Panel, Title, Body, Muted, ButtonPrimary
-- rules never set BackgroundTransparency, so Responsive's preferred transparency handling keeps working.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Theme = require((script.Parent :: Instance):WaitForChild("Theme"))

local ThemeStyles = {}

local sheet: StyleSheet? = nil

local function addRule(parent: StyleSheet, selector: string, properties: { [string]: any })
	local rule = Instance.new("StyleRule")
	rule.Selector = selector
	rule:SetProperties(properties)
	rule.Parent = parent
end

local function buildTokens(): StyleSheet
	local tokens = Instance.new("StyleSheet")
	tokens.Name = "ThemeTokens"
	for name, color in Theme.Colors do
		tokens:SetAttribute(`Color{name}`, color)
	end
	for name, color in Theme.Instruct do
		tokens:SetAttribute(`Instruct{name}`, color)
	end
	for name, size in Theme.TextSize do
		tokens:SetAttribute(`Text{name}`, size)
	end
	for name, gap in Theme.Spacing do
		tokens:SetAttribute(`Space{name}`, UDim.new(0, gap :: number))
	end
	for name, radius in Theme.Radius do
		tokens:SetAttribute(`Radius{name}`, radius)
	end
	tokens:SetAttribute("StrokeThickness", Theme.StrokeThickness)
	tokens.Parent = ReplicatedStorage
	return tokens
end

local function build(): StyleSheet
	local tokens = buildTokens()

	local design = Instance.new("StyleSheet")
	design.Name = "ThemeSheet"
	local derive = Instance.new("StyleDerive")
	derive.StyleSheet = tokens
	derive.Parent = design

	addRule(design, ".Panel", { BackgroundColor3 = "$ColorPanel", BorderSizePixel = 0 })
	addRule(design, ".Panel::UICorner", { CornerRadius = "$RadiusL" })
	addRule(design, ".Panel::UIPadding", {
		PaddingTop = "$SpaceM",
		PaddingBottom = "$SpaceM",
		PaddingLeft = "$SpaceM",
		PaddingRight = "$SpaceM",
	})

	addRule(design, ".Title", { FontFace = Theme.Fonts.Heading, TextSize = "$TextTitle", TextColor3 = "$ColorText" })
	addRule(design, ".Body", { FontFace = Theme.Fonts.Body, TextSize = "$TextBody", TextColor3 = "$ColorText" })
	addRule(design, ".Muted", { TextColor3 = "$ColorTextMuted" })

	addRule(design, ".ButtonPrimary", {
		BackgroundColor3 = "$ColorAccent",
		TextColor3 = "$ColorTextOnAccent",
		FontFace = Theme.Fonts.Heading,
		TextSize = "$TextBody",
		AutoButtonColor = false,
	})
	addRule(design, ".ButtonPrimary::UICorner", { CornerRadius = "$RadiusM" })
	addRule(design, ".ButtonPrimary:Hover", { BackgroundColor3 = "$ColorAccentHover" })
	addRule(design, ".ButtonPrimary:NonInteractable", { BackgroundColor3 = "$ColorDisabled", TextColor3 = "$ColorTextMuted" })

	-- TV players sit far away: body text steps up one size
	addRule(design, "@ViewportDisplaySizeLarge .Body", { TextSize = "$TextHeading" })

	design.Parent = ReplicatedStorage
	return design
end

-- links the shared theme sheet to a ScreenGui. one StyleSheet applies per tree.
function ThemeStyles.Link(gui: ScreenGui): StyleLink
	local design = sheet or build()
	sheet = design
	local link = Instance.new("StyleLink")
	link.StyleSheet = design
	link.Parent = gui
	return link
end

return ThemeStyles
