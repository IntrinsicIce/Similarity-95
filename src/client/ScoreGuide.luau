--!strict
-- HOW SCORES WORK: the owner's three dimensions of word similarity, always one
-- tap away (the "?" beside SETTINGS, in the lobby and in every game, and from
-- the HOW TO PLAY kiosk). Three cards, each with an emblem drawn from frames:
--   SAME MEANING  (semantic distance: opposites high, unrelated words low)
--   GO TOGETHER   (contextual symbiosis: how often two words appear together)
--   LINKED        (relational structure: group and member, second meanings)
-- Simple words for Roblox players (the owner: "make it simple").
-- The words are kept in ScoreGuide.Cards so tests and the docs read the same.
local Players = game:GetService("Players")
local Kit = require(script.Parent:WaitForChild("Kit") :: any)

local ScoreGuide = {}

local U = Kit.Colors
local player = Players.LocalPlayer
local root: TextButton? = nil
local panel: Frame? = nil

local W, H = 900, 520

ScoreGuide.Title = "HOW SCORES WORK"
ScoreGuide.Sub = "3 THINGS THE CORE CHECKS"
-- (tag: the owner's name for each dimension, kept for the docs; the card
-- itself stays simple for Roblox players)
ScoreGuide.Cards = {
	{
		key = "Meaning",
		title = "SAME MEANING",
		tag = "SEMANTIC DISTANCE",
		color = Color3.fromRGB(255, 95, 174),
		body = "Words that mean nearly the same score high. Opposites too! Random words score low.",
		example = { "HOT", "COLD" },
	},
	{
		key = "Together",
		title = "GO TOGETHER",
		tag = "CONTEXTUAL SYMBIOSIS",
		color = Color3.fromRGB(61, 214, 255),
		body = "Words you often see next to each other score high.",
		example = { "PEANUT", "BUTTER" },
	},
	{
		key = "Links",
		title = "LINKED",
		tag = "RELATIONAL STRUCTURE",
		color = Color3.fromRGB(255, 210, 63),
		body = "A group and something in it score high. So can a word's other meaning!",
		example = { "FRUIT", "APPLE" },
	},
}
ScoreGuide.Footer = "HIT 95% AND YOUR CLUE IS SUPER CLOSE!"

function ScoreGuide.isOpen(): boolean
	return root ~= nil and (root :: TextButton).Visible
end

-- Emblems: drawn from frames, one per card.
local function circle(parent: Instance, size: number, x: number, y: number, color: Color3, alpha: number)
	local c = Kit.new("Frame", {
		Size = UDim2.new(0, size, 0, size),
		Position = UDim2.new(0.5, x, 0.5, y),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = color,
		BackgroundTransparency = alpha,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = parent,
	})
	Kit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }).Parent = c
	Kit.stroke(Color3.new(1, 1, 1), 3, true).Parent = c
	return c
end

local function bar(parent: Instance, w: number, h: number, x: number, y: number, rot: number, color: Color3)
	local b = Kit.new("Frame", {
		Size = UDim2.new(0, w, 0, h),
		Position = UDim2.new(0.5, x, 0.5, y),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Rotation = rot,
		BackgroundColor3 = color,
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = parent,
	})
	Kit.new("UICorner", { CornerRadius = UDim.new(0.5, 0) }).Parent = b
	return b
end

local Emblems = {}
-- two meanings overlapping
Emblems.Meaning = function(e: Frame, c: Color3)
	circle(e, 62, -18, 0, c, 0.35)
	circle(e, 62, 18, 0, Color3.fromRGB(143, 99, 255), 0.35)
	circle(e, 14, 0, 0, Color3.new(1, 1, 1), 0)
