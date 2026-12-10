--!strict
-- Placement (shared ModuleScript in ReplicatedStorage): grid cells, snapping and the fit check for build placement.
-- the client ghost and the server both call CanPlace, so a green ghost always means the server will accept it.
-- the client sends only (itemId, cellX, cellZ, turns). the server rebuilds the CFrame itself with ToCFrame,
-- so a client can never send a position off the plot or between cells.
--
-- usage (server):
--   remote.OnServerEvent:Connect(function(player, itemId, cellX, cellZ, turns)
--       local item = Items[itemId]                        -- allowlisted config, never a client-sent size
--       if not item or not Placement.ValidCell(plot, item.Footprint, cellX, cellZ, turns) then return end
--       if not Placement.CanPlace(plot, item.Footprint, cellX, cellZ, turns, { plot }) then return end
--       -- charge, then clone item.Model to Placement.ToCFrame(plot, item.Footprint, cellX, cellZ, turns)
--   end)

local GRID = 4 -- studs per cell. footprints are whole cells.
local SHRINK = 0.2 -- studs trimmed off the fit box so pieces touching edge to edge do not count as overlapping

local Placement = {}
Placement.Grid = GRID

-- footprint in cells after quarter turns (turns 0..3).
local function cells(footprint: Vector3, turns: number): (number, number)
	local x, z = math.round(footprint.X / GRID), math.round(footprint.Z / GRID)
	if turns % 2 == 1 then
		return z, x
	end
	return x, z
end

local function plotCells(plot: BasePart): (number, number)
	return math.floor(plot.Size.X / GRID), math.floor(plot.Size.Z / GRID)
end

-- the cell under a world point, clamped so the whole footprint stays on the plot.
function Placement.Snap(plot: BasePart, worldPoint: Vector3, footprint: Vector3, turns: number): (number, number)
	local w, d = cells(footprint, turns)
	local px, pz = plotCells(plot)
	local localPoint = plot.CFrame:PointToObjectSpace(worldPoint)
	-- cell 0 is the plot's min corner. the footprint's corner cell is found from its centre.
	local cornerX = math.round((localPoint.X + plot.Size.X / 2) / GRID - w / 2)
	local cornerZ = math.round((localPoint.Z + plot.Size.Z / 2) / GRID - d / 2)
	return math.clamp(cornerX, 0, px - w), math.clamp(cornerZ, 0, pz - d)
end

-- server-side shape check for client-sent cell values.
function Placement.ValidCell(plot: BasePart, footprint: Vector3, cellX: any, cellZ: any, turns: any): boolean
	if typeof(cellX) ~= "number" or typeof(cellZ) ~= "number" or typeof(turns) ~= "number" then
		return false
	end
	if cellX % 1 ~= 0 or cellZ % 1 ~= 0 or turns % 1 ~= 0 or turns < 0 or turns > 3 then
		return false -- also rejects NaN and infinity
	end
	local w, d = cells(footprint, turns)
	local px, pz = plotCells(plot)
	return cellX >= 0 and cellZ >= 0 and cellX + w <= px and cellZ + d <= pz
end

function Placement.ToCFrame(plot: BasePart, footprint: Vector3, cellX: number, cellZ: number, turns: number): CFrame
	local w, d = cells(footprint, turns)
	local x = (cellX + w / 2) * GRID - plot.Size.X / 2
	local z = (cellZ + d / 2) * GRID - plot.Size.Z / 2
	local y = plot.Size.Y / 2 + footprint.Y / 2
	return plot.CFrame * CFrame.new(x, y, z) * CFrame.Angles(0, turns * math.pi / 2, 0)
end

-- true when nothing collidable sits in the footprint box. ignore holds the plot, the ghost and anything decorative.
function Placement.CanPlace(
	plot: BasePart,
	footprint: Vector3,
	cellX: number,
	cellZ: number,
	turns: number,
	ignore: { Instance }
): boolean
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.RespectCanCollide = true
	local box = footprint - Vector3.new(SHRINK, SHRINK, SHRINK)
	local hits = workspace:GetPartBoundsInBox(Placement.ToCFrame(plot, footprint, cellX, cellZ, turns), box, params)
	return #hits == 0
end

return Placement
