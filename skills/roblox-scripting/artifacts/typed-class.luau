--!strict
-- Turret: typed class pattern. one metatable, the instance type derived from setmetatable,
-- explicit self on every method, private state behind the public type, one Destroy that cleans up.
-- copy the shape, not the turret.

local RunService = game:GetService("RunService")

local Turret = {}
Turret.__index = Turret

type Fields = {
	Model: Model,
	Range: number,
	Target: Model?,
	_connection: RBXScriptConnection?,
}

export type Turret = typeof(setmetatable({} :: Fields, Turret))

-- frozen defaults: shared by every turret, edited by no one
local DEFAULTS = table.freeze({
	Range = 60,
})

function Turret.new(model: Model, range: number?): Turret
	local self = setmetatable({
		Model = model,
		Range = range or DEFAULTS.Range,
		Target = nil,
		_connection = nil,
	} :: Fields, Turret)
	return self
end

function Turret.SetTarget(self: Turret, target: Model?)
	if target and (target:GetPivot().Position - self.Model:GetPivot().Position).Magnitude > self.Range then
		target = nil
	end
	self.Target = target
end

-- starts aiming every frame. safe to call twice.
function Turret.Start(self: Turret)
	if self._connection then
		return
	end
	self._connection = RunService.Heartbeat:Connect(function()
		local target = self.Target
		if not target or not target.Parent then
			return
		end
		local from = self.Model:GetPivot().Position
		self.Model:PivotTo(CFrame.lookAt(from, target:GetPivot().Position))
	end)
end

function Turret.Destroy(self: Turret)
	if self._connection then
		self._connection:Disconnect()
		self._connection = nil
	end
	self.Target = nil
end

return Turret
