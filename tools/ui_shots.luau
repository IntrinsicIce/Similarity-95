-- Drives the real HUD (as in tests/client_smoke) into its main states and
-- writes an HTML preview of each, at desktop and phone sizes, for
-- tools/render_html.js to turn into PNGs. The UI only: the chamber behind it
-- is a flat backdrop. A preview, not Roblox.
--   lune run tools/ui_shots [out-folder]
--   node tools/render_html.js build/ui_shots/<name>.html out.png <w> <h>
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local task = require("@lune/task")
local H = require("../tests/harness")
local M = require("../tests/mock_client")
local Preview = require("./ui_preview")

local outDir = process.args[1] or "build/ui_shots"
fs.writeDir(outDir)

local replies: { [string]: any } = {
	labWords = { words = {}, admin = false },
	labStart = { ok = true, word = "CASTLE" },
}
local env = M.environment(H.node("src/shared"), function(action, payload)
	local r = replies[action]
	if type(r) == "function" then
		return r(payload)
	end
	return r or { ok = true }
end)
H.setGlobals(env)
H.alias("src/client/init.client/Hud", "src/client/Hud")
H.alias("src/client/init.client/WorldArt", "src/client/WorldArt")
H.alias("src/client/init.client/CameraRig", "src/client/CameraRig")
H.alias("src/client/init.client/CoreFx", "src/client/CoreFx")
H.alias("src/client/init.client/Payoffs", "src/client/Payoffs")
H.alias("src/client/init.client/Sfx", "src/client/Sfx")
H.alias("src/client/init.client/Music", "src/client/Music")
H.alias("src/client/init.client/Kit", "src/client/Kit")
H.alias("src/client/init.client/Collection", "src/client/Collection")
H.alias("src/client/init.client/QuestBoard", "src/client/QuestBoard")
H.alias("src/client/init.client/BookBoard", "src/client/BookBoard")
H.alias("src/client/init.client/Auras", "src/client/Auras")
H.alias("src/client/init.client/PodiumFx", "src/client/PodiumFx")
H.alias("src/client/init.client/ClueStyles", "src/client/ClueStyles")
H.alias("src/client/init.client/Store", "src/client/Store")
H.alias("src/client/init.client/ScoreGuide", "src/client/ScoreGuide")
H.alias("src/client/init.client/DailyPanel", "src/client/DailyPanel")
H.alias("src/client/init.client/TutorialCard", "src/client/TutorialCard")
H.alias("src/client/init.client/AdminPanel", "src/client/AdminPanel")
H.alias("src/client/init.client/PadFx", "src/client/PadFx")
H.alias("src/client/init.client/AuraStage", "src/client/AuraStage")
H.alias("src/client/init.client/SculptureFx", "src/client/SculptureFx")
H.load("src/client/init.client")
local Hud = H.load("src/client/Hud")
task.wait(0.05)
M.step()
local gui = M.playerGui:FindFirstChild("Hit95")

local SIZES = { { "", 1280, 720 }, { "_phone", 844, 390 } }
local BACK = "radial-gradient(circle at 50% 45%, #6b2fd6 0%, #2a0e66 55%, #12052e 100%)"
local index = {}
local function shot(name: string)
	task.wait(0.05)
	M.step()
	for _, sz in SIZES do
		Hud.layout(sz[2], sz[3])
		local file = name .. sz[1]
		fs.writeFile(outDir .. "/" .. file .. ".html", Preview.html(M.unwrap(gui), sz[2], sz[3], BACK))
		table.insert(index, string.format("%s %d %d", file, sz[2], sz[3]))
	end
end
local function push(e, d)
	M.push("m", { e = e, d = d })
	task.wait()
	M.step()
end

local seats = {
	{ key = 101, name = "Tester", color = 1, points = 7, connected = true },
	{ key = 202, name = "Mia", color = 2, points = 12, connected = true },
	{ key = 303, name = "Jay", color = 3, points = 4, connected = true },
	{ key = 404, name = "Noor", color = 4, points = 9, connected = true },
}
local function state(phase, extra)
	local s = {
		phase = phase,
		timer = 54,
		round = 1,
		rounds = 2,
		quick = false,
		seats = seats,
		order = { 101, 202, 303, 404 },
	}
	for k, v in extra or {} do
		s[k] = v
	end
	return s
end
local clueRows = {
	{ word = "MOUNTAIN", score = 71.4, stage = 1, locked = false, core = false },
	{ word = "ERUPT", score = 89.9, stage = 1, locked = false, core = false },
	{ word = "MAGMA", score = 93.8, stage = 1, locked = false, core = false },
	{ word = "LAVA", score = 96.2, stage = 1, locked = true, core = false },
}
local function turn(setter, extra)
	local t = { setter = setter, stage = 1, cluesLeft = 4, clues = clueRows, locked = {}, wrong = {} }
	for k, v in extra or {} do
		t[k] = v
	end
	return t
