--!strict
-- The Guest team's brain. It plays by the same ink rules as a player, aims at
-- noob peeps with some error, and sometimes builds a wall.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AbilityService = require(script.Parent.AbilityService)
local Arena = require(script.Parent.Arena)
local Peeps = require(script.Parent.Peeps)
local Abilities = require(ReplicatedStorage.Shared.Abilities)
local Config = require(ReplicatedStorage.Shared.Config)
local MatchState = require(ReplicatedStorage.Shared.MatchState)

local GuestAI = {}

local rng = Random.new()
local WEIGHTS: { [string]: number } = { Bomb = 5, Rockets = 2, Zombie = 2, BrickWall = 1 }

local function pickAbility(ink: number): string?
	local total = 0
	local options: { { id: string, weight: number } } = {}
	for id, weight in WEIGHTS do
		local ability = Abilities.byId[id]
		if ability and ability.cost <= ink then
			table.insert(options, { id = id, weight = weight })
			total += weight
		end
	end
	if total == 0 then
		return nil
	end
	local roll = rng:NextNumber(0, total)
	for _, option in options do
		roll -= option.weight
		if roll <= 0 then
			return option.id
		end
	end
	return options[#options].id
end

local function aimFor(abilityId: string): Vector3?
	if abilityId == "BrickWall" then
		-- Put the wall in front of its own peeps.
		local own = Peeps.alivePositions("Guest")
		if #own == 0 then
			return nil
		end
		-- A wall a few studs in front of one of its own peeps.
		local p = own[rng:NextInteger(1, #own)]
		return Vector3.new(p.X + Arena.towardEnemy("Guest") * 5, Arena.FloorY, p.Z)
	end
	local targets = Peeps.alivePositions("Noob")
	if #targets == 0 then
		return nil
	end
	local p = targets[rng:NextInteger(1, #targets)]
	local e = Config.GUEST_AIM_ERROR
	return p + Vector3.new(rng:NextNumber(-e, e), 0, 0)
end

-- Runs until the match stops. Called by MatchService for each match.
function GuestAI.run(difficulty: number)
	local ink = Config.INK_MAX * 0.5
	task.wait(Config.GUEST_FIRST_MOVE_DELAY)
	local lastTime = os.clock()
	while MatchState.isPlaying() do
		local think = rng:NextNumber(Config.GUEST_THINK_MIN, Config.GUEST_THINK_MAX) / difficulty
		task.wait(think)
		if not MatchState.isPlaying() then
			break
		end
		local now = os.clock()
		ink = math.min(Config.INK_MAX, ink + Config.INK_REGEN_PER_SECOND * (now - lastTime))
		lastTime = now

		local abilityId = pickAbility(ink)
		if abilityId then
			local aim = aimFor(abilityId)
			if aim then
				ink -= Abilities.byId[abilityId].cost
				AbilityService.cast("Guest", abilityId, aim)
			end
		end
	end
end

return GuestAI
