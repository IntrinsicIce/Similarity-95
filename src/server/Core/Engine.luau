--!strict
-- The Core: tidies what players type, finds the word, scores clues on the 95%
-- scale and checks clues and guesses (build prompt 5.3, 7 and 8.4). Server only.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: any)
local WordData = require(script.Parent.WordData)
local WordRules = require(script.Parent.WordRules)

local Engine = {}

export type Secret = WordData.Secret

-- Rejection codes and the words players see (8.4).
Engine.Messages = {
	empty = "TYPE A WORD",
	not_a_word = "NOT A WORD I KNOW: CHECK THE SPELLING",
	one_word = "ONE WORD ONLY",
	letters_only = "LETTERS ONLY",
	too_long = "TOO LONG",
	cant_use = "CAN'T USE THAT WORD",
	gives_away = "THAT GIVES YOUR WORD AWAY",
	already_used = "ALREADY USED",
	already_guessed = "ALREADY GUESSED",
	slow_down = "SLOW DOWN",
}

local CURLY = {
	["\u{2018}"] = "'",
	["\u{2019}"] = "'",
	["\u{201B}"] = "'",
	["\u{2032}"] = "'",
	["\u{201C}"] = '"',
	["\u{201D}"] = '"',
	["\u{2013}"] = "-",
	["\u{2014}"] = "-",
}

