--!strict
-- TerrainHeightfield (ModuleScript, run in edit mode or once on the server): rolling terrain from layered noise,
-- written in 64-stud column chunks with WriteVoxels so it never hits the voxel limit or freezes studio.
-- materials follow the nature rules: sand at the waterline, grass on gentle slopes, rock on steep faces and
-- under the topsoil, snow on peaks. water fills empty voxels below WaterLevel.
-- same Seed, same terrain. it overwrites all terrain inside its box. sculpt focal areas by hand afterwards,
-- then scatter props with cluster-scatter.
--
-- usage:
--   TerrainHeightfield.Generate({ Center = Vector3.zero, SizeX = 512, SizeZ = 512, Seed = 7, Amplitude = 70 })

export type Options = {
	Center: Vector3,
	SizeX: number, -- studs
	SizeZ: number,
	Seed: number?,
	Floor: number?, -- lowest surface height
	Amplitude: number?, -- height from floor to the highest peaks
	Scale: number?, -- studs per noise feature. larger = broader hills
	WaterLevel: number?, -- nil = no water
}

local VOXEL = 4
local CHUNK = 64 -- studs per chunk side (16 x 16 columns)
local OCTAVES = 4
local STEEP = 1.0 -- rise over run above which a column is bare rock (45 degrees)
local TOPSOIL = 8 -- studs of ground under grass before rock

local TerrainHeightfield = {}

local function snap(value: number): number
	return math.floor(value / VOXEL + 0.5) * VOXEL
end

local function surfaceHeight(x: number, z: number, o: Options): number
	local seed = o.Seed or 0
	local scale = o.Scale or 160
	local total, amplitude, frequency, range = 0, 1, 1 / scale, 0
	for _ = 1, OCTAVES do
		total += math.noise(x * frequency + seed, z * frequency - seed, seed * 0.37) * amplitude
		range += amplitude
		amplitude *= 0.5
		frequency *= 2
	end
	-- noise sits mostly inside -0.5..0.5. map to 0..1, then bend so valleys widen and peaks sharpen.
	local t = math.clamp(total / range + 0.5, 0, 1)
	return (o.Floor or 0) + (o.Amplitude or 60) * t ^ 1.6
end

local function surfaceMaterial(y: number, surface: number, slope: number, o: Options): Enum.Material
	local floor, amplitude = o.Floor or 0, o.Amplitude or 60
	if surface - y > TOPSOIL or slope > STEEP then
		return Enum.Material.Rock
	elseif surface - y > VOXEL then
		return Enum.Material.Ground
	elseif o.WaterLevel and surface < o.WaterLevel + 3 then
		return Enum.Material.Sand
	elseif surface > floor + amplitude * 0.85 then
		return Enum.Material.Snow
	end
	return Enum.Material.Grass
end

local function writeChunk(terrain: Terrain, minX: number, minZ: number, o: Options)
	local floor = o.Floor or 0
	local top = math.max(floor + (o.Amplitude or 60), o.WaterLevel or -math.huge)
	local minY = snap(floor - TOPSOIL * 2)
	local maxY = snap(top) + VOXEL
	local region = Region3.new(Vector3.new(minX, minY, minZ), Vector3.new(minX + CHUNK, maxY, minZ + CHUNK))

	local materials: { { { Enum.Material } } } = {}
	local occupancy: { { { number } } } = {}
	local columns = CHUNK // VOXEL
	local layers = (maxY - minY) // VOXEL

	for ix = 1, columns do
		materials[ix], occupancy[ix] = {}, {}
		local x = minX + (ix - 0.5) * VOXEL
		for iy = 1, layers do
			materials[ix][iy], occupancy[ix][iy] = {}, {}
		end
		for iz = 1, columns do
			local z = minZ + (iz - 0.5) * VOXEL
			local surface = surfaceHeight(x, z, o)
			local slope = math.max(
				math.abs(surfaceHeight(x + VOXEL, z, o) - surfaceHeight(x - VOXEL, z, o)),
				math.abs(surfaceHeight(x, z + VOXEL, o) - surfaceHeight(x, z - VOXEL, o))
			) / (2 * VOXEL)

			for iy = 1, layers do
				local bottom = minY + (iy - 1) * VOXEL
				-- partial occupancy on the surface voxel is what makes smooth terrain smooth
				local fill = math.clamp((surface - bottom) / VOXEL, 0, 1)
				local material, amount = Enum.Material.Air, 0
				if fill > 0 then
					material, amount = surfaceMaterial(bottom + VOXEL / 2, surface, slope, o), fill
				elseif o.WaterLevel and bottom < o.WaterLevel then
					material, amount = Enum.Material.Water, 1
				end
				materials[ix][iy][iz] = material
				occupancy[ix][iy][iz] = amount
			end
		end
	end

	terrain:WriteVoxels(region, VOXEL, materials, occupancy)
end

function TerrainHeightfield.Generate(o: Options)
	local terrain = workspace.Terrain
	local startX = snap(o.Center.X - o.SizeX / 2)
	local startZ = snap(o.Center.Z - o.SizeZ / 2)
	for minX = startX, startX + o.SizeX - 1, CHUNK do
		for minZ = startZ, startZ + o.SizeZ - 1, CHUNK do
			writeChunk(terrain, minX, minZ, o)
			task.wait() -- one chunk per frame keeps studio responsive
		end
	end
end

return TerrainHeightfield
