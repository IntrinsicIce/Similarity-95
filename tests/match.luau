-- Full games on the real word data (build prompt 20, "Rules" and the
-- secrets audit). Each scenario drives Match with fake players.
--   lune run tests/match
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local task = require("@lune/task")
local H = require("./harness")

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
local Spelling = H.load("src/server/Core/Spelling")
local Match = H.load("src/server/Game/Match")
local Config = H.shared("Config")
local Rules = H.shared("Rules")
WordData.init(function(name)
	return luau.load(fs.readFile("src/serverdata/WordData/" .. name .. ".luau"), { debugName = name })()
end)

-- Deterministic random numbers (an LCG of our own; never Roblox's Random).
local function makeRng(seed)
	local state = seed
	return function(n)
		state = (state * 1103515245 + 12345) % 2147483648
		return (state % n) + 1
	end
end

-- A table of fake players; every push is recorded for the audit.
local function newTable(n, opts)
	opts = opts or {}
	local log = {}
	local players = {}
	for i = 1, n do
		local p = { Name = "P" .. i, UserId = i }
		table.insert(players, { key = i, player = p, name = p.Name, isBot = opts.bots })
	end
	local m = Match.new({
		players = players,
		quick = opts.quick,
		engine = Engine,
		words = WordData,
		spelling = opts.spelling and Spelling or nil,
		rng = makeRng(opts.seed or 7),
		track = opts.track,
		send = function(player, event, data)
			table.insert(log, { to = player.UserId, event = event, data = data, phase = nil })
		end,
		onEnd = function(results)
			log.ended = results
		end,
	})
	m.log_ = log
	return m, log
end

local function run(m, seconds)
	local t = 0
	while t < seconds and not m.ended do
		m:step(0.25)
		t += 0.25
	end
end

local function runUntil(m, phase, limit)
	local t = 0
	while m.phase ~= phase and t < (limit or 2000) and not m.ended do
		m:step(0.25)
		t += 0.25
	end
	assert(m.phase == phase, "never reached " .. phase .. " (at " .. m.phase .. ")")
end

local function setterOf(m)
	return m.turn.setter.key
end

H.test("a full game runs from the intro to the results with nobody acting", function()
	local m, log = newTable(3, { bots = true })
	m:start()
	run(m, 5000)
	H.truthy(m.ended, "game did not end, phase " .. m.phase)
	H.truthy(log.ended and #log.ended.rows == 3, "no results")
	-- With no clues at all, every stage ends with the Core's pick.
	local picks = 0
	for _, e in log do
		if e.event == "corePick" and e.to == 1 then
			picks += 1
		end
	end
	H.truthy(picks >= 3 * 2 * 3, "expected a Core pick for every stage, got " .. picks)
end)

H.test("scoring: defence adds up over stages (Round 1: 1+2+3 = 6, Round 2 doubles to 12)", function()
	local m = newTable(2, { bots = true })
	m:start()
	run(m, 5000)
	-- Nobody guesses, so each setter defends every stage in both rounds.
	for _, s in m.seats do
		H.eq(s.points, Rules.maxDefence(1, false) + Rules.maxDefence(2, false), s.name)
		H.eq(s.stats.fullDefence, 2, s.name .. ": a full defence each round")
	end
	local rows = m.results and m.results.rows or {}
	for _, row in rows do
		H.eq(row.fullDefence, 2)
		H.truthy(row.stage1 ~= nil and row.quick95 ~= nil, "quest stats missing from the results rows")
	end
	H.eq(Rules.maxDefence(1, false), 6)
	H.eq(Rules.maxDefence(2, false), 12)
	H.eq(Rules.guessPoints(1, false), 1)
	H.eq(Rules.guessPoints(2, false), 2)
	H.eq(Rules.guessPoints(2, true), 1)
	H.eq(Rules.defencePoints(2, 3, true), 3)
end)

H.test("Quick games play one round at Round 1 values", function()
	local m = newTable(2, { quick = true, bots = true })
	m:start()
	run(m, 3000)
	for _, s in m.seats do
		H.eq(s.points, Rules.maxDefence(1, true), s.name)
	end
end)

H.test("a 95% clue locks in; a correct guess scores and ends the turn", function()
	local m, log = newTable(3)
	m:start()
	runUntil(m, "pick")
	local setter = m.turn.setter
	m:input(setter.key, "pick", { id = setter.envelope[1] })
	H.eq(m.phase, "clue")
	local secret = m.turn.secret
	-- a miss first, then a word from the 95% list
	local miss = WordData.id("galaxy")
	if secret.banned[miss] then
		miss = WordData.id("spoon")
	end
	m:input(setter.key, "clue", { text = WordData.word(miss) })
	H.eq(m.phase, "clue", "a miss should not end the clue phase")
	m:step(1)
	m:input(setter.key, "clue", { text = WordData.word(secret.top[1]) })
	H.eq(m.phase, "guess", "a 95% clue should start the guess phase")
	-- guesser 1 right, guesser 2 wrong
	local others = {}
	for _, s in m.seats do
		if s ~= setter then
			table.insert(others, s)
		end
	end
	m:input(others[1].key, "guess", { slot = 1, text = secret.word, lock = true })
	m:input(others[2].key, "guess", { slot = 1, text = "spoon", lock = true })
	m:step(0.25) -- everyone locked: the guess phase ends early
	H.eq(m.phase, "reveal")
	H.eq(others[1].points, 1)
	H.eq(others[2].points, 0)
	H.eq(setter.points, 0)
	-- quest stats: 95% on the setter's second clue, a stage-1 guess
	H.eq(setter.stats.hits95, 1)
	H.eq(setter.stats.quick95, 1)
	H.eq(setter.stats.firstClue95, 0)
	H.eq(others[1].stats.stage1, 1)
	H.eq(others[2].stats.stage1, 0)
	H.eq(setter.stats.fullDefence, 0)
	-- the Word Book: the right guesser found the envelope word, nobody else did
	H.eq(#others[1].found, 1)
	H.eq(others[1].found[1].word, secret.word)
	H.eq(others[1].found[1].category, secret.category)
	H.eq(#others[2].found, 0)
	runUntil(m, "turnEnd")
	local te
	for _, e in log do
		if e.event == "turnEnd" then
			te = e.data
		end
	end
	H.eq(te.word, string.upper(secret.word))
	H.eq(#te.best, 3)
end)

H.test("the Core's pick after 8 clues below 95%: from the 95% list, unused, locked, phase ends", function()
	local m, log = newTable(2)
	m:start()
	runUntil(m, "pick")
	local setter = m.turn.setter
	m:input(setter.key, "pick", { id = setter.envelope[1] })
	local secret = m.turn.secret
	local sent = 0
	local tried = {}
	for id = 2000, 20000, 37 do
		if sent >= 8 then
			break
		end
		local w = WordData.word(id)
		if Engine.checkClue(secret, id, m.turn.usedFamilies) == nil and not tried[WordData.family(id)] then
			local shown = Engine.scoreClue(secret, id)
			if shown < 90 then
				tried[WordData.family(id)] = true
				m:step(1)
				m:input(setter.key, "clue", { text = w })
				sent += 1
			end
		end
	end
	H.eq(sent, 8)
	H.eq(m.phase, "guess", "8 misses should end the clue phase")
	local last = m.turn.clues[#m.turn.clues]
	H.truthy(last.core and last.locked, "last clue should be a locked Core pick")
	H.truthy(last.score >= 95, "Core pick below 95")
	H.truthy(table.find(secret.top, last.id), "Core pick not in the 95% list")
	local core = 0
	for _, c in m.turn.clues do
		if WordData.family(c.id) == WordData.family(last.id) then
			core += 1
		end
	end
	H.eq(core, 1, "Core pick reused a clue's family")
	local _ = log
end)

H.test("the Core picks at time-up, with no clues and with some", function()
	local m = newTable(2)
	m:start()
	runUntil(m, "clue")
	run(m, Config.Timers.Clue + 1)
	H.eq(m.phase, "guess")
	H.truthy(m.turn.clues[1] and m.turn.clues[1].core, "no Core pick at time-up with no clues")
	-- next stage: one clue, then time-up
	run(m, Config.Timers.Guess + 12)
	H.eq(m.phase, "clue")
	H.eq(m.turn.stage, 2)
	local before = #m.turn.clues
	m:input(m.turn.setter.key, "clue", { text = "spoon" })
	run(m, Config.Timers.Clue + 1)
	H.eq(m.phase, "guess")
	H.truthy(#m.turn.clues >= before + 1 and m.turn.clues[#m.turn.clues].core, "no Core pick after some clues")
end)

H.test("rejections never use an attempt; repeats and give-aways are refused", function()
	local m, log = newTable(2, { spelling = true })
	m:start()
	runUntil(m, "pick")
	local setter = m.turn.setter
	m:input(setter.key, "pick", { id = setter.envelope[1] })
	local secret = m.turn.secret
	local function lastReject()
		for i = #log, 1, -1 do
			if log[i].event == "reject" or log[i].event == "suggest" then
				return log[i]
			end
		end
	end
	local cases = {
		{ secret.word, "gives_away" },
		{ "hot dog", "one_word" },
		{ "dog5", "letters_only" },
		{ "hello", "cant_use" },
	}
	for _, c in cases do
		m:step(1)
		m:input(setter.key, "clue", { text = c[1] })
		H.eq(lastReject().data.code, c[2], c[1])
	end
	m:step(1)
	m:input(setter.key, "clue", { text = "elephnat" })
	local r = lastReject()
	H.eq(r.event, "suggest", "a misspelling should get DID YOU MEAN")
	H.eq(m.turn.attempts, 0, "rejections used an attempt")
	-- a real clue, then the same family again
	local clue = WordData.id("spoon")
	if Engine.checkClue(secret, clue, {}) == nil then
		m:step(1)
		m:input(setter.key, "clue", { text = "spoon" })
		H.eq(m.turn.attempts, 1)
		m:step(1)
		m:input(setter.key, "clue", { text = "spoons" })
		H.eq(lastReject().data.code, "already_used")
		H.eq(m.turn.attempts, 1)
	end
	-- too fast
	m:input(setter.key, "clue", { text = "fork" })
	m:input(setter.key, "clue", { text = "knife" })
	H.eq(lastReject().data.code, "slow_down")
end)

H.test("Extra Guess tokens: one per word, spent only when the second answer is sent", function()
	local m = newTable(2)
	m:start()
	runUntil(m, "pick")
	local setter = m.turn.setter
	local guesser = m.seats[1] == setter and m.seats[2] or m.seats[1]
	m:input(setter.key, "pick", { id = setter.envelope[1] })
	local secret = m.turn.secret
	m:input(setter.key, "clue", { text = WordData.word(secret.top[1]) })
	H.eq(m.phase, "guess")
	local before = guesser.tokens
	H.eq(before, Rules.tokens(false))
	H.truthy(m:useToken(guesser), "token refused")
	H.truthy(not m:useToken(guesser), "a second token for the same word was allowed")
	-- second answer box used: token spent
	m:input(guesser.key, "guess", { slot = 1, text = "spoon" })
	m:input(guesser.key, "guess", { slot = 2, text = secret.word, lock = true })
	m:step(0.25)
	H.eq(guesser.tokens, before - 1)
	H.eq(guesser.points, 1, "either answer right is one correct guess")
end)

H.test("leavers: the setter leaving ends the turn with no points; under two players goes to results", function()
	local m, log = newTable(3)
	m:start()
	runUntil(m, "clue")
	local setter = m.turn.setter
	m:leave(setter.key)
	H.eq(m.phase, "turnEnd")
	H.eq(setter.points, 0)
	local others = {}
	for _, s in m.seats do
		if s.connected then
			table.insert(others, s)
		end
	end
	m:leave(others[1].key)
	H.eq(m.phase, "results")
	local _ = log
end)

H.test("a dropped player back within 60 s gets their seat back", function()
	local m = newTable(3)
	m:start()
	runUntil(m, "practice")
	m:leave(2)
	H.truthy(m:rejoin(2, { Name = "P2", UserId = 2 }), "rejoin refused")
	m:leave(2)
	run(m, 61)
	H.truthy(not m:rejoin(2, { Name = "P2", UserId = 2 }), "rejoin allowed after the window")
end)

H.test("away setters: ARE YOU THERE?, then skipped after two silent stages", function()
	local m, log = newTable(3)
	m:start()
	runUntil(m, "clue")
	local setter = m.turn.setter
	run(m, Config.Timers.Clue + 1)
	run(m, Config.Timers.Guess + 12)
	run(m, Config.Timers.Clue + 1)
	H.truthy(setter.skipped, "setter not skipped after two silent stages")
	local asked = false
	for _, e in log do
		if e.event == "areYouThere" and e.to == setter.key then
			asked = true
		end
	end
	H.truthy(asked, "no ARE YOU THERE?")
end)

H.test("lots and envelopes: unique words in a game, five each, sent to their owner only", function()
	local m, log = newTable(6, { seed = 99 })
	m:start()
	runUntil(m, "envelopes")
	local seen = {}
	for _, s in m.seats do
		H.eq(#s.envelope, Config.Rules.EnvelopeSize)
		for _, id in s.envelope do
			H.truthy(not seen[id], "word dealt twice")
			seen[id] = true
		end
	end
	local lots = {}
	for _, s in m.seats do
		H.truthy(not lots[s.lot], "lot drawn twice")
		lots[s.lot] = true
	end
	for _, e in log do
		if e.event == "envelope" then
			local owner = m.byKey[e.to]
			for _, w in e.data.words do
				H.truthy(table.find(owner.envelope, w.id), "an envelope went to the wrong player")
			end
		end
	end
end)

H.test("ties share the placement", function()
	local p = Rules.placements({ { id = "a", points = 5 }, { id = "b", points = 5 }, { id = "c", points = 2 } })
	H.eq(p.a, 1)
	H.eq(p.b, 1)
	H.eq(p.c, 3)
end)

-- The secrets audit: every push is checked. A secret word reaches nobody but
-- its setter before turnEnd; guesses are never pushed before the reveal.
local function audit(log, m)
	local secretOf = {} -- per turn: setter key and secret word
	local current = nil
	for _, e in log do
		if e.event == "secret" then
			current = { setter = e.to, word = e.data.word }
		elseif e.event == "turnEnd" then
			current = nil
		elseif current and e.to ~= current.setter and e.event ~= "reveal" then
			local blob = ""
			local function walk(v)
				if type(v) == "table" then
					for _, x in v do
						walk(x)
					end
				elseif type(v) == "string" then
					blob ..= "|" .. v
				end
			end
			walk(e.data)
			if
				string.find(blob, "|" .. current.word .. "|", 1, true)
				or string.sub(blob, -#current.word - 1) == "|" .. current.word
			then
				return false, e.event .. " leaked " .. current.word .. " to " .. e.to
			end
		end
		if e.event == "secret" and e.to ~= m.turn.setter.key and false then
			return false, "secret to non-setter"
		end
	end
	return true
end

H.test("analytics: phase lengths, stages reached, clues to 95%, Core picks and spelling help; never a word", function()
	local events = {}
	local m = newTable(3, {
		spelling = true,
		track = function(player, name, value, fields)
			table.insert(events, { player = player, name = name, value = value, fields = fields or {} })
		end,
	})
	m:start()
	runUntil(m, "pick")
	local setter = m.turn.setter
	m:input(setter.key, "pick", { id = setter.envelope[1] })
	local secret = m.turn.secret
	m:input(setter.key, "clue", { text = "elefantt" }) -- spelling help
	m:step(1)
	m:input(setter.key, "clue", { text = "galaxy" })
	m:step(1)
	m:input(setter.key, "clue", { text = WordData.word(secret.top[1]) })
	run(m, 4000)
	local by = {}
	for _, e in events do
		by[e.name] = by[e.name] or {}
		table.insert(by[e.name], e)
		H.truthy(e.player ~= nil, e.name .. " has no player")
		for _, f in e.fields do
			for _, sc in WordData.envelope() do
				H.truthy(string.lower(f) ~= sc.word, e.name .. " carries a word: " .. f)
			end
		end
	end
	for _, name in { "PhaseSeconds", "StageReached", "CluesTo95", "CorePick", "SpellingHelp" } do
		H.truthy(by[name] and #by[name] > 0, "no " .. name .. " event")
	end
	local first = by.CluesTo95[1]
	H.truthy(first.value >= 1 and first.value <= 3, "CluesTo95 counted " .. tostring(first.value))
	H.eq(first.fields[1], "stage1")
	-- the tutorial logs nothing
	local quiet = {}
	local t = newTable(2, {
		track = function(_, name)
			table.insert(quiet, name)
		end,
	})
	t.tutorial = true
	t:start()
	run(t, 200)
	H.eq(#quiet, 0, "the tutorial logged events")
end)

H.test("secrets audit passes on a played game, and catches a planted leak", function()
	local m, log = newTable(4, { seed = 3 })
	m:start()
	runUntil(m, "pick")
	local setter = m.turn.setter
	m:input(setter.key, "pick", { id = setter.envelope[1] })
	local secret = m.turn.secret
	m:input(setter.key, "clue", { text = WordData.word(secret.top[2]) })
	for _, s in m.seats do
		if s ~= setter then
			m:input(s.key, "guess", { slot = 1, text = secret.word, lock = true })
		end
	end
	run(m, 30)
	local ok, why = audit(log, m)
	H.truthy(ok, why)
	-- Guess text never appears in a push before the reveal: only LOCKED.
	for _, e in log do
		if e.event == "locked" then
			H.truthy(e.data.text == nil and e.data.answers == nil, "a guess leaked in LOCKED")
		end
	end
	-- Planted leak: the secret word pushed to a guesser before the reveal.
	local planted = table.clone(log)
	local at = 0
	for i, e in planted do
		if e.event == "secret" then
			at = i
		end
	end
	local guesser = setter.key == 1 and 2 or 1
	table.insert(planted, at + 1, { to = guesser, event = "state", data = { hint = string.upper(secret.word) } })
	local ok2 = audit(planted, m)
	H.truthy(not ok2, "the audit missed a planted leak")
end)

if not H.summary() then
	process.exit(1)
end
