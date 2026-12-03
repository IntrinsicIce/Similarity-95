--!strict
-- The Word Book and titles (build prompt 15). Every envelope word a player
-- guesses right is stamped (data.wordBook[word] = category); a first stamp
-- pays coins, finishing a category pays a bonus and its title. Mastery
-- titles come from saved stats. One title is worn (data.title), shown on the
-- nameplate (Inventory.dress) and the lectern. Stamps are paid at the
-- results, from games that pay (Rewards), like quests.
-- The client sees only its own stamps and a count per category: the
-- envelope list itself stays on the server.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net") :: any)
local Titles = require(Shared:WaitForChild("Titles") :: any)

local DataService = require(script.Parent:WaitForChild("DataService") :: any)

local WordBook = {}

-- category -> number of envelope words (set from the word data at init;
-- tests set it themselves).
WordBook.totals = {} :: { [string]: number }
WordBook.onTitle = nil :: ((Player) -> ())? -- (Inventory.dress, set at init)

local function fill(data: any)
	data.wordBook = data.wordBook or {}
	data.titles = data.titles or {}
	data.title = data.title or ""
end

function WordBook.countIn(data: any, category: string): number
	local n = 0
	for _, cat in data.wordBook do
		if cat == category then
			n += 1
		end
	end
	return n
end

-- Stamps the words one game's correct guesses found ({ word, category }).
-- Returns the coins, the lines for the results screen and the new titles.
function WordBook.stampAll(player: Player, found: { any }?): (number, { any }, { string })
	local data = DataService.get(player)
	local coins, lines, titles = 0, {}, {}
	if not data or not found or #found == 0 then
		return coins, lines, titles
	end
	fill(data)
	local new = 0
	local touched = {}
	for _, f in found do
		local word = string.lower(tostring(f.word))
		if data.wordBook[word] == nil and Titles.CategoryById[f.category] then
			data.wordBook[word] = f.category
			new += 1
			touched[f.category] = true
		end
	end
	if new > 0 then
		local each = Titles.StampCoins
		coins += new * each
		table.insert(lines, {
			label = string.format("%d NEW WORD BOOK STAMP%s", new, if new == 1 then "" else "S"),
			coins = new * each,
		})
	end
	for cat in touched do
		local total = WordBook.totals[cat]
		local id = "book_" .. cat
		if total and total > 0 and not data.titles[id] and WordBook.countIn(data, cat) >= total then
			data.titles[id] = true
			local bonus = Titles.categoryBonus(total)
			coins += bonus
			table.insert(lines, { label = Titles.CategoryById[cat].name .. " PAGE COMPLETE", coins = bonus })
			table.insert(titles, Titles.ById[id].name)
		end
	end
	data.coins += coins
	DataService.markDirty(player)
	return coins, lines, titles
end

-- Grants the mastery titles the saved stats have reached; returns new names.
function WordBook.checkTitles(player: Player): { string }
	local data = DataService.get(player)
	local out = {}
	if not data then
		return out
	end
	fill(data)
	for _, id in Titles.earned(data.stats) do
		if not data.titles[id] then
			data.titles[id] = true
			table.insert(out, Titles.ById[id].name)
		end
	end
	if #out > 0 then
		DataService.markDirty(player)
	end
	return out
end

-- Wears a title you have ("" takes it off).
function WordBook.equip(player: Player, id: any): { [string]: any }
	local data = DataService.get(player)
	if not data then
		return { ok = false, err = "Still loading..." }
	end
	fill(data)
	if id ~= "" then
		if type(id) ~= "string" or not Titles.ById[id] then
			return { ok = false, err = "Unknown title." }
		elseif not data.titles[id] then
			return { ok = false, err = "Earn it first: " .. Titles.ById[id].how .. "." }
		end
	end
	data.title = id
	DataService.markDirty(player)
	if WordBook.onTitle then
		WordBook.onTitle(player)
	end
	return { ok = true }
end

-- The worn title's name, or nil.
function WordBook.titleOf(player: Player): string?
	local data = DataService.get(player)
	local t = data and data.title and Titles.ById[data.title]
	return if t then t.name else nil
end

-- wordData: the server's WordData (nil in tests that set totals themselves).
function WordBook.init(wordData: any?)
	if wordData then
		local totals = {}
		for _, s in wordData.envelope() do
			totals[s.category] = (totals[s.category] or 0) + 1
		end
		WordBook.totals = totals
	end
	Net.handle("title.equip", function(player, payload)
		return WordBook.equip(player, if type(payload) == "table" then payload.id else nil)
	end)
	DataService.addViewExtra(function(player, view)
		local data = DataService.get(player)
		if data then
			fill(data)
			view.bookTotals = WordBook.totals
		end
	end)
end

return WordBook
