--!strict
-- Shared combat helpers: explosions and the list of things explosions can kill
-- besides peeps (zombies, for now).

local Debris = game:GetService("Debris")

local Arena = require(script.Parent.Arena)
local Peeps = require(script.Parent.Peeps)

export type Hazard = {
	getPosition: () -> Vector3,
	destroy: () -> (),
}

local Combat = {}

local hazards: { [Hazard]: true } = {}

function Combat.addHazard(hazard: Hazard)
	hazards[hazard] = true
end

function Combat.removeHazard(hazard: Hazard)
	hazards[hazard] = nil
end

function Combat.clearHazards()
	for hazard in hazards do
		hazard.destroy()
	end
	table.clear(hazards)
end

-- A classic Roblox explosion: visual blast plus our own kill radius, so the
-- result does not depend on physics luck.
function Combat.explode(position: Vector3, radius: number)
	local explosion = Instance.new("Explosion")
	explosion.Position = position
	explosion.BlastRadius = radius
	explosion.BlastPressure = 120000
	explosion.DestroyJointRadiusPercent = 0
	explosion.ExplosionType = Enum.ExplosionType.NoCraters
	explosion.Parent = Arena.Effects or workspace
	Debris:AddItem(explosion, 2)

	Peeps.killWithin(position, radius)

	-- Knock wall bricks loose; the blast then throws them about.
	local walls = Arena.Walls
	if walls then
		for _, brick in walls:GetDescendants() do
			if brick:IsA("BasePart") and brick.Anchored then
				local offset = brick.Position - position
				if offset.Magnitude <= radius then
					brick.Anchored = false
					brick:SetNetworkOwner(nil)
					local away = Vector3.new(offset.X, math.abs(offset.Y) + 2, 0)
					brick:ApplyImpulse(away.Unit * brick.AssemblyMass * 30)
				end
			end
		end
	end

	for hazard in hazards do
		if (hazard.getPosition() - position).Magnitude <= radius then
			hazards[hazard] = nil
			hazard.destroy()
		end
	end
end

return Combat
