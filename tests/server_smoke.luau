-- The server against a mocked Roblox (handoff 11.9), with the real lobby and
-- chambers built from real Lune instances:
--   * the Atrium has six pads; standing on one joins its table; PLAY alone
--     says NEED 1 MORE PLAYER; two players (or a player and a test bot)
--     start a countdown, then a chamber with one podium each;
--   * a whole game runs to the results and everyone goes back to the lobby;
--   * the live games list shows the game and WATCH puts a player in the
--     gallery with public information only;
--   * the Core Lab scores clues privately and says why it refuses words;
--   * network secrets audit: a secret word is pushed to its setter only.
--   lune run tests/server_smoke
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local task = require("@lune/task")
local H = require("./harness")
local Mock = require("./mock_roblox")

local env = Mock.environment(H.node("src/shared"))
local realWorld = roblox.Instance.new("Folder")
realWorld.Name = "Workspace"
local real = {
	Instance = roblox.Instance,
	Enum = roblox.Enum,
	workspace = realWorld,
	CFrame = roblox.CFrame,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	Color3 = roblox.Color3,
	UDim2 = roblox.UDim2,
	UDim = roblox.UDim,
	task = task,
	game = env.game,
}
H.setGlobals(real)
local LobbyBuilder = H.load("src/server/World/LobbyBuilder")
local ChamberBuilder = H.load("src/server/World/ChamberBuilder")
H.setGlobals({ Instance = env.Instance, Enum = env.Enum, workspace = env.workspace, Random = env.Random })

local Net = H.shared("Net")
local Config = H.shared("Config")
Net.RateLimit, Net.ActRateLimit, Net.StreamRateLimit = math.huge, math.huge, math.huge
local WordData = H.load("src/server/Core/WordData")
WordData.init(function(name)
	return luau.load(fs.readFile("src/serverdata/WordData/" .. name .. ".luau"), { debugName = name })()
end)
H.setGlobals({ Enum = roblox.Enum })
local TableService = H.load("src/server/Game/TableService")
local CoreLabService = H.load("src/server/Game/CoreLabService")
TableService.world = realWorld

local pushes = {}
Net.watchPushes(function(to, event, data)
	table.insert(pushes, { to = to, event = event, data = data })
end)

local lobby = LobbyBuilder.build(realWorld)
TableService.init(lobby)
CoreLabService.init()

local function playerAt(id, name, pos)
	local p = Mock.player(env, id, name)
	local ch = roblox.Instance.new("Model")
	local root = roblox.Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.CFrame = roblox.CFrame.new(pos)
	root.Parent = ch
	p._props.Character = ch
	return p, root
end

local function padPos(i)
	return lobby.pads[i].cframe.Position + roblox.Vector3.new(0, 3, 0)
end

local function steps(seconds, dt)
	dt = dt or 0.5
	local t = 0
	while t < seconds do
		TableService.step(dt)
		t += dt
	end
end

