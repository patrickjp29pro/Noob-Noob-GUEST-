--!strict
-- Crates, equipping and the Premium hat. Crates cost coins and only ever give
-- cosmetics. All checks happen here; the client just asks.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local PlayerData = require(script.Parent.PlayerData)
local Config = require(ReplicatedStorage.Shared.Config)
local Hats = require(ReplicatedStorage.Shared.Hats)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)

local HatService = {}

local rng = Random.new()
local lastCrate: { [Player]: number } = {}
local crateResult: RemoteEvent

local function owns(profile: Types.PlayerProfile, hat: string): boolean
	return table.find(profile.ownedHats, hat) ~= nil
end

-- Can this player wear this hat right now?
function HatService.canWear(player: Player, hat: string): boolean
	local profile = PlayerData.get(player)
	local info = Hats.info(hat)
	if not profile or not info then
		return false
	end
	if info.premium then
		return PlayerData.isPremium(player)
	end
	return owns(profile, hat)
end

-- The hat to show on this player's peeps, or nil.
function HatService.equippedFor(player: Player): Hats.HatTemplate?
	local profile = PlayerData.get(player)
	if not profile then
		return nil
	end
	local equipped = profile.equippedHat
	if equipped and HatService.canWear(player, equipped) then
		return Hats.find(equipped)
	end
	-- Premium players without a choice wear the Premium hat.
	local premiumHat = Hats.premiumHat()
	if premiumHat and equipped == nil and PlayerData.isPremium(player) then
		return Hats.find(premiumHat)
	end
	return nil
end

local function rollHat(): Hats.HatInfo?
	local pool: { [string]: { Hats.HatInfo } } = {}
	local any: { Hats.HatInfo } = {}
	for _, info in Hats.all() do
		if not info.premium then
			pool[info.rarity] = pool[info.rarity] or {}
			table.insert(pool[info.rarity], info)
			table.insert(any, info)
		end
	end
	if #any == 0 then
		return nil
	end
	-- Roll a rarity among the ones that have hats.
	local total = 0
	for rarity, weight in Config.RARITY_WEIGHTS do
		if pool[rarity] then
			total += weight
		end
	end
	local roll = rng:NextNumber(0, total)
	for _, rarity in Hats.RARITY_ORDER do
		local list = pool[rarity]
		if list then
			roll -= Config.RARITY_WEIGHTS[rarity]
			if roll <= 0 then
				return list[rng:NextInteger(1, #list)]
			end
		end
	end
	return any[rng:NextInteger(1, #any)]
end

local function onOpenCrate(player: Player)
	local now = os.clock()
	if now - (lastCrate[player] or 0) < Config.CRATE_COOLDOWN then
		return
	end
	lastCrate[player] = now

	local profile = PlayerData.get(player)
	if not profile then
		return
	end
	local result: Types.CrateResult
	if profile.coins < Config.CRATE_COST then
		result = { ok = false, message = "Not enough coins! Win matches to earn more." }
	else
		local hat = rollHat()
		if not hat then
			result = { ok = false, message = "No hats in the crate yet!" }
		else
			local duplicate = owns(profile, hat.name)
			local refund = if duplicate
				then math.floor(Config.CRATE_COST * Config.DUPLICATE_REFUND)
				else 0
			PlayerData.update(player, function(p)
				p.coins -= Config.CRATE_COST
				p.coins += refund
				if not duplicate then
					table.insert(p.ownedHats, hat.name)
				end
			end)
			result = {
				ok = true,
				hat = hat.name,
				rarity = hat.rarity,
				duplicate = duplicate,
				message = if duplicate
					then `Duplicate {hat.name}! +{refund} coins back`
					else `You got {hat.name}! ({hat.rarity})`,
			}
		end
	end
	crateResult:FireClient(player, result)
end

local function onEquipHat(player: Player, raw: unknown)
	if raw ~= nil and typeof(raw) ~= "string" then
		return
	end
	local hat = raw :: string?
	if hat and (#hat > 100 or not HatService.canWear(player, hat)) then
		return
	end
	PlayerData.update(player, function(p)
		p.equippedHat = hat
	end)
end

function HatService.init()
	crateResult = Remotes.get("CrateResult")
	Remotes.get("OpenCrate").OnServerEvent:Connect(onOpenCrate)
	Remotes.get("EquipHat").OnServerEvent:Connect(onEquipHat)
	if not Hats.folder() then
		warn("[HatService] Add a Folder named Hats in ReplicatedStorage with your hat Accessories")
	end
end

function HatService.start()
	Players.PlayerRemoving:Connect(function(player: Player)
		lastCrate[player] = nil
	end)
end

return HatService
