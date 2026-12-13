-- The store, the wins board and FLARE (build prompt 15):
--   * Studio test purchases: VIP gives the VIP podium skin, the gold tag and a
--     bigger daily gift; the Lucky pass doubles Legendary+; gem packs pay
--     their gems; the Starter Pack pays once with the picked Epic item;
--   * a receipt that arrives twice pays once (saved first);
--   * a live server refuses test purchases; random items are refused where
--     paid random items aren't allowed;
--   * coins are never sold; nothing in the store touches scoring;
--   * a paying win reaches the all-time wins board (its saved total, so a
--     retry can't double it) and the board is broadcast;
--   * FLARE needs an aura and keeps its cooldown on the server.
--   lune run tests/store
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
	Enum = roblox.Enum,
	workspace = env.workspace,
	Color3 = roblox.Color3,
	UDim2 = roblox.UDim2,
	UDim = roblox.UDim,
	Vector3 = roblox.Vector3,
	Font = roblox.Font,
})
local Net = H.shared("Net")
Net.RateLimit, Net.ActRateLimit, Net.StreamRateLimit = math.huge, math.huge, math.huge
local Products = H.shared("Products")
local Collectibles = H.shared("Collectibles")
local Quests = H.shared("Quests")
local DataService = H.load("src/server/Services/DataService")
local Inventory = H.load("src/server/Services/Inventory")
local Progress = H.load("src/server/Services/Progress")
local CrateService = H.load("src/server/Game/CrateService")
local Monetization = H.load("src/server/Services/Monetization")
local Leaderboards = H.load("src/server/Services/Leaderboards")
local Rewards = H.load("src/server/Game/Rewards")
local WordBook = H.load("src/server/Services/WordBook")
local RunService = env.services.RunService

local pushes = {}
Net.watchPushes(function(to, event, data)
	table.insert(pushes, { to = to, event = event, data = data })
end)
local function pushed(event: string, to: any?): any?
	for i = #pushes, 1, -1 do
		local p = pushes[i]
		if p.event == event and (to == nil or p.to == to) then
			return p.data
		end
	end
	return nil
end

local p1 = Mock.player(env, 701, "Ana")
local p2 = Mock.player(env, 702, "Ben")
DataService.init()
Inventory.init()
Progress.init()
WordBook.init(nil)
CrateService.init()
Monetization.init()
Leaderboards.init()
Leaderboards.spawn = function(fn)
	fn()
end
local d1 = DataService.waitFor(p1, 10)
local d2 = DataService.waitFor(p2, 10)
task.wait(0.1)

