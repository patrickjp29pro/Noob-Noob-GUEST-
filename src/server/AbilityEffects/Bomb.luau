--!strict
-- Circle: a classic ticking bomb lobbed onto the enemy side.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Systems = script.Parent.Parent.Systems
local Arena = require(Systems.Arena)
local Combat = require(Systems.Combat)
local Abilities = require(ReplicatedStorage.Shared.Abilities)
local Projectile = require(script.Parent.Projectile)

local RADIUS = 9
local FUSE_AFTER_LANDING = 1

local Bomb = {}

local function makeBomb(): Part
	local bomb = Instance.new("Part")
	bomb.Name = "Bomb"
	bomb.Shape = Enum.PartType.Ball
	bomb.Size = Vector3.new(2, 2, 2)
	bomb.BrickColor = BrickColor.new("Really black")
	bomb.Material = Enum.Material.Plastic

	local meshId = Abilities.Meshes.BombMeshId
	if meshId then
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.FileMesh
		mesh.MeshId = meshId
		mesh.TextureId = Abilities.Meshes.BombTextureId or ""
		mesh.Parent = bomb
	end

	local sparkles = Instance.new("Sparkles")
	sparkles.SparkleColor = Color3.fromRGB(255, 200, 0)
	sparkles.Parent = bomb
	return bomb
end

function Bomb.cast(team: Arena.Team, target: Vector3)
	local bomb = makeBomb()
	Projectile.launch({
		part = bomb,
		from = Arena.launchPoint(team, target.X),
		to = target + Vector3.new(0, 1, 0),
		duration = 1.5,
		arcHeight = 18,
		faceVelocity = false,
		onHit = function(position: Vector3, hitWall: boolean)
			if hitWall then
				bomb:Destroy()
				Combat.explode(position, RADIUS * 0.7)
				return
			end
			task.delay(FUSE_AFTER_LANDING, function()
				if bomb.Parent then
					local at = bomb.Position
					bomb:Destroy()
					Combat.explode(at, RADIUS)
				end
			end)
		end,
	})
end

return Bomb
