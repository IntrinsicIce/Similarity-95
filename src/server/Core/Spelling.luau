--!strict
-- Spelling help like Krillion's (build prompt 8.6): when an entry isn't in
-- the list, offer what the player probably meant. Choices come from spelling
-- alone (never the secret word), only displayable words are offered, and
-- real words are never changed.
--
-- One slip: every edit of the input is checked against the whole list.
-- Two slips (words of 5+ letters): a SymSpell deletion index over the
-- everyday set, built in the background after start-up in a flat buffer.
-- Sound-alikes: a phonetic key index over the everyday set (fone -> phone).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: any)
local WordData = require(script.Parent.WordData)

local Spelling = {}

local ALPHA = "abcdefghijklmnopqrstuvwxyz"

-- Keys next to each other on QWERTY keyboards and phone keyboards.
local ROWS = { "qwertyuiop", "asdfghjkl", "zxcvbnm" }
local NEAR: { [string]: { [string]: boolean } } = {}
do
	local pos = {}
	for r, row in ROWS do
		for c = 1, #row do
			pos[string.sub(row, c, c)] = { r, c + (r - 1) * 0.5 }
		end
	end
	for a, pa in pos do
		NEAR[a] = {}
		for b, pb in pos do
			if a ~= b and math.abs(pa[1] - pb[1]) <= 1 and math.abs(pa[2] - pb[2]) <= 1.01 then
				NEAR[a][b] = true
			end
		end
	end
end

-- A rough sound key: common English spellings that sound alike collapse
-- to one form (ph/f, ck/k, soft c/s, z/s, doubled letters...).
function Spelling.soundKey(w: string): string
	local s = w
	s = string.gsub(s, "ph", "f")
	s = string.gsub(s, "gh", "g")
	s = string.gsub(s, "ck", "k")
	s = string.gsub(s, "qu", "kw")
	s = string.gsub(s, "wh", "w")
	s = string.gsub(s, "^kn", "n")
	s = string.gsub(s, "^wr", "r")
	s = string.gsub(s, "c([eiy])", "s%1")
	s = string.gsub(s, "c", "k")
	s = string.gsub(s, "x", "ks")
	s = string.gsub(s, "z", "s")
	s = string.gsub(s, "y", "i")
	s = string.gsub(s, "ee", "i")
	s = string.gsub(s, "ea", "i")
	s = string.gsub(s, "oo", "u")
	s = string.gsub(s, "ou", "u")
	s = string.gsub(s, "ai", "a")
	s = string.gsub(s, "ay", "a")
	s = string.gsub(s, "(%a)%1+", "%1")
	-- Drop vowels after the first letter: most sound-alike slips are vowels.
	local first = string.sub(s, 1, 1)
	local rest = string.gsub(string.sub(s, 2), "[aeiou]", "")
	return first .. rest
end

-- Weighted slip cost between two words (optimal string alignment): a swap
-- of two letters counts as one slip, neighbouring keys and doubled letters
-- are cheaper. Returns (slips, cost).
function Spelling.distance(a: string, b: string): (number, number)
	local la, lb = #a, #b
	local d: { { number } } = {}
	local c: { { number } } = {}
	for i = 0, la do
		d[i] = { [0] = i }
		c[i] = { [0] = i }
	end
	for j = 0, lb do
		d[0][j] = j
		c[0][j] = j
	end
	for i = 1, la do
		local ai = string.sub(a, i, i)
		for j = 1, lb do
			local bj = string.sub(b, j, j)
			if ai == bj then
				d[i][j] = d[i - 1][j - 1]
				c[i][j] = c[i - 1][j - 1]
			else
				local sub = 1
				local near = NEAR[ai]
				if near and near[bj] then
					sub = 0.6
				elseif string.find("aeiou", ai, 1, true) and string.find("aeiou", bj, 1, true) then
					sub = 0.7
				end
				-- Deleting a doubled letter or adding one is a cheap slip.
				local del = if i > 1 and string.sub(a, i - 1, i - 1) == ai then 0.5 else 0.85
				local ins = if j > 1 and string.sub(b, j - 1, j - 1) == bj then 0.5 else 0.7
				local best = d[i - 1][j - 1] + 1
				local bestc = c[i - 1][j - 1] + sub
				if d[i - 1][j] + 1 < best or (d[i - 1][j] + 1 == best and c[i - 1][j] + del < bestc) then
					best = d[i - 1][j] + 1
					bestc = c[i - 1][j] + del
				end
				if d[i][j - 1] + 1 < best or (d[i][j - 1] + 1 == best and c[i][j - 1] + ins < bestc) then
					best = d[i][j - 1] + 1
					bestc = c[i][j - 1] + ins
				end
				if i > 1 and j > 1 and ai == string.sub(b, j - 1, j - 1) and string.sub(a, i - 1, i - 1) == bj then
					if d[i - 2][j - 2] + 1 <= best then
						best = d[i - 2][j - 2] + 1
						bestc = math.min(bestc, c[i - 2][j - 2] + 0.8)
					end
				end
				d[i][j] = best
				c[i][j] = bestc
			end
		end
	end
	return d[la][lb], c[la][lb]
end

local function maxSlips(w: string): number
	return if #w <= Config.Typing.SpellShortLength
		then Config.Typing.SpellMaxSlipsShort
		else Config.Typing.SpellMaxSlipsLong
end

-- The deletion index ---------------------------------------------------------

local PREFIX = 8 -- SymSpell prefix length: only the first 8 letters are indexed
local SLOTS = 2 ^ 22
local keys: buffer? = nil -- u32 hash per slot (0 = empty)
local vals: buffer? = nil -- u32 word id + 1 per slot
local sounds: { [string]: number } = {}
local building = false
local ready = false

