--!strict
-- Line: a studded brick wall built exactly where you drew it, on your own side.
-- Flat lines become platforms, slanted ones ramps, upright ones walls.
-- Bricks hold still until an explosion or a zombie knocks them loose.

local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Systems = script.Parent.Parent.Systems
local Arena = require(Systems.Arena)
local Config = require(ReplicatedStorage.Shared.Config)
local RetroStyle = require(ReplicatedStorage.Shared.RetroStyle)

local BRICK_LENGTH = 2
local BRICK_HEIGHT = 1.2
local LIFETIME = 20

local BrickWall = {}

export type Line = { from: Vector3, to: Vector3 }

-- Clamp a drawn line into the team's half and to the max length.
function BrickWall.clampLine(team: Arena.Team, line: Line): Line
	local a = Arena.clampInAir(team, line.from)
	local b = Arena.clampInAir(team, line.to)
	local delta = b - a
	if delta.Magnitude > Config.MAX_WALL_LENGTH then
		b = a + delta.Unit * Config.MAX_WALL_LENGTH
	end
	if delta.Magnitude < BRICK_LENGTH then
		b = a + Vector3.new(0, BRICK_LENGTH * 2, 0)
	end
	return { from = a, to = b }
end

function BrickWall.cast(team: Arena.Team, target: Vector3, line: Line?)
	local walls = Arena.Walls
	if not walls then
		return
	end
	-- No line given (e.g. the AI): an upright wall at the target.
	local drawn = line
		or {
			from = Vector3.new(target.X, Arena.FloorY + 0.6, Arena.PlaneZ),
			to = Vector3.new(target.X, Arena.FloorY + 6.6, Arena.PlaneZ),
		}
	local clamped = BrickWall.clampLine(team, drawn)
	local a, b = clamped.from, clamped.to
	local delta = b - a
	local length = delta.Magnitude
	local angle = math.atan2(delta.Y, delta.X)
	local count = math.max(1, math.floor(length / BRICK_LENGTH + 0.5))
	local step = length / count

	local model = Instance.new("Model")
	model.Name = "BrickWall"
	for i = 0, count - 1 do
		local brick = Instance.new("Part")
		brick.Name = "Brick"
		brick.Size = Vector3.new(step + 0.05, BRICK_HEIGHT, Config.ARENA_DEPTH - 0.4)
		brick.BrickColor = if i % 2 == 0
			then BrickColor.new("Bright red")
			else BrickColor.new("Dusty Rose")
		RetroStyle.applyToPart(brick)
		brick.Anchored = true
		local centre = a + delta.Unit * (step * (i + 0.5))
		brick.CFrame = CFrame.new(centre) * CFrame.Angles(0, 0, angle)
		brick.Parent = model
	end
	model.Parent = walls
	Debris:AddItem(model, LIFETIME)
end

-- Knock a brick loose so physics takes over.
function BrickWall.loosen(brick: BasePart, push: Vector3?)
	if not brick.Anchored then
		return
	end
	brick.Anchored = false
	brick:SetNetworkOwner(nil)
	if push then
		brick:ApplyImpulse(push * brick.AssemblyMass)
	end
end

return BrickWall
