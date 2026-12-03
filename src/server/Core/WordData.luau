--!strict
-- Loads the word data from ServerStorage.WordData (build prompt 5.4).
-- Everything stays on the server. Vector chunks are decoded the first time a
-- word in them is needed, so start-up only reads the word list, the families,
-- the rejected-word hashes and the secret-word records.
local Base64 = require(script.Parent.Base64)

export type Secret = {
	id: number, -- 0-based word id
	word: string,
	kind: string, -- "E" envelope, "P" practice
	category: string,
	anchors: { { sim: number, score: number, rank: number } },
	top: { number }, -- the 95% list: legal everyday words at 95%+ (ids, best first; 15 to 60)
	banned: { [number]: boolean },
	accepted: { [number]: boolean },
	nearRaw: string?, -- base64: rare words scoring nearMin+, exact (decoded on first use)
	near: { [number]: number }?, -- rare word id -> exact shown score
	floorsRaw: string?, -- "id:floor,...": relation floors (decoded on first use)
	floors: { [number]: number }?, -- clue id -> the lowest score it can show
}

local WordData = {}

local loader: ((string) -> any)? = nil
local meta: any = nil
local words: { string } = {} -- words[id + 1]
local index: { [string]: number } = {}
local scale: buffer = buffer.create(0)
local family: buffer = buffer.create(0)
local rejected: buffer = buffer.create(0)
local books: buffer = buffer.create(0)
local hub: { [number]: number } = {}
local vecChunks: { [number]: buffer } = {}
local pqChunks: { [number]: buffer } = {}
local extra: { [number]: { offset: number, scale: number } } = {}
local extraRows: buffer = buffer.create(0)
local secrets: { [string]: Secret } = {}
local secretById: { [number]: Secret } = {}
local envelope: { Secret } = {}
local practice: { Secret } = {}
local loaded = false

local function load(name: string): any
	assert(loader, "WordData.init was not called")
	return loader(name)
end

local function decodeChunks(prefix: string, info: any): buffer
	local total = 0
	local parts = {}
	for c = 0, info.chunks - 1 do
		local s = load(prefix .. "_" .. c)
		parts[c + 1] = s
		total += Base64.decodedSize(s)
	end
	local out = buffer.create(total)
	local o = 0
	for _, s in parts do
		o += Base64.decodeInto(s, out, o)
	end
	return out
end

local function splitNumbers(s: string): { number }
	local out = {}
	if s == "" then
		return out
	end
	for part in string.gmatch(s, "[^,]+") do
		table.insert(out, tonumber(part) :: number)
	end
	return out
end

local function parseSecret(line: string): Secret
	local f = string.split(line, "|")
	local anchors = {}
	if f[4] ~= "" then
		for part in string.gmatch(f[4], "[^,]+") do
			local r, sim, sc = string.match(part, "^([^:]+):([^:]+):([^:]+)$")
			table.insert(
				anchors,
				{ rank = tonumber(r) :: number, sim = tonumber(sim) :: number, score = tonumber(sc) :: number }
			)
		end
	end
	local banned, accepted = {}, {}
	for _, id in splitNumbers(f[6]) do
		banned[id] = true
	end
	for _, id in splitNumbers(f[7]) do
		accepted[id] = true
	end
	local w = f[1]
	return {
		id = index[w],
		word = w,
		kind = f[2],
		category = f[3],
		anchors = anchors,
		top = splitNumbers(f[5]),
		banned = banned,
		accepted = accepted,
		nearRaw = f[8] or "",
		floorsRaw = f[9] or "",
	}
end

-- A secret's relation floors (WordNet links the vectors under-score: same
-- meaning, category and member, opposite): clue id -> the lowest score.
local NOFLOORS: { [number]: number } = {}
function WordData.floors(s: Secret): { [number]: number }
	local got = s.floors
	if got then
		return got
	end
	local raw = s.floorsRaw or ""
	if raw == "" then
		s.floors = NOFLOORS
		return NOFLOORS
	end
	local out = {}
	for part in string.gmatch(raw, "[^,]+") do
		local id, v = string.match(part, "^(%d+):([%d%.]+)$")
		if id then
			out[tonumber(id) :: number] = tonumber(v) :: number
		end
	end
	s.floors = out
	return out
end

-- The exact scores of the rare words near a secret word (export_luau's near
-- list): uint24 id + uint16 shown x 10 per entry.
function WordData.near(s: Secret): { [number]: number }
	if s.near then
		return s.near
	end
	local map = {}
	local raw = s.nearRaw or ""
	if raw ~= "" then
		local b = Base64.decode(raw)
		for k = 0, buffer.len(b) // 5 - 1 do
			local o = k * 5
			local id = buffer.readu16(b, o) + buffer.readu8(b, o + 2) * 65536
			map[id] = buffer.readu16(b, o + 3) / 10
		end
	end
	s.near = map
	s.nearRaw = nil
	return map
end

