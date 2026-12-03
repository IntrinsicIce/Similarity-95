--!strict
-- TEST BOT players for Studio (build prompt 18): clearly labelled, never in
-- a live game. They play through the same Match inputs as real players:
-- as setter they pick a word and give clues (sometimes from the 95% list,
-- often near misses); as guessers they guess with the engine, better when
-- the clues are strong.
local Bots = {}

export type Brain = { nextAt: number, phaseSeen: string, stage: number, key: number }

local brains: { [any]: { [number]: Brain } } = {}

function Bots.forget(match: any)
	brains[match] = nil
end

local function brainFor(match: any, key: number): Brain
	local t = brains[match]
	if not t then
		t = {}
		brains[match] = t
	end
	local b = t[key]
	if not b then
		b = { nextAt = 0, phaseSeen = "", stage = 0, key = key }
		t[key] = b
	end
	return b
end

-- rng: fn(n) -> 1..n. Called every frame for each bot seat.
function Bots.think(match: any, engine: any, words: any, rng: (number) -> number)
	for _, seat in match.seats do
		if seat.isBot and seat.connected then
			local b = brainFor(match, seat.key)
			local turn = match.turn
			local phaseKey = match.phase .. (turn and (":" .. turn.stage) or "")
			if b.phaseSeen ~= phaseKey then
				b.phaseSeen = phaseKey
				b.nextAt = match.clock + 1.5 + rng(30) / 10
			end
			if match.clock >= b.nextAt then
				b.nextAt = match.clock + 3 + rng(40) / 10
				Bots.act(match, seat, engine, words, rng)
			end
		end
	end
end

function Bots.act(match: any, seat: any, engine: any, words: any, rng: (number) -> number)
	local phase = match.phase
	local turn = match.turn
	if phase == "practice" then
		match:input(seat.key, "ready", {})
		return
	end
	if not turn then
		return
	end
	if phase == "pick" and turn.setter == seat then
		match:input(seat.key, "pick", { id = seat.envelope[rng(#seat.envelope)] })
	elseif phase == "clue" and turn.setter == seat then
		local secret = turn.secret
		-- One in three clues from the 95% list; otherwise a near miss from
		-- the everyday words.
		local id
		if rng(3) == 1 then
			id = secret.top[rng(#secret.top)]
		else
			for _ = 1, 30 do
				local cand = rng(math.min(20000, words.everyday())) - 1
				if engine.checkClue(secret, cand, turn.usedFamilies) == nil then
					id = cand
					break
				end
			end
		end
		if id and engine.checkClue(secret, id, turn.usedFamilies) == nil then
			match:input(seat.key, "clue", { text = words.word(id) })
		end
	elseif phase == "guess" and turn.setter ~= seat then
		local g = turn.guesses[seat.key]
		if g and g.locked then
			return
		end
		-- The better the best clue, the likelier the bot knows the word.
		local best = 0
		for _, c in turn.clues do
			best = math.max(best, c.score)
		end
		local chance = math.clamp((best - 80) / 40, 0.05, 0.5)
		local text
		if rng(100) <= chance * 100 then
			text = turn.secret.word
		else
			text = words.word(rng(5000) - 1)
		end
		match:input(seat.key, "guess", { slot = 1, text = text, lock = true })
	end
end

return Bots
