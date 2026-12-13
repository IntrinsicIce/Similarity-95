--!strict
-- The tutorial offer (build prompt 16, handoff 10.8). On a player's first
-- launch (never offered, nothing played) a card offers the tutorial for a
-- big one-time reward: "+500 COINS" on a sticker, "This offer only shows
-- once!", PLAY TUTORIAL / NO THANKS. The server saves that it was offered as
-- it shows. NO THANKS asks once more, saying what's lost; a second no gives
-- the reward up (tutorial.decline). The HOW TO PLAY kiosk opens the card in
-- replay mode (the reward only if it's still open).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net") :: any)
local Kit = require(script.Parent:WaitForChild("Kit") :: any)

local TutorialCard = {}

local U = Kit.Colors
local player = Players.LocalPlayer
local root: Frame? = nil
local panel: Frame? = nil
local data: any = nil
local mode = "offer" -- "offer" | "sure" | "replay"
TutorialCard.shown = false -- (the first-launch card, once a session)
TutorialCard.onRules = nil :: (() -> ())?

local W, H = 520, 340

function TutorialCard.isOpen(): boolean
	return root ~= nil and (root :: Frame).Visible
end

local function build()
	local g = Instance.new("ScreenGui")
	g.Name = "Hit95Tutorial"
	g.ResetOnSpawn = false
	g.DisplayOrder = 8
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = player:WaitForChild("PlayerGui")
	local back = Kit.new("Frame", {
		Name = "Tutorial",
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(16, 6, 40),
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		Visible = false,
		Active = true,
		Parent = g,
	})
	root = back
	panel = Kit.panel({
		Name = "Card",
		Size = UDim2.new(0, W, 0, H),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = 2,
		Active = true,
		Parent = back,
	})
	Kit.new("UIScale", { Name = "Fit" }).Parent = panel
	local cam = workspace.CurrentCamera
	if cam then
		cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			TutorialCard.layout(cam.ViewportSize.X, cam.ViewportSize.Y)
		end)
	end
end

local function reward(): number
	return (data and data.tutorialReward) or 0
end

-- Should the first-launch card show? (never offered, nothing played yet)
function TutorialCard.shouldOffer(view: any): boolean
	return type(view) == "table"
		and type(view.tutorial) == "table"
		and view.tutorial.offered == false
		and (view.stats == nil or (view.stats.games or 0) == 0)
end

function TutorialCard.setData(view: any)
	if type(view) == "table" then
		data = view
	end
end

local function start()
	TutorialCard.close()
	local r = Net.invoke("tutorial.start", {})
	if r and not r.ok and TutorialCard.onMessage then
		TutorialCard.onMessage(r.text or "THE TUTORIAL ISN'T READY")
	end
end
TutorialCard.onMessage = nil :: ((string) -> ())?

local function label(p: Frame, props: { [string]: any })
	props.ZIndex = 4
	props.Parent = p
	return Kit.label(props)
end