end

-- The lobby, on a pad with a countdown.
M.push("lobby", {
	tables = {
		{
			index = 1,
			mode = "FULL",
			count = 3,
			max = 6,
			minutes = 20,
			countdown = 9,
			live = false,
			host = "Tester",
			bots = 0,
		},
	},
})
task.wait()
Hud.setPad(1)
shot("01_lobby")
Hud.setPad(nil)

M.push("chamber", {
	info = { podiums = {}, core = roblox.Vector3.new(0, 16, 0), origin = roblox.Vector3.new(), display = {} },
	you = 101,
})
task.wait()
push("state", state("practice"))
push(
	"practice",
	{ board = { { name = "Mia", score = 88.2 }, { name = "Tester", score = 71.5 }, { name = "Jay", score = 64.0 } } }
)
shot("02_practice")

push("envelope", {
	words = {
		{ id = 1, word = "DOG", used = false },
		{ id = 2, word = "VOLCANO", used = false },
		{ id = 3, word = "PIZZA", used = true },
		{ id = 4, word = "GUITAR", used = false },
		{ id = 5, word = "LIGHTHOUSE", used = false },
	},
})
push("state", state("pick", { turn = turn(101, { clues = {} }) }))
shot("03_pick")

push("secret", { word = "VOLCANO", id = 2 })
push("state", state("clue", { turn = turn(101) }))
push("suggest", { choices = { "ERUPTION", "ERUPTIONS" } })
shot("04_setter_clue")

push("state", state("guess", { turn = turn(202) }))
push("tokenOpen", {})
shot("05_guesser")

push("reveal", {
	results = { { key = 101, answers = { { word = "VOLCANO", correct = true, fixed = false } }, correct = true } },
	anyCorrect = true,
	setter = 202,
	setterPoints = 3,
	guessPoints = 3,
	stage = 1,
})
shot("06_reveal")

push("state", state("results", { timer = 20 }))
push("results", {
	rows = {
		{ key = 202, name = "Mia", points = 16, place = 1 },
		{ key = 404, name = "Noor", points = 12, place = 2 },
		{ key = 101, name = "Tester", points = 10, place = 3 },
		{ key = 303, name = "Jay", points = 4, place = 4 },
	},
	stats = {
		bestClue = { name = "Mia", score = 97.3 },
		fastest = { name = "Tester", time = 4.2 },
		defence = { name = "Noor", points = 6 },
	},
})
shot("07_results")

Hud.toLobby()
Hud.openLab()
task.wait(0.05)
shot("08_core_lab")

-- The ring display's four kinds of segment (drawn flat; in the game they sit
-- on the wall band from 29 to 37 studs up).
do
	local WorldArt = H.load("src/client/WorldArt")
	local segs = {}
	for i = 1, 4 do
		local part = roblox.Instance.new("Part")
		part.Size = roblox.Vector3.new(10.4, 8, 0.2)
		table.insert(segs, part)
	end
	WorldArt.chamber({
		podiums = {},
		core = roblox.Vector3.new(0, 1e6, 0),
		origin = roblox.Vector3.new(),
		display = segs,
	})
	WorldArt.updateDisplay(state("clue", { turn = turn(202, { cluesLeft = 4 }), timer = 41, timerMax = 75 }))
	local row = roblox.Instance.new("Frame")
	row.Size = roblox.UDim2.new(0, 1040, 0, 200)
	row.BackgroundTransparency = 1
	for i, part in segs do
		local g = part:FindFirstChildOfClass("SurfaceGui")
		local f = g and g:FindFirstChildOfClass("Frame")
		if f then
			f.Parent = row
			f.Size = roblox.UDim2.new(0, 260, 0, 200)
			f.Position = roblox.UDim2.new(0, (i - 1) * 260, 0, 0)
		end
	end
	fs.writeFile(outDir .. "/09_ring_display.html", Preview.html(row, 1040, 200, "#1d0b46"))
	table.insert(index, "09_ring_display 1040 200")
end

