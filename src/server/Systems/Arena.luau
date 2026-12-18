--!strict
-- Builds the arena and answers "where is what": team halves, launch points,
-- target clamping. The game is side-on (2D): everything happens on a thin
-- slice along X. Noob side is -X (left), Guest side is +X (right).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local RetroStyle = require(ReplicatedStorage.Shared.RetroStyle)

export type Team = "Noob" | "Guest"

local Arena = {}

local HALF_L = Config.ARENA_LENGTH / 2
local DEPTH = Config.ARENA_DEPTH
local ORIGIN = Config.ARENA_ORIGIN

Arena.FloorY = ORIGIN.Y + 0.5
Arena.PlaneZ = ORIGIN.Z
Arena.Folder = nil :: Folder?
Arena.Effects = nil :: Folder?
Arena.Walls = nil :: Folder?

-- Which way is "home" along X: Noobs live at negative X.
function Arena.sign(team: Team): number
	return if team == "Noob" then -1 else 1
end

function Arena.enemyOf(team: Team): Team
	return if team == "Noob" then "Guest" else "Noob"
end

-- +1 or -1: the X direction from this team toward its enemy.
function Arena.towardEnemy(team: Team): number
	return -Arena.sign(team)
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

	-- Two halves of the ground, in team colours.
	makePart({
		Name = "NoobFloor",
		Size = Vector3.new(HALF_L, 1, DEPTH),
		CFrame = CFrame.new(ORIGIN + Vector3.new(-HALF_L / 2, 0, 0)),
		BrickColor = BrickColor.new("Medium blue"),
	}, folder)
	makePart({
		Name = "GuestFloor",
		Size = Vector3.new(HALF_L, 1, DEPTH),
		CFrame = CFrame.new(ORIGIN + Vector3.new(HALF_L / 2, 0, 0)),
		BrickColor = BrickColor.new("Bright red"),
	}, folder)
	makePart({
		Name = "MiddleLine",
		Size = Vector3.new(1, 1.1, DEPTH),
		CFrame = CFrame.new(ORIGIN),
		BrickColor = BrickColor.new("Institutional white"),
	}, folder)

	-- The barrier between the two teams. Peeps can't cross it, and low shots
	-- have to go over it.
	makePart({
		Name = "Barrier",
		Size = Vector3.new(1.2, Config.BARRIER_HEIGHT, DEPTH),
		CFrame = CFrame.new(ORIGIN.X, Arena.FloorY + Config.BARRIER_HEIGHT / 2, ORIGIN.Z),
		BrickColor = BrickColor.new("Dark stone grey"),
	}, folder)

	-- Short end walls you can see.
	local endHeight = 4
	for _, x in { -HALF_L - 0.5, HALF_L + 0.5 } do
		makePart({
			Name = "EndWall",
			Size = Vector3.new(1, endHeight, DEPTH),
			CFrame = CFrame.new(ORIGIN.X + x, Arena.FloorY + endHeight / 2, ORIGIN.Z),
			BrickColor = BrickColor.new("Dark stone grey"),
		}, folder)
	end

	-- Invisible glass in front and behind keeps everything in the 2D slice.
	for _, z in { -DEPTH / 2 - 0.5, DEPTH / 2 + 0.5 } do
		local glass = makePart({
			Name = "Glass",
			Size = Vector3.new(Config.ARENA_LENGTH + 2, Config.SKY_HEIGHT + 20, 1),
			CFrame = CFrame.new(
				ORIGIN.X,
				Arena.FloorY + (Config.SKY_HEIGHT + 20) / 2,
				ORIGIN.Z + z
			),
			Transparency = 1,
		}, folder)
		glass.CastShadow = false
		glass:SetAttribute("Invisible", true)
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

-- Clamp an X position into a half. ownSide = the team's own half, otherwise
-- the enemy's half. The own side keeps a gap from the middle line.
function Arena.clampX(team: Team, x: number, ownSide: boolean): number
	local side = if ownSide then Arena.sign(team) else -Arena.sign(team)
	local minDepth = if ownSide then Config.NO_BUILD_GAP else 2
	local depth = math.clamp((x - ORIGIN.X) * side, minDepth, HALF_L - 2)
	return ORIGIN.X + depth * side
end

-- A point on the ground inside a half.
function Arena.clampToHalf(team: Team, point: Vector3, ownSide: boolean): Vector3
	return Vector3.new(Arena.clampX(team, point.X, ownSide), Arena.FloorY, Arena.PlaneZ)
end

-- A point in the air inside a half (for drawn walls and ramps).
function Arena.clampInAir(team: Team, point: Vector3): Vector3
	local y = math.clamp(point.Y, Arena.FloorY + 0.6, Arena.FloorY + Config.SKY_HEIGHT)
	return Vector3.new(Arena.clampX(team, point.X, true), y, Arena.PlaneZ)
end

-- Where a team throws from: up high behind its own back line.
function Arena.launchPoint(team: Team): Vector3
	return Vector3.new(ORIGIN.X + (HALF_L - 2) * Arena.sign(team), Arena.FloorY + 8, Arena.PlaneZ)
end

-- A random ground point in a team's half, for spawning peeps.
function Arena.randomPointInHalf(team: Team, rng: Random): Vector3
	local depth = rng:NextNumber(HALF_L * 0.2, HALF_L * 0.9)
	return Vector3.new(ORIGIN.X + depth * Arena.sign(team), Arena.FloorY, Arena.PlaneZ)
end

function Arena.isOnTeamHalf(team: Team, point: Vector3): boolean
	return (point.X - ORIGIN.X) * Arena.sign(team) > 0
end

function Arena.isOutOfBounds(point: Vector3): boolean
	return point.Y < ORIGIN.Y - 15 or math.abs(point.X - ORIGIN.X) > HALF_L + 10
end

-- Raycast params that hit the ground and walls, but not peeps, projectiles or
-- the invisible glass.
function Arena.solidRaycastParams(): RaycastParams
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	local list: { Instance } = {}
	if Arena.Folder then
		for _, part in Arena.Folder:GetChildren() do
			if not part:GetAttribute("Invisible") then
				table.insert(list, part)
			end
		end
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
	local function focus(player: Player)
		local folder = Arena.Folder
		local floor = folder and folder:FindFirstChild("MiddleLine")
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
