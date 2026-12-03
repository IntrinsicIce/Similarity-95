--!strict
-- Crates with published odds (build prompt 15; the rules and maths from
-- Delivery Chaos's Crates, code only). The same functions work out the odds
-- the screens show and the odds the server rolls, so what players see is
-- exactly what they get.
--   * A crate gives each tier a chance. A tier's chance is split equally
--     between its items in that crate.
--   * Target (auras): the player taps one aura; its share of its tier is
--     multiplied by TargetBoost, taken from the other items of that tier, so
--     every tier's published chance stays the same.
--   * Luck (the Lucky pass) multiplies the chance of Legendary and up, then
--     everything is scaled back to 100%. The screens show it.
--   * Pity: each tier from Legendary up is guaranteed ("that tier or better")
--     within PityStretch x the average wait for it, worked out from the
--     crate's own odds. A pity pull rolls the odds from that tier up.
--   * Beginner's luck: the first open of the Gem Crate is Rare or better.
--   * Duplicates refund coins (Collectibles.DupeRefund).
--   * Coin crates are paid with coins, which are only earned. The Gem Crate
--     is a paid random item: the server blocks it where PolicyService says
--     paid random items aren't allowed, and the screens hide it.
local Collectibles = require(script.Parent:WaitForChild("Collectibles") :: any)
local Config = require(script.Parent:WaitForChild("Config") :: any)

export type Crate = {
	id: string,
	name: string,
	tabs: { string }, -- the collection tabs that show it
	currency: string, -- "coins" | "gems"
	price: number,
	weights: { [string]: number },
	pity: { { rank: number, at: number } },
	beginnerRank: number?,
	targets: boolean?,
}

local Crates = {}

Crates.MaxLuck = 2
Crates.TargetBoost = 1.5
Crates.MultiOpenCount = 10
Crates.MultiOpenPaidFor = 9 -- open 10 for the price of 9

local T = Collectibles.rank

-- Pity = PityStretch x the average wait (1 / chance of that tier or
-- better). Below the average wait most players would get the tier from
-- pity rather than luck, and the published odds would stop meaning much.
Crates.PityStretch = 1.5
Crates.PityFrom = "Legendary"

-- A round number: whole numbers under 20, two figures above.
local function nice(x: number): number
	if x < 20 then
		return math.max(1, math.floor(x + 0.5))
	end
	local unit = 10 ^ (math.floor(math.log10(x)) - 1)
	return math.floor(x / unit + 0.5) * unit
end
Crates.nice = nice

function Crates.pityFor(weights: { [string]: number }): { { rank: number, at: number } }
	local total = 0
	for _, w in weights do
		total += w
	end
	local out = {}
	for rank = T(Crates.PityFrom), #Collectibles.Tiers do
		local tier = Collectibles.Tiers[rank]
		if weights[tier] then
			local orBetter = 0
			for r = rank, #Collectibles.Tiers do
				orBetter += weights[Collectibles.Tiers[r]] or 0
			end
			table.insert(out, { rank = rank, at = nice(Crates.PityStretch * total / orBetter) })
		end
	end
	return out
end

Crates.List = {
	{
		id = "aura",
		name = "Aura Crate",
		tabs = { "Aura" },
		currency = "coins",
		price = Config.Economy.AuraCrate,
		targets = true,
		weights = {
			Common = 40,
			Uncommon = 25,
			Rare = 15,
			Epic = 10,
			Legendary = 6,
			Mythical = 2.5,
			Divine = 1,
			Celestial = 0.4,
			Sovereign = 0.1,
		},
	},
	{
		id = "style",
		name = "Style Crate",
		tabs = { "Podium", "ClueStyle" },
		currency = "coins",
		price = Config.Economy.StyleCrate,
		weights = { Common = 42, Uncommon = 30, Rare = 16, Epic = 8, Legendary = 3.3, Mythical = 0.7 },
	},
	{
		id = "gem",
		name = "Gem Crate",
		tabs = { "Aura", "Podium", "ClueStyle" },
		currency = "gems",
		price = 60,
		targets = true,
		weights = {
			Common = 20,
			Uncommon = 25,
			Rare = 20,
			Epic = 15,
			Legendary = 10,
			Mythical = 6,
			Divine = 2.5,
			Celestial = 1.1,
			Sovereign = 0.4,
		},
		beginnerRank = 3, -- Rare
	},
} :: { Crate }

Crates.ById = {} :: { [string]: Crate }
for _, crate in Crates.List do
	crate.pity = Crates.pityFor(crate.weights)
	Crates.ById[crate.id] = crate
end

-- The pity count for a tier in a crate (nil if it has none).
function Crates.pityAt(crateId: string, tier: string): number?
	for _, p in Crates.ById[crateId].pity do
		if p.rank == T(tier) then
			return p.at
		end
	end
	return nil
end

local poolCache: { [string]: { [string]: { string } } } = {}

-- A crate's items grouped by tier.
function Crates.pool(crateId: string): { [string]: { string } }
	local cached = poolCache[crateId]
	if cached then
		return cached
	end
	local crate = Crates.ById[crateId]
	assert(crate, "unknown crate " .. tostring(crateId))
	local pool: { [string]: { string } } = {}
	for _, item in Collectibles.List do
		if table.find(item.crate, crate.id) and crate.weights[item.rarity] then
			pool[item.rarity] = pool[item.rarity] or {}
			table.insert(pool[item.rarity], item.id)
		end
	end
	poolCache[crateId] = pool
	return pool
end

local function tierWeights(crate: Crate, luck: number, minRank: number): ({ string }, { [string]: number }, number)
	local pool = Crates.pool(crate.id)
	luck = math.clamp(luck, 1, Crates.MaxLuck)
	local order, weights, total = {}, {}, 0
	for _, tier in Collectibles.Tiers do
		local w = crate.weights[tier]
		if w and pool[tier] and #pool[tier] > 0 and T(tier) >= minRank then
			if T(tier) >= T("Legendary") then
				w *= luck
			end
			table.insert(order, tier)
			weights[tier] = w
			total += w
		end
	end
	return order, weights, total
end

-- Whether a crate can target this item (an aura crate and an aura in it).
function Crates.canTarget(crateId: string, itemId: string?): boolean
	local crate = Crates.ById[crateId]
	local item = Collectibles.get(itemId)
	if not crate or not crate.targets or not item or item.category ~= "Aura" then
		return false
	end
	local ids = Crates.pool(crateId)[item.rarity]
	return ids ~= nil and table.find(ids, item.id) ~= nil and #ids > 1
end

-- How a tier's chance is split between its items (shares add up to 1).
local function shares(crateId: string, tier: string, target: string?): { [string]: number }
	local ids = Crates.pool(crateId)[tier]
	local out = {}
	local n = #ids
	local hit = target ~= nil and Crates.canTarget(crateId, target) and table.find(ids, target) ~= nil
	for _, id in ids do
		if hit then
			local boosted = math.min(1, Crates.TargetBoost / n)
			out[id] = if id == target then boosted else (1 - boosted) / (n - 1)
		else
			out[id] = 1 / n
		end
	end
	return out
end

-- The lowest tier rank the next open can give (pity / beginner's luck).
-- `pity` is the player's counters for this crate: { [rank] = opens without }.
function Crates.minRank(crateId: string, pity: { [any]: number }?, opensSoFar: number?): number
	local crate = Crates.ById[crateId]
	local min = 1
	for _, p in crate.pity do
		local count = pity and pity[tostring(p.rank)] or 0
		if count + 1 >= p.at then
			min = math.max(min, p.rank)
		end
	end
	if crate.beginnerRank and (opensSoFar or 0) == 0 then
		min = math.max(min, crate.beginnerRank)
	end
	return min
end

-- Counters after an open that gave `tier`.
function Crates.nextPity(crateId: string, pity: { [any]: number }?, tier: string): { [string]: number }
	local crate = Crates.ById[crateId]
	local out = {}
	for _, p in crate.pity do
		local key = tostring(p.rank)
		local count = pity and pity[key] or 0
		out[key] = if T(tier) >= p.rank then 0 else count + 1
	end
	return out
end

export type ItemOdds = { id: string, chance: number }
export type TierOdds = { tier: string, chance: number, items: { ItemOdds } }

-- The odds of the next open, tier by tier, with every item's own chance.
function Crates.odds(crateId: string, luck: number?, minRank: number?, target: string?): { TierOdds }
	local crate = Crates.ById[crateId]
	local order, weights, total = tierWeights(crate, luck or 1, minRank or 1)
	local out = {}
	for _, tier in order do
		local chance = weights[tier] / total
		local split = shares(crateId, tier, target)
		local items = {}
		for _, id in Crates.pool(crateId)[tier] do
			table.insert(items, { id = id, chance = chance * split[id] })
		end
		table.insert(out, { tier = tier, chance = chance, items = items })
	end
	return out
end

-- One item's chance (0..1) on the next open.
function Crates.itemChance(crateId: string, itemId: string, luck: number?, minRank: number?, target: string?): number
	for _, t in Crates.odds(crateId, luck, minRank, target) do
		for _, it in t.items do
			if it.id == itemId then
				return it.chance
			end
		end
	end
	return 0
end

-- The target's chance before and after: (before, after, multiplier).
function Crates.targetChange(crateId: string, target: string, luck: number?, minRank: number?): (number, number, number)
	local before = Crates.itemChance(crateId, target, luck, minRank, nil)
	local after = Crates.itemChance(crateId, target, luck, minRank, target)
	return before, after, if before > 0 then after / before else 1
end

-- `rand` returns [0, 1). Returns the item id and its tier.
function Crates.roll(
	crateId: string,
	rand: () -> number,
	luck: number?,
	minRank: number?,
	target: string?
): (string, string)
	local order, weights, total = tierWeights(Crates.ById[crateId], luck or 1, minRank or 1)
	local pick = rand() * total
	local chosen = order[#order]
	for _, tier in order do
		pick -= weights[tier]
		if pick < 0 then
			chosen = tier
			break
		end
	end
	local split = shares(crateId, chosen, target)
	local ids = Crates.pool(crateId)[chosen]
	local r = rand()
	for _, id in ids do
		r -= split[id]
		if r < 0 then
			return id, chosen
		end
	end
	return ids[#ids], chosen
end

-- The crates on a collection tab, coin crate first.
function Crates.forTab(tab: string): { Crate }
	local out = {}
	for _, crate in Crates.List do
		if table.find(crate.tabs, tab) then
			table.insert(out, crate)
		end
	end
	return out
end

function Crates.isPaidRandom(crateId: string): boolean
	local crate = Crates.ById[crateId]
	return crate ~= nil and crate.currency == "gems"
end

function Crates.cost(crateId: string, count: number): number
	local crate = Crates.ById[crateId]
	if count >= Crates.MultiOpenCount then
		return crate.price * Crates.MultiOpenPaidFor
	end
	return crate.price * count
end

-- "12.50%" / "0.40%" / "0.025%".
function Crates.percent(chance: number): string
	local p = chance * 100
	if p >= 10 then
		return string.format("%.1f%%", p)
	elseif p >= 0.1 then
		return string.format("%.2f%%", p)
	end
	return string.format("%.3f%%", p)
end

return Crates
