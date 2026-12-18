--!strict
-- The little hopping heads. Noob peeps are the players' team, Guest peeps are
-- the enemy NPC team. A team loses when all its peeps are gone.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")

local Arena = require(script.Parent.Arena)
local Hats = require(ReplicatedStorage.Shared.Hats)
local RetroStyle = require(ReplicatedStorage.Shared.RetroStyle)

type Team = Arena.Team

type Peep = {
	part: Part,
	team: Team,
	home: Vector3,
	nextHop: number,
	alive: boolean,
}

local Peeps = {}

local CLASSIC_FACE = "rbxasset://textures/face.png"
local rng = Random.new()
local peeps: { Peep } = {}
local died = Instance.new("BindableEvent")
Peeps.Died = died.Event -- (team: Team)

local function makeHead(team: Team, position: Vector3): Part
	local head = Instance.new("Part")
	head.Name = team .. "Peep"
	head.Size = Vector3.new(2, 1, 1)
	head.BrickColor = if team == "Guest"
		then RetroStyle.Colors.GuestHead
		else RetroStyle.Colors.NoobHead
	head.Material = Enum.Material.Plastic
	head.TopSurface = Enum.SurfaceType.Smooth
	head.BottomSurface = Enum.SurfaceType.Smooth
	head.CustomPhysicalProperties = PhysicalProperties.new(0.7, 0.4, 0.3)

	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.new(1.25, 1.25, 1.25)
	mesh.Parent = head

	local face = Instance.new("Decal")
	face.Name = "face"
	face.Texture = CLASSIC_FACE
	-- The head itself is turned to face the enemy, so the face goes on Front.
	face.Face = Enum.NormalId.Front
	face.Parent = head

	-- Where hats go later (cosmetics step).
	local hatAttachment = Instance.new("Attachment")
	hatAttachment.Name = "HatAttachment"
	hatAttachment.Position = Vector3.new(0, 0.6, 0)
	hatAttachment.Parent = head

	if team == "Guest" then
		-- The guest's black cap.
		local cap = Instance.new("Part")
		cap.Name = "GuestCap"
		cap.Size = Vector3.new(1.3, 0.4, 1.3)
		cap.BrickColor = RetroStyle.Colors.GuestBlack
		cap.Material = Enum.Material.Plastic
		cap.CanCollide = false
		cap.Massless = true
		cap.CFrame = CFrame.new(position + Vector3.new(0, 0.7, 0))
		local capMesh = Instance.new("SpecialMesh")
		capMesh.MeshType = Enum.MeshType.Sphere
		capMesh.Scale = Vector3.new(1, 0.8, 1)
		capMesh.Parent = cap
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = cap
		weld.Parent = cap
		cap.Parent = head
	end

	-- Keep the head upright while it hops, turned mostly toward the camera
	-- and a bit toward the enemy, so you see the face in the side view.
	local attachment = Instance.new("Attachment")
	attachment.Name = "AlignAttachment"
	attachment.Parent = head
	local align = Instance.new("AlignOrientation")
	align.Mode = Enum.OrientationAlignmentMode.OneAttachment
	align.Attachment0 = attachment
	-- The camera sits at +Z, so the face points mostly +Z.
	align.CFrame = CFrame.lookAt(Vector3.zero, Vector3.new(Arena.towardEnemy(team) * 0.6, 0, 1))
	align.MaxTorque = 1e6
	align.Responsiveness = 40
	align.Parent = head

	head.CFrame = CFrame.new(position + Vector3.new(0, 1, 0)) * align.CFrame.Rotation
	head:SetAttribute("Team", team)
	return head
end

-- hats[i] (optional) is worn by the i-th peep.
function Peeps.spawnTeam(team: Team, count: number, hats: { Hats.HatTemplate | false }?)
	local effects = Arena.Effects
	assert(effects, "Arena not built")
	for i = 1, count do
		local home = Arena.randomPointInHalf(team, rng)
		local part = makeHead(team, home)
		local hat = if hats then hats[i] else nil
		if hat then
			Hats.wear(part, hat)
		end
		part.Parent = effects
		part:SetNetworkOwner(nil)
		table.insert(peeps, {
			part = part,
			team = team,
			home = home,
			nextHop = os.clock() + rng:NextNumber(0, 1),
			alive = true,
		})
	end
end

local function kill(peep: Peep)
	if not peep.alive then
		return
	end
	peep.alive = false
	local part = peep.part
	local align = part:FindFirstChildOfClass("AlignOrientation")
	if align then
		align:Destroy()
	end
	if part.Parent then
		part.CanCollide = false
		part.AssemblyLinearVelocity = Vector3.new(rng:NextNumber(-10, 10), 45, 0)
		part.AssemblyAngularVelocity =
			Vector3.new(rng:NextNumber(-20, 20), rng:NextNumber(-20, 20), 0)
		Debris:AddItem(part, 2)
	end
	died:Fire(peep.team)
end

function Peeps.killWithin(position: Vector3, radius: number, onlyTeam: Team?): number
	local count = 0
	for _, peep in peeps do
		if peep.alive and (onlyTeam == nil or peep.team == onlyTeam) then
			if (peep.part.Position - position).Magnitude <= radius then
				kill(peep)
				count += 1
			end
		end
	end
	return count
end

function Peeps.alivePositions(team: Team): { Vector3 }
	local out = {}
	for _, peep in peeps do
		if peep.alive and peep.team == team then
			table.insert(out, peep.part.Position)
		end
	end
	return out
end

function Peeps.aliveCount(team: Team): number
	local n = 0
	for _, peep in peeps do
		if peep.alive and peep.team == team then
			n += 1
		end
	end
	return n
end

function Peeps.nearest(team: Team, from: Vector3): Vector3?
	local best: Vector3? = nil
	local bestDist = math.huge
	for _, peep in peeps do
		if peep.alive and peep.team == team then
			local d = (peep.part.Position - from).Magnitude
			if d < bestDist then
				bestDist = d
				best = peep.part.Position
			end
		end
	end
	return best
end

function Peeps.clear()
	for _, peep in peeps do
		peep.alive = false
		if peep.part.Parent then
			peep.part:Destroy()
		end
	end
	table.clear(peeps)
end

local function step()
	local now = os.clock()
	for _, peep in peeps do
		if not peep.alive then
			continue
		end
		local part = peep.part
		if not part.Parent or Arena.isOutOfBounds(part.Position) then
			kill(peep)
			continue
		end
		if now >= peep.nextHop then
			peep.nextHop = now + rng:NextNumber(0.6, 1.6)
			-- Wander around home along the line, nudged back if it drifts.
			local toHome = peep.home.X - part.Position.X
			local dx = toHome * 0.8 + rng:NextNumber(-6, 6)
			part.AssemblyLinearVelocity = Vector3.new(dx, rng:NextNumber(18, 26), 0)
		else
			-- Stay in the 2D slice.
			local v = part.AssemblyLinearVelocity
			if math.abs(v.Z) > 0.5 then
				part.AssemblyLinearVelocity = Vector3.new(v.X, v.Y, 0)
			end
		end
	end
end

function Peeps.start()
	RunService.Heartbeat:Connect(step)
end

return Peeps
