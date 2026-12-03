--!strict
-- Pays each person at a table when the results show (build prompt 15):
-- coins from shared/Economy, saved stats, and a "rewards" push with the lines
-- the results screen counts up. Bots and watchers get nothing.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Economy = require(Shared:WaitForChild("Economy") :: any)
local Net = require(Shared:WaitForChild("Net") :: any)
local DataService = require(script.Parent.Parent:WaitForChild("Services"):WaitForChild("DataService") :: any)

local Rewards = {}

-- results: Match.results; playerOf: key -> Player (nil for bots).
function Rewards.award(results: any, playerOf: (number) -> Player?): { [number]: number }
	local paid = {}
	for _, row in results.rows do
		local player = if row.isBot then nil else playerOf(row.key)
		if player then
			local total, lines, why = Economy.payout(row, results)
			local data = DataService.get(player)
			if data then
				data.coins += total
				local st = data.stats
				st.games += 1
				if row.place == 1 then
					st.wins += 1
				end
				st.correct += row.correct or 0
				st.defences += row.defended or 0
				st.hits95 += row.hits95 or 0
				st.firstClue95 += row.firstClue95 or 0
				DataService.markDirty(player)
			end
			paid[row.key] = total
			Net.push(player, "rewards", { coins = total, lines = lines, why = why, balance = data and data.coins })
		end
	end
	return paid
end

return Rewards