H.test(
	"boot: every start() returns at once, in the order init.server calls them (the owner couldn't start a game)",
	function()
		-- DataService.start() was the autosave loop itself and never returned, so
		-- TableService.start() (the lobby loop: pads, countdowns) never ran.
		local fs = require("@lune/fs")
		local DataService = H.load("src/server/Services/DataService")
		local spawned = 0
		DataService.spawn = function()
			spawned += 1 -- (the loop itself isn't run: it would outlive the test)
		end
		local boot = fs.readFile("src/server/init.server.luau")
		local order = {}
		for name in string.gmatch(boot, "\n(%w+)%.start%(%)") do
			table.insert(order, name)
		end
		H.truthy(table.find(order, "TableService") ~= nil, "init.server never starts the lobby loop")
		local Leaderboards = H.load("src/server/Services/Leaderboards")
		local loops = 0
		Leaderboards.loopSpawn = function()
			loops += 1
		end
		local GameAdmin = H.load("src/server/Game/GameAdmin")
		local adminLoops = 0
		GameAdmin.spawn = function()
			adminLoops += 1
		end
		local mods = {
			DataService = DataService,
			TableService = TableService,
			Leaderboards = Leaderboards,
			GameAdmin = GameAdmin,
		}
		for _, name in order do
			local mod = mods[name]
			H.truthy(mod ~= nil, "unknown start() in init.server: " .. name)
			local returned = false
			local thread = task.spawn(function()
				mod.start()
				returned = true
			end)
			H.truthy(returned, name .. ".start() never returned: everything after it in the boot never runs")
			local _ = thread
		end
		H.truthy(spawned >= 1, "the autosave loop wasn't started")
		H.eq(loops, 1, "the leaderboard loop wasn't started")
	end
)

H.test("the Atrium: six pads with signs, a spawn, the kiosks", function()
	H.eq(#lobby.pads, 6)
	H.truthy(lobby.spawn, "no spawn")
	H.truthy(lobby.kiosks.CoreLab, "no Core Lab kiosk")
	for _, pad in lobby.pads do
		H.truthy(pad.sign and pad.sign:GetAttribute("Pad") == pad.index, "sign missing")
	end
end)

local p1, root1 = playerAt(101, "Mia", padPos(1))
local p2, root2 = playerAt(102, "Jay", roblox.Vector3.new(0, 3, -50))
local p3 = playerAt(103, "Noor", roblox.Vector3.new(10, 3, -50))

H.test("PLAY alone on a pad says NEED 1 MORE PLAYER; off a pad, where to go", function()
	steps(0.5)
	local r = Net.call(p1, "play", {})
	H.truthy(r and not r.ok and r.text == "NEED 1 MORE PLAYER", "got " .. tostring(r and r.text))
	r = Net.call(p2, "play", {})
	H.truthy(r and not r.ok and string.find(r.text, "PAD") ~= nil, "off-pad PLAY should say to stand on a pad")
end)

H.test("two players start a countdown, then a chamber with a podium each", function()
	root2.CFrame = roblox.CFrame.new(padPos(1) + roblox.Vector3.new(2, 0, 0))
	steps(0.5)
	local r = Net.call(p1, "play", { mode = "Quick" })
	H.truthy(r and r.ok, "PLAY refused")
	steps(16)
	local t = TableService.tables()[1]
	H.truthy(t.match, "no match after the countdown")
	H.eq(#t.chamber.podiums, 2)
	H.truthy(t.quick, "the host's Quick choice was lost")
	local gotChamber = false
	for _, e in pushes do
		if e.to == p1 and e.event == "chamber" then
			gotChamber = true
		end
	end
	H.truthy(gotChamber, "no chamber push")
end)

H.test("the live games list shows it, and WATCH puts a player in the gallery", function()
	local games = Net.call(p3, "liveGames")
	H.eq(#games, 1)
	local g = games[1]
	-- host, players, Full/Quick, round and stage, what's on, time (public only)
	H.truthy(type(g.host) == "string" and g.host ~= "", "no host")
	H.eq(#g.players, 2)
	H.eq(g.mode, "QUICK")
	H.eq(g.round, 1)
	H.truthy(type(g.stage) == "number" and type(g.seconds) == "number", "no stage or time")
	H.truthy(type(g.phaseLabel) == "string" and g.phaseLabel ~= "", "no phase in plain words")
	for k in g do
		H.truthy(k ~= "secret" and k ~= "word" and k ~= "envelope", "LIVE GAMES carries " .. k)
	end
	H.truthy(Net.call(p3, "watch", { index = g.index }), "watch refused")
	local t = TableService.tables()[1]
	H.truthy(table.find(t.watchers, p3), "not watching")
	H.eq(Net.call(p3, "liveGames")[1].watchers, 1)
	-- the LIVE GAMES board over the doors gets the game's row
	local before = #pushes
	steps(TableService.LiveBoardEvery + 1, 1)
	local row = nil
	for i = before + 1, #pushes do
		local e = pushes[i]
		if e.to == p1 and e.event == "board" and e.data.id == "live" then
			row = e.data.rows[1]
		end
	end
	H.truthy(row ~= nil, "no LIVE GAMES board push")
	H.truthy(string.find(row.name, "DOOR " .. g.index, 1, true) ~= nil, "board row: " .. tostring(row.name))
end)

H.test("the setter's lift glides up during their turn, and the others stay down", function()
	local t = TableService.tables()[1]
	local m = t.match
	local guard = 0
	while m.phase ~= "clue" and guard < 400 do
		steps(1, 0.5)
		guard += 1
	end
	H.eq(m.phase, "clue")
	steps(3, 0.1)
	local setterIdx = t.seatOf[m.turn.setter.key]
	for idx, pod in t.chamber.podiums do
		local top = pod.lift.CFrame.Position.Y + pod.lift.Size.X / 2 - t.chamber.origin.Position.Y
		local want = Config.Chamber.LiftTop + (if idx == setterIdx then Config.Chamber.SetterRise else 0)
		H.truthy(math.abs(top - want) < 0.01, string.format("lift %d at %.2f, want %.2f", idx, top, want))
	end
	-- the setter (a person) rode up with it
	local s = m.byKey[m.turn.setter.key]
	if s.player then
		local root = s.player.Character.HumanoidRootPart
		local feet = root.CFrame.Position.Y - 3
		local stand = t.chamber.podiums[setterIdx].stand.Position.Y + Config.Chamber.SetterRise
		H.truthy(math.abs(feet - stand) < 0.05, "the setter didn't ride the lift")
	end
end)

H.test("a whole game runs to the results; players go back to the lobby", function()
	local t = TableService.tables()[1]
	local m = t.match
	-- run to the results and check the lifts rise by placement
	local guard = 0
	while m.phase ~= "results" and guard < 5000 do
		steps(1, 1)
		guard += 1
	end
	H.eq(m.phase, "results")
	steps(3, 0.1)
	for _, row in m.results.rows do
		local idx = t.seatOf[row.key]
		local pod = t.chamber.podiums[idx]
		local top = pod.lift.CFrame.Position.Y + pod.lift.Size.X / 2 - t.chamber.origin.Position.Y
		local want = Config.Chamber.LiftTop + (Config.Chamber.PlaceRise[row.place] or 0)
		H.truthy(math.abs(top - want) < 0.01, string.format("place %d lift at %.2f, want %.2f", row.place, top, want))
	end
	steps(2400, 1)
	H.truthy(m.ended, "game did not end: " .. m.phase)
	H.truthy(t.match == nil, "table still holds the match")
	local results = false
	for _, e in pushes do
		if e.to == p1 and e.event == "m" and e.data.e == "results" then
			results = true
		end
	end
	H.truthy(results, "no results")
	-- coins: each person at the table is paid, with the reasons; watchers aren't
	local paid = {}
	for _, e in pushes do
		if e.event == "rewards" then
			paid[e.to] = e.data
		end
	end
	H.truthy(paid[p1] and paid[p2], "the players weren't paid")
	H.truthy(paid[p3] == nil, "a watcher was paid")
	H.truthy(paid[p1].coins == 0 or #paid[p1].lines > 0, "coins without reasons")
	local spawnDist = (root1.CFrame.Position - lobby.spawn.CFrame.Position).Magnitude
	H.truthy(spawnDist < 12, "player not back at the lobby spawn")
end)

H.test("network secrets audit: a secret word goes to its setter only, envelopes to their owner", function()
	local count = 0
	for _, e in pushes do
		if e.event == "m" and e.data.e == "secret" then
			count += 1
			-- the setter of that turn received it; nobody else got this event
			for _, f in pushes do
				if f ~= e and f.event == "m" and f.data.e == "secret" and f.data.d.word == e.data.d.word then
					H.truthy(f.to == e.to, "secret pushed to two players")
				end
			end
		end
		if e.event == "m" and e.data.e == "envelope" then
			H.truthy(e.to ~= p3, "a watcher got an envelope")
		end
	end
	H.truthy(count > 0, "no secrets were pushed at all")
end)

H.test("test bots join a table in Studio and play a game with one person", function()
	root1.CFrame = roblox.CFrame.new(padPos(2))
	steps(0.5)
	local r = Net.call(p1, "addBots", { n = 2 })
	H.truthy(r and r.ok and r.bots == 2, "bots not added")
	H.truthy(Net.call(p1, "play", {}).ok, "PLAY refused with bots")
	steps(16)
	local t = TableService.tables()[2]
	H.truthy(t.match, "no match with bots")
	H.eq(#t.match.seats, 3)
	local m = t.match
	steps(4000, 1)
	H.truthy(m.ended, "bot game did not end: " .. m.phase)
	-- the bots gave clues
	local clues = 0
	for _, e in pushes do
		if e.to == p1 and e.event == "m" and e.data.e == "clue" and not e.data.d.core then
			clues += 1
		end
	end
	H.truthy(clues > 0, "bots gave no clues")
end)

H.test("the Core Lab scores clues privately and says why it refuses", function()
	local r = Net.call(p1, "labStart", {})
	H.truthy(r and r.ok, "lab start failed")
	task.wait(0.8)
	local c = Net.call(p1, "labClue", { text = "spoon" })
	H.truthy(c.ok or c.code == "gives_away", "clue failed: " .. tostring(c.text))
	task.wait(0.8)
	c = Net.call(p1, "labClue", { text = "hello" })
	H.eq(c.code, "cant_use")
	task.wait(0.8)
	c = Net.call(p1, "labClue", { text = "hot dog" })
	H.eq(c.code, "one_word")
	local list = Net.call(p1, "labList")
	-- (15 to 60 words since the similarity scale; every one at 95%+)
	H.truthy(list.ok and #list.list >= Config.Scale.TopMin and #list.list <= Config.Scale.TopMax, "95% list missing")
	for _, e in list.list do
		H.truthy(e.score >= Config.Scale.Pass, e.word .. " in the 95% list at " .. e.score)
	end
	-- envelope words are refused for players outside admin mode
	env.services.RunService.studio = false
	local env1 = WordData.envelope()[1].word
	-- (p1 is the mock experience's creator, CreatorId 101, so an admin: use p2)
	r = Net.call(p2, "labStart", { word = env1 })
	H.truthy(not r.ok, "an envelope word was allowed in the Core Lab")
	r = Net.call(p1, "labStart", { word = env1 })
	H.truthy(r.ok, "the creator (admin) can test any word")
	env.services.RunService.studio = nil
end)

H.test("the chamber matches the layout (10.1): podiums at radius 25, the Core 16 up", function()
	local c = ChamberBuilder.build(realWorld, roblox.CFrame.new(5000, 0, 0), 6, "LayoutCheck")
	for _, pod in c.podiums do
		local rel = pod.stand.Position - c.origin.Position
		local r = roblox.Vector2.new(rel.X, rel.Z).Magnitude
		H.truthy(math.abs(r - 25.9) < 0.2, "podium stand at radius " .. r)
	end
	H.truthy(math.abs(c.core.CFrame.Position.Y - 16) < 0.01, "Core height")
	H.eq(#c.display, 24)
	c.model:Destroy()
end)

H.test(
	"the filter pre-check: hidden words banned everywhere, context-only hits kept, saved and resumed, never in Studio",
	function()
		local FilterAudit = H.load("src/server/Services/FilterAudit")
		local WordRules = H.load("src/server/Core/WordRules")
		FilterAudit.reset()
		local saved = {}
		FilterAudit.store = {
			GetAsync = function(_, k)
				return saved[k]
			end,
			SetAsync = function(_, k, v)
				saved[k] = v
			end,
		}
		FilterAudit.wait = function() end
		-- the mock filter hides two words always, and a third only next to others
		local bad1, bad2, context = WordData.word(7), WordData.word(4321), WordData.word(90)
		local calls = 0
		FilterAudit.filter = function(text)
			calls += 1
			local out = {}
			local parts = string.split(text, " ")
			for _, w in parts do
				local hide = w == bad1 or w == bad2 or (w == context and #parts > 1)
				table.insert(out, if hide then string.rep("#", #w) else w)
			end
			return table.concat(out, " ")
		end
		-- Studio doesn't filter: refused there
		FilterAudit.isStudio = function()
			return true
		end
		local fake = { UserId = 1, Parent = game }
		local msg, ok = FilterAudit.command(fake :: any, "start")
		H.eq(ok, false, "ran in Studio")
		H.truthy(string.find(msg, "live server", 1, true), msg)
		FilterAudit.isStudio = function()
			return false
		end
		-- a few batches, then stop: progress saved
		for _ = 1, 5 do
			H.truthy(FilterAudit.step(1), "a step failed: " .. tostring(FilterAudit.lastError))
		end
		H.truthy(saved.progress == nil or saved.progress.nextId == 0, "saved too early")
		FilterAudit.command(fake :: any, "stop")
		H.truthy(saved.progress and saved.progress.nextId > 100, "progress not saved")
		H.truthy(WordRules.isBanned(7), "a hidden word wasn't banned")
		H.truthy(not WordRules.isBanned(90), "a word hidden only in context was banned")
		-- a new server picks up where it stopped
		local at = saved.progress.nextId
		FilterAudit.reset()
		FilterAudit.store = {
			GetAsync = function(_, k)
				return saved[k]
			end,
			SetAsync = function(_, k, v)
				saved[k] = v
			end,
		}
		H.truthy(FilterAudit.step(1))
		H.truthy(saved.progress.nextId == at, "the saved copy moved without a save")
		local guard = 0
		while FilterAudit.step(1) do
			guard += 1
			assert(guard < 20000, "never finished")
		end
		H.truthy(string.find(FilterAudit.status(), "DONE", 1, true), FilterAudit.status())
		H.truthy(WordRules.isBanned(4321), "the second hidden word wasn't banned")
		H.truthy(calls < WordData.count() / 10, "not batched: " .. calls .. " calls")
		-- clean up: lift the test bans
		local ReportService = H.load("src/server/Services/ReportService")
		ReportService.change({ kind = "unban", word = bad1 })
		ReportService.change({ kind = "unban", word = bad2 })
		FilterAudit.reset()
	end
)

if not H.summary() then
	process.exit(1)
end
