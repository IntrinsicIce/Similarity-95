--!strict
-- DAILY WORD (build prompt 11.2): type guesses at today's secret word; each
-- shows its score on the Core's scale. Your best guesses are listed with
-- bars, 95%+ stamps HIT 95!, a HINT opens after 25 guesses (one per 10), and
-- finding it pays once a day, grows your streak and puts you on today's
-- board. Opened from PLAY off a pad (DAILY WORD) and the Daily Word kiosk.
-- The server holds the word and checks everything (server/Game/DailyWord);
-- nothing typed here is shown to anyone else.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: any)
local Net = require(Shared:WaitForChild("Net") :: any)
local Kit = require(script.Parent:WaitForChild("Kit") :: any)

local DailyPanel = {}

local U = Kit.Colors
local player = Players.LocalPlayer
local root: Frame? = nil
local panel: Frame? = nil
local box: TextBox? = nil
local view: any = nil
local last: any = nil -- the last guess's result
local message = ""
local choices: { string } = {}
DailyPanel.Rows = 10

local W, H = 620, 580

function DailyPanel.isOpen(): boolean
	return root ~= nil and (root :: Frame).Visible
end

local function bandOf(score: number): (string, string)
	for _, b in Config.Bands do
		if score >= b.min then
			return b.key, b.label
		end
	end
	return "cold", "COLD"
end

local function build()
	local g = Instance.new("ScreenGui")
	g.Name = "Hit95Daily"
	g.ResetOnSpawn = false
	g.DisplayOrder = 6
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = player:WaitForChild("PlayerGui")
	local back = Kit.new("TextButton", {
		Name = "Daily",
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
		DailyPanel.close()
	end)
	local cam = workspace.CurrentCamera
	if cam then
		cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			DailyPanel.layout(cam.ViewportSize.X, cam.ViewportSize.Y)
		end)
	end
end

local function sorted(): { any }
	local list = {}
	for _, g in (view and view.guesses) or {} do
		table.insert(list, g)
	end
	table.sort(list, function(a, b)
		return a.s > b.s
	end)
	return list
end

function DailyPanel.send(text: string?)
	local t = text or (box and (box :: TextBox).Text) or ""
	if t == "" then
		return
	end
	local res = Net.invoke("daily.guess", { text = t })
	choices = {}
	if res and res.ok then
		last = res
		message = ""
		if box then
			(box :: TextBox).Text = ""
		end
		if res.found then
			Kit.sound("jackpot")
		elseif res.hit95 then
			Kit.sound("soclose")
		else
			Kit.sound("score")
		end
	elseif res and res.code == "suggest" then
		choices = res.choices or {}
		message = "DID YOU MEAN:"
	else
		message = (res and res.text) or "THAT DIDN'T WORK"
	end
	DailyPanel.reload()
end

function DailyPanel.hint()
	local res = Net.invoke("daily.hint", {})
	if res and res.ok then
		last = { word = res.word, score = res.score, hint = true }
		message = "HINT: " .. res.word
	else
		message = (res and res.text) or "THAT DIDN'T WORK"
	end
	DailyPanel.reload()
end

-- Fetches the player's progress and redraws.
function DailyPanel.reload()
	local res = Net.invoke("daily.get", {})
	if res and res.ok then
		view = res
	end
	DailyPanel.refresh()
end

local function timeLeft(s: number): string
	local h = math.floor(s / 3600)
	local m = math.floor((s % 3600) / 60)
	return string.format("%dh %02dm", h, m)
end

