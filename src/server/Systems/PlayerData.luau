--!strict
-- Player saves. One server owns a player's data at a time (session lock), all
-- reads/writes go through UpdateAsync with retries, and data is saved on an
-- autosave timer, on leave, and on shutdown. Gameplay code only touches the
-- in-memory profile through this module.
--
-- In Studio without API access (or an unpublished place) DataStores are not
-- available: the player gets a temporary profile that is never saved.

local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Remotes = require(ReplicatedStorage.Shared.Remotes)
local Types = require(ReplicatedStorage.Shared.Types)

type Profile = Types.PlayerProfile

local PlayerData = {}

local STORE_NAME = "PlayerData_v1"
local CURRENT_VERSION = 1
local LOCK_STALE_SECONDS = Config.AUTOSAVE_INTERVAL * 3
local LOAD_ATTEMPTS = if RunService:IsStudio() then 2 else 5

local function defaultProfile(): Profile
	return { version = CURRENT_VERSION, coins = 0, wins = 0, ownedHats = {}, equippedHat = nil }
end

local MIGRATIONS: { [number]: (any) -> any } = {
	-- [1] = function(data) ... return data end,
}

local function migrate(data: any): any
	while data.version < CURRENT_VERSION do
		local step = MIGRATIONS[data.version]
		if not step then
			error(`missing migration from v{data.version}`)
		end
		data = step(data)
		data.version += 1
	end
	return data
end

-- Stored shape: { data = Profile, lock = { jobId: string, time: number }? }
type Stored = { data: any, lock: { jobId: string, time: number }? }

type Session = {
	profile: Profile,
	saving: boolean,
	persistent: boolean, -- false when DataStores are unavailable
	released: boolean,
}

local sessions: { [Player]: Session } = {}
local loadedEvent = Instance.new("BindableEvent")
PlayerData.Loaded = loadedEvent.Event -- (player)
local changedEvent = Instance.new("BindableEvent")
PlayerData.Changed = changedEvent.Event -- (player)

local store: DataStore? = nil
local jobId = if game.JobId ~= "" then game.JobId else "studio-" .. HttpService:GenerateGUID(false)
local profileSync: RemoteEvent

local function withRetry<T>(attempts: number, fn: () -> T): (boolean, T?)
	local delaySeconds = 1
	for attempt = 1, attempts do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn(`[PlayerData] attempt {attempt}/{attempts} failed: {result}`)
		if attempt < attempts then
			task.wait(delaySeconds)
			delaySeconds = math.min(delaySeconds * 2, 16)
		end
	end
	return false, nil
end

local function keyFor(player: Player): string
	return "player_" .. player.UserId
end

local function sanitize(profile: Profile): Profile
	local hats = {}
	local seen = {}
	for _, hat in profile.ownedHats do
		if typeof(hat) == "string" and not seen[hat] then
			seen[hat] = true
			table.insert(hats, hat)
		end
	end
	return {
		version = CURRENT_VERSION,
		coins = math.max(0, math.floor(tonumber(profile.coins) or 0)),
		wins = math.max(0, math.floor(tonumber(profile.wins) or 0)),
		ownedHats = hats,
		equippedHat = if typeof(profile.equippedHat) == "string" then profile.equippedHat else nil,
	}
end

function PlayerData.isPremium(player: Player): boolean
	return player.MembershipType == Enum.MembershipType.Premium
end

function PlayerData.get(player: Player): Profile?
	local session = sessions[player]
	return if session then session.profile else nil
end

-- Sends the player their own profile and updates the Coins attribute.
function PlayerData.sync(player: Player)
	local session = sessions[player]
	if not session then
		return
	end
	local profile = session.profile
	player:SetAttribute("Coins", profile.coins)
	local snapshot: Types.ProfileSnapshot = {
		coins = profile.coins,
		wins = profile.wins,
		ownedHats = table.clone(profile.ownedHats),
		equippedHat = profile.equippedHat,
		isPremium = PlayerData.isPremium(player),
	}
	profileSync:FireClient(player, snapshot)
	changedEvent:Fire(player)
end

-- Apply a change to a loaded profile. The mutator must not yield.
function PlayerData.update(player: Player, mutator: (Profile) -> ()): boolean
	local session = sessions[player]
	if not session then
		return false
	end
	mutator(session.profile)
	PlayerData.sync(player)
	return true
end

