--!strict
-- Gifts and quests (shared/Quests holds the lists). Rewards counts quest
-- progress when a game pays (Progress.addGame); players open gifts and claim
-- finished quests here. Everything lives in the save (data.gifts,
-- data.quests, data.weekly) and is saved at once after a claim, so a rejoin
-- or another server never pays twice (adapted from Delivery Chaos).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net") :: any)
local Quests = require(Shared:WaitForChild("Quests") :: any)
local Util = require(Shared:WaitForChild("Util") :: any)

local DataService = require(script.Parent:WaitForChild("DataService") :: any)

local Progress = {}

Progress.DayOffset = 0 -- tests move the calendar

function Progress.today(): number
	return Util.dayNumber() + Progress.DayOffset
end

function Progress.week(): number
	return math.floor((Progress.today() + 3) / 7)
end

-- Brings a save's quests up to today and this week.
function Progress.refresh(data: any): any
	data.quests = data.quests or { day = -1, list = {} }
	data.weekly = data.weekly or { week = -1, id = "", progress = 0, claimed = false }
	data.gifts = data.gifts or { welcome = false, day = -1, streak = 0 }
	local day = Progress.today()
	if data.quests.day ~= day then
		data.quests.day = day
		data.quests.list = {}
		for _, id in Quests.dailyFor(day) do
			table.insert(data.quests.list, { id = id, progress = 0, claimed = false })
		end
	end
	local week = Progress.week()
	if data.weekly.week ~= week then
		data.weekly = { week = week, id = Quests.weeklyFor(week), progress = 0, claimed = false }
	end
	return data
end

-- The quest stats one results row adds (shared/Quests lists them).
function Progress.fromRow(row: any): { [string]: number }
	return {
		games = 1,
		wins = if row.place == 1 then 1 else 0,
		podium = if (row.place or 99) <= 3 then 1 else 0,
		correct = row.correct or 0,
		stage1 = row.stage1 or 0,
		defended = row.defended or 0,
		fullDefence = row.fullDefence or 0,
		hits95 = row.hits95 or 0,
		quick95 = row.quick95 or 0,
		firstClue95 = row.firstClue95 or 0,
		tokensKept = if (row.tokensLeft or 0) > 0 then 1 else 0,
	}
end

-- Counts `n` toward every current quest tracking `stat`. Returns the text of
-- quests it just finished.
function Progress.bump(player: Player, stat: string, n: number?): { string }
	local done = {}
	local data = DataService.get(player)
	local amount = n or 1
	if not data or amount <= 0 then
		return done
	end
	Progress.refresh(data)
	local changed = false
	local function count(q: any, def: any)
		if def and def.stat == stat and not q.claimed and q.progress < def.goal then
			q.progress = math.min(def.goal, q.progress + amount)
			changed = true
			if q.progress >= def.goal then
				table.insert(done, def.text)
			end
		end
	end
	for _, q in data.quests.list do
		count(q, Quests.ById[q.id])
	end
	count(data.weekly, Quests.ById[data.weekly.id])
	if changed then
		DataService.markDirty(player)
	end
	return done
end

-- A finished, paying game: every stat at once. Returns quests finished.
function Progress.addGame(player: Player, row: any): { string }
	local done = {}
	for stat, n in Progress.fromRow(row) do
		for _, text in Progress.bump(player, stat, n) do
			table.insert(done, text)
		end
	end
	return done
end

-- The daily gift's multiplier (Monetization sets it: VIP owners get more).
Progress.giftBonus = function(_player: Player): number
	return 1
end

local function pay(data: any, reward: any)
	data.coins += reward.coins or 0
	data.gems += reward.gems or 0
end

local function save(player: Player)
	DataService.markDirty(player)
	task.spawn(DataService.saveNow, player) -- (saved now: never twice across servers)
end

-- Pays a finished quest: `which` is 1-3 (today's) or "weekly".
function Progress.claimQuest(player: Player, which: any): { [string]: any }
	local data = DataService.get(player)
	if not data then
		return { ok = false, err = "Still loading..." }
	end
	Progress.refresh(data)
	local q = if which == "weekly" then data.weekly elseif type(which) == "number" then data.quests.list[which] else nil
	local def = q and Quests.ById[q.id]
	if not q or not def then
		return { ok = false, err = "There's no such quest." }
	elseif q.claimed then
		return { ok = false, err = "You already claimed that one." }
	elseif q.progress < def.goal then
		return { ok = false, err = string.format("Not done yet (%d/%d).", q.progress, def.goal) }
	end
	q.claimed = true
	pay(data, def.reward)
	save(player)
	return { ok = true, reward = def.reward, text = Quests.describe(def.reward) }
end

-- Opens a gift: "welcome" (once ever) or "daily" (once a UTC day, streak).
function Progress.claimGift(player: Player, which: any): { [string]: any }
	local data = DataService.get(player)
	if not data then
		return { ok = false, err = "Still loading..." }
	end
	Progress.refresh(data)
	local g = data.gifts
	local reward
	if which == "welcome" then
		if g.welcome then
			return { ok = false, err = "You already opened your welcome gift." }
		end
		g.welcome = true
		reward = Quests.Gifts.welcome
	elseif which == "daily" then
		local today = Progress.today()
		local step = Quests.giftStep(g, today)
		if not step then
			return { ok = false, err = "You already opened today's gift. Come back tomorrow!" }
		end
		g.streak = if g.day == today - 1 then g.streak + 1 else 1
		g.day = today
		reward = Quests.Gifts.daily[step]
		-- VIP: the daily gift's coins x Products.VipGiftBonus
		local bonus = Progress.giftBonus(player)
		if bonus ~= 1 and reward.coins then
			reward = table.clone(reward)
			reward.coins = math.floor(reward.coins * bonus)
			reward.vip = true
		end
	else
		return { ok = false, err = "Unknown gift." }
	end
	pay(data, reward)
	save(player)
	return { ok = true, reward = reward, text = Quests.describe(reward), streak = g.streak }
end

-- Something to claim (a gift or a finished quest)? For the "!" badge.
function Progress.waiting(data: any): boolean
	Progress.refresh(data)
	if not data.gifts.welcome or Quests.giftStep(data.gifts, Progress.today()) then
		return true
	end
	for _, q in data.quests.list do
		local def = Quests.ById[q.id]
		if def and not q.claimed and q.progress >= def.goal then
			return true
		end
	end
	local wdef = Quests.ById[data.weekly.id]
	return wdef ~= nil and not data.weekly.claimed and data.weekly.progress >= wdef.goal
end

function Progress.init()
	Net.handle("quest.claim", function(player, payload)
		return Progress.claimQuest(player, if type(payload) == "table" then payload.which else nil)
	end)
	Net.handle("gift.claim", function(player, payload)
		return Progress.claimGift(player, if type(payload) == "table" then payload.which else nil)
	end)
	-- (the client's view: today's quests and gifts brought up to date)
	DataService.addViewExtra(function(player, view)
		local data = DataService.get(player)
		if data then
			Progress.refresh(data)
			view.quests = data.quests
			view.weekly = data.weekly
			view.giftStep = Quests.giftStep(data.gifts, Progress.today())
			view.progressDay = Progress.today()
			view.claimWaiting = Progress.waiting(data)
		end
	end)
end

return Progress
