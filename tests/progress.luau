-- Gifts and quests (build prompt 15): the welcome gift once ever, the daily
-- gift once a UTC day with a 7-day streak that restarts after a missed day,
-- quests counted from paying games only and claimed once, new quests each
-- day and week, all of it surviving rejoins (saves go through the mock
-- DataStore as JSON, like Roblox).
--   lune run tests/progress
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local task = require("@lune/task")
local H = require("./harness")
local Mock = require("./mock_roblox")

local env = Mock.environment(H.node("src/shared"))
H.setGlobals({
	game = env.game,
	task = task,
	Instance = env.Instance,
	Enum = env.Enum,
	workspace = env.workspace,
	Color3 = roblox.Color3,
})
local Net = H.shared("Net")
Net.RateLimit, Net.ActRateLimit, Net.StreamRateLimit = math.huge, math.huge, math.huge
local Config = H.shared("Config")
local Quests = H.shared("Quests")
local Economy = H.shared("Economy")
local DataService = H.load("src/server/Services/DataService")
local Progress = H.load("src/server/Services/Progress")
local Rewards = H.load("src/server/Game/Rewards")

local Players = env.services.Players
local p1 = Mock.player(env, 601, "Ana")
DataService.init()
Progress.init()
local d1 = DataService.waitFor(p1, 10)
task.wait(0.1)

-- Leaves and joins again: the save goes through the DataStore and back.
local function rejoin(player)
	Players.PlayerRemoving:Fire(player)
	task.wait(0.2)
	local list = Players._props.list
	table.remove(list, table.find(list, player))
	local again = Mock.player(env, player.UserId, player.Name)
	Players.PlayerAdded:Fire(again)
	local data = DataService.waitFor(again, 10)
	task.wait(0.1)
	return again, data
end

local function game(row)
	local r = { key = 1, name = "Ana", points = 10, place = 2, connected = true, isBot = false, chances = 6, acted = 6 }
	for k, v in row or {} do
		r[k] = v
	end
	return { rows = { r }, seconds = 900, players = 4, quick = false }
end

H.test("every quest tracks a stat a game reports, and all its stats are counted", function()
	local listed = {}
	for _, s in Quests.Stats do
		listed[s] = true
	end
	local counted = Progress.fromRow({})
	for _, list in { Quests.Daily, Quests.Weekly } do
		for _, q in list do
			H.truthy(listed[q.stat], q.id .. " tracks an unknown stat " .. q.stat)
			H.truthy(q.goal > 0 and (q.reward.coins or 0) > 0, q.id .. " has no goal or reward")
		end
	end
	for _, s in Quests.Stats do
		H.truthy(counted[s] ~= nil, "Progress.fromRow never counts " .. s)
	end
end)

