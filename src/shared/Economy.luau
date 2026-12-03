--!strict
-- What a finished game pays each player, in coins, with the reason for each
-- part (build prompt 15). One source of truth: the server pays it, the
-- results screen shows the same lines, tools/economy_sim checks the targets.
local Config = require(script.Parent:WaitForChild("Config") :: any)

local Economy = {}

export type Line = { label: string, coins: number }

-- row: a results row (Match:showResults); game: { seconds, quick, players }.
-- Returns the total and its lines; nothing (with the reason) if the game was
-- too short or the player was away for most of it.
function Economy.payout(row: any, game: any): (number, { Line }, string?)
	local E = Config.Economy
	if (game.seconds or 0) < E.MinGameSeconds then
		return 0, {}, "GAMES UNDER 5 MINUTES DON'T PAY COINS"
	end
	if row.connected == false then
		return 0, {}, "LEFT BEFORE THE END"
	end
	local chances = row.chances or 0
	if chances > 0 and (row.acted or 0) / chances < E.MinActedShare then
		return 0, {}, "AWAY FOR MOST OF THE GAME"
	end
	local lines: { Line } = {}
	local function add(label: string, n: number, each: number)
		if n > 0 and each > 0 then
			table.insert(lines, { label = label, coins = n * each })
		end
	end
	add("FINISHED THE GAME", 1, E.Finish)
	add(
		string.format("%d CORRECT GUESS%s", row.correct or 0, if (row.correct or 0) == 1 then "" else "ES"),
		row.correct or 0,
		E.Correct
	)
	add(
		string.format("%d STAGE%s DEFENDED", row.defended or 0, if (row.defended or 0) == 1 then "" else "S"),
		row.defended or 0,
		E.Defended
	)
	add(
		string.format("%d CLUE%s AT 95%%", row.hits95 or 0, if (row.hits95 or 0) == 1 then "" else "S"),
		row.hits95 or 0,
		E.Hit95
	)
	add("95% WITH THE FIRST CLUE", row.firstClue95 or 0, E.FirstClue95)
	add("UNUSED EXTRA GUESSES", row.tokensLeft or 0, E.TokenLeft)
	local placeCoins = E.Place[row.place or 99] or 0
	if placeCoins > 0 then
		table.insert(lines, { label = Economy.placeName(row.place) .. " PLACE", coins = placeCoins })
	end
	local total = 0
	for _, l in lines do
		total += l.coins
	end
	return total, lines, nil
end

function Economy.placeName(place: number): string
	return ({ "1ST", "2ND", "3RD" })[place] or (tostring(place) .. "TH")
end

return Economy