-- Tidies raw input (8.2: trim, lowercase, straighten quotes, strip
-- surrounding punctuation and a trailing 's). Returns the tidy word, or nil
-- and a rejection code.
function Engine.tidy(raw: string): (string?, string?)
	local s = raw
	for from, to in CURLY do
		s = string.gsub(s, from, to)
	end
	s = string.lower(s)
	s = string.gsub(s, "^%s+", "")
	s = string.gsub(s, "%s+$", "")
	if s == "" then
		return nil, "empty"
	end
	if string.find(s, "%s") then
		return nil, "one_word"
	end
	-- Strip surrounding punctuation (quotes, dots, !?, brackets).
	s = string.gsub(s, "^[%p]+", "")
	s = string.gsub(s, "[%p]+$", "")
	s = string.gsub(s, "'s$", "")
	if s == "" then
		return nil, "letters_only"
	end
	if #s > Config.Typing.MaxChars then
		return nil, "too_long"
	end
	if not string.match(s, "^[a-z][a-z'%-]*$") or string.find(s, "[%-']$") then
		return nil, "letters_only"
	end
	return s, nil
end

-- Finds a tidy word in the list. Returns its id, or nil and a code:
-- "cant_use" for real words that are never shown, "not_a_word" otherwise.
-- A word the owner banned live (8.3) is "cant_use" too.
function Engine.lookup(word: string): (number?, string?)
	local id = WordData.id(word)
	if id then
		if WordRules.isBanned(id) then
			return nil, "cant_use"
		end
		return id, nil
	end
	-- Try without hyphens or apostrophes (ice-cream -> icecream).
	local bare = string.gsub(word, "[%-']", "")
	if bare ~= word then
		id = WordData.id(bare)
		if id then
			if WordRules.isBanned(id) then
				return nil, "cant_use"
			end
			return id, nil
		end
	end
	if WordData.rejectedReason(word) or WordData.rejectedReason(bare) then
		return nil, "cant_use"
	end
	return nil, "not_a_word"
end

-- Similarity -------------------------------------------------------------

local pqTables: { [number]: buffer } = {}
local pqOrder: { number } = {}

local function pqTable(secretId: number): buffer
	local t = pqTables[secretId]
	if t then
		return t
	end
	local meta = WordData.meta()
	local m, d, k = meta.pq.subspaces, meta.pq.subDims, meta.pq.centroids
	local row, off, sc = WordData.fullRow(secretId)
	assert(row, "no full vector for secret word")
	local books = WordData.books()
	t = buffer.create(m * k * 8)
	for j = 0, m - 1 do
		local base = off + j * d
		for c = 0, k - 1 do
			local bo = ((j * k + c) * d) * 4
			local sum = 0
			for x = 0, d - 1 do
				sum += buffer.readf32(books, bo + x * 4) * (buffer.readi8(row :: buffer, base + x) * sc)
			end
			buffer.writef64(t, (j * k + c) * 8, sum)
		end
	end
	pqTables[secretId] = t
	table.insert(pqOrder, secretId)
	if #pqOrder > 64 then
		pqTables[table.remove(pqOrder, 1) :: number] = nil
	end
	return t
end

-- Cosine similarity between a secret word (with a full vector) and any word,
-- less the clue's hub penalty (WordData.hub).
function Engine.similarity(secretId: number, clueId: number): number
	local meta = WordData.meta()
	local a, ao, sa = WordData.fullRow(secretId)
	assert(a, "no full vector for secret word")
	if clueId < meta.everyday then
		local b, bo, sb = WordData.fullRow(clueId)
		local dot = 0
		for x = 0, meta.dims - 1 do
			dot += buffer.readi8(a :: buffer, ao + x) * buffer.readi8(b :: buffer, bo + x)
		end
		return dot * sa * sb - WordData.hub(clueId)
	end
	local t = pqTable(secretId)
	local codes, co = WordData.pqCode(clueId)
	local m, k = meta.pq.subspaces, meta.pq.centroids
	local total = 0
	for j = 0, m - 1 do
		total += buffer.readf64(t, (j * k + buffer.readu8(codes, co + j)) * 8)
	end
	return total
end

-- The shared curve: the same for every secret word (Config.Scale.Absolute).
function Engine.absScore(sim: number): number
	if sim <= 0 then
		return 0
	end
	local curve = Config.Scale.Absolute
	for i = 1, #curve - 1 do
		local a, b = curve[i], curve[i + 1]
		if sim <= b.sim then
			return a.score + (sim - a.sim) / (b.sim - a.sim) * (b.score - a.score)
		end
	end
	return Config.Scale.TopCap
end

-- The secret's own rank curve: piecewise linear in similarity between anchors.
function Engine.rankScore(sim: number, anchors: { { sim: number, score: number, rank: number } }): number
	local top = anchors[1]
	if not top then
		return 0
	end
	if sim >= top.sim then
		if top.sim >= 1 then
			return Config.Scale.TopCap
		end
		return math.min(
			Config.Scale.TopCap,
			top.score + (sim - top.sim) / (1 - top.sim) * (Config.Scale.TopCap - top.score)
		)
	end
	if sim <= 0 then
		return 0
	end
	for i = 1, #anchors do
		local a = anchors[i]
		local b = anchors[i + 1]
		local sb = if b then b.sim else 0
		local vb = if b then b.score else 0
		if sim >= sb then
			if a.sim == sb then
				return a.score
			end
			return vb + (sim - sb) / (a.sim - sb) * (a.score - vb)
		end
	end
	return 0
end

-- The score: the higher of the two curves (the owner: any number of words can
-- reach 95% if they're close enough).
function Engine.score(sim: number, anchors: { { sim: number, score: number, rank: number } }): number
	return math.max(Engine.absScore(sim), Engine.rankScore(sim, anchors))
end

function Engine.shown(score: number): number
	return math.floor(score * 10 + 0.5 + 1e-7) / 10
end

-- The score shown for a clue. Rare words near a secret word have exact scores
-- stored with it; any other rare word is held just below the near list's
-- floor, so compression error never lifts a far word toward 95%.
-- The owner's score override for a pair (from a score report) wins.
function Engine.scoreClue(secret: Secret, clueId: number): number
	local fixed = WordRules.override(secret.id, clueId)
	if fixed then
		return fixed
	end
	local shown = Engine.shown(Engine.score(Engine.similarity(secret.id, clueId), secret.anchors))
	if clueId >= WordData.everyday() and (secret.nearRaw ~= nil or secret.near ~= nil) then
		local near = WordData.near(secret)
		local exact = near[clueId]
		if exact then
			local lifted = WordData.floors(secret)[clueId]
			return if lifted and lifted > exact then lifted else exact
		end
		local floor = WordData.meta().nearMin or 0
		if floor > 0 then
			shown = math.min(shown, Engine.shown(floor - 0.1))
		end
	end
	-- a relation floor (WordNet: same meaning, category and member, opposite)
	local lifted = WordData.floors(secret)[clueId]
	if lifted and lifted > shown then
		return lifted
	end
	return shown
end

function Engine.passes(shown: number): boolean
	return shown >= Config.Scale.Pass
end

function Engine.band(shown: number): (string, string)
	for _, b in Config.Bands do
		if shown >= b.min then
			return b.key, b.label
		end
	end
	return "cold", "COLD"
end

-- Checks ------------------------------------------------------------------

-- A setter's clue: not the secret word or a form of it, not a word built
-- from it, not already used this turn (any form). usedFamilies maps family
-- id -> true for every clue so far this turn.
function Engine.checkClue(secret: Secret, clueId: number, usedFamilies: { [number]: boolean }): string?
	if clueId == secret.id or secret.banned[clueId] or secret.accepted[clueId] then
		return "gives_away"
	end
	if WordData.family(clueId) == WordData.family(secret.id) then
		return "gives_away"
	end
	if usedFamilies[WordData.family(clueId)] then
		return "already_used"
	end
	return nil
end

-- A guess is right if it's the word or an accepted form (plural, UK/US).
function Engine.isCorrect(secret: Secret, guessId: number): boolean
	return guessId == secret.id or secret.accepted[guessId] == true
end

-- The Core's pick (7): a random word from the 95% list that isn't used
-- (by family) or banned. rng: function(n) -> 1..n.
function Engine.corePick(secret: Secret, usedFamilies: { [number]: boolean }, rng: (number) -> number): number?
	local options = {}
	for _, id in secret.top do
		if not usedFamilies[WordData.family(id)] and not secret.banned[id] and not WordRules.isBanned(id) then
			table.insert(options, id)
		end
	end
	if #options == 0 then
		return nil
	end
	return options[rng(#options)]
end

-- Admin debug: anchors for any word, worked out on the spot (5.3). Bans only
-- the word's own family (the full banned forms are worked out offline).
function Engine.anchorsFor(secretId: number): ({ { sim: number, score: number, rank: number } }, { number })
	WordData.loadAllVectors()
	local meta = WordData.meta()
	local n = meta.everyday
	local sims = table.create(n, 0) :: { number }
	local own = WordData.family(secretId)
	local hasFull = WordData.fullRow(secretId) ~= nil
	local ids = table.create(n, 0) :: { number }
	for i = 0, n - 1 do
		ids[i + 1] = i
		if WordData.family(i) == own then
			sims[i + 1] = -2
		elseif hasFull then
			sims[i + 1] = Engine.similarity(secretId, i)
		else
			sims[i + 1] = Engine.similarity(i, secretId) - WordData.hub(i)
		end
	end
	table.sort(ids, function(x, y)
		local sx, sy = sims[x + 1], sims[y + 1]
		if sx == sy then
			return x < y
		end
		return sx > sy
	end)
	local want = {}
	local last = 0
	for _, a in Config.Scale.Anchors do
		want[a.rank] = a.score
		last = math.max(last, a.rank)
	end
	local seen, rank, top, anchors = {}, 0, {}, {}
	for _, i in ids do
		if sims[i + 1] <= -1.5 then
			break
		end
		local f = WordData.family(i)
		if not seen[f] then
			seen[f] = true
			rank += 1
			table.insert(top, i)
			local sc = want[rank]
			if sc then
				local s = sims[i + 1]
				if s > 0 and (#anchors == 0 or s < anchors[#anchors].sim) then
					table.insert(anchors, { rank = rank, sim = s, score = sc })
				end
				if rank == last then
					break
				end
			end
		end
	end
	-- the 95% list: every family's best word at 95%+, up to TopMax
	local list = {}
	for _, i in top do
		if #list >= Config.Scale.TopMax then
			break
		end
		if Engine.passes(Engine.shown(Engine.score(sims[i + 1], anchors))) then
			table.insert(list, i)
		else
			break
		end
	end
	return anchors, list
end

return Engine
