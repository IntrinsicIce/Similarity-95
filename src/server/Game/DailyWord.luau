--!strict
-- Daily Word (build prompt 11.2): one secret word a day for everyone (UTC),
-- from the schedule in the word data (a shuffle of the envelope words, no
-- repeats within a year), kept out of envelopes on its day. Type guesses;
-- each shows its score on the Core's scale. Find it in as few guesses as you
-- can: 95%+ stamps TOP 15!; after 25 guesses a HINT shows a word scoring
-- about 90%, once per 10 guesses. Progress is saved (a rejoin carries on),
-- with a streak, a once-a-day coin reward and today's board (fewest guesses,
-- ties by time) on Leaderboards. Nothing typed here is shown to anyone else,
-- and the word stays on the server until it's found.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: any)
local Net = require(Shared:WaitForChild("Net") :: any)
local Util = require(Shared:WaitForChild("Util") :: any)

local Core = script.Parent.Parent:WaitForChild("Core")
local Engine = require(Core:WaitForChild("Engine") :: any)
local WordData = require(Core:WaitForChild("WordData") :: any)
local Spelling = require(Core:WaitForChild("Spelling") :: any)
local Services = script.Parent.Parent:WaitForChild("Services")
local DataService = require(Services:WaitForChild("DataService") :: any)
local Leaderboards = require(Services:WaitForChild("Leaderboards") :: any)

local DailyWord = {}
DailyWord.DayOffset = 0 -- (tests move the clock)
DailyWord.clock = os.clock
DailyWord.now = os.time
DailyWord.lastAt = {} :: { [Player]: number }
-- the hint pool for a day: word ids scoring about 90% (worked out in the
-- background once per server per day)
DailyWord.pools = {} :: { [number]: { { id: number, score: number } } }
DailyWord.wait = task.wait -- (tests: no waiting)

local C = Config.DailyWord

-- Days since 1970-01-01 for a civil date (UTC), without os.time(table),
-- whose time zone differs between hosts.
local function daysFromCivil(y: number, m: number, d: number): number
	y = if m <= 2 then y - 1 else y
	local era = math.floor(y / 400)
	local yoe = y - era * 400
	local mp = (m + 9) % 12
	local doy = math.floor((153 * mp + 2) / 5) + d - 1
	local doe = yoe * 365 + math.floor(yoe / 4) - math.floor(yoe / 100) + doy
	return era * 146097 + doe - 719468
end
DailyWord.EpochDay = daysFromCivil(Config.DailyEpoch.year, Config.DailyEpoch.month, Config.DailyEpoch.day)

function DailyWord.today(): number
	return Util.dayNumber(DailyWord.now()) + DailyWord.DayOffset
end

