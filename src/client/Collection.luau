--!strict
-- The collection screen & cinematic Gacha Summon experience (Showtime 2.0):
-- one tab per kind of item (AURAS, PODIUMS, CLUE STYLES). Sleek translucent
-- cosmos-glass sidebars leave the 3D Aura Stage open in the middle; color-coded
-- action pills sit cleanly clear of wings/orbs; visual pity progress bars track
-- every Legendary+ tier; rolling plays a multi-phase cinematic summon (3D crate
-- core climbing the 9-tier Ascension Ladder, cosmic impact flash & starlight
-- burst, Hero Spotlight with live 3D aura flare for big pulls, and a trading-
-- card haul grid with 3D icons, tier halos, and quick-equip).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Collectibles = require(Shared:WaitForChild("Collectibles") :: any)
local Crates = require(Shared:WaitForChild("Crates") :: any)
local Net = require(Shared:WaitForChild("Net") :: any)
local TexIds = require(Shared:WaitForChild("TexIds") :: any)
local Kit = require(script.Parent:WaitForChild("Kit") :: any)
local Sfx = require(script.Parent:WaitForChild("Sfx") :: any)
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

local function texUrl(name: string): string
	local id = TexIds[name]
	return if id then "rbxassetid://" .. tostring(id) else ""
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
		BackgroundColor3 = Color3.fromRGB(14, 5, 36),
		BackgroundTransparency = 0.1,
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

