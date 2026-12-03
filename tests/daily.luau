-- Daily Word (build prompt 11.2) against the real word data:
--   * one word a day from the schedule, an envelope word, the same for
--     everyone, no repeat within the schedule, and kept out of envelopes;
--   * guesses score like the Core, repeats and non-words are refused, 95%+
--     stamps HIT 95!;
--   * finding it pays once a day, keeps a streak (a missed day restarts it)
--     and goes on today's board (fewest guesses first) with the day's count;
--   * a HINT opens after 25 guesses, then once per 10, at about 90%;
--   * progress survives a rejoin and resets the next day;
--   * the word never reaches the client before it's found (planted leak).
--   lune run tests/daily
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local task = require("@lune/task")
local serde = require("@lune/serde")
local H = require("./harness")
local Mock = require("./mock_roblox")

local env = Mock.environment(H.node("src/shared"))
H.setGlobals({
	game = env.game,
	task = task,
	Instance = env.Instance,
	Enum = roblox.Enum,
	workspace = env.workspace,
	Color3 = roblox.Color3,
	Vector3 = roblox.Vector3,
})
local Net = H.shared("Net")
Net.RateLimit, Net.ActRateLimit, Net.StreamRateLimit = math.huge, math.huge, math.huge
local Config = H.shared("Config")
local WordData = H.load("src/server/Core/WordData")
WordData.init(function(name)
	return luau.load(fs.readFile("src/serverdata/WordData/" .. name .. ".luau"), { debugName = name })()
end)
local Engine = H.load("src/server/Core/Engine")
local DataService = H.load("src/server/Services/DataService")
local Leaderboards = H.load("src/server/Services/Leaderboards")
local DailyWord = H.load("src/server/Game/DailyWord")
local Match = H.load("src/server/Game/Match")
local Players = env.services.Players

local pushes = {}
Net.watchPushes(function(to, event, data)
	table.insert(pushes, { to = to, event = event, data = data })
end)

local p1 = Mock.player(env, 801, "Ana")
local p2 = Mock.player(env, 802, "Ben")
DataService.init()
Leaderboards.init()
Leaderboards.spawn = function(fn)
	fn()
end
DailyWord.wait = function() end
DailyWord.init()
local d1 = DataService.waitFor(p1, 10)
local d2 = DataService.waitFor(p2, 10)
task.wait(0.1)
local t = 1000
DailyWord.clock = function()
	return t
end
local function guess(p, text)
	t += 1
	return DailyWord.guess(p, { text = text })
end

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

-- a word that isn't today's and scores like the Core
local function someWord(secret, notThis)
	for _, s in WordData.practice() do
		if s.id ~= secret.id and WordData.family(s.id) ~= WordData.family(secret.id) and s.word ~= notThis then
			return s.word
		end
	end
	return "table"
end