H.test("coins are never sold, and nothing in the store changes scoring", function()
	for key, def in Products.DevProducts do
		H.eq(def.coins, nil, key .. " sells coins")
		H.truthy((def.gems or 0) > 0, key .. " pays no gems")
		H.truthy(Products.isRandom("product", key), key .. " buys gems, so it counts as random")
	end
	for key, def in Products.GamePasses do
		for _, perk in def.perks do
			local l = string.lower(perk)
			H.truthy(
				not string.find(l, "guess") and not string.find(l, "hint") and not string.find(l, "time"),
				key .. " touches scoring: " .. perk
			)
		end
	end
	H.truthy(Products.isRandom("pass", "Luck"), "the Lucky pass changes paid random odds")
	H.truthy(not Products.isRandom("pass", "VIP"))
	for _, id in Products.DevProducts.StarterPack.picks do
		H.truthy(Collectibles.get(id) ~= nil, "the Starter Pack offers an unknown item " .. id)
	end
	H.eq(#Collectibles.get("vip_podium").crate, 0, "the VIP skin must only come from the pass")
end)

H.test("VIP: the VIP podium skin, a gold tag over the head and a bigger daily gift", function()
	local ch = env.Instance.new("Model")
	local head = env.Instance.new("Part")
	head.Name = "Head"
	head.Parent = ch
	p1._props.Character = ch
	H.truthy(not Inventory.owns(p1, "vip_podium"))
	local r = Monetization.simulate(p1, { kind = "pass", key = "VIP" })
	H.truthy(r.ok, tostring(r.err))
	H.truthy(Inventory.owns(p1, "vip_podium"), "no VIP skin")
	H.truthy(head:FindFirstChild("VipTag") ~= nil, "no VIP tag")
	H.truthy(pushed("purchased", p1) ~= nil)
	-- the daily gift pays x1.5 coins
	d1.gifts.welcome = true
	local res = Progress.claimGift(p1, "daily")
	H.truthy(res.ok, tostring(res.err))
	H.eq(res.reward.coins, math.floor(Quests.Gifts.daily[1].coins * Products.VipGiftBonus))
	-- Ben (no VIP) gets the normal gift
	d2.gifts.welcome = true
	local res2 = Progress.claimGift(p2, "daily")
	H.eq(res2.reward.coins, Quests.Gifts.daily[1].coins)
	H.eq(Quests.Gifts.daily[1].vip, nil, "the shared gift table was changed")
	-- the view says it's owned
	H.truthy(DataService.view(p1).passes.VIP, "the view doesn't show VIP")
end)

H.test("the Lucky pass doubles Legendary and up", function()
	H.eq(CrateService.luck(p2), 1)
	H.truthy(Monetization.simulate(p2, { kind = "pass", key = "Luck" }).ok)
	H.eq(CrateService.luck(p2), 2)
end)

H.test("gem packs pay their gems; the Starter Pack once, with the picked item", function()
	local before = d1.gems
	H.truthy(Monetization.simulate(p1, { kind = "product", key = "Gems550" }).ok)
	H.eq(d1.gems, before + 550)
	H.truthy(Net.call(p1, "store.starterPick", { id = "neon_sign" }).ok)
	H.truthy(not Net.call(p1, "store.starterPick", { id = "royal" }).ok, "a pick that isn't offered")
	before = d1.gems
	H.truthy(Monetization.simulate(p1, { kind = "product", key = "StarterPack" }).ok)
	H.eq(d1.gems, before + Products.DevProducts.StarterPack.gems)
	H.truthy(Inventory.owns(p1, "neon_sign"), "the picked item")
	H.truthy(not Inventory.owns(p1, "gold_rush"), "the other pick")
	local again = Monetization.simulate(p1, { kind = "product", key = "StarterPack" })
	H.truthy(not again.ok, "the Starter Pack twice")
end)

H.test("a receipt that arrives twice pays once (planted fault: no receipt check)", function()
	local realId = Products.DevProducts.Gems100.id
	Products.DevProducts.Gems100.id = 9001
	Products.ProductKeyById[9001] = "Gems100"
	local before = d2.gems
	local receipt = { PlayerId = 702, ProductId = 9001, PurchaseId = "rcpt-1" }
	H.eq(Monetization.processReceipt(receipt), roblox.Enum.ProductPurchaseDecision.PurchaseGranted)
	H.eq(Monetization.processReceipt(receipt), roblox.Enum.ProductPurchaseDecision.PurchaseGranted)
	H.eq(d2.gems, before + 100, "paid twice")
	-- the planted fault: without the saved receipt it pays again
	table.clear(d2.receipts)
	Monetization.processReceipt(receipt)
	H.eq(d2.gems, before + 200, "the check isn't what stops a second payment")
	Products.DevProducts.Gems100.id = realId
	Products.ProductKeyById[9001] = nil
end)

H.test("the live store: every item has its real id, and receipts and passes map back to it", function()
	for key, def in Products.GamePasses do
		H.truthy(def.id > 0, key .. " has no game pass id")
		H.eq(Products.PassKeyById[def.id], key)
	end
	for key, def in Products.DevProducts do
		H.truthy(def.id > 0, key .. " has no product id")
		H.eq(Products.ProductKeyById[def.id], key)
	end
end)

H.test("a live server refuses test purchases; random items are refused where they aren't allowed", function()
	RunService.studio = false
	local r = Monetization.simulate(p2, { kind = "product", key = "Gems100" })
	H.truthy(not r.ok, "a live server sold a test purchase")
	RunService.studio = nil
	CrateService.restricted[p2] = true
	H.truthy(not Monetization.simulate(p2, { kind = "product", key = "Gems100" }).ok, "gems sold where restricted")
	H.truthy(not Monetization.simulate(p2, { kind = "pass", key = "Luck" }).ok, "the Lucky pass sold where restricted")
	H.truthy(Monetization.simulate(p2, { kind = "pass", key = "VIP" }).ok, "VIP isn't random")
	CrateService.restricted[p2] = nil
end)

H.test("a paying win reaches the all-time wins board; the board is broadcast and survives a retry", function()
	local row = {
		key = 1,
		name = "Ana",
		points = 30,
		place = 1,
		connected = true,
		isBot = false,
		chances = 6,
		acted = 6,
	}
	local results = { rows = { row }, seconds = 900, players = 4, quick = false }
	local wins = d1.stats.wins
	Rewards.award(results, function()
		return p1
	end)
	H.eq(d1.stats.wins, wins + 1)
	Leaderboards.refresh()
	local b = pushed("board")
	H.truthy(b ~= nil and b.id == "wins", "no board broadcast")
	H.eq(b.rows[1].name, "Ana")
	H.eq(b.rows[1].value, wins + 1)
	-- the same total written twice stays the same
	Leaderboards.recordWins(p1, d1.stats.wins)
	Leaderboards.refresh()
	H.eq(pushed("board").rows[1].value, wins + 1)
	-- a short game pays nothing and counts no win
	results.seconds = 60
	Rewards.award(results, function()
		return p1
	end)
	H.eq(d1.stats.wins, wins + 1, "a short game counted a win")
end)

H.test("FLARE needs an aura and keeps its cooldown on the server", function()
	local ch = env.Instance.new("Model")
	p2._props.Character = ch
	H.truthy(not CrateService.flare(p2).ok, "flared with no aura")
	ch:SetAttribute("Aura", "spotlight")
	local t = 100
	CrateService.clock = function()
		return t
	end
	H.truthy(CrateService.flare(p2).ok)
	H.eq(pushed("aura.flare").userId, 702)
	t += 2
	local again = CrateService.flare(p2)
	H.truthy(not again.ok and again.wait > 0, "no cooldown")
	t += CrateService.FlareCooldown
	H.truthy(CrateService.flare(p2).ok)
end)

if not H.summary() then
	process.exit(1)
end
