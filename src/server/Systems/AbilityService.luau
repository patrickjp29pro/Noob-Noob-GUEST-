--!strict
-- Turns a drawn stroke into an ability. The client sends its raw stroke and an
-- aim point; the server recognizes the shape itself, checks ink and cooldown,
-- clamps the aim to the legal half, and casts. Nothing the client says about
-- which shape it drew is trusted.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Arena = require(script.Parent.Arena)
local Lobby = require(script.Parent.Lobby)
local Abilities = require(ReplicatedStorage.Shared.Abilities)
local Config = require(ReplicatedStorage.Shared.Config)
local Gestures = require(ReplicatedStorage.Shared.Gestures)
local MatchState = require(ReplicatedStorage.Shared.MatchState)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Effects = script.Parent.Parent.AbilityEffects
type Line = { from: Vector3, to: Vector3 }
local casters: { [string]: { cast: (Arena.Team, Vector3, Line?) -> () } } = {
	BrickWall = require(Effects.BrickWall) :: any,
	Bomb = require(Effects.Bomb) :: any,
	Zombie = require(Effects.Zombie) :: any,
	Rockets = require(Effects.Rockets) :: any,
}

local AbilityService = {}

type CasterState = { ink: number, lastCast: number }
local states: { [Player]: CasterState } = {}

local castResult: RemoteEvent

local function isFiniteNumber(n: number): boolean
	return n == n and n > -math.huge and n < math.huge
end

local function parseStroke(raw: unknown): { Gestures.Point }?
	if typeof(raw) ~= "table" then
		return nil
	end
	local list = raw :: { unknown }
	local count = #list
	if count < 2 or count > Config.MAX_STROKE_POINTS then
		return nil
	end
	local points = table.create(count)
	for i = 1, count do
		local v = list[i]
		if typeof(v) ~= "Vector2" then
			return nil
		end
		local vec = v :: Vector2
		if not (isFiniteNumber(vec.X) and isFiniteNumber(vec.Y)) then
			return nil
		end
		points[i] = { x = vec.X, y = vec.Y }
	end
	return points
end

-- Cast for any team with no ink checks (used by the Guest AI and by players
-- after validation).
-- `line` is where a Line shape was drawn in the world (walls follow it).
function AbilityService.cast(team: Arena.Team, abilityId: string, aim: Vector3, line: Line?)
	local ability = Abilities.byId[abilityId]
	local caster = casters[abilityId]
	if not ability or not caster then
		return
	end
	local target = Arena.clampToHalf(team, aim, ability.targetsOwnSide)
	caster.cast(team, target, line)
end

local function isFiniteVector(v: unknown): boolean
	if typeof(v) ~= "Vector3" then
		return false
	end
	local vec = v :: Vector3
	return isFiniteNumber(vec.X) and isFiniteNumber(vec.Y) and isFiniteNumber(vec.Z)
end

local function reply(player: Player, ok: boolean, shape: string?, message: string)
	castResult:FireClient(player, { ok = ok, shape = shape, message = message })
end

local function onCastShape(
	player: Player,
	rawStroke: unknown,
	rawAim: unknown,
	rawFrom: unknown,
	rawTo: unknown
)
	local state = states[player]
	if not state or not MatchState.isPlaying() or not Lobby.isReady(player) then
		return
	end
	local now = os.clock()
	if now - state.lastCast < Config.CAST_COOLDOWN then
		return
	end

	local stroke = parseStroke(rawStroke)
	if not stroke or not isFiniteVector(rawAim) then
		return
	end
	local aim = rawAim :: Vector3
	-- Where the line was drawn. Clamped to the player's half by the wall itself.
	local line: Line? = nil
	if isFiniteVector(rawFrom) and isFiniteVector(rawTo) then
		line = { from = rawFrom :: Vector3, to = rawTo :: Vector3 }
	end

	local result = Gestures.recognize(stroke)
	if not result then
		reply(player, false, nil, "Hmm, what shape was that?")
		return
	end
	local ability = Abilities.byShape[result.shape]
	if not ability then
		reply(player, false, result.shape, "That shape does nothing yet")
		return
	end
	if state.ink < ability.cost then
		reply(player, false, result.shape, "Not enough ink!")
		return
	end

	state.ink -= ability.cost
	state.lastCast = now
	player:SetAttribute("Ink", state.ink)
	AbilityService.cast("Noob", ability.id, aim, line)
	reply(player, true, result.shape, ability.displayName .. "!")
end

function AbilityService.refillAll()
	for player, state in states do
		state.ink = Config.INK_MAX
		player:SetAttribute("Ink", state.ink)
	end
end

function AbilityService.init()
	castResult = Remotes.get("CastResult")
	Remotes.get("CastShape").OnServerEvent:Connect(onCastShape)
end

function AbilityService.start()
	local function add(player: Player)
		states[player] = { ink = Config.INK_MAX, lastCast = 0 }
		player:SetAttribute("Ink", Config.INK_MAX)
	end
	for _, player in Players:GetPlayers() do
		add(player)
	end
	Players.PlayerAdded:Connect(add)
	Players.PlayerRemoving:Connect(function(player: Player)
		states[player] = nil
	end)

	-- Ink refills a few times a second (attribute writes are throttled).
	local accumulator = 0
	RunService.Heartbeat:Connect(function(dt: number)
		accumulator += dt
		if accumulator < 0.1 then
			return
		end
		local elapsed = accumulator
		accumulator = 0
		if not MatchState.isPlaying() then
			return
		end
		for player, state in states do
			if state.ink < Config.INK_MAX then
				state.ink =
					math.min(Config.INK_MAX, state.ink + Config.INK_REGEN_PER_SECOND * elapsed)
				player:SetAttribute("Ink", math.floor(state.ink))
			end
		end
	end)
end

return AbilityService
