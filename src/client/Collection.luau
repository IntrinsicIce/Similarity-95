--!strict
-- The collection screen (build prompt 15; handoff 4.7): one tab per kind of
-- item (AURAS, PODIUMS, CLUE STYLES). Items are grouped under rarity
-- headings with LOCKED or ON; the selected item fills the middle with its
-- name, tier and what it looks like; the odds sit on the right (each tier's
-- chance and pity, Regular or Lucky); the roll buttons are at the bottom.
-- Tapping TARGET on an aura raises its chance inside its own tier, shown
-- before and after. Opening plays a reveal that climbs the tiers up to the
-- real result and never past it (Reveal below).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Collectibles = require(Shared:WaitForChild("Collectibles") :: any)
local Crates = require(Shared:WaitForChild("Crates") :: any)
local Net = require(Shared:WaitForChild("Net") :: any)
local Kit = require(script.Parent:WaitForChild("Kit") :: any)
local AuraStage = require(script.Parent:WaitForChild("AuraStage") :: any)

local Collection = {}

local U = Kit.Colors
local player = Players.LocalPlayer
local gui: ScreenGui? = nil
local root: Frame? = nil
local data: any = { coins = 0, gems = 0, inventory = {}, equipped = {}, pity = {}, crateOpens = {} }
local tab = "Aura"
local selected: string? = nil
local crateId = "aura"
local luckView = 1
local listeners: { (string) -> () } = {}
local openListeners: { (string) -> () } = {}
local viewing = false -- VIEW on the aura stage: every panel hidden but the name

Collection.TimeScale = 1 -- (tests speed the reveal up)
Collection.lastResults = nil :: any

local function tierColor(tier: string): Color3
	return Collectibles.TierColors[tier] or U.text
end

local function owned(id: string): boolean
	return data.inventory and data.inventory[id] == true
end

local function worn(item: any): boolean
	return data.equipped and data.equipped[item.category] == item.id
end

function Collection.onClose(fn: (string) -> ())
	table.insert(listeners, fn)
end
Collection.onGetGems = nil :: (() -> ())?

-- From the lobby's showcase: the AURAS tab on this aura (your avatar wears it
-- on the preview stage), with the Gem Crate to roll for it where gems are
-- sold, the Aura Crate where they aren't.
function Collection.openAura(id: string)
	local item = Collectibles.get(id)
	if not item or item.category ~= "Aura" then
		return
	end
	selected = id
	crateId = if data.restricted then "aura" else "gem"
	Collection.open("Aura")
end

function Collection.onOpen(fn: (string) -> ())
	table.insert(openListeners, fn)
end

function Collection.setData(view: any)
	if type(view) ~= "table" then
		return
	end
	data = view
	data.inventory = data.inventory or {}
	data.equipped = data.equipped or {}
	data.pity = data.pity or {}
	data.crateOpens = data.crateOpens or {}
	if root and root.Visible then
		Collection.refresh()
	end
end

function Collection.isOpen(): boolean
	return root ~= nil and (root :: Frame).Visible
end

local function build()
	local g = Instance.new("ScreenGui")
	g.Name = "Hit95Collection"
	g.ResetOnSpawn = false
	g.DisplayOrder = 5
	g.IgnoreGuiInset = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = player:WaitForChild("PlayerGui")
	gui = g
	local back = Kit.new("Frame", {
		Name = "Collection",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(16, 6, 40),
		BackgroundTransparency = 0.12,
		Visible = false,
		Parent = g,
	})
	root = back
	-- a 1280 x 720 design scaled to fit the screen
	local stage = Kit.new("Frame", {
		Name = "Stage",
		Size = UDim2.new(0, 1280, 0, 720),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Parent = back,
	})
	Kit.new("UIScale", { Name = "Fit" }).Parent = stage
end

function Collection.layout(w: number, h: number)
	if not root then
		return
	end
	if w < 320 or h < 240 then
		return -- (a start-up size of a few pixels: keep the last fit)
	end
	local stage = (root :: Frame):FindFirstChild("Stage") :: Frame
	local fit = stage:FindFirstChild("Fit") :: UIScale
	fit.Scale = math.clamp(math.min(w / 1280, h / 720), 0.45, 1.5)
end

local function stageOf(): Frame
	return (root :: Frame):FindFirstChild("Stage") :: Frame
end

