--!strict
-- world audit: paste into the studio mcp execute_luau in edit mode after any generated or swarm-built pass.
-- measures the world instead of trusting memory of what was built, and returns one summary line plus the
-- first problems with full names. edit the tags and numbers per game.
--   floating:  models in GROUNDED_FOLDERS (and parts tagged "Grounded") with nothing under them
--   paths:     collidable parts in the clearance box above parts tagged "Path" (roads, trails, bridges)
--   terrain:   terrain poking up through "Path" parts
--   spawns:    collidable parts in the clearance box of SpawnLocations and parts tagged "Spawn" or "VehicleSpawn"
--   z-fight:   block parts with a coplanar face that overlaps another part's face (block shapes only)

local CollectionService = game:GetService("CollectionService")

local GROUNDED_FOLDERS: { Instance } = { workspace:FindFirstChild("Props") or workspace }
local GROUND_GAP = 1 -- studs below a model's bottom that must hold something
local PATH_CLEARANCE = 10 -- studs above a path that must be free of collidable parts
local SAMPLE_STEP = 4 -- studs between terrain samples on a path
local SPAWN_BOX = Vector3.new(6, 8, 6)
local VEHICLE_SPAWN_BOX = Vector3.new(10, 8, 18)
local MAX_ZFIGHT_PARTS = 4000
local MAX_LISTED = 25

local problems: { string } = {}
local counts = { floating = 0, paths = 0, terrain = 0, spawns = 0, zfight = 0 }

local function report(kind: string, text: string)
	counts[kind] += 1
	if #problems < MAX_LISTED then
		table.insert(problems, `{kind}: {text}`)
	end
end

local function ignorable(part: BasePart): boolean
	return not part.CanCollide or part.Transparency >= 1 or CollectionService:HasTag(part, "Zone")
end

local function blockers(cframe: CFrame, size: Vector3, exclude: { Instance }): { BasePart }
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = exclude
	local found = {}
	for _, part in workspace:GetPartBoundsInBox(cframe, size, params) do
		if not ignorable(part) and part ~= workspace.Terrain then
			table.insert(found, part)
		end
	end
	return found
end

-- floating: a ray from just inside the bottom of each model must hit something within GROUND_GAP
local function checkGrounded(target: Instance)
	local cframe: CFrame, size: Vector3
	if target:IsA("Model") then
		cframe, size = target:GetBoundingBox()
	elseif target:IsA("BasePart") then
		cframe, size = target.CFrame, target.Size
	else
		return
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { target }
	local bottom = cframe.Position - Vector3.new(0, size.Y / 2 - 0.1, 0)
	if not workspace:Raycast(bottom, Vector3.new(0, -(GROUND_GAP + 0.1), 0), params) then
		report("floating", target:GetFullName())
	end
end

for _, folder in GROUNDED_FOLDERS do
	for _, child in folder:GetChildren() do
		if child:IsA("Model") then
			checkGrounded(child)
		end
	end
end
for _, inst in CollectionService:GetTagged("Grounded") do
	checkGrounded(inst)
end

-- paths: clearance box above each path, and terrain samples across its top surface
local paths: { BasePart } = {}
local pathExclude: { Instance } = {}
for _, inst in CollectionService:GetTagged("Path") do
	if inst:IsA("BasePart") then
		table.insert(paths, inst)
		table.insert(pathExclude, inst)
	end