-- The collection screen (auras tab, an aura picked and targeted) and a reveal.
do
	local Collection = H.load("src/client/Collection")
	Collection.TimeScale = 0
	Collection.setData({
		coins = 1240,
		gems = 30,
		inventory = { classic_podium = true, classic_clue = true, marquee = true, spotlight = true },
		equipped = { Podium = "classic_podium", ClueStyle = "classic_clue", Aura = "marquee" },
		pity = { aura = { ["5"] = 7, ["6"] = 31 } },
		crateOpens = { aura = 31 },
		auraTarget = "jackpot",
	})
	Collection.open("Aura")
	local cg = M.playerGui:FindFirstChild("Hit95Collection")
	for _, d in cg:GetDescendants() do
		if d.Name == "Item_jackpot" then
			M.click(d)
		end
	end
	task.wait(0.05)
	for _, sz in SIZES do
		Collection.layout(sz[2], sz[3])
		local file = "10_collection" .. sz[1]
		fs.writeFile(outDir .. "/" .. file .. ".html", Preview.html(M.unwrap(cg), sz[2], sz[3], BACK))
		table.insert(index, string.format("%s %d %d", file, sz[2], sz[3]))
	end
	Collection.layout(1280, 720)
	Collection.reveal({
		{ id = "jackpot", tier = "Legendary", new = true, refund = 0 },
		{ id = "spotlight", tier = "Common", new = false, refund = 15 },
		{ id = "marquee", tier = "Uncommon", new = false, refund = 30 },
	}, 10)
	task.wait(0.1)
	fs.writeFile(outDir .. "/11_reveal.html", Preview.html(M.unwrap(cg), 1280, 720, BACK))
	table.insert(index, "11_reveal 1280 720")
end

-- Gifts and quests: the welcome gift, then the daily streak.
do
	local QuestBoard = H.load("src/client/QuestBoard")
	local view = {
		gifts = { welcome = false, day = -1, streak = 0 },
		giftStep = 1,
		claimWaiting = true,
		quests = {
			day = 1,
			list = {
				{ id = "play2", progress = 2, claimed = false },
				{ id = "quick1", progress = 0, claimed = false },
				{ id = "win1", progress = 1, claimed = true },
			},
		},
		weekly = { week = 1, id = "w_correct25", progress = 11, claimed = false },
	}
	QuestBoard.setData(view)
	QuestBoard.open()
	local qg = M.playerGui:FindFirstChild("Hit95Quests")
	for _, sz in SIZES do
		QuestBoard.layout(sz[2], sz[3])
		local file = "12_quests" .. sz[1]
		fs.writeFile(outDir .. "/" .. file .. ".html", Preview.html(M.unwrap(qg), sz[2], sz[3], BACK))
		table.insert(index, string.format("%s %d %d", file, sz[2], sz[3]))
	end
	view.gifts = { welcome = true, day = 5, streak = 3 }
	view.giftStep = 4
	QuestBoard.setData(view)
	QuestBoard.layout(1280, 720)
	fs.writeFile(outDir .. "/12b_streak.html", Preview.html(M.unwrap(qg), 1280, 720, BACK))
	table.insert(index, "12b_streak 1280 720")
	view.gifts = { welcome = true, day = 6, streak = 1 }
	view.giftStep = nil
	view.quests.list[2].progress = 1
	QuestBoard.setData(view)
	fs.writeFile(outDir .. "/12c_opened.html", Preview.html(M.unwrap(qg), 1280, 720, BACK))
	table.insert(index, "12c_opened 1280 720")
end

