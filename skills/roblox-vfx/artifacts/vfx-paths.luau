--!strict
-- VfxPaths (client ModuleScript): path math for effects, fitting a Beam to a cubic bezier,
-- and a seeded lightning bolt drawn with beams on Terrain attachments.
--
-- usage:
--   local position = VfxPaths.Quadratic(start, start:Lerp(finish, 0.5) + Vector3.yAxis * 8, finish, alpha)
--   for _, cframe in VfxPaths.Ring(CFrame.new(hit), 6, 12) do spawnShard(cframe) end
--   VfxPaths.FitBeam(beam, p0, p1, p2, p3) -- beam.Attachment0/1 are moved to match the curve
--   VfxPaths.Lightning(handPosition, targetPosition, { Seed = event.Seed })

local TweenService = game:GetService("TweenService")

local VfxPaths = {}

function VfxPaths.Quadratic(p0: Vector3, p1: Vector3, p2: Vector3, t: number): Vector3
	local u = 1 - t
	return p0 * (u * u) + p1 * (2 * u * t) + p2 * (t * t)
end

function VfxPaths.Cubic(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: number): Vector3
	local u = 1 - t
	return p0 * (u * u * u) + p1 * (3 * u * u * t) + p2 * (3 * u * t * t) + p3 * (t * t * t)
end

-- direction of travel along a cubic at t, for CFrame.lookAt(point, point + tangent)
function VfxPaths.CubicTangent(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, t: number): Vector3
	local u = 1 - t
	return (p1 - p0) * (3 * u * u) + (p2 - p1) * (6 * u * t) + (p3 - p2) * (3 * t * t)
end

-- the same curve as a quadratic, as cubic handles (for FitBeam)
function VfxPaths.QuadraticToCubic(p0: Vector3, p1: Vector3, p2: Vector3): (Vector3, Vector3)
	return p0 + (p1 - p0) * (2 / 3), p2 + (p1 - p2) * (2 / 3)
end

-- `count` CFrames on a circle in the center's XZ plane, each looking outward
function VfxPaths.Ring(center: CFrame, radius: number, count: number): { CFrame }
	local points = table.create(count)
	for i = 0, count - 1 do
		local angle = (i / count) * math.pi * 2
		local offset = Vector3.new(math.cos(angle), 0, math.sin(angle)) * radius
		local position = center:PointToWorldSpace(offset)
		points[i + 1] = CFrame.lookAt(position, position + center:VectorToWorldSpace(offset))
	end
	return points
end

export type Spiral = {
	StartRadius: number,
	EndRadius: number,
	StartHeight: number,
	EndHeight: number,
	Turns: number,
}

-- a point on a spiral around the center's Y axis at t (0 to 1)
function VfxPaths.Spiral(center: CFrame, spiral: Spiral, t: number): Vector3
	local angle = t * spiral.Turns * math.pi * 2
	local radius = spiral.StartRadius + (spiral.EndRadius - spiral.StartRadius) * t
	local height = spiral.StartHeight + (spiral.EndHeight - spiral.StartHeight) * t
	return center:PointToWorldSpace(Vector3.new(math.cos(angle) * radius, height, math.sin(angle) * radius))
end

-- a CFrame at position whose +X points along xAxis
local function frameAlong(position: Vector3, xAxis: Vector3): CFrame
	local x = xAxis.Unit
	local up = if math.abs(x.Y) > 0.99 then Vector3.xAxis else Vector3.yAxis
	local y = (up - x * up:Dot(x)).Unit
	return CFrame.fromMatrix(position, x, y)
end

-- a Beam is a cubic bezier: P1 sits CurveSize0 along Attachment0's +X, P2 sits CurveSize1 along Attachment1's -X.
-- this moves both attachments and sets both CurveSizes so the beam draws exactly p0, p1, p2, p3.
function VfxPaths.FitBeam(beam: Beam, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3)
	local a0, a1 = beam.Attachment0, beam.Attachment1
	assert(a0 and a1, "FitBeam needs both attachments")
	local handle0, handle1 = p1 - p0, p3 - p2
	local fallback = p3 - p0
	a0.WorldCFrame = frameAlong(p0, if handle0.Magnitude > 1e-3 then handle0 else fallback)
	a1.WorldCFrame = frameAlong(p3, if handle1.Magnitude > 1e-3 then handle1 else fallback)
	beam.CurveSize0 = handle0.Magnitude
	beam.CurveSize1 = handle1.Magnitude
end

export type LightningOptions = {
	Seed: number?, -- from the server event, so every client draws the same bolt
	Points: number?, -- jagged points including both ends (default 8)
	Jitter: number?, -- max sideways offset as a fraction of the length (default 0.12)
	Width: number?, -- core width in studs (default 0.3)
	Color: Color3?,
	Flickers: number?, -- reshapes before fading (default 4)
	FlickerInterval: number?, -- seconds between reshapes (default 0.04, about 2 to 3 frames)
	Branches: number?, -- short forks (default 1)
	Light: boolean?, -- point light flash at the strike point (default true)
}

