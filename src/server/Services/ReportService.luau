--!strict
-- Score reports and the live word rules (build prompt 8.3 and 18).
--
-- After a turn every clue gets a FLAG button. A report names one clue of the
-- turn the player just played (the server looks it up itself: nobody can
-- report a pair they never saw), at most Config.Reports.PerDay a UTC day per
-- player. Reports wait in one queue for every server (a DataStore), merged by
-- pair with a count. The owner reviews them in the admin panel's Reports tab:
--   FINE        the score stands (the report goes);
--   BAN CLUE    the clue word is banned (never accepted again);
--   PULL WORD   the secret word is taken out of envelopes;
--   SET SCORE   an override for that pair.
-- Every change is saved (DataStore), applied on this server at once, sent to
-- every other server (MessagingService) and applied again at start-up.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)
local WordRules = require(script.Parent.Parent.Core.WordRules)
local WordData = require(script.Parent.Parent.Core.WordData)

local ReportService = {}

local STORE = "Hit95_Reports_v1"
local QUEUE_KEY = "queue"
local RULES_KEY = "rules"
local TOPIC = "H95_WordRules"

-- Hooks (TableService sets it): the turn a player just played, as Match
-- keeps it: { secretId, word, clues = { { id, word, score, core } } }.
ReportService.lastTurnOf = function(_player: Player): any?
	return nil
end
-- Tests move the day.
ReportService.DayOffset = 0
ReportService.messaging = nil :: any? -- (tests)

export type Report = {
	id: string,
	secret: string,
	clue: string,
	score: number,
	count: number,
	name: string,
	at: number,
}

local store: DataStore? = nil
local memory: { [string]: any } = {}

local function today(): number
	return os.time() // 86400 + ReportService.DayOffset
end

local function getStore(): DataStore?
	if store then
		return store
	end
	local ok, s = pcall(function()
		return DataStoreService:GetDataStore(STORE)
	end)
	if ok then
		store = s
	end
	return store
end

-- Changes a saved value with fn (in memory when DataStores are off).
local function update(key: string, fn: (any) -> any): any
	local s = getStore()
	if s then
		local result
		local ok = pcall(function()
			s:UpdateAsync(key, function(old)
				result = fn(old)
				return result
			end)
		end)
		if ok then
			return result
		end
	end
	memory[key] = fn(memory[key])
	return memory[key]
end

local function read(key: string): any
	local s = getStore()
	if s then
		local ok, value = pcall(function()
			return s:GetAsync(key)
		end)
		if ok then
			return value
		end
	end
	return memory[key]
end

local function messaging(): any?
	if ReportService.messaging then
		return ReportService.messaging
	end
	local ok, ms = pcall(function()
		return game:GetService("MessagingService")
	end)
	return if ok then ms else nil
end

-- A live rule change: checked, saved, applied here and sent to every server.
function ReportService.change(raw: any): (boolean, string)
	local c, why = WordRules.check(raw)
	if not c then
		return false, why or "Bad change"
	end
	WordRules.apply(c)
	update(RULES_KEY, function(old)
		return WordRules.applyTo(old, c :: any)
	end)
	local ms = messaging()
	if ms then
		pcall(function()
			ms:PublishAsync(TOPIC, c)
		end)
	end
	local k = c.kind
	if k == "ban" then
		return true, "Banned " .. string.upper(c.word :: string) .. " on every server"
	elseif k == "unban" then
		return true, string.upper(c.word :: string) .. " can be used again"
	elseif k == "pull" then
		return true, string.upper(c.word :: string) .. " won't be dealt again"
	elseif k == "restore" then
		return true, string.upper(c.word :: string) .. " can be dealt again"
	elseif k == "score" then
		return true,
			string.format(
				"%s + %s now scores %.1f%%",
				string.upper(c.secret :: string),
				string.upper(c.clue :: string),
				c.score :: number
			)
	end
	return true,
		string.format("%s + %s scores normally again", string.upper(c.secret :: string), string.upper(c.clue :: string))
end

-- A player's FLAG on clue `index` of the turn they just played.
function ReportService.report(player: Player, payload: any): { [string]: any }
	local index = type(payload) == "table" and tonumber(payload.index) or nil
	local turn = ReportService.lastTurnOf(player)
	if not turn or not index then
		return { ok = false, text = "NOTHING TO REPORT RIGHT NOW" }
	end
	local clue = turn.clues[index]
	if not clue or clue.core then
		return { ok = false, text = "NOTHING TO REPORT THERE" }
	end
	local data = DataService.get(player)
	if not data then
		return { ok = false, text = "THAT DIDN'T WORK" }
	end
	local day = today()
	local r = data.reports
	if type(r) ~= "table" or r.day ~= day then
		r = { day = day, count = 0, sent = {} }
		data.reports = r
	end
	local secret = string.lower(turn.word)
	local clueWord = string.lower(clue.word)
	local id = secret .. "|" .. clueWord
	if r.sent and r.sent[id] then
		return { ok = false, text = "YOU ALREADY REPORTED THAT ONE" }
	end
	if r.count >= Config.Reports.PerDay then
		return { ok = false, text = string.format("%d REPORTS A DAY: TRY AGAIN TOMORROW", Config.Reports.PerDay) }
	end
	r.count += 1
	r.sent = r.sent or {}
	r.sent[id] = true
	DataService.markDirty(player)
	local name = player.DisplayName
	local score = clue.score
	task.spawn(function()
		update(QUEUE_KEY, function(old)
			local q = if type(old) == "table" then old else {}
			local e = q[id]
			if e then
				e.count += 1
			else
				local n = 0
				for _ in q do
					n += 1
				end
				if n >= Config.Reports.MaxQueue then
					return q -- (full: the owner reviews first)
				end
				q[id] =
					{ id = id, secret = secret, clue = clueWord, score = score, count = 1, name = name, at = os.time() }
			end
			return q
		end)
	end)
	return { ok = true, text = "THANKS! THE OWNER WILL CHECK THAT SCORE" }