-- The list on the left: tier headings, then each item's badge.
local function drawList(stage: Frame)
	local list = Kit.new("ScrollingFrame", {
		Name = "List",
		Size = UDim2.new(0, 270, 0, 560),
		Position = UDim2.new(0, 20, 0, 80),
		BackgroundColor3 = Color3.fromRGB(34, 14, 80),
		BorderSizePixel = 0,
		ScrollBarThickness = 5,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = stage,
	})
	Kit.corner(14).Parent = list
	Kit.new("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = list
	Kit.new("UIPadding", { PaddingTop = UDim.new(0, 8), PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 12) }).Parent =
		list
	local order = 0
	local lastTier = nil
	for _, item in Collectibles.byCategory(tab) do
		if item.rarity ~= lastTier then
			lastTier = item.rarity
			order += 1
			Kit.label({
				Name = "Heading",
				Text = string.upper(item.rarity),
				Size = UDim2.new(1, 0, 0, 22),
				TextColor3 = tierColor(item.rarity),
				LayoutOrder = order,
				MaxText = 18,
				Parent = list,
			})
		end
		order += 1
		local have = owned(item.id)
		local b = Kit.button({
			Name = "Item_" .. item.id,
			Text = "",
			Color = if item.id == selected then Color3.fromRGB(90, 56, 190) else Color3.fromRGB(52, 26, 118),
			Shadow = Color3.fromRGB(24, 10, 60),
			Size = UDim2.new(1, 0, 0, 44),
			LayoutOrder = order,
			Parent = list,
		}, function()
			selected = item.id
			Collection.refresh()
		end)
		local small = Kit.icon(Collection.iconFor(item), {
			Size = UDim2.new(0, 40, 0, 40),
			Position = UDim2.new(0, 10, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			ZIndex = 4,
			Parent = b,
		})
		Kit.setIconLocked(small, not have)
		Kit.label({
			Text = item.name,
			Size = UDim2.new(0.68, -44, 0.62, 0),
			Position = UDim2.new(0, 54, 0.19, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = if have then U.text else Color3.fromRGB(160, 150, 190),
			MaxText = 20,
			ZIndex = 3,
			Parent = b,
		})
		local chip = if worn(item) then "ON" elseif have then "" else "LOCKED"
		if data.auraTarget == item.id then
			chip = "TARGET"
		end
		if chip ~= "" then
			local c = Kit.label({
				Name = "Chip",
				Text = chip,
				Size = UDim2.new(0, 64, 0, 18),
				Position = UDim2.new(1, -8, 0.5, 0),
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundTransparency = 0,
				BackgroundColor3 = if chip == "ON"
					then U.green
					elseif chip == "TARGET" then U.gold
					else Color3.fromRGB(110, 100, 140),
				TextColor3 = U.ink,
				Stroke = 0,
				ZIndex = 3,
				Parent = b,
			})
			Kit.corner(6).Parent = c
		end
		local strip = Kit.new("Frame", {
			Size = UDim2.new(0, 5, 1, -10),
			Position = UDim2.new(0, 2, 0, 5),
			BackgroundColor3 = tierColor(item.rarity),
			BorderSizePixel = 0,
			ZIndex = 3,
			Parent = b,
		})
		Kit.corner(3).Parent = strip
	end
end

-- Each item's own icon (tools/icons3d: auras.js, podiums.js, clues.js).
Collection.IconPrefix = { Aura = "aura_", Podium = "podium_", ClueStyle = "clue_" }
function Collection.iconFor(item: any): string
	return (Collection.IconPrefix[item.category] or "") .. item.id
end

-- The middle: the selected item.
local function drawItem(stage: Frame)
	local item = Collectibles.get(selected)
	if not item then
		return
	end
	local box = Kit.new("Frame", {
		Name = "Preview",
		Size = UDim2.new(0, 620, 0, 420),
		Position = UDim2.new(0.5, 0, 0, 80),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Parent = stage,
	})
	Kit.label({
		Name = "ItemName",
		Text = string.upper(item.name),
		Size = UDim2.new(1, 0, 0, 60),
		TextColor3 = tierColor(item.rarity),
		MaxText = 56,
		Stroke = 4,
		Parent = box,
	})
	Kit.label({
		Name = "Tier",
		Text = string.upper(item.rarity) .. " · " .. (Collectibles.TabNames[item.category] or ""),
		Size = UDim2.new(1, 0, 0, 26),
		Position = UDim2.new(0, 0, 0, 60),
		TextColor3 = U.muted,
		MaxText = 22,
		Parent = box,
	})
	-- auras: your own avatar wears it on the stage behind the screen
	-- (AuraStage), so the middle is left open for it
	local onStage = item.category == "Aura"
	if onStage then
		if not owned(item.id) then
			local lock = Kit.label({
				Name = "LockedChip",
				Text = "LOCKED",
				Size = UDim2.new(0, 110, 0, 24),
				Position = UDim2.new(0.5, 0, 0, 148),
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundTransparency = 0,
				BackgroundColor3 = Color3.fromRGB(110, 100, 140),
				TextColor3 = U.ink,
				Stroke = 0,
				Parent = box,
			})
			Kit.corner(8).Parent = lock
		end
	else
		-- the item's emblem: its own icon in a ring of its tier's colour (grey
		-- with a LOCKED tag until owned)
		local emblem = Kit.new("Frame", {
			Name = "Emblem",
			Size = UDim2.new(0, 180, 0, 180),
			Position = UDim2.new(0.5, 0, 0, 100),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = Color3.fromRGB(40, 18, 96),
			Parent = box,
		})
		Kit.corner(90).Parent = emblem
		Kit.stroke(tierColor(item.rarity), 8, true).Parent = emblem
		local big = Kit.icon(Collection.iconFor(item), {
			Size = UDim2.new(1.05, 0, 1.05, 0),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			ZIndex = 3,
			Parent = emblem,
		})
		Kit.setIconLocked(big, not owned(item.id))
		if not owned(item.id) then
			local lock = Kit.label({
				Text = "LOCKED",
				Size = UDim2.new(0, 110, 0, 26),
				Position = UDim2.new(0.5, 0, 1, 6),
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundTransparency = 0,
				BackgroundColor3 = Color3.fromRGB(110, 100, 140),
				TextColor3 = U.ink,
				Stroke = 0,
				Parent = emblem,
			})
			Kit.corner(8).Parent = lock
		end
	end
	local lines = {}
	if item.category == "Aura" then
		table.insert(lines, string.upper(item.look))
		table.insert(lines, "FLARE: " .. string.upper(item.flare))
	elseif item.category == "Podium" then
		table.insert(lines, string.upper(item.look))
		if item.signature then
			table.insert(lines, "SIGNATURE: " .. string.upper(item.signature))
		end
	else
		table.insert(lines, string.upper(item.fly))
		table.insert(lines, string.upper(item.burst))
	end
	for i, line in lines do
		Kit.label({
			Text = line,
			FontFace = Kit.BodyHeavy,
			Size = UDim2.new(0.9, 0, 0, if onStage then 24 else 28),
			Position = UDim2.new(0.5, 0, 0, if onStage then 88 + (i - 1) * 28 else 300 + (i - 1) * 32),
			AnchorPoint = Vector2.new(0.5, 0),
			MaxText = 22,
			Parent = box,
		})
	end
	-- the pills: equip / take off, target
	local pills = {}
	if owned(item.id) and not worn(item) then
		table.insert(pills, {
			"EQUIP",
			function()
				Net.invoke("inv.equip", { id = item.id })
			end,
		})
	elseif worn(item) and item.category == "Aura" then
		table.insert(pills, {
			"TAKE OFF",
			function()
				Net.invoke("inv.equip", { id = "", category = "Aura" })
			end,
		})
	end
	if not owned(item.id) and game:GetService("RunService"):IsStudio() then
		-- Studio only: wear anything to try it (podium skins and clue styles
		-- show in your next game; the server refuses this in the live game)
		table.insert(pills, {
			"TRY ON",
			function()
				Net.invoke("test.give", { id = item.id })
			end,
		})
	end
	if Crates.canTarget(crateId, item.id) then
		local on = data.auraTarget == item.id
		table.insert(pills, {
			if on then "UNTARGET" else "TARGET",
			function()
				Net.invoke("crate.target", { id = if on then "" else item.id })
				data.auraTarget = if on then "" else item.id
				Collection.refresh()
			end,
		})
	end
	if onStage then
		table.insert(pills, {
			"FLARE",
			function()
				AuraStage.flare()
			end,
		})
		table.insert(pills, {
			"VIEW",
			function()
				viewing = true
				AuraStage.setOrbit(true)
				Collection.refresh()
			end,
		})
	end
	for i, p in pills do
		Kit.button({
			Name = "Pill_" .. p[1],
			Text = p[1],
			Color = if p[1] == "TARGET" or p[1] == "UNTARGET" then U.gold else U.green,
			Size = UDim2.new(0, 124, 0, 34),
			Position = UDim2.new(0.5, (i - (#pills + 1) / 2) * 134, 0, if onStage then 180 else 380),
			AnchorPoint = Vector2.new(0.5, 0),
			Parent = box,
		}, p[2])
	end
end

-- The right: crate choice, Regular / Lucky, each tier's chance and pity.
local function drawOdds(stage: Frame)
	local panel = Kit.new("Frame", {
		Name = "Odds",
		Size = UDim2.new(0, 280, 0, 560),
		Position = UDim2.new(1, -20, 0, 80),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = Color3.fromRGB(34, 14, 80),
		Parent = stage,
	})
	Kit.corner(14).Parent = panel
	local crates = {}
	for _, c in Crates.forTab(tab) do
		if not (Crates.isPaidRandom(c.id) and data.restricted) then
			table.insert(crates, c)
		end
	end
	for i, c in crates do
		Kit.button({
			Name = "Crate_" .. c.id,
			Text = string.upper(c.name),
			Color = if c.id == crateId then U.pink else Color3.fromRGB(70, 44, 140),
			Size = UDim2.new(1 / #crates, -8, 0, 34),
			Position = UDim2.new((i - 1) / #crates, 4, 0, 8),
			Parent = panel,
		}, function()
			crateId = c.id
			Collection.refresh()
		end)
	end
	for i, l in { 1, 2 } do
		Kit.button({
			Name = "Luck_" .. l,
			Text = if l == 1 then "REGULAR" else "LUCKY",
			Color = if luckView == l then U.green else Color3.fromRGB(70, 44, 140),
			Size = UDim2.new(0.5, -8, 0, 28),
			Position = UDim2.new((i - 1) * 0.5, 4, 0, 48),
			Parent = panel,
		}, function()
			luckView = l
			Collection.refresh()
		end)
	end
	local pity = data.pity[crateId] or {}
	local target = if Crates.canTarget(crateId, data.auraTarget) then data.auraTarget else nil
	for i, t in Crates.odds(crateId, luckView, 1, target) do
		local y = 84 + (i - 1) * 40
		local banner = Kit.new("Frame", {
			Name = "Tier_" .. t.tier,
			Size = UDim2.new(1, -12, 0, 34),
			Position = UDim2.new(0, 6, 0, y),
			BackgroundColor3 = tierColor(t.tier),
			Parent = panel,
		})
		Kit.corner(8).Parent = banner
		Kit.label({
			Text = string.upper(t.tier),
			Size = UDim2.new(0.55, 0, 0.62, 0),
			Position = UDim2.new(0, 8, 0, 2),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = U.ink,
			Stroke = 0,
			MaxText = 15,
			Parent = banner,
		})
		Kit.label({
			Text = Crates.percent(t.chance),
			Size = UDim2.new(0.4, 0, 0.62, 0),
			Position = UDim2.new(1, -8, 0, 2),
			AnchorPoint = Vector2.new(1, 0),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = U.ink,
			Stroke = 0,
			MaxText = 15,
			Parent = banner,
		})
		local at = Crates.pityAt(crateId, t.tier)
		if at then
			local count = pity[tostring(Collectibles.rank(t.tier))] or 0
			Kit.label({
				Name = "Pity",
				Text = string.format("PITY %d/%d", count, at),
				FontFace = Kit.BodyHeavy,
				Size = UDim2.new(1, -16, 0.34, 0),
				Position = UDim2.new(0, 8, 1, -1),
				AnchorPoint = Vector2.new(0, 1),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = U.ink,
				Stroke = false,
				MaxText = 11,
				Parent = banner,
			})
		end
	end
end

-- The bottom: what you own, the target line and the roll buttons.
local function drawBottom(stage: Frame)
	local crate = Crates.ById[crateId]
	local unit = if crate.currency == "gems" then "GEMS" else "COINS"
	Kit.label({
		Name = "Wallet",
		Text = string.format("YOU OWN  %d COINS  ·  %d GEMS", data.coins or 0, data.gems or 0),
		Size = UDim2.new(0, 380, 0, 28),
		Position = UDim2.new(1, -170, 0, 26),
		AnchorPoint = Vector2.new(1, 0),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = U.gold,
		MaxText = 20,
		Parent = stage,
	})
	local target = if Crates.canTarget(crateId, data.auraTarget) then data.auraTarget else nil
	if target then
		local before, after, mult = Crates.targetChange(crateId, target, luckView)
		Kit.label({
			Name = "TargetLine",
			Text = string.format(
				"TARGETING: %s  %s -> %s (x%.1f)",
				string.upper(Collectibles.get(target).name),
				Crates.percent(before),
				Crates.percent(after),
				mult
			),
			Size = UDim2.new(0, 620, 0, 26),
			Position = UDim2.new(0.5, 0, 0, 548),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = U.gold,
			MaxText = 20,
			Parent = stage,
		})
	end
	-- not enough gems for the Gem Crate: GET GEMS goes to the store (where
	-- gems are sold; never where paid random items aren't allowed)
	if crate.currency == "gems" and (data.gems or 0) < Crates.cost(crateId, 1) and not data.restricted then
		Kit.button({
			Name = "GetGems",
			Icon = "gem",
			Text = "GET GEMS",
			Color = U.pink,
			Shadow = Color3.fromRGB(176, 40, 110),
			Size = UDim2.new(0, 220, 0, 44),
			Position = UDim2.new(0.5, 0, 0, if target then 500 else 536),
			AnchorPoint = Vector2.new(0.5, 0),
			Parent = stage,
		}, function()
			Collection.close()
			if Collection.onGetGems then
				Collection.onGetGems()
			end
		end)
	end
	for i, n in { 1, Crates.MultiOpenCount } do
		Kit.button({
			Name = "Roll" .. n,
			Icon = "crate_" .. crateId,
			Text = string.format("ROLL x%d · %d %s", n, Crates.cost(crateId, n), unit),
			Color = if n == 1 then U.button else U.pink,
			Size = UDim2.new(0, 280, 0, 58),
			Position = UDim2.new(0.5, (i - 1.5) * 300, 0, 590),
			AnchorPoint = Vector2.new(0.5, 0),
			Parent = stage,
		}, function()
			Collection.roll(n)
		end)
	end
end

local function drawTabs(stage: Frame)
	for i, cat in Collectibles.Categories do
		Kit.button({
			Name = "Tab_" .. cat,
			Text = Collectibles.TabNames[cat],
			Color = if cat == tab then U.gold else Color3.fromRGB(70, 44, 140),
			Size = UDim2.new(0, 150, 0, 40),
			Position = UDim2.new(0, 20 + (i - 1) * 158, 0, 20),
			Parent = stage,
		}, function()
			Collection.open(cat)
		end)
	end
	Kit.button({
		Name = "CloseCollection",
		Text = "CLOSE",
		Color = U.disabled,
		Size = UDim2.new(0, 130, 0, 40),
		Position = UDim2.new(1, -20, 0, 20),
		AnchorPoint = Vector2.new(1, 0),
		Parent = stage,
	}, function()
		Collection.close()
	end)
end

function Collection.refresh()
	if not root then
		return
	end
	local stage = stageOf()
	local oldList = stage:FindFirstChild("List")
	local savedScroll = if oldList and oldList:IsA("ScrollingFrame") then oldList.CanvasPosition else nil
	for _, c in stage:GetChildren() do
		if c:IsA("GuiObject") and c.Name ~= "Reveal" then
			c:Destroy()
		end
	end
	local onStage = tab == "Aura" and selected ~= nil
	(root :: Frame).BackgroundTransparency = if onStage then 1 else 0.12
	if onStage then
		AuraStage.show(selected :: string)
	else
		viewing = false
		AuraStage.hide()
	end
	if onStage and viewing then
		-- VIEW: the camera circles you; only the name and BACK stay
		local item = Collectibles.get(selected)
		Kit.label({
			Name = "ViewName",
			Text = string.upper(item and item.name or ""),
			Size = UDim2.new(0, 620, 0, 56),
			Position = UDim2.new(0.5, 0, 0, 24),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = tierColor(item and item.rarity or "Common"),
			MaxText = 52,
			Stroke = 4,
			Parent = stage,
		})
		Kit.button({
			Name = "ViewBack",
			Text = "BACK",
			Color = U.disabled,
			Size = UDim2.new(0, 150, 0, 44),
			Position = UDim2.new(0.5, -80, 1, -30),
			AnchorPoint = Vector2.new(0.5, 1),
			Parent = stage,
		}, function()
			viewing = false
			AuraStage.setOrbit(false)
			Collection.refresh()
		end)
		Kit.button({
			Name = "ViewFlare",
			Text = "FLARE",
			Color = Color3.fromRGB(255, 106, 31),
			Shadow = Color3.fromRGB(180, 60, 10),
			Size = UDim2.new(0, 150, 0, 44),
			Position = UDim2.new(0.5, 80, 1, -30),
			AnchorPoint = Vector2.new(0.5, 1),
			Parent = stage,
		}, function()
			AuraStage.flare()
		end)
		return
	end
	drawTabs(stage)
	drawList(stage)
	if savedScroll then
		local newList = stage:FindFirstChild("List")
		if newList and newList:IsA("ScrollingFrame") then
			newList.CanvasPosition = savedScroll
		end
	end
	drawItem(stage)
	drawOdds(stage)
	drawBottom(stage)
end

function Collection.open(category: string?)
	if not gui then
		build()
	end
	tab = category or tab
	local first = Collectibles.byCategory(tab)[1]
	local current = Collectibles.get(selected)
	if not current or current.category ~= tab then
		selected = first and first.id
	end
	local crates = Crates.forTab(tab)
	if not table.find(Crates.ById[crateId].tabs, tab) then
		crateId = crates[1].id
	end
	(root :: Frame).Visible = true
	local cam = workspace.CurrentCamera
	if cam then
		Collection.layout(cam.ViewportSize.X, cam.ViewportSize.Y)
	end
	Kit.sound("pop")
	viewing = false
	Collection.refresh()
	for _, fn in openListeners do
		task.spawn(fn, tab)
	end
end

function Collection.close()
	if root then
		(root :: Frame).Visible = false
	end
	viewing = false
	AuraStage.hide()
	for _, fn in listeners do
		task.spawn(fn, tab)
	end
end

-- Opening: ask the server, then play the reveal.
function Collection.roll(count: number)
	local r = Net.invoke("crate.open", { crate = crateId, count = count, target = data.auraTarget })
	if not r or not r.ok then
		local msg = (r and r.err) or "That didn't work."
		local stage = stageOf()
		local old = stage:FindFirstChild("RollError")
		if old then
			old:Destroy()
		end
		local l = Kit.label({
			Name = "RollError",
			Text = string.upper(msg),
			Size = UDim2.new(0, 620, 0, 26),
			Position = UDim2.new(0.5, 0, 0, 520),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = Color3.fromRGB(255, 120, 140),
			MaxText = 20,
			Parent = stage,
		})
		task.delay(3, function()
			if l.Parent then
				l:Destroy()
			end
		end)
		return
	end
	Collection.lastResults = r.results
	Collection.reveal(r.results, count)
end

-- The reveal: one gate per tier lights up in turn, slowing as it climbs, up
-- to the real result's tier and never past it; then the card (or ten).
-- SKIP jumps to the cards; OK closes; ROLL AGAIN rolls the same again.
function Collection.reveal(results: { any }, count: number)
	local stage = stageOf()
	local old = stage:FindFirstChild("Reveal")
	if old then
		old:Destroy()
	end
	local cover = Kit.new("Frame", {
		Name = "Reveal",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(10, 4, 26),
		BackgroundTransparency = 0.05,
		ZIndex = 50,
		Parent = stage,
	})
	-- the best tier among the results decides how far the gates climb
	local best = 1
	for _, res in results do
		best = math.max(best, Collectibles.rank(res.tier))
	end
	local gates = {}
	local n = #Collectibles.Tiers
	for i, tier in Collectibles.Tiers do
		local g = Kit.new("Frame", {
			Name = "Gate_" .. tier,
			Size = UDim2.new(0, 112, 0, 112),
			Position = UDim2.new(0.5, (i - (n + 1) / 2) * 124, 0, 220),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = Color3.fromRGB(40, 24, 80),
			ZIndex = 51,
			Parent = cover,
		})
		Kit.corner(16).Parent = g
		Kit.label({
			Text = string.upper(tier),
			Size = UDim2.new(1, -8, 0.4, 0),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			TextColor3 = Color3.fromRGB(120, 110, 150),
			MaxText = 18,
			ZIndex = 52,
			Parent = g,
		})
		table.insert(gates, g)
	end
	local skipped = false
	local function showCards()
		if cover:FindFirstChild("Cards") then
			return
		end
		local cards = Kit.new("Frame", {
			Name = "Cards",
			Size = UDim2.new(1, 0, 0, 300),
			Position = UDim2.new(0, 0, 0, 360),
			BackgroundTransparency = 1,
			ZIndex = 53,
			Parent = cover,
		})
		local per = math.min(#results, 5)
		for i, res in results do
			local item = Collectibles.get(res.id)
			local row = math.floor((i - 1) / per)
			local col = (i - 1) % per
			local card = Kit.new("Frame", {
				Name = "Card",
				Size = UDim2.new(0, 220, 0, 120),
				Position = UDim2.new(0.5, (col - (per - 1) / 2) * 232, 0, row * 132),
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundColor3 = Color3.fromRGB(40, 18, 96),
				ZIndex = 54,
				Parent = cards,
			})
			card:SetAttribute("Item", res.id)
			Kit.corner(14).Parent = card
			Kit.stroke(tierColor(res.tier), 4, true).Parent = card
			Kit.label({
				Text = string.upper(item and item.name or res.id),
				Size = UDim2.new(1, -12, 0, 40),
				Position = UDim2.new(0.5, 0, 0, 8),
				AnchorPoint = Vector2.new(0.5, 0),
				TextColor3 = tierColor(res.tier),
				MaxText = 28,
				ZIndex = 55,
				Parent = card,
			})
			Kit.label({
				Text = string.upper(res.tier),
				Size = UDim2.new(1, -12, 0, 24),
				Position = UDim2.new(0.5, 0, 0, 50),
				AnchorPoint = Vector2.new(0.5, 0),
				TextColor3 = U.muted,
				MaxText = 18,
				ZIndex = 55,
				Parent = card,
			})
			Kit.label({
				Name = "Status",
				Text = if res.new then "NEW!" else string.format("DUPLICATE +%d COINS", res.refund or 0),
				Size = UDim2.new(1, -12, 0, 24),
				Position = UDim2.new(0.5, 0, 0, 82),
				AnchorPoint = Vector2.new(0.5, 0),
				TextColor3 = if res.new then U.gold else U.text,
				MaxText = 18,
				ZIndex = 55,
				Parent = card,
			})
		end
		Kit.button({
			Name = "RevealOk",
			Text = "OK",
			Color = U.green,
			Size = UDim2.new(0, 180, 0, 50),
			Position = UDim2.new(0.5, -100, 1, -70),
			AnchorPoint = Vector2.new(0.5, 0),
			ZIndex = 56,
			Parent = cover,
		}, function()
			cover:Destroy()
			Collection.refresh()
		end)
		Kit.button({
			Name = "RollAgain",
			Text = "ROLL AGAIN",
			Color = U.pink,
			Size = UDim2.new(0, 180, 0, 50),
			Position = UDim2.new(0.5, 100, 1, -70),
			AnchorPoint = Vector2.new(0.5, 0),
			ZIndex = 56,
			Parent = cover,
		}, function()
			cover:Destroy()
			Collection.roll(count)
		end)
		if best >= Collectibles.rank("Legendary") then
			Kit.sound("jackpot")
		else
			Kit.sound("correct")
		end
	end
	Kit.button({
		Name = "Skip",
		Text = "SKIP",
		Color = U.disabled,
		Size = UDim2.new(0, 120, 0, 40),
		Position = UDim2.new(1, -20, 0, 20),
		AnchorPoint = Vector2.new(1, 0),
		ZIndex = 56,
		Parent = cover,
	}, function()
		skipped = true
		for i = 1, best do
			gates[i].BackgroundColor3 = tierColor(Collectibles.Tiers[i])
		end
		showCards()
	end)
	task.spawn(function()
		-- light the gates one by one, never past the real result
		for i = 1, best do
			if skipped or not cover.Parent then
				return
			end
			gates[i].BackgroundColor3 = tierColor(Collectibles.Tiers[i])
			gates[i]:SetAttribute("Lit", true)
			Kit.sound("click", { pitch = 0.8 + i * 0.08 })
			task.wait((0.18 + 0.07 * i) * Collection.TimeScale)
		end
		if not skipped and cover.Parent then
			showCards()
		end
	end)
end

return Collection
