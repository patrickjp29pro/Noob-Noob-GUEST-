--!strict
-- The round loop: wait for players, count down, play until a team runs out of
-- peeps (or time runs out), show results, tidy up, repeat.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AbilityService = require(script.Parent.AbilityService)
local Arena = require(script.Parent.Arena)
local Combat = require(script.Parent.Combat)
local GuestAI = require(script.Parent.GuestAI)
local HatService = require(script.Parent.HatService)
local Peeps = require(script.Parent.Peeps)
local Config = require(ReplicatedStorage.Shared.Config)

local MatchService = {}

-- Fired with ("Noob" | "Guest" | "Draw", players who were in the match).
-- The coins step listens to this.
local matchEnded = Instance.new("BindableEvent")
MatchService.MatchEnded = matchEnded.Event

local holder = ReplicatedStorage

local function setState(state: string, status: string)
	holder:SetAttribute("MatchState", state)
	holder:SetAttribute("StatusText", status)
end

local function updateCounts()
	holder:SetAttribute("NoobsAlive", Peeps.aliveCount("Noob"))
	holder:SetAttribute("GuestsAlive", Peeps.aliveCount("Guest"))
end

local function runMatch()
	local players = Players:GetPlayers()

	for i = Config.COUNTDOWN_SECONDS, 1, -1 do
		setState("Countdown", tostring(i) .. "...")
		task.wait(1)
	end

	local noobCount = Config.PEEPS_PER_TEAM
		+ Config.EXTRA_PEEPS_PER_PLAYER * math.max(#players - 1, 0)
	-- Noob peeps take turns wearing each player's equipped hat.
	local hats: { Accessory | false } = {}
	for i = 1, noobCount do
		local owner = players[((i - 1) % math.max(#players, 1)) + 1]
		hats[i] = (owner and owner.Parent and HatService.equippedFor(owner)) or false
	end
	Peeps.spawnTeam("Noob", noobCount, hats)
	Peeps.spawnTeam("Guest", noobCount)
	AbilityService.refillAll()
	updateCounts()

	setState("Playing", "Draw shapes to attack!")
	-- Guests get a little faster with more players.
	task.spawn(GuestAI.run, 1 + 0.15 * math.max(#players - 1, 0))

	local deadline = os.clock() + Config.MATCH_SECONDS
	local winner = "Draw"
	while true do
		task.wait(0.25)
		updateCounts()
		local noobs = Peeps.aliveCount("Noob")
		local guests = Peeps.aliveCount("Guest")
		if (guests == 0 and noobs == 0) or #Players:GetPlayers() == 0 then
			winner = "Draw"
			break
		elseif guests == 0 then
			winner = "Noob"
			break
		elseif noobs == 0 then
			winner = "Guest"
			break
		elseif os.clock() >= deadline then
			winner = if noobs > guests then "Noob" elseif guests > noobs then "Guest" else "Draw"
			break
		end
	end

	local text = if winner == "Noob"
		then "NOOBS WIN!"
		elseif winner == "Guest" then "The Guests win..."
		else "It's a draw!"
	setState("Results", text)
	matchEnded:Fire(winner, players)
	task.wait(Config.RESULTS_SECONDS)

	Peeps.clear()
	Combat.clearHazards()
	Arena.clearEffects()
	updateCounts()
end

function MatchService.start()
	setState("Waiting", "Waiting for players...")
	while true do
		if #Players:GetPlayers() >= Config.MIN_PLAYERS then
			runMatch()
		else
			setState("Waiting", "Waiting for players...")
			task.wait(1)
		end
	end
end

return MatchService