end

-- The queue, most-reported first.
function ReportService.pending(): { Report }
	local q = read(QUEUE_KEY)
	local list = {}
	if type(q) == "table" then
		for _, e in q do
			if type(e) == "table" and type(e.id) == "string" then
				table.insert(list, e)
			end
		end
	end
	table.sort(list, function(a, b)
		if a.count ~= b.count then
			return a.count > b.count
		end
		return a.at < b.at
	end)
	return list
end

-- The owner's answer on one report: "fine", "ban", "pull" or "score".
function ReportService.review(id: string, action: string, score: any?): (boolean, string)
	local found: any = nil
	for _, e in ReportService.pending() do
		if e.id == id then
			found = e
		end
	end
	if not found then
		return false, "That report is gone"
	end
	local ok, msg = true, "Kept the score for " .. string.upper(found.secret) .. " + " .. string.upper(found.clue)
	if action == "ban" then
		ok, msg = ReportService.change({ kind = "ban", word = found.clue })
	elseif action == "pull" then
		ok, msg = ReportService.change({ kind = "pull", word = found.secret })
	elseif action == "score" then
		ok, msg = ReportService.change({ kind = "score", secret = found.secret, clue = found.clue, score = score })
	elseif action ~= "fine" then
		return false, "Unknown answer " .. tostring(action)
	end
	if not ok then
		return false, msg
	end
	update(QUEUE_KEY, function(old)
		local q = if type(old) == "table" then old else {}
		q[id] = nil
		return q
	end)
	return true, msg
end

-- The score the game gives a pair now (for the review list), or nil.
function ReportService.scoreNow(secret: string, clue: string): number?
	local s = WordData.secret(secret)
	local id = WordData.id(clue)
	if not s or not id then
		return nil
	end
	local Engine = require(script.Parent.Parent.Core.Engine) :: any
	return Engine.scoreClue(s, id)
end

-- Tests start clean.
function ReportService.reset()
	table.clear(memory)
end

function ReportService.init(isAdmin: ((Player) -> boolean)?, seated: ((Player) -> boolean)?)
	-- the saved rules, then changes from other servers
	task.spawn(function()
		WordRules.load(read(RULES_KEY))
	end)
	task.spawn(function()
		local ms = messaging()
		if ms then
			pcall(function()
				ms:SubscribeAsync(TOPIC, function(message)
					local c = WordRules.check(message and message.Data)
					if c then
						WordRules.apply(c)
					end
				end)
			end)
		end
	end)
	Net.handle("report.clue", function(player: Player, payload: any)
		return ReportService.report(player, payload)
	end)
	-- The owner's review list. An admin seated at a table sees no words (no
	-- peeking: build prompt 18).
	local function allowed(player: Player): (boolean, string?)
		if not isAdmin or not isAdmin(player) then
			return false, "Admins only"
		end
		if seated and seated(player) then
			return false, "Leave the table first: no peeking at words"
		end
		return true, nil
	end
	Net.handle("report.list", function(player: Player)
		local ok, why = allowed(player)
		if not ok then
			return { ok = false, err = why }
		end
		local list = {}
		for i, e in ReportService.pending() do
			if i > 40 then
				break
			end
			table.insert(list, {
				id = e.id,
				secret = string.upper(e.secret),
				clue = string.upper(e.clue),
				score = e.score,
				now = ReportService.scoreNow(e.secret, e.clue),
				count = e.count,
			})
		end
		return { ok = true, reports = list, rules = WordRules.snapshot() }
	end)
	Net.handle("report.review", function(player: Player, payload: any)
		local ok, why = allowed(player)
		if not ok then
			return { ok = false, err = why }
		end
		if type(payload) ~= "table" or type(payload.id) ~= "string" or type(payload.action) ~= "string" then
			return { ok = false, err = "Bad request" }
		end
		local done, msg = ReportService.review(payload.id, payload.action, payload.score)
		return { ok = done, msg = msg, err = if done then nil else msg }
	end)
	local _ = Players
end

return ReportService