end
for _, path in paths do
	local top = path.CFrame * CFrame.new(0, path.Size.Y / 2 + PATH_CLEARANCE / 2 + 0.05, 0)
	local box = Vector3.new(path.Size.X, PATH_CLEARANCE, path.Size.Z)
	for _, part in blockers(top, box, pathExclude) do
		report("paths", `{part:GetFullName()} blocks {path:GetFullName()}`)
	end

	local terrainOnly = RaycastParams.new()
	terrainOnly.FilterType = Enum.RaycastFilterType.Include
	terrainOnly.FilterDescendantsInstances = { workspace.Terrain }
	local hits = 0
	for x = -path.Size.X / 2 + SAMPLE_STEP / 2, path.Size.X / 2, SAMPLE_STEP do
		for z = -path.Size.Z / 2 + SAMPLE_STEP / 2, path.Size.Z / 2, SAMPLE_STEP do
			local surface = path.CFrame:PointToWorldSpace(Vector3.new(x, path.Size.Y / 2, z))
			local up = path.CFrame.UpVector
			if workspace:Raycast(surface + up * 6, -up * 5.95, terrainOnly) then
				hits += 1
			end
		end
	end
	if hits > 0 then
		report("terrain", `{hits} spots of terrain above {path:GetFullName()}`)
	end
end

-- spawns: a free box above every spawn point
local function checkSpawn(part: BasePart, box: Vector3)
	local above = part.CFrame * CFrame.new(0, part.Size.Y / 2 + box.Y / 2 + 0.05, 0)
	for _, other in blockers(above, box, { part }) do
		report("spawns", `{other:GetFullName()} inside {part:GetFullName()}`)
	end
end
for _, inst in workspace:GetDescendants() do
	if inst:IsA("SpawnLocation") then
		checkSpawn(inst, SPAWN_BOX)
	end
end
for _, inst in CollectionService:GetTagged("Spawn") do
	if inst:IsA("BasePart") then
		checkSpawn(inst, SPAWN_BOX)
	end
end
for _, inst in CollectionService:GetTagged("VehicleSpawn") do
	if inst:IsA("BasePart") then
		checkSpawn(inst, VEHICLE_SPAWN_BOX)
	end
end

-- z-fighting: for each face of a visible block, look for another block with a face on the same plane
local FACES = { Vector3.xAxis, -Vector3.xAxis, Vector3.yAxis, -Vector3.yAxis, Vector3.zAxis, -Vector3.zAxis }

local function isBlock(part: BasePart): boolean
	return part:IsA("Part") and part.Shape == Enum.PartType.Block and part.Transparency < 1
end

local function sharesPlane(other: BasePart, point: Vector3, normal: Vector3): boolean
	for _, axis in FACES do
		local n = other.CFrame:VectorToWorldSpace(axis)
		if n:Dot(normal) > 0.999 then
			local center = other.CFrame:PointToWorldSpace(axis * other.Size / 2)
			return math.abs((center - point):Dot(normal)) < 0.01
		end
	end
	return false
end

local seen: { [BasePart]: boolean } = {}
local checked = 0
for _, inst in workspace:GetDescendants() do
	if checked >= MAX_ZFIGHT_PARTS then
		break
	end
	if inst:IsA("BasePart") and isBlock(inst) then
		checked += 1
		seen[inst] = true
		local params = OverlapParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { inst }
		for _, axis in FACES do
			local normal = inst.CFrame:VectorToWorldSpace(axis)
			local point = inst.CFrame:PointToWorldSpace(axis * inst.Size / 2)
			local flat = (Vector3.one - Vector3.new(math.abs(axis.X), math.abs(axis.Y), math.abs(axis.Z))) * inst.Size * 0.9
			local slab = flat + Vector3.new(math.abs(axis.X), math.abs(axis.Y), math.abs(axis.Z)) * 0.02
			local faceFrame = CFrame.fromMatrix(point, inst.CFrame.XVector, inst.CFrame.YVector, inst.CFrame.ZVector)
			for _, other in workspace:GetPartBoundsInBox(faceFrame, slab, params) do
				if not seen[other] and isBlock(other) and sharesPlane(other, point, normal) then
					report("zfight", `{inst:GetFullName()} and {other:GetFullName()}`)
				end
			end
		end
	end
end

local summary = string.format(
	"WORLD floating=%d paths=%d terrain=%d spawns=%d zfight=%d (zfight checked %d blocks)",
	counts.floating,
	counts.paths,
	counts.terrain,
	counts.spawns,
	counts.zfight,
	checked
)
return summary .. (if #problems > 0 then "\n" .. table.concat(problems, "\n") else "")
