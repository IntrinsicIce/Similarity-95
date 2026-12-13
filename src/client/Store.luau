--!strict
-- STORE (build prompt 15): the VIP and Lucky passes, gem packs and the
-- one-time Starter Pack. Opened from the lobby's STORE button. Purchases go
-- through Roblox's own prompts; while an item's id is 0 (not created yet,
-- waiting on the owner's yes) Studio buys it for free through the server
-- (shop.simulate) and a live game says "Not on sale yet". Where paid random
-- items aren't allowed (PolicyService), the Lucky pass, gems and the Starter
-- Pack are hidden. Nothing here changes scoring.
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Products = require(Shared:WaitForChild("Products") :: any)
local Collectibles = require(Shared:WaitForChild("Collectibles") :: any)
local Net = require(Shared:WaitForChild("Net") :: any)
local Kit = require(script.Parent:WaitForChild("Kit") :: any)

local Store = {}

local U = Kit.Colors
local player = Players.LocalPlayer
local root: Frame? = nil
local panel: Frame? = nil
local data: any = nil
local message = ""
local pick = Products.DevProducts.StarterPack.picks[1]
Store.lastBuy = nil :: any -- (tests)

local W, H = 760, 560

function Store.isOpen(): boolean
	return root ~= nil and (root :: Frame).Visible
end

local function build()
	local g = Instance.new("ScreenGui")
	g.Name = "Hit95Store"
	g.ResetOnSpawn = false
	g.DisplayOrder = 6
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = player:WaitForChild("PlayerGui")
	local back = Kit.new("TextButton", {
		Name = "Store",
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(16, 6, 40),
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Visible = false,
		Parent = g,
	})
	root = back
	panel = Kit.panel({
		Name = "Board",
		Size = UDim2.new(0, W, 0, H),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = 2,
		Active = true,
		Parent = back,
	})
	Kit.new("UIScale", { Name = "Fit" }).Parent = panel
	back.Activated:Connect(function()
		Store.close()
	end)
	local cam = workspace.CurrentCamera
	if cam then
		cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			Store.layout(cam.ViewportSize.X, cam.ViewportSize.Y)
		end)
	end
end

local function owned(key: string): boolean
	return data ~= nil and data.passes ~= nil and data.passes[key] == true
end

-- BUY: Roblox's prompt for a real item; Studio's free test for one not
-- created yet.
function Store.buy(kind: string, key: string)
	local def = if kind == "pass" then Products.GamePasses[key] else Products.DevProducts[key]
	if not def then
		return
	end
	Store.lastBuy = { kind = kind, key = key }
	if def.id ~= 0 then
		if kind == "pass" then
			MarketplaceService:PromptGamePassPurchase(player, def.id)
		else
			MarketplaceService:PromptProductPurchase(player, def.id)
		end
		return
	end
	if data and data.isStudio then
		local res = Net.invoke("shop.simulate", { kind = kind, key = key })
		message = if res and res.ok
			then "TEST PURCHASE: " .. string.upper(def.name) .. " (STUDIO, FREE)"
			else string.upper(res and res.err or "That didn't work.")
	else
		message = "NOT ON SALE YET"
	end
	Store.refresh()
end

-- each item's icon (tools/icons3d/models/store.js), popping over a corner
Store.Icons = {
	VIP = "store_vip",
	Luck = "store_luck",
	Gems100 = "store_gems_s",
	Gems550 = "store_gems_m",
	Gems1200 = "store_gems_l",
	Gems2600 = "store_gems_xl",
	StarterPack = "store_starter",
}
local function cornerIcon(c: Frame, key: string, side: number, x: number, y: number, ax: number)
	Kit.icon(Store.Icons[key], {
		Name = "Icon",
		Size = UDim2.new(0, side, 0, side),
		Position = UDim2.new(ax, x, 0, y),
		AnchorPoint = Vector2.new(ax, 0),
		ZIndex = 6,
		Parent = c,
	})
end

local function price(n: number): string
	return "R$ " .. tostring(n)
end

