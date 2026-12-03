-- The coin economy (build prompt 15), simulated: whole games played by the
-- test bots on the real word data, each player's payout from shared/Economy.
-- Targets: a 4-player Full game pays an average player about one Aura Crate;
-- games under 5 minutes and players away for most of a game earn nothing.
--   lune run tools/economy_sim [games=6]
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local task = require("@lune/task")
local H = require("../tests/harness")

H.alias("rs/Shared", "src/shared")
H.setGlobals({
	game = {
		GetService = function(_, name)
			if name == "ReplicatedStorage" then
				return H.node("rs")
			end
			error("no service " .. name)
		end,
	},
	task = task,
})
local WordData = H.load("src/server/Core/WordData")
local Engine = H.load("src/server/Core/Engine")
local Match = H.load("src/server/Game/Match")
local Bots = H.load("src/server/Game/Bots")
local Economy = H.shared("Economy")
local Config = H.shared("Config")
WordData.init(function(name)
	return luau.load(fs.readFile("src/serverdata/WordData/" .. name .. ".luau"), { debugName = name })()
end)

local function makeRng(seed)
	local state = seed
	return function(n)
		state = (state * 1103515245 + 12345) % 2147483648
		return (state % n) + 1
	end
end

local function play(n: number, quick: boolean, seed: number, awayKey: number?)
	local players = {}
	for i = 1, n do
		table.insert(players, { key = i, player = nil, name = "BOT" .. i, isBot = true })
	end
	local rng = makeRng(seed)
	local m = Match.new({
		players = players,
		quick = quick,
		engine = Engine,
		words = WordData,
		rng = rng,
		send = function() end,
	})
	m:start()
	local t = 0
	while not m.results and t < 7200 do
		m:step(0.25)
		t += 0.25
		if awayKey then
			-- an away player: the bot brain never acts for them
			local s = m.byKey[awayKey]
			s.isBot = false
			Bots.think(m, Engine, WordData, rng)
			s.isBot = true
		else
			Bots.think(m, Engine, WordData, rng)
		end
	end
	return m.results
end

local games = tonumber(process.args[1]) or 6
local totals, minutes = {}, {}
for g = 1, games do
	local res = play(4, false, 100 + g)
	table.insert(minutes, res.seconds / 60)
	for _, row in res.rows do
		local coins = Economy.payout(row, res)
		table.insert(totals, coins)
	end
end
table.sort(totals)
local sum = 0
for _, c in totals do
	sum += c
end
local mean = sum / #totals
local mins = 0
for _, m in minutes do
	mins += m
end
print(string.format("4-player Full: %d games, %.1f min average", games, mins / games))
print(
	string.format(
		"coins per player: mean %.0f, median %.0f, min %d, max %d (Aura Crate %d)",
		mean,
		totals[math.floor(#totals / 2) + 1],
		totals[1],
		totals[#totals],
		Config.Economy.AuraCrate
	)
)
print(string.format("mean / crate = %.2f", mean / Config.Economy.AuraCrate))

local quick = play(4, true, 77)
local qsum = 0
for _, row in quick.rows do
	qsum += Economy.payout(row, quick)
end
print(string.format("4-player Quick: %.1f min, mean %.0f coins", quick.seconds / 60, qsum / 4))

local away = play(4, false, 55, 2)
local awayCoins = 0
for _, row in away.rows do
	if row.key == 2 then
		awayCoins = Economy.payout(row, away)
	end
end
print("an away player earns", awayCoins)

local short = Economy.payout({ connected = true, chances = 2, acted = 2, correct = 3, place = 1 }, { seconds = 200 })
print("a game under 5 minutes pays", short)

local ok = math.abs(mean / Config.Economy.AuraCrate - 1) <= 0.3 and awayCoins == 0 and short == 0
print(if ok then "TARGETS MET" else "TARGETS MISSED")
if not ok then
	process.exit(1)
end
