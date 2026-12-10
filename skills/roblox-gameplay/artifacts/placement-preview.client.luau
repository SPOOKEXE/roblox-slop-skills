--!strict
-- PlacementPreview (client ModuleScript): a ghost of the item that follows the pointer, snaps to the plot grid,
-- glides between cells and tints green or red from the same Placement.CanPlace the server runs.
-- mouse aims with the cursor. touch and gamepad aim from the screen centre, so a crosshair is enough UI.
-- the template's pivot must be its bounding box centre, since ToCFrame places the centre.
--
-- usage:
--   local preview = PlacementPreview.Start(plot, item.Model, item.Footprint)
--   rotateAction.Pressed:Connect(preview.Rotate)
--   placeAction.Pressed:Connect(function()
--       local cellX, cellZ, turns, ok = preview.Current()
--       if ok then PlaceRemote:FireServer(itemId, cellX, cellZ, turns) end
--   end)
--   cancelAction.Pressed:Connect(preview.Stop)   -- also on death, menu open, server denial

local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Placement = require(ReplicatedStorage:WaitForChild("Placement"))

local VALID = Color3.fromRGB(80, 220, 120)
local INVALID = Color3.fromRGB(235, 70, 70)
local GLIDE = 25 -- higher is snappier. 1 - exp(-GLIDE * dt) keeps it frame-rate independent.
local RAY_LENGTH = 500

export type Preview = {
	Rotate: () -> (),
	Current: () -> (number, number, number, boolean),
	Stop: () -> (),
}

local PlacementPreview = {}

-- a clone that can never run code, collide, block raycasts or cast shadows.
local function makeGhost(template: Model): Model
	local ghost = template:Clone()
	for _, item in ghost:GetDescendants() do
		if item:IsA("LuaSourceContainer") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored = true
			item.CanCollide = false
			item.CanQuery = false
			item.CanTouch = false
			item.CastShadow = false
			item.Transparency = math.max(item.Transparency, 0.4)
		end
	end
	local highlight = Instance.new("Highlight")
	highlight.FillTransparency = 0.5
	highlight.OutlineTransparency = 0
	highlight.DepthMode = Enum.HighlightDepthMode.Occluded
	highlight.Parent = ghost
	return ghost
end

local function aimPoint(plot: BasePart): Vector3?
	local camera = workspace.CurrentCamera
	local screen = if UserInputService.PreferredInput == Enum.PreferredInput.KeyboardAndMouse
		then UserInputService:GetMouseLocation()
		else camera.ViewportSize / 2
	-- GetMouseLocation is in viewport space, so it pairs with ViewportPointToRay, not ScreenPointToRay.
	local ray = camera:ViewportPointToRay(screen.X, screen.Y)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { plot }
	local hit = workspace:Raycast(ray.Origin, ray.Direction * RAY_LENGTH, params)
	return hit and hit.Position
end

function PlacementPreview.Start(plot: BasePart, template: Model, footprint: Vector3): Preview
	local ghost = makeGhost(template)
	local highlight = ghost:FindFirstChildOfClass("Highlight") :: Highlight
	local turns, cellX, cellZ, ok = 0, 0, 0, false
	local shown: CFrame? = nil
	local ignore: { Instance } = { plot, ghost }

	ghost.Parent = workspace.CurrentCamera -- local only, and outside any server folder

	local connection = RunService.PreRender:Connect(function(dt)
		local point = aimPoint(plot)
		if point then
			cellX, cellZ = Placement.Snap(plot, point, footprint, turns)
			ok = Placement.CanPlace(plot, footprint, cellX, cellZ, turns, ignore)
		end
		local target = Placement.ToCFrame(plot, footprint, cellX, cellZ, turns)
		shown = if shown then shown:Lerp(target, 1 - math.exp(-GLIDE * dt)) else target
		ghost:PivotTo(shown :: CFrame)
		highlight.FillColor = if ok then VALID else INVALID
		highlight.OutlineColor = highlight.FillColor
	end)

	local preview: Preview = {
		Rotate = function()
			turns = (turns + 1) % 4
		end,
		Current = function()
			return cellX, cellZ, turns, ok
		end,
		Stop = function()
			connection:Disconnect()
			ghost:Destroy()
		end,
	}
	return preview
end

return PlacementPreview