local function passCard(p: Frame, key: string, x: number, w: number)
	local def = Products.GamePasses[key]
	local accent = if key == "VIP" then U.gold else U.green
	local c = Kit.glassCard({
		Name = "Pass_" .. key,
		Size = UDim2.new(0, w, 0, 196),
		Position = UDim2.new(0, x, 0, 62),
		BackgroundColor3 = accent:Lerp(Color3.fromRGB(30, 12, 74), 0.8),
		BackgroundTransparency = 0.02,
		ZIndex = 3,
		Parent = p,
	}, accent, 3)
	-- Glowing corner badge ribbon
	local tag = Kit.label({
		Text = if key == "VIP" then "★ VIP PERKS" else "★ 2X LUCK",
		Size = UDim2.new(0, 114, 0, 20),
		Position = UDim2.new(0, 16, 0, -10),
		BackgroundTransparency = 0,
		BackgroundColor3 = accent,
		TextColor3 = U.ink,
		Stroke = 0,
		MaxText = 12,
		ZIndex = 7,
		Parent = c,
	})
	Kit.corner(10).Parent = tag
	-- Radial halo behind icon
	local halo = Kit.new("Frame", {
		Size = UDim2.new(0, 56, 0, 56),
		Position = UDim2.new(1, -9, 0, 7),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = accent,
		BackgroundTransparency = 0.72,
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = c,
	})
	Kit.corner(28).Parent = halo
	cornerIcon(c, key, 58, -8, 6, 1)
	Kit.label({
		Text = string.upper(def.name),
		Size = UDim2.new(1, -82, 0, 34),
		Position = UDim2.new(0, 16, 0, 12),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = accent,
		ZIndex = 4,
		Parent = c,
	})
	for i, perk in def.perks do
		Kit.label({
			Text = "✦ " .. string.upper(perk),
			Size = UDim2.new(1, -32, 0, 24),
			Position = UDim2.new(0, 16, 0, 50 + (i - 1) * 29),
			TextXAlignment = Enum.TextXAlignment.Left,
			FontFace = Kit.BodyHeavy,
			TextColor3 = Color3.fromRGB(240, 236, 255),
			Stroke = 2,
			MaxText = 13,
			ZIndex = 4,
			Parent = c,
		})
	end
	local has = owned(key)
	local b = Kit.button({
		Name = "Buy",
		Text = if has then "OWNED" else "BUY " .. price(def.price),
		Color = if has then U.disabled elseif key == "VIP" then U.gold else U.green,
		Size = UDim2.new(0, 180, 0, 42),
		Position = UDim2.new(0.5, 0, 1, -10),
		AnchorPoint = Vector2.new(0.5, 1),
		ZIndex = 5,
		Parent = c,
	}, function()
		if not owned(key) then
			Store.buy("pass", key)
		end
	end)
	if has then
		Kit.setEnabled(b, false)
	end
end

