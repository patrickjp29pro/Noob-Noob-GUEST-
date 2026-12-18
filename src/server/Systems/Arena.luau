--!strict
-- Builds the arena and answers "where is what": team halves, launch points,
-- target clamping. Noob side is +Z, Guest side is -Z.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RetroStyle = require(ReplicatedStorage.Shared.RetroStyle)

export type Team = "Noob" | "Guest"

local Arena = {}

local HALF_W = Config.ARENA_WIDTH / 2
local HALF_L = Config.ARENA_LENGTH / 2
local ORIGIN = Config.ARENA_ORIGIN

Arena.FloorY = ORIGIN.Y + 0.5
Arena.Folder = nil :: Folder?
Arena.Effects = nil :: Folder?
Arena.Walls = nil :: Folder?

function Arena.sign(team: Team): number
	return if team == "Noob" then 1 else -1
end

function Arena.enemyOf(team: Team): Team
	return if team == "Noob" then "Guest" else "Noob"
end

local function makePart(props: { [string]: any }, parent: Instance): Part
	local part = Instance.new("Part")
	part.Anchored = true
	for key, value in props do
		(part :: any)[key] = value
	end
	RetroStyle.applyToPart(part)
	part.Parent = parent
	return part
end

function Arena.build()
	local old = workspace:FindFirstChild("Arena")
	if old then
		old:Destroy()
	end

	local folder = Instance.new("Folder")
	folder.Name = "Arena"

	-- Two halves of the floor, in team colours.
	makePart({
		Name = "NoobFloor",
		Size = Vector3.new(Config.ARENA_WIDTH, 1, HALF_L),
		CFrame = CFrame.new(ORIGIN + Vector3.new(0, 0, HALF_L / 2)),
		BrickColor = BrickColor.new("Medium blue"),
	}, folder)
	makePart({
		Name = "GuestFloor",
		Size = Vector3.new(Config.ARENA_WIDTH, 1, HALF_L),
		CFrame = CFrame.new(ORIGIN + Vector3.new(0, 0, -HALF_L / 2)),
		BrickColor = BrickColor.new("Bright red"),
	}, folder)
	-- The middle line.
	makePart({
		Name = "MiddleLine",
		Size = Vector3.new(Config.ARENA_WIDTH, 1.1, 1),
		CFrame = CFrame.new(ORIGIN),
		BrickColor = BrickColor.new("Institutional white"),
	}, folder)

	-- Low border so peeps do not wander off.
	local borderHeight = 3
	local y = ORIGIN.Y + 0.5 + borderHeight / 2
	for _, x in { -HALF_W - 0.5, HALF_W + 0.5 } do
		makePart({
			Name = "SideBorder",
			Size = Vector3.new(1, borderHeight, Config.ARENA_LENGTH + 2),
			CFrame = CFrame.new(ORIGIN.X + x, y, ORIGIN.Z),
			BrickColor = BrickColor.new("Dark stone grey"),
		}, folder)
	end
	for _, z in { -HALF_L - 0.5, HALF_L + 0.5 } do
		makePart({
			Name = "EndBorder",
			Size = Vector3.new(Config.ARENA_WIDTH + 2, borderHeight, 1),
			CFrame = CFrame.new(ORIGIN.X, y, ORIGIN.Z + z),
			BrickColor = BrickColor.new("Dark stone grey"),
		}, folder)
	end

	folder.Parent = workspace
	Arena.Folder = folder

	local effects = Instance.new("Folder")
	effects.Name = "ArenaEffects"
	effects.Parent = workspace
	Arena.Effects = effects

	local walls = Instance.new("Folder")
	walls.Name = "Walls"
	walls.Parent = effects
	Arena.Walls = walls
end

-- Remove everything abilities spawned (between matches).
function Arena.clearEffects()
	local effects = Arena.Effects
	local walls = Arena.Walls
	if not effects or not walls then
		return
	end
	for _, child in effects:GetChildren() do
		if child ~= walls then
			child:Destroy()
		end
	end
	walls:ClearAllChildren()
end

-- Put a point on the floor inside a half. ownSide = the team's own half,
-- otherwise the enemy's half. Walls keep a gap from the middle line.
function Arena.clampToHalf(team: Team, point: Vector3, ownSide: boolean): Vector3
	local side = if ownSide then Arena.sign(team) else -Arena.sign(team)
	local minDepth = if ownSide then Config.NO_BUILD_GAP else 2
	local maxDepth = HALF_L - 3
	local depth = math.clamp((point.Z - ORIGIN.Z) * side, minDepth, maxDepth)
	local x = math.clamp(point.X - ORIGIN.X, -HALF_W + 3, HALF_W - 3)
	return Vector3.new(ORIGIN.X + x, Arena.FloorY, ORIGIN.Z + depth * side)
end

-- Where a team throws from: high up behind its own back line.
function Arena.launchPoint(team: Team, x: number): Vector3
	local clampedX = math.clamp(x, ORIGIN.X - HALF_W + 3, ORIGIN.X + HALF_W - 3)
	return Vector3.new(clampedX, Arena.FloorY + 8, ORIGIN.Z + (HALF_L - 2) * Arena.sign(team))
end

-- A random floor point in a team's half, for spawning peeps.
function Arena.randomPointInHalf(team: Team, rng: Random): Vector3
	local depth = rng:NextNumber(HALF_L * 0.35, HALF_L * 0.85)
	local x = rng:NextNumber(-HALF_W + 4, HALF_W - 4)
	return Vector3.new(ORIGIN.X + x, Arena.FloorY, ORIGIN.Z + depth * Arena.sign(team))
end

function Arena.isOnTeamHalf(team: Team, point: Vector3): boolean
	return (point.Z - ORIGIN.Z) * Arena.sign(team) > 0
end

function Arena.isOutOfBounds(point: Vector3): boolean
	return point.Y < ORIGIN.Y - 15
		or math.abs(point.X - ORIGIN.X) > HALF_W + 10
		or math.abs(point.Z - ORIGIN.Z) > HALF_L + 10
end

-- Raycast params that hit the floor and walls, but not peeps or projectiles.
function Arena.solidRaycastParams(): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local list: { Instance } = {}
	if Arena.Folder then
		table.insert(list, Arena.Folder)
	end
	if Arena.Walls then
		table.insert(list, Arena.Walls)
	end
	params.FilterDescendantsInstances = list
	return params
end

function Arena.init()
	Arena.build()
end

-- Players have no avatar, so point streaming at the arena in case
-- StreamingEnabled is on for this place.
function Arena.start()
	local Players = game:GetService("Players")
	local function focus(player: Player)
		local folder = Arena.Folder
		local floor = folder and folder:FindFirstChild("NoobFloor")
		if floor and floor:IsA("BasePart") then
			player.ReplicationFocus = floor
		end
	end
	for _, player in Players:GetPlayers() do
		focus(player)
	end
	Players.PlayerAdded:Connect(focus)
end

return Arena
