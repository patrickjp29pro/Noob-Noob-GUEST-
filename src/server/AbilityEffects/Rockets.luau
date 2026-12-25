--!strict
-- Zigzag: three small rockets in a spread. Fast, low arc, stopped by walls.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Systems = script.Parent.Parent.Systems
local Arena = require(Systems.Arena)
local Combat = require(Systems.Combat)
local Abilities = require(ReplicatedStorage.Shared.Abilities)
local Projectile = require(script.Parent.Projectile)

local RADIUS = 3.5
local SPEED = 70
local SPREAD = 4

local Rockets = {}

local function makeRocket(): Part
	local rocket = Instance.new("Part")
	rocket.Name = "Rocket"
	rocket.Size = Vector3.new(0.8, 0.8, 2.4)
	rocket.BrickColor = BrickColor.new("Bright red")
	rocket.Material = Enum.Material.Plastic

	local meshId = Abilities.Meshes.RocketMeshId
	if meshId then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.FileMesh
		mesh.MeshId = meshId
		mesh.TextureId = Abilities.Meshes.RocketTextureId or ""
		mesh.Parent = rocket
	end

	local fire = Instance.new("Fire")
	fire.Size = 2
	fire.Heat = 0
	fire.Parent = rocket
	return rocket
end

function Rockets.cast(team: Arena.Team, target: Vector3)
	for i, offset in { -SPREAD, 0, SPREAD } do
		task.delay((i - 1) * 0.15, function()
			local aim = Arena.clampToHalf(team, target + Vector3.new(offset, 0, 0), false)
			local from = Arena.launchPoint(team) - Vector3.new(0, 4, 0)
			local rocket = makeRocket()
			Projectile.launch({
				part = rocket,
				from = from,
				to = aim,
				duration = (aim - from).Magnitude / SPEED,
				arcHeight = 9, -- clears the middle barrier
				faceVelocity = true,
				onHit = function(position: Vector3)
					rocket:Destroy()
					Combat.explode(position, RADIUS)
				end,
			})
		end)
	end
end

return Rockets
