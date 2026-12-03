-- Player save data with session locking (from Midnight Line via Word Hinge).
--
-- Session locking stops a player who hops servers from duplicating
-- purchases or coins. handOff/reclaim save and unlock before a teleport
-- between the Depot and a Shift, and take the save back if it fails.
--
-- If DataStores are unavailable in Studio (API access off) it falls back to
-- in-memory data and says so.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)
local Util = require(Shared.Util)

local DataService = {}

local STORE_NAME = "Hit95_Players_v1"
local AUTOSAVE_SECONDS = 90
local LOCK_STALE_SECONDS = 600
local LOAD_ATTEMPTS = 8
local MAX_RECEIPTS = 60

-- Tests shorten the waits between load attempts.
DataService.RetryDelay = 1

local TEMPLATE = {
	version = 1,
	coins = Config.Start.coins,
	gems = Config.Start.gems,
	stats = {
		games = 0,
		wins = 0,
		correct = 0, -- correct guesses
		defences = 0, -- stages defended
		hits95 = 0, -- clues at 95% or more
		firstClue95 = 0, -- 95% on the first clue of a turn
	},
	inventory = {},
	equipped = {},
	pity = {},
	crateOpens = {},
	gifts = { welcome = false, day = -1, streak = 0 },
	wordBook = {}, -- [word] = category, for envelope words guessed correctly
	titles = {}, -- [title id] = true
	title = "", -- the title worn
	recentWords = {}, -- word ids dealt recently (kept out of new envelopes)
	daily = { day = -1, guesses = {}, found = false, streak = 0, best = 0 },
	lab = { best = {} }, -- Core Lab personal bests: [practice word] = clues to 95%
	quests = { day = -1, list = {} },
	weekly = { week = -1, id = "", progress = 0, claimed = false },
	tutorialOffered = false,
	tutorialDone = false,
	seenHowTo = {}, -- first-time HOW TO cards already shown
	receipts = {},
	reports = { day = -1, count = 0, sent = {} }, -- score reports sent today
	settings = { music = true, sfx = true, shake = true },
	firstJoin = 0,
}

DataService.Template = TEMPLATE

local profiles: { [Player]: any } = {}
local handedOff: { [Player]: boolean } = {}
local memoryOnly = false
local store: DataStore? = nil

local loadedEvent = Instance.new("BindableEvent")
DataService.Loaded = loadedEvent.Event -- (player, data)
local changedEvent = Instance.new("BindableEvent")
DataService.Changed = changedEvent.Event -- (player, data)

-- Other services add fields to what the client sees (passes, luck...).
local viewExtras: { (Player, { [string]: any }) -> () } = {}
function DataService.addViewExtra(fn: (Player, { [string]: any }) -> ())
	table.insert(viewExtras, fn)
end

local function keyFor(player: Player): string
	return "player_" .. player.UserId
end

local function isApiAccessError(err: any): boolean
	local s = tostring(err)
	return string.find(s, "StudioAccessToApisNotAllowed", 1, true) ~= nil
		or string.find(s, "API access", 1, true) ~= nil
		or string.find(s, "403", 1, true) ~= nil
end

local function switchToMemory(reason: any)
	if not memoryOnly then
		memoryOnly = true
		warn(
			"[DataService] DataStores unavailable, using temporary in-memory data. "
				.. "Turn on Studio API access (Game Settings > Security) to test saving. Reason: "
				.. tostring(reason)
		)
	end
end

local function loadAsync(player: Player): any?
	if memoryOnly or not store then
		return {}
	end
	local key = keyFor(player)
	for attempt = 1, LOAD_ATTEMPTS do
		local acquired, loadedData = false, nil
		local ok, err = pcall(function()
			(store :: DataStore):UpdateAsync(key, function(old)
				old = old or {}
				local lock = old.lock
				local lockedElsewhere = lock
					and lock.job ~= game.JobId
					and os.time() - (lock.t or 0) < LOCK_STALE_SECONDS
				-- On the last attempt we take over a lock the other server
				-- never released (it crashed, or never got to save).
				if lockedElsewhere and attempt < LOAD_ATTEMPTS then
					acquired = false
					return nil
				end
				acquired = true
				loadedData = old.data
				old.lock = { job = game.JobId, t = os.time() }
				return old
			end)
		end)
		if ok and acquired then
			return loadedData or {}
		elseif not ok then
			if RunService:IsStudio() and isApiAccessError(err) then
				switchToMemory(err)
				return {}
			end
			warn("[DataService] load failed for " .. player.Name .. ": " .. tostring(err))
		end
		task.wait(attempt * DataService.RetryDelay)
		if not player.Parent then
			return nil
		end
	end
	return nil
end

local function saveAsync(player: Player, release: boolean): boolean
	local data = profiles[player]
	if not data or handedOff[player] then
		return false
	end
	if memoryOnly or not store then
		return true
	end
	local written = false
	local ok, err = pcall(function()
		(store :: DataStore):UpdateAsync(keyFor(player), function(old)
			old = old or {}
			local lock = old.lock
			if lock and lock.job ~= game.JobId and os.time() - (lock.t or 0) < LOCK_STALE_SECONDS then
				-- Another server owns this player now; never overwrite it.
				written = false
				return nil
			end
			old.data = data
			old.lock = if release then nil else { job = game.JobId, t = os.time() }
			written = true
			return old
		end)
	end)
	if not ok then
		warn("[DataService] save failed for " .. player.Name .. ": " .. tostring(err))
	end
	return ok and written