-- Claims the lock and loads. Returns (profile) on success, nil if locked by
-- another server or the store failed.
local function claim(player: Player): Profile?
	local activeStore = store :: DataStore
	local result: Profile? = nil
	local lockedElsewhere = false
	local ok = withRetry(LOAD_ATTEMPTS, function()
		lockedElsewhere = false
		activeStore:UpdateAsync(keyFor(player), function(old: Stored?): Stored?
			local now = os.time()
			-- Studio playtests often stop before the final save lands, so a
			-- Studio session may take over a lock left by an earlier Studio
			-- session. Locks held by live servers are always respected.
			local studioLeftover = RunService:IsStudio()
				and old ~= nil
				and old.lock ~= nil
				and string.sub(old.lock.jobId, 1, 7) == "studio-"
			if
				old
				and old.lock
				and old.lock.jobId ~= jobId
				and now - old.lock.time < LOCK_STALE_SECONDS
				and not studioLeftover
			then
				lockedElsewhere = true
				return nil -- abort the write
			end
			local data = if old and old.data then migrate(old.data) else defaultProfile()
			result = sanitize(data)
			return { data = result, lock = { jobId = jobId, time = now } }
		end)
		if lockedElsewhere then
			error("profile locked by another server")
		end
		return true
	end)
	if not ok then
		return nil
	end
	return result
end

local function save(player: Player, release: boolean)
	local session = sessions[player]
	if not session or not session.persistent or session.released then
		return
	end
	if session.saving then
		if not release then
			return -- an autosave is already running
		end
		-- The final save must not be skipped: wait for the running one.
		while session.saving do
			task.wait(0.1)
		end
		if session.released then
			return
		end
	end
	local activeStore = store :: DataStore
	session.saving = true
	local snapshot = sanitize(session.profile)
	withRetry(3, function()
		activeStore:UpdateAsync(keyFor(player), function(old: Stored?): Stored?
			-- Never overwrite a save another server now owns.
			if old and old.lock and old.lock.jobId ~= jobId then
				return nil
			end
			return {
				data = snapshot,
				lock = if release then nil else { jobId = jobId, time = os.time() },
			}
		end)
		return true
	end)
	session.saving = false
	if release then
		session.released = true
	end
end

local function onPlayerAdded(player: Player)
	local profile: Profile? = nil
	local persistent = store ~= nil
	if store then
		profile = claim(player)
		if not profile then
			if RunService:IsStudio() then
				warn("[PlayerData] Could not load in Studio, using a temporary profile (no saving)")
				persistent = false
				profile = defaultProfile()
			else
				player:Kick(
					"Your save is still loading or saving elsewhere. Please rejoin in a moment!"
				)
				return
			end
		end
	else
		profile = defaultProfile()
	end
	if not player.Parent then
		-- Left while loading: give the lock back.
		if persistent then
			sessions[player] = {
				profile = profile :: Profile,
				saving = false,
				persistent = true,
				released = false,
			}
			save(player, true)
			sessions[player] = nil
		end
		return
	end
	sessions[player] =
		{ profile = profile :: Profile, saving = false, persistent = persistent, released = false }
	PlayerData.sync(player)
	loadedEvent:Fire(player)
end

local function onPlayerRemoving(player: Player)
	save(player, true)
	sessions[player] = nil
end

function PlayerData.init()
	profileSync = Remotes.get("ProfileSync")
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		warn("[PlayerData] DataStores unavailable, progress will not save:", result)
	end
end

function PlayerData.start()
	Players.PlayerAdded:Connect(onPlayerAdded)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	Players.PlayerMembershipChanged:Connect(function(player: Player)
		PlayerData.sync(player)
	end)

	-- Staggered autosave: each player saves once per interval.
	task.spawn(function()
		while true do
			task.wait(Config.AUTOSAVE_INTERVAL)
			local list = {}
			for player in sessions do
				table.insert(list, player)
			end
			local gap = Config.AUTOSAVE_INTERVAL / math.max(#list, 1)
			for _, player in list do
				if sessions[player] then
					task.spawn(save, player, false)
				end
				task.wait(gap * 0.5)
			end
		end
	end)

	game:BindToClose(function()
		local pending = 0
		for player in sessions do
			pending += 1
			task.spawn(function()
				save(player, true)
				pending -= 1
			end)
		end
		if RunService:IsStudio() then
			return
		end
		local deadline = os.clock() + 25
		while pending > 0 and os.clock() < deadline do
			task.wait(0.2)
		end
	end)
end

-- For other systems that need a player's profile once it exists.
function PlayerData.waitFor(player: Player, timeout: number?): Profile?
	local deadline = os.clock() + (timeout or 30)
	while not sessions[player] and player.Parent and os.clock() < deadline do
		task.wait(0.1)
	end
	return PlayerData.get(player)
end

return PlayerData
