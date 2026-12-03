--!strict
-- Opening crates (build prompt 15). Rolls happen only here, with the same
-- odds code the screens show (shared Crates). From Delivery Chaos's
-- CrateService (code only).
--   * "crate.open" { crate, count (1 or 10), target? }: pays, rolls each open
--     with that open's pity and beginner's luck, grants the items and
--     returns what came out (for the reveal), with the pity counters.
--   * "crate.target" { id }: saves the aura a player targets ("" clears it).
--   * Gem crates are paid random items: blocked where PolicyService says so.
--   * Legendary-or-better pulls are announced to the server.
local Players = game:GetService("Players")
local PolicyService = game:GetService("PolicyService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Collectibles = require(Shared:WaitForChild("Collectibles") :: any)
local Crates = require(Shared:WaitForChild("Crates") :: any)
local Net = require(Shared:WaitForChild("Net") :: any)

local Services = script.Parent.Parent:WaitForChild("Services")
local DataService = require(Services:WaitForChild("DataService") :: any)
local Inventory = require(Services:WaitForChild("Inventory") :: any)

local CrateService = {}

-- Players for whom PolicyService says paid random items aren't allowed.
CrateService.restricted = {} :: { [Player]: boolean }
-- Players who own the Lucky pass (set by the store, later).
CrateService.lucky = {} :: { [Player]: boolean }

local rand = function(): number
	return math.random()
end

-- Tests make rolls predictable.
function CrateService.setRandom(fn: () -> number)
	rand = fn
end

-- The luck multiplier for a player (the luck pass comes with the store).
function CrateService.luck(player: Player): number
	return if CrateService.lucky[player] then 2 else 1
end

local function pityOf(data: any, crateId: string): { [string]: number }
	data.pity = data.pity or {}
	if type(data.pity[crateId]) ~= "table" then
		data.pity[crateId] = {}
	end
	return data.pity[crateId]
end

-- The target a crate uses for this player (only a valid aura target).
local function targetFor(data: any, crateId: string, asked: any): string?
	local t = if type(asked) == "string" then asked else data.auraTarget
	if type(t) == "string" and t ~= "" and Crates.canTarget(crateId, t) then
		return t
	end
	return nil
end

function CrateService.open(player: Player, payload: any): { [string]: any }
	local data = DataService.get(player)
	if not data or type(payload) ~= "table" then
		return { ok = false, err = "Bad request." }
	end
	local crate = Crates.ById[payload.crate]
	if not crate then
		return { ok = false, err = "Unknown crate." }
	end
	local count = if payload.count == Crates.MultiOpenCount then Crates.MultiOpenCount else 1
	if Crates.isPaidRandom(crate.id) and CrateService.restricted[player] then
		return { ok = false, err = "This crate isn't available in your region.", restricted = true }
	end
	local cost = Crates.cost(crate.id, count)
	if not Inventory.spend(player, crate.currency, cost) then
		return {
			ok = false,
			err = string.format("Not enough %s: this costs %d.", crate.currency, cost),
			needCurrency = crate.currency,
			shortBy = cost - (data[crate.currency] or 0),
		}
	end
	local luck = CrateService.luck(player)
	local target = targetFor(data, crate.id, payload.target)
	data.crateOpens = data.crateOpens or {}
	local results = {}
	for _ = 1, count do
		local pity = pityOf(data, crate.id)
		local opens = data.crateOpens[crate.id] or 0
		local minRank = Crates.minRank(crate.id, pity, opens)
		local itemId, tier = Crates.roll(crate.id, rand, luck, minRank, target)
		local chance = Crates.itemChance(crate.id, itemId, luck, minRank, target)
		local item = Collectibles.get(itemId)
		data.pity[crate.id] = Crates.nextPity(crate.id, pity, tier)
		data.crateOpens[crate.id] = opens + 1
		local isNew, refund = Inventory.grant(player, itemId)
		data.stats.cratesOpened = (data.stats.cratesOpened or 0) + 1
		table.insert(results, {
			id = itemId,
			tier = tier,
			new = isNew,
			refund = refund,
			pity = minRank >= Collectibles.rank("Legendary"),
			beginner = crate.beginnerRank ~= nil and opens == 0,
			targeted = target ~= nil and itemId == target,
			chance = chance,
		})
		if Collectibles.rank(tier) >= Collectibles.rank("Legendary") then
			Net.broadcast("announce", {
				text = string.format(
					"%s pulled %s %s (%s)!",
					player.DisplayName,
					string.upper(tier),
					item and item.name or itemId,
					Crates.percent(chance)
				),
				tier = tier,
			})
		end
	end
	DataService.markDirty(player)
	return { ok = true, crate = crate.id, results = results, pity = data.pity[crate.id], luck = luck }
end

function CrateService.setTarget(player: Player, payload: any): { ok: boolean, err: string? }
	local data = DataService.get(player)
	local id = type(payload) == "table" and payload.id
	if not data or type(id) ~= "string" then
		return { ok = false, err = "Bad request." }
	end
	if id ~= "" and not Crates.canTarget("aura", id) then
		return { ok = false, err = "You can't target that." }
	end
	data.auraTarget = id
	DataService.markDirty(player)
	return { ok = true }
end

local function checkPolicy(player: Player)
	task.spawn(function()
		local ok, info = pcall(function()
			return PolicyService:GetPolicyInfoForPlayerAsync(player)
		end)
		if ok and type(info) == "table" then
			CrateService.restricted[player] = info.ArePaidRandomItemsRestricted == true
			DataService.markDirty(player)
		end
	end)
end

-- FLARE: your aura's Surge for everyone to see (the owner: "an aura flare
-- button in the lobby ... with a short cooldown so its not spammable").
CrateService.lastFlare = {} :: { [Player]: number }
CrateService.FlareCooldown = 8
CrateService.clock = os.clock

function CrateService.flare(player: Player)
	local char = player.Character
	if not char or type(char:GetAttribute("Aura")) ~= "string" or char:GetAttribute("Aura") == "" then
		return { ok = false, err = "Equip an aura first." }
	end
	local now = CrateService.clock()
	local last = CrateService.lastFlare[player]
	local cooldown = CrateService.FlareCooldown
	if last and now - last < cooldown then
		return { ok = false, wait = cooldown - (now - last) }
	end
	CrateService.lastFlare[player] = now
	Net.broadcast("aura.flare", { userId = player.UserId })
	return { ok = true, wait = cooldown }
end

function CrateService.init()
	Players.PlayerRemoving:Connect(function(player)
		CrateService.lastFlare[player] = nil
		CrateService.restricted[player] = nil
		CrateService.lucky[player] = nil
	end)
	Net.handle("aura.flare", CrateService.flare)
	Net.handle("crate.open", CrateService.open)
	Net.handle("crate.target", CrateService.setTarget)
	-- Studio only: coins and gems to try the crates with (the admin panel
	-- comes later; in the live game this does nothing)
	-- Studio only: wear anything to try it (gives it and equips it)
	Net.handle("test.give", function(player, payload)
		local id = type(payload) == "table" and payload.id
		if not game:GetService("RunService"):IsStudio() or type(id) ~= "string" or not Collectibles.get(id) then
			return { ok = false, err = "Only in Studio." }
		end
		Inventory.grant(player, id)
		local ok, err = Inventory.equip(player, id, nil)
		return { ok = ok, err = err }
	end)
	Net.handle("test.coins", function(player)
		local data = DataService.get(player)
		if not data or not game:GetService("RunService"):IsStudio() then
			return { ok = false, err = "Only in Studio." }
		end
		data.coins = (data.coins or 0) + 10000
		data.gems = data.gems or 0
		data.gems = (data.gems or 0) + 500
		DataService.markDirty(player)
		return { ok = true }
	end)
	DataService.addViewExtra(function(player, view)
		view.restricted = CrateService.restricted[player] == true
		view.luck = CrateService.luck(player)
	end)
	Players.PlayerAdded:Connect(checkPolicy)
	for _, p in Players:GetPlayers() do
		checkPolicy(p)
	end
end

return CrateService
