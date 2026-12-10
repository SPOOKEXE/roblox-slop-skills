--!strict
-- HitClaim: pure check of a client-claimed melee hit against the server's own view.
-- the client sweeps what it sees and sends the victims it hit. the server re-checks each victim here, using
-- server-side positions and a ping slack, then sends accepted hits through the one shared hit resolver.
-- (hitboxes built on the server from a lagging copy of a client-moved character miss moving targets.)
--
-- server usage, per claimed victim:
--   local slack = math.min(player:GetNetworkPing(), 0.3)
--   local ok, reason = HitClaim.Check({ ..., Slack = slack })
--   then cap hits per victim and distinct victims per action, then ResolveHit(attacker, victim, spec)

export type Check = {
	Elapsed: number, -- seconds since the server saw the attack start
	Startup: number, -- seconds before the hit window opens
	Active: number, -- seconds the hit window stays open
	Reach: number, -- forward reach of the attack
	Box: Vector3, -- hit box size (X width, Y height, Z depth)
	Lunge: number, -- extra distance the attack moves the attacker
	AttackerPosition: Vector3,
	AttackerLook: Vector3,
	VictimPosition: Vector3,
	Slack: number?, -- extra seconds allowed for latency
}

local EARLY = 0.06
local LATE = 0.2
local REACH_SLACK = 4
local VERTICAL_SLACK = 6

local HitClaim = {}

function HitClaim.Check(c: Check): (boolean, string)
	if c.Elapsed < c.Startup - EARLY then
		return false, "BeforeActive"
	end
	if c.Elapsed > c.Startup + c.Active + LATE + (c.Slack or 0) then
		return false, "AfterActive"
	end

	local offset = c.VictimPosition - c.AttackerPosition
	local planar = Vector3.new(offset.X, 0, offset.Z)
	local distance = planar.Magnitude
	if distance > c.Reach + c.Box.Z * 0.5 + c.Lunge + REACH_SLACK then
		return false, "OutOfReach"
	end
	if math.abs(offset.Y) > c.Box.Y + REACH_SLACK + VERTICAL_SLACK then
		return false, "OutOfReachVertical"
	end

	local look = Vector3.new(c.AttackerLook.X, 0, c.AttackerLook.Z)
	local beyondSideReach = distance > c.Box.X * 0.5 + 2
	if beyondSideReach and look.Magnitude > 0.01 and planar.Unit:Dot(look.Unit) < -0.2 then
		return false, "Behind"
	end

	return true, ""
end

return HitClaim