function DailyPanel.refresh()
	if not panel then
		return
	end
	local p = panel :: Frame
	for _, c in p:GetChildren() do
		if not c:IsA("UICorner") and not c:IsA("UIStroke") and not c:IsA("UIScale") and not c:IsA("UIGradient") then
			c:Destroy()
		end
	end
	box = nil
	local v = view or { count = 0, guesses = {}, found = false, streak = 0, hintIn = Config.DailyWord.HintAfter }
	Kit.label({
		Name = "Title",
		Text = "DAILY WORD",
		Size = UDim2.new(1, -120, 0, 40),
		Position = UDim2.new(0.5, 0, 0, 10),
		AnchorPoint = Vector2.new(0.5, 0),
		TextColor3 = U.gold,
		ZIndex = 3,
		Parent = p,
	})
	Kit.label({
		Name = "Sub",
		Text = if v.found
			then string.format("FOUND IT: %s IN %d GUESSES! · STREAK %d", v.word or "", v.count, v.streak)
			else "ONE SECRET WORD FOR EVERYONE. FIND IT IN AS FEW GUESSES AS YOU CAN!",
		Size = UDim2.new(1, -40, 0, 22),
		Position = UDim2.new(0.5, 0, 0, 52),
		AnchorPoint = Vector2.new(0.5, 0),
		FontFace = Kit.BodyHeavy,
		TextColor3 = if v.found then U.green else U.text,
		Stroke = 2,
		MaxText = 14,
		ZIndex = 3,
		Parent = p,
	})

	-- the box and GUESS (or the find)
	if not v.found then
		local b = Kit.new("TextBox", {
			Name = "Box",
			Size = UDim2.new(1, -200, 0, 50),
			Position = UDim2.new(0, 20, 0, 84),
			BackgroundColor3 = Color3.new(1, 1, 1),
			FontFace = Kit.Display,
			TextColor3 = U.ink,
			PlaceholderColor3 = Color3.fromRGB(150, 150, 175),
			PlaceholderText = "TYPE A GUESS",
			Text = "",
			TextSize = 28,
			ClearTextOnFocus = false,
			ZIndex = 4,
			Parent = p,
		})
		Kit.corner(14).Parent = b
		Kit.stroke(U.ink, 4, true).Parent = b
		Kit.new("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }).Parent = b
		b.FocusLost:Connect(function(enter)
			if enter then
				DailyPanel.send()
			end
		end)
		box = b
		Kit.button({
			Name = "Guess",
			Text = "GUESS",
			Color = U.green,
			Size = UDim2.new(0, 160, 0, 50),
			Position = UDim2.new(1, -20, 0, 84),
			AnchorPoint = Vector2.new(1, 0),
			ZIndex = 4,
			Parent = p,
		}, function()
			DailyPanel.send()
		end)
	else
		local winCard = Kit.glassCard({
			Name = "FoundCard",
			Size = UDim2.new(1, -40, 0, 50),
			Position = UDim2.new(0.5, 0, 0, 84),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = U.gold:Lerp(Color3.fromRGB(34, 14, 82), 0.78),
			ZIndex = 3,
			Parent = p,
		}, U.gold, 3)
		Kit.label({
			Name = "Found",
			Text = string.format("★ +%d COINS · A NEW WORD TOMORROW ★", v.reward or Config.DailyWord.Coins),
			Size = UDim2.new(1, -24, 1, -8),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			TextColor3 = U.gold,
			MaxText = 22,
			ZIndex = 4,
			Parent = winCard,
		})
	end

	-- the last guess, big, with its band and HIT 95!
	local y = 144
	if last and not v.found then
		local key, label = bandOf(last.score)
		local bCol = Kit.bandColor(key)
		local card = Kit.glassCard({
			Name = "Last",
			Size = UDim2.new(1, -40, 0, 48),
			Position = UDim2.new(0, 20, 0, y),
			BackgroundColor3 = bCol:Lerp(Color3.fromRGB(28, 12, 72), 0.78),
			ZIndex = 3,
			Parent = p,
		}, if last.hit95 then U.gold else bCol, if last.hit95 then 3.5 else 2.5)
		local meter = Kit.new("Frame", {
			Size = UDim2.new(math.clamp(last.score / 100, 0.04, 1), 0, 1, 0),
			BackgroundColor3 = bCol,
			BackgroundTransparency = 0.72,
			BorderSizePixel = 0,
			ZIndex = 3,
			Parent = card,
		})
		Kit.corner(12).Parent = meter
		Kit.label({
			Text = last.word,
			Size = UDim2.new(0.5, -10, 1, -8),
			Position = UDim2.new(0, 14, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxText = 28,
			ZIndex = 4,
			Parent = card,
		})
		Kit.label({
			Name = "Score",
			Text = string.format("%.1f%% %s", last.score, if last.hit95 then "HIT 95!" else label),
			Size = UDim2.new(0.5, -10, 1, -8),
			Position = UDim2.new(1, -14, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = if last.hit95 then U.gold else bCol,
			MaxText = 28,
			ZIndex = 4,
			Parent = card,
		})
	end
	y += 56

	-- spelling help
	if #choices > 0 then
		for i, c in choices do
			Kit.button({
				Name = "Choice" .. i,
				Text = c,
				Color = U.blue,
				Size = UDim2.new(0, 150, 0, 34),
				Position = UDim2.new(0, 170 + (i - 1) * 160, 0, y - 52),
				ZIndex = 6,
				Parent = p,
			}, function()
				DailyPanel.send(c)
			end)
		end
	end

	-- your best guesses
	Kit.label({
		Name = "Count",
		Text = string.format("YOUR BEST GUESSES · %d GUESSES SO FAR", v.count),
		Size = UDim2.new(1, -40, 0, 20),
		Position = UDim2.new(0, 20, 0, y),
		TextXAlignment = Enum.TextXAlignment.Left,
		FontFace = Kit.BodyHeavy,
		TextColor3 = U.muted,
		Stroke = 2,
		MaxText = 14,
		ZIndex = 3,
		Parent = p,
	})
	y += 24
	local list = sorted()
	for i = 1, math.min(DailyPanel.Rows, #list) do
		local g = list[i]
		local key = bandOf(g.s)
		local bCol = Kit.bandColor(key)
		local row = Kit.glassCard(
			{
				Name = "Row" .. i,
				Size = UDim2.new(1, -40, 0, 24),
				Position = UDim2.new(0, 20, 0, y + (i - 1) * 27),
				BackgroundColor3 = Color3.fromRGB(22, 9, 56),
				BackgroundTransparency = 0.06,
				ZIndex = 3,
				Parent = p,
			},
			if g.s >= 95 then U.gold elseif i == 1 then bCol else Color3.fromRGB(85, 58, 160),
			if g.s >= 95 then 2.5 else 1.5
		)
		local fill = Kit.new("Frame", {
			Size = UDim2.new(math.clamp(g.s / 100, 0.03, 1), 0, 1, 0),
			BackgroundColor3 = bCol,
			BackgroundTransparency = 0.4,
			BorderSizePixel = 0,
			ZIndex = 3,
			Parent = row,
		})
		Kit.corner(10).Parent = fill
		Kit.new("UIGradient", {
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(180, 180, 210)),
		}).Parent =
			fill
		Kit.label({
			Text = g.w .. (if g.hint then " (HINT)" else ""),
			Size = UDim2.new(0.7, 0, 1, -4),
			Position = UDim2.new(0, 10, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			TextXAlignment = Enum.TextXAlignment.Left,
			FontFace = Kit.BodyHeavy,
			Stroke = 2,
			MaxText = 15,
			ZIndex = 4,
			Parent = row,
		})
		Kit.label({
			Text = string.format("%.1f%%", g.s),
			Size = UDim2.new(0.3, -10, 1, -4),
			Position = UDim2.new(1, -10, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = if g.s >= 95 then U.gold else Color3.new(1, 1, 1),
			Stroke = 2,
			MaxText = 15,
			ZIndex = 4,
			Parent = row,
		})
	end

	-- HINT, the message, today's finds and the reset, CLOSE
	if not v.found then
		local hb = Kit.button({
			Name = "Hint",
			Text = if v.hintReady then "HINT" else string.format("HINT IN %d", v.hintIn or 0),
			Color = U.pink,
			Size = UDim2.new(0, 150, 0, 40),
			Position = UDim2.new(0, 20, 1, -12),
			AnchorPoint = Vector2.new(0, 1),
			ZIndex = 5,
			Parent = p,
		}, function()
			if view and view.hintReady then
				DailyPanel.hint()
			end
		end)
		if not v.hintReady then
			Kit.setEnabled(hb, false)
		end
	end
	Kit.label({
		Name = "Message",
		Text = message,
		Size = UDim2.new(1, -40, 0, 22),
		Position = UDim2.new(0, 20, 1, -86),
		TextXAlignment = Enum.TextXAlignment.Left,
		FontFace = Kit.BodyHeavy,
		TextColor3 = U.gold,
		Stroke = 2,
		MaxText = 15,
		ZIndex = 4,
		Parent = p,
	})
	Kit.label({
		Name = "Finds",
		Text = string.format("%d FOUND IT TODAY\nNEW WORD IN %s", v.finds or 0, timeLeft(v.resetIn or 0)),
		Size = UDim2.new(0, 240, 0, 34),
		Position = UDim2.new(0.5, 0, 1, -14),
		AnchorPoint = Vector2.new(0.5, 1),
		FontFace = Kit.BodyHeavy,
		TextColor3 = U.muted,
		Stroke = 2,
		MaxText = 12,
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
		DailyPanel.close()
	end)
end

function DailyPanel.open()
	if not root then
		build()
	end
	message = ""
	last = nil
	choices = {}
	(root :: Frame).Visible = true
	local cam = workspace.CurrentCamera
	if cam then
		DailyPanel.layout(cam.ViewportSize.X, cam.ViewportSize.Y)
	end
	Kit.sound("pop")
	DailyPanel.reload()
end

function DailyPanel.close()
	if root then
		(root :: Frame).Visible = false
	end
end

function DailyPanel.layout(w: number, h: number)
	if w < 320 or h < 240 then
		return
	end
	if panel then
		local s = math.clamp(math.min(math.min(w / 1280, h / 720) * 1.1, (w - 20) / W, (h - 20) / H), 0.45, 1.25)
		local fit = (panel :: Frame):FindFirstChild("Fit") :: UIScale
		fit.Scale = s
	end
end

return DailyPanel
