--!strict
-- Game passes, developer products and receipts (from Delivery Chaos's
-- Monetization). ProcessReceipt is idempotent: a purchase id is recorded in
-- the player's save and saved before Roblox is told it was granted, so a
-- receipt that arrives twice pays once. Region policy (paid random items) is
-- checked by CrateService; the store hides random items there, and the
-- server refuses them too.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net") :: any)
local Products = require(Shared:WaitForChild("Products") :: any)

local DataService = require(script.Parent:WaitForChild("DataService") :: any)
local Inventory = require(script.Parent:WaitForChild("Inventory") :: any)
local Progress = require(script.Parent:WaitForChild("Progress") :: any)
local CrateService = require(script.Parent.Parent:WaitForChild("Game"):WaitForChild("CrateService") :: any)

local Monetization = {}
Monetization.passes = {} :: { [Player]: { [string]: boolean } }

local function announce(text: string)
	Net.broadcast("announce", { text = text })
end

function Monetization.owns(player: Player, key: string): boolean
	local p = Monetization.passes[player]
	return p ~= nil and p[key] == true
end

-- A pass is owned (bought now, or owned from before).
function Monetization.passOwned(player: Player, key: string, isNew: boolean)
	local passes = Monetization.passes[player]
	if not passes then
		passes = {}
		Monetization.passes[player] = passes
	end
	passes[key] = true
	if key == "VIP" then
		if not Inventory.owns(player, "vip_podium") then
			Inventory.grant(player, "vip_podium")
		end
		Inventory.vip[player] = true
		Inventory.dress(player)
	elseif key == "Luck" then
		CrateService.lucky[player] = true
	end
	if isNew then
		Net.push(player, "purchased", { kind = "pass", key = key })
		announce(string.format("%s just got %s!", player.DisplayName, Products.GamePasses[key].name))
	end
	DataService.markDirty(player)
end

-- Grants a developer product. Returns false to refuse (Roblox retries).
function Monetization.grantProduct(player: Player, key: string): boolean
	local def = Products.DevProducts[key]
	local data = DataService.get(player)
	if not def or not data then
		return false
	end
	if def.oneTime then
		if data.starterPack then
			return true -- (already had it: don't pay twice, but take the receipt)
		end
		data.starterPack = true
		local pick = data.starterPick
		if not (type(pick) == "string" and table.find(def.picks, pick)) then
			pick = def.picks[1]
		end
		if not Inventory.owns(player, pick) then
			Inventory.grant(player, pick)
		end
	end
	data.gems += def.gems or 0
	DataService.markDirty(player)
	Net.push(player, "purchased", { kind = "product", key = key })
	return true
end

function Monetization.processReceipt(receipt: { [string]: any }): Enum.ProductPurchaseDecision
	local player = Players:GetPlayerByUserId(receipt.PlayerId)
	if not player then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local data = DataService.waitFor(player, 10)
	if not data then
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	if table.find(data.receipts, receipt.PurchaseId) then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	local key = Products.ProductKeyById[receipt.ProductId]
	if not key then
		warn("[Monetization] unknown product id " .. tostring(receipt.ProductId))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	local ok, granted = pcall(Monetization.grantProduct, player, key)
	if not ok or not granted then
		warn("[Monetization] grant failed: " .. tostring(granted))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	DataService.addReceipt(player, receipt.PurchaseId)
	if not DataService.saveNow(player) then
		-- (the grant and its receipt id are in memory, so a retry won't double it)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return Enum.ProductPurchaseDecision.PurchaseGranted
end

local function loadPasses(player: Player)
	for key, def in Products.GamePasses do
		if def.id ~= 0 then
			local ok, owns = pcall(function()
				return MarketplaceService:UserOwnsGamePassAsync(player.UserId, def.id)
			end)
			if ok and owns then
				Monetization.passOwned(player, key, false)
			end
		end
	end
	-- (Studio test purchases)
	local data = DataService.get(player)
	if RunService:IsStudio() and data then
		for key in data.simPasses or {} do
			if Products.GamePasses[key] then
				Monetization.passOwned(player, key, false)
			end
		end
	end
end

-- Studio: every purchase can be tried before the real items exist.
function Monetization.simulate(player: Player, payload: any): { [string]: any }
	if not RunService:IsStudio() then
		return { ok = false, err = "Not on sale yet." }
	end
	local data = DataService.get(player)
	if not data or type(payload) ~= "table" then
		return { ok = false }
	end
	if Products.isRandom(payload.kind, payload.key) and CrateService.restricted[player] then
		return { ok = false, err = "Not available where you live." }
	end
	if payload.kind == "pass" and Products.GamePasses[payload.key] then
		data.simPasses = data.simPasses or {}
		data.simPasses[payload.key] = true
		Monetization.passOwned(player, payload.key, true)
		return { ok = true }
	elseif payload.kind == "product" and Products.DevProducts[payload.key] then
		local def = Products.DevProducts[payload.key]
		if def.oneTime and data.starterPack then
			return { ok = false, err = "You already have the Starter Pack." }
		end
		return { ok = Monetization.grantProduct(player, payload.key) }
	end
	return { ok = false, err = "Unknown item." }
end

function Monetization.init()
	MarketplaceService.ProcessReceipt = Monetization.processReceipt
	MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, passId, purchased)
		local key = Products.PassKeyById[passId]
		if purchased and key then
			Monetization.passOwned(player, key, true)
		end
	end)
	DataService.Loaded:Connect(function(player)
		task.spawn(loadPasses, player)
	end)
	Players.PlayerRemoving:Connect(function(player)
		Monetization.passes[player] = nil
		Inventory.vip[player] = nil
	end)
	Progress.giftBonus = function(player: Player): number
		return if Monetization.owns(player, "VIP") then Products.VipGiftBonus else 1
	end
	DataService.addViewExtra(function(player, view)
		local owned = {}
		for key, has in Monetization.passes[player] or {} do
			if has then
				owned[key] = true
			end
		end
		view.passes = owned
		view.isStudio = RunService:IsStudio()
		view.starterPack = (DataService.get(player) or {}).starterPack == true
	end)
	-- the Starter Pack's pick, chosen before buying
	Net.handle("store.starterPick", function(player, payload)
		local data = DataService.get(player)
		local pick = type(payload) == "table" and payload.id or nil
		if not data or not table.find(Products.DevProducts.StarterPack.picks, pick) then
			return { ok = false }
		end
		data.starterPick = pick
		DataService.markDirty(player)
		return { ok = true }
	end)
	Net.handle("shop.simulate", Monetization.simulate)
end

return Monetization