end
-- two words joined
Emblems.Together = function(e: Frame, c: Color3)
	bar(e, 92, 8, 0, 0, 0, Color3.new(1, 1, 1))
	for _, x in { -40, 40 } do
		local chip = Kit.new("Frame", {
			Size = UDim2.new(0, 40, 0, 30),
			Position = UDim2.new(0.5, x, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			BackgroundColor3 = c,
			BorderSizePixel = 0,
			ZIndex = 5,
			Parent = e,
		})
		Kit.corner(8).Parent = chip
		Kit.stroke(Color3.new(1, 1, 1), 3, true).Parent = chip
	end
end
-- a group and its members
Emblems.Links = function(e: Frame, c: Color3)
	for _, x in { -34, 0, 34 } do
		local dx = x
		local len = math.sqrt(dx * dx + 34 * 34)
		bar(e, 5, len, dx / 2, 0, -math.deg(math.atan2(dx, 34)), Color3.new(1, 1, 1))
		circle(e, 20, x, 17, Color3.fromRGB(143, 99, 255), 0)
	end
	circle(e, 28, 0, -17, c, 0)
end

local function card(p: Frame, i: number, def: any)
	local cw, ch = 268, 336
	local x = 24 + (i - 1) * (cw + 18)
	local c = Kit.new("Frame", {
		Name = def.key,
		Size = UDim2.new(0, cw, 0, ch),
		Position = UDim2.new(0, x, 0, 96),
		BackgroundColor3 = U.card,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = p,
	})
	Kit.corner(18).Parent = c
	Kit.stroke(def.color, 3, true).Parent = c
	-- a soft glow down the card in its colour
	local glow = Instance.new("UIGradient")
	glow.Rotation = 90
	glow.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.new(0.78, 0.78, 0.9))
	glow.Parent = c
	local badge = Kit.new("Frame", {
		Name = "Emblem",
		Size = UDim2.new(0, 120, 0, 92),
		Position = UDim2.new(0.5, 0, 0, 14),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = U.ink,
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = c,
	})
	Kit.corner(16).Parent = badge
	Emblems[def.key](badge, def.color)
	Kit.label({
		Name = "Title",
		Text = def.title,
		Size = UDim2.new(1, -24, 0, 34),
		Position = UDim2.new(0.5, 0, 0, 114),
		AnchorPoint = Vector2.new(0.5, 0),
		TextColor3 = def.color,
		MaxText = 32,
		ZIndex = 5,
		Parent = c,
	})
	Kit.label({
		Name = "Body",
		Text = string.upper(def.body),
		Size = UDim2.new(1, -28, 0, 120),
		Position = UDim2.new(0.5, 0, 0, 158),
		AnchorPoint = Vector2.new(0.5, 0),
		FontFace = Kit.BodyHeavy,
		Stroke = 1.5,
		ZIndex = 5,
		Parent = c,
		-- a fixed size, wrapped (scaled wrapped text came out tiny)
		TextScaled = false,
		TextSize = 19,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Center,
	})
	-- the example pair: two chips and a plus
	for k, word in def.example do
		local chip = Kit.label({
			Name = "Example" .. k,
			Text = word,
			Size = UDim2.new(0, 100, 0, 30),
			Position = UDim2.new(0.5, if k == 1 then -64 else 64, 1, -16),
			AnchorPoint = Vector2.new(0.5, 1),
			BackgroundTransparency = 0,
			BackgroundColor3 = def.color,
			TextColor3 = U.ink,
			Stroke = false,
			MaxText = 18,
			ZIndex = 5,
			Parent = c,
		})
		Kit.corner(10).Parent = chip
	end
	Kit.label({
		Text = "+",
		Size = UDim2.new(0, 22, 0, 30),
		Position = UDim2.new(0.5, 0, 1, -16),
		AnchorPoint = Vector2.new(0.5, 1),
		ZIndex = 5,
		Parent = c,
	})
end

local function build()
	local g = Instance.new("ScreenGui")
	g.Name = "Hit95ScoreGuide"
	g.ResetOnSpawn = false
	g.DisplayOrder = 7
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = player:WaitForChild("PlayerGui")
	local back = Kit.new("TextButton", {
		Name = "ScoreGuide",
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
	local p = Kit.panel({
		Name = "Board",
		Size = UDim2.new(0, W, 0, H),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = 2,
		Active = true,
		Parent = back,
	})
	panel = p
	Kit.new("UIScale", { Name = "Fit" }).Parent = p
	back.Activated:Connect(function()
		ScoreGuide.close()
	end)
	Kit.label({
		Name = "Title",
		Text = ScoreGuide.Title,
		Size = UDim2.new(1, -140, 0, 44),
		Position = UDim2.new(0.5, 0, 0, 14),
		AnchorPoint = Vector2.new(0.5, 0),
		TextColor3 = U.gold,
		MaxText = 40,
		ZIndex = 4,
		Parent = p,
	})
	Kit.label({
		Name = "Sub",
		Text = ScoreGuide.Sub,
		Size = UDim2.new(1, -140, 0, 22),
		Position = UDim2.new(0.5, 0, 0, 60),
		AnchorPoint = Vector2.new(0.5, 0),
		FontFace = Kit.BodyHeavy,
		Stroke = 2,
		MaxText = 18,
		ZIndex = 4,
		Parent = p,
	})
	for i, def in ScoreGuide.Cards do
		card(p, i, def)
	end
	Kit.label({
		Name = "Footer",
		Text = ScoreGuide.Footer,
		Size = UDim2.new(1, -60, 0, 40),
		Position = UDim2.new(0.5, 0, 1, -16),
		AnchorPoint = Vector2.new(0.5, 1),
		Stroke = 2,
		MaxText = 20,
		TextColor3 = U.gold,
		ZIndex = 4,
		Parent = p,
	})
	Kit.button({
		Name = "Close",
		Text = "X",
		Size = UDim2.new(0, 44, 0, 44),
		Position = UDim2.new(1, -12, 0, 12),
		AnchorPoint = Vector2.new(1, 0),
		ZIndex = 5,
		Parent = p,
	}, function()
		ScoreGuide.close()
	end)
	local cam = workspace.CurrentCamera
	if cam then
		cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			ScoreGuide.layout(cam.ViewportSize.X, cam.ViewportSize.Y)
		end)
	end
end

function ScoreGuide.open()
	if not root then
		build()
	end
	(root :: TextButton).Visible = true
	local cam = workspace.CurrentCamera
	if cam then
		ScoreGuide.layout(cam.ViewportSize.X, cam.ViewportSize.Y)
	end
	Kit.sound("pop")
end

function ScoreGuide.close()
	if root then
		(root :: TextButton).Visible = false
	end
end

function ScoreGuide.toggle()
	if ScoreGuide.isOpen() then
		ScoreGuide.close()
	else
		ScoreGuide.open()
	end
end

-- Never sized from a start-up viewport of a few pixels (the owner's
-- invisible-backdrop bug): ignore tiny screens, floor the scale.
function ScoreGuide.layout(w: number, h: number)
	if w < 320 or h < 240 or not panel then
		return
	end
	local s = math.clamp(math.min(math.min(w / 1280, h / 720) * 1.1, (w - 20) / W, (h - 20) / H), 0.45, 1.25)
	local fit = (panel :: Frame):FindFirstChild("Fit") :: UIScale
	fit.Scale = s
end

return ScoreGuide