function TutorialCard.refresh()
	if not panel then
		return
	end
	local p = panel :: Frame
	for _, c in p:GetChildren() do
		if not c:IsA("UICorner") and not c:IsA("UIStroke") and not c:IsA("UIScale") and not c:IsA("UIGradient") then
			c:Destroy()
		end
	end
	local coins = reward()
	if mode == "offer" or mode == "replay" then
		label(p, {
			Name = "Title",
			Text = if mode == "offer" then "WELCOME TO HIT 95!" else "HOW TO PLAY",
			Size = UDim2.new(1, -40, 0, 44),
			Position = UDim2.new(0.5, 0, 0, 14),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = U.gold,
		})
		label(p, {
			Text = "PLAY A QUICK TUTORIAL GAME WITH THE TUTORIAL HOST: SET A WORD, GIVE CLUES, GUESS.",
			Size = UDim2.new(1, -60, 0, 44),
			Position = UDim2.new(0.5, 0, 0, 64),
			AnchorPoint = Vector2.new(0.5, 0),
			FontFace = Kit.BodyHeavy,
			Stroke = 2,
			MaxText = 16,
		})
		if coins > 0 then
			-- the reward sticker with luminous gold gradient
			local sticker = Kit.label({
				Name = "Reward",
				Text = string.format("★ +%d COINS ★", coins),
				Size = UDim2.new(0, 286, 0, 64),
				Position = UDim2.new(0.5, 0, 0, 118),
				AnchorPoint = Vector2.new(0.5, 0),
				BackgroundTransparency = 0,
				BackgroundColor3 = U.gold,
				TextColor3 = U.ink,
				Rotation = -3,
				Stroke = 0,
				MaxText = 36,
				ZIndex = 4,
				Parent = p,
			})
			Kit.corner(16).Parent = sticker
			Kit.stroke(Color3.fromRGB(255, 245, 200), 3.5, true).Parent = sticker
			Kit.new("UIGradient", {
				Rotation = 90,
				Color = ColorSequence.new(Color3.fromRGB(255, 245, 160), Color3.fromRGB(255, 185, 28)),
			}).Parent =
				sticker
			if mode == "offer" then
				label(p, {
					Name = "Once",
					Text = "THIS OFFER ONLY SHOWS ONCE!",
					Size = UDim2.new(1, -60, 0, 24),
					Position = UDim2.new(0.5, 0, 0, 192),
					AnchorPoint = Vector2.new(0.5, 0),
					TextColor3 = U.pink,
					MaxText = 20,
				})
			end
		end
		Kit.button({
			Name = "PlayTutorial",
			Text = "LET'S PLAY!",
			Color = U.green,
			Size = UDim2.new(0, 230, 0, 54),
			Position = UDim2.new(0.5, -8, 1, -18),
			AnchorPoint = Vector2.new(1, 1),
			ZIndex = 5,
			Parent = p,
		}, start)
		Kit.button({
			Name = "NoThanks",
			Text = if mode == "offer" then "NO THANKS" else "RULES",
			Color = U.disabled,
			Size = UDim2.new(0, 230, 0, 54),
			Position = UDim2.new(0.5, 8, 1, -18),
			AnchorPoint = Vector2.new(0, 1),
			ZIndex = 5,
			Parent = p,
		}, function()
			if mode == "offer" then
				mode = "sure"
				TutorialCard.refresh()
			else
				TutorialCard.close()
				if TutorialCard.onRules then
					TutorialCard.onRules()
				end
			end
		end)
		if mode == "replay" then
			Kit.button({
				Name = "Close",
				Text = "X",
				Size = UDim2.new(0, 44, 0, 44),
				Position = UDim2.new(1, -10, 0, 10),
				AnchorPoint = Vector2.new(1, 0),
				ZIndex = 5,
				Parent = p,
			}, function()
				TutorialCard.close()
			end)
		end
	else
		-- the second ask
		label(p, {
			Name = "Title",
			Text = "ARE YOU SURE?",
			Size = UDim2.new(1, -40, 0, 44),
			Position = UDim2.new(0.5, 0, 0, 20),
			AnchorPoint = Vector2.new(0.5, 0),
			TextColor3 = U.gold,
		})
		label(p, {
			Name = "Lose",
			Text = string.format("YOU'LL MISS OUT ON %d COINS. THIS OFFER WON'T COME BACK!", coins),
			Size = UDim2.new(1, -60, 0, 70),
			Position = UDim2.new(0.5, 0, 0, 84),
			AnchorPoint = Vector2.new(0.5, 0),
			FontFace = Kit.BodyHeavy,
			Stroke = 2,
			MaxText = 20,
		})
		Kit.button({
			Name = "PlayTutorial",
			Text = "OK, PLAY IT!",
			Color = U.green,
			Size = UDim2.new(0, 230, 0, 54),
			Position = UDim2.new(0.5, -8, 1, -18),
			AnchorPoint = Vector2.new(1, 1),
			ZIndex = 5,
			Parent = p,
		}, start)
		Kit.button({
			Name = "Skip",
			Text = "SKIP IT",
			Color = U.disabled,
			Size = UDim2.new(0, 230, 0, 54),
			Position = UDim2.new(0.5, 8, 1, -18),
			AnchorPoint = Vector2.new(0, 1),
			ZIndex = 5,
			Parent = p,
		}, function()
			Net.invoke("tutorial.decline", {})
			TutorialCard.close()
		end)
	end
end

-- The first-launch offer: saved on the server the moment it shows.
function TutorialCard.offer()
	TutorialCard.shown = true
	mode = "offer"
	TutorialCard.show()
	task.spawn(function()
		Net.invoke("tutorial.offered", {})
	end)
end

-- From the HOW TO PLAY kiosk.
function TutorialCard.replay()
	mode = "replay"
	TutorialCard.show()
end

function TutorialCard.show()
	if not root then
		build()
	end
	(root :: Frame).Visible = true
	local cam = workspace.CurrentCamera
	if cam then
		TutorialCard.layout(cam.ViewportSize.X, cam.ViewportSize.Y)
	end
	Kit.sound("pop")
	TutorialCard.refresh()
end

function TutorialCard.close()
	if root then
		(root :: Frame).Visible = false
	end
end

function TutorialCard.layout(w: number, h: number)
	if w < 320 or h < 240 then
		return
	end
	if panel then
		local s = math.clamp(math.min(math.min(w / 1280, h / 720) * 1.1, (w - 20) / W, (h - 20) / H), 0.45, 1.25)
		local fit = (panel :: Frame):FindFirstChild("Fit") :: UIScale
		fit.Scale = s
	end
end

return TutorialCard
