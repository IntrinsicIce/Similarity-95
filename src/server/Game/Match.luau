--!strict
-- One game at one table, from the intro to the results (build prompt 6 and
-- 7). A state machine moved on by step(dt); the server calls it every frame
-- and the tests call it directly. All talking to players goes through
-- opts.send, so the secrets audit can record every push:
--   * a player's envelope goes to that player only;
--   * a secret word reaches nobody else before its reveal;
--   * guesses are never sent before the reveal, only each player's LOCKED;
--   * other players only ever see the game's own copy of a list word.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: any)
local Rules = require(Shared:WaitForChild("Rules") :: any)

local Match = {}
Match.__index = Match

export type Seat = {
	key: number, -- userId (or a test bot's negative id)
	player: any,
	name: string,
	color: number, -- 1..6
	lot: number,
	points: number,
	envelope: { number }, -- word ids
	usedWords: { [number]: boolean },
	tokens: number,
	connected: boolean,
	leftAt: number?,
	away: number, -- clue phases with no input as setter
	skipped: boolean,
	isBot: boolean,
	stats: { correct: number, fastest: number?, defence: number, bestClue: number, firstClue95: number },
}

local PHASE_TIME = {
	intro = Config.Timers.Intro,
	lots = Config.Timers.Lots,
	envelopes = Config.Timers.Envelopes,
	practice = Config.Timers.Practice,
	turnIntro = Config.Timers.TurnIntro,
	pick = Config.Timers.Pick,
	clue = Config.Timers.Clue,
	guess = Config.Timers.Guess,
	turnEnd = Config.Timers.TurnEnd,
	roundSummary = Config.Timers.RoundSummary,
}

-- opts: { players = { {key, player, name, isBot?} }, quick = bool,
--   send = fn(player, event, data), engine, words, spelling,
--   rng = fn(n) -> 1..n, recent = { [key] = { [wordId] = true } },
--   avoid = { [wordId] = true } (today's Daily Word), onEnd = fn(results),
--   timeScale = number?, track = fn(player, name, value, fields)? (analytics) }
function Match.new(opts: any)
	local self = setmetatable({}, Match)
	self.opts = opts
	self.engine = opts.engine
	self.words = opts.words
	self.spelling = opts.spelling
	self.quick = opts.quick == true
	-- the tutorial (build prompt 16): one round, the player sets first, then
	-- guesses the TUTORIAL HOST's word
	self.tutorial = opts.tutorial == true
	self.turnsDone = 0
	self.rng = opts.rng
	self.clock = 0
	self.timeScale = opts.timeScale or 1
	self.seats = {} :: { Seat }
	self.byKey = {} :: { [number]: Seat }
	for i, p in opts.players do
		local seat: Seat = {
			key = p.key,
			player = p.player,
			name = p.name,
			color = i,
			lot = 0,
			points = 0,
			envelope = {},
			usedWords = {},
			tokens = math.max(1, Rules.tokens(self.quick)),
			connected = true,
			leftAt = nil,
			away = 0,
			skipped = false,
			isBot = p.isBot == true,
			found = {}, -- envelope words guessed right ({ word, category }, for the Word Book)
			stats = {
				correct = 0,
				fastest = nil,
				defence = 0,
				bestClue = 0,
				firstClue95 = 0,
				hits95 = 0, -- the setter's own clues at 95%+
				defended = 0, -- stages nobody guessed
				chances = 0, -- stages they could play (setter or guesser)
				acted = 0, -- stages they did play (a clue, or an answer typed)
				stage1 = 0, -- words guessed in stage 1
				quick95 = 0, -- turns locked at 95% within 3 of their own clues
				fullDefence = 0, -- turns nobody cracked in any stage
			},
		}
		table.insert(self.seats, seat)
		self.byKey[p.key] = seat
	end
	self.order = {} :: { Seat }
	self.round = 1
	self.turnIndex = 0
	self.phase = "none"
	self.timer = 0
	self.ended = false
	self.practice = nil
	self.turn = nil
	self.log = {} -- phase history for pacing analytics
	return self
end

-- Sending ----------------------------------------------------------------

function Match:send(seat: Seat, event: string, data: any)
	if seat.connected and seat.player then
		self.opts.send(seat.player, event, data)
	end
end

function Match:broadcast(event: string, data: any)
	for _, s in self.seats do
		self:send(s, event, data)
	end
	if self.opts.watchers then
		for _, w in self.opts.watchers() do
			self.opts.send(w, event, data)
		end
	end
end

function Match:active(): { Seat }
	local out = {}
	for _, s in self.seats do
		if s.connected then
			table.insert(out, s)
		end
	end
	return out
end

-- The public picture of the table (what a watcher may see).
function Match:rounds(): number
	return if self.tutorial then 1 else Rules.rounds(self.quick)
end

function Match:publicState(): any
	local seats = {}
	for _, s in self.seats do
		table.insert(seats, {
			key = s.key,
			name = s.name,
			color = s.color,
			points = s.points,
			lot = s.lot,
			connected = s.connected,
			isBot = s.isBot,
		})
	end
	local turn = self.turn
	local t = nil
	if turn then
		local clues = {}
		for _, c in turn.clues do
			table.insert(clues, { word = c.word, score = c.score, stage = c.stage, locked = c.locked, core = c.core })
		end
		local locked = {}
		for key, g in turn.guesses do
			if g.locked then
				table.insert(locked, key)
			end
		end
		t = {
			setter = turn.setter.key,
			stage = turn.stage,
			cluesLeft = Config.Rules.CluesPerStage - turn.attempts,
			clues = clues,
			locked = locked,
			wrong = turn.wrongList,
		}
	end
	return {
		phase = self.phase,
		timer = math.max(0, self.timer),
		timerMax = self.timerMax or 0,
		round = self.round,
		rounds = self:rounds(),
		quick = self.quick,
		tutorial = self.tutorial or nil,
		seats = seats,
		order = self:orderKeys(),
		turn = t,
	}
end

function Match:orderKeys(): { number }
	local out = {}
	for _, s in self.order do
		table.insert(out, s.key)
	end
	return out
end

function Match:pushState()
	self:broadcast("state", self:publicState())
end

-- Phases ------------------------------------------------------------------

-- Analytics (build prompt 7): logged for the game's first human player
-- (Roblox's custom events need a player), or the seat's own player.
function Match:track(name: string, value: number, fields: { string }?, seat: Seat?)
	local fn = self.opts.track
	if not fn or self.tutorial then
		return
	end
	local who = seat and seat.player
	if not who then
		for _, s in self.seats do
			if s.player and not s.isBot then
				who = s.player
				break
			end
		end
	end
	if who then
		fn(who, name, value, fields)
	end
end

function Match:enter(phase: string, time: number?)
	local last = self.log[#self.log]
	if last and last.phase ~= "none" then
		self:track("PhaseSeconds", math.floor((self.clock - last.at) * 10 + 0.5) / 10, { last.phase })
	end
	self.phase = phase
	self.timer = time or PHASE_TIME[phase] or 0
	self.timerMax = self.timer
	table.insert(self.log, { phase = phase, at = self.clock })
	self:pushState()
end

function Match:start()
	self:enter("intro")
end

function Match:step(dt: number)
	if self.ended then
		return
	end
	dt *= self.timeScale
	self.clock += dt
	self:checkLeavers()
	if self.ended then
		return
	end
	self.timer -= dt
	if self.phase == "guess" and self.turn and self:allLocked() then
		self.timer = math.min(self.timer, 0)
	end
	if self.phase == "practice" and self.practice and self:allReady() then
		self.timer = math.min(self.timer, 0)
	end
	if self.timer <= 0 then
		self:advance()
	end
end

function Match:advance()
	local p = self.phase
	if p == "intro" then
		self:drawLots()
	elseif p == "lots" then
		self:dealEnvelopes()
	elseif p == "envelopes" then
		self:startPractice()
	elseif p == "practice" then
		self.practice = nil
		self.turnIndex = 0
		self:nextTurn()
	elseif p == "turnIntro" then
		self:enter("pick")
		self:sendEnvelope(self.turn.setter)
	elseif p == "pick" then
		self:pickWord(self.turn.setter, nil)
	elseif p == "clue" then
		self:clueTimeUp()
	elseif p == "guess" then
		self:resolveGuesses()
	elseif p == "reveal" then
		self:afterReveal()
	elseif p == "turnEnd" then
		self:nextTurn()
	elseif p == "roundSummary" then
		self.round += 1
		self.turnIndex = 0
		self:nextTurn()
	elseif p == "results" then
		self:finish()
	end
end

-- Lots and envelopes -----------------------------------------------------------

function Match:drawLots()
	local n = #self.seats
	local nums = {}
	for i = 1, n do
		nums[i] = i
	end
	for i = n, 2, -1 do
		local j = self.rng(i)
		nums[i], nums[j] = nums[j], nums[i]
	end
	for i, s in self.seats do
		s.lot = nums[i]
	end
	self.order = table.clone(self.seats)
	table.sort(self.order, function(a, b)
		if self.tutorial and a.isBot ~= b.isBot then
			return b.isBot -- (the player sets first in the tutorial)
		end
		return a.lot < b.lot
	end)
	self:enter("lots")
end

function Match:dealEnvelopes()
	local pool = self.words.envelope()
	local taken: { [number]: boolean } = {}
	local avoid = self.opts.avoid or {}
	for _, s in self.seats do
		local recent = (self.opts.recent and self.opts.recent[s.key]) or {}
		local picks = {}
		local tries = 0
		while #picks < Config.Rules.EnvelopeSize and tries < 5000 do
			tries += 1
			local w = pool[self.rng(#pool)]
			local id = w.id
			-- unique in the game; not recently dealt to this player (relaxed late)
			if not taken[id] and not avoid[id] and (tries > 2000 or not recent[id]) then
				taken[id] = true
				table.insert(picks, id)
			end
		end
		s.envelope = picks
		self:sendEnvelope(s)
	end
	self:enter("envelopes")
end

function Match:sendEnvelope(s: Seat)
	local words = {}
	for _, id in s.envelope do
		table.insert(words, { id = id, word = string.upper(self.words.word(id)), used = s.usedWords[id] == true })
	end
	self:send(s, "envelope", { words = words })
end

-- Practice: one practice word for everyone; each player sees their own
-- scores; the board shows the five closest (player names and scores only).
function Match:startPractice()
	local list = self.words.practice()
	local secret = list[self.rng(#list)]
	self.practice = { secret = secret, best = {}, ready = {}, last = {} }
	self:enter("practice")
	self:broadcast("practice", { board = {} })
end

function Match:allReady(): boolean
	local pr = self.practice
	if not pr then
		return false
	end
	for _, s in self:active() do
		if not s.isBot and not pr.ready[s.key] then
			return false
		end
	end
	return true
end

function Match:practiceEntry(s: Seat, text: string)
	local pr = self.practice
	local id, why = self:resolveEntry(s, text, nil)
	if not id then
		return
	end
	local secret = pr.secret
	if id == secret.id or secret.accepted[id] then
		self:send(s, "reject", { code = "gives_away", text = "THAT'S THE WORD! TRY ANOTHER" })
		return
	end
	local shown = self.engine.scoreClue(secret, id)
	self:send(s, "practiceScore", { word = string.upper(self.words.word(id)), score = shown })
	local best = pr.best[s.key]
	if not best or shown > best then
		pr.best[s.key] = shown
	end
	local board = {}
	for key, sc in pr.best do
		local seat = self.byKey[key]
		if seat then
			table.insert(board, { name = seat.name, score = sc })
		end
	end
	table.sort(board, function(a, b)
		return a.score > b.score
	end)
	while #board > 5 do
		table.remove(board)
	end
	self:broadcast("practice", { board = board })
	local _ = why
end

-- Turns --------------------------------------------------------------------

function Match:eligibleSetters(): { Seat }
	local out = {}
	for _, s in self.order do
		if s.connected and not s.skipped then
			table.insert(out, s)
		end
	end
	return out
end

function Match:nextTurn()
	if #self:active() < Config.Rules.MinPlayers then
		self:showResults()
		return
	end
	self.turnIndex += 1
	local order = self.order
	while self.turnIndex <= #order and (not order[self.turnIndex].connected or order[self.turnIndex].skipped) do
		self.turnIndex += 1
	end
	if self.turnIndex > #order then
		if self.round < self:rounds() then
			self.turn = nil
			self:enter("roundSummary")
		else
			self:showResults()
		end
		return
	end
	local setter = order[self.turnIndex]
	self.turn = {
		setter = setter,
		secret = nil,
		stage = 1,
		attempts = 0,
		clues = {},
		usedFamilies = {},
		guesses = {},
		wrong = {},
		wrongList = {},
		tokensUsed = {},
		lastInput = 0,
		inputThisStage = false,
		correct = {},
		phaseStart = 0,
	}
	self:enter("turnIntro")
end

-- The setter picks a word from their envelope (a random one at time-up).
function Match:pickWord(s: Seat, id: number?)
	local turn = self.turn
	if not turn or turn.setter ~= s or self.phase ~= "pick" then
		return
	end
	local options = {}
	for _, wid in s.envelope do
		if not s.usedWords[wid] then
			table.insert(options, wid)
		end
	end
	if #options == 0 then
		options = table.clone(s.envelope)
	end
	if id == nil or not table.find(options, id) then
		id = options[self.rng(#options)]
	end
	s.usedWords[id :: number] = true
	turn.secret = self.words.secretById(id :: number)
	self:send(s, "secret", { word = string.upper(self.words.word(id :: number)), id = id })
	self:startClues()
end

function Match:startClues()
	local turn = self.turn
	turn.attempts = 0
	turn.inputThisStage = false
	turn.guesses = {}
	turn.phaseStart = self.clock
	self:enter("clue")
end

-- Entries (clues, guesses and practice share the same checks) ---------------

-- Tidies and finds an entry. Sends the right rejection or spelling help to
-- the player and returns nil if it can't be used. exclude: secret for the
-- setter (their own word's forms are never offered).
function Match:rateOk(s: Seat): boolean
	local now = self.clock
	local last = (s :: any).lastEntry or -100
	if now - last < Config.Typing.MinEntryGap / self.timeScale and not s.isBot then
		self:send(s, "reject", { code = "slow_down", text = self.engine.Messages.slow_down })
		return false
	end
	(s :: any).lastEntry = now
	return true
end

function Match:resolveEntry(s: Seat, text: string, secret: any?, skipRate: boolean?): (number?, string?)
	if not skipRate and not self:rateOk(s) then
		return nil, "slow_down"
	end
	if type(text) ~= "string" or #text > 64 then
		return nil, "bad"
	end
	local word, why = self.engine.tidy(text)
	if not word then
		self:send(s, "reject", { code = why, text = self.engine.Messages[why :: string] })
		return nil, why
	end
	local id, lookupWhy = self.engine.lookup(word)
	if id then
		return id, nil
	end
	if lookupWhy == "not_a_word" and self.spelling then
		local exclude = nil
		if secret then
			exclude = function(cid: number)
				return cid == secret.id or secret.banned[cid] == true or secret.accepted[cid] == true
			end
		end
		local choices = self.spelling.suggest(word, exclude)
		if #choices > 0 then
			local out = {}
			for _, c in choices do
				table.insert(out, string.upper(c.word))
			end
			self:send(s, "suggest", { choices = out })
			self:track("SpellingHelp", 1, { if secret then "clue" else "guess" }, s)
			return nil, "suggest"
		end
	end
	self:send(s, "reject", { code = lookupWhy, text = self.engine.Messages[lookupWhy :: string] })
	return nil, lookupWhy
end

function Match:clueEntry(s: Seat, text: string)
	local turn = self.turn
	if not turn or turn.setter ~= s or self.phase ~= "clue" then
		return
	end
	turn.inputThisStage = true
	local id = self:resolveEntry(s, text, turn.secret)
	if not id then
		return
	end
	local why = self.engine.checkClue(turn.secret, id, turn.usedFamilies)
	if why then
		self:send(s, "reject", { code = why, text = self.engine.Messages[why] })
		return
	end
	self:addClue(id, false)
end

function Match:addClue(id: number, core: boolean)
	local turn = self.turn
	local shown = self.engine.scoreClue(turn.secret, id)
	if core and shown < Config.Scale.Pass then
		shown = Config.Scale.Pass -- a Core pick is always on the 95% list
	end
	local clue = {
		id = id,
		word = string.upper(self.words.word(id)),
		score = shown,
		stage = turn.stage,
		core = core,
		locked = false,
	}
	table.insert(turn.clues, clue)
	turn.usedFamilies[self.words.family(id)] = true
	if not core then
		turn.attempts += 1
		local st = turn.setter.stats
		st.bestClue = math.max(st.bestClue, shown)
	end
	local passes = self.engine.passes(shown)
	if passes then
		clue.locked = true
		if not core then
			turn.setter.stats.hits95 += 1
		end
		if not core and turn.attempts == 1 and turn.stage == 1 then
			turn.setter.stats.firstClue95 += 1
		end
		if not core and turn.attempts <= 3 then
			turn.setter.stats.quick95 += 1
		end
		if not core then
			self:track("CluesTo95", turn.attempts, { "stage" .. turn.stage })
		end
	end
	self:broadcast("clue", {
		word = clue.word,
		score = clue.score,
		stage = clue.stage,
		core = core,
		locked = clue.locked,
		cluesLeft = Config.Rules.CluesPerStage - turn.attempts,
	})
	if passes then
		self:startGuessing()
	elseif turn.attempts >= Config.Rules.CluesPerStage then
		self:corePick()
	else
		self:pushState()
	end
end

-- The Core's pick: after 8 misses or at time-up, a random 95% clue.
function Match:corePick()
	local turn = self.turn
	local id = self.engine.corePick(turn.secret, turn.usedFamilies, self.rng)
	self:track("CorePick", 1, { if turn.attempts >= Config.Rules.CluesPerStage then "misses" else "timeUp" })
	self:broadcast("corePick", {})
	if id then
		self:addClue(id, true)
	else
		self:startGuessing()
	end
end

function Match:clueTimeUp()
	local turn = self.turn
	local setter = turn.setter
	if not turn.inputThisStage and not setter.isBot then
		setter.away += 1
		self:send(setter, "areYouThere", {})
		if setter.away >= 2 then
			setter.skipped = true
		end
	end
	self:corePick()
end

-- Guessing -------------------------------------------------------------------

function Match:startGuessing()
	local turn = self.turn
	turn.guesses = {}
	turn.phaseStart = self.clock
	self:enter("guess")
end

function Match:guessers(): { Seat }
	local out = {}
	local turn = self.turn
	for _, s in self.seats do
		if s.connected and s ~= turn.setter then
			table.insert(out, s)
		end
	end
	return out
end

function Match:allLocked(): boolean
	local any = false
	for _, s in self:guessers() do
		any = true
		local g = self.turn.guesses[s.key]
		if not (g and g.locked) then
			return false
		end
	end
	return any
end

-- A guesser's draft or locked answer. slot 1 or 2 (2 needs a token).
function Match:guessEntry(s: Seat, slot: number, text: string, lock: boolean)
	local turn = self.turn
	if not turn or self.phase ~= "guess" or s == turn.setter or not s.connected then
		return
	end
	local g = turn.guesses[s.key]
	if not g then
		g = { answers = {}, locked = false, at = nil }
		turn.guesses[s.key] = g
	end
	if g.locked then
		return
	end
	if slot == 2 and not turn.tokensUsed[s.key] then
		return
	end
	if type(text) ~= "string" then
		return
	end
	g.answers[slot] = { text = text }
	if lock then
		if not self:rateOk(s) then
			return
		end
		-- Check each answer now so the player can fix it before the buzzer.
		for k = 1, 2 do
			local a = g.answers[k]
			if a and a.text ~= "" then
				local id, why = self:resolveEntry(s, a.text, nil, true)
				if not id then
					local _ = why
					return
				end
				if turn.wrong[id] then
					self:send(s, "reject", { code = "already_guessed", text = self.engine.Messages.already_guessed })
					return
				end
				a.id = id
			end
		end
		g.locked = true
		g.at = self.clock - turn.phaseStart
		self:broadcast("locked", { key = s.key })
		self:pushState()
	end
end

-- Spends an Extra Guess token: opens a second answer box. At most one token
-- per secret word, across all its stages.
function Match:useToken(s: Seat): boolean
	local turn = self.turn
	if not turn or s == turn.setter or (self.phase ~= "guess" and self.phase ~= "clue") then
		return false
	end
	if turn.tokensUsed[s.key] or s.tokens <= 0 then
		return false
	end
	turn.tokensUsed[s.key] = true
	self:send(s, "tokenOpen", {})
	return true
end

function Match:resolveGuesses()
	local turn = self.turn
	local results = {}
	local anyCorrect = false
	local guessPts = Rules.guessPoints(self.round, self.quick)
	-- who took part in this stage (coins need players who were there)
	turn.setter.stats.chances += 1
	if turn.attempts > 0 then
		turn.setter.stats.acted += 1
	end
	for _, s in self:guessers() do
		local g = turn.guesses[s.key]
		local shown = {}
		local right = false
		s.stats.chances += 1
		if g and ((g.answers[1] and g.answers[1].text ~= "") or (g.answers[2] and g.answers[2].text ~= "")) then
			s.stats.acted += 1
		end
		if g then
			for k = 1, 2 do
				local a = g.answers[k]
				if a and a.text and a.text ~= "" then
					local id = a.id
					local fixed = false
					if not id then
						local word = self.engine.tidy(a.text)
						if word then
							id = self.engine.lookup(word)
							if not id and self.spelling then
								id = self.spelling.buzzerFix(word, nil)
								fixed = id ~= nil
							end
						end
					end
					if id then
						if k == 2 then
							s.tokens -= 1 -- spent only if the second answer was sent
						end
						local ok = self.engine.isCorrect(turn.secret, id)
						right = right or ok
						table.insert(shown, { word = string.upper(self.words.word(id)), correct = ok, fixed = fixed })
						if not ok then
							turn.wrong[id] = true
							table.insert(turn.wrongList, string.upper(self.words.word(id)))
						end
					end
				end
			end
		end
		if right then
			anyCorrect = true
			s.points += guessPts
			s.stats.correct += 1
			if turn.stage == 1 then
				s.stats.stage1 += 1
			end
			if turn.secret.kind == "E" then
				table.insert(s.found, { word = turn.secret.word, category = turn.secret.category })
			end
			local at = g and g.at or Config.Timers.Guess
			if s.stats.fastest == nil or at < (s.stats.fastest :: number) then
				s.stats.fastest = at
			end
			table.insert(turn.correct, s.key)
		end
		table.insert(results, { key = s.key, answers = shown, correct = right })
	end
	local setterPts = 0
	if not anyCorrect then
		setterPts = Rules.defencePoints(self.round, turn.stage, self.quick)
		turn.setter.points += setterPts
		turn.setter.stats.defence += setterPts
		turn.setter.stats.defended += 1
	end
	turn.lastResult = { anyCorrect = anyCorrect, setterPoints = setterPts }
	self:broadcast("reveal", {
		results = results,
		anyCorrect = anyCorrect,
		setter = turn.setter.key,
		setterPoints = setterPts,
		guessPoints = guessPts,
		stage = turn.stage,
	})
	self:enter("reveal", Rules.revealTime(#results))
end

function Match:afterReveal()
	local turn = self.turn
	if turn.lastResult.anyCorrect or turn.stage >= Config.Rules.Stages then
		if not turn.lastResult.anyCorrect then
			turn.setter.stats.fullDefence += 1 -- nobody cracked any stage
		end
		self:endTurn(false)
	else
		turn.stage += 1
		self:broadcast("stage", { stage = turn.stage, setterPoints = turn.lastResult.setterPoints })
		self:startClues()
	end
end

-- The word on the ring display, who got it, and the three best clues.
function Match:endTurn(setterLeft: boolean)
	local turn = self.turn
	self.turnsDone += 1
	if turn.secret and not setterLeft then
		self:track("StageReached", turn.stage, { if turn.correct and #turn.correct > 0 then "cracked" else "defended" })
	end
	local best = {}
	if turn.secret then
		for i = 1, math.min(3, #turn.secret.top) do
			local id = turn.secret.top[i]
			table.insert(
				best,
				{ word = string.upper(self.words.word(id)), score = self.engine.scoreClue(turn.secret, id) }
			)
		end
	end
	-- what can be reported (build prompt 18): the turn's clues and scores,
	-- now that the word is out
	if turn.secret then
		local list = {}
		for _, c in turn.clues do
			table.insert(list, { id = c.id, word = c.word, score = c.score, core = c.core })
		end
		self.lastTurn = { secretId = turn.secret.id, word = string.upper(turn.secret.word), clues = list }
	end
	self:broadcast("turnEnd", {
		word = turn.secret and string.upper(turn.secret.word) or "",
		setter = turn.setter.key,
		correct = turn.correct,
		best = best,
		setterLeft = setterLeft,
	})
	self:enter("turnEnd")
end

-- Results ---------------------------------------------------------------------

function Match:showResults()
	local scores = {}
	for _, s in self.seats do
		table.insert(scores, { id = s.key, points = s.points })
	end
	local places = Rules.placements(scores)
	local rows = {}
	local bestClue, fastest, defence = nil, nil, nil
	for _, s in self.seats do
		table.insert(rows, {
			key = s.key,
			name = s.name,
			points = s.points,
			place = places[s.key],
			tokensLeft = s.tokens,
			connected = s.connected,
			isBot = s.isBot,
			correct = s.stats.correct,
			defended = s.stats.defended,
			hits95 = s.stats.hits95,
			firstClue95 = s.stats.firstClue95,
			chances = s.stats.chances,
			acted = s.stats.acted,
			stage1 = s.stats.stage1,
			quick95 = s.stats.quick95,
			fullDefence = s.stats.fullDefence,
		})
		if s.stats.bestClue > 0 and (not bestClue or s.stats.bestClue > bestClue.score) then
			bestClue = { name = s.name, score = s.stats.bestClue }
		end
		if s.stats.fastest and (not fastest or s.stats.fastest < fastest.time) then
			fastest = { name = s.name, time = s.stats.fastest }
		end
		if s.stats.defence > 0 and (not defence or s.stats.defence > defence.points) then
			defence = { name = s.name, points = s.stats.defence }
		end
	end
	table.sort(rows, function(a, b)
		return a.place < b.place
	end)
	self.results = {
		rows = rows,
		stats = { bestClue = bestClue, fastest = fastest, defence = defence },
		quick = self.quick,
		seconds = self.clock,
		players = #self.seats,
	}
	self.turn = nil
	self:broadcast("results", self.results)
	self:enter("results", Config.Timers.PlayAgain)
end

function Match:finish()
	if self.ended then
		return
	end
	self.ended = true
	self.phase = "ended"
	if self.opts.onEnd then
		self.opts.onEnd(self.results, self)
	end
end

-- Leavers and rejoins ---------------------------------------------------------

function Match:leave(key: number)
	local s = self.byKey[key]
	if not s or not s.connected then
		return
	end
	s.connected = false
	s.leftAt = self.clock
	self:broadcast("left", { key = key, name = s.name })
	local turn = self.turn
	if
		turn
		and turn.setter == s
		and (self.phase == "pick" or self.phase == "clue" or self.phase == "guess" or self.phase == "turnIntro")
	then
		-- The setter left: the turn ends, the word is shown, no points.
		self:endTurn(true)
	elseif #self:active() < Config.Rules.MinPlayers and self.phase ~= "results" then
		self:showResults()
	else
		self:pushState()
	end
end

-- A dropped player back within the grace window gets their seat back.
function Match:rejoin(key: number, player: any): boolean
	local s = self.byKey[key]
	if not s or s.connected or self.ended then
		return false
	end
	if self.clock - (s.leftAt or 0) > Config.Timers.RejoinGrace then
		return false
	end
	s.connected = true
	s.player = player
	s.leftAt = nil
	self:sendEnvelope(s)
	self:pushState()
	return true
end

function Match:checkLeavers()
	-- Seats past the grace window stay empty; nothing to do but keep the order.
end

-- Input from players ------------------------------------------------------------

function Match:input(key: number, kind: string, data: any)
	local s = self.byKey[key]
	if not s or not s.connected or self.ended then
		return
	end
	data = if type(data) == "table" then data else {}
	if kind == "pick" then
		self:pickWord(s, tonumber(data.id))
	elseif kind == "clue" then
		self:clueEntry(s, data.text)
	elseif kind == "guess" then
		self:guessEntry(s, if data.slot == 2 then 2 else 1, data.text, data.lock == true)
	elseif kind == "token" then
		self:useToken(s)
	elseif kind == "practice" then
		if self.phase == "practice" and self.practice then
			self:practiceEntry(s, data.text)
		end
	elseif kind == "ready" then
		if self.phase == "practice" and self.practice then
			self.practice.ready[s.key] = true
			self:broadcast("ready", { key = s.key })
		end
	end
end

return Match
