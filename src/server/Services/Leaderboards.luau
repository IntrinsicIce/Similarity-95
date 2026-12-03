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

-- Reads the top ten and tells everyone.
function Leaderboards.refresh()
	local o, n = stores()
	local ok, err = pcall(function()
		local page = o:GetSortedAsync(false, Leaderboards.Size):GetCurrentPage()
		local rows = {}
		for _, entry in page do
			local key = tostring(entry.key)
			local name = nameCache[key]
			if not name then
				local got = n:GetAsync(key)
				name = if type(got) == "string" then got else "Player"
				nameCache[key] = name
			end
			table.insert(rows, { name = name :: string, value = entry.value })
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
			end
		end)
	end)
end

-- (a loop of its own: start() returns at once)
function Leaderboards.start()
	Leaderboards.loopSpawn(function()
		while true do
			Leaderboards.refresh()
			task.wait(Leaderboards.Every)
		end
	end)
end

return Leaderboards
