--!strict
-- Decoration around the 2D arena so it doesn't float in a grey void: a studded
-- grass field, rolling hills, classic lollipop trees and blocky clouds behind
-- the play slice. Nothing here collides or blocks shots. Later levels can swap
-- this out for different backdrops.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RetroStyle = require(ReplicatedStorage.Shared.RetroStyle)

local Scenery = {}

local ORIGIN = Config.ARENA_ORIGIN
local rng = Random.new(2007) -- fixed seed: the same scene every time

local function prop(props: { [string]: any }, parent: Instance): Part
	local part = Instance.new("Part")
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
	for key, value in props do
		(part :: any)[key] = value
	end
	RetroStyle.applyToPart(part)
	part.Parent = parent
	return part
end

local function ball(position: Vector3, size: number, color: string, parent: Instance): Part
	return prop({
		Name = "Ball",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(size, size, size),
		CFrame = CFrame.new(position),
		BrickColor = BrickColor.new(color),
	}, parent)
end

local function tree(position: Vector3, scale: number, parent: Instance)
	local trunkHeight = 5 * scale
	prop({
		Name = "Trunk",
		Size = Vector3.new(1.2 * scale, trunkHeight, 1.2 * scale),
		CFrame = CFrame.new(position + Vector3.new(0, trunkHeight / 2, 0)),
		BrickColor = BrickColor.new("Reddish brown"),
	}, parent)
	local leaves = if rng:NextNumber() < 0.5 then "Dark green" else "Camo"
	ball(position + Vector3.new(0, trunkHeight + 2 * scale, 0), 6 * scale, leaves, parent)
end

local function cloud(position: Vector3, parent: Instance)
	for i = 0, rng:NextInteger(2, 4) do
		local size = Vector3.new(rng:NextNumber(4, 8), rng:NextNumber(2, 3.5), 3)
		prop({
			Name = "Cloud",
			Size = size,
			CFrame = CFrame.new(position + Vector3.new(i * 3.5, rng:NextNumber(-0.6, 0.8), 0)),
			BrickColor = BrickColor.new("Institutional white"),
			TopSurface = Enum.SurfaceType.Smooth,
		}, parent)
	end
end

function Scenery.build()
	local old = workspace:FindFirstChild("Scenery")
	if old then
		old:Destroy()
	end
	local folder = Instance.new("Folder")
	folder.Name = "Scenery"

	local groundY = ORIGIN.Y - 0.1 -- grass top, just under the arena floor
	local z = ORIGIN.Z

	-- Grass field from well in front of the arena to far behind it, so the
	-- bottom of the screen is grass too, not the grey baseplate.
	prop({
		Name = "Grass",
		Size = Vector3.new(320, 1, 240),
		CFrame = CFrame.new(ORIGIN.X, groundY - 0.5, z - 20),
		BrickColor = BrickColor.new("Bright green"),
	}, folder)
	-- A dirt edge along the front of the stage.
	prop({
		Name = "StageFront",
		Size = Vector3.new(Config.ARENA_LENGTH + 4, 1.2, 1),
		CFrame = CFrame.new(ORIGIN.X, ORIGIN.Y - 0.1, z + Config.ARENA_DEPTH / 2 + 0.5),
		BrickColor = BrickColor.new("Brown"),
	}, folder)

	-- Rolling hills, far back.
	for i = -4, 4 do
		local size = rng:NextNumber(40, 70)
		local x = ORIGIN.X + i * 30 + rng:NextNumber(-8, 8)
		ball(
			Vector3.new(x, groundY - size * 0.25, z - rng:NextNumber(70, 95)),
			size,
			"Medium green",
			folder
		)
	end
	for i = -3, 3 do
		local size = rng:NextNumber(26, 40)
		local x = ORIGIN.X + i * 28 + rng:NextNumber(-8, 8)
		ball(
			Vector3.new(x, groundY - size * 0.3, z - rng:NextNumber(45, 60)),
			size,
			"Bright green",
			folder
		)
	end

	-- Small trees between the arena and the hills, kept short so they sit
	-- low behind the stage instead of covering the flight area.
	for i = -5, 5 do
		local x = ORIGIN.X + i * 13 + rng:NextNumber(-3, 3)
		tree(Vector3.new(x, groundY, z - rng:NextNumber(18, 34)), rng:NextNumber(0.5, 0.8), folder)
	end

	-- Clouds.
	for i = -3, 3 do
		local x = ORIGIN.X + i * 26 + rng:NextNumber(-6, 6)
		cloud(Vector3.new(x, ORIGIN.Y + rng:NextNumber(26, 36), z - rng:NextNumber(60, 80)), folder)
	end

	folder.Parent = workspace
end

function Scenery.init()
	Scenery.build()
end

return Scenery
