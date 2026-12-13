-- The client under Lune with real instances, against a scripted server
-- (handoff 11.9): the real HUD driven through the lobby, practice, picking a
-- word, giving clues with spelling help, guessing with a token, the reveal,
-- the results and the Core Lab. A wrong property name or value type fails.
-- Also: PLAY stays bottom middle, the goal line always says what to do, no
-- button is covered, and the HUD pieces never overlap at any screen size.
--   lune run tests/client_smoke
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local task = require("@lune/task")
local H = require("./harness")
local M = require("./mock_client")

local calls = {}
local replies: { [string]: any } = {}
local function server(action, payload)
	table.insert(calls, { action = action, payload = payload })
	local r = replies[action]
	if type(r) == "function" then
		return r(payload)
	end
	if r ~= nil then
		return r
	end
	return { ok = true }
end

local function lastCall(action)
	for i = #calls, 1, -1 do
		if calls[i].action == action then
			return calls[i]
		end
	end
	return nil
end

local env = M.environment(H.node("src/shared"), server)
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
local Enum = roblox.Enum

local function find(name)
	for _, d in gui:GetDescendants() do
		if d.Name == name then
			return d
		end
	end
	return nil
end
local function button(text)
	return M.findButtons(gui, text)[1]
end
local function visible(inst)
	local i = inst
	while i and i ~= gui do
		if i.Visible == false then
			return false
		end
		i = i.Parent
	end
	return true
end
local function lastAct(kind)
	for i = #M.acts, 1, -1 do
		local a = M.acts[i]
		if a.action == "m" and a.payload.k == kind then
			return a.payload
		end
	end
	return nil
end
local function settle()
	task.wait(0.05)
	M.step()
end
local function click(b)
	M.click(b)
	settle()
end
local function typeInto(box, text)
	box:CaptureFocus()
	M.focused = box
	box.Text = text
	M.pressKey(Enum.KeyCode.Return)
	settle()
end
local function push(e, d)
	M.push("m", { e = e, d = d })
	task.wait()
	M.step()
end

local seats = {
	{ key = 101, name = "Tester", color = 1, points = 0, connected = true },
	{ key = 202, name = "Mia", color = 2, points = 0, connected = true },
	{ key = 303, name = "Jay", color = 3, points = 0, connected = true },
}
local function state(phase, extra)
	local s =
		{ phase = phase, timer = 30, round = 1, rounds = 2, quick = false, seats = seats, order = { 101, 202, 303 } }
	for k, v in extra or {} do
		s[k] = v
	end
	return s
end
local function turn(setter, extra)
	local t = { setter = setter, stage = 1, cluesLeft = 8, clues = {}, locked = {}, wrong = {} }
	for k, v in extra or {} do
		t[k] = v
	end
	return t
end

H.test("the lobby: PLAY bottom middle, the goal line says where to go", function()
	H.truthy(gui, "no HUD")
	local play = find("Play")
	H.truthy(play and visible(play), "PLAY hidden")
	H.eq(play.AnchorPoint, roblox.Vector2.new(0.5, 1))
	H.truthy(string.find(find("Goal").Text, "PAD") ~= nil, "goal line doesn't say to stand on a pad")
	H.truthy(button("LIVE GAMES") and button("CORE LAB"), "lobby buttons missing")
end)

