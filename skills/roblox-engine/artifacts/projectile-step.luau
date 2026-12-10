--!strict
-- ProjectileStep: raycast-stepped ballistic projectiles with no parts. each step casts from the last position to
-- the next one, so fast shots never tunnel through thin walls. the same pure Step runs on server and client:
-- the server simulates for hits, clients simulate the same launch data for visuals.
--
-- usage:
--   local params = RaycastParams.new()
--   params.FilterType = Enum.RaycastFilterType.Exclude
--   params.FilterDescendantsInstances = { shooterCharacter }
--   local shot = ProjectileStep.new(origin, direction.Unit * 300, { Params = params, Lifetime = 3 })
--   local hits = ProjectileStep.RunAll({ shot }, dt) -- call from Heartbeat, or keep your own list
--   for _, hit in hits do ... hit.Projectile, hit.Result ... end
-- render: move a cosmetic part or beam to shot.Position on the client each PreRender.

export type Projectile = {
	Position: Vector3,
	Velocity: Vector3,
	Acceleration: Vector3, -- gravity plus any wind; default is workspace gravity
	Age: number,
	Lifetime: number,
	Params: RaycastParams,
	Dead: boolean,
	-- return true to stop on this hit (default). return false to pass through (glass, foliage)
	ShouldStop: ((projectile: Projectile, result: RaycastResult) -> boolean)?,
}

export type Hit = { Projectile: Projectile, Result: RaycastResult }

export type Config = {
	Params: RaycastParams?,
	Lifetime: number?,
	Acceleration: Vector3?,
	ShouldStop: ((projectile: Projectile, result: RaycastResult) -> boolean)?,
}

local MAX_PASS_THROUGH = 4 -- surfaces a projectile may pass through in one step

local ProjectileStep = {}

function ProjectileStep.new(origin: Vector3, velocity: Vector3, config: Config?): Projectile
	return {
		Position = origin,
		Velocity = velocity,
		Acceleration = config and config.Acceleration or Vector3.new(0, -workspace.Gravity, 0),
		Age = 0,
		Lifetime = config and config.Lifetime or 3,
		Params = config and config.Params or RaycastParams.new(), -- shared params are fine: Step never mutates them
		Dead = false,
		ShouldStop = config and config.ShouldStop,
	}
end

-- Step advances one projectile by dt. returns the stopping hit, or nil.
function ProjectileStep.Step(projectile: Projectile, dt: number): RaycastResult?
	if projectile.Dead then
		return nil
	end
	projectile.Age += dt
	if projectile.Age >= projectile.Lifetime then
		projectile.Dead = true
		return nil
	end

	-- exact constant-acceleration motion for this step
	local from = projectile.Position
	local to = from + projectile.Velocity * dt + projectile.Acceleration * (0.5 * dt * dt)
	projectile.Velocity += projectile.Acceleration * dt

	local direction = (to - from).Unit
	for _ = 1, MAX_PASS_THROUGH do
		local result = workspace:Raycast(from, to - from, projectile.Params)
		if not result then
			break
		end
		local stop = projectile.ShouldStop == nil or projectile.ShouldStop(projectile, result)
		if stop then
			projectile.Position = result.Position
			projectile.Dead = true
			return result
		end
		-- pass through: restart just past the surface. a ray that starts inside a part does not hit that part
		from = result.Position + direction * 0.01
	end

	projectile.Position = to
	return nil
end

-- RunAll steps every projectile in the list, removes dead ones in place, and returns the stopping hits.
function ProjectileStep.RunAll(projectiles: { Projectile }, dt: number): { Hit }
	local hits: { Hit } = {}
	local index = 1
	while index <= #projectiles do
		local projectile = projectiles[index]
		local result = ProjectileStep.Step(projectile, dt)
		if result then
			table.insert(hits, { Projectile = projectile, Result = result })
		end
		if projectile.Dead then
			-- swap remove: order does not matter
			projectiles[index] = projectiles[#projectiles]
			projectiles[#projectiles] = nil
		else
			index += 1
		end
	end
	return hits
end

return ProjectileStep