H.test("one word a day from the schedule: an envelope word, no repeats, the same for everyone", function()
	local envelope = {}
	for _, s in WordData.envelope() do
		envelope[s.id] = true
	end
	local seen = {}
	local schedule = WordData.daily()
	H.truthy(#schedule >= 365, "the schedule is shorter than a year: " .. #schedule)
	for d = DailyWord.EpochDay, DailyWord.EpochDay + 364 do
		local id = DailyWord.idFor(d)
		H.truthy(envelope[id], WordData.word(id) .. " isn't an envelope word")
		H.truthy(not seen[id], WordData.word(id) .. " repeats within a year")
		seen[id] = true
	end
	-- the epoch is 2027-01-01 (days since 1970)
	H.eq(DailyWord.EpochDay, 20819)
	-- before the epoch it still works (the schedule wraps)
	H.truthy(DailyWord.idFor(DailyWord.EpochDay - 5) ~= nil)
	H.eq(DailyWord.todayId(), DailyWord.idFor(DailyWord.today()))
end)

H.test("today's word never goes in an envelope", function()
	local avoidId = DailyWord.todayId()
	local env2 = WordData.envelope()
	for trial = 1, 30 do
		local m = Match.new({
			players = {
				{ key = 1, name = "A", isBot = true },
				{ key = 2, name = "B", isBot = true },
				{ key = 3, name = "C", isBot = true },
			},
			quick = false,
			engine = Engine,
			words = {
				envelope = function()
					-- a tiny pool that includes today's word, so a deal would
					-- surely pick it if it weren't avoided
					local pool = { WordData.secretById(avoidId) }
					for i = 1, 20 do
						table.insert(pool, env2[(trial * 7 + i) % #env2 + 1])
					end
					return pool
				end,
				word = WordData.word,
			},
			rng = function(n)
				return math.random(1, n)
			end,
			avoid = { [avoidId] = true },
			send = function() end,
		})
		m:dealEnvelopes()
		for _, s in m.seats do
			H.truthy(not table.find(s.envelope, avoidId), "today's word was dealt")
		end
	end
	-- TableService passes it
	local src = fs.readFile("src/server/Game/TableService.luau")
	H.truthy(string.find(src, "DailyWord.todayId()", 1, true) ~= nil, "TableService doesn't avoid today's word")
end)

H.test("guesses score like the Core; repeats, non-words and SLOW DOWN are refused", function()
	local secret = DailyWord.secretFor(DailyWord.today())
	local w = someWord(secret)
	local r = guess(p1, w)
	H.truthy(r.ok, tostring(r.text))
	H.eq(r.score, Engine.scoreClue(secret, WordData.id(w)))
	H.eq(r.count, 1)
	H.eq(r.hit95, Engine.passes(r.score))
	local again = guess(p1, string.upper(w))
	H.eq(again.code, "already_guessed")
	H.eq(guess(p1, "zzqxv").ok, false)
	H.eq(guess(p1, "two words").code, "one_word")
	-- too fast
	local fast = DailyWord.guess(p1, { text = "apple" })
	H.eq(fast.code, "slow_down")
	-- a word from the 95% list stamps HIT 95!
	local top = guess(p1, WordData.word(secret.top[3]))
	H.truthy(top.ok and top.hit95, "a 95% word didn't stamp HIT 95!")
end)

H.test("the word never reaches the client before it's found (planted leak caught)", function()
	local secret = DailyWord.secretFor(DailyWord.today())
	local word = string.upper(secret.word)
	local v = DailyWord.view(p1)
	local blob = serde.encode("json", { v, DataService.view(p1) })
	H.truthy(not string.find(blob, '"' .. word .. '"', 1, true), "the word leaked before it was found")
	-- planted: a view that carries the word is caught by the same check
	v.word = word
	local leaked = serde.encode("json", v)
	H.truthy(string.find(leaked, '"' .. word .. '"', 1, true) ~= nil, "the leak check can't see a leak")
end)

H.test("a HINT after 25 guesses, then once per 10, about 90%", function()
	local secret = DailyWord.secretFor(DailyWord.today())
	H.eq(DailyWord.hint(p2).ok, false, "a hint before any guess")
	local n = 0
	for _, s in WordData.envelope() do
		if n >= Config.DailyWord.HintAfter then
			break
		end
		if s.id ~= secret.id and WordData.family(s.id) ~= WordData.family(secret.id) then
			local r = guess(p2, s.word)
			if r.ok and not r.found then
				n += 1
			end
		end
	end
	local v = DailyWord.view(p2)
	H.truthy(v.hintReady, "no hint after 25 guesses")
	local h = DailyWord.hint(p2)
	H.truthy(h.ok, tostring(h.text))
	H.truthy(
		h.score >= Config.DailyWord.HintLow and h.score <= Config.DailyWord.HintHigh,
		"hint scores " .. tostring(h.score)
	)
	H.eq(h.score, Engine.scoreClue(secret, WordData.id(string.lower(h.word))))
	H.eq(DailyWord.hint(p2).ok, false, "a second hint straight away")
	H.eq(DailyWord.view(p2).hintIn, Config.DailyWord.HintEvery)
	H.eq(DailyWord.view(p2).count, n, "the hint counted as a guess")
end)

H.test("finding it pays once, keeps a streak and goes on today's board; it survives a rejoin", function()
	local secret = DailyWord.secretFor(DailyWord.today())
	local coins = d1.coins
	local r = guess(p1, secret.word)
	H.truthy(r.ok and r.found, "the word itself wasn't found")
	H.eq(r.coins, Config.DailyWord.Coins)
	H.eq(d1.coins, coins + Config.DailyWord.Coins)
	H.eq(r.streak, 1)
	H.eq(guess(p1, "apple").code, "found", "kept guessing after finding it")
	local v = DailyWord.view(p1)
	H.eq(v.word, string.upper(secret.word))
	-- the board: Ana with her guesses, one find today
	Leaderboards.refreshDaily()
	H.eq(Leaderboards.dailyFinds, 1)
	H.eq(Leaderboards.dailyRows[1].name, "Ana")
	H.eq(Leaderboards.dailyRows[1].value, string.format("%d GUESSES", v.count))
	-- rejoin: still found, no second payment
	local again, data = rejoin(p1)
	p1 = again
	H.truthy(DailyWord.view(p1).found, "progress lost on rejoin")
	local r2 = guess(p1, secret.word)
	H.eq(r2.ok, false)
	H.eq(data.coins, coins + Config.DailyWord.Coins, "paid twice")
end)

H.test("fewer guesses rank higher; a second find by the same player doesn't count twice", function()
	H.truthy(Leaderboards.dailyValue(3, 500) < Leaderboards.dailyValue(4, 10), "guesses come first")
	H.truthy(Leaderboards.dailyValue(3, 10) < Leaderboards.dailyValue(3, 50), "then time")
	Leaderboards.recordDaily(p2, DailyWord.today(), 2, 30)
	Leaderboards.recordDaily(p2, DailyWord.today(), 9, 30)
	Leaderboards.refreshDaily()
	H.eq(Leaderboards.dailyRows[1].name, "Ben", "fewest guesses first")
	H.eq(Leaderboards.dailyRows[1].value, "2 GUESSES", "a worse find replaced the best")
	H.eq(Leaderboards.dailyFinds, 2)
	H.truthy(pushes[#pushes].event == "board" and pushes[#pushes].data.id == "daily")
end)

H.test("a new day: a new word and fresh progress; the streak grows, a missed day restarts it", function()
	local before = DailyWord.secretFor(DailyWord.today())
	DailyWord.DayOffset += 1
	local secret = DailyWord.secretFor(DailyWord.today())
	H.truthy(secret.id ~= before.id, "the same word two days running")
	local v = DailyWord.view(p1)
	H.eq(v.count, 0)
	H.eq(v.found, false)
	local r = guess(p1, secret.word)
	H.truthy(r.found)
	H.eq(r.streak, 2, "the streak didn't grow")
	DailyWord.DayOffset += 2
	local r3 = guess(p1, DailyWord.secretFor(DailyWord.today()).word)
	H.eq(r3.streak, 1, "a missed day didn't restart the streak")
	DailyWord.DayOffset = 0
end)

if not H.summary() then
	process.exit(1)
end