-- The store (and as it shows where paid random items aren't allowed).
do
	local Store = H.load("src/client/Store")
	Store.setData({ coins = 0, gems = 0, passes = { VIP = true }, isStudio = true })
	Store.open()
	local sg = M.playerGui:FindFirstChild("Hit95Store")
	for _, sz in SIZES do
		Store.layout(sz[2], sz[3])
		local file = "15_store" .. sz[1]
		fs.writeFile(outDir .. "/" .. file .. ".html", Preview.html(M.unwrap(sg), sz[2], sz[3], BACK))
		table.insert(index, string.format("%s %d %d", file, sz[2], sz[3]))
	end
	Store.setData({ coins = 0, gems = 0, passes = {}, restricted = true })
	Store.layout(1280, 720)
	fs.writeFile(outDir .. "/15b_store_restricted.html", Preview.html(M.unwrap(sg), 1280, 720, BACK))
	table.insert(index, "15b_store_restricted 1280 720")
	Store.close()
end

-- HOW SCORES WORK (the ? beside SETTINGS).
do
	local ScoreGuide = H.load("src/client/ScoreGuide")
	ScoreGuide.open()
	local sg = M.playerGui:FindFirstChild("Hit95ScoreGuide")
	for _, sz in SIZES do
		ScoreGuide.layout(sz[2], sz[3])
		local file = "18_scoreguide" .. sz[1]
		fs.writeFile(outDir .. "/" .. file .. ".html", Preview.html(M.unwrap(sg), sz[2], sz[3], BACK))
		table.insert(index, string.format("%s %d %d", file, sz[2], sz[3]))
	end
	ScoreGuide.close()
end

-- Daily Word: mid-hunt (a TOP 15! guess, the best list) and found.
do
	local DailyPanel = H.load("src/client/DailyPanel")
	local guesses = {}
	for i, g in
		{
			{ "OCEAN", 96.4 },
			{ "WAVE", 93.1 },
			{ "BEACH", 91.8 },
			{ "WATER", 89.2 },
			{ "SAND", 84.0 },
			{ "BLUE", 71.5 },
			{ "FISH", 66.2 },
			{ "BOAT", 63.9 },
			{ "SALT", 52.7 },
			{ "CLOUD", 34.0 },
			{ "PIANO", 8.1 },
		}
	do
		guesses[i] = { w = g[1], s = g[2] }
	end
	local view = {
		ok = true,
		count = #guesses,
		guesses = guesses,
		found = false,
		streak = 2,
		hintReady = false,
		hintIn = 14,
		finds = 128,
		resetIn = 5 * 3600 + 23 * 60,
	}
	replies["daily.get"] = function()
		return view
	end
	replies["daily.guess"] = { ok = true, word = "OCEAN", score = 96.4, top15 = true, count = 11 }
	DailyPanel.open()
	task.wait(0.05)
	DailyPanel.send("ocean")
	task.wait(0.05)
	local dg = M.playerGui:FindFirstChild("Hit95Daily")
	for _, sz in SIZES do
		DailyPanel.layout(sz[2], sz[3])
		local file = "16_daily" .. sz[1]
		fs.writeFile(outDir .. "/" .. file .. ".html", Preview.html(M.unwrap(dg), sz[2], sz[3], BACK))
		table.insert(index, string.format("%s %d %d", file, sz[2], sz[3]))
	end
	view.found = true
	view.word = "SEA"
	view.count = 12
	table.insert(guesses, { w = "SEA", s = 100 })
	DailyPanel.reload()
	task.wait(0.05)
	DailyPanel.layout(1280, 720)
	fs.writeFile(outDir .. "/16b_daily_found.html", Preview.html(M.unwrap(dg), 1280, 720, BACK))
	table.insert(index, "16b_daily_found 1280 720")
	DailyPanel.close()
end

-- The tutorial offer and its second ask.
do
	local TutorialCard = H.load("src/client/TutorialCard")
	TutorialCard.setData({ tutorialReward = 500, tutorial = { offered = false } })
	TutorialCard.offer()
	local tg = M.playerGui:FindFirstChild("Hit95Tutorial")
	for _, sz in SIZES do
		TutorialCard.layout(sz[2], sz[3])
		local file = "17_tutorial" .. sz[1]
		fs.writeFile(outDir .. "/" .. file .. ".html", Preview.html(M.unwrap(tg), sz[2], sz[3], BACK))
		table.insert(index, string.format("%s %d %d", file, sz[2], sz[3]))
	end
	M.click(tg.Tutorial.Card.NoThanks)
	task.wait(0.05)
	TutorialCard.layout(1280, 720)
	fs.writeFile(outDir .. "/17b_tutorial_sure.html", Preview.html(M.unwrap(tg), 1280, 720, BACK))
	table.insert(index, "17b_tutorial_sure 1280 720")
	TutorialCard.close()
end

-- The Word Book (a page picked) and the titles.
do
	local BookBoard = H.load("src/client/BookBoard")
	BookBoard.setData({
		stats = { games = 12, correct = 31, defences = 9, hits95 = 40, firstClue95 = 10, wins = 4 },
		wordBook = {
			pizza = "food",
			taco = "food",
			pancake = "food",
			mango = "food",
			noodle = "food",
			moon = "space",
			comet = "space",
			rocket = "space",
			planet = "space",
			lion = "animals",
			penguin = "animals",
			guitar = "music",
		},
		bookTotals = {
			animals = 170,
			food = 205,
			home = 159,
			nature = 150,
			things = 79,
			people = 61,
			places = 58,
			transport = 42,
			body = 40,
			clothes = 38,
			sports = 34,
			school = 34,
			music = 28,
			toys = 22,
			tech = 19,
			tools = 17,
			space = 4,
		},
		titles = { book_space = true, sharpshooter = true },
		title = "sharpshooter",
	})
	BookBoard.open("book")
	local bg = M.playerGui:FindFirstChild("Hit95Book")
	for _, d in bg:GetDescendants() do
		if d.Name == "Page_food" then
			M.click(d)
		end
	end
	task.wait(0.05)
	for _, sz in SIZES do
		BookBoard.layout(sz[2], sz[3])
		local file = "13_wordbook" .. sz[1]
		fs.writeFile(outDir .. "/" .. file .. ".html", Preview.html(M.unwrap(bg), sz[2], sz[3], BACK))
		table.insert(index, string.format("%s %d %d", file, sz[2], sz[3]))
	end
	BookBoard.open("titles")
	BookBoard.layout(1280, 720)
	fs.writeFile(outDir .. "/13b_titles.html", Preview.html(M.unwrap(bg), 1280, 720, BACK))
	table.insert(index, "13b_titles 1280 720")
end

fs.writeFile(outDir .. "/index.txt", table.concat(index, "\n") .. "\n")
print("wrote " .. #index .. " previews to " .. outDir)