end

-- The player's save, or nil while it is loading or after a hand-off.
function DataService.get(player: Player): any?
	if handedOff[player] then
		return nil
	end
	return profiles[player]
end

function DataService.waitFor(player: Player, timeout: number?): any?
	local deadline = os.clock() + (timeout or 20)
	while not DataService.get(player) and player.Parent and os.clock() < deadline do
		task.wait(0.1)
	end
	return DataService.get(player)
end

function DataService.saveNow(player: Player): boolean
	return saveAsync(player, false)
end

function DataService.isMemoryOnly(): boolean
	return memoryOnly
end

function DataService.isHandedOff(player: Player): boolean
	return handedOff[player] == true
end

-- Saves and releases the player's lock so another server can load them
-- straight away (call right before a teleport). Returns true on success.
function DataService.handOff(player: Player): boolean
	if handedOff[player] then
		return true
	end
	if not profiles[player] then
		return false
	end
	local ok = saveAsync(player, true)
	if ok then
		handedOff[player] = true
	end
	return ok
end

-- The teleport failed and the player is still here: take the save back.
-- In memory-only mode the data never left, so nothing else is needed.
function DataService.reclaim(player: Player): boolean
	if not handedOff[player] then
		return true
	end
	handedOff[player] = nil
	if memoryOnly or not store then
		return true
	end
	-- Re-take the lock. If another server already took it, give up the copy
	-- here rather than overwrite theirs.
	local ok = saveAsync(player, false)
	if not ok then
		handedOff[player] = true
	end
	return ok
end

function DataService.view(player: Player): { [string]: any }?
	local data = DataService.get(player)
	if not data then
		return nil
	end
	local view = {}
	for k, v in data do
		if k ~= "receipts" and k ~= "simPasses" then
			view[k] = v
		end
	end
	view.serverTime = os.time()
	view.today = Util.dayNumber()
	view.week = Util.weekNumber()
	view.memoryOnly = memoryOnly
	for _, fn in viewExtras do
		fn(player, view)
	end
	return view
end

local pending: { [Player]: boolean } = {}
function DataService.markDirty(player: Player)
	local data = DataService.get(player)
	if data then
		changedEvent:Fire(player, data)
	end
	if pending[player] then
		return
	end
	pending[player] = true
	task.delay(0.1, function()
		pending[player] = nil
		local view = DataService.view(player)
		if view and player.Parent then
			Net.push(player, "data", view)
		end
	end)
end

function DataService.addReceipt(player: Player, purchaseId: string)
	local data = profiles[player]
	table.insert(data.receipts, purchaseId)
	while #data.receipts > MAX_RECEIPTS do
		table.remove(data.receipts, 1)
	end
end

local function onPlayerAdded(player: Player)
	local data = loadAsync(player)
	if not player.Parent then
		return
	end
	if not data then
		player:Kick("We couldn't load your save. Please rejoin in a moment.")
		return
	end
	Util.reconcile(data, TEMPLATE)
	if data.firstJoin == 0 then
		data.firstJoin = os.time()
	end
	profiles[player] = data
	loadedEvent:Fire(player, data)
	DataService.markDirty(player)
end

-- Runs synchronously before the final save when a player leaves.
local leaveHooks: { (Player) -> () } = {}
function DataService.beforeLeave(fn: (Player) -> ())
	table.insert(leaveHooks, fn)
end

local function onPlayerRemoving(player: Player)
	if profiles[player] then
		if not handedOff[player] then
			for _, hook in leaveHooks do
				local ok, err = pcall(hook, player)
				if not ok then
					warn("[DataService] leave hook failed: " .. tostring(err))
				end
			end
			saveAsync(player, true)
		end
		profiles[player] = nil
		handedOff[player] = nil
	end
end

function DataService.init()
	local ok, result = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = result
	else
		switchToMemory(result)
	end

	Net.handle("data.get", function(player)
		local data = DataService.waitFor(player, 25)
		if not data then
			return { ok = false, err = "Still loading..." }
		end
		return { ok = true, data = DataService.view(player) }
	end)

	Net.handle("settings.set", function(player, payload)
		local data = DataService.get(player)
		if not data or type(payload) ~= "table" then
			return { ok = false }
		end
		for _, key in { "music", "sfx", "shake" } do
			if type(payload[key]) == "boolean" then
				data.settings[key] = payload[key]
			end
		end
		DataService.markDirty(player)
		return { ok = true }
	end)

	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(onPlayerRemoving)
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end

	game:BindToClose(function()
		local threads = {}
		for _, player in Players:GetPlayers() do
			table.insert(
				threads,
				task.spawn(function()
					saveAsync(player, true)
				end)
			)
		end
		local deadline = os.clock() + 25
		while os.clock() < deadline do
			local busy = false
			for _, thread in threads do
				if coroutine.status(thread) ~= "dead" then
					busy = true
				end
			end
			if not busy then
				break
			end
			task.wait(0.2)
		end
	end)
end

-- The autosave loop. Runs in its own thread and returns at once: boot calls
-- every start() in a row, and a start() that never returned stopped the
-- lobby loop from ever starting (the owner couldn't start a game, 3 Dec).
DataService.spawn = task.spawn -- (tests swap it so no loop outlives them)
function DataService.start()
	DataService.spawn(function()
		while true do
			task.wait(AUTOSAVE_SECONDS)
			for player in profiles do
				if not handedOff[player] then
					task.spawn(saveAsync, player, false)
				end
			end
		end
	end)
end

return DataService
