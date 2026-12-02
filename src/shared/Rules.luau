--!strict
-- The scoring rules (build prompt 7), shared by the server, the client's
-- explanations and the tests.
local Config = require(script.Parent.Config)

local Rules = {}

-- Points for a correct guess in a round (Round 2 doubles; Quick uses Round 1).
function Rules.guessPoints(round: number, quick: boolean): number
	local r = if quick then 1 else round
	return Config.Rules.GuessPoints[r] or Config.Rules.GuessPoints[#Config.Rules.GuessPoints]
end

-- Points the setter scores for defending a stage.
function Rules.defencePoints(round: number, stage: number, quick: boolean): number
	local r = if quick then 1 else round
	local row = Config.Rules.DefencePoints[r] or Config.Rules.DefencePoints[#Config.Rules.DefencePoints]
	return row[stage] or 0
end

-- The most a setter can score defending one word in a round.
function Rules.maxDefence(round: number, quick: boolean): number
	local total = 0
	for stage = 1, Config.Rules.Stages do
		total += Rules.defencePoints(round, stage, quick)
	end
	return total
end

function Rules.rounds(quick: boolean): number
	return if quick then Config.Rules.RoundsQuick else Config.Rules.RoundsFull
end

function Rules.tokens(quick: boolean): number
	return Rules.rounds(quick) * Config.Rules.TokensPerRound
end

-- Reveal length: 3 s plus 1 s per answer, at most 10 s.
function Rules.revealTime(answers: number): number
	local t = Config.Timers
	return math.min(t.RevealMax, t.RevealBase + t.RevealPerAnswer * answers)
end

-- Placements with ties sharing (1, 1, 3...). scores: { {id, points} }.
function Rules.placements(scores: { { id: any, points: number } }): { [any]: number }
	local sorted = table.clone(scores)
	table.sort(sorted, function(a, b)
		return a.points > b.points
	end)
	local out = {}
	local lastPoints, lastPlace = nil, 0
	for i, s in sorted do
		if s.points ~= lastPoints then
			lastPlace = i
			lastPoints = s.points
		end
		out[s.id] = lastPlace
	end
	return out
end

return Rules
