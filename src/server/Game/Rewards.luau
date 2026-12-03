--!strict
-- Pays each person at a table when the results show (build prompt 15):
-- coins from shared/Economy, saved stats, and a "rewards" push with the lines
-- the results screen counts up. Bots and watchers get nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Economy") :: any)
local Net = require(Shared:WaitForChild("Net") :: any)
local Services = script.Parent.Parent:WaitForChild("Services")
local DataService = require(Services:WaitForChild("DataService") :: any)
local Progress = require(Services:WaitForChild("Progress") :: any)
local WordBook = require(Services:WaitForChild("WordBook") :: any)
local Leaderboards = require(Services:WaitForChild("Leaderboards") :: any)

local Rewards = {}

-- results: Match.results; playerOf: key -> Player (nil for bots); foundOf:
-- key -> the envelope words that player guessed right (Word Book stamps).
function Rewards.award(
	results: any,
	playerOf: (number) -> Player?,
	foundOf: ((number) -> { any }?)?
): { [number]: number }
	local paid = {}
	for _, row in results.rows do
		local player = if row.isBot then nil else playerOf(row.key)
		if player then
			local total, lines, why = Economy.payout(row, results)
			local data = DataService.get(player)
			if data and why == nil then
				data.coins += total
				local st = data.stats
				st.games += 1
				if row.place == 1 then
					st.wins += 1
					Leaderboards.recordWins(player, st.wins)
				end
				st.correct += row.correct or 0
				st.defences += row.defended or 0
				st.hits95 += row.hits95 or 0
				st.firstClue95 += row.firstClue95 or 0
				DataService.markDirty(player)
			end
			-- Quests and stamps count only games that pay (no farming with short
			-- or idle games).
			local done, titles = {}, {}
			if data and why == nil then
				done = Progress.addGame(player, row)
				local stampCoins, stampLines, bookTitles = WordBook.stampAll(player, foundOf and foundOf(row.key))
				total += stampCoins
				for _, l in stampLines do
					table.insert(lines, l)
				end
				titles = bookTitles
			end
			if data then
				for _, name in WordBook.checkTitles(player) do
					table.insert(titles, name)
				end
			end
			paid[row.key] = total
			Net.push(player, "rewards", {
				coins = total,
				lines = lines,
				why = why,
				balance = data and data.coins,
				questsDone = done,
				titles = titles,
			})
		end
	end
	return paid
end

return Rewards
