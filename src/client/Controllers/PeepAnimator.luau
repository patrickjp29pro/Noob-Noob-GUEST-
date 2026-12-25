--!strict
-- Draws the peeps' hops every frame from the hop the server planned: a smooth
-- arc with squash and stretch and a little lean, instead of physics. Also
-- plays the pop-off when a peep is knocked out.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local PeepMotion = require(ReplicatedStorage.Shared.PeepMotion)

local PeepAnimator = {}

local FLOOR_Y = Config.ARENA_ORIGIN.Y + 0.5
local PLANE_Z = Config.ARENA_ORIGIN.Z
local MESH_SCALE = 1.25
local LEAN = math.rad(14)

local function towardEnemy(part: Instance): number
	return if part:GetAttribute("Team") == "Guest" then -1 else 1
end

local function baseRotation(part: Instance): CFrame
	return CFrame.lookAt(Vector3.zero, Vector3.new(towardEnemy(part) * 0.6, 0, 1)).Rotation
end

local function meshOf(part: Instance): SpecialMesh?
	local mesh = part:FindFirstChildOfClass("SpecialMesh")
	return mesh
end

local function animateAlive(part: BasePart, t: number)
	local hop = PeepMotion.readHop(part)
	local x, y = PeepMotion.offset(hop, t)
	local sx, sy = PeepMotion.squash(hop, t)
	-- Lean into the hop direction while in the air.
	local u = PeepMotion.progress(hop, t)
	local direction = math.sign(hop.to - hop.from)
	local lean = -direction * LEAN * math.sin(math.pi * u)
	-- Keep the feet on the floor while squashing.
	local squashDrop = (1 - sy) * 0.5
	part.CFrame = CFrame.new(x, FLOOR_Y + y - squashDrop, PLANE_Z)
		* CFrame.Angles(0, 0, lean)
		* baseRotation(part)
	local mesh = meshOf(part)
	if mesh then
		mesh.Scale = Vector3.new(MESH_SCALE * sx, MESH_SCALE * sy, MESH_SCALE * sx)
	end
end

local function animateDead(part: BasePart, t: number)
	local x = (part:GetAttribute("DeadX") :: number?) or part.Position.X
	local y = (part:GetAttribute("DeadY") :: number?) or part.Position.Y
	local since = t - ((part:GetAttribute("DeadAt") :: number?) or t)
	-- Pop up, spin away from the enemy, and fall off the screen.
	local away = -towardEnemy(part)
	local px = x + away * 9 * since
	local py = y + 22 * since - 40 * since * since
	local spin = away * since * 12
	part.CFrame = CFrame.new(px, py, PLANE_Z) * CFrame.Angles(0, 0, spin) * baseRotation(part)
	local fade = math.clamp((since - 0.8) / 0.6, 0, 1)
	part.LocalTransparencyModifier = fade
	for _, child in part:GetDescendants() do
		if child:IsA("Decal") then
			child.Transparency = fade
		elseif child:IsA("BasePart") then
			child.LocalTransparencyModifier = fade
		end
	end
end

function PeepAnimator.start()
	RunService.RenderStepped:Connect(function()
		local t = workspace:GetServerTimeNow()
		for _, part in CollectionService:GetTagged("Peep") do
			if part:IsA("BasePart") then
				animateAlive(part, t)
			end
		end
		for _, part in CollectionService:GetTagged("DeadPeep") do
			if part:IsA("BasePart") then
				animateDead(part, t)
			end
		end
	end)
end

return PeepAnimator