function WordData.init(load_: (string) -> any)
	loader = load_
	meta = load("Meta")
	words = {}
	index = {}
	for c = 0, meta.wordChunks - 1 do
		local chunk: string = load("Words_" .. c)
		for w in string.gmatch(chunk, "[^\n]+") do
			table.insert(words, w)
			index[w] = #words - 1
		end
	end
	assert(#words == meta.words, "word count mismatch")
	scale = Base64.decode(load("Scale"))
	family = decodeChunks("Family", meta.family)
	rejected = decodeChunks("Rejected", meta.rejected)
	books = decodeChunks("Books", meta.books)
	-- Hub penalties: [u24 id][u16 penalty x 10000] (tools/words/scale.py HUB_START)
	hub = {}
	local hb = Base64.decode(load("Hub"))
	for k = 0, buffer.len(hb) // 5 - 1 do
		local o = k * 5
		local id = buffer.readu16(hb, o) + buffer.readu8(hb, o + 2) * 65536
		hub[id] = buffer.readu16(hb, o + 3) / 10000
	end
	vecChunks = {}
	pqChunks = {}
	-- Extra: [n x u32 ids][n x u16 scales][n x 300 int8]
	extra = {}
	local ex = Base64.decode(load("Extra"))
	local n = meta.extra
	extraRows = ex
	for k = 0, n - 1 do
		local id = buffer.readu32(ex, k * 4)
		local s16 = buffer.readu16(ex, n * 4 + k * 2)
		extra[id] = { offset = n * 6 + k * meta.dims, scale = s16 / 65536 / 127 }
	end
	secrets, secretById, envelope, practice = {}, {}, {}, {}
	for c = 0, meta.secretChunks - 1 do
		local chunk: string = load("Secrets_" .. c)
		for line in string.gmatch(chunk, "[^\n]+") do
			local s = parseSecret(line)
			secrets[s.word] = s
			secretById[s.id] = s
			table.insert(if s.kind == "E" then envelope else practice, s)
		end
	end
	loaded = true
end

-- What a hub word (NOW, GET, THERE...) loses from every similarity: words
-- close to almost everything in web text say little about meaning.
function WordData.hub(id: number): number
	return hub[id] or 0
end

function WordData.isLoaded(): boolean
	return loaded
end

function WordData.meta(): any
	return meta
end

function WordData.count(): number
	return #words
end

function WordData.everyday(): number
	return meta.everyday
end

function WordData.word(id: number): string
	return words[id + 1]
end

function WordData.id(word: string): number?
	return index[word]
end

function WordData.family(id: number): number
	local o = id * 3
	return buffer.readu8(family, o) + buffer.readu8(family, o + 1) * 256 + buffer.readu8(family, o + 2) * 65536
end

function WordData.secret(word: string): Secret?
	return secrets[word]
end

function WordData.secretById(id: number): Secret?
	return secretById[id]
end

function WordData.envelope(): { Secret }
	return envelope
end

function WordData.practice(): { Secret }
	return practice
end

function WordData.daily(): { number }
	return meta.daily
end

-- FNV-1a 32-bit, matching tools/words/export_luau.py.
function WordData.fnv32(s: string): number
	local h = 2166136261
	for i = 1, #s do
		h = bit32.bxor(h, string.byte(s, i))
		-- h * 16777619 mod 2^32, split so it stays exact in doubles.
		h = (h * 403 + bit32.lshift(bit32.band(h, 0xFF), 24)) % 4294967296
	end
	return h
end

local REASON_NAMES = { "unsafe", "chat", "number", "contact", "personal_name", "two_letters" }

-- If the word is a real word the game knows but never shows, its reason.
function WordData.rejectedReason(word: string): string?
	local h = WordData.fnv32(word)
	local lo, hi = 0, buffer.len(rejected) // 5 - 1
	while lo <= hi do
		local mid = (lo + hi) // 2
		local v = buffer.readu32(rejected, mid * 5)
		if v == h then
			return REASON_NAMES[buffer.readu8(rejected, mid * 5 + 4)]
		elseif v < h then
			lo = mid + 1
		else
			hi = mid - 1
		end
	end
	return nil
end

-- Everyday vectors -------------------------------------------------------

local function vecChunk(c: number): buffer
	local b = vecChunks[c]
	if not b then
		b = Base64.decode(load("Vec_" .. c))
		vecChunks[c] = b
	end
	return b
end

-- Returns (buffer, offset, scale) for a word with a full-precision vector.
function WordData.fullRow(id: number): (buffer?, number, number)
	if id < meta.everyday then
		local per = meta.vec.rowsPerChunk
		local c = id // per
		local b = vecChunk(c)
		return b, (id - c * per) * meta.dims, buffer.readu16(scale, id * 2) / 65536 / 127
	end
	local e = extra[id]
	if e then
		return extraRows, e.offset, e.scale
	end
	return nil, 0, 0
end

function WordData.pqCode(id: number): (buffer, number)
	local r = id - meta.everyday
	local per = meta.pq.rowsPerChunk
	local c = r // per
	local b = pqChunks[c]
	if not b then
		b = Base64.decode(load("PQ_" .. c))
		pqChunks[c] = b
	end
	return b, (r - c * per) * meta.pq.subspaces
end

function WordData.books(): buffer
	return books
end

-- Decodes every everyday chunk (admin tools only).
function WordData.loadAllVectors()
	for c = 0, meta.vec.chunks - 1 do
		vecChunk(c)
	end
end

return WordData
