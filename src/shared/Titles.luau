--!strict
-- Titles (build prompt 15): earned from mastery or by finishing a Word Book
-- category, worn one at a time on your nameplate and lectern. Presets only:
-- no player-written text anywhere (build prompt 8.2).
local Titles = {}

export type Title = {
	id: string,
	name: string,
	how: string, -- how to earn it, in plain words
	stat: string?, -- mastery: a save stat (data.stats) ...
	goal: number?, -- ... reaching this
	category: string?, -- Word Book: finishing this category
}

Titles.Mastery = {
	{ id = "regular", name = "REGULAR", how = "Finish 30 games", stat = "games", goal = 30 },
	{ id = "mind_reader", name = "MIND READER", how = "Guess 50 words right", stat = "correct", goal = 50 },
	{ id = "vault", name = "THE VAULT", how = "Defend 40 stages", stat = "defences", goal = 40 },
	{
		id = "sharpshooter",
		name = "SHARPSHOOTER",
		how = "95% with a first clue 10 times",
		stat = "firstClue95",
		goal = 10,
	},
	{ id = "whisperer", name = "CORE WHISPERER", how = "Hit 95% with 100 clues", stat = "hits95", goal = 100 },
	{ id = "champion", name = "CHAMPION", how = "Win 25 games", stat = "wins", goal = 25 },
} :: { Title }

-- The Word Book's categories (the envelope words' WordNet groups, set in
-- tools/words), each with its name on the page and the title for finishing it.
Titles.Categories = {
	{ id = "animals", name = "ANIMALS", title = "ZOOKEEPER" },
	{ id = "food", name = "FOOD", title = "FOOD CRITIC" },
	{ id = "home", name = "HOME", title = "HOMEBODY" },
	{ id = "nature", name = "NATURE", title = "NATURALIST" },
	{ id = "things", name = "THINGS", title = "COLLECTOR" },
	{ id = "people", name = "PEOPLE", title = "PEOPLE PERSON" },
	{ id = "places", name = "PLACES", title = "GLOBETROTTER" },
	{ id = "transport", name = "TRANSPORT", title = "ROAD TRIPPER" },
	{ id = "body", name = "BODY", title = "ANATOMIST" },
	{ id = "clothes", name = "CLOTHES", title = "FASHIONISTA" },
	{ id = "sports", name = "SPORTS", title = "ALL-STAR" },
	{ id = "school", name = "SCHOOL", title = "TOP OF THE CLASS" },
	{ id = "music", name = "MUSIC", title = "MAESTRO" },
	{ id = "toys", name = "TOYS", title = "TOYMAKER" },
	{ id = "tech", name = "TECH", title = "TECHIE" },
	{ id = "tools", name = "TOOLS", title = "HANDYPERSON" },
	{ id = "space", name = "SPACE", title = "ASTRONAUT" },
}

-- Coins for each new stamp, and for finishing a category (bigger books pay
-- more: CategoryBase + CategoryPerWord x its size).
Titles.StampCoins = 5
Titles.CategoryBase = 100
Titles.CategoryPerWord = 2

Titles.ById = {} :: { [string]: Title }
Titles.All = {} :: { Title }
Titles.CategoryById = {} :: { [string]: any }
for _, t in Titles.Mastery do
	Titles.ById[t.id] = t
	table.insert(Titles.All, t)
end
for _, c in Titles.Categories do
	Titles.CategoryById[c.id] = c
	local t = {
		id = "book_" .. c.id,
		name = c.title,
		how = "Finish the " .. c.name .. " page",
		category = c.id,
	}
	Titles.ById[t.id] = t
	table.insert(Titles.All, t)
end

function Titles.categoryBonus(size: number): number
	return Titles.CategoryBase + Titles.CategoryPerWord * size
end

-- Mastery titles a save's stats have reached (ids).
function Titles.earned(stats: { [string]: number }): { string }
	local out = {}
	for _, t in Titles.Mastery do
		if (stats[t.stat :: string] or 0) >= (t.goal :: number) then
			table.insert(out, t.id)
		end
	end
	return out
end

return Titles
