-- Collectibles on the server (build prompt 15): a real save loads, crates
-- are paid for and rolled with the published odds, duplicates refund coins,
-- pity counts and resets, targets are checked, items equip and show on the
-- character, and the Gem Crate is refused where paid random items aren't
-- allowed.
--   lune run tests/collect
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local task = require("@lune/task")
local H = require("./harness")
local Mock = require("./mock_roblox")

local env = Mock.environment(H.node("src/shared"))
H.setGlobals({
	game = env.game,
	task = task,
	Instance = env.Instance,
	Enum = env.Enum,
	workspace = env.workspace,
	Color3 = roblox.Color3,
})
local Net = H.shared("Net")
Net.RateLimit, Net.ActRateLimit, Net.StreamRateLimit = math.huge, math.huge, math.huge
local Collectibles = H.shared("Collectibles")
local Crates = H.shared("Crates")
local DataService = H.load("src/server/Services/DataService")
local Inventory = H.load("src/server/Services/Inventory")
local CrateService = H.load("src/server/Game/CrateService")

local p1 = Mock.player(env, 501, "Ana")
local p2 = Mock.player(env, 502, "Ben")
DataService.init()
Inventory.init()
CrateService.init()
local d1 = DataService.waitFor(p1, 10)
local d2 = DataService.waitFor(p2, 10)
task.wait(0.1)

H.test("a new save owns the starters and wears them, and no aura", function()
	H.truthy(d1 and d2, "saves didn't load")
	H.truthy(d1.inventory.classic_podium and d1.inventory.classic_clue, "no starters")
	H.eq(Inventory.equipped(p1, "Podium"), "classic_podium")
	H.eq(Inventory.equipped(p1, "Aura"), nil)
end)

H.test("not enough coins says how much it costs", function()
	d1.coins = 10
	local r = Net.call(p1, "crate.open", { crate = "aura", count = 1 })
	H.truthy(not r.ok and r.shortBy == Crates.cost("aura", 1) - 10, "no clear refusal")
	H.eq(d1.coins, 10)
end)

H.test("opening 10 costs 9, gives 10 items, and pity counts", function()
	d1.coins = Crates.cost("aura", 10)
	local before = 0
	for _ in d1.inventory do
		before += 1
	end
	local r = Net.call(p1, "crate.open", { crate = "aura", count = 10 })
	H.truthy(r.ok, "open failed: " .. tostring(r.err))
	H.eq(#r.results, 10)
	local refunds = 0
	for _, res in r.results do
		H.truthy(d1.inventory[res.id], "an item wasn't granted")
		H.eq(Collectibles.get(res.id).category, "Aura")
		refunds += res.refund
	end
	H.eq(d1.coins, refunds) -- paid exactly 9 crates; only refunds left
	H.truthy(type(d1.pity.aura) == "table", "no pity counters")
end)

H.test("a duplicate refunds its tier's coins", function()
	d1.coins = 0
	d1.inventory.spotlight = nil
	Inventory.grant(p1, "spotlight")
	local isNew, refund = Inventory.grant(p1, "spotlight")
	H.eq(isNew, false)
	H.eq(refund, Collectibles.DupeRefund.Common)
	H.eq(d1.coins, Collectibles.DupeRefund.Common)
end)

H.test("pity: a Legendary-or-better pull comes by the guarantee", function()
	d1.coins = 1e7
	CrateService.setRandom(function()
		return 0 -- always the commonest tier, unless pity steps in
	end)
	local at = Crates.pityAt("aura", "Legendary")
	d1.pity.aura = {}
	local got = nil
	for i = 1, at do
		local r = Net.call(p1, "crate.open", { crate = "aura", count = 1 })
		local res = r.results[1]
		if Collectibles.rank(res.tier) >= Collectibles.rank("Legendary") then
			got = i
			H.truthy(res.pity, "the pity pull isn't marked")
			break
		end
	end
	H.eq(got, at)
	CrateService.setRandom(math.random)
end)

H.test("equip: only what you own; it shows on the character", function()
	local r = Net.call(p2, "inv.equip", { id = "the_95" })
	H.truthy(not r.ok, "equipped an aura they don't own")
	Inventory.grant(p2, "marquee")
	local ch = roblox.Instance.new("Model")
	p2._props.Character = ch
	r = Net.call(p2, "inv.equip", { id = "marquee" })
	H.truthy(r.ok, "couldn't equip an owned aura")
	H.eq(ch:GetAttribute("Aura"), "marquee")
	r = Net.call(p2, "inv.equip", { id = "", category = "Aura" })
	H.truthy(r.ok and ch:GetAttribute("Aura") == "", "couldn't take the aura off")
end)

H.test("targets: only an aura in the crate's own tier can be targeted", function()
	H.truthy(Net.call(p2, "crate.target", { id = "jackpot" }).ok, "valid target refused")
	H.truthy(not Net.call(p2, "crate.target", { id = "bubblegum" }).ok, "a podium skin was targeted")
	H.eq(d2.auraTarget, "jackpot")
end)

H.test("the Gem Crate is refused where paid random items aren't allowed", function()
	d2.gems = 1000
	CrateService.restricted[p2] = true
	local r = Net.call(p2, "crate.open", { crate = "gem", count = 1 })
	H.truthy(not r.ok and r.restricted, "the gem crate opened where it's restricted")
	H.eq(d2.gems, 1000)
	CrateService.restricted[p2] = nil
	r = Net.call(p2, "crate.open", { crate = "gem", count = 1 })
	H.truthy(r.ok, "the gem crate wouldn't open")
	H.truthy(Collectibles.rank(r.results[1].tier) >= Collectibles.rank("Rare"), "beginner's luck missing")
end)

if not H.summary() then
	process.exit(1)
end
