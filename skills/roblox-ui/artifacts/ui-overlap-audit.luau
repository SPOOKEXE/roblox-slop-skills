--!strict
-- ui overlap audit: paste into the studio mcp execute_luau during a playtest with datamodel_type Client.
-- run it in the worst case: every queue full, a warning firing, chat and player list open, a phone viewport,
-- the player's text size at largest. returns one summary line plus the problems with full names:
--   overlap: two panels covering each other
--   center:  a panel inside the center keep-clear box (screen-space.md)
--   offscreen: a panel past the screen edge
-- a panel is a visible top-level GuiObject of a ScreenGui. a transparent full-screen holder is not a panel;
-- its children are. ScreenGuis with the attribute UiLayer = "Menu" or "Modal" are skipped: the menu stack
-- hides the hud under them. a panel with the attribute CenterAllowed = true may sit in the center box.
-- panels that are meant to stack (a card and its shadow frame) share an OverlapGroup attribute and are not reported.
-- positions are normalised to the full screen with the gui inset for ScreenGuis that do not ignore it;
-- check one result against a screenshot when changing ScreenInsets settings.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")

local CENTER_FROM, CENTER_TO = 0.3, 0.7 -- the middle 40% each way
local MIN_OVERLAP = 0.04 -- overlap under 4% of the smaller panel is touching, not covering
local HOLDER_AREA = 0.9 -- a transparent frame covering 90% of the screen is a holder
local MAX_LISTED = 30

type Panel = { Object: GuiObject, Group: string?, Min: Vector2, Max: Vector2 }

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")
local camera = workspace.CurrentCamera
local viewport = camera.ViewportSize
local inset = GuiService:GetGuiInset()

local problems: { string } = {}
local counts = { overlap = 0, center = 0, offscreen = 0 }

local function report(kind: string, text: string)
	counts[kind] += 1
	if #problems < MAX_LISTED then
		table.insert(problems, `{kind}: {text}`)
	end
end

local function shown(object: GuiObject): boolean
	local current: Instance? = object
	while current and current:IsA("GuiObject") do
		if not current.Visible then
			return false
		end
		current = current.Parent
	end
	return object.AbsoluteSize.X > 1 and object.AbsoluteSize.Y > 1
end

local panels: { Panel } = {}

local function collect(object: GuiObject, offset: Vector2)
	if not shown(object) then
		return
	end
	local size = object.AbsoluteSize
	local holder = object.BackgroundTransparency >= 1
		and size.X * size.Y >= viewport.X * viewport.Y * HOLDER_AREA
		and not object:IsA("ImageLabel")
		and not object:IsA("TextLabel")
	if holder then
		for _, child in object:GetChildren() do
			if child:IsA("GuiObject") then
				collect(child, offset)
			end
		end
		return
	end
	local min = object.AbsolutePosition + offset
	local group = object:GetAttribute("OverlapGroup")
	table.insert(panels, {
		Object = object,
		Group = if typeof(group) == "string" then group else nil,
		Min = min,
		Max = min + size,
	})
end

for _, gui in playerGui:GetChildren() do
	if gui:IsA("ScreenGui") and gui.Enabled then
		local layer = gui:GetAttribute("UiLayer")
		if layer ~= "Menu" and layer ~= "Modal" then
			local offset = if gui.IgnoreGuiInset then Vector2.zero else inset
			for _, child in gui:GetChildren() do
				if child:IsA("GuiObject") then
					collect(child, offset)
				end
			end
		end
	end
end

local function area(min: Vector2, max: Vector2): number
	return math.max(0, max.X - min.X) * math.max(0, max.Y - min.Y)
end

-- overlaps between panels, except those sharing an OverlapGroup
for i = 1, #panels do
	for j = i + 1, #panels do
		local a, b = panels[i], panels[j]
		if not (a.Group and a.Group == b.Group) then
			local shared = area(a.Min:Max(b.Min), a.Max:Min(b.Max))
			local smaller = math.min(area(a.Min, a.Max), area(b.Min, b.Max))
			if smaller > 0 and shared / smaller >= MIN_OVERLAP then
				report(
					"overlap",
					`{a.Object:GetFullName()} and {b.Object:GetFullName()} ({math.floor(100 * shared / smaller)}% of the smaller)`
				)
			end
		end
	end
end

-- the center keep-clear box and the screen edges
local boxMin, boxMax = viewport * CENTER_FROM, viewport * CENTER_TO
for _, panel in panels do
	if panel.Object:GetAttribute("CenterAllowed") ~= true then
		if area(panel.Min:Max(boxMin), panel.Max:Min(boxMax)) > 0 then
			report("center", panel.Object:GetFullName())
		end
	end
	if panel.Min.X < -2 or panel.Min.Y < -2 or panel.Max.X > viewport.X + 2 or panel.Max.Y > viewport.Y + 2 then
		report("offscreen", panel.Object:GetFullName())
	end
end

local summary = string.format(
	"UI panels=%d overlap=%d center=%d offscreen=%d viewport=%dx%d",
	#panels,
	counts.overlap,
	counts.center,
	counts.offscreen,
	viewport.X,
	viewport.Y
)
return summary .. (if #problems > 0 then "\n" .. table.concat(problems, "\n") else "")
