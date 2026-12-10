--!strict
-- ClusterScatter: places natural props (rocks, spires, bushes) in a mixed-size cluster: one big, a few medium, many small,
-- dropped onto the ground with raycasts, partly buried, with random turn and slight lean. never a grid.
-- run in edit mode (command bar, or studio mcp execute_luau with datamodel_type Edit), then hand-polish focal areas.
--
-- usage:
--   ClusterScatter.Place({
--       Templates = { rockA, rockB, rockC },
--       Center = Vector3.new(0, 0, 0),
--       Radius = 20,
--       Parent = workspace.Scenery.Rocks,
--   })

export type Options = {
	Templates: { Model },
	Center: Vector3,
	Radius: number,
	Parent: Instance,
	Seed: number?,
	Ignore: { Instance }?,
	BuryFraction: number?, -- share of each prop's height pushed into the ground
}

type Size = { Count: number, Scale: NumberRange, Spread: number }

-- spread is the share of the radius each size may use. big stays near the middle, small scatters wide.
local SIZES: { Size } = {
	{ Count = 1, Scale = NumberRange.new(1.6, 2.2), Spread = 0.2 },
	{ Count = 3, Scale = NumberRange.new(0.9, 1.3), Spread = 0.6 },
	{ Count = 8, Scale = NumberRange.new(0.3, 0.6), Spread = 1 },
}

local ClusterScatter = {}

function ClusterScatter.Place(options: Options): { Model }
	local random = Random.new(options.Seed or os.time())
	local buryFraction = options.BuryFraction or 0.2

	local ignore = table.clone(options.Ignore or {})
	table.insert(ignore, options.Parent)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore

	local placed: { Model } = {}
	for _, size in SIZES do
		for _ = 1, size.Count do
			local angle = random:NextNumber(0, math.pi * 2)
			local distance = math.sqrt(random:NextNumber()) * options.Radius * size.Spread
			local point = options.Center + Vector3.new(math.cos(angle) * distance, 0, math.sin(angle) * distance)

			local hit = workspace:Raycast(point + Vector3.new(0, 200, 0), Vector3.new(0, -400, 0), params)
			if hit then
				local template = options.Templates[random:NextInteger(1, #options.Templates)]
				local prop = template:Clone()
				prop:ScaleTo(random:NextNumber(size.Scale.Min, size.Scale.Max))

				local _, extents = prop:GetBoundingBox()
				local sink = extents.Y * buryFraction
				local lean = math.rad(random:NextNumber(-8, 8))
				prop:PivotTo(
					CFrame.new(hit.Position - Vector3.new(0, sink, 0))
						* CFrame.Angles(lean, random:NextNumber(0, math.pi * 2), lean * random:NextNumber(-1, 1))
				)
				prop.Parent = options.Parent
				table.insert(placed, prop)
			end
		end
	end
	return placed
end

return ClusterScatter
