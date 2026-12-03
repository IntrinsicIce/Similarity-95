--!strict
-- Daily and weekly quests and the gifts (build prompt 15). The server counts
-- and pays (server/Services/Progress); the client lists them. Quests count
-- only games that pay coins (5 minutes or more, took part), so they can't be
-- farmed with short or idle games.
local Config = require(script.Parent:WaitForChild("Config") :: any)
local Util = require(script.Parent:WaitForChild("Util") :: any)

local Quests = {}

export type Reward = { coins: number?, gems: number? }
export type Quest = { id: string, text: string, stat: string, goal: number, reward: Reward }

-- Stats a finished game reports (Progress.fromRow):
--   games, wins, podium (top 3), correct, stage1 (guessed in stage 1),
--   defended, fullDefence (a turn nobody cracked), hits95, quick95 (95% in
--   3 clues or fewer), firstClue95, tokensKept.
Quests.Daily = {
	{ id = "play2", text = "Finish 2 games", stat = "games", goal = 2, reward = { coins = 60 } },
	{ id = "correct4", text = "Guess 4 words right", stat = "correct", goal = 4, reward = { coins = 70 } },
	{ id = "hit3", text = "Hit 95% with 3 of your clues", stat = "hits95", goal = 3, reward = { coins = 60 } },
	{ id = "quick1", text = "Hit 95% in 3 clues or fewer", stat = "quick95", goal = 1, reward = { coins = 70 } },
	{ id = "stage1", text = "Guess a word in Stage 1", stat = "stage1", goal = 1, reward = { coins = 70 } },
	{ id = "defend2", text = "Defend 2 stages", stat = "defended", goal = 2, reward = { coins = 60 } },
	{ id = "podium1", text = "Finish in the top 3", stat = "podium", goal = 1, reward = { coins = 60 } },
	{ id = "win1", text = "Win a game", stat = "wins", goal = 1, reward = { coins = 90 } },
	{
		id = "keep1",
		text = "End a game with an Extra Guess unused",
		stat = "tokensKept",
		goal = 1,
		reward = { coins = 50 },
	},
} :: { Quest }

Quests.Weekly = {
	{ id = "w_play10", text = "Finish 10 games", stat = "games", goal = 10, reward = { coins = 400, gems = 5 } },
	{
		id = "w_correct25",
		text = "Guess 25 words right",
		stat = "correct",
		goal = 25,
		reward = { coins = 450, gems = 5 },
	},
	{ id = "w_hit20", text = "Hit 95% with 20 clues", stat = "hits95", goal = 20, reward = { coins = 400, gems = 5 } },
	{
		id = "w_first3",
		text = "Hit 95% with your first clue 3 times",
		stat = "firstClue95",
		goal = 3,
		reward = { coins = 450, gems = 5 },
	},
	{
		id = "w_vault2",
		text = "Defend all 3 stages of a turn twice",
		stat = "fullDefence",
		goal = 2,
		reward = { coins = 450, gems = 5 },
	},
	{ id = "w_win4", text = "Win 4 games", stat = "wins", goal = 4, reward = { coins = 500, gems = 5 } },
} :: { Quest }

Quests.ById = {} :: { [string]: Quest }
for _, q in Quests.Daily do
	Quests.ById[q.id] = q
end
for _, q in Quests.Weekly do
	Quests.ById[q.id] = q
end

-- Every stat a quest can track (tests check each one is counted).
Quests.Stats = {
	"games",
	"wins",
	"podium",
	"correct",
	"stage1",
	"defended",
	"fullDefence",
	"hits95",
	"quick95",
	"firstClue95",
	"tokensKept",
}

-- The three daily quests for a UTC day (all different, the same for everyone).
function Quests.dailyFor(day: number): { string }
	local rand = Util.seededRandom(day * 31 + 5)
	local ids = {}
	for _, q in Quests.Daily do
		table.insert(ids, q.id)
	end
	Util.shuffle(ids, rand)
	return { ids[1], ids[2], ids[3] }
end

function Quests.weeklyFor(week: number): string
	local rand = Util.seededRandom(week * 97 + 11)
	return Quests.Weekly[math.floor(rand() * #Quests.Weekly) + 1].id
end

-- "60 coins", "400 coins + 5 gems"
function Quests.describe(r: Reward): string
	local parts = {}
	if r.coins and r.coins > 0 then
		table.insert(parts, r.coins .. " coins")
	end
	if r.gems and r.gems > 0 then
		table.insert(parts, r.gems .. " gems")
	end
	return table.concat(parts, " + ")
end

---------------------------------------------------------------- gifts
-- The welcome gift is enough for a first Aura Crate with the first game's
-- coins; the daily gift grows with the streak (Config.Economy).
Quests.Gifts = {
	welcome = { coins = Config.Economy.Welcome },
	daily = {} :: { Reward },
}
for i, coins in Config.Economy.Daily do
	Quests.Gifts.daily[i] = { coins = coins, gems = if i == #Config.Economy.Daily then 5 else nil }
end

-- Which day of the streak today's gift is (1..7), or nil if today's gift is
-- already opened. A missed day starts the streak again; after day 7 it
-- carries on at day 1.
function Quests.giftStep(gifts: { day: number, streak: number }, today: number): number?
	if gifts.day == today then
		return nil
	end
	local streak = if gifts.day == today - 1 then gifts.streak + 1 else 1
	return (streak - 1) % #Quests.Gifts.daily + 1
end

return Quests