-- The secret word id for a UTC day.
function DailyWord.idFor(day: number): number
	local schedule = WordData.daily()
	return schedule[(day - DailyWord.EpochDay) % #schedule + 1]
end

function DailyWord.secretFor(day: number): any
	return WordData.secretById(DailyWord.idFor(day))
end

-- Today's word, for TableService to keep it out of envelopes.
function DailyWord.todayId(): number
	return DailyWord.idFor(DailyWord.today())
end

-- The player's Daily Word record, reset when the day changes.
local function stateOf(data: any, day: number): any
	local s = data.dailyWord
	if type(s) ~= "table" then
		s = { streak = 0, lastFound = -10, best = 0, played = 0 }
		data.dailyWord = s
	end
	if s.day ~= day then
		s.day = day
		s.guesses = {} -- { w = word, s = score, hint = true? }
		s.count = 0
		s.found = false
		s.hints = 0
		s.startedAt = nil
		s.seconds = nil
		s.paid = false
	end
	return s
end

-- Word ids scoring about 90% for a day's word (most frequent words).
function DailyWord.pool(day: number): { { id: number, score: number } }
	local cached = DailyWord.pools[day]
	if cached then
		return cached
	end
	local secret = DailyWord.secretFor(day)
	local list = {}
	DailyWord.pools[day] = list
	local fam = WordData.family(secret.id)
	local n = math.min(WordData.everyday() - 1, C.HintScan)
	for id = 1, n do
		if id % 2000 == 0 then
			DailyWord.wait()
		end
		if id ~= secret.id and not secret.banned[id] and not secret.accepted[id] and WordData.family(id) ~= fam then
			local shown = Engine.scoreClue(secret, id)
			if shown >= C.HintLow and shown <= C.HintHigh then
				table.insert(list, { id = id, score = shown })
			end
		end
	end
	table.sort(list, function(a, b)
		return math.abs(a.score - C.HintAim) < math.abs(b.score - C.HintAim)
	end)
	return list
end

local function hintReady(s: any): boolean
	return not s.found and s.count >= C.HintAfter + s.hints * C.HintEvery
end

-- What the client sees (its own guesses only; the word only once found).
function DailyWord.view(player: Player): { [string]: any }
	local data = DataService.get(player)
	if not data then
		return { ok = false, text = "STILL LOADING" }
	end
	local day = DailyWord.today()
	local s = stateOf(data, day)
	local nextHint = C.HintAfter + s.hints * C.HintEvery
	return {
		ok = true,
		day = day,
		guesses = s.guesses,
		count = s.count,
		found = s.found,
		word = if s.found then string.upper(WordData.word(DailyWord.idFor(day))) else nil,
		seconds = s.seconds,
		streak = s.streak,
		hintReady = hintReady(s),
		hintIn = math.max(0, nextHint - s.count),
		reward = C.Coins,
		finds = Leaderboards.dailyFinds,
		resetIn = Util.secondsUntilReset(DailyWord.now()),
	}
end

function DailyWord.guess(player: Player, payload: any): { [string]: any }
	local data = DataService.get(player)
	if not data then
		return { ok = false, text = "STILL LOADING" }
	end
	local day = DailyWord.today()
	local s = stateOf(data, day)
	if s.found then
		return { ok = false, code = "found", text = "YOU FOUND TODAY'S WORD: COME BACK TOMORROW!" }
	end
	if s.count >= C.MaxGuesses then
		return { ok = false, code = "max", text = "THAT'S ENOUGH GUESSES FOR TODAY" }
	end
	local now = DailyWord.clock()
	if now - (DailyWord.lastAt[player] or -1e9) < Config.Typing.MinEntryGap then
		return { ok = false, code = "slow_down", text = Engine.Messages.slow_down }
	end
	DailyWord.lastAt[player] = now
	local text = type(payload) == "table" and payload.text or nil
	if type(text) ~= "string" or #text > 64 then
		return { ok = false, code = "letters_only", text = Engine.Messages.letters_only }
	end
	local word, why = Engine.tidy(text)
	if not word then
		return { ok = false, code = why, text = Engine.Messages[why] }
	end
	local secret = DailyWord.secretFor(day)
	local id, lookupWhy = Engine.lookup(word)
	if not id then
		if lookupWhy == "not_a_word" then
			local choices = Spelling.suggest(word, function(cid)
				return false
			end)
			if #choices > 0 then
				local out = {}
				for _, c in choices do
					table.insert(out, string.upper(c.word))
				end
				return { ok = false, code = "suggest", choices = out }
			end
		end
		return { ok = false, code = lookupWhy, text = Engine.Messages[lookupWhy] }
	end
	local upper = string.upper(WordData.word(id))
	for _, g in s.guesses do
		if g.w == upper then
			return { ok = false, code = "already_guessed", text = Engine.Messages.already_guessed }
		end
	end
	s.startedAt = s.startedAt or DailyWord.now()
	s.count += 1
	local correct = Engine.isCorrect(secret, id)
	local shown = if correct then 100 else Engine.scoreClue(secret, id)
	table.insert(s.guesses, { w = upper, s = shown })
	local result = {
		ok = true,
		word = upper,
		score = shown,
		count = s.count,
		top15 = not correct and Engine.passes(shown),
		found = correct,
		hintReady = false,
	}
	if correct then
		s.found = true
		s.seconds = math.max(0, DailyWord.now() - s.startedAt)
		s.streak = if s.lastFound == day - 1 then s.streak + 1 else 1
		s.lastFound = day
		s.played += 1
		s.best = if s.best == 0 then s.count else math.min(s.best, s.count)
		if not s.paid then
			s.paid = true
			data.coins += C.Coins
			result.coins = C.Coins
		end
		result.streak = s.streak
		result.seconds = s.seconds
		result.word = string.upper(secret.word)
		Leaderboards.recordDaily(player, day, s.count, s.seconds)
		DataService.markDirty(player)
		task.spawn(DataService.saveNow, player)
	else
		DataService.markDirty(player)
	end
	result.hintReady = hintReady(s)
	return result
end

function DailyWord.hint(player: Player): { [string]: any }
	local data = DataService.get(player)
	if not data then
		return { ok = false, text = "STILL LOADING" }
	end
	local day = DailyWord.today()
	local s = stateOf(data, day)
	if not hintReady(s) then
		return {
			ok = false,
			text = string.format("A HINT OPENS AFTER %d GUESSES", C.HintAfter + s.hints * C.HintEvery),
		}
	end
	local tried = {}
	for _, g in s.guesses do
		tried[g.w] = true
	end
	for _, c in DailyWord.pool(day) do
		local w = string.upper(WordData.word(c.id))
		if not tried[w] then
			s.hints += 1
			table.insert(s.guesses, { w = w, s = c.score, hint = true })
			DataService.markDirty(player)
			return { ok = true, word = w, score = c.score, hintReady = hintReady(s) }
		end
	end
	return { ok = false, text = "NO HINT LEFT: KEEP GUESSING!" }
end

function DailyWord.init()
	Leaderboards.day = DailyWord.today
	Net.handle("daily.get", DailyWord.view)
	Net.handle("daily.guess", DailyWord.guess)
	Net.handle("daily.hint", DailyWord.hint)
	Players.PlayerRemoving:Connect(function(player)
		DailyWord.lastAt[player] = nil
	end)
	-- work out today's hint pool in the background
	task.spawn(function()
		pcall(DailyWord.pool, DailyWord.today())
	end)
end

return DailyWord
