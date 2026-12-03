--!strict
-- Live word rules (build prompt 8.3 and 18), changed in-game by the owner and
-- applied on every server without a republish:
--   * bans: a clue or guess word that's never accepted again ("CAN'T USE
--     THAT WORD"), and never picked by the Core;
--   * pulled: a secret word taken out of envelopes (it's never dealt again);
--   * overrides: the score shown for one pair (secret word + clue word), set
--     from a score report.
-- Kept by word, not id, so a rebuilt word list keeps them. ReportService
-- saves them in a DataStore, pushes each change to the other servers
-- (MessagingService) and loads them at start-up; this module only holds them.
local WordData = require(script.Parent.WordData)

local WordRules = {}

export type Change = {
	kind: string, -- "ban" | "unban" | "pull" | "restore" | "score" | "unscore"
	word: string?,
	secret: string?,
	clue: string?,
	score: number?,
}

local bans: { [string]: boolean } = {}
local pulled: { [string]: boolean } = {}
local overrides: { [string]: number } = {}

local function clean(w: any): string?
	if type(w) ~= "string" then
		return nil
	end
	local s = string.lower(w)
	if not string.match(s, "^[a-z][a-z'%-]*$") or #s > 30 then
		return nil
	end
	return s
end

local function pairKey(secret: string, clue: string): string
	return secret .. "|" .. clue
end

function WordRules.isBanned(id: number?): boolean
	return id ~= nil and bans[WordData.word(id)] == true
end

function WordRules.isPulled(id: number?): boolean
	return id ~= nil and pulled[WordData.word(id)] == true
end

-- The owner's score for a pair, or nil.
function WordRules.override(secretId: number, clueId: number): number?
	return overrides[pairKey(WordData.word(secretId), WordData.word(clueId))]
end

-- Ids of every pulled secret word (for a match's `avoid`).
function WordRules.pulledIds(into: { [number]: boolean }?): { [number]: boolean }
	local out = into or {}
	for w in pulled do
		local id = WordData.id(w)
		if id then
			out[id] = true
		end
	end
	return out
end

-- Checks a change and returns it cleaned, or nil and why.
function WordRules.check(c: any): (Change?, string?)
	if type(c) ~= "table" or type(c.kind) ~= "string" then
		return nil, "Bad change"
	end
	local k = c.kind
	if k == "ban" or k == "unban" or k == "pull" or k == "restore" then
		local w = clean(c.word)
		if not w then
			return nil, "Type one word"
		end
		if k == "ban" or k == "unban" then
			if not WordData.id(w) then
				return nil, string.upper(w) .. " isn't in the word list"
			end
		elseif not WordData.secret(w) then
			return nil, string.upper(w) .. " isn't a secret word"
		end
		return { kind = k, word = w }, nil
	elseif k == "score" or k == "unscore" then
		local s, cl = clean(c.secret), clean(c.clue)
		if not s or not cl or not WordData.secret(s) or not WordData.id(cl) then
			return nil, "Pick a secret word and a clue from the lists"
		end
		if k == "unscore" then
			return { kind = k, secret = s, clue = cl }, nil
		end
		local n = tonumber(c.score)
		if not n or n ~= n or n < 0 or n > 99.9 then
			return nil, "A score from 0 to 99.9"
		end
		return { kind = k, secret = s, clue = cl, score = math.floor(n * 10 + 0.5) / 10 }, nil
	end
	return nil, "Unknown change " .. tostring(k)
end

-- Applies a checked change on this server.
function WordRules.apply(c: Change)
	local k = c.kind
	if k == "ban" then
		bans[c.word :: string] = true
	elseif k == "unban" then
		bans[c.word :: string] = nil
	elseif k == "pull" then
		pulled[c.word :: string] = true
	elseif k == "restore" then
		pulled[c.word :: string] = nil
	elseif k == "score" then
		overrides[pairKey(c.secret :: string, c.clue :: string)] = c.score
	elseif k == "unscore" then
		overrides[pairKey(c.secret :: string, c.clue :: string)] = nil
	end
end

-- The saved form, and loading it back (applied over whatever is here).
function WordRules.snapshot(): { bans: { string }, pulled: { string }, overrides: { [string]: number } }
	local b, p, o = {}, {}, {}
	for w in bans do
		table.insert(b, w)
	end
	for w in pulled do
		table.insert(p, w)
	end
	for key, v in overrides do
		o[key] = v
	end
	table.sort(b)
	table.sort(p)
	return { bans = b, pulled = p, overrides = o }
end

function WordRules.load(saved: any)
	if type(saved) ~= "table" then
		return
	end
	for _, w in (if type(saved.bans) == "table" then saved.bans else {}) do
		local s = clean(w)
		if s then
			bans[s] = true
		end
	end
	for _, w in (if type(saved.pulled) == "table" then saved.pulled else {}) do
		local s = clean(w)
		if s then
			pulled[s] = true
		end
	end
	for key, v in (if type(saved.overrides) == "table" then saved.overrides else {}) do
		if type(key) == "string" and type(v) == "number" then
			overrides[key] = v
		end
	end
end

-- The saved form with one change applied (for UpdateAsync).
function WordRules.applyTo(saved: any, c: Change): any
	local s = if type(saved) == "table" then saved else {}
	s.bans = if type(s.bans) == "table" then s.bans else {}
	s.pulled = if type(s.pulled) == "table" then s.pulled else {}
	s.overrides = if type(s.overrides) == "table" then s.overrides else {}
	local function setIn(list: { string }, w: string, on: boolean)
		local at = table.find(list, w)
		if on and not at then
			table.insert(list, w)
		elseif not on and at then
			table.remove(list, at)
		end
	end
	if c.kind == "ban" or c.kind == "unban" then
		setIn(s.bans, c.word :: string, c.kind == "ban")
	elseif c.kind == "pull" or c.kind == "restore" then
		setIn(s.pulled, c.word :: string, c.kind == "pull")
	elseif c.kind == "score" then
		s.overrides[pairKey(c.secret :: string, c.clue :: string)] = c.score
	elseif c.kind == "unscore" then
		s.overrides[pairKey(c.secret :: string, c.clue :: string)] = nil
	end
	return s
end

-- Tests start clean.
function WordRules.reset()
	table.clear(bans)
	table.clear(pulled)
	table.clear(overrides)
end

return WordRules