type Bolt = {
	Attachments: { Attachment },
	Beams: { Beam },
	Reshape: () -> (),
}

local function makeBeam(a0: Attachment, a1: Attachment, width: number, color: Color3, transparency: number, zOffset: number): Beam
	local beam = Instance.new("Beam")
	beam.Attachment0 = a0
	beam.Attachment1 = a1
	beam.Width0 = width
	beam.Width1 = width
	beam.Segments = 1
	beam.FaceCamera = true
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Color = ColorSequence.new(color)
	beam.Transparency = NumberSequence.new(transparency)
	beam:SetAttribute("BaseTransparency", transparency)
	beam.ZOffset = zOffset
	beam.Parent = a0
	return beam
end

local function buildBolt(from: Vector3, to: Vector3, points: number, jitter: number, width: number, color: Color3, rng: Random): Bolt
	local terrain = workspace.Terrain
	local length = (to - from).Magnitude
	local basis = CFrame.lookAt(from, to)
	local attachments: { Attachment } = table.create(points)
	local beams: { Beam } = {}

	for i = 1, points do
		local attachment = Instance.new("Attachment")
		attachment.Parent = terrain
		attachments[i] = attachment
	end

	local function reshape()
		for i, attachment in attachments do
			local t = (i - 1) / (points - 1)
			-- the sine envelope keeps both ends pinned and the middle loosest
			local amount = math.sin(math.pi * t) * jitter * length
			local offset = basis.RightVector * rng:NextNumber(-1, 1) + basis.UpVector * rng:NextNumber(-1, 1)
			attachment.WorldPosition = from:Lerp(to, t) + offset * amount
		end
	end
	reshape()

	for i = 1, points - 1 do
		table.insert(beams, makeBeam(attachments[i], attachments[i + 1], width, Color3.new(1, 1, 1), 0, 0.05))
		table.insert(beams, makeBeam(attachments[i], attachments[i + 1], width * 4, color, 0.6, 0))
	end

	return { Attachments = attachments, Beams = beams, Reshape = reshape }
end

-- draws a flickering bolt from `from` to `to`, then fades and destroys everything it made. does not yield.
function VfxPaths.Lightning(from: Vector3, to: Vector3, options: LightningOptions?)
	local opts: LightningOptions = options or {}
	local rng = Random.new(opts.Seed or os.clock() * 1000)
	local points = opts.Points or 8
	local jitter = opts.Jitter or 0.12
	local width = opts.Width or 0.3
	local color = opts.Color or Color3.fromRGB(140, 190, 255)

	local bolts: { Bolt } = { buildBolt(from, to, points, jitter, width, color, rng) }
	for _ = 1, opts.Branches or 1 do
		local main = bolts[1].Attachments
		local start = main[rng:NextInteger(2, points - 1)].WorldPosition
		local away = (to - from).Magnitude * 0.25
		local finish = start + (to - from).Unit * away + Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 0), rng:NextNumber(-1, 1)) * away
		table.insert(bolts, buildBolt(start, finish, 3, jitter, width * 0.5, color, rng))
	end

	local lightAttachment: Attachment? = nil
	if opts.Light ~= false then
		local attachment = Instance.new("Attachment")
		attachment.WorldPosition = to
		attachment.Parent = workspace.Terrain
		local light = Instance.new("PointLight")
		light.Color = color
		light.Range = 14
		light.Brightness = 3
		light.Shadows = false
		light.Parent = attachment
		TweenService:Create(light, TweenInfo.new(0.25), { Brightness = 0 }):Play()
		lightAttachment = attachment
	end

	task.spawn(function()
		for _ = 1, opts.Flickers or 4 do
			task.wait(opts.FlickerInterval or 0.04)
			for _, bolt in bolts do
				bolt.Reshape()
			end
		end

		-- Beam.Transparency is a NumberSequence, so it fades by hand instead of with a tween
		local fadeTime, elapsed = 0.12, 0
		while elapsed < fadeTime do
			elapsed += task.wait()
			local alpha = math.min(elapsed / fadeTime, 1)
			for _, bolt in bolts do
				for _, beam in bolt.Beams do
					local base = beam:GetAttribute("BaseTransparency") :: number
					beam.Transparency = NumberSequence.new(base + (1 - base) * alpha)
				end
			end
		end

		for _, bolt in bolts do
			for _, attachment in bolt.Attachments do
				attachment:Destroy() -- destroys the beams parented to it
			end
		end
		if lightAttachment then
			lightAttachment:Destroy()
		end
	end)
end

return VfxPaths
