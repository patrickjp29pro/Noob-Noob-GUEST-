--!strict
-- Moves an anchored part along a curve each frame, raycasting between frames so
-- it stops on walls and floor. Used by bombs and rockets.

local RunService = game:GetService("RunService")

local Systems = script.Parent.Parent.Systems
local Arena = require(Systems.Arena)

local Projectile = {}

export type Options = {
	part: BasePart,
	from: Vector3,
	to: Vector3,
	duration: number,
	arcHeight: number,
	faceVelocity: boolean,
	onHit: (position: Vector3, hitWall: boolean) -> (),
}

function Projectile.launch(options: Options)
	local part = options.part
	part.Anchored = true
	part.CanCollide = false
	part.CFrame = CFrame.new(options.from)
	part.Parent = Arena.Effects

	local params = Arena.solidRaycastParams()
	local elapsed = 0
	local previous = options.from
	local connection: RBXScriptConnection
	connection = RunService.Heartbeat:Connect(function(dt: number)
		if not part.Parent then
			connection:Disconnect()
			return
		end
		elapsed += dt
		local t = math.min(elapsed / options.duration, 1)
		local position = options.from:Lerp(options.to, t)
			+ Vector3.new(0, options.arcHeight * 4 * t * (1 - t), 0)

		local delta = position - previous
		if delta.Magnitude > 1e-3 then
			local hit = workspace:Raycast(previous, delta, params)
			if hit then
				connection:Disconnect()
				part.CFrame = CFrame.new(hit.Position)
				local walls = Arena.Walls
				options.onHit(hit.Position, walls ~= nil and hit.Instance:IsDescendantOf(walls))
				return
			end
			if options.faceVelocity then
				part.CFrame = CFrame.lookAt(position, position + delta)
			else
				part.CFrame = CFrame.new(position)
			end
		end
		previous = position

		if t >= 1 then
			connection:Disconnect()
			options.onHit(position, false)
		end
	end)
end

return Projectile