H.test("three different daily quests, the same for everyone, new each day", function()
	local a = Quests.dailyFor(20000)
	H.eq(#a, 3)
	H.truthy(a[1] ~= a[2] and a[2] ~= a[3] and a[1] ~= a[3], "repeated quest")
	H.eq(table.concat(Quests.dailyFor(20000), ","), table.concat(a, ","))
	local differs = false
	for day = 20001, 20007 do
		if table.concat(Quests.dailyFor(day), ",") ~= table.concat(a, ",") then
			differs = true
		end
	end
	H.truthy(differs, "the quests never change")
end)

H.test("the welcome gift pays once, even after a rejoin", function()
	d1.coins = 0
	local r = Net.call(p1, "gift.claim", { which = "welcome" })
	H.truthy(r.ok, tostring(r.err))
	H.eq(d1.coins, Config.Economy.Welcome)
	local r2 = Net.call(p1, "gift.claim", { which = "welcome" })
	H.truthy(not r2.ok, "paid twice")
	p1, d1 = rejoin(p1)
	H.eq(d1.coins, Config.Economy.Welcome)
	H.eq(d1.gifts.welcome, true)
	H.truthy(not Net.call(p1, "gift.claim", { which = "welcome" }).ok, "paid again after a rejoin")
end)

H.test("the daily gift: once a day, a streak that grows, and resets after a missed day", function()
	Progress.DayOffset = 0
	d1.coins = 0
	local r = Net.call(p1, "gift.claim", { which = "daily" })
	H.truthy(r.ok, tostring(r.err))
	H.eq(r.streak, 1)
	H.eq(d1.coins, Config.Economy.Daily[1])
	H.truthy(not Net.call(p1, "gift.claim", { which = "daily" }).ok, "paid twice in a day")
	p1, d1 = rejoin(p1)
	H.truthy(not Net.call(p1, "gift.claim", { which = "daily" }).ok, "paid again after a rejoin")
	-- days 2-7, then day 8 carries on at step 1
	local paid = Config.Economy.Daily[1]
	for day = 1, 7 do
		Progress.DayOffset = day
		local rr = Net.call(p1, "gift.claim", { which = "daily" })
		H.truthy(rr.ok, "day " .. day + 1 .. ": " .. tostring(rr.err))
		local step = day % #Config.Economy.Daily + 1
		paid += Config.Economy.Daily[step]
		H.eq(d1.coins, paid)
		H.eq(rr.streak, day + 1)
	end
	H.eq(d1.gems, 5) -- day 7's gems
	-- miss a day: back to step 1
	Progress.DayOffset = 10
	local miss = Net.call(p1, "gift.claim", { which = "daily" })
	H.eq(miss.streak, 1)
	H.eq(miss.reward.coins, Config.Economy.Daily[1])
end)

H.test("quests count paying games, finish, and pay once (across a rejoin)", function()
	Progress.DayOffset = 100
	Progress.refresh(d1)
	-- a game that ticks every stat
	local row = {
		place = 1,
		correct = 9,
		stage1 = 3,
		defended = 9,
		fullDefence = 3,
		hits95 = 30,
		quick95 = 3,
		firstClue95 = 3,
		tokensLeft = 1,
	}
	for _ = 1, 10 do
		Rewards.award(game(row), function()
			return p1
		end)
	end
	for _, q in d1.quests.list do
		H.eq(q.progress, Quests.ById[q.id].goal)
	end
	H.eq(d1.weekly.progress, Quests.ById[d1.weekly.id].goal)
	H.truthy(Progress.waiting(d1), "no badge for finished quests")
	p1, d1 = rejoin(p1)
	local coins = d1.coins
	local r = Net.call(p1, "quest.claim", { which = 1 })
	H.truthy(r.ok, tostring(r.err))
	H.eq(d1.coins, coins + (Quests.ById[d1.quests.list[1].id].reward.coins or 0))
	H.truthy(not Net.call(p1, "quest.claim", { which = 1 }).ok, "claimed twice")
	H.truthy(Net.call(p1, "quest.claim", { which = "weekly" }).ok, "weekly not claimable")
	p1, d1 = rejoin(p1)
	H.truthy(not Net.call(p1, "quest.claim", { which = 1 }).ok, "claimed again after a rejoin")
	H.truthy(not Net.call(p1, "quest.claim", { which = "weekly" }).ok, "weekly claimed again after a rejoin")
end)

H.test("unfinished quests refuse with the count; short and idle games don't count", function()
	Progress.DayOffset = 200
	Progress.refresh(d1)
	local r = Net.call(p1, "quest.claim", { which = 2 })
	H.truthy(not r.ok and string.find(r.err, "/") ~= nil, "no count in the refusal")
	local short = game({ correct = 5, hits95 = 5 })
	short.seconds = Config.Economy.MinGameSeconds - 1
	local _, _, why = Economy.payout(short.rows[1], short)
	H.truthy(why ~= nil, "short game paid")
	Rewards.award(short, function()
		return p1
	end)
	Rewards.award(game({ correct = 5, hits95 = 5, chances = 6, acted = 1 }), function()
		return p1
	end)
	for _, q in d1.quests.list do
		H.eq(q.progress, 0)
	end
	H.eq(d1.weekly.progress, 0)
end)

H.test("a new day brings new quests; a new week a new weekly", function()
	Progress.DayOffset = 300
	Progress.refresh(d1)
	local day, week = d1.quests.day, d1.weekly.week
	Progress.DayOffset = 301
	Progress.refresh(d1)
	H.eq(d1.quests.day, day + 1)
	for _, q in d1.quests.list do
		H.eq(q.progress, 0)
		H.eq(q.claimed, false)
	end
	Progress.DayOffset = 300 + 7
	Progress.refresh(d1)
	H.truthy(d1.weekly.week ~= week, "no new weekly after 7 days")
	H.eq(d1.weekly.claimed, false)
end)

H.test("the client's view carries quests, gifts and the badge", function()
	local view = DataService.view(p1)
	H.truthy(view.quests and view.weekly, "no quests in the view")
	H.truthy(view.claimWaiting ~= nil, "no badge flag")
	H.truthy(view.progressDay == Progress.today(), "no day")
end)

if not H.summary() then
	process.exit(1)
end
