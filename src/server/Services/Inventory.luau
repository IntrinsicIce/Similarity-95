--!strict
-- What a player owns and wears (auras, podium skins, clue styles). From
-- Delivery Chaos's Inventory (code only).
--   * Everyone owns the starters (Collectibles.Starters) and wears them until
--     they equip something else; no aura is worn until one is equipped.
--   * grant() adds an item; a duplicate refunds coins (Collectibles.DupeRefund).
--   * equip() only takes items you own ("" for an aura takes it off).
--   * spend() takes coins or gems, never below zero.
-- Data: inventory[id] = true, equipped[category] = id.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Titles = require(Shared:WaitForChild("Titles") :: any)
local Collectibles = require(Shared:WaitForChild("Collectibles") :: any)
local Net = require(Shared:WaitForChild("Net") :: any)

local DataService = require(script.Parent:WaitForChild("DataService") :: any)

local Inventory = {}

local function fill(data: any)
	data.inventory = data.inventory or {}
	data.equipped = data.equipped or {}
	for _, category in Collectibles.Categories do
		local starter = Collectibles.Starters[category]
		if starter then
			data.inventory[starter] = true
		end
		local worn = Collectibles.get(data.equipped[category])
		if worn and (worn.category ~= category or not data.inventory[worn.id]) then
			worn = nil
		end
		if not worn then
			data.equipped[category] = starter
		end
	end
end
Inventory.fill = fill

function Inventory.owns(player: Player, id: string): boolean
	local data = DataService.get(player)
	if data then
		fill(data)
	end
	return data ~= nil and data.inventory[id] == true
end

-- The id a player wears in a category (the starter, or nil for no aura).
function Inventory.equipped(player: Player, category: string): string?
	local data = DataService.get(player)
	if data then
		fill(data)
	end
	local id = data and data.equipped and data.equipped[category]
	return if Collectibles.get(id) then id else Collectibles.Starters[category]
end

-- Adds an item. Returns (isNew, refund).
function Inventory.grant(player: Player, id: string): (boolean, number)
	local data = DataService.get(player)
	local item = Collectibles.get(id)
	if not data or not item then
		return false, 0
	end
	fill(data)
	local isNew = not data.inventory[id]
	data.inventory[id] = true
	local refund = 0
	if not isNew then
		refund = Collectibles.DupeRefund[item.rarity] or 0
		data.coins = (data.coins or 0) + refund
	end
	DataService.markDirty(player)
	return isNew, refund
end

-- Puts what's equipped on the character, where every client reads it.
-- VIP pass owners (set by Monetization; the gold tag over the head).
Inventory.vip = {} :: { [Player]: boolean }

function Inventory.dress(player: Player)
	local char = player.Character
	if not char or not DataService.get(player) then
		return
	end
	char:SetAttribute("Aura", Inventory.equipped(player, "Aura") or "")
	char:SetAttribute("Podium", Inventory.equipped(player, "Podium") or "")
	char:SetAttribute("ClueStyle", Inventory.equipped(player, "ClueStyle") or "")
	-- the VIP pass's gold nameplate tag (Monetization sets Inventory.vip)
	local head0 = char:FindFirstChild("Head")
	if head0 then
		local vipTag = head0:FindFirstChild("VipTag")
		if Inventory.vip[player] and not vipTag then
			vipTag = Instance.new("BillboardGui")
			vipTag.Name = "VipTag"
			vipTag.Size = UDim2.new(0, 70, 0, 26)
			vipTag.StudsOffset = Vector3.new(0, 4, 0)
			vipTag.MaxDistance = 60
			local label = Instance.new("TextLabel")
			label.Name = "Text"
			label.Size = UDim2.new(1, 0, 1, 0)
			label.BackgroundColor3 = Color3.fromRGB(255, 207, 74)
			label.TextScaled = true
			label.Text = "VIP"
			label.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Heavy)
			label.TextColor3 = Color3.fromRGB(42, 15, 92)
			local corner = Instance.new("UICorner")
			corner.CornerRadius = UDim.new(0.5, 0)
			corner.Parent = label
			label.Parent = vipTag
			vipTag.Parent = head0
		elseif not Inventory.vip[player] and vipTag then
			vipTag:Destroy()
		end
	end
	-- the worn title over the head (a preset from shared/Titles)
	local data = DataService.get(player)
	local t = data and data.title and Titles.ById[data.title]
	char:SetAttribute("Title", if t then t.name else "")
	local head = char:FindFirstChild("Head")
	if head then
		local tag = head:FindFirstChild("TitleTag")
		if not t then
			if tag then
				tag:Destroy()
			end
		else
			if not tag then
				tag = Instance.new("BillboardGui")
				tag.Name = "TitleTag"
				tag.Size = UDim2.new(0, 200, 0, 26)
				tag.StudsOffset = Vector3.new(0, 2.6, 0)
				tag.MaxDistance = 60
				tag.AlwaysOnTop = false
				local label = Instance.new("TextLabel")
				label.Name = "Text"
				label.Size = UDim2.new(1, 0, 1, 0)
				label.BackgroundTransparency = 1
				label.TextScaled = true
				label.FontFace = Font.new("rbxasset://fonts/families/Nunito.json", Enum.FontWeight.Heavy)
				label.TextColor3 = Color3.fromRGB(255, 95, 174)
				label.TextStrokeTransparency = 0.2
				label.TextStrokeColor3 = Color3.fromRGB(42, 15, 92)
				label.Parent = tag
				tag.Parent = head
			end
			(tag:FindFirstChild("Text") :: TextLabel).Text = t.name
		end
	end
end

function Inventory.equip(player: Player, id: string, category: string?): (boolean, string?)
	local data = DataService.get(player)
	if not data then
		return false, "Still loading."
	end
	fill(data)
	if id == "" and category == "Aura" then
		data.equipped.Aura = nil
	else
		local item = Collectibles.get(id)
		if not item then
			return false, "Unknown item."
		end
		if not data.inventory[id] then
			return false, "You don't own that yet."
		end
		data.equipped[item.category] = id
	end
	DataService.markDirty(player)
	Inventory.dress(player)
	return true
end

function Inventory.spend(player: Player, currency: string, amount: number): boolean
	local data = DataService.get(player)
	if not data or (currency ~= "coins" and currency ~= "gems") or amount < 0 then
		return false
	end
	if (data[currency] or 0) < amount then
		return false
	end
	data[currency] -= amount
	DataService.markDirty(player)
	return true
end

function Inventory.init()
	DataService.Loaded:Connect(function(player, data)
		fill(data)
		Inventory.dress(player)
	end)
	local function hook(player: Player)
		player.CharacterAdded:Connect(function()
			Inventory.dress(player)
		end)
		-- a save that finished loading before this ran
		local data = DataService.get(player)
		if data then
			fill(data)
			Inventory.dress(player)
		end
	end
	Players.PlayerAdded:Connect(hook)
	for _, p in Players:GetPlayers() do
		hook(p)
	end
	Net.handle("inv.equip", function(player, payload)
		if type(payload) ~= "table" or type(payload.id) ~= "string" then
			return { ok = false, err = "Bad request." }
		end
		local ok, err = Inventory.equip(player, payload.id, payload.category)
		return { ok = ok, err = err }
	end)
end

return Inventory
