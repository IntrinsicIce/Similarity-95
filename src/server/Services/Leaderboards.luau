--!strict
-- The lobby's all-time wins board (build prompt 15). A win is counted in the
-- player's save by Rewards (only games that pay), then written here: an
-- OrderedDataStore keyed by user id holding the saved total (so a retry or a
-- second server can't double it), and the name in a plain DataStore. The top
-- ten is read once a minute and broadcast as "board" { id = "wins", rows };
-- new players get it a few seconds after joining. Names are Roblox display
-- names (already filtered by Roblox); no player text is ever shown.
-- Play never waits on a board write.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net") :: any)

local Leaderboards = {}
Leaderboards.StoreName = "Hit95_Wins_v1"
Leaderboards.NamesName = "Hit95_BoardNames_v1"
Leaderboards.Size = 10
Leaderboards.Every = 60
Leaderboards.rows = {} :: { { name: string, value: number } }
Leaderboards.dailyRows = {} :: { { name: string, value: string } }
Leaderboards.dailyFinds = 0
Leaderboards.DailyPrefix = "Hit95_Daily_v1_"
Leaderboards.FindsName = "Hit95_DailyFinds_v1"
Leaderboards.day = function(): number
	return math.floor(os.time() / 86400)
end
Leaderboards.spawn = task.spawn -- (tests run writes inline)
Leaderboards.loopSpawn = task.spawn -- (tests swap it: the loop never ends)
Leaderboards.lastError = nil :: string?

local ordered: any = nil
local names: any = nil
local nameCache: { [string]: string } = {}

local function stores()
	if not ordered then
		ordered = DataStoreService:GetOrderedDataStore(Leaderboards.StoreName)
		names = DataStoreService:GetDataStore(Leaderboards.NamesName)
	end
	return ordered, names
end

-- A player's saved win total, written in the background.
function Leaderboards.recordWins(player: Player, wins: number)
	local key = tostring(player.UserId)
	local name = player.DisplayName
	nameCache[key] = name
	Leaderboards.spawn(function()
		local o, n = stores()
		local ok, err = pcall(function()
			o:SetAsync(key, math.floor(wins))
			n:SetAsync(key, name)
		end)
		if not ok then
			Leaderboards.lastError = tostring(err)
			warn("[Leaderboards] " .. tostring(err))
		end
	end)
end

-- A Daily Word find: fewest guesses first, ties by time (one number, lower
-- is better: an ascending board), and today's count of finds.
function Leaderboards.dailyValue(guesses: number, seconds: number): number
	return math.floor(guesses) * 100000 + math.clamp(math.floor(seconds), 0, 99999)
end

function Leaderboards.recordDaily(player: Player, day: number, guesses: number, seconds: number)
	local key = tostring(player.UserId)
	local name = player.DisplayName
	nameCache[key] = name
	Leaderboards.spawn(function()
		local _, n = stores()
		local ok, err = pcall(function()
			local board = DataStoreService:GetOrderedDataStore(Leaderboards.DailyPrefix .. tostring(day))
			local value = Leaderboards.dailyValue(guesses, seconds)
			local first = false
			board:UpdateAsync(key, function(old)
				if type(old) == "number" then
					return math.min(old, value)
				end
				first = true
				return value
			end)
			n:SetAsync(key, name)
			if first then
				DataStoreService:GetDataStore(Leaderboards.FindsName):UpdateAsync(tostring(day), function(old)
					return (if type(old) == "number" then old else 0) + 1
				end)
			end
		end)
		if not ok then
			Leaderboards.lastError = tostring(err)
			warn("[Leaderboards] " .. tostring(err))
		end
	end)
end

local function nameOf(n: any, key: string): string
	local name = nameCache[key]
	if not name then
		local got = n:GetAsync(key)
		name = if type(got) == "string" then got else "Player"
		nameCache[key] = name
	end
	return name :: string
end

-- Today's Daily Word board and count of finds.
function Leaderboards.refreshDaily()
	local _, n = stores()
	local day = Leaderboards.day()
	local ok, err = pcall(function()
		local board = DataStoreService:GetOrderedDataStore(Leaderboards.DailyPrefix .. tostring(day))
		local page = board:GetSortedAsync(true, Leaderboards.Size):GetCurrentPage()
		local rows = {}
		for _, entry in page do
			local key = tostring(entry.key)
			local guesses = math.floor(entry.value / 100000)
			table.insert(rows, { name = nameOf(n, key), value = string.format("%d GUESSES", guesses) })
		end
		Leaderboards.dailyRows = rows
		local finds = DataStoreService:GetDataStore(Leaderboards.FindsName):GetAsync(tostring(day))
		Leaderboards.dailyFinds = if type(finds) == "number" then finds else 0
	end)
	if not ok then
		Leaderboards.lastError = tostring(err)
		warn("[Leaderboards] " .. tostring(err))
		return
	end
	Net.broadcast("board", { id = "daily", rows = Leaderboards.dailyRows, finds = Leaderboards.dailyFinds })
end

-- Reads the top ten and tells everyone.
function Leaderboards.refresh()
	local o, n = stores()
	local ok, err = pcall(function()
		local page = o:GetSortedAsync(false, Leaderboards.Size):GetCurrentPage()
		local rows = {}
		for _, entry in page do
			local key = tostring(entry.key)
			table.insert(rows, { name = nameOf(n, key), value = entry.value })
		end
		Leaderboards.rows = rows
	end)
	if not ok then
		Leaderboards.lastError = tostring(err)
		warn("[Leaderboards] " .. tostring(err))
		return
	end
	Net.broadcast("board", { id = "wins", rows = Leaderboards.rows })
end

function Leaderboards.init()
	Players.PlayerAdded:Connect(function(player)
		task.delay(3, function()
			if player.Parent then
				Net.push(player, "board", { id = "wins", rows = Leaderboards.rows })
				Net.push(
					player,
					"board",
					{ id = "daily", rows = Leaderboards.dailyRows, finds = Leaderboards.dailyFinds }
				)
			end
		end)
	end)
end

-- (a loop of its own: start() returns at once)
function Leaderboards.start()
	Leaderboards.loopSpawn(function()
		while true do
			Leaderboards.refresh()
			Leaderboards.refreshDaily()
			task.wait(Leaderboards.Every)
		end
	end)
end

return Leaderboards
