--!strict
-- The little hopping heads. Noob peeps are the players' team, Guest peeps are
-- the enemy NPC team. A team loses when all its peeps are gone.
--
-- Peeps don't use physics. The server plans each hop and stores it on the
-- peep as attributes (see PeepMotion); clients animate it smoothly with squash
-- and stretch, and the server works out positions from the same maths.

local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Arena = require(script.Parent.Arena)
local Config = require(ReplicatedStorage.Shared.Config)
local Hats = require(ReplicatedStorage.Shared.Hats)
local PeepMotion = require(ReplicatedStorage.Shared.PeepMotion)
local RetroStyle = require(ReplicatedStorage.Shared.RetroStyle)

type Team = Arena.Team

type Peep = {
	part: Part,
	team: Team,
	home: number, -- x it likes to stay near
	hop: PeepMotion.Hop,
	nextHop: number, -- server time of the next take-off
	alive: boolean,
}

local Peeps = {}

local CLASSIC_FACE = "rbxasset://textures/face.png"
local TAG = "Peep"
local rng = Random.new()
local peeps: { Peep } = {}
local died = Instance.new("BindableEvent")
Peeps.Died = died.Event -- (team: Team)

local function now(): number
	return workspace:GetServerTimeNow()
end

local function makeHead(team: Team, x: number): Part
	local head = Instance.new("Part")
	head.Name = team .. "Peep"
	head.Size = Vector3.new(2, 1, 1)
	head.Anchored = true
	head.CanCollide = false
	head.CanTouch = false
	head.CanQuery = false
	head.BrickColor = if team == "Guest"
		then RetroStyle.Colors.GuestHead
		else RetroStyle.Colors.NoobHead
	head.Material = Enum.Material.Plastic
	head.TopSurface = Enum.SurfaceType.Smooth
	head.BottomSurface = Enum.SurfaceType.Smooth

	local mesh = Instance.new("SpecialMesh")
	mesh.MeshType = Enum.MeshType.Head
	mesh.Scale = Vector3.new(1.25, 1.25, 1.25)
	mesh.Parent = head

	local face = Instance.new("Decal")
	face.Name = "face"
	face.Texture = CLASSIC_FACE
	face.Face = Enum.NormalId.Front
	face.Parent = head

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
		cap.CanTouch = false
		cap.CanQuery = false
		cap.Massless = true
		local capMesh = Instance.new("SpecialMesh")
		capMesh.MeshType = Enum.MeshType.Sphere
		capMesh.Scale = Vector3.new(1, 0.8, 1)
		capMesh.Parent = cap
		cap.CFrame = CFrame.new(0, 0.7, 0)
		cap.Parent = head
	end

	-- Face the camera, turned a little toward the enemy.
	local facing = CFrame.lookAt(Vector3.zero, Vector3.new(Arena.towardEnemy(team) * 0.6, 0, 1))
	head.CFrame = CFrame.new(x, Arena.FloorY + PeepMotion.REST_HEIGHT, Arena.PlaneZ)
		* facing.Rotation
	local cap = head:FindFirstChild("GuestCap")
	if cap and cap:IsA("BasePart") then
		cap.CFrame = head.CFrame * CFrame.new(0, 0.7, 0)
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = cap
		weld.Parent = cap
	end
	head:SetAttribute("Team", team)
	return head
end

local function positionOf(peep: Peep): Vector3
	local x, y = PeepMotion.offset(peep.hop, now())
	return Vector3.new(x, Arena.FloorY + y, Arena.PlaneZ)
end
Peeps.positionOf = positionOf

-- hats[i] (optional) is worn by the i-th peep.
function Peeps.spawnTeam(team: Team, count: number, hats: { Hats.HatTemplate | false }?)
	local effects = Arena.Effects
	assert(effects, "Arena not built")
	for i = 1, count do
		local x = Arena.randomPointInHalf(team, rng).X
		local part = makeHead(team, x)
		local hat = if hats then hats[i] else nil
		if hat then
			Hats.wear(part, hat)
		end
		local hop = { from = x, to = x, start = now(), duration = 0, height = 0 }
		PeepMotion.writeHop(part, hop)
		part.Parent = effects
		CollectionService:AddTag(part, TAG)
		table.insert(peeps, {
			part = part,
			team = team,
			home = x,
			hop = hop,
			nextHop = now() + rng:NextNumber(0.1, 1),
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
	if part.Parent then
		-- Clients play the pop-off animation; the server just tidies up.
		local at = positionOf(peep)
		part:SetAttribute("DeadX", at.X)
		part:SetAttribute("DeadY", at.Y)
		part:SetAttribute("DeadAt", now())
		part:SetAttribute("Dead", true)
		CollectionService:RemoveTag(part, TAG)
		CollectionService:AddTag(part, "DeadPeep")
		Debris:AddItem(part, 2)
	end
	died:Fire(peep.team)
end

function Peeps.killWithin(position: Vector3, radius: number, onlyTeam: Team?): number
	local count = 0
	for _, peep in peeps do
		if peep.alive and (onlyTeam == nil or peep.team == onlyTeam) then
			if (positionOf(peep) - position).Magnitude <= radius then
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
			table.insert(out, positionOf(peep))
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
			local p = positionOf(peep)
			local d = (p - from).Magnitude
			if d < bestDist then
				bestDist = d
				best = p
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

-- Plan the next hop: a short hop around home, staying in the team's half.
local function planHop(peep: Peep, t: number)
	local x = peep.hop.to
	local wander = rng:NextNumber(-Config.PEEP_WANDER, Config.PEEP_WANDER)
	local target = Arena.clampX(peep.team, peep.home + wander, true)
	-- Little hops: never more than a few studs at a time.
	local step = math.clamp(target - x, -Config.PEEP_MAX_STEP, Config.PEEP_MAX_STEP)
	local hop: PeepMotion.Hop = {
		from = x,
		to = x + step,
		start = t,
		duration = rng:NextNumber(0.42, 0.6),
		height = rng:NextNumber(1.6, 3.2),
	}
	peep.hop = hop
	PeepMotion.writeHop(peep.part, hop)
	peep.nextHop = t + hop.duration + rng:NextNumber(0.25, 1.1)
end

local function step()
	local t = now()
	for _, peep in peeps do
		if not peep.alive then
			continue
		end
		if not peep.part.Parent then
			kill(peep)
		elseif t >= peep.nextHop then
			planHop(peep, t)
		end
	end
end

function Peeps.start()
	RunService.Heartbeat:Connect(step)
end

return Peeps