function Store.refresh()
	if not panel then
		return
	end
	local p = panel :: Frame
	for _, c in p:GetChildren() do
		if not c:IsA("UICorner") and not c:IsA("UIStroke") and not c:IsA("UIScale") and not c:IsA("UIGradient") then
			c:Destroy()
		end
	end
	local restricted = data ~= nil and data.restricted == true
	Kit.label({
		Name = "Title",
		Text = "STORE",
		Size = UDim2.new(0, 220, 0, 40),
		Position = UDim2.new(0, 20, 0, 10),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = U.gold,
		ZIndex = 3,
		Parent = p,
	})
	-- Live currency pill in header
	if data then
		local wp = Kit.glassCard({
			Name = "WalletPill",
			Size = UDim2.new(0, 290, 0, 34),
			Position = UDim2.new(1, -16, 0, 13),
			AnchorPoint = Vector2.new(1, 0),
			BackgroundColor3 = Color3.fromRGB(22, 8, 56),
			ZIndex = 4,
			Parent = p,
		}, U.gold, 2)
		Kit.icon("coin", {
			Size = UDim2.new(0, 24, 0, 24),
			Position = UDim2.new(0, 8, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			ZIndex = 5,
			Parent = wp,
		})
		Kit.label({
			Text = string.format(
				"%s COINS  ·  %s GEMS",
				Kit.formatNum(data.coins or 0),
				Kit.formatNum(data.gems or 0)
			),
			Size = UDim2.new(1, -42, 1, -6),
			Position = UDim2.new(0, 36, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = U.gold,
			Stroke = 2,
			MaxText = 15,
			ZIndex = 5,
			Parent = wp,
		})
	end

	-- the passes (the Lucky pass changes paid random odds: hidden if restricted)
	if restricted then
		passCard(p, "VIP", (W - 360) / 2, 360)
	else
		passCard(p, "VIP", 16, 356)
		passCard(p, "Luck", W - 16 - 356, 356)
	end

	if restricted then
		Kit.label({
			Name = "Restricted",
			Text = "GEMS AREN'T SOLD WHERE YOU LIVE. COINS COME FROM PLAYING!",
			Size = UDim2.new(1, -60, 0, 40),
			Position = UDim2.new(0.5, 0, 0, 300),
			AnchorPoint = Vector2.new(0.5, 0),
			FontFace = Kit.BodyHeavy,
			Stroke = 2,
			MaxText = 18,
			ZIndex = 3,
			Parent = p,
		})
	else
		-- gem packs with escalating tier accents & value badges
		local gemAccents = {
			Color3.fromRGB(66, 200, 255),
			U.pink,
			Color3.fromRGB(185, 115, 255),
			U.gold,
		}
		local gemBadges = { nil, "★ POPULAR", nil, "★ BEST VALUE" }
		local gw = (W - 32 - 3 * 12) / 4
		for i, key in Products.GemOrder do
			local def = Products.DevProducts[key]
			local acc = gemAccents[i] or U.pink
			local c = Kit.glassCard({
				Name = "Gems_" .. key,
				Size = UDim2.new(0, gw, 0, 128),
				Position = UDim2.new(0, 16 + (i - 1) * (gw + 12), 0, 272),
				BackgroundColor3 = acc:Lerp(Color3.fromRGB(28, 12, 70), 0.82),
				BackgroundTransparency = 0.02,
				ZIndex = 3,
				Parent = p,
			}, acc, if i == 4 then 3 else 2.5)
			if gemBadges[i] then
				local ribbon = Kit.label({
					Text = gemBadges[i],
					Size = UDim2.new(0, 108, 0, 18),
					Position = UDim2.new(0.5, 0, 0, -9),
					AnchorPoint = Vector2.new(0.5, 0),
					BackgroundTransparency = 0,
					BackgroundColor3 = acc,
					TextColor3 = U.ink,
					Stroke = 0,
					MaxText = 11,
					ZIndex = 7,
					Parent = c,
				})
				Kit.corner(9).Parent = ribbon
			end
			cornerIcon(c, key, 54, 4, 6, 0)
			Kit.label({
				Text = string.upper(def.name),
				Size = UDim2.new(1, -64, 0, 20),
				Position = UDim2.new(0, 58, 0, 10),
				TextXAlignment = Enum.TextXAlignment.Left,
				FontFace = Kit.BodyHeavy,
				TextColor3 = Color3.fromRGB(225, 218, 255),
				Stroke = 2,
				MaxText = 14,
				ZIndex = 4,
				Parent = c,
			})
			Kit.label({
				Text = Kit.formatNum(def.gems) .. " GEMS",
				Size = UDim2.new(1, -64, 0, 26),
				Position = UDim2.new(0, 58, 0, 30),
				TextXAlignment = Enum.TextXAlignment.Left,
				TextColor3 = acc,
				ZIndex = 4,
				Parent = c,
			})
			if def.bonus then
				Kit.label({
					Text = def.bonus,
					Size = UDim2.new(1, -16, 0, 16),
					Position = UDim2.new(0.5, 0, 0, 60),
					AnchorPoint = Vector2.new(0.5, 0),
					FontFace = Kit.BodyHeavy,
					TextColor3 = U.green,
					Stroke = 2,
					MaxText = 13,
					ZIndex = 4,
					Parent = c,
				})
			end
			Kit.button({
				Name = "Buy",
				Text = price(def.price),
				Color = if i == 4 then U.gold else U.green,
				Size = UDim2.new(1, -24, 0, 34),
				Position = UDim2.new(0.5, 0, 1, -10),
				AnchorPoint = Vector2.new(0.5, 1),
				ZIndex = 5,
				Parent = c,
			}, function()
				Store.buy("product", key)
			end)
		end

		-- the Starter Pack (once per player), with its Epic pick
		local sp = Products.DevProducts.StarterPack
		local c = Kit.glassCard({
			Name = "Starter",
			Size = UDim2.new(0, W - 32, 0, 82),
			Position = UDim2.new(0, 16, 0, 414),
			BackgroundColor3 = U.gold:Lerp(Color3.fromRGB(36, 14, 82), 0.78),
			BackgroundTransparency = 0.02,
			ZIndex = 3,
			Parent = p,
		}, U.gold, 3)
		local spTag = Kit.label({
			Text = "★ ONE-TIME OFFER",
			Size = UDim2.new(0, 132, 0, 18),
			Position = UDim2.new(0, 48, 0, -9),
			BackgroundTransparency = 0,
			BackgroundColor3 = U.gold,
			TextColor3 = U.ink,
			Stroke = 0,
			MaxText = 11,
			ZIndex = 7,
			Parent = c,
		})
		Kit.corner(9).Parent = spTag
		cornerIcon(c, "StarterPack", 62, -18, -18, 0)
		Kit.label({
			Text = "STARTER PACK",
			Size = UDim2.new(0, 260, 0, 26),
			Position = UDim2.new(0, 48, 0, 12),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = U.gold,
			MaxText = 20,
			ZIndex = 4,
			Parent = c,
		})
		Kit.label({
			Text = tostring(sp.gems) .. " GEMS + AN EPIC ITEM, ONCE",
			Size = UDim2.new(0, 258, 0, 20),
			Position = UDim2.new(0, 48, 0, 44),
			TextXAlignment = Enum.TextXAlignment.Left,
			FontFace = Kit.BodyHeavy,
			TextColor3 = Color3.fromRGB(238, 232, 255),
			Stroke = 2,
			MaxText = 13,
			ZIndex = 4,
			Parent = c,
		})
		local bought = data ~= nil and data.starterPack == true
		for i, id in sp.picks do
			local item = Collectibles.get(id)
			local on = pick == id
			Kit.button({
				Name = "Pick_" .. id,
				Text = string.upper(if item then item.name else id),
				Color = if on then U.gold else U.disabled,
				Size = UDim2.new(0, 140, 0, 36),
				Position = UDim2.new(0, 312 + (i - 1) * 146, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				ZIndex = 5,
				Parent = c,
			}, function()
				pick = id
				Net.invoke("store.starterPick", { id = id })
				Store.refresh()
			end)
		end
		local b = Kit.button({
			Name = "Buy",
			Text = if bought then "OWNED" else price(sp.price),
			Color = if bought then U.disabled else U.green,
			Size = UDim2.new(0, 112, 0, 40),
			Position = UDim2.new(1, -14, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			ZIndex = 5,
			Parent = c,
		}, function()
			if not (data and data.starterPack) then
				Net.invoke("store.starterPick", { id = pick })
				Store.buy("product", "StarterPack")
			end
		end)
		if bought then
			Kit.setEnabled(b, false)
		end
	end

	Kit.label({
		Name = "Message",
		Text = message,
		Size = UDim2.new(1, -200, 0, 30),
		Position = UDim2.new(0, 20, 1, -14),
		AnchorPoint = Vector2.new(0, 1),
		TextXAlignment = Enum.TextXAlignment.Left,
		FontFace = Kit.BodyHeavy,
		TextColor3 = U.gold,
		Stroke = 2,
		MaxText = 16,
		ZIndex = 4,
		Parent = p,
	})
	Kit.button({
		Name = "Close",
		Text = "CLOSE",
		Size = UDim2.new(0, 130, 0, 40),
		Position = UDim2.new(1, -16, 1, -12),
		AnchorPoint = Vector2.new(1, 1),
		ZIndex = 5,
		Parent = p,
	}, function()
		Store.close()
	end)
end

function Store.setData(view: any)
	if type(view) ~= "table" then
		return
	end
	data = view
	if Store.isOpen() then
		Store.refresh()
	end
end

function Store.open()
	if not root then
		build()
	end
	message = ""
	(root :: Frame).Visible = true
	local cam = workspace.CurrentCamera
	if cam then
		Store.layout(cam.ViewportSize.X, cam.ViewportSize.Y)
	end
	Kit.sound("pop")
	Store.refresh()
end

function Store.close()
	if root then
		(root :: Frame).Visible = false
	end
end

function Store.layout(w: number, h: number)
	if w < 320 or h < 240 then
		return
	end
	if panel then
		local s = math.clamp(math.min(math.min(w / 1280, h / 720) * 1.1, (w - 20) / W, (h - 20) / H), 0.45, 1.25)
		local fit = (panel :: Frame):FindFirstChild("Fit") :: UIScale
		fit.Scale = s
	end
end

return Store
