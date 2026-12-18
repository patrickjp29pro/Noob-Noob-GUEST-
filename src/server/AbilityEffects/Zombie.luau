--!strict
-- Triangle: a retro zombie drops onto the enemy side and shuffles toward the
-- nearest enemy peep, arms out. Walls slow it down; explosions finish it.

local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Systems = script.Parent.Parent.Systems
local Arena = require(Systems.Arena)
local Combat = require(Systems.Combat)
local Peeps = require(Systems.Peeps)
local RetroStyle = require(ReplicatedStorage.Shared.RetroStyle)
local BrickWall = require(script.Parent.BrickWall)

local SPEED = 7
local LIFETIME = 14
local MAX_KILLS = 3
local REACH = 2.6
local DROP_HEIGHT = 25
local CHEW_TIME = 1.2 -- seconds pushing on a brick before it comes loose

local Zombie = {}

local function part(name: string, size: Vector3, color: string, offset: CFrame, root: Part?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size
	p.BrickColor = BrickColor.new(color)
	p.Anchored = root == nil
	p.CanCollide = false
	p.Material = Enum.Material.Plastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if root then
		p.CFrame = root.CFrame * offset
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = root
		weld.Part1 = p
		weld.Parent = p
	end
	return p
end

local function build(at: CFrame): Model
	local model = Instance.new("Model")
	model.Name = "Zombie"
	local torso = part("Torso", Vector3.new(2, 2, 1), "Reddish brown", CFrame.identity, nil)
	torso.CFrame = at
	torso.Parent = model
	model.PrimaryPart = torso

	local head = part("Head", Vector3.new(2, 1, 1), "Bright green", CFrame.new(0, 1.5, 0), torso)
	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.new(1.25, 1.25, 1.25)
	mesh.Parent = head
	local face = Instance.new("Decal")
	face.Texture = "rbxasset://textures/face.png"
	face.Parent = head
	head.Parent = model

	-- Arms straight out in front: the classic zombie pose.
	for _, x in { -1.5, 1.5 } do
		local arm = part("Arm", Vector3.new(1, 1, 2), "Bright green", CFrame.new(x, 0.5, -1), torso)
		arm.Parent = model
	end
	for _, x in { -0.5, 0.5 } do
		local leg =
			part("Leg", Vector3.new(1, 2, 1), "Dark stone grey", CFrame.new(x, -2, 0), torso)
		leg.Parent = model
	end
	for _, child in model:GetDescendants() do
		if child:IsA("BasePart") then
			RetroStyle.applyToPart(child)
			child.TopSurface = Enum.SurfaceType.Smooth
			child.BottomSurface = Enum.SurfaceType.Smooth
		end
	end
	return model
end

function Zombie.cast(team: Arena.Team, target: Vector3)
	local enemy = Arena.enemyOf(team)
	local groundY = Arena.FloorY + 3 -- torso centre height when standing
	local facing = CFrame.lookAt(Vector3.zero, Vector3.new(Arena.towardEnemy(team), 0, 0))
	local model = build(CFrame.new(target.X, groundY + DROP_HEIGHT, target.Z) * facing.Rotation)
	model.Parent = Arena.Effects

	local torso = model.PrimaryPart :: Part
	local wallParams = RaycastParams.new()
	wallParams.FilterType = Enum.RaycastFilterType.Include
	wallParams.FilterDescendantsInstances = if Arena.Walls then { Arena.Walls } else {}

	local spawnedAt = os.clock()
	local kills = 0
	local chewing = 0
	local dead = false
	local connection: RBXScriptConnection

	local hazard: Combat.Hazard
	local function destroy()
		if dead then
			return
		end
		dead = true
		connection:Disconnect()
		Combat.removeHazard(hazard)
		model:Destroy()
	end
	hazard = {
		getPosition = function()
			return torso.Position
		end,
		destroy = destroy,
	}
	Combat.addHazard(hazard)

	connection = RunService.Heartbeat:Connect(function(dt: number)
		if not model.Parent then
			destroy()
			return
		end
		if os.clock() - spawnedAt > LIFETIME or kills >= MAX_KILLS then
			destroy()
			return
		end

		local position = torso.Position
		-- Falling in from the sky.
		if position.Y > groundY + 0.05 then
			local y = math.max(groundY, position.Y - 60 * dt)
			model:PivotTo(CFrame.new(position.X, y, position.Z) * torso.CFrame.Rotation)
			return
		end

		local goal = Peeps.nearest(enemy, position)
		if not goal then
			return
		end
		local flat = Vector3.new(goal.X - position.X, 0, 0)
		if flat.Magnitude <= REACH then
			kills += Peeps.killWithin(position, REACH + 0.5, enemy)
			return
		end

		local direction = flat.Unit
		local step = direction * math.min(SPEED * dt, flat.Magnitude)
		-- Bump into walls: stop and chew on the brick until it comes loose.
		local hit =
			workspace:Raycast(position - Vector3.new(0, 1.5, 0), direction * 1.8, wallParams)
		if hit and hit.Instance:IsA("BasePart") then
			step = Vector3.zero
			chewing += dt
			if chewing >= CHEW_TIME then
				chewing = 0
				BrickWall.loosen(hit.Instance, direction * 20 + Vector3.new(0, 10, 0))
			end
		else
			chewing = 0
		end
		local nextPosition = position + step
		model:PivotTo(CFrame.lookAt(nextPosition, nextPosition + direction))
	end)
end

return Zombie
