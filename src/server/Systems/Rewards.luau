--!strict
-- Coins after each match. Premium players get double.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MatchService = require(script.Parent.MatchService)
local PlayerData = require(script.Parent.PlayerData)
local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Rewards = {}

function Rewards.start()
	local castResult = Remotes.get("CastResult")
	MatchService.MatchEnded:Connect(function(winner: string, players: { Player })
		for _, player in players do
			if not player.Parent then
				continue
			end
			local won = winner == "Noob"
			local amount = if won then Config.COINS_PER_WIN else Config.COINS_PER_LOSS
			local premium = PlayerData.isPremium(player)
			if premium then
				amount *= Config.PREMIUM_COIN_MULTIPLIER
			end
			local ok = PlayerData.update(player, function(profile)
				profile.coins += amount
				if won then
					profile.wins += 1
				end
			end)
			if ok then
				local suffix = if premium then " (Premium 2x)" else ""
				castResult:FireClient(player, { ok = true, message = `+{amount} coins{suffix}` })
			end
		end
	end)
end

return Rewards
