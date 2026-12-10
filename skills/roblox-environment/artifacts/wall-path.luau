--!strict
-- Builds walls along a plan path: straight, diagonal and curved runs in one call.
-- Points are plan positions (Vector2: x, z). Joints are mitered, so turns leave no gap
-- and straight runs never overlap (no z-fighting). Posts go on sharp corners, path ends
-- and door edges; gentle curve joints stay smooth.
--
-- usage (edit mode via execute_luau, or a build script):
--   local W = require(path.to.WallPath)
--   local pts = {}
--   W.Add(pts, W.Line(Vector2.new(0, 0), Vector2.new(40, 0)))       -- straight
--   W.Add(pts, W.Line(Vector2.new(40, 0), Vector2.new(56, 16)))      -- 45 degree diagonal
--   W.Add(pts, W.Arc(Vector2.new(56, 36), 20, -90, 0, 8))           -- quarter curve, 8 segments
--   W.Build(pts, { Parent = workspace.House, Height = 14, Gaps = { [2] = true }, DoorHeight = 9 })
-- segment i runs from pts[i] to pts[i + 1]. split a run with W.Line(a, b, n) to place a door gap.

local WallPath = {}

export type Settings = {
	Parent: Instance,
	Height: number?, -- studs, default 12
	Thickness: number?, -- studs, default 1
	Base: number?, -- y of the wall bottom, default 0
	Material: Enum.Material?,
	Color: Color3?,
	Closed: boolean?, -- also join the last point back to the first
	Gaps: { [number]: boolean }?, -- segment indexes left open (doors, openings)
	DoorHeight: number?, -- when set, gaps get a lintel from this height to the top
	Posts: boolean?, -- default true
	PostAngle: number?, -- degrees; joints turning more than this get a post, default 30
	PostColor: Color3?,
}

-- Points from a to b, split into n equal segments (n defaults to 1).
function WallPath.Line(a: Vector2, b: Vector2, n: number?): { Vector2 }
	local count = math.max(1, n or 1)
	local out = {}
	for i = 0, count do
		table.insert(out, a:Lerp(b, i / count))
	end
	return out
end

-- Points on a circular arc around center, from fromDeg to toDeg (0 = +x, 90 = +z).
-- segments: how many flat walls make the curve; 6 to 10 for a quarter circle at play distance.
function WallPath.Arc(center: Vector2, radius: number, fromDeg: number, toDeg: number, segments: number): { Vector2 }
	local out = {}
	for i = 0, segments do
		local a = math.rad(fromDeg + (toDeg - fromDeg) * i / segments)
		table.insert(out, center + Vector2.new(math.cos(a), math.sin(a)) * radius)
	end
	return out
end

-- Appends run to path, dropping the first point when it repeats the path's last point.
function WallPath.Add(path: { Vector2 }, run: { Vector2 })
	for i, p in run do
		local last = path[#path]
		if not (i == 1 and last and (last - p).Magnitude < 1e-3) then
			table.insert(path, p)
		end
	end
end

-- Turn angle in radians at joint p between the incoming and outgoing directions.
local function turnAt(prev: Vector2, p: Vector2, nextP: Vector2): number
	local d0 = (p - prev).Unit
	local d1 = (nextP - p).Unit
	return math.acos(math.clamp(d0:Dot(d1), -1, 1))
end

-- Builds the walls and returns every part made.
function WallPath.Build(points: { Vector2 }, settings: Settings): { BasePart }
	local height = settings.Height or 12
	local thick = settings.Thickness or 1
	local base = settings.Base or 0
	local gaps = settings.Gaps or {}
	local usePosts = settings.Posts ~= false
	local postAngle = math.rad(settings.PostAngle or 30)
	local closed = settings.Closed == true
	local n = #points
	local segCount = if closed then n else n - 1
	local made: { BasePart } = {}

	local function pointAt(i: number): Vector2
		return points[((i - 1) % n) + 1]
	end

	-- miter extension at joint i: closes the outer gap of a turn, zero on straight runs.
	local function extendAt(i: number): number
		if not closed and (i == 1 or i == n) then
			return 0
		end
		local t = turnAt(pointAt(i - 1), pointAt(i), pointAt(i + 1))
		return math.min(thick / 2 * math.tan(t / 2), thick * 2)
	end

	local function makePart(name: string, size: Vector3, cf: CFrame, color: Color3?): BasePart
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.Size = size
		part.CFrame = cf
		part.Material = settings.Material or Enum.Material.SmoothPlastic
		part.Color = color or settings.Color or Color3.fromRGB(200, 195, 185)
		part.TopSurface = Enum.SurfaceType.Smooth
		part.BottomSurface = Enum.SurfaceType.Smooth
		part.Parent = settings.Parent
		table.insert(made, part)
		return part
	end

	local function wallBetween(name: string, a: Vector2, b: Vector2, y0: number, y1: number)
		local a3 = Vector3.new(a.X, (y0 + y1) / 2, a.Y)
		local b3 = Vector3.new(b.X, (y0 + y1) / 2, b.Y)
		local len = (b3 - a3).Magnitude
		if len < 0.05 or y1 - y0 < 0.05 then
			return
		end
		makePart(name, Vector3.new(thick, y1 - y0, len), CFrame.lookAt((a3 + b3) / 2, b3), nil)
	end

	for i = 1, segCount do
		local a, b = pointAt(i), pointAt(i + 1)
		local dir = (b - a).Unit
		local ea = extendAt(i)
		local eb = extendAt(i + 1)
		local start, finish = a - dir * ea, b + dir * eb
		if gaps[i] then
			if settings.DoorHeight and settings.DoorHeight < height then
				wallBetween("Lintel_" .. i, start, finish, base + settings.DoorHeight, base + height)
			end
		else
			wallBetween("Wall_" .. i, start, finish, base, base + height)
		end
	end

	if usePosts then
		local postSize = Vector3.new(thick * 1.4, height + 0.2, thick * 1.4)
		for i = 1, n do
			local isEnd = not closed and (i == 1 or i == n)
			local inGap = gaps[i] == true
			local outGap = gaps[i - 1] == true or (closed and i == 1 and gaps[segCount] == true)
			local doorEdge = inGap ~= outGap
			local sharp = not isEnd and turnAt(pointAt(i - 1), pointAt(i), pointAt(i + 1)) > postAngle
			if isEnd or doorEdge or sharp then
				local p = pointAt(i)
				makePart("Post_" .. i, postSize, CFrame.new(p.X, base + height / 2 + 0.1, p.Y), settings.PostColor)
			end
		end
	end

	return made
end

return WallPath
