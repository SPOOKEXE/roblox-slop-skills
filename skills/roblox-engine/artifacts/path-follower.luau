--!strict
-- PathFollower (ModuleScript, server): npc navigation with PathfindingService. computes a path, walks it waypoint by
-- waypoint, jumps on Jump waypoints, recomputes when the path ahead is blocked or the npc stops making progress,
-- and gives up with a reason instead of hanging.
--
-- usage (server, npc root owned by the server):
--   npc.HumanoidRootPart:SetNetworkOwner(nil)
--   local follower = PathFollower.new(npc.Humanoid, npc.HumanoidRootPart, { AgentRadius = 2, AgentHeight = 5 })
--   local ok, reason = follower.MoveTo(targetPosition) -- yields until arrived or failed
--   follower.Stop() -- cancels a running MoveTo (it returns false, "Cancelled")
-- reasons: "Arrived", "NoPath", "Stuck", "Died", "Cancelled", "Timeout"

local PathfindingService = game:GetService("PathfindingService")

local ARRIVE_DISTANCE = 2 -- horizontal studs from a waypoint that count as reached
local STUCK_TIME = 1 -- seconds without progress before recomputing
local STUCK_PROGRESS = 0.5 -- studs that count as progress within STUCK_TIME
local MAX_RECOMPUTES = 4 -- per MoveTo call, then give up as "Stuck"
local REISSUE_TIME = 6 -- Humanoid:MoveTo gives up after 8s, so long legs re-issue it
local DEFAULT_TIMEOUT = 30

export type Options = { Timeout: number? }

export type PathFollower = {
	MoveTo: (goal: Vector3, options: Options?) -> (boolean, string),
	Stop: () -> (),
}

local function flatDistance(a: Vector3, b: Vector3): number
	return Vector2.new(a.X - b.X, a.Z - b.Z).Magnitude
end

local PathFollower = {}

-- agentParameters: AgentRadius, AgentHeight, AgentCanJump, AgentCanClimb, WaypointSpacing, Costs
function PathFollower.new(humanoid: Humanoid, root: BasePart, agentParameters: { [string]: any }?): PathFollower
	local path = PathfindingService:CreatePath(agentParameters)
	local run = 0 -- bumped by every MoveTo and Stop. a loop whose run is stale exits

	local function compute(goal: Vector3): { PathWaypoint }?
		local ok = pcall(path.ComputeAsync, path, root.Position, goal)
		if not ok or path.Status ~= Enum.PathStatus.Success then
			return nil
		end
		return path:GetWaypoints()
	end

	local function moveTo(goal: Vector3, options: Options?): (boolean, string)
		run += 1
		local myRun = run
		local deadline = os.clock() + (options and options.Timeout or DEFAULT_TIMEOUT)

		local waypoints = compute(goal)
		if not waypoints then
			return false, "NoPath"
		end
		if myRun ~= run then
			return false, "Cancelled"
		end

		local index = 2 -- waypoint 1 is the start position
		local blockedAhead = false
		local blockedConnection = path.Blocked:Connect(function(blockedIndex: number)
			if blockedIndex >= index then
				blockedAhead = true
			end
		end)

		local recomputes = 0
		local lastProgressAt = os.clock()
		local lastProgressPosition = root.Position
		local issuedAt = -math.huge

		local function finish(ok: boolean, reason: string): (boolean, string)
			blockedConnection:Disconnect()
			if myRun == run then
				humanoid:MoveTo(root.Position) -- stop walking toward the last waypoint
			end
			return ok, reason
		end

		while true do
			if myRun ~= run then
				return finish(false, "Cancelled")
			end
			if humanoid.Health <= 0 or not root:IsDescendantOf(workspace) then
				return finish(false, "Died")
			end
			if os.clock() > deadline then
				return finish(false, "Timeout")
			end

			local now = os.clock()
			local position = root.Position
			if (position - lastProgressPosition).Magnitude >= STUCK_PROGRESS then
				lastProgressAt = now
				lastProgressPosition = position
			end

			if blockedAhead or now - lastProgressAt > STUCK_TIME then
				recomputes += 1
				if recomputes > MAX_RECOMPUTES then
					return finish(false, "Stuck")
				end
				local fresh = compute(goal)
				if myRun ~= run then
					return finish(false, "Cancelled")
				end
				if not fresh then
					return finish(false, "NoPath")
				end
				waypoints, index, blockedAhead = fresh, 2, false
				lastProgressAt, lastProgressPosition, issuedAt = os.clock(), root.Position, -math.huge
			end

			local waypoint = waypoints[index]
			if not waypoint then
				return finish(true, "Arrived")
			end

			if flatDistance(position, waypoint.Position) <= ARRIVE_DISTANCE then
				index += 1
				issuedAt = -math.huge
			elseif now - issuedAt > REISSUE_TIME then
				if waypoint.Action == Enum.PathWaypointAction.Jump then
					humanoid.Jump = true
				end
				humanoid:MoveTo(waypoint.Position)
				issuedAt = now
			end

			task.wait()
		end
	end

	local function stop()
		run += 1
		humanoid:MoveTo(root.Position)
	end

	return { MoveTo = moveTo, Stop = stop }
end

return PathFollower