H.test("PLAY alone says why (NEED 1 MORE PLAYER)", function()
	replies.play = { ok = false, text = "NEED 1 MORE PLAYER", offerDaily = true }
	click(find("Play"))
	H.eq(find("Message").Text, "NEED 1 MORE PLAYER")
	H.truthy(find("Message").Visible, "message not shown")
	-- it offers DAILY WORD or FIND A TABLE
	H.truthy(visible(find("PlayChoice")), "no DAILY WORD / FIND A TABLE choice")
	click(find("FindChoice"))
	H.eq(calls[#calls].action, "findTable")
	H.truthy(not find("PlayChoice").Visible, "the choice stayed open")
end)

H.test(
	"Daily Word: the choice opens it, guesses go to the server, the result and best guesses show, HINT waits",
	function()
		replies.play = { ok = false, text = "STAND ON A PAD BY A DOOR TO JOIN A TABLE", offerDaily = true }
		click(find("Play"))
		local state = {
			count = 0,
			guesses = {},
			found = false,
			streak = 0,
			hintReady = false,
			hintIn = 25,
			finds = 3,
			resetIn = 3600 * 5,
		}
		replies["daily.get"] = function()
			local v = table.clone(state)
			v.ok = true
			return v
		end
		replies["daily.guess"] = function(payload)
			state.count += 1
			table.insert(state.guesses, { w = string.upper(payload.text), s = 96.2 })
			return { ok = true, word = string.upper(payload.text), score = 96.2, hit95 = true, count = state.count }
		end
		click(find("DailyChoice"))
		task.wait(0.1)
		M.step()
		local dg = M.playerGui:FindFirstChild("Hit95Daily")
		H.truthy(dg and dg.Daily.Visible, "Daily Word didn't open")
		H.truthy(M.countText(dg, "3 FOUND IT TODAY") == 1, "no count of finds")
		local hint = dg.Daily.Board.Hint
		H.truthy(M.countText(hint, "HINT IN 25") == 1, "HINT isn't waiting")
		local box = dg.Daily.Board.Box
		box.Text = "ocean"
		click(dg.Daily.Board.Guess)
		task.wait(0.1)
		M.step()
		H.eq(calls[#calls - 1].action, "daily.guess")
		H.eq(calls[#calls - 1].payload.text, "ocean")
		H.truthy(M.countText(dg, "HIT 95!") >= 1, "no HIT 95! stamp")
		H.truthy(dg.Daily.Board:FindFirstChild("Row1") ~= nil, "the guess isn't listed")
		H.truthy(M.countText(dg, "1 GUESSES SO FAR") == 1, "no guess count")
		-- found: the box goes, the find shows
		state.found = true
		state.word = "SEA"
		state.streak = 4
		replies["daily.guess"] =
			{ ok = true, word = "SEA", score = 100, found = true, count = 2, coins = 60, streak = 4 }
		dg.Daily.Board.Box.Text = "sea"
		click(dg.Daily.Board.Guess)
		task.wait(0.1)
		M.step()
		H.eq(dg.Daily.Board:FindFirstChild("Box"), nil, "the box stayed after the find")
		H.truthy(M.countText(dg, "FOUND IT: SEA") == 1, "the find isn't shown")
		H.truthy(M.countText(dg, "STREAK 4") == 1, "no streak")
		click(dg.Daily.Board.Close)
		H.truthy(not dg.Daily.Visible)
		replies["daily.get"] = nil
		replies["daily.guess"] = nil
		replies.play = nil
	end
)

H.test("door signs follow the server", function()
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
	H.truthy(
		string.find(find("Play"):FindFirstChild("Label").Text, "STARTING 9") ~= nil,
		"PLAY doesn't show the countdown"
	)
	H.truthy(find("Mode").Visible, "the host can't pick the mode")
	Hud.setPad(nil)
end)

H.test("a chamber: practice box sends practice entries, READY works", function()
	M.push("chamber", {
		info = { podiums = {}, core = roblox.Vector3.new(0, 16, 0), origin = roblox.Vector3.new(), display = {} },
		you = 101,
	})
	task.wait()
	push("state", state("practice"))
	local box = find("Box")
	H.truthy(box.Visible, "no box in practice")
	H.eq(box.PlaceholderText, "TYPE ANY WORD")
	typeInto(box, "puppy")
	local a = lastAct("practice")
	H.truthy(a and a.d.text == "puppy", "practice entry not sent")
	H.truthy(find("Ready").Visible, "no READY")
	click(find("Ready"))
	H.truthy(lastAct("ready"), "READY not sent")
	push("practice", { board = { { name = "Mia", score = 88.2 }, { name = "Tester", score = 71.5 } } })
	H.truthy(find("PracticeBoard").Visible, "no practice board")
	H.eq(M.countText(find("PracticeBoard"), "PUPPY"), 0, "the practice board showed a word")
end)

H.test("the setter picks a word from the envelope", function()
	push("envelope", {
		words = {
			{ id = 1, word = "DOG", used = false },
			{ id = 2, word = "VOLCANO", used = false },
			{ id = 3, word = "PIZZA", used = true },
			{ id = 4, word = "GUITAR", used = false },
			{ id = 5, word = "LIGHTHOUSE", used = false },
		},
	})
	push("state", state("pick", { turn = turn(101) }))
	local env_ = find("Envelope")
	H.truthy(env_.Visible, "no envelope picker")
	click(button("VOLCANO"))
	local a = lastAct("pick")
	H.truthy(a and a.d.id == 2, "pick not sent")
	push("state", state("pick", { turn = turn(202) }))
	H.truthy(not find("Envelope").Visible, "a guesser saw the picker")
end)

H.test("clues: TYPE A CLUE, spelling chips, rejections in plain words", function()
	push("secret", { word = "VOLCANO", id = 2 })
	push("state", state("clue", { turn = turn(101) }))
	local box = find("Box")
	H.truthy(box.Visible and box.PlaceholderText == "TYPE A CLUE", "no clue box")
	H.truthy(
		find("Secret").Visible and string.find(find("Secret").Text, "VOLCANO") ~= nil,
		"the setter can't see their word"
	)
	H.truthy(string.find(find("Goal").Text, "95%%") ~= nil, "goal line doesn't say 95%")
	typeInto(box, "lava")
	H.eq(lastAct("clue").d.text, "lava")
	push("suggest", { choices = { "ELEPHANT", "ELEPHANTS" } })
	H.truthy(find("Chips").Visible, "no DID YOU MEAN chips")
	click(button("ELEPHANT?"))
	H.eq(lastAct("clue").d.text, "ELEPHANT")
	push("reject", { code = "gives_away", text = "THAT GIVES YOUR WORD AWAY" })
	H.eq(find("Message").Text, "THAT GIVES YOUR WORD AWAY")
	push("clue", { word = "LAVA", score = 91.2, stage = 1, core = false, locked = false, cluesLeft = 7 })
	push(
		"state",
		state("clue", {
			turn = turn(101, {
				clues = { { word = "LAVA", score = 91.2, stage = 1, locked = false, core = false } },
				cluesLeft = 7,
			}),
		})
	)
	H.truthy(find("Clues").Visible, "no clue list")
	H.truthy(M.countText(find("Clues"), "LAVA") >= 1, "the clue isn't listed")
end)

H.test("guessers: type early, LOCK IN, the Extra Guess opens a second box", function()
	push("state", state("clue", { turn = turn(202) }))
	local box = find("Box")
	H.truthy(box.Visible and box.PlaceholderText == "YOUR ANSWER", "guessers can't type early")
	H.truthy(string.find(find("Goal").Text, "START TYPING") ~= nil, "goal line for guessers")
	box.Text = "dog"
	settle()
	click(find("Token"))
	H.truthy(lastAct("token"), "token not sent")
	push("tokenOpen", {})
	push("state", state("guess", { turn = turn(202) }))
	H.truthy(find("Box2").Visible, "no second answer box")
	-- the spelling choices and the message stay clear of both boxes (the
	-- owner couldn't see them with the second box open)
	push("suggest", { choices = { "ELEMENT" } })
	push("reject", { code = "slow_down", text = "SLOW DOWN" })
	local function rectIn(f)
		local p, sz = f.Position, f.Size
		local w = sz.X.Scale * 560 + sz.X.Offset
		local x = p.X.Scale * 560 + p.X.Offset - f.AnchorPoint.X * w
		local y = p.Y.Offset - f.AnchorPoint.Y * sz.Y.Offset
		return { x = x, y = y, w = w, h = sz.Y.Offset }
	end
	local function hits(a, b)
		return a.x < b.x + b.w and b.x < a.x + a.w and a.y < b.y + b.h and b.y < a.y + a.h
	end
	for _, name in { "Chips", "Message" } do
		for _, b in { "Box", "Box2" } do
			H.truthy(not hits(rectIn(find(name)), rectIn(find(b))), name .. " sits under " .. b)
		end
	end
	H.truthy(not hits(rectIn(find("Chips")), rectIn(find("Message"))), "the chips sit on the message")
	find("Box2").Text = "puppy"
	settle()
	click(find("Lock"))
	local found1, found2 = false, false
	for _, a in M.acts do
		if a.action == "m" and a.payload.k == "guess" then
			if a.payload.d.slot == 1 and a.payload.d.text == "dog" then
				found1 = true
			end
			if a.payload.d.slot == 2 and a.payload.d.text == "puppy" and a.payload.d.lock then
				found2 = true
			end
		end
	end
	H.truthy(found1 and found2, "both answers should be sent, slot 2 locking both")
	push("state", state("guess", { turn = turn(202, { locked = { 101 } }) }))
	H.truthy(string.find(find("Goal").Text, "LOCKED IN") ~= nil, "goal line after locking in")
end)

H.test("the reveal, a new stage, the turn end and the results", function()
	push("reveal", {
		results = { { key = 101, answers = { { word = "DOG", correct = false, fixed = false } }, correct = false } },
		anyCorrect = false,
		setter = 202,
		setterPoints = 1,
		guessPoints = 1,
		stage = 1,
	})
	H.truthy(find("Banner").Visible, "no reveal banner")
	push("stage", { stage = 2, setterPoints = 1 })
	push(
		"turnEnd",
		{ word = "VOLCANO", setter = 202, correct = {}, best = { { word = "LAVA", score = 99.1 } }, setterLeft = false }
	)
	push("results", {
		rows = {
			{ key = 202, name = "Mia", points = 6, place = 1 },
			{ key = 101, name = "Tester", points = 2, place = 2 },
		},
		stats = {
			bestClue = { name = "Mia", score = 97.3 },
			fastest = { name = "Tester", time = 4.2 },
			defence = { name = "Mia", points = 6 },
		},
	})
	H.truthy(find("Results").Visible, "no results")
	push("rewards", {
		coins = 240,
		lines = { { label = "FINISHED THE GAME", coins = 60 }, { label = "2 CORRECT GUESSES", coins = 60 } },
	})
	local rewards = find("Rewards")
	H.truthy(rewards and rewards.Visible ~= false, "no rewards box on the results")
	H.eq(rewards.Total:GetAttribute("Coins"), 240)
	H.truthy(M.countText(rewards, "2 CORRECT GUESSES") >= 1, "the reasons aren't listed")
	H.truthy(button("PLAY AGAIN") and button("LOBBY"), "results buttons")
	replies.again = true
	click(button("PLAY AGAIN"))
	local asked = false
	for _, c in calls do
		if c.action == "again" then
			asked = true
		end
	end
	H.truthy(asked, "PLAY AGAIN not sent")
	replies.toLobby = true
	click(button("LOBBY"))
	H.eq(Hud.state().phase, "lobby")
	H.truthy(find("Play").Visible, "PLAY not back in the lobby")
end)

H.test("the Core Lab: pick a word, type clues, see scores, the 95% list", function()
	replies.labWords = { words = { "ANCHOR", "CASTLE" }, admin = false }
	replies.labStart = { ok = true, word = "CASTLE", admin = false }
	replies.labClue = function(p)
		if p.text == "elefant" then
			return { ok = false, code = "suggest", choices = { "ELEPHANT" } }
		end
		return {
			ok = true,
			word = string.upper(p.text),
			score = 96.4,
			band = "gold",
			label = "LOCKED IN!",
			clues = 1,
			first95 = true,
		}
	end
	replies.labList = { ok = true, list = { { word = "PALACE", score = 99 } } }
	click(button("CORE LAB"))
	local lab = find("CoreLab")
	H.truthy(lab.Visible, "no Core Lab")
	H.truthy(M.countText(lab, "CASTLE") >= 1, "the word isn't shown")
	local input
	for _, d in lab:GetDescendants() do
		if d:IsA("TextBox") then
			input = d
		end
	end
	typeInto(input, "fortress")
	H.truthy(M.countText(lab, "FORTRESS") >= 1, "the score row isn't shown")
	H.truthy(M.countText(lab, "95% IN 1 CLUES") >= 1, "no first-95 line")
	typeInto(input, "elefant")
	H.truthy(M.countText(lab, "DID YOU MEAN") >= 1, "no spelling help in the lab")
	click(M.findButtons(lab, "95% LIST")[1])
	H.truthy(M.countText(lab, "PALACE") >= 1, "the 95% list isn't shown")
	click(M.findButtons(lab, "CLOSE")[1])
	H.truthy(not lab.Visible, "the lab didn't close")
	H.truthy(find("Play").Visible, "PLAY not back after the lab")
end)

H.test("the Core: rings spin, a clue spins it up, then the score lands", function()
	local CoreFx = H.load("src/client/CoreFx")
	local ChamberBuilder = H.load("src/server/World/ChamberBuilder")
	local holder = roblox.Instance.new("Folder")
	local c = ChamberBuilder.build(holder, roblox.CFrame.new(0, 0, 0), 4, "FxCheck")
	CoreFx.attach(c.model)
	H.truthy(CoreFx.attached(), "CoreFx didn't attach")
	local ring1 = c.coreRings[1]
	local before = ring1.CFrame
	for _ = 1, 10 do
		CoreFx.step(1 / 60)
	end
	H.truthy((ring1.CFrame.LookVector - before.LookVector).Magnitude > 1e-3, "the rings don't spin")
	-- a SO CLOSE clue: nothing lands during the spin-up
	CoreFx.clue(91.2)
	CoreFx.step(CoreFx.SpinUp * 0.5)
	H.eq(CoreFx.state().score, nil)
	for _ = 1, 90 do
		CoreFx.step(1 / 60)
	end
	local lit = 0
	for _, seg in c.coreLights[1] do
		if seg.Transparency == 0 then
			lit += 1
		end
	end
	H.eq(lit, math.floor(91.2 / 100 * ChamberBuilder.CoreSegments + 0.5))
	H.truthy(c.model:FindFirstChild("CoreFlare", true) == nil, "a flare fired under 95%")
	-- the energy layers (graphics standard): pool and well, shell, pull-in,
	-- column, orbs, all from the Core's own sheets
	local energy = c.model:FindFirstChild("CoreEnergy")
	H.truthy(energy, "no energy layers on the Core")
	for _, name in { "CorePool", "CoreWell", "Shell", "Column", "Orb1", "Orb2", "Orb3" } do
		H.truthy(energy:FindFirstChild(name, true), "the Core has no " .. name)
	end
	local pool = energy:FindFirstChild("CorePool") :: any
	local well = energy:FindFirstChild("CoreWell") :: any
	H.truthy(pool.Size.X > well.Size.X and well.Size.X >= 11, "the grounds are too small")
	H.truthy(pool.Size.X <= H.shared("Config").Chamber.DaisRadius * 2, "the pool hangs off the dais")
	local TexIds = H.shared("TexIds")
	local own = {}
	for name, id in TexIds do
		own["rbxassetid://" .. tostring(id)] = string.sub(name, 1, #CoreFx.Prefix) == CoreFx.Prefix
	end
	local function checkOwn(root: Instance)
		for _, d in root:GetDescendants() do
			local tex = if d:IsA("ParticleEmitter")
					or d:IsA("Beam")
					or d:IsA("Trail")
				then d.Texture
				elseif d:IsA("ImageLabel") then d.Image
				else nil
			if tex and tex ~= "" then
				H.truthy(own[tex] == true, d:GetFullName() .. " uses a texture that isn't the Core's own")
			end
		end
	end
	checkOwn(energy)
	-- a spin-up drags light in harder
	local pull = energy:FindFirstChild("Pull", true) :: any
	local idleRate = pull.Rate
	-- the segments stay on their ring as it turns
	local seg = c.coreLights[2][5]
	local want = c.coreRings[2].CFrame * seg:GetAttribute("RingLocal")
	H.truthy((seg.CFrame.Position - want.Position).Magnitude < 1e-3, "a light segment left its ring")
	-- 95%: the gem goes gold, then the staged flare plays and clears away
	CoreFx.clue(96.4)
	CoreFx.step(CoreFx.SpinUp * 0.6)
	H.truthy(pull.Rate > idleRate * 2, "a spin-up doesn't drag light in")
	CoreFx.step(CoreFx.SpinUp * 0.4 + 0.01)
	local flare = c.model:FindFirstChild("CoreFlare", true)
	H.truthy(flare, "no 95% flare")
	for _, name in { "Close", "Flash", "Shaft", "Shock", "SparkRain" } do
		H.truthy(flare:FindFirstChild(name, true), "the flare has no " .. name)
	end
	checkOwn(flare)
	-- the phases: the ring closes, then the shockwave spreads past the dais
	local close = flare:FindFirstChild("Close") :: any
	local closeStart = close.Size.X
	local shock = flare:FindFirstChild("Shock") :: any
	for _ = 1, 50 do
		CoreFx.step(1 / 60)
	end
	H.truthy(close.Size.X < closeStart * 0.5, "the ring doesn't close in")
	for _ = 1, 40 do
		CoreFx.step(1 / 60)
	end
	H.truthy(shock.Size.X > 30, "the shockwave doesn't spread")
	H.eq(c.gem.Color, CoreFx.Colors.gold)
	H.eq(CoreFx.ringsReached(96.4), 4)
	H.eq(CoreFx.ringsReached(30), 2)
	for _ = 1, 120 do
		CoreFx.step(1 / 60)
	end
	H.truthy(c.model:FindFirstChild("CoreFlare", true) == nil, "the flare never cleared")
	H.eq(CoreFx.lastError, nil)
	CoreFx.reset()
	for _ = 1, 60 do
		CoreFx.step(1 / 60)
	end
	H.truthy(math.abs(c.coreLights[1][1].Transparency - 0.35) < 1e-4, "segments didn't empty on a new word")
	CoreFx.detach()
end)

H.test(
	"the pads: pool and ring, motes when someone stands there, a countdown column and pulse, a launch flare that clears",
	function()
		local PadFx = H.load("src/client/PadFx")
		local LobbyBuilder = H.load("src/server/World/LobbyBuilder")
		local holder = roblox.Instance.new("Folder")
		local lobby = LobbyBuilder.build(holder)
		PadFx.attach(lobby.model)
		H.eq(PadFx.lastError, nil)
		local n = 0
		for i = 1, #lobby.pads do
			if PadFx.pad(i) then
				n += 1
			end
		end
		H.eq(n, #lobby.pads, "a pad has no energy")
		local pad = PadFx.pad(1) :: any
		-- the layers sit on the pad, not past its edge, and turn opposite ways
		H.truthy(pad.pool.Size.X <= lobby.pads[1].radius * 2 + 1e-3, "the pool hangs off the pad")
		H.truthy(pad.ring.Size.X >= 10, "the ring is too small to read")
		PadFx.step(0.01)
		H.truthy(pad.ring.CFrame.UpVector.Y > 0.99, "the ring isn't lying flat on the pad")
		local topY = (lobby.model:FindFirstChild("PadTop1", true) :: any).CFrame.Position.Y
		H.truthy(
			pad.ring.CFrame.Position.Y > topY and pad.ring.CFrame.Position.Y < topY + 0.3,
			"the ring isn't on the pad"
		)
		local r0, p0 = pad.ring.CFrame, pad.pool.CFrame
		PadFx.step(0.5)
		H.truthy((pad.ring.CFrame.LookVector - r0.LookVector).Magnitude > 1e-3, "the ring doesn't turn")
		local function turned(a, b)
			local la, lb = a.LookVector, b.LookVector
			return la.X * lb.Z - la.Z * lb.X -- signed: which way it turned
		end
		H.truthy(turned(r0, pad.ring.CFrame) * turned(p0, pad.pool.CFrame) < 0, "pool and ring don't counter-rotate")
		H.eq(pad.motes.Rate, 0, "motes on an empty pad")
		-- someone steps on, then the countdown, then the game starts
		PadFx.update({ { index = 1, count = 1 } })
		PadFx.step(0.1)
		H.truthy(pad.motes.Rate > 0, "no motes with someone on the pad")
		PadFx.update({ { index = 1, count = 2, countdown = 5 } })
		PadFx.step(0.1)
		H.truthy(pad.column.Transparency.Keypoints[1].Value < 0.9, "no column during the countdown")
		H.truthy(pad.pulseImages[1].ImageTransparency < 0.5, "no pulse on a countdown second")
		PadFx.update({ { index = 1, count = 2, live = true } })
		H.truthy(pad.rig.model:FindFirstChild("PadFlare"), "no launch flare")
		-- every texture is the pads' own
		local TexIds = H.shared("TexIds")
		local own = {}
		for name, id in TexIds do
			own["rbxassetid://" .. tostring(id)] = string.sub(name, 1, #PadFx.Prefix) == PadFx.Prefix
		end
		for _, d in holder:GetDescendants() do
			local tex = if d:IsA("ParticleEmitter")
					or d:IsA("Beam")
					or d:IsA("Trail")
				then d.Texture
				elseif d:IsA("ImageLabel") then d.Image
				else nil
			if tex and tex ~= "" then
				H.truthy(own[tex] == true, d:GetFullName() .. " uses a texture that isn't the pads' own")
			end
		end
		for _ = 1, 160 do
			PadFx.step(1 / 60)
		end
		H.eq(pad.rig.model:FindFirstChild("PadFlare"), nil, "the launch flare never cleared")
		H.eq(PadFx.lastError, nil)
		PadFx.detach()
	end
)

H.test(
	"the sculpture: water pool and ring, a ripple, the gem's shell, a sky shaft, wisps that climb into the gem",
	function()
		local SculptureFx = H.load("src/client/SculptureFx")
		local LobbyBuilder = H.load("src/server/World/LobbyBuilder")
		local holder = roblox.Instance.new("Folder")
		local lobby = LobbyBuilder.build(holder)
		SculptureFx.attach(lobby.model)
		local s = SculptureFx.state()
		H.truthy(s, "no sculpture energy: " .. tostring(SculptureFx.lastError))
		for _, name in { "WaterPool", "WaterRing", "Ripple", "Shell", "SkyShaft", "Wisp1", "Wisp4" } do
			H.truthy(s.rig.model:FindFirstChild(name, true), "the sculpture has no " .. name)
		end
		SculptureFx.step(0.1)
		-- the grounds lie flat on the water, inside the basin, and turn opposite ways
		H.truthy(
			s.ring.CFrame.UpVector.Y > 0.99 and math.abs(s.ring.CFrame.Position.Y - SculptureFx.WaterY - 0.12) < 1e-3,
			"the ring isn't on the water"
		)
		H.truthy(s.pool.Size.X <= 26.6 and s.ring.Size.X >= 11, "the water layers don't fit the basin")
		local r0, p0 = s.ring.CFrame, s.pool.CFrame
		SculptureFx.step(0.5)
		local function turned(a, b)
			local la, lb = a.LookVector, b.LookVector
			return la.X * lb.Z - la.Z * lb.X
		end
		H.truthy(turned(r0, s.ring.CFrame) * turned(p0, s.pool.CFrame) < 0, "pool and ring don't counter-rotate")
		-- the shaft is a real sky shaft
		local shaft = s.shaft
		local h = shaft.Attachment0.Parent.CFrame.Position.Y - shaft.Attachment1.Parent.CFrame.Position.Y
		H.truthy(h >= 25, "the sky shaft is too short")
		-- wisps climb (and never pass through the plinth)
		local lowest, highest = math.huge, -math.huge
		for _ = 1, 300 do
			SculptureFx.step(1 / 30)
			for _, w in s.wisps do
				local p = w.part.CFrame.Position
				local flat = roblox.Vector3.new(p.X - s.centre.X, 0, p.Z - s.centre.Z).Magnitude
				H.truthy(not (flat < 8.4 and p.Y < 4.75), "a wisp went through the plinth")
				lowest, highest = math.min(lowest, p.Y), math.max(highest, p.Y)
			end
		end
		H.truthy(lowest < 3 and highest > s.centre.Y - 2, "the wisps don't climb from the water to the gem")
		-- every texture is the sculpture's own
		local own = {}
		for name, id in H.shared("TexIds") do
			own["rbxassetid://" .. tostring(id)] = string.sub(name, 1, #SculptureFx.Prefix) == SculptureFx.Prefix
		end
		for _, d in s.rig.model:GetDescendants() do
			local tex = if d:IsA("ParticleEmitter")
					or d:IsA("Beam")
					or d:IsA("Trail")
				then d.Texture
				elseif d:IsA("ImageLabel") then d.Image
				else nil
			if tex and tex ~= "" then
				H.truthy(own[tex] == true, d:GetFullName() .. " uses a texture that isn't the sculpture's own")
			end
		end
		H.eq(SculptureFx.lastError, nil)
		SculptureFx.detach()
	end
)

H.test("payoffs: confetti, a flash, the flying word and the reveal cards all play and clear", function()
	local Payoffs = H.load("src/client/Payoffs")
	local layer = roblox.Instance.new("ScreenGui")
	Payoffs.attach(layer)
	Payoffs.confetti(40)
	Payoffs.flash(roblox.Color3.new(1, 1, 0))
	H.eq(Payoffs.count("confetti"), 40)
	H.eq(Payoffs.count("flash"), 1)
	local world = roblox.Instance.new("Folder")
	Payoffs.flyWord(world, "KENNEL", roblox.Vector3.new(0, 10, 25), roblox.Vector3.new(0, 16, 0), 0.6)
	local holder = world:FindFirstChild("PayoffHolder")
	H.truthy(holder, "no flying word")
	Payoffs.step(0.3)
	H.truthy(holder.CFrame.Position.Z < 20 and holder.CFrame.Position.Z > 1, "the word didn't fly toward the Core")
	-- two answers: one right, one wrong; they flip one after the other
	local stand = function(z)
		return roblox.CFrame.new(0, 0, z)
	end
	Payoffs.revealCards(world, {
		{ key = 1, answers = { { word = "DOG" } }, correct = true },
		{ key = 2, answers = { { word = "CAT" } }, correct = false },
	}, { { key = 1, stand = stand(10) }, { key = 2, stand = stand(-10) } }, 3)
	local cards = {}
	for _, d in world:GetDescendants() do
		if d.Name == "Card" then
			table.insert(cards, d)
		end
	end
	H.eq(#cards, 2)
	Payoffs.step(Payoffs.CardFlip)
	H.truthy(cards[1]:GetAttribute("Flipped") and not cards[2]:GetAttribute("Flipped"), "the cards didn't flip in turn")
	Payoffs.step(Payoffs.CardGap)
	H.truthy(cards[2]:GetAttribute("Flipped"), "the second card never flipped")
	H.eq(cards[1]:GetAttribute("Correct"), true)
	H.eq(cards[2]:GetAttribute("Correct"), false)
	H.truthy(string.find(cards[1].Verdict.Text, "+3") ~= nil, "no points on a right answer")
	for _ = 1, 400 do
		Payoffs.step(1 / 60)
	end
	H.eq(Payoffs.count(), 0)
	H.eq(#layer:GetChildren(), 0)
	H.eq(#world:GetChildren(), 0)
	H.eq(Payoffs.lastError, nil)
end)

H.test("settings: toggles save to the server and apply at once", function()
	local seen = nil
	Hud.onSettings(function(st)
		seen = { music = st.music, sfx = st.sfx, shake = st.shake }
	end)
	click(find("SettingsBtn"))
	H.truthy(find("Settings").Visible, "no settings panel")
	click(find("Toggle_sfx"))
	local saved = nil
	for _, c in calls do
		if c.action == "settings.set" then
			saved = c.payload
		end
	end
	H.truthy(saved and saved.sfx == false, "sound effects off wasn't saved")
	task.wait(0.05)
	H.truthy(seen and seen.sfx == false, "sound effects off wasn't applied")
	click(find("Toggle_shake"))
	task.wait(0.05)
	H.eq(seen.shake, false)
	H.truthy(M.countText(find("Settings"), "REDUCED") >= 1, "camera shake doesn't say REDUCED")
	click(find("Toggle_sfx"))
	click(find("Toggle_shake"))
	click(find("CloseSettings"))
	H.truthy(not find("Settings").Visible, "settings didn't close")
end)

H.test("the collection: tabs, the list, the odds with pity, a roll and its reveal", function()
	local Collection = H.load("src/client/Collection")
	Collection.TimeScale = 0
	Collection.setData({
		coins = 3000,
		gems = 0,
		inventory = { classic_podium = true, classic_clue = true, marquee = true },
		equipped = { Podium = "classic_podium", ClueStyle = "classic_clue" },
		pity = { aura = { ["5"] = 3 } },
		crateOpens = {},
	})
	click(find("AurasBtn"))
	local cg = M.playerGui:FindFirstChild("Hit95Collection")
	H.truthy(cg and cg.Collection.Visible, "the collection didn't open")
	H.truthy(M.countText(cg, "LEGENDARY") >= 1, "no tier headings or odds")
	H.truthy(M.countText(cg, "PITY 3/") >= 1, "the pity count isn't shown")
	H.truthy(M.countText(cg, "LOCKED") >= 1, "locked items aren't marked")
	-- pick an aura and target it
	local found = nil
	for _, d in cg:GetDescendants() do
		if d.Name == "Item_jackpot" then
			found = d
		end
	end
	click(found)
	H.truthy(M.countText(cg, "JACKPOT") >= 1, "the selected aura isn't shown")
	replies["crate.target"] = { ok = true }
	local pill = nil
	for _, d in cg:GetDescendants() do
		if d.Name == "Pill_TARGET" then
			pill = d
		end
	end
	click(pill)
	H.truthy(M.countText(cg, "TARGETING: JACKPOT") >= 1, "no before and after for the target")
	-- a roll: the reveal climbs to the result's tier and no further
	replies["crate.open"] = { ok = true, results = { { id = "marquee", tier = "Uncommon", new = false, refund = 30 } } }
	local roll = nil
	for _, d in cg:GetDescendants() do
		if d.Name == "Roll1" then
			roll = d
		end
	end
	click(roll)
	task.wait(0.1)
	local reveal = nil
	for _, d in cg:GetDescendants() do
		if d.Name == "Reveal" then
			reveal = d
		end
	end
	H.truthy(reveal, "no reveal")
	H.truthy(reveal:FindFirstChild("Gate_Uncommon"):GetAttribute("Lit"), "the result's gate didn't light")
	H.truthy(not reveal:FindFirstChild("Gate_Rare"):GetAttribute("Lit"), "the reveal climbed past the result")
	H.truthy(M.countText(reveal, "DUPLICATE +30 COINS") >= 1, "the card doesn't say what came out")
	click(reveal:FindFirstChild("RevealOk", true))
	for _, d in cg:GetDescendants() do
		if d.Name == "CloseCollection" then
			click(d)
			break
		end
	end
	H.truthy(not cg.Collection.Visible, "the collection didn't close")
end)

H.test("gifts and quests: the badge, the board opens itself once for a gift, claims go to the server", function()
	local QuestBoard = H.load("src/client/QuestBoard")
	local view = {
		coins = 0,
		gems = 0,
		inventory = {},
		equipped = {},
		gifts = { welcome = false, day = -1, streak = 0 },
		giftStep = 1,
		claimWaiting = true,
		quests = {
			day = 1,
			list = {
				{ id = "play2", progress = 2, claimed = false },
				{ id = "hit3", progress = 1, claimed = false },
				{ id = "win1", progress = 1, claimed = true },
			},
		},
		weekly = { week = 1, id = "w_play10", progress = 3, claimed = false },
	}
	M.push("data", view)
	task.wait(0.05)
	M.step()
	H.truthy(visible(find("QuestsBtn")), "no QUESTS button in the lobby")
	H.truthy(find("QuestsBtn"):FindFirstChild("Badge").Visible, "no badge with a gift waiting")
	local qg = M.playerGui:FindFirstChild("Hit95Quests")
	H.truthy(qg and qg.Quests.Visible, "the board didn't open itself for the gift")
	H.truthy(M.countText(qg, "WELCOME") >= 1, "no welcome gift")
	H.truthy(M.countText(qg, "2/2") >= 1 and M.countText(qg, "1/3") >= 1, "no quest counts")
	H.truthy(M.countText(qg, "CLAIMED") >= 1, "a claimed quest isn't marked")
	-- open the welcome gift
	calls = {}
	replies["gift.claim"] = { ok = true, text = "300 coins", reward = { coins = 300 } }
	click(qg:FindFirstChild("OpenWelcome", true))
	task.wait(0.05)
	H.truthy(#calls > 0 and calls[#calls].action == "gift.claim", "OPEN GIFT didn't ask the server")
	H.eq(calls[#calls].payload.which, "welcome")
	H.truthy(M.countText(qg, "+300 COINS") >= 1, "no line for what it paid")
	-- claim the finished quest; the unfinished one's button is off
	replies["quest.claim"] = { ok = true, text = "60 coins" }
	local row1 = qg:FindFirstChild("Quest_1", true)
	click(row1:FindFirstChild("Claim"))
	task.wait(0.05)
	H.eq(calls[#calls].action, "quest.claim")
	H.eq(calls[#calls].payload.which, 1)
	local row2 = qg:FindFirstChild("Quest_2", true)
	H.eq(row2:FindFirstChild("Claim"), nil, "an unfinished quest has a CLAIM button")
	H.truthy(M.countText(row2, "2 TO GO") >= 1, "an unfinished quest doesn't say how far is left")
	local first = qg:FindFirstChild("Quest_1", true)
	H.truthy(
		first:FindFirstChild("Icon") and first.Icon:GetAttribute("Icon") == "q_games",
		"a quest without its own icon"
	)
	-- every quest kind has its own uploaded icon
	local IconIds = H.shared("IconIds")
	local Quests = H.shared("Quests")
	local seen = {}
	for _, list in { Quests.Daily, Quests.Weekly } do
		for _, def in list do
			local name = QuestBoard.iconFor(def)
			H.truthy(IconIds.url(name) ~= nil, "no uploaded icon " .. name)
			seen[def.stat] = name
		end
	end
	-- the daily streak once the welcome gift is open
	view.gifts = { welcome = true, day = 5, streak = 3 }
	view.giftStep = 4
	M.push("data", view)
	task.wait(0.05)
	H.truthy(M.countText(qg, "DAILY GIFT: DAY 4") >= 1, "the streak isn't shown")
	H.truthy(qg:FindFirstChild("Day7", true), "no 7-day row")
	H.truthy(qg:FindFirstChild("OpenDaily", true) ~= nil, "no OPEN! with today's gift waiting")
	-- opened today: a countdown to the next one, not a dead OPENED button
	view.giftStep = nil
	view.gifts = { welcome = true, day = 6, streak = 4 }
	M.push("data", view)
	task.wait(0.05)
	H.eq(qg:FindFirstChild("OpenDaily", true), nil, "a dead OPEN button after today's gift")
	H.truthy(qg:FindFirstChild("NextGiftTime", true) ~= nil, "no time to the next gift")
	-- the board fits every screen; it closes; it doesn't open itself again
	for _, sz in { { 1280, 720 }, { 667, 375 }, { 2560, 1080 } } do
		QuestBoard.layout(sz[1], sz[2])
		local board = qg.Quests.Board
		local k = board.Fit.Scale
		local bw, bh = board.Size.X.Offset * k, board.Size.Y.Offset * k
		H.truthy(bw <= sz[1] and bh <= sz[2], "the board leaves a " .. sz[1] .. "x" .. sz[2] .. " screen")
	end
	click(qg:FindFirstChild("CloseQuests", true))
	H.truthy(not qg.Quests.Visible, "the board didn't close")
	M.push("data", view)
	task.wait(0.05)
	H.truthy(not qg.Quests.Visible, "the board opened itself twice")
	view.claimWaiting = false
	M.push("data", view)
	task.wait(0.05)
	H.truthy(not find("QuestsBtn"):FindFirstChild("Badge").Visible, "the badge stayed with nothing to claim")
	click(find("QuestsBtn"))
	H.truthy(qg.Quests.Visible, "QUESTS didn't open the board")
	-- the owner's bug: start-up reported a tiny screen, the board shrank to
	-- nothing and its backdrop caught every click. A tiny size is ignored, the
	-- board never shrinks below half, and the backdrop closes it.
	QuestBoard.layout(1280, 720)
	QuestBoard.layout(1, 1)
	H.truthy(qg.Quests.Board.Fit.Scale >= 0.45, "a tiny start-up screen shrank the board to nothing")
	click(qg.Quests)
	H.truthy(not qg.Quests.Visible, "clicking the backdrop didn't close the board")
	click(find("QuestsBtn"))
	click(qg:FindFirstChild("CloseQuests", true))
end)

H.test("the tutorial offer: shown once on first launch and saved; NO THANKS asks again; SKIP gives it up", function()
	M.push("data", {
		coins = 0,
		gems = 0,
		inventory = {},
		equipped = {},
		stats = { games = 0 },
		tutorial = { offered = false, done = false, forfeit = false },
		tutorialReward = 500,
		gifts = { welcome = true, day = -1, streak = 0 },
	})
	task.wait(0.3)
	M.step()
	local tg = M.playerGui:FindFirstChild("Hit95Tutorial")
	H.truthy(tg and tg.Tutorial.Visible, "no tutorial offer on first launch")
	H.truthy(M.countText(tg, "+500 COINS") >= 1, "no reward sticker")
	H.truthy(M.countText(tg, "ONLY SHOWS ONCE") == 1, "no 'only once'")
	local offered = false
	for _, c in calls do
		if c.action == "tutorial.offered" then
			offered = true
		end
	end
	H.truthy(offered, "the offer wasn't saved as it showed")
	click(tg.Tutorial.Card.NoThanks)
	H.truthy(M.countText(tg, "ARE YOU SURE") == 1, "NO THANKS didn't ask again")
	H.truthy(M.countText(tg, "MISS OUT ON 500 COINS") == 1, "the second ask doesn't say what's lost")
	click(tg.Tutorial.Card.Skip)
	task.wait(0.05)
	H.eq(calls[#calls].action, "tutorial.decline")
	H.truthy(not tg.Tutorial.Visible)
	-- it never shows again this session, even with the same save
	M.push("data", { stats = { games = 0 }, tutorial = { offered = false }, tutorialReward = 500 })
	task.wait(0.3)
	M.step()
	H.truthy(not tg.Tutorial.Visible, "the offer showed twice")
	-- the HOW TO PLAY kiosk opens it to replay; PLAY TUTORIAL starts one
	local TutorialCard = H.load("src/client/TutorialCard")
	TutorialCard.replay()
	H.truthy(tg.Tutorial.Visible)
	click(tg.Tutorial.Card.PlayTutorial)
	task.wait(0.05)
	H.eq(calls[#calls].action, "tutorial.start")
end)

H.test("tutorial games show their step on the goal line", function()
	M.push("chamber", {
		info = { podiums = {}, core = roblox.Vector3.new(0, 16, 0), origin = roblox.Vector3.new(), display = {} },
		you = 101,
	})
	task.wait()
	push("state", state("practice", { tutorial = true, rounds = 1 }))
	H.truthy(string.find(find("Goal").Text, "STEP 1/4", 1, true) ~= nil, "no step 1: " .. find("Goal").Text)
	push("state", state("clue", { tutorial = true, turn = turn(101) }))
	H.truthy(string.find(find("Goal").Text, "STEP 2/4", 1, true) ~= nil, "no step 2: " .. find("Goal").Text)
	push("state", state("guess", { tutorial = true, turn = turn(202) }))
	local g = find("Goal").Text
	-- (step 3, or step 4 once a guess is typed or the token is open)
	H.truthy(
		string.find(g, "STEP 3/4", 1, true) ~= nil or string.find(g, "STEP 4/4", 1, true) ~= nil,
		"no step 3: " .. g
	)
	-- SKIP TUTORIAL: asks first while the coins are on offer (the owner:
	-- "they will lose their one time money opportunity")
	local skip = find("SkipTutorial")
	H.truthy(visible(skip), "no SKIP TUTORIAL button in a tutorial game")
	Hud.tutorialReward = 500
	click(skip)
	task.wait(0.05)
	local ask = find("SkipTutorialAsk")
	H.truthy(visible(ask), "SKIP didn't ask while the coins are on offer")
	H.truthy(string.find(ask:FindFirstChild("Lose").Text, "LOSE", 1, true) ~= nil)
	click(ask:FindFirstChild("KeepPlaying"))
	task.wait(0.05)
	H.eq(ask.Visible, false, "KEEP PLAYING didn't close the question")
	H.truthy(lastCall("tutorial.skip") == nil, "KEEP PLAYING skipped anyway")
	click(skip)
	task.wait(0.05)
	click(ask:FindFirstChild("SkipAnyway"))
	task.wait(0.1)
	H.truthy(lastCall("tutorial.skip") ~= nil, "SKIP, NO COINS didn't tell the server")
	-- back in a tutorial with no reward left: SKIP goes straight away
	M.push("chamber", {
		info = { podiums = {}, core = roblox.Vector3.new(0, 16, 0), origin = roblox.Vector3.new(), display = {} },
		you = 101,
	})
	task.wait()
	push("state", state("practice", { tutorial = true, rounds = 1 }))
	local before = #calls
	click(find("SkipTutorial"))
	task.wait(0.1)
	H.eq(find("SkipTutorialAsk").Visible, false, "asked again with nothing to lose")
	H.truthy(#calls > before, "SKIP with no reward didn't skip")
	push("state", state("practice", {}))
	H.truthy(not string.find(find("Goal").Text, "STEP", 1, true), "a real game shows tutorial steps")
	H.eq(find("SkipTutorial").Visible, false, "SKIP TUTORIAL shows in a real game")
	Hud.toLobby()
	settle()
end)

H.test("the Word Book: pages with stamps out of their size, your words, titles to wear", function()
	local BookBoard = H.load("src/client/BookBoard")
	local view = {
		coins = 0,
		gems = 0,
		inventory = {},
		equipped = {},
		gifts = { welcome = true, day = -1, streak = 0 },
		claimWaiting = false,
		stats = { games = 3, correct = 12, defences = 2, hits95 = 4, firstClue95 = 1, wins = 1 },
		wordBook = { pizza = "food", taco = "food", moon = "space", comet = "space" },
		bookTotals = { food = 205, space = 2 },
		titles = { book_space = true },
		title = "",
	}
	M.push("data", view)
	task.wait(0.05)
	click(find("BookBtn"))
	local bg = M.playerGui:FindFirstChild("Hit95Book")
	H.truthy(bg and bg.Book.Visible, "WORD BOOK didn't open the book")
	H.truthy(M.countText(bg, "2/205") >= 1, "the food page doesn't count its stamps")
	H.truthy(M.countText(bg, "2/2") >= 1, "the space page doesn't count its stamps")
	click(bg:FindFirstChild("Page_food", true))
	H.truthy(M.countText(bg, "PIZZA · TACO") >= 1, "the page's words aren't listed")
	H.truthy(M.countText(bg, "FOOD CRITIC") >= 1, "the page's title isn't shown")
	-- titles: an earned one can be worn, a locked one can't
	click(bg:FindFirstChild("Tab_titles", true))
	calls = {}
	replies["title.equip"] = { ok = true }
	local astro = bg:FindFirstChild("Title_book_space", true)
	H.truthy(astro, "no card for an earned title")
	click(astro:FindFirstChild("Wear"))
	task.wait(0.05)
	H.eq(calls[#calls].action, "title.equip")
	H.eq(calls[#calls].payload.id, "book_space")
	H.truthy(M.countText(bg, "WEARING: ASTRONAUT") >= 1, "the worn title isn't shown")
	local locked = bg:FindFirstChild("Title_mind_reader", true)
	H.truthy(not locked:FindFirstChild("Wear"):GetAttribute("Enabled"), "a locked title can be worn")
	H.truthy(M.countText(locked, "12/50") >= 1, "no progress on a locked title")
	for _, sz in { { 1280, 720 }, { 667, 375 }, { 2560, 1080 } } do
		BookBoard.layout(sz[1], sz[2])
		local board = bg.Book.Board
		local k = board.Fit.Scale
		H.truthy(board.Size.X.Offset * k <= sz[1] and board.Size.Y.Offset * k <= sz[2], "the book leaves the screen")
	end
	BookBoard.layout(1, 1)
	H.truthy(bg.Book.Board.Fit.Scale >= 0.45, "a tiny start-up screen shrank the book to nothing")
	click(bg.Book)
	H.truthy(not bg.Book.Visible, "clicking the backdrop didn't close the book")
	click(find("BookBtn"))
	click(bg:FindFirstChild("CloseBook", true))
	H.truthy(not bg.Book.Visible, "the book didn't close")
end)

H.test(
	"the store: passes, gem packs, the Starter Pack; Studio test buys go to the server; random items hidden where restricted",
	function()
		H.truthy(visible(find("StoreBtn")), "no STORE button in the lobby")
		M.push("data", { coins = 0, gems = 0, inventory = {}, equipped = {}, isStudio = true, passes = {} })
		task.wait(0.05)
		click(find("StoreBtn"))
		local sg = M.playerGui:FindFirstChild("Hit95Store")
		H.truthy(sg and sg.Store.Visible, "the store didn't open")
		local board = sg.Store.Board
		for _, n in { "Pass_VIP", "Pass_Luck", "Gems_Gems100", "Gems_Gems2600", "Starter" } do
			H.truthy(board:FindFirstChild(n) ~= nil, "no " .. n)
		end
		H.eq(M.countText(sg, "COINS FOR"), 0)
		-- the live items: BUY opens Roblox's own purchase prompt for the real id
		local Products = H.shared("Products")
		table.clear(M.prompts)
		click(board.Pass_VIP.Buy)
		click(board.Gems_Gems550.Buy)
		H.eq(M.prompts[1], Products.GamePasses.VIP.id, "VIP's BUY didn't prompt its game pass")
		H.eq(M.prompts[2], Products.DevProducts.Gems550.id, "the gem pack didn't prompt its product")
		-- an item not created yet (id 0): Studio's free test buy on the server
		local realVip = Products.GamePasses.VIP.id
		Products.GamePasses.VIP.id = 0
		click(board.Pass_VIP.Buy)
		Products.GamePasses.VIP.id = realVip
		local found = false
		for i = #calls, 1, -1 do
			local a = calls[i]
			if a.action == "shop.simulate" and a.payload.kind == "pass" and a.payload.key == "VIP" then
				found = true
				break
			end
		end
		H.truthy(found, "BUY didn't reach the server's Studio test")
		-- owned: the button says so and can't be pressed
		M.push("data", { coins = 0, gems = 0, inventory = {}, equipped = {}, isStudio = true, passes = { VIP = true } })
		task.wait(0.05)
		M.step()
		H.truthy(M.countText(sg.Store.Board.Pass_VIP, "OWNED") >= 1, "VIP not shown as owned")
		-- where paid random items aren't allowed: no Lucky pass, gems or Starter Pack
		M.push("data", { coins = 0, gems = 0, inventory = {}, equipped = {}, restricted = true, passes = {} })
		task.wait(0.05)
		M.step()
		board = sg.Store.Board
		H.truthy(board:FindFirstChild("Pass_VIP") ~= nil, "VIP should still be sold")
		for _, n in { "Pass_Luck", "Gems_Gems100", "Starter" } do
			H.eq(board:FindFirstChild(n), nil, n .. " shown where paid random items aren't allowed")
		end
		click(board.Close)
		H.truthy(not sg.Store.Visible, "CLOSE didn't close the store")
	end
)

H.test(
	"the aura preview: the AURAS tab puts your avatar on the stage wearing the aura you tap; FLARE, VIEW, other tabs and CLOSE",
	function()
		local Collection = H.load("src/client/Collection")
		local AuraStage = H.load("src/client/AuraStage")
		local Auras = H.load("src/client/Auras")
		local cam = M.camera
		Collection.setData({
			coins = 0,
			gems = 0,
			inventory = { classic_podium = true, classic_clue = true },
			equipped = { Podium = "classic_podium", ClueStyle = "classic_clue" },
			pity = {},
			crateOpens = {},
		})
		cam.CameraType = roblox.Enum.CameraType.Custom
		click(find("AurasBtn"))
		local cg = M.playerGui:FindFirstChild("Hit95Collection")
		local function named(n)
			for _, d in cg:GetDescendants() do
				if d.Name == n then
					return d
				end
			end
			return nil
		end
		H.truthy(AuraStage.active, "the AURAS tab didn't open the stage")
		local clone = AuraStage.clone
		H.truthy(clone ~= nil and clone.Parent ~= nil, "no avatar on the stage")
		H.eq(cam.CameraType, roblox.Enum.CameraType.Scriptable, "the camera wasn't taken to the stage")
		local d = (cam.CFrame.Position - AuraStage.Stage).Magnitude
		H.truthy(d > 8 and d < 30, "the camera isn't at the stage (" .. d .. " studs away)")
		H.eq(cg.Collection.BackgroundTransparency, 1, "the dim backdrop hides the stage")
		H.truthy(named("Emblem") == nil, "the emblem covers the avatar")
		H.eq(find("Play").Parent.Enabled, false, "the lobby HUD shows through the clear backdrop")
		-- tap an aura: the copy wears it, owned or not
		click(named("Item_supernova"))
		H.eq(AuraStage.clone:GetAttribute("Aura"), "supernova")
		H.truthy(Auras.live[AuraStage.clone] ~= nil, "the aura isn't built on the copy")
		H.truthy(named("LockedChip") ~= nil, "a locked aura isn't marked LOCKED")
		-- FLARE plays its flare on the stage
		local before = Auras.Flares
		click(named("Pill_FLARE"))
		H.eq(Auras.Flares, before + 1, "FLARE didn't play the aura's flare")
		-- VIEW: panels away, the camera circles; BACK brings them back
		click(named("Pill_VIEW"))
		H.truthy(named("Odds") == nil and named("ViewBack") ~= nil, "VIEW left the panels up")
		local a0 = cam.CFrame.Position
		AuraStage.update(1)
		H.truthy((cam.CFrame.Position - a0).Magnitude > 1, "VIEW doesn't circle the camera")
		click(named("ViewBack"))
		H.truthy(named("Odds") ~= nil, "BACK didn't bring the panels back")
		-- another tab: the stage goes and the camera comes back
		click(named("Tab_Podium"))
		H.truthy(not AuraStage.active and AuraStage.clone == nil, "the stage stayed up on PODIUMS")
		H.eq(cam.CameraType, roblox.Enum.CameraType.Custom, "the camera wasn't given back")
		H.truthy(cg.Collection.BackgroundTransparency < 1, "PODIUMS lost its backdrop")
		click(named("Tab_Aura"))
		H.truthy(AuraStage.active, "back on AURAS: no stage")
		-- CLOSE: the stage goes, the HUD comes back
		click(named("CloseCollection"))
		task.wait(0.05)
		H.truthy(not AuraStage.active, "the stage stayed after CLOSE")
		H.eq(cam.CameraType, roblox.Enum.CameraType.Custom, "the camera stayed on the stage after CLOSE")
		H.eq(find("Play").Parent.Enabled, true, "the HUD didn't come back")
		-- (planted fault: a hide that forgets the camera is caught)
		local realHide = AuraStage.hide
		AuraStage.hide = function()
			AuraStage.active = false
		end
		Collection.open("Aura")
		Collection.close()
		H.eq(cam.CameraType, roblox.Enum.CameraType.Scriptable, "the planted fault went unnoticed")
		AuraStage.hide = realHide
		AuraStage.active = true
		AuraStage.hide()
		cam.CameraType = roblox.Enum.CameraType.Custom
	end
)

H.test(
	"the showcase: PREVIEW & ROLL opens the AURAS tab on that aura with the Gem Crate; GET GEMS goes to the store; the Aura Crate where gems aren't sold",
	function()
		local Collection = H.load("src/client/Collection")
		local AuraStage = H.load("src/client/AuraStage")
		local WorldArt = H.load("src/client/WorldArt")
		local base = { coins = 0, gems = 0, inventory = {}, equipped = {}, pity = {}, crateOpens = {}, passes = {} }
		Collection.setData(base)
		-- the stand's prompt
		local stand = roblox.Instance.new("Part")
		stand:SetAttribute("Showcase", "the_95")
		local folder = roblox.Instance.new("Folder")
		stand.Parent = folder
		WorldArt.lobby(folder)
		local prompt = stand:FindFirstChild("ShowcasePrompt")
		H.truthy(prompt ~= nil, "the showcase stand has no prompt")
		H.eq(prompt.ActionText, "PREVIEW & ROLL")
		WorldArt.onShowcase("the_95")
		local cg = M.playerGui:FindFirstChild("Hit95Collection")
		H.truthy(cg.Collection.Visible, "the showcase didn't open the collection")
		H.eq(
			AuraStage.clone and AuraStage.clone:GetAttribute("Aura"),
			"the_95",
			"the preview isn't wearing the showcase's aura"
		)
		local function named(n)
			for _, d in cg:GetDescendants() do
				if d.Name == n then
					return d
				end
			end
			return nil
		end
		H.truthy(M.countText(cg, "GEMS") >= 1 and named("Roll1") ~= nil, "no roll buttons")
		H.truthy(string.find(named("Roll1").Label.Text, "GEMS", 1, true) ~= nil, "it didn't pick the Gem Crate")
		local get = named("GetGems")
		H.truthy(get ~= nil, "no GET GEMS with 0 gems")
		click(get)
		task.wait(0.05)
		H.truthy(not cg.Collection.Visible, "the collection stayed open over the store")
		local sg = M.playerGui:FindFirstChild("Hit95Store")
		H.truthy(sg and sg.Store.Visible, "GET GEMS didn't open the store")
		click(sg.Store.Board.Close)
		-- where paid random items aren't allowed: the Aura Crate, no GET GEMS
		local restricted = table.clone(base)
		restricted.restricted = true
		Collection.setData(restricted)
		Collection.openAura("supernova")
		H.truthy(string.find(named("Roll1").Label.Text, "COINS", 1, true) ~= nil, "a gem crate where gems aren't sold")
		H.eq(named("GetGems"), nil, "GET GEMS where gems aren't sold")
		Collection.close()
		Collection.setData(base)
	end
)

H.test("FLARE asks the server, then counts its cooldown down", function()
	local flare = find("FlareBtn")
	H.truthy(visible(flare), "no FLARE button in the lobby")
	replies["aura.flare"] = { ok = true, wait = 8 }
	click(flare)
	local asked = 0
	for _, c in calls do
		if c.action == "aura.flare" then
			asked += 1
		end
	end
	H.eq(asked, 1, "FLARE didn't ask the server")
	H.eq(M.countText(flare, "FLARE 8"), 1, "no cooldown shown")
	click(flare) -- (cooling down: not asked again)
	local again = 0
	for _, c in calls do
		if c.action == "aura.flare" then
			again += 1
		end
	end
	H.eq(again, 1, "FLARE asked again during its cooldown")
	replies["aura.flare"] = nil
end)

H.test("the wins board: rows from the server's board push, an empty board says so", function()
	local WorldArt = H.load("src/client/WorldArt")
	-- (this suite builds no Atrium: hand WorldArt a lobby with the wins board)
	local atrium = roblox.Instance.new("Folder")
	local face = roblox.Instance.new("Part")
	face:SetAttribute("Board", "WinsBoard")
	face:SetAttribute("Title", "ALL-TIME WINS")
	face.Parent = atrium
	WorldArt.lobby(atrium)
	local rows = WorldArt.board("wins")
	H.truthy(rows ~= nil and #rows == WorldArt.BoardRows, "the lobby has no wins board")
	H.truthy(string.find(rows[1].name.Text, "BE THE FIRST") ~= nil, "an empty board says nothing")
	M.push("board", { id = "wins", rows = { { name = "Ana", value = 12 }, { name = "Ben", value = 7 } } })
	task.wait(0.05)
	M.step()
	H.eq(rows[1].name.Text, "1. ANA")
	H.eq(rows[1].value.Text, "12")
	H.eq(rows[2].name.Text, "2. BEN")
	H.eq(rows[3].name.Text, "")
end)

H.test(
	"LIVE GAMES: the board over the doors fits six rows with no numbers; the list shows host, stage, phase and time",
	function()
		local WorldArt = H.load("src/client/WorldArt")
		local atrium = roblox.Instance.new("Folder")
		local face = roblox.Instance.new("Part")
		face.Size = roblox.Vector3.new(25, 6.6, 0.2)
		face:SetAttribute("Board", "LiveBoard")
		face:SetAttribute("Title", "LIVE GAMES")
		face:SetAttribute("Rows", 6)
		face.Parent = atrium
		WorldArt.lobby(atrium)
		local rows = WorldArt.board("live")
		H.truthy(rows ~= nil and #rows == 6, "no live board with six rows")
		H.truthy(string.find(rows[1].name.Text, "STAND ON A PAD") ~= nil, "an empty live board says nothing")
		-- every row fits on the face (40 px a stud)
		local last = rows[6].name
		H.truthy(last.Position.Y.Offset + last.Size.Y.Offset <= 6.6 * 40, "rows run off the live board")
		M.push("board", { id = "live", rows = { { name = "Door 2 · Mia +2 · Guessing", value = "R1 · 4:05" } } })
		task.wait(0.05)
		M.step()
		H.eq(rows[1].name.Text, "DOOR 2 · MIA +2 · GUESSING")
		H.eq(rows[1].value.Text, "R1 · 4:05")
		-- the HUD list
		replies["liveGames"] = {
			{
				index = 2,
				host = "Mia",
				players = { "Mia", "Jay", "Ana" },
				mode = "FULL",
				round = 1,
				rounds = 2,
				stage = 2,
				phase = "guess",
				phaseLabel = "GUESSING",
				seconds = 245,
				watchers = 0,
			},
		}
		Hud.openLive()
		settle()
		local panel = find("LiveGames")
		H.truthy(panel and panel.Visible, "LIVE GAMES didn't open")
		local found = false
		for _, d in panel:GetDescendants() do
			if d.Name == "Title" and string.find(d.Text, "MIA'S GAME", 1, true) then
				found = true
				H.truthy(string.find(d.Text, "STAGE 2", 1, true) ~= nil, "no stage: " .. d.Text)
			end
		end
		H.truthy(found, "the row doesn't name the host")
		local detail = panel:FindFirstChild("Detail", true)
		H.truthy(string.find(detail.Text, "GUESSING · 4:05", 1, true) ~= nil, "no phase and time: " .. detail.Text)
		click(panel:FindFirstChild("Watch", true))
		H.eq(lastCall("watch").payload.index, 2)
		replies["liveGames"] = nil
		replies["watch"] = nil
		panel.Visible = false
	end
)

H.test("buttons draw their depth with their own gradient, not a strip (the owner's line under buttons)", function()
	local n = 0
	for _, g in M.playerGui:GetDescendants() do
		if g:IsA("TextButton") and g:GetAttribute("ShadowColor") ~= nil then
			n += 1
			H.truthy(g:FindFirstChild("Shadow") == nil, g.Name .. " still has a shadow strip under it")
			H.truthy(g:FindFirstChild("Depth") ~= nil, g.Name .. " has no depth gradient")
			-- the lip is the button's own colour, darker: a grey CLOSE once
			-- carried the gold button's lip (a yellow strip in the owner's
			-- screenshot)
			local U = H.load("src/client/Kit").Colors
			if g.BackgroundColor3 == U.disabled and g:GetAttribute("Enabled") ~= false then
				H.truthy(g:GetAttribute("ShadowColor") ~= U.buttonShadow, g.Name .. " is grey with a gold lip")
			end
		end
	end
	H.truthy(n >= 8, "no kit buttons found")
end)

H.test("no button is covered by another piece of the HUD", function()
	local covered = M.coveredButtons(gui)
	H.eq(#covered, 0, "covered: " .. table.concat(covered, ", "))
end)

-- The layout check (handoff 8.1): every HUD piece forced on, in every
-- phase that shows it, at desktop, phone, tablet and ultrawide sizes; no two
-- pieces may overlap and none may leave the screen.
local SIZES = {
	{ "desktop", 1280, 720 },
	{ "wide phone", 844, 390 },
	{ "small phone", 667, 375 },
	{ "tablet", 1024, 768 },
	{ "ultrawide", 2560, 1080 },
}
local function rectOf(inst, w, h)
	local abs = { x = 0, y = 0, w = w, h = h }
	local chain = {}
	local i = inst
	while i and i ~= gui do
		table.insert(chain, 1, i)
		i = i.Parent
	end
	for _, g in chain do
		local size, pos, anchor = g.Size, g.Position, g.AnchorPoint or roblox.Vector2.new()
		local scale = 1
		local s = g:FindFirstChildOfClass("UIScale")
		if s then
			scale = s.Scale
		end
		-- the size is worked out unscaled, then scaled about the anchor point
		local cw = size.X.Scale * abs.w + size.X.Offset
		local chh = size.Y.Scale * abs.h + size.Y.Offset
		local px = abs.x + pos.X.Scale * abs.w + pos.X.Offset
		local py = abs.y + pos.Y.Scale * abs.h + pos.Y.Offset
		cw, chh = cw * scale, chh * scale
		abs = { x = px - anchor.X * cw, y = py - anchor.Y * chh, w = cw, h = chh }
	end
	return abs
end
local function overlap(a, b)
	return a.x < b.x + b.w - 1 and b.x < a.x + a.w - 1 and a.y < b.y + b.h - 1 and b.y < a.y + a.h - 1
end

H.test("HUD pieces never overlap or leave the screen, at every screen size", function()
	local function check(label, names)
		for _, sz in SIZES do
			local w, h = sz[2], sz[3]
			Hud.layout(w, h)
			local rects = {}
			for _, n in names do
				local inst = find(n)
				local r = rectOf(inst, w, h)
				table.insert(rects, { name = n, r = r })
				H.truthy(
					r.x >= -1 and r.y >= -1 and r.x + r.w <= w + 1 and r.y + r.h <= h + 1,
					string.format("%s: %s off screen at %s (%d,%d %dx%d)", label, n, sz[1], r.x, r.y, r.w, r.h)
				)
			end
			for a = 1, #rects do
				for b = a + 1, #rects do
					H.truthy(
						not overlap(rects[a].r, rects[b].r),
						string.format("%s: %s overlaps %s at %s", label, rects[a].name, rects[b].name, sz[1])
					)
				end
			end
		end
	end
	-- a setter giving clues
	check("clue phase", { "Goal", "Timer", "Scores", "Clues", "Dock", "Secret", "SettingsBtn", "GuideBtn" })
	-- a guesser in the guess phase
	check("guess phase", { "Goal", "Timer", "Scores", "Clues", "Dock", "SettingsBtn" })
	-- a reveal banner over the game: clear of the scoreboard and the clues
	check("reveal banner", { "Banner", "Scores", "Clues", "Timer", "SettingsBtn" })
	-- practice
	check("practice", { "Goal", "Timer", "Scores", "PracticeBoard", "Dock" })
	-- the lobby
	check("lobby", {
		"Goal",
		"Play",
		"Mode",
		"Bots",
		"Live",
		"Lab",
		"StoreBtn",
		"SettingsBtn",
		"GuideBtn",
		"AurasBtn",
		"PodiumsBtn",
		"CluesBtn",
		"QuestsBtn",
		"BookBtn",
		"FlareBtn",
		"Wallet",
	})
	check("play choice", {
		"PlayChoice",
		"Play",
		"AurasBtn",
		"PodiumsBtn",
		"CluesBtn",
		"QuestsBtn",
		"BookBtn",
		"FlareBtn",
		"Live",
		"Lab",
		"StoreBtn",
		"Goal",
	})
	check("settings", { "Settings" })
	-- centred panels fit inside every screen
	check("results", { "Results" })
	check("core lab", { "CoreLab" })
	check("envelope", { "Envelope" })
	Hud.layout(1280, 720)
end)

H.test("planted fault: a scoreboard as tall as the screen is caught", function()
	Hud.layout(844, 390)
	local scores = find("Scores")
	local was = scores.Size
	scores.Size = roblox.UDim2.new(0, 900, 0, 900)
	local hit = false
	local a, b = rectOf(scores, 844, 390), rectOf(find("Dock"), 844, 390)
	hit = overlap(a, b)
	scores.Size = was
	H.truthy(hit, "the overlap check missed a planted overlap")
end)

H.test("HOW SCORES WORK: the ? opens three cards (meaning, together, linked) in plain words; X closes", function()
	local btn = find("GuideBtn")
	H.truthy(btn and visible(btn), "no ? button")
	click(btn)
	task.wait(0.05)
	local g = M.playerGui:FindFirstChild("Hit95ScoreGuide")
	H.truthy(g ~= nil, "the ? opened nothing")
	local board = g:FindFirstChild("ScoreGuide")
	H.truthy(board.Visible)
	for _, key in { "Meaning", "Together", "Links" } do
		local card = board:FindFirstChild(key, true)
		H.truthy(card ~= nil, "no " .. key .. " card")
		H.truthy(card:FindFirstChild("Emblem") ~= nil, key .. " has no emblem")
		local body = card:FindFirstChild("Body")
		-- simple for Roblox players: short lines
		H.truthy(#body.Text <= 100, key .. " is too long: " .. body.Text)
	end
	click(board:FindFirstChild("Close", true))
	task.wait(0.05)
	H.eq(board.Visible, false, "X didn't close it")
	click(btn)
	task.wait(0.05)
	H.truthy(board.Visible, "the ? doesn't open it again")
	click(btn)
	task.wait(0.05)
	H.eq(board.Visible, false)
end)

H.test(
	"ADMIN: only admins see it; P and the button open it; targets stay picked; commands and reviews reach the server",
	function()
		local btn = find("AdminBtn")
		H.truthy(btn ~= nil and not visible(btn), "a non-admin sees ADMIN")
		M.pressKey(Enum.KeyCode.P)
		settle()
		local ag = M.playerGui:FindFirstChild("Hit95Admin")
		H.truthy(ag == nil or not ag.Admin.Visible, "P opened the panel for a non-admin")
		replies["admin.commands"] = {
			ok = true,
			commands = {
				{ name = "coins", category = "Give", usage = "coins <player> [amount]", description = "Give coins" },
				{
					name = "blind",
					category = "Trolls",
					usage = "blind <player> [seconds]",
					description = "Black screen",
				},
				{ name = "skip", category = "Game", usage = "skip", description = "Skip the stage" },
			},
		}
		replies["admin.run"] = { ok = true, msg = "Done" }
		replies["report.list"] = {
			ok = true,
			reports = { { id = "r1", secret = "MONEY", clue = "SALARY", score = 72, now = 93.5, count = 3 } },
		}
		M.push("data", { coins = 0, gems = 0, isAdmin = true })
		settle()
		H.truthy(visible(btn), "an admin has no ADMIN button")
		-- the top row stays clear with ADMIN in it, at every screen size
		for _, sz in SIZES do
			Hud.layout(sz[2], sz[3])
			local rects = {}
			for _, n in { "Goal", "Timer", "AdminBtn", "GuideBtn", "SettingsBtn" } do
				local r = rectOf(find(n), sz[2], sz[3])
				H.truthy(r.x >= -1 and r.x + r.w <= sz[2] + 1, n .. " off screen at " .. sz[1])
				table.insert(rects, { n = n, r = r })
			end
			for a = 1, #rects do
				for b = a + 1, #rects do
					H.truthy(
						not overlap(rects[a].r, rects[b].r),
						rects[a].n .. " overlaps " .. rects[b].n .. " at " .. sz[1]
					)
				end
			end
		end
		Hud.layout(1280, 720)
		click(btn)
		ag = M.playerGui:FindFirstChild("Hit95Admin")
		H.truthy(ag and ag.Admin.Visible, "ADMIN opened nothing")
		local panel = ag.Admin.AdminPanel
		H.truthy(panel:FindFirstChild("Cmd_coins", true) ~= nil, "no Give command")
		H.eq(panel:FindFirstChild("Cmd_blind", true), nil, "Trolls showed on the Give tab")
		-- pick a target: it stays picked
		M.click(panel:FindFirstChild("Target_others", true))
		settle()
		local box = panel:FindFirstChild("Box", true)
		box.Text = "500"
		M.click(panel:FindFirstChild("Cmd_coins", true))
		settle()
		local c = lastCall("admin.run")
		H.truthy(c ~= nil, "the command never reached the server")
		H.eq(c.payload.command, "coins")
		H.eq(c.payload.args[1], "others", "the picked target wasn't sent")
		H.eq(c.payload.args[2], "500")
		H.eq(panel:FindFirstChild("Status", true).Text, "DONE")
		-- an empty box means the default: nothing but the target is sent
		box.Text = ""
		M.click(panel:FindFirstChild("Cmd_coins", true))
		settle()
		H.eq(#lastCall("admin.run").payload.args, 1, "an empty box sent something")
		-- the Reports tab: the queue, FINE / BAN CLUE / PULL WORD / SET SCORE
		M.click(panel:FindFirstChild("Tab_Reports", true))
		settle()
		local row = panel:FindFirstChild("Report1", true)
		H.truthy(row ~= nil, "the report queue didn't show")
		box.Text = ""
		M.click(row:FindFirstChild("Review_score", true))
		settle()
		H.eq(lastCall("report.review"), nil, "SET SCORE with no score was sent")
		box.Text = "92"
		M.click(panel:FindFirstChild("Report1", true):FindFirstChild("Review_score", true))
		settle()
		local r = lastCall("report.review")
		H.truthy(r ~= nil, "SET SCORE never reached the server")
		H.eq(r.payload.id, "r1")
		H.eq(r.payload.action, "score")
		H.eq(r.payload.score, 92)
		-- P closes it; the backdrop closes it too
		M.focused = nil -- (P types into a focused box)
		M.pressKey(Enum.KeyCode.P)
		settle()
		H.eq(ag.Admin.Visible, false, "P didn't close it")
		M.pressKey(Enum.KeyCode.P)
		settle()
		H.truthy(ag.Admin.Visible, "P didn't open it")
		M.click(ag.Admin)
		settle()
		H.eq(ag.Admin.Visible, false, "the backdrop didn't close it")
		-- admin effects on this screen: blind ends by itself
		M.push("admin.fx", { action = "blind", seconds = 1 })
		settle()
		H.truthy(ag.Blind.Visible, "blind didn't black the screen")
		task.wait(1.1)
		M.step()
		settle()
		H.eq(ag.Blind.Visible, false, "blind never ended")
		-- losing admin hides it all
		M.push("data", { coins = 0, gems = 0, isAdmin = false })
		settle()
		H.eq(visible(btn), false, "ADMIN stayed after losing admin")
	end
)

H.test(
	"scaled text always wraps (a scaled label that doesn't wrap goes tiny in Roblox; planted fault caught)",
	function()
		local function bad()
			local out = {}
			for _, d in M.playerGui:GetDescendants() do
				if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.TextScaled and not d.TextWrapped then
					table.insert(out, d:GetFullName())
				end
			end
			return out
		end
		local list = bad()
		H.eq(#list, 0, "scaled text that doesn't wrap: " .. table.concat(list, ", "))
		-- the goal line, the old offender, is bigger now too
		Hud.layout(1280, 720)
		H.truthy(find("Goal").Size.Y.Offset >= 44, "the goal line is still small")
		local goal = find("Goal")
		goal.TextWrapped = false
		H.eq(#bad(), 1, "the check missed a planted non-wrapping label")
		goal.TextWrapped = true
	end
)

H.test("the score stamp: no copy of the Core's word and score, and nothing left on screen after it fades", function()
	local burst = find("Burst")
	Hud.showBurst("SAD", 10.2, "cold", "COLD")
	H.eq(burst.Visible, false, "a low score still stamps over the Core's billboard")
	Hud.showBurst("ALLOY", 94.2, "close", "SO CLOSE")
	H.eq(burst.Text, "SO CLOSE")
	H.truthy(not string.find(burst.Text, "ALLOY", 1, true), "the stamp repeats the word")
	task.wait(2.4)
	H.eq(burst.Visible, false, "the stamp (and its outline) stayed on screen")
end)

H.test("icons: every lobby button, item, crate and store item has its own uploaded icon, none shared", function()
	local IconIds = H.shared("IconIds")
	local Collectibles = H.shared("Collectibles")
	local Crates = H.shared("Crates")
	local Collection = H.load("src/client/Collection")
	local Store = H.load("src/client/Store")
	local function check(name, what)
		H.truthy(IconIds.url(name) ~= nil, what .. " has no uploaded icon (" .. name .. ")")
	end
	-- every icon a lobby or game button asks for is uploaded
	local buttons = {
		"Play",
		"Live",
		"Lab",
		"AurasBtn",
		"PodiumsBtn",
		"CluesBtn",
		"QuestsBtn",
		"BookBtn",
		"FlareBtn",
		"StoreBtn",
		"SettingsBtn",
		"GuideBtn",
		"AdminBtn",
		"DailyChoice",
		"FindChoice",
		"ToLobby",
		"Lock",
		"Token",
	}
	for _, b in buttons do
		local btn = find(b)
		local icon = btn and btn:FindFirstChild("Icon")
		H.truthy(icon ~= nil, b .. " has no icon")
		if icon then
			check(icon:GetAttribute("Icon"), b)
			H.truthy(string.find(icon.Image, "rbxassetid://", 1, true) ~= nil, b .. "'s icon has no image")
		end
	end
	for _, item in Collectibles.List do
		check(Collection.iconFor(item), item.name)
	end
	for _, c in Crates.List do
		check("crate_" .. c.id, c.name)
	end
	for key in Store.Icons do
		check(Store.Icons[key], key)
	end
	check("coin", "the coin")
	check("gem", "the gem")
	-- no two icons share an image
	local seen = {}
	for name, id in IconIds do
		if type(id) == "number" then
			H.truthy(seen[id] == nil, name .. " shares an image with " .. tostring(seen[id]))
			seen[id] = name
		end
	end
	-- (planted: an item with no icon of its own is caught)
	H.eq(IconIds.url(Collection.iconFor({ category = "Aura", id = "not_an_aura" })), nil)
end)

if not H.summary() then
	process.exit(1)
end