-- The sleek glass roster on the left: stylized tier dividers & glowing cards.
local function drawList(stage: Frame)
	local shell = Kit.glassCard({
		Name = "ListShell",
		Size = UDim2.new(0, 276, 0, 566),
		Position = UDim2.new(0, 18, 0, 76),
		BackgroundColor3 = Color3.fromRGB(22, 10, 56),
		BackgroundTransparency = 0.16,
		Parent = stage,
	}, Color3.fromRGB(150, 110, 255), 2.5)
	local list = Kit.new("ScrollingFrame", {
		Name = "List",
		Size = UDim2.new(1, -6, 1, -10),
		Position = UDim2.new(0, 3, 0, 5),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 5,
		ScrollBarImageColor3 = Color3.fromRGB(185, 145, 255),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Parent = shell,
	})
	Kit.new("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = list
	Kit.new("UIPadding", {
		PaddingTop = UDim.new(0, 6),
		PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 6),
		PaddingRight = UDim.new(0, 10),
	}).Parent =
		list
	local order = 0
	local lastTier = nil
	for _, item in Collectibles.byCategory(tab) do
		local tCol = tierColor(item.rarity)
		if item.rarity ~= lastTier then
			lastTier = item.rarity
			order += 1
			local hdr = Kit.new("Frame", {
				Name = "Heading",
				Size = UDim2.new(1, 0, 0, 24),
				BackgroundTransparency = 1,
				LayoutOrder = order,
				Parent = list,
			})
			Kit.new("Frame", {
				Size = UDim2.new(0.2, 0, 0, 2),
				Position = UDim2.new(0, 4, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				BackgroundColor3 = tCol,
				BackgroundTransparency = 0.35,
				BorderSizePixel = 0,
				Parent = hdr,
			})
			Kit.new("Frame", {
				Size = UDim2.new(0.2, 0, 0, 2),
				Position = UDim2.new(1, -4, 0.5, 0),
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundColor3 = tCol,
				BackgroundTransparency = 0.35,
				BorderSizePixel = 0,
				Parent = hdr,
			})
			Kit.label({
				Name = "HeadingText",
				Text = string.upper(item.rarity),
				Size = UDim2.new(0.58, 0, 1, 0),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				AnchorPoint = Vector2.new(0.5, 0.5),
				TextColor3 = tCol,
				MaxText = 16,
				Parent = hdr,
			})
		end
		order += 1
		local have = owned(item.id)
		local isSel = item.id == selected
		local baseCol = if isSel then tCol:Lerp(Color3.fromRGB(64, 34, 146), 0.55) else Color3.fromRGB(40, 20, 94)
		local b = Kit.button({
			Name = "Item_" .. item.id,
			Text = "",
			Color = baseCol,
			Shadow = if isSel then tCol:Lerp(Color3.fromRGB(24, 10, 62), 0.72) else Color3.fromRGB(20, 8, 52),
			Size = UDim2.new(1, 0, 0, 48),
			LayoutOrder = order,
			Parent = list,
		}, function()
			selected = item.id
			Collection.refresh()
		end)
		if isSel then
			local st = b:FindFirstChildOfClass("UIStroke")
			if st then
				st.Color = tCol
				st.Thickness = 3
			end
		end
		local small = Kit.icon(Collection.iconFor(item), {
			Size = UDim2.new(0, 42, 0, 42),
			Position = UDim2.new(0, 11, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			ZIndex = 4,
			Parent = b,
		})
		Kit.setIconLocked(small, not have)
		Kit.label({
			Text = item.name,
			Size = UDim2.new(0.66, -42, 0.62, 0),
			Position = UDim2.new(0, 56, 0.19, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = if isSel then Color3.new(1, 1, 1) elseif have then U.text else Color3.fromRGB(165, 155, 200),
			MaxText = 19,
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
				Size = UDim2.new(0, 62, 0, 20),
				Position = UDim2.new(1, -8, 0.5, 0),
				AnchorPoint = Vector2.new(1, 0.5),
				BackgroundTransparency = 0,
				BackgroundColor3 = if chip == "ON"
					then U.green
					elseif chip == "TARGET" then U.gold
					else Color3.fromRGB(92, 82, 128),
				TextColor3 = if chip == "LOCKED" then Color3.fromRGB(225, 220, 245) else U.ink,
				Stroke = 0,
				MaxText = 12,
				ZIndex = 3,
				Parent = b,
			})
			Kit.corner(8).Parent = c
		end
		local strip = Kit.new("Frame", {
			Size = UDim2.new(0, 5, 1, -12),
			Position = UDim2.new(0, 3, 0, 6),
			BackgroundColor3 = tCol,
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

-- The middle: hero showcase header & color-coded stage controls.
local function drawItem(stage: Frame)
	local item = Collectibles.get(selected)
	if not item then
		return
	end
	local tCol = tierColor(item.rarity)
	local box = Kit.new("Frame", {
		Name = "Preview",
		Size = UDim2.new(0, 620, 0, 420),
		Position = UDim2.new(0.5, 0, 0, 74),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		Parent = stage,
	})
	Kit.label({
		Name = "ItemName",
		Text = string.upper(item.name),
		Size = UDim2.new(1, 0, 0, 52),
		TextColor3 = tCol,
		MaxText = 50,
		Stroke = 4,
		Parent = box,
	})
	-- Glowing rarity badge pill under the item name
	local tierPill = Kit.new("Frame", {
		Name = "TierPill",
		Size = UDim2.new(0, 220, 0, 24),
		Position = UDim2.new(0.5, 0, 0, 54),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = tCol:Lerp(Color3.fromRGB(22, 10, 56), 0.72),
		BackgroundTransparency = 0.1,
		BorderSizePixel = 0,
		Parent = box,
	})
	Kit.corner(12).Parent = tierPill
	Kit.stroke(tCol, 2, true).Parent = tierPill
	Kit.label({
		Name = "Tier",
		Text = string.upper(item.rarity) .. " · " .. (Collectibles.TabNames[item.category] or ""),
		Size = UDim2.new(1, -16, 1, -2),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		TextColor3 = Color3.new(1, 1, 1),
		Stroke = 2,
		MaxText = 16,
		Parent = tierPill,
	})

	local onStage = item.category == "Aura"
	if onStage then
		if not owned(item.id) then
			local lock = Kit.label({
				Name = "LockedChip",
				Text = "LOCKED",
				Size = UDim2.new(0, 106, 0, 22),
				Position = UDim2.new(0.5, 0, 0, 130),
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundTransparency = 0.08,
				BackgroundColor3 = Color3.fromRGB(80, 68, 122),
				TextColor3 = Color3.fromRGB(235, 230, 255),
				Stroke = 0,
				MaxText = 14,
				Parent = box,
			})
			Kit.corner(10).Parent = lock
			Kit.stroke(Color3.fromRGB(165, 150, 210), 2, true).Parent = lock
		end
	else
		-- Podiums & Clue Styles: glowing cosmic showroom pedestal with radial sunburst!
		local auraGlow = Kit.new("ImageLabel", {
			Name = "PreviewSunburst",
			Size = UDim2.new(0, 290, 0, 290),
			Position = UDim2.new(0.5, 0, 0, 188),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Image = texUrl("t95d_sunburst"),
			ImageColor3 = tCol,
			ImageTransparency = 0.42,
			ZIndex = 1,
			Parent = box,
		})
		local _ = auraGlow
		local emblem = Kit.glassCard({
			Name = "Emblem",
			Size = UDim2.new(0, 198, 0, 198),
			Position = UDim2.new(0.5, 0, 0, 88),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = tCol:Lerp(Color3.fromRGB(26, 10, 68), 0.72),
			ZIndex = 2,
			Parent = box,
		}, tCol, 4.5)
		Kit.corner(99).Parent = emblem
		local big = Kit.icon(Collection.iconFor(item), {
			Size = UDim2.new(1.06, 0, 1.06, 0),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			ZIndex = 3,
			Parent = emblem,
		})
		Kit.setIconLocked(big, not owned(item.id))
		if not owned(item.id) then
			local lock = Kit.label({
				Text = "LOCKED",
				Size = UDim2.new(0, 112, 0, 26),
				Position = UDim2.new(0.5, 0, 1, 6),
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundTransparency = 0,
				BackgroundColor3 = Color3.fromRGB(92, 82, 128),
				TextColor3 = Color3.new(1, 1, 1),
				Stroke = 0,
				MaxText = 15,
				ZIndex = 4,
				Parent = emblem,
			})
			Kit.corner(10).Parent = lock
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
			Size = UDim2.new(0.92, 0, 0, if onStage then 21 else 26),
			Position = UDim2.new(0.5, 0, 0, if onStage then 82 + (i - 1) * 23 else 296 + (i - 1) * 30),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = if i == 1 then Color3.fromRGB(242, 236, 255) else U.gold,
			Stroke = 2,
			MaxText = 18,
			Parent = box,
		})
	end

	-- Color-coded action pills (clear of the avatar's wings/effects in the middle!)
	local pills = {}
	if owned(item.id) and not worn(item) then
		table.insert(pills, {
			"EQUIP",
			U.green,
			Color3.fromRGB(24, 155, 68),
			function()
				Net.invoke("inv.equip", { id = item.id })
			end,
		})
	elseif worn(item) and item.category == "Aura" then
		table.insert(pills, {
			"TAKE OFF",
			Color3.fromRGB(255, 96, 128),
			Color3.fromRGB(165, 38, 66),
			function()
				Net.invoke("inv.equip", { id = "", category = "Aura" })
			end,
		})
	end
	if not owned(item.id) and RunService:IsStudio() then
		table.insert(pills, {
			"TRY ON",
			U.blue,
			U.blueShadow,
			function()
				Net.invoke("test.give", { id = item.id })
			end,
		})
	end
	if Crates.canTarget(crateId, item.id) then
		local on = data.auraTarget == item.id
		table.insert(pills, {
			if on then "UNTARGET" else "TARGET",
			if on then Color3.fromRGB(255, 162, 52) else U.gold,
			U.buttonShadow,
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
			Color3.fromRGB(255, 98, 42),
			Color3.fromRGB(172, 46, 14),
			function()
				AuraStage.flare()
			end,
		})
		table.insert(pills, {
			"VIEW",
			Color3.fromRGB(48, 212, 255),
			Color3.fromRGB(16, 126, 180),
			function()
				viewing = true
				AuraStage.setOrbit(true)
				Collection.refresh()
			end,
		})
	end
	local pillY = if onStage then (if not owned(item.id) then 156 else 136) else 374
	for i, p in pills do
		Kit.button({
			Name = "Pill_" .. p[1],
			Text = p[1],
			Color = p[2],
			Shadow = p[3],
			Size = UDim2.new(0, 120, 0, 34),
			Position = UDim2.new(0.5, (i - (#pills + 1) / 2) * 128, 0, pillY),
			AnchorPoint = Vector2.new(0.5, 0),
			Parent = box,
		}, p[4])
	end
end

local function crateTheme(id: string): (Color3, Color3)
	if id == "gem" then
		return Color3.fromRGB(255, 68, 174), Color3.fromRGB(168, 28, 108)
	elseif id == "style" then
		return Color3.fromRGB(48, 212, 255), Color3.fromRGB(16, 124, 176)
	end
	return U.gold, U.buttonShadow
end

-- The right: unmistakable color-coded crate selector, active banner & pity bars.
local function drawOdds(stage: Frame)
	local activeCol = crateTheme(crateId)
	local activeCrate = Crates.ById[crateId]
	local activeUnit = if activeCrate and activeCrate.currency == "gems" then "GEMS" else "COINS"

	local panel = Kit.glassCard({
		Name = "Odds",
		Size = UDim2.new(0, 296, 0, 568),
		Position = UDim2.new(1, -18, 0, 76),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = activeCol:Lerp(Color3.fromRGB(20, 9, 52), 0.88),
		BackgroundTransparency = 0.12,
		Parent = stage,
	}, activeCol, 3.5)

	local crates = {}
	for _, c in Crates.forTab(tab) do
		if not (Crates.isPaidRandom(c.id) and data.restricted) then
			table.insert(crates, c)
		end
	end
	for i, c in crates do
		local active = c.id == crateId
		local col, sh = crateTheme(c.id)
		local b = Kit.button({
			Name = "Crate_" .. c.id,
			Text = (if active then "▶ " else "") .. string.upper(c.name),
			Color = if active then col else Color3.fromRGB(28, 14, 66),
			Shadow = if active then sh else Color3.fromRGB(16, 7, 40),
			Size = UDim2.new(1 / #crates, -10, 0, 38),
			Position = UDim2.new((i - 1) / #crates, 5, 0, 8),
			Parent = panel,
		}, function()
			crateId = c.id
			Collection.refresh()
		end)
		if active then
			local st = b:FindFirstChildOfClass("UIStroke")
			if st then
				st.Color = Color3.new(1, 1, 1)
				st.Thickness = 3.5
			end
		else
			b.BackgroundTransparency = 0.25
			local lbl = b:FindFirstChild("Label")
			if lbl and lbl:IsA("TextLabel") then
				lbl.TextColor3 = Color3.fromRGB(145, 134, 186)
			end
		end
	end
	for i, l in { 1, 2 } do
		local active = luckView == l
		local lb = Kit.button({
			Name = "Luck_" .. l,
			Text = if l == 1 then "REGULAR" else "2x LUCKY",
			Color = if active then (if l == 1 then U.green else U.gold) else Color3.fromRGB(28, 14, 66),
			Shadow = if active
				then (if l == 1 then Color3.fromRGB(24, 155, 68) else U.buttonShadow)
				else Color3.fromRGB(16, 7, 40),
			Size = UDim2.new(0.5, -10, 0, 28),
			Position = UDim2.new((i - 1) * 0.5, 5, 0, 52),
			Parent = panel,
		}, function()
			luckView = l
			Collection.refresh()
		end)
		if not active then
			lb.BackgroundTransparency = 0.28
			local lbl = lb:FindFirstChild("Label")
			if lbl and lbl:IsA("TextLabel") then
				lbl.TextColor3 = Color3.fromRGB(145, 134, 186)
			end
		end
	end

	-- Unmistakable Active Crate Indicator Strip!
	local activeStrip = Kit.new("Frame", {
		Name = "ActiveCrateBar",
		Size = UDim2.new(1, -16, 0, 24),
		Position = UDim2.new(0, 8, 0, 86),
		BackgroundColor3 = activeCol,
		BorderSizePixel = 0,
		Parent = panel,
	})
	Kit.corner(8).Parent = activeStrip
	Kit.label({
		Text = string.format(
			"★ USING %s · %s %s ★",
			string.upper(activeCrate and activeCrate.name or crateId),
			Kit.formatNum(Crates.cost(crateId, 1)),
			activeUnit
		),
		Size = UDim2.new(1, -10, 1, -2),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		TextColor3 = U.ink,
		Stroke = 0,
		MaxText = 13,
		Parent = activeStrip,
	})

	local pity = data.pity[crateId] or {}
	local target = if Crates.canTarget(crateId, data.auraTarget) then data.auraTarget else nil
	local oddsList = Crates.odds(crateId, luckView, 1, target)
	local rowStep = math.min(48, math.floor(446 / math.max(#oddsList, 1)))
	local rowH = rowStep - 5
	for i, t in oddsList do
		local y = 116 + (i - 1) * rowStep
		local tCol = tierColor(t.tier)
		local at = Crates.pityAt(crateId, t.tier)
		local banner = Kit.new("Frame", {
			Name = "Tier_" .. t.tier,
			Size = UDim2.new(1, -16, 0, rowH),
			Position = UDim2.new(0, 8, 0, y),
			BackgroundColor3 = tCol:Lerp(Color3.fromRGB(22, 10, 56), 0.78),
			BackgroundTransparency = 0.06,
			BorderSizePixel = 0,
			Parent = panel,
		})
		Kit.corner(10).Parent = banner
		Kit.stroke(tCol, 2, true).Parent = banner
		-- Left glowing tier stripe
		local bar = Kit.new("Frame", {
			Size = UDim2.new(0, 6, 1, -8),
			Position = UDim2.new(0, 4, 0, 4),
			BackgroundColor3 = tCol,
			BorderSizePixel = 0,
			Parent = banner,
		})
		Kit.corner(3).Parent = bar
		local topH = if at then 0.56 else 0.84
		Kit.label({
			Text = string.upper(t.tier),
			Size = UDim2.new(0.56, -16, topH, 0),
			Position = UDim2.new(0, 16, 0, if at then 2 else 3),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = tCol,
			Stroke = 2,
			MaxText = 16,
			Parent = banner,
		})
		Kit.label({
			Text = Crates.percent(t.chance),
			Size = UDim2.new(0.42, -10, topH, 0),
			Position = UDim2.new(1, -10, 0, if at then 2 else 3),
			AnchorPoint = Vector2.new(1, 0),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = Color3.new(1, 1, 1),
			Stroke = 2,
			MaxText = 16,
			Parent = banner,
		})
		if at then
			local count = pity[tostring(Collectibles.rank(t.tier))] or 0
			local frac = math.clamp(count / math.max(at, 1), 0, 1)
			-- Real visual pity progress bar!
			local track = Kit.new("Frame", {
				Name = "PityTrack",
				Size = UDim2.new(1, -24, 0, 13),
				Position = UDim2.new(0, 15, 1, -3),
				AnchorPoint = Vector2.new(0, 1),
				BackgroundColor3 = Color3.fromRGB(16, 6, 40),
				BorderSizePixel = 0,
				Parent = banner,
			})
			Kit.corner(6).Parent = track
			if frac > 0 then
				local fill = Kit.new("Frame", {
					Size = UDim2.new(math.max(0.05, frac), 0, 1, 0),
					BackgroundColor3 = tCol,
					BorderSizePixel = 0,
					Parent = track,
				})
				Kit.corner(6).Parent = fill
			end
			Kit.label({
				Name = "Pity",
				Text = string.format("PITY %d/%d", count, at),
				FontFace = Kit.BodyHeavy,
				Size = UDim2.new(1, -8, 1, 0),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				AnchorPoint = Vector2.new(0.5, 0.5),
				TextXAlignment = Enum.TextXAlignment.Center,
				TextColor3 = Color3.new(1, 1, 1),
				Stroke = 1,
				MaxText = 11,
				ZIndex = 3,
				Parent = track,
			})
		end
	end
end

-- The bottom: glossy currency pill, targeting banner, and high-impact Roll dock.
local function drawBottom(stage: Frame)
	local crate = Crates.ById[crateId]
	local unit = if crate.currency == "gems" then "GEMS" else "COINS"

	-- Sleek currency pill top-right next to CLOSE
	local wPill = Kit.glassCard({
		Name = "WalletPill",
		Size = UDim2.new(0, 390, 0, 38),
		Position = UDim2.new(1, -162, 0, 21),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = Color3.fromRGB(26, 12, 64),
		BackgroundTransparency = 0.08,
		Parent = stage,
	}, U.gold, 2.5)
	Kit.icon("coin", {
		Size = UDim2.new(0, 32, 0, 32),
		Position = UDim2.new(0, 8, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		ZIndex = 3,
		Parent = wPill,
	})
	Kit.label({
		Name = "Wallet",
		Text = string.format(
			"YOU OWN  %s COINS  ·  %s GEMS",
			Kit.formatNum(data.coins or 0),
			Kit.formatNum(data.gems or 0)
		),
		Size = UDim2.new(1, -50, 1, -6),
		Position = UDim2.new(0, 42, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = U.gold,
		Stroke = 2,
		MaxText = 18,
		ZIndex = 3,
		Parent = wPill,
	})

	local target = if Crates.canTarget(crateId, data.auraTarget) then data.auraTarget else nil
	if target then
		local before, after, mult = Crates.targetChange(crateId, target, luckView)
		local tPill = Kit.glassCard({
			Name = "TargetBanner",
			Size = UDim2.new(0, 520, 0, 30),
			Position = UDim2.new(0.5, 0, 0, 518),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = Color3.fromRGB(48, 26, 102),
			BackgroundTransparency = 0.08,
			Parent = stage,
		}, U.gold, 2)
		Kit.label({
			Name = "TargetLine",
			Text = string.format(
				"TARGETING: %s  %s -> %s (x%.1f)",
				string.upper(Collectibles.get(target).name),
				Crates.percent(before),
				Crates.percent(after),
				mult
			),
			Size = UDim2.new(1, -18, 1, -4),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			TextColor3 = U.gold,
			Stroke = 2,
			MaxText = 18,
			Parent = tPill,
		})
	end

	-- not enough gems for the Gem Crate: GET GEMS goes to the store
	if crate.currency == "gems" and (data.gems or 0) < Crates.cost(crateId, 1) and not data.restricted then
		Kit.button({
			Name = "GetGems",
			Icon = "gem",
			Text = "GET GEMS",
			Color = U.pink,
			Shadow = Color3.fromRGB(176, 40, 110),
			Size = UDim2.new(0, 220, 0, 44),
			Position = UDim2.new(0.5, 0, 0, if target then 468 else 504),
			AnchorPoint = Vector2.new(0.5, 0),
			Parent = stage,
		}, function()
			Collection.close()
			if Collection.onGetGems then
				Collection.onGetGems()
			end
		end)
	end

	-- Clear Active Crate badge right over the Roll Dock so you ALWAYS know which crate you're opening
	local cCol, cShadow = crateTheme(crateId)
	local rollTag = Kit.glassCard({
		Name = "ActiveRollBadge",
		Size = UDim2.new(0, 292, 0, 26),
		Position = UDim2.new(0.5, 0, 0, 554),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = cCol:Lerp(Color3.fromRGB(24, 10, 62), 0.72),
		Parent = stage,
	}, cCol, 2)
	Kit.label({
		Text = "OPENING: " .. string.upper(crate.name),
		Size = UDim2.new(1, -16, 1, -4),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		TextColor3 = cCol:Lerp(Color3.new(1, 1, 1), 0.25),
		Stroke = 2,
		MaxText = 15,
		Parent = rollTag,
	})

	for i, n in { 1, Crates.MultiOpenCount } do
		local b = Kit.button({
			Name = "Roll" .. n,
			Icon = "crate_" .. crateId,
			Text = string.format("ROLL x%d · %s %s", n, Kit.formatNum(Crates.cost(crateId, n)), unit),
			Color = if n == 1 then cCol else U.pink,
			Shadow = if n == 1 then cShadow else Color3.fromRGB(170, 32, 102),
			Size = UDim2.new(0, 286, 0, 62),
			Position = UDim2.new(0.5, (i - 1.5) * 308, 0, 586),
			AnchorPoint = Vector2.new(0.5, 0),
			Parent = stage,
		}, function()
			Collection.roll(n)
		end)
		if n > 1 then
			local tag = Kit.label({
				Name = "SaveTag",
				Text = "10% OFF!",
				Size = UDim2.new(0, 86, 0, 20),
				Position = UDim2.new(1, -10, 0, -10),
				AnchorPoint = Vector2.new(1, 0),
				BackgroundTransparency = 0,
				BackgroundColor3 = U.gold,
				TextColor3 = U.ink,
				Stroke = 0,
				MaxText = 13,
				ZIndex = b.ZIndex + 4,
				Parent = b,
			})
			Kit.corner(8).Parent = tag
			Kit.stroke(U.ink, 2, true).Parent = tag
		end
	end
end

local function drawTabs(stage: Frame)
	for i, cat in Collectibles.Categories do
		local active = cat == tab
		Kit.button({
			Name = "Tab_" .. cat,
			Text = Collectibles.TabNames[cat],
			Color = if active then U.gold else Color3.fromRGB(54, 30, 122),
			Shadow = if active then U.buttonShadow else Color3.fromRGB(26, 12, 68),
			Size = UDim2.new(0, 152, 0, 42),
			Position = UDim2.new(0, 18 + (i - 1) * 160, 0, 18),
			Parent = stage,
		}, function()
			Collection.open(cat)
		end)
	end
	Kit.button({
		Name = "CloseCollection",
		Text = "CLOSE",
		Color = Color3.fromRGB(115, 118, 146),
		Shadow = Color3.fromRGB(68, 70, 94),
		Size = UDim2.new(0, 132, 0, 42),
		Position = UDim2.new(1, -18, 0, 18),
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
	local oldList = stage:FindFirstChild("List", true)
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
		-- VIEW: the camera circles you; only the name, BACK and FLARE stay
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
			Position = UDim2.new(0.5, -84, 1, -30),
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
			Color = Color3.fromRGB(255, 98, 42),
			Shadow = Color3.fromRGB(172, 46, 14),
			Size = UDim2.new(0, 150, 0, 44),
			Position = UDim2.new(0.5, 84, 1, -30),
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
		local newList = stage:FindFirstChild("List", true)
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

-- Opening: ask the server, then play the cinematic summon reveal.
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
			Position = UDim2.new(0.5, 0, 0, 516),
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

-- Cinematic Gacha Summon Experience:
--   1. Full-viewport cosmic nebula backdrop dims the screen edge-to-edge.
--   2. Central 3D Crate Core floats over spinning sunburst rays & shakes harder
--      as the 9-tier Ascension Ladder climbs up to the best result (never past it).
--   3. Blinding tier-colored impact flash, shockwave ring & 28 radial starlight
--      particles erupt when the winning tier locks in!
--   4. High-tier pulls trigger a Spotlight Hero Splash (and live 3D Aura Flare
--      behind the stage!), then cascade into the glossy 3D-icon Trading Card grid.
function Collection.reveal(results: { any }, count: number)
	local stage = stageOf()
	local old = stage:FindFirstChild("Reveal")
	if old then
		old:Destroy()
	end
	local cover = Kit.new("Frame", {
		Name = "Reveal",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundTransparency = 1,
		ZIndex = 50,
		Parent = stage,
	})
	-- Full-bleed edge-to-edge cosmic backdrop (eliminates cropped box borders on ultrawide!)
	local dim = Kit.new("Frame", {
		Name = "Backdrop",
		Size = UDim2.new(3, 0, 3, 0),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(10, 4, 28),
		BackgroundTransparency = 0.08,
		BorderSizePixel = 0,
		ZIndex = 50,
		Parent = cover,
	})
	-- Subtle ambient tier radial wash behind everything
	local wash = Kit.new("ImageLabel", {
		Name = "TierWash",
		Size = UDim2.new(0, 1100, 0, 1100),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Image = texUrl("t95d_glow"),
		ImageColor3 = Color3.fromRGB(110, 70, 220),
		ImageTransparency = 0.65,
		ZIndex = 50,
		Parent = cover,
	})
	-- Find best tier & best item
	local best = 1
	local bestRes = results[1]
	local newCount = 0
	local totalRefund = 0
	for _, res in results do
		local rk = Collectibles.rank(res.tier)
		if rk > best then
			best = rk
			bestRes = res
		end
		if res.new then
			newCount += 1
		else
			totalRefund += res.refund or 0
		end
	end
	local bestTierName = Collectibles.Tiers[best] or "Common"
	local bestCol = tierColor(bestTierName)
	local bestItem = bestRes and Collectibles.get(bestRes.id)

	-- 9-Tier Ascension Ladder across the top (direct children Gate_<tier> of Reveal!)
	local gates = {}
	local n = #Collectibles.Tiers
	for i, tier in Collectibles.Tiers do
		local g = Kit.new("Frame", {
			Name = "Gate_" .. tier,
			Size = UDim2.new(0, 112, 0, 56),
			Position = UDim2.new(0.5, (i - (n + 1) / 2) * 122, 0, 58),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = Color3.fromRGB(28, 14, 66),
			BorderSizePixel = 0,
			ZIndex = 52,
			Parent = cover,
		})
		Kit.corner(14).Parent = g
		local gst = Kit.stroke(Color3.fromRGB(72, 48, 128), 2.5, true)
		gst.Parent = g
		local gsc = Kit.new("UIScale", { Name = "Pop", Scale = 1 })
		gsc.Parent = g
		local glbl = Kit.label({
			Name = "TierLbl",
			Text = string.upper(tier),
			Size = UDim2.new(1, -10, 0.64, 0),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			TextColor3 = Color3.fromRGB(120, 108, 158),
			Stroke = 2,
			MaxText = 15,
			ZIndex = 53,
			Parent = g,
		})
		table.insert(gates, { frame = g, stroke = gst, scale = gsc, label = glbl, col = tierColor(tier) })
	end

	-- Central Animated Summon Core (shown during the cosmic charge & tier climb)
	local summonCore = Kit.new("Frame", {
		Name = "SummonCore",
		Size = UDim2.new(0, 480, 0, 480),
		Position = UDim2.new(0.5, 0, 0.54, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		ZIndex = 52,
		Parent = cover,
	})
	local mandala = Kit.new("ImageLabel", {
		Name = "SummonMandala",
		Size = UDim2.new(0, 440, 0, 440),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Image = texUrl("t95d_mandala"),
		ImageColor3 = crateTheme(crateId),
		ImageTransparency = 0.42,
		ZIndex = 51,
		Parent = summonCore,
	})
	local raysOut = Kit.new("ImageLabel", {
		Name = "RaysOut",
		Size = UDim2.new(0, 520, 0, 520),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Image = texUrl("t95d_sunburst"),
		ImageColor3 = Color3.fromRGB(160, 130, 255),
		ImageTransparency = 0.4,
		ZIndex = 52,
		Parent = summonCore,
	})
	local raysIn = Kit.new("ImageLabel", {
		Name = "RaysIn",
		Size = UDim2.new(0, 340, 0, 340),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		Image = texUrl("t95a_rays"),
		ImageColor3 = Color3.fromRGB(255, 225, 130),
		ImageTransparency = 0.48,
		ZIndex = 53,
		Parent = summonCore,
	})
	local crateImg = Kit.icon("crate_" .. crateId, {
		Name = "SummonCrate",
		Size = UDim2.new(0, 224, 0, 224),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = 54,
		Parent = summonCore,
	})
	local crateScale = Kit.new("UIScale", { Scale = 1 })
	crateScale.Parent = crateImg
	local climbBanner = Kit.label({
		Name = "ClimbBanner",
		Text = "✦ SUMMONING... ✦",
		Size = UDim2.new(0, 740, 0, 58),
		Position = UDim2.new(0.5, 0, 0, 118),
		AnchorPoint = Vector2.new(0.5, 0),
		TextColor3 = crateTheme(crateId),
		Stroke = 4,
		MaxText = 44,
		ZIndex = 55,
		Parent = cover,
	})

	-- Smooth spin loop for summon rays, mandala & Legendary+ card halos
	local spinHalos: { ImageLabel } = {}
	local drumLoop: Sound? = nil
	local function stopDrum()
		if drumLoop then
			pcall(function()
				(drumLoop :: Sound):Stop()(drumLoop :: Sound):Destroy()
			end)
			drumLoop = nil
		end
	end
	local spinConn: RBXScriptConnection? = nil
	if Collection.TimeScale > 0 then
		spinConn = RunService.RenderStepped:Connect(function(dt)
			if not cover.Parent then
				stopDrum()
				if spinConn then
					spinConn:Disconnect()
					spinConn = nil
				end
				return
			end
			if mandala.Parent then
				mandala.Rotation = (mandala.Rotation + dt * 22) % 360
			end
			if raysOut.Parent then
				raysOut.Rotation = (raysOut.Rotation + dt * 38) % 360
			end
			if raysIn.Parent then
				raysIn.Rotation = (raysIn.Rotation - dt * 64) % 360
			end
			for _, h in spinHalos do
				if h.Parent then
					h.Rotation = (h.Rotation + dt * 28) % 360
				end
			end
		end)
		cover.AncestryChanged:Connect(function(_, parent)
			if not parent then
				stopDrum()
				if spinConn then
					spinConn:Disconnect()
					spinConn = nil
				end
			end
		end)
	end

	-- Screen impact flash + dual concentric shockwaves + radial starlight burst
	local function fireBurst(col: Color3, intensity: number, doubleRing: boolean?)
		if Collection.TimeScale <= 0 or not cover.Parent then
			return
		end
		local flash = Kit.new("Frame", {
			Size = UDim2.new(3, 0, 3, 0),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = col:Lerp(Color3.new(1, 1, 1), 0.6),
			BackgroundTransparency = 1 - math.clamp(intensity, 0.25, 0.92),
			BorderSizePixel = 0,
			ZIndex = 70,
			Parent = cover,
		})
		Kit.tween(flash, 0.48 * Collection.TimeScale, { BackgroundTransparency = 1 })
		task.delay(0.52 * Collection.TimeScale, function()
			if flash.Parent then
				flash:Destroy()
			end
		end)
		-- Expanding primary shockwave ring (plus secondary offset ring on big hits!)
		local ringCount = if doubleRing then 2 else 1
		for r = 1, ringCount do
			local delayS = (r - 1) * 0.08 * Collection.TimeScale
			task.delay(delayS, function()
				if not cover.Parent then
					return
				end
				local ring = Kit.new("ImageLabel", {
					Size = UDim2.new(0, 70, 0, 70),
					Position = UDim2.new(0.5, 0, 0.52, 0),
					AnchorPoint = Vector2.new(0.5, 0.5),
					BackgroundTransparency = 1,
					Image = texUrl("t95d_ring"),
					ImageColor3 = if r == 2 then Color3.new(1, 1, 1) else col,
					ImageTransparency = 0.02,
					ZIndex = 65,
					Parent = cover,
				})
				Kit.tween(
					ring,
					0.56 * Collection.TimeScale,
					{
						Size = UDim2.new(0, if r == 2 then 1120 else 960, 0, if r == 2 then 1120 else 960),
						ImageTransparency = 1,
					},
					Enum.EasingStyle.Quad
				)
				task.delay(0.62 * Collection.TimeScale, function()
					if ring.Parent then
						ring:Destroy()
					end
				end)
			end)
		end
		-- Up to 42 radial starlight particles erupting from the summon core
		local sparks = if intensity >= 0.75 then 42 elseif intensity >= 0.5 then 28 else 16
		for k = 1, sparks do
			local a = (k / sparks) * math.pi * 2 + (k % 3) * 0.12
			local dist = 240 + (k % 5) * 110
			local sz = 14 + (k % 4) * 9
			local sp = Kit.new("ImageLabel", {
				Size = UDim2.new(0, sz, 0, sz),
				Position = UDim2.new(0.5, 0, 0.52, 0),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				Image = texUrl("t95d_mote"),
				ImageColor3 = if k % 3 == 0 then Color3.new(1, 1, 1) else col,
				ImageTransparency = 0,
				Rotation = math.deg(a),
				ZIndex = 66,
				Parent = cover,
			})
			Kit.tween(sp, (0.52 + (k % 4) * 0.11) * Collection.TimeScale, {
				Position = UDim2.new(0.5, math.cos(a) * dist, 0.52, math.sin(a) * dist),
				Size = UDim2.new(0, 4, 0, 4),
				ImageTransparency = 1,
			}, Enum.EasingStyle.Quad)
			task.delay(0.98 * Collection.TimeScale, function()
				if sp.Parent then
					sp:Destroy()
				end
			end)
		end
	end

	-- Inward cosmic energy convergence shards at the start of the summon!
	local function fireConverge(col: Color3)
		if Collection.TimeScale <= 0 or not cover.Parent then
			return
		end
		for k = 1, 18 do
			local a = (k / 18) * math.pi * 2
			local r0 = 360 + (k % 3) * 80
			local shard = Kit.new("ImageLabel", {
				Size = UDim2.new(0, 22, 0, 22),
				Position = UDim2.new(0.5, math.cos(a) * r0, 0.54, math.sin(a) * r0),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				Image = texUrl("t95d_mote"),
				ImageColor3 = if k % 2 == 0 then col else Color3.new(1, 1, 1),
				ImageTransparency = 0.1,
				ZIndex = 53,
				Parent = cover,
			})
			Kit.tween(shard, 0.38 * Collection.TimeScale, {
				Position = UDim2.new(0.5, 0, 0.54, 0),
				Size = UDim2.new(0, 4, 0, 4),
				ImageTransparency = 1,
			}, Enum.EasingStyle.Quad)
			task.delay(0.42 * Collection.TimeScale, function()
				if shard.Parent then
					shard:Destroy()
				end
			end)
		end
	end

	local function lightGate(i: number, dramatic: boolean)
		local g = gates[i]
		if not g then
			return
		end
		g.frame.BackgroundColor3 = g.col
		g.frame:SetAttribute("Lit", true)
		g.stroke.Color = Color3.new(1, 1, 1)
		g.stroke.Thickness = 3.5
		g.label.TextColor3 = U.ink
		if Collection.TimeScale > 0 then
			g.scale.Scale = if dramatic then 1.38 else 1.24
			Kit.tween(g.scale, 0.25 * Collection.TimeScale, { Scale = 1.06 }, Enum.EasingStyle.Back)
			Kit.tween(wash, 0.22 * Collection.TimeScale, { ImageColor3 = g.col, ImageTransparency = 0.42 })
		end
	end

	local skipped = false
	local heroOverlay: Frame? = nil

	local function showCards()
		if cover:FindFirstChild("Cards") then
			return
		end
		if summonCore.Parent then
			summonCore.Visible = false
		end
		if climbBanner.Parent then
			climbBanner.Visible = false
		end
		if heroOverlay and heroOverlay.Parent then
			heroOverlay:Destroy()
			heroOverlay = nil
		end
		local skipBtn = cover:FindFirstChild("Skip")
		if skipBtn and skipBtn:IsA("GuiObject") then
			skipBtn.Visible = false
		end

		-- Grand Summary Header above the haul grid
		local summaryText = if #results == 1
			then string.format("★ %s PULL! ★", string.upper(bestTierName))
			else string.format(
				"★ %s HAUL · %d NEW · +%s COINS ★",
				string.upper(bestTierName),
				newCount,
				Kit.formatNum(totalRefund)
			)
		local headerPill = Kit.glassCard({
			Name = "HaulHeader",
			Size = UDim2.new(0, 660, 0, 46),
			Position = UDim2.new(0.5, 0, 0, 102),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = bestCol:Lerp(Color3.fromRGB(24, 10, 62), 0.76),
			ZIndex = 53,
			Parent = cover,
		}, bestCol, 3)
		Kit.label({
			Text = summaryText,
			Size = UDim2.new(1, -24, 1, -6),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			TextColor3 = bestCol:Lerp(Color3.new(1, 1, 1), 0.25),
			Stroke = 3,
			MaxText = 28,
			ZIndex = 54,
			Parent = headerPill,
		})

		local single = #results == 1
		local cards = Kit.new("Frame", {
			Name = "Cards",
			Size = UDim2.new(1, 0, 0, 456),
			Position = UDim2.new(0, 0, 0, 160),
			BackgroundTransparency = 1,
			ZIndex = 53,
			Parent = cover,
		})

		local per = math.min(#results, 5)
		local cardW = if single then 340 else 224
		local cardH = if single then 372 else 212
		local gapX = if single then 0 else 238
		local gapY = if single then 0 else 224
		local iconSz = if single then 156 else 86

		for i, res in results do
			local item = Collectibles.get(res.id)
			local tCol = tierColor(res.tier)
			local rk = Collectibles.rank(res.tier)
			local high = rk >= Collectibles.rank("Legendary")
			local row = math.floor((i - 1) / per)
			local col = (i - 1) % per
			local card = Kit.new("TextButton", {
				Name = "Card",
				Text = "",
				AutoButtonColor = false,
				Size = UDim2.new(0, cardW, 0, cardH),
				Position = UDim2.new(0.5, (col - (per - 1) / 2) * gapX, 0, if single then 26 else row * gapY + 6),
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundColor3 = tCol:Lerp(Color3.fromRGB(24, 10, 66), if high then 0.62 else 0.78),
				BorderSizePixel = 0,
				ZIndex = 54,
				Parent = cards,
			})
			card:SetAttribute("Item", res.id)
			Kit.corner(18).Parent = card
			Kit.new("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new({
					ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
					ColorSequenceKeypoint.new(0.28, Color3.fromRGB(224, 212, 255)),
					ColorSequenceKeypoint.new(1, Color3.fromRGB(115, 92, 180)),
				}),
			}).Parent =
				card
			Kit.stroke(tCol, if high then 4.5 else 3, true).Parent = card

			-- Radiant halo glow behind the 3D item icon (spins live for Legendary+!)
			local haloImg = Kit.new("ImageLabel", {
				Name = "IconHalo",
				Size = UDim2.new(0, math.floor(iconSz * 1.58), 0, math.floor(iconSz * 1.58)),
				Position = UDim2.new(0.5, 0, 0, if single then 116 else 64),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				Image = texUrl(if high then "t95d_sunburst" else "t95d_glow"),
				ImageColor3 = tCol,
				ImageTransparency = if high then 0.16 else 0.34,
				ZIndex = 55,
				Parent = card,
			})
			if high then
				table.insert(spinHalos, haloImg)
			end
			-- Crisp 3D Item Icon!
			if item then
				Kit.icon(Collection.iconFor(item), {
					Size = UDim2.new(0, iconSz, 0, iconSz),
					Position = UDim2.new(0.5, 0, 0, if single then 116 else 64),
					AnchorPoint = Vector2.new(0.5, 0.5),
					ZIndex = 56,
					Parent = card,
				})
			end
			-- Tier ribbon pill top-center
			local tPill = Kit.new("Frame", {
				Size = UDim2.new(0, if single then 176 else 128, 0, if single then 26 else 20),
				Position = UDim2.new(0.5, 0, 0, if single then 14 else 8),
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundColor3 = tCol,
				BorderSizePixel = 0,
				ZIndex = 57,
				Parent = card,
			})
			Kit.corner(10).Parent = tPill
			Kit.label({
				Text = string.upper(res.tier),
				Size = UDim2.new(1, -8, 1, -2),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				AnchorPoint = Vector2.new(0.5, 0.5),
				TextColor3 = U.ink,
				Stroke = 0,
				MaxText = if single then 16 else 12,
				ZIndex = 58,
				Parent = tPill,
			})
			-- Bold Item Name
			Kit.label({
				Text = string.upper(item and item.name or res.id),
				Size = UDim2.new(1, -16, 0, if single then 48 else 36),
				Position = UDim2.new(0.5, 0, 0, if single then 212 else 118),
				AnchorPoint = Vector2.new(0.5, 0),
				TextColor3 = if high then Color3.new(1, 1, 1) else tCol:Lerp(Color3.new(1, 1, 1), 0.35),
				Stroke = 3,
				MaxText = if single then 34 else 22,
				ZIndex = 57,
				Parent = card,
			})
			-- NEW! ribbon or DUPLICATE +X COINS pill (keeps exact text for tests!)
			local statusBg = Kit.new("Frame", {
				Size = UDim2.new(1, -24, 0, if single then 40 else 28),
				Position = UDim2.new(0.5, 0, 1, if single then -18 else -10),
				AnchorPoint = Vector2.new(0.5, 1),
				BackgroundColor3 = if res.new then U.gold else Color3.fromRGB(22, 10, 56),
				BackgroundTransparency = if res.new then 0 else 0.12,
				BorderSizePixel = 0,
				ZIndex = 56,
				Parent = card,
			})
			Kit.corner(10).Parent = statusBg
			Kit.stroke(if res.new then U.ink else Color3.fromRGB(120, 96, 185), 2, true).Parent = statusBg
			Kit.label({
				Name = "Status",
				Text = if res.new then "★ NEW! ★" else string.format("DUPLICATE +%d COINS", res.refund or 0),
				Size = UDim2.new(1, -10, 1, -4),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				AnchorPoint = Vector2.new(0.5, 0.5),
				TextColor3 = if res.new then U.ink else U.gold,
				Stroke = if res.new then 0 else 2,
				MaxText = if single then 20 else 14,
				ZIndex = 57,
				Parent = statusBg,
			})

			-- Click any card to preview it immediately once you close!
			card.Activated:Connect(function()
				selected = res.id
				if item and item.category == "Aura" then
					AuraStage.show(res.id)
				end
				Kit.sound("click")
			end)

			-- Staggered spring-pop entrance animation with tactile card-flip sound cascade
			if Collection.TimeScale > 0 then
				local sc = Kit.new("UIScale", { Scale = 0.05 })
				sc.Parent = card
				task.delay((i - 1) * 0.055 * Collection.TimeScale, function()
					if sc.Parent then
						Kit.tween(sc, 0.28 * Collection.TimeScale, { Scale = 1 }, Enum.EasingStyle.Back)
						if high then
							Kit.sound("score", { pitch = 1.15 + (rk - 5) * 0.08 })
						elseif i <= 5 or i % 2 == 1 then
							Kit.sound("flip", { pitch = 0.92 + i * 0.03, volume = 0.6 })
						end
					end
				end)
			end
		end

		-- Bottom Action Bar: OK, ROLL AGAIN, and optional EQUIP BEST for new unlocks!
		local hasNewBest = bestRes ~= nil and bestRes.new == true and bestItem ~= nil
		local btnGap = 204
		local offset = if hasNewBest then -btnGap else -106
		Kit.button({
			Name = "RevealOk",
			Text = "OK",
			Color = U.green,
			Shadow = Color3.fromRGB(24, 155, 68),
			Size = UDim2.new(0, 188, 0, 54),
			Position = UDim2.new(0.5, offset, 1, -72),
			AnchorPoint = Vector2.new(0.5, 0),
			ZIndex = 58,
			Parent = cover,
		}, function()
			if bestItem and bestItem.category == tab then
				selected = bestItem.id
			end
			cover:Destroy()
			Collection.refresh()
		end)
		if hasNewBest and bestItem then
			Kit.button({
				Name = "EquipBest",
				Text = "EQUIP " .. string.upper(bestItem.name),
				Color = U.gold,
				Shadow = U.buttonShadow,
				Size = UDim2.new(0, 210, 0, 54),
				Position = UDim2.new(0.5, 0, 1, -72),
				AnchorPoint = Vector2.new(0.5, 0),
				ZIndex = 58,
				Parent = cover,
			}, function()
				selected = bestItem.id
				Net.invoke("inv.equip", { id = bestItem.id })
				cover:Destroy()
				Collection.refresh()
			end)
		end
		Kit.button({
			Name = "RollAgain",
			Icon = "crate_" .. crateId,
			Text = "ROLL AGAIN",
			Color = U.pink,
			Shadow = Color3.fromRGB(170, 32, 102),
			Size = UDim2.new(0, 198, 0, 54),
			Position = UDim2.new(0.5, if hasNewBest then btnGap else 106, 1, -72),
			AnchorPoint = Vector2.new(0.5, 0),
			ZIndex = 58,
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

	-- Spotlight Hero Splash for dramatic single pulls & Legendary+ multi-rolls!
	local function showHeroSpotlight()
		if Collection.TimeScale <= 0 or skipped or not cover.Parent or not bestItem then
			showCards()
			return
		end
		local showHero = (#results == 1 and best >= Collectibles.rank("Rare"))
			or (best >= Collectibles.rank("Legendary"))
		if not showHero then
			showCards()
			return
		end
		summonCore.Visible = false
		climbBanner.Visible = false
		-- Live 3D Aura Stage tie-in: put the winning aura on your avatar & FLARE it!
		if bestItem.category == "Aura" then
			selected = bestItem.id
			AuraStage.show(bestItem.id)
			AuraStage.flare()
			Kit.tween(dim, 0.35 * Collection.TimeScale, { BackgroundTransparency = 0.42 })
		end
		local hero = Kit.new("TextButton", {
			Name = "HeroSpotlight",
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.new(1, 0, 1, 0),
			BackgroundTransparency = 1,
			ZIndex = 60,
			Parent = cover,
		})
		heroOverlay = hero
		local heroMandala = Kit.new("ImageLabel", {
			Size = UDim2.new(0, 520, 0, 520),
			Position = UDim2.new(0.5, 0, 0.48, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Image = texUrl("t95d_mandala"),
			ImageColor3 = bestCol:Lerp(Color3.new(1, 1, 1), 0.25),
			ImageTransparency = 0.34,
			ZIndex = 60,
			Parent = hero,
		})
		local heroRays = Kit.new("ImageLabel", {
			Size = UDim2.new(0, 660, 0, 660),
			Position = UDim2.new(0.5, 0, 0.48, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundTransparency = 1,
			Image = texUrl("t95d_sunburst"),
			ImageColor3 = bestCol,
			ImageTransparency = 0.18,
			ZIndex = 60,
			Parent = hero,
		})
		local hIcon = Kit.icon(Collection.iconFor(bestItem), {
			Size = UDim2.new(0, 232, 0, 232),
			Position = UDim2.new(0.5, 0, 0.48, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			ZIndex = 62,
			Parent = hero,
		})
		local hScale = Kit.new("UIScale", { Scale = 0.08 })
		hScale.Parent = hIcon
		Kit.tween(hScale, 0.38 * Collection.TimeScale, { Scale = 1.1 }, Enum.EasingStyle.Back)
		Kit.tween(heroRays, 1.9 * Collection.TimeScale, { Rotation = 120 })
		Kit.tween(heroMandala, 1.9 * Collection.TimeScale, { Rotation = -95 })
		-- Celebratory starlight shower across the Hero Spotlight
		for k = 1, 22 do
			local sx = (k / 23) + ((k % 3) - 1) * 0.025
			local sz = 10 + (k % 4) * 6
			local star = Kit.new("ImageLabel", {
				Size = UDim2.new(0, sz, 0, sz),
				Position = UDim2.new(sx, 0, -0.05, 0),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				Image = texUrl("t95d_mote"),
				ImageColor3 = if k % 2 == 0 then Color3.new(1, 1, 1) else bestCol,
				ImageTransparency = 0.05,
				ZIndex = 61,
				Parent = hero,
			})
			Kit.tween(star, (1.1 + (k % 5) * 0.18) * Collection.TimeScale, {
				Position = UDim2.new(sx + ((k % 2 == 0) and 0.04 or -0.04), 0, 1.05, 0),
				ImageTransparency = 1,
			}, Enum.EasingStyle.Quad)
		end
		Kit.label({
			Text = string.format("✦ %s AWAKENED! ✦", string.upper(bestTierName)),
			Size = UDim2.new(0, 780, 0, 48),
			Position = UDim2.new(0.5, 0, 0, 114),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = bestCol:Lerp(Color3.new(1, 1, 1), 0.2),
			Stroke = 4,
			MaxText = 40,
			ZIndex = 63,
			Parent = hero,
		})
		Kit.label({
			Text = string.upper(bestItem.name),
			Size = UDim2.new(0, 820, 0, 74),
			Position = UDim2.new(0.5, 0, 0.72, 0),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = Color3.new(1, 1, 1),
			Stroke = 5,
			MaxText = 64,
			ZIndex = 63,
			Parent = hero,
		})
		Kit.label({
			Text = "TAP ANYWHERE TO CONTINUE",
			FontFace = Kit.BodyHeavy,
			Size = UDim2.new(0, 420, 0, 28),
			Position = UDim2.new(0.5, 0, 0.86, 0),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = U.muted,
			Stroke = 2,
			MaxText = 18,
			ZIndex = 63,
			Parent = hero,
		})
		local advanced = false
		local function finishHero()
			if advanced then
				return
			end
			advanced = true
			if dim.Parent then
				Kit.tween(dim, 0.2 * Collection.TimeScale, { BackgroundTransparency = 0.08 })
			end
			showCards()
		end
		hero.Activated:Connect(finishHero)
		task.delay(1.65 * Collection.TimeScale, function()
			if not skipped and cover.Parent then
				finishHero()
			end
		end)
	end

	Kit.button({
		Name = "Skip",
		Text = "SKIP",
		Color = Color3.fromRGB(115, 118, 146),
		Shadow = Color3.fromRGB(68, 70, 94),
		Size = UDim2.new(0, 120, 0, 40),
		Position = UDim2.new(1, -18, 0, 18),
		AnchorPoint = Vector2.new(1, 0),
		ZIndex = 75,
		Parent = cover,
	}, function()
		skipped = true
		stopDrum()
		for i = 1, best do
			lightGate(i, false)
		end
		if dim.Parent then
			dim.BackgroundTransparency = 0.08
		end
		showCards()
	end)

	task.spawn(function()
		-- Phase 1: Cosmic Convergence Charge-Up + Drumroll Tension
		if Collection.TimeScale > 0 and not skipped and cover.Parent then
			Kit.sound("gacha_charge")
			Kit.sound("spinup", { pitch = 0.92, volume = 0.7 })
			drumLoop = Sfx.loop("drumroll")
			if drumLoop then
				(drumLoop :: Sound).Volume = 0.45
				(drumLoop :: Sound):Play()
			end
			fireConverge(crateTheme(crateId))
			crateScale.Scale = 0.72
			Kit.tween(crateScale, 0.36 * Collection.TimeScale, { Scale = 1.06 }, Enum.EasingStyle.Back)
			task.wait(0.36 * Collection.TimeScale)
		end

		-- Phase 2: Climb the 9-tier Ascension Ladder up to the real result (never past it!)
		for i = 1, best do
			if skipped or not cover.Parent then
				stopDrum()
				return
			end
			local tierName = Collectibles.Tiers[i]
			local col = tierColor(tierName)
			local dramatic = i >= Collectibles.rank("Legendary")

			-- Dramatic OVERDRIVE BREAK suspense freeze on Legendary (5) and Divine (7)!
			if Collection.TimeScale > 0 and (i == 5 or i == 7) then
				climbBanner.Text = if i == 7 then "⚡ COSMIC OVERDRIVE!! ⚡" else "⚡ OVERDRIVE BREAK! ⚡"
				climbBanner.TextColor3 = Color3.new(1, 1, 1)
				Kit.tween(crateScale, 0.18 * Collection.TimeScale, { Scale = 0.86 }, Enum.EasingStyle.Quad)
				Kit.sound("whoosh", { pitch = if i == 7 then 1.35 else 1.1 })
				task.wait(0.22 * Collection.TimeScale)
				if skipped or not cover.Parent then
					stopDrum()
					return
				end
				Kit.sound("gacha_break", { pitch = if i == 7 then 1.15 else 1.0 })
				Kit.sound("round2", { pitch = if i == 7 then 1.18 else 1.0 })
				fireBurst(col, if i == 7 then 0.85 else 0.62, true)
			end

			lightGate(i, dramatic)
			climbBanner.Text = string.format("✦ %s! ✦", string.upper(tierName))
			climbBanner.TextColor3 = col
			mandala.ImageColor3 = col
			raysOut.ImageColor3 = col
			raysIn.ImageColor3 = col:Lerp(Color3.new(1, 1, 1), 0.45)
			if drumLoop then
				(drumLoop :: Sound).PlaybackSpeed = 0.95 + i * 0.08
			end
			if Collection.TimeScale > 0 then
				-- Crate pulses bigger and shakes harder with every tier climb!
				local amp = 5 + i * 4.2
				local sgn = if i % 2 == 0 then 1 else -1
				crateScale.Scale = 1.02 + i * 0.055
				crateImg.Rotation = sgn * (5 + i * 1.9)
				summonCore.Position = UDim2.new(0.5, sgn * amp, 0.54, -amp * 0.35)
				Kit.tween(
					summonCore,
					0.14 * Collection.TimeScale,
					{ Position = UDim2.new(0.5, 0, 0.54, 0) },
					Enum.EasingStyle.Back
				)
				Kit.tween(crateImg, 0.14 * Collection.TimeScale, { Rotation = 0 }, Enum.EasingStyle.Back)
			end
			Kit.sound("gacha_step", { pitch = 0.82 + i * 0.095 })
			Kit.sound("lockin", { pitch = 0.85 + i * 0.08, volume = 0.5 })
			if dramatic and Collection.TimeScale > 0 then
				Kit.sound("soclose", { pitch = 0.92 + (i - 5) * 0.12 })
				if i ~= 5 and i ~= 7 then
					fireBurst(col, 0.45, i >= 8)
				end
			end
			local stepWait = 0.15 + 0.06 * i + (if i >= 5 then 0.12 else 0) + (if i >= 7 then 0.16 else 0)
			task.wait(stepWait * Collection.TimeScale)
		end

		-- Phase 3: Final Shatter Impact + Tiered Symphonic Reveal Audio!
		stopDrum()
		if not skipped and cover.Parent then
			local isCosmic = best >= Collectibles.rank("Divine")
			local isLegend = best >= Collectibles.rank("Legendary")
			fireBurst(bestCol, if isCosmic then 0.92 elseif isLegend then 0.82 else 0.52, isLegend)
			if isCosmic then
				Kit.sound("gacha_sovereign")
				Kit.sound("jackpot", { pitch = 1.06 })
				Kit.sound("fanfare", { volume = 0.65 })
			elseif isLegend then
				Kit.sound("gacha_mythic")
				Kit.sound("jackpot")
			elseif best >= Collectibles.rank("Rare") then
				Kit.sound("gacha_break", { pitch = 1.15, volume = 0.7 })
				Kit.sound("stage")
			else
				Kit.sound("pop")
			end
			showHeroSpotlight()
		end
	end)
end

return Collection
