--!strict
-- Who is playing. Players start in the main menu and join the match when they
-- press Play. Their "Ready" attribute tells the client which screen to show.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Remotes)

local Lobby = {}

local ready: { [Player]: true } = {}

function Lobby.isReady(player: Player): boolean
	return ready[player] == true
end

function Lobby.readyPlayers(): { Player }
	local out = {}
	for player in ready do
		if player.Parent then
			table.insert(out, player)
		end
	end
	return out
end

local function setReady(player: Player, value: boolean)
	ready[player] = if value then true else nil
	player:SetAttribute("Ready", value)
end

function Lobby.init()
	Remotes.get("SetReady").OnServerEvent:Connect(function(player: Player, value: unknown)
		if typeof(value) == "boolean" then
			setReady(player, value)
		end
	end)
end

function Lobby.start()
	for _, player in Players:GetPlayers() do
		setReady(player, false)
	end
	Players.PlayerAdded:Connect(function(player: Player)
		setReady(player, false)
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		ready[player] = nil
	end)
end

return Lobby
