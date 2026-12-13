--!strict
-- The word list's filter pre-check (the owner's text-rules decision, option
-- A "hardened": the whole displayable list pre-checked with Roblox's filter).
-- Roblox's filter only works on a live server, so this is an owner tool: the
-- admin command `filteraudit` (Words tab) starts it, stops it or shows where
-- it is. While it runs it feeds the game's own words, most common first,
-- through TextService in packed batches (under 190 characters, one call a
-- second), under the user id of the admin who started it. Any word the filter
-- hides in a batch is checked again on its own; if the filter hides it alone
-- too, it's banned live on every server (ReportService.change, the same path
-- as a BAN from the admin panel) and listed. Progress is saved in a
-- DataStore, so it picks up where it stopped (it stops when that admin
-- leaves). Studio doesn't filter text, so it refuses to run there.
local ReportService = require(script.Parent.ReportService)
local WordData = require(script.Parent.Parent.Core.WordData)

local FilterAudit = {}

FilterAudit.Gap = 1.0 -- seconds between filter calls
FilterAudit.MaxChars = 190 -- one call's text
FilterAudit.SaveEvery = 30 -- batches between saves
FilterAudit.StoreName = "Hit95_FilterAudit_v1"
FilterAudit.Key = "progress"
FilterAudit.lastError = nil :: string?

-- Swappable in tests: filter(text, userId) -> the text as others would see it.
FilterAudit.filter = function(text: string, userId: number): string
	local TextService = game:GetService("TextService")
	local result = TextService:FilterStringAsync(text, userId, Enum.TextFilterContext.PublicChat)
	return result:GetNonChatStringForBroadcastAsync()
end
FilterAudit.isStudio = function(): boolean
	local ok, s = pcall(function()
		return game:GetService("RunService"):IsStudio()
	end)
	return ok and s == true
end
FilterAudit.spawn = function(f: () -> ())
	task.spawn(f)
end
FilterAudit.wait = function(s: number)
	task.wait(s)
end
FilterAudit.store = nil :: any -- tests set a mock DataStore

type Progress = { nextId: number, checked: number, flagged: { string }, done: boolean }

local progress: Progress = { nextId = 0, checked = 0, flagged = {}, done = false } -- (word ids start at 0)
local loaded = false
local runner: Player? = nil
local running = false

local function store(): any?
	if FilterAudit.store then
		return FilterAudit.store
	end
	local ok, ds = pcall(function()
		return game:GetService("DataStoreService"):GetDataStore(FilterAudit.StoreName)
	end)
	return if ok then ds else nil
end

local function load()
	if loaded then
		return
	end
	loaded = true
	local ds = store()
	if not ds then
		return
	end
	local ok, data = pcall(function()
		return ds:GetAsync(FilterAudit.Key)
	end)
	if ok and type(data) == "table" and type(data.nextId) == "number" then
		progress = {
			nextId = data.nextId,
			checked = tonumber(data.checked) or 0,
			flagged = if type(data.flagged) == "table" then data.flagged else {},
			done = data.done == true,
		}
	end
end

local function save()
	local ds = store()
	if not ds then
		return
	end
	local copy = table.clone(progress)
	pcall(function()
		ds:SetAsync(FilterAudit.Key, copy)
	end)
end

-- True when the filter hid any part of `word` in `shown`.
local function hidden(word: string, shown: string?): boolean
	return shown == nil or string.lower(shown) ~= word
end

-- Filters one text; nil if the call failed (it's tried again later).
local function run(text: string, userId: number): string?
	local ok, out = pcall(FilterAudit.filter, text, userId)
	if not ok then
		FilterAudit.lastError = tostring(out)
		return nil
	end
	return out
end

-- One word alone: bans it if the filter hides it. Returns false if the call failed.
local function checkAlone(word: string, userId: number): boolean
	FilterAudit.wait(FilterAudit.Gap)
	local out = run(word, userId)
	if out == nil then
		return false
	end
	if hidden(word, out) then
		table.insert(progress.flagged, word)
		ReportService.change({ kind = "ban", word = word })
	end
	return true
end

-- The next batch from progress.nextId: words packed under MaxChars.
local function nextBatch(): ({ string }, number)
	local words, len = {}, 0
	local id = progress.nextId
	local last = WordData.count() - 1
	while id <= last do
		local w = WordData.word(id)
		if len + #w + 1 > FilterAudit.MaxChars and #words > 0 then
			break
		end
		table.insert(words, w)
		len += #w + 1
		id += 1
	end
	return words, id
end

-- One step: a batch through the filter, words it hid checked alone. Returns
-- false when the list is finished or a call failed (try again later).
function FilterAudit.step(userId: number): boolean
	load()
	if progress.done then
		return false
	end
	local words, after = nextBatch()
	if #words == 0 then
		progress.done = true
		save()
		return false
	end
	local out = run(table.concat(words, " "), userId)
	if out == nil then
		return false
	end
	local parts = string.split(out, " ")
	for i, w in words do
		-- the filter keeps the spaces, so parts line up; if not, check each alone
		if #parts ~= #words or hidden(w, parts[i]) then
			if not checkAlone(w, userId) then
				return false
			end
		end
	end
	progress.checked += #words
	progress.nextId = after
	if after > WordData.count() - 1 then
		progress.done = true
	end
	return true
end

function FilterAudit.status(): string
	load()
	local total = WordData.count()
	local pct = math.floor(math.min(progress.checked, total) / total * 1000) / 10
	local state = if progress.done then "DONE" elseif running then "RUNNING" else "STOPPED"
	local flagged = #progress.flagged
	local list = if flagged > 0
		then " (" .. string.upper(table.concat(progress.flagged, ", ", math.max(1, flagged - 9))) .. ")"
		else ""
	return string.format(
		"Filter check %s: %d of %d words (%.1f%%), %d banned%s",
		state,
		progress.checked,
		total,
		pct,
		flagged,
		list
	)
end

-- start / stop / status for the admin command.
function FilterAudit.command(admin: Player, arg: string?): (string, boolean)
	local a = string.lower(arg or "")
	if a == "" or a == "status" then
		return FilterAudit.status(), true
	elseif a == "stop" then
		running = false
		save()
		return "Stopping. " .. FilterAudit.status(), true
	elseif a == "start" then
		if FilterAudit.isStudio() then
			return "Run this on a live server: Studio doesn't filter text", false
		end
		load()
		if progress.done then
			return FilterAudit.status(), true
		end
		if running then
			return "Already running. " .. FilterAudit.status(), true
		end
		running = true
		runner = admin
		local userId = admin.UserId
		FilterAudit.spawn(function()
			local sinceSave = 0
			while running and runner == admin and admin.Parent ~= nil do
				local ok = FilterAudit.step(userId)
				if progress.done then
					break
				end
				sinceSave += 1
				if sinceSave >= FilterAudit.SaveEvery then
					sinceSave = 0
					save()
				end
				FilterAudit.wait(if ok then FilterAudit.Gap else FilterAudit.Gap * 10)
			end
			running = false
			save()
		end)
		return "Started: about 2.5 hours for the whole list; it saves as it goes. Stay in this server.", true
	end
	return "Use: filteraudit start | stop | status", false
end

function FilterAudit.reset()
	progress = { nextId = 0, checked = 0, flagged = {}, done = false }
	loaded = false
	running = false
	runner = nil
	FilterAudit.lastError = nil
end

return FilterAudit
