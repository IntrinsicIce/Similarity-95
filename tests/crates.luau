-- The crates (build prompt 15; handoff 4.7, 10.7): published odds are the
-- rolled odds, targeting never moves a tier's chance, pity follows one rule,
-- beginner's luck, 10 for 9, every item in a crate, the guardrail.
--   lune run tests/crates
local process = require("@lune/process")
local H = require("./harness")

H.setGlobals({ Color3 = require("@lune/roblox").Color3 })
local Collectibles = H.shared("Collectibles")
local Crates = H.shared("Crates")
local Config = H.shared("Config")

H.test("the counts the build prompt asks for", function()
	local counts = { Aura = {}, Podium = 0, ClueStyle = 0 }
	for _, item in Collectibles.List do
		if item.category == "Aura" then
			counts.Aura[item.rarity] = (counts.Aura[item.rarity] or 0) + 1
		else
			counts[item.category] += 1
		end
	end
	local want = {
		Common = 4,
		Uncommon = 3,
		Rare = 3,
		Epic = 3,
		Legendary = 2,
		Mythical = 2,
		Divine = 1,
		Celestial = 2,
		Sovereign = 2,
	}
	for tier, n in want do
		H.eq(counts.Aura[tier] or 0, n, tier .. " auras")
	end
	H.eq(counts.Podium, 12)
	H.eq(counts.ClueStyle, 10)
end)

H.test("every item's id is unique and every crate item is in at least one crate", function()
	local seen = {}
	for _, item in Collectibles.List do
		H.truthy(not seen[item.id], "duplicate id " .. item.id)
		seen[item.id] = true
		if item.rarity ~= "Starter" and item.id ~= "vip_podium" then
			H.truthy(#item.crate > 0, item.id .. " is in no crate")
		end
	end
end)

H.test("each crate's odds add up to 100%, with every tier's items listed", function()
	for _, crate in Crates.List do
		local total = 0
		for _, t in Crates.odds(crate.id) do
			total += t.chance
			local items = 0
			for _, it in t.items do
				items += it.chance
			end
			H.truthy(math.abs(items - t.chance) < 1e-9, crate.id .. " " .. t.tier .. " items don't add up")
		end
		H.truthy(math.abs(total - 1) < 1e-9, crate.id .. " adds up to " .. total)
	end
end)

H.test("targeting raises one aura's chance and never moves its tier's chance", function()
	local target = "jackpot"
	local before = Crates.odds("aura")
	local after = Crates.odds("aura", 1, 1, target)
	for i, t in before do
		H.truthy(math.abs(t.chance - after[i].chance) < 1e-12, "tier " .. t.tier .. " moved")
	end
	local b, a, mult = Crates.targetChange("aura", target)
	H.truthy(a > b and math.abs(mult - Crates.TargetBoost) < 1e-9, "target didn't boost by TargetBoost")
	H.truthy(not Crates.canTarget("aura", "bubblegum"), "a podium skin can be targeted in the aura crate")
	H.truthy(not Crates.canTarget("aura", "core_crown"), "a tier's only item shouldn't be targetable")
end)

H.test("pity: every tier from Legendary up, 1x to 2x its average wait, rising tier by tier", function()
	for _, crate in Crates.List do
		local total = 0
		for _, w in crate.weights do
			total += w
		end
		local last = 0
		for _, p in crate.pity do
			local orBetter = 0
			for r = p.rank, #Collectibles.Tiers do
				orBetter += crate.weights[Collectibles.Tiers[r]] or 0
			end
			local avg = total / orBetter
			H.truthy(
				p.at >= avg and p.at <= 2 * avg,
				string.format("%s rank %d pity %d vs average %.1f", crate.id, p.rank, p.at, avg)
			)
			H.truthy(p.at > last, crate.id .. " pity doesn't rise")
			last = p.at
		end
	end
end)

H.test("rolls land on the published odds (300,000 rolls)", function()
	math.randomseed(95)
	local n = 300000
	local hits = {}
	for _ = 1, n do
		local _, tier = Crates.roll("aura", math.random)
		hits[tier] = (hits[tier] or 0) + 1
	end
	for _, t in Crates.odds("aura") do
		local got = (hits[t.tier] or 0) / n
		local sd = math.sqrt(t.chance * (1 - t.chance) / n)
		H.truthy(
			math.abs(got - t.chance) < 5 * sd + 1e-4,
			string.format("%s rolled %.4f, published %.4f", t.tier, got, t.chance)
		)
	end
end)

H.test("pity and beginner's luck set the floor; 10 opens cost 9", function()
	local pity = {}
	local legendary = Collectibles.rank("Legendary")
	local at = Crates.pityAt("aura", "Legendary")
	pity[tostring(legendary)] = at - 1
	H.truthy(Crates.minRank("aura", pity, 5) >= legendary, "pity didn't kick in")
	for _ = 1, 200 do
		local _, tier = Crates.roll("aura", math.random, 1, Crates.minRank("aura", pity, 5))
		H.truthy(Collectibles.rank(tier) >= legendary, "a pity pull came out " .. tier)
	end
	H.eq(Crates.minRank("gem", {}, 0), Collectibles.rank("Rare"))
	H.eq(Crates.minRank("gem", {}, 1), 1)
	H.eq(Crates.cost("aura", 10), Config.Economy.AuraCrate * 9)
	H.eq(Crates.cost("aura", 1), Config.Economy.AuraCrate)
end)

H.test("the guardrail: only the gem crate is a paid random item; coin crates cost coins", function()
	H.truthy(Crates.isPaidRandom("gem"), "the gem crate must count as paid random")
	H.truthy(not Crates.isPaidRandom("aura") and not Crates.isPaidRandom("style"), "coin crates aren't paid random")
	H.eq(Crates.ById.aura.currency, "coins")
	H.eq(Crates.ById.style.currency, "coins")
end)

if not H.summary() then
	process.exit(1)
end