local function hashSkip(w: string, skipA: number, skipB: number): number
	local h = 2166136261
	for i = 1, #w do
		if i ~= skipA and i ~= skipB then
			h = bit32.bxor(h, string.byte(w, i))
			h = (h * 403 + bit32.lshift(bit32.band(h, 0xFF), 24)) % 4294967296
		end
	end
	if h == 0 then
		h = 1
	end
	return h
end

local function insert(h: number, id: number)
	local k = keys :: buffer
	local v = vals :: buffer
	local slot = h % SLOTS
	while true do
		local cur = buffer.readu32(k, slot * 4)
		if cur == 0 then
			buffer.writeu32(k, slot * 4, h)
			buffer.writeu32(v, slot * 4, id + 1)
			return
		end
		if cur == h and buffer.readu32(v, slot * 4) == id + 1 then
			return
		end
		slot = (slot + 1) % SLOTS
	end
end

local function each(h: number, fn: (number) -> ())
	local k = keys :: buffer
	local v = vals :: buffer
	local slot = h % SLOTS
	while true do
		local cur = buffer.readu32(k, slot * 4)
		if cur == 0 then
			return
		end
		if cur == h then
			fn(buffer.readu32(v, slot * 4) - 1)
		end
		slot = (slot + 1) % SLOTS
	end
end

-- Builds the index. yieldEvery: words between yields (0 = never yield).
function Spelling.build(yieldEvery: number?)
	if building or ready then
		return
	end
	building = true
	keys = buffer.create(SLOTS * 4)
	vals = buffer.create(SLOTS * 4)
	sounds = {}
	local n = WordData.everyday()
	for id = 0, n - 1 do
		local w = WordData.word(id)
		if string.match(w, "^[a-z]+$") then
			local p = string.sub(w, 1, PREFIX)
			local l = #p
			insert(hashSkip(p, 0, 0), id)
			for i = 1, l do
				insert(hashSkip(p, i, 0), id)
				for j = i + 1, l do
					insert(hashSkip(p, i, j), id)
				end
			end
			local key = Spelling.soundKey(w)
			if sounds[key] == nil then
				sounds[key] = id
			end
		end
		if yieldEvery and yieldEvery > 0 and id % yieldEvery == 0 then
			task.wait()
		end
	end
	ready = true
	building = false
end

function Spelling.isReady(): boolean
	return ready
end

-- Suggestions -----------------------------------------------------------------

export type Choice = { id: number, word: string, slips: number, cost: number }

local function rankCost(id: number, slips: number, cost: number): number
	-- Fewer slips first, then more common words (id = frequency rank).
	return cost + 0.6 * (slips - 1) + 0.45 * math.log10(1 + id / 1000)
end

-- Returns up to Config.Typing.SpellChoices choices, best first. exclude(id)
-- removes words (a setter's own word forms). Real words return {}.
function Spelling.suggest(word: string, exclude: ((number) -> boolean)?): { Choice }
	if WordData.id(word) then
		return {}
	end
	local limit = maxSlips(word)
	local found: { [number]: Choice } = {}
	local function consider(id: number)
		if found[id] or (exclude and exclude(id)) then
			return
		end
		local w = WordData.word(id)
		local slips, cost = Spelling.distance(word, w)
		if slips <= limit then
			found[id] = { id = id, word = w, slips = slips, cost = rankCost(id, slips, cost) }
		end
	end
	-- One slip against the whole list.
	local n = #word
	local function try(s: string)
		local id = WordData.id(s)
		if id then
			consider(id)
		end
	end
	for i = 1, n do
		try(string.sub(word, 1, i - 1) .. string.sub(word, i + 1))
		if i < n then
			try(
				string.sub(word, 1, i - 1)
					.. string.sub(word, i + 1, i + 1)
					.. string.sub(word, i, i)
					.. string.sub(word, i + 2)
			)
		end
		for c = 1, 26 do
			local ch = string.sub(ALPHA, c, c)
			try(string.sub(word, 1, i - 1) .. ch .. string.sub(word, i + 1))
		end
	end
	for i = 1, n + 1 do
		for c = 1, 26 do
			try(string.sub(word, 1, i - 1) .. string.sub(ALPHA, c, c) .. string.sub(word, i))
		end
	end
	-- Two slips through the deletion index.
	if ready and limit >= 2 then
		local p = string.sub(word, 1, PREFIX)
		local l = #p
		each(hashSkip(p, 0, 0), consider)
		for i = 1, l do
			each(hashSkip(p, i, 0), consider)
			for j = i + 1, l do
				each(hashSkip(p, i, j), consider)
			end
		end
	end
	-- Sound-alikes.
	if ready then
		local id = sounds[Spelling.soundKey(word)]
		if id and not found[id] and not (exclude and exclude(id)) then
			local w = WordData.word(id)
			local slips, cost = Spelling.distance(word, w)
			if slips <= limit + 1 then
				found[id] = { id = id, word = w, slips = slips, cost = rankCost(id, math.min(slips, 1), cost * 0.6) }
			end
		end
	end
	local list = {}
	for _, ch in found do
		table.insert(list, ch)
	end
	table.sort(list, function(a, b)
		if a.cost == b.cost then
			return a.id < b.id
		end
		return a.cost < b.cost
	end)
	local out = {}
	for i = 1, math.min(Config.Typing.SpellChoices, #list) do
		out[i] = list[i]
	end
	return out
end

-- At the buzzer: an unconfirmed answer counts as its top choice only if that
-- choice is one slip away (8.6).
function Spelling.buzzerFix(word: string, exclude: ((number) -> boolean)?): number?
	local choices = Spelling.suggest(word, exclude)
	local top = choices[1]
	if top and top.slips <= 1 then
		return top.id
	end
	return nil
end

return Spelling
