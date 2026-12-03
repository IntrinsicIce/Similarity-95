--!strict
-- GIFTS & QUESTS (build prompt 15): the welcome gift, the daily gift with its
-- 7-day streak laid out, today's three quests and the week's quest, each with
-- a bar and CLAIM. Opened from the lobby's QUESTS button (it carries a red
-- "!" while something is waiting) and by itself once in the lobby when a gift
-- is waiting. The server checks and pays everything (server/Services/Progress).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Quests = require(Shared:WaitForChild("Quests") :: any)
local Net = require(Shared:WaitForChild("Net") :: any)
local Util = require(Shared:WaitForChild("Util") :: any)
local Kit = require(script.Parent:WaitForChild("Kit") :: any)

local QuestBoard = {}

local U = Kit.Colors
local player = Players.LocalPlayer
local root: Frame? = nil
local panel: Frame? = nil
local data: any = nil
local message = ""
local messageColor = U.gold
QuestBoard.autoOpened = false
QuestBoard.lastClaim = nil :: any

local W, H = 640, 520

function QuestBoard.isOpen(): boolean
	return root ~= nil and (root :: Frame).Visible
end

local function build()
	local g = Instance.new("ScreenGui")
	g.Name = "Hit95Quests"
	g.ResetOnSpawn = false
	g.DisplayOrder = 6
	g.IgnoreGuiInset = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = player:WaitForChild("PlayerGui")
	-- a full-screen panel dims the world behind it (handoff 8.2)
	local back = Kit.new("TextButton", {
		Name = "Quests",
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
		Active = true, -- (clicks on the board stay on the board)
		Parent = back,
	})
	Kit.new("UIScale", { Name = "Fit" }).Parent = panel
	-- a click on the dark backdrop closes the board
	back.Activated:Connect(function()
		QuestBoard.close()
	end)
	-- re-fit whenever the window changes size
	local cam = workspace.CurrentCamera
	if cam then
		cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			QuestBoard.layout(cam.ViewportSize.X, cam.ViewportSize.Y)
		end)
	end
end

local function claimedAll(): boolean
	return data == nil or not data.claimWaiting
end

local function bar(parent: Instance, x: number, y: number, w: number, frac: number, done: boolean)
	local back = Kit.new("Frame", {
		Name = "Bar",
		Size = UDim2.new(0, w, 0, 12),
		Position = UDim2.new(0, x, 0, y),
		BackgroundColor3 = U.ink,
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = parent,
	})
	Kit.corner(6).Parent = back
	local fill = Kit.new("Frame", {
		Name = "Fill",
		Size = UDim2.new(math.clamp(frac, 0, 1), 0, 1, 0),
		BackgroundColor3 = if done then U.green else U.gold,
		BorderSizePixel = 0,
		ZIndex = 5,
		Parent = back,
	})
	Kit.corner(6).Parent = fill
end

local function claim(action: string, which: any)
	local r = Net.invoke(action, { which = which })
	QuestBoard.lastClaim = r
	if r and r.ok then
		message = "+" .. string.upper(r.text or "")
		messageColor = U.green
		Kit.sound("fanfare")
	else
		message = r and r.err or "That didn't work. Try again."
		messageColor = U.pink
	end
	QuestBoard.refresh()
end

local function questRow(parent: Instance, y: number, q: any, which: any, weekly: boolean)
	local def = Quests.ById[q.id]
	if not def then
		return
	end
	local done = q.progress >= def.goal
	local card = Kit.new("Frame", {
		Name = "Quest_" .. tostring(which),
		Size = UDim2.new(1, -32, 0, 52),
		Position = UDim2.new(0, 16, 0, y),
		BackgroundColor3 = if weekly then Color3.fromRGB(91, 47, 196) else U.card,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = parent,
	})
	Kit.corner(12).Parent = card
	Kit.label({
		Name = "Text",
		Text = string.upper(def.text),
		Size = UDim2.new(0, 340, 0, 22),
		Position = UDim2.new(0, 12, 0, 5),
		TextXAlignment = Enum.TextXAlignment.Left,
		FontFace = Kit.BodyHeavy,
		Stroke = 2,
		MaxText = 17,
		ZIndex = 4,
		Parent = card,
	})
	bar(card, 12, 32, 250, q.progress / def.goal, done)
	Kit.label({
		Name = "Count",
		Text = string.format("%d/%d", q.progress, def.goal),
		Size = UDim2.new(0, 70, 0, 18),
		Position = UDim2.new(0, 270, 0, 29),
		TextXAlignment = Enum.TextXAlignment.Left,
		FontFace = Kit.BodyHeavy,
		Stroke = 2,
		MaxText = 15,
		ZIndex = 4,
		Parent = card,
	})
	Kit.label({
		Name = "Reward",
		Text = string.upper(Quests.describe(def.reward)),
		Size = UDim2.new(0, 124, 0, 22),
		Position = UDim2.new(1, -244, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		TextColor3 = U.gold,
		Stroke = 2,
		MaxText = 16,
		ZIndex = 4,
		Parent = card,
	})
	if q.claimed then
		Kit.label({
			Name = "Claimed",
			Text = "CLAIMED",
			Size = UDim2.new(0, 104, 0, 36),
			Position = UDim2.new(1, -10, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			TextColor3 = U.green,
			MaxText = 18,
			ZIndex = 4,
			Parent = card,
		})
	else
		local b = Kit.button({
			Name = "Claim",
			Text = "CLAIM",
			Color = U.green,
			Shadow = Color3.fromRGB(30, 160, 70),
			Size = UDim2.new(0, 104, 0, 38),
			Position = UDim2.new(1, -10, 0.5, -2),
			AnchorPoint = Vector2.new(1, 0.5),
			ZIndex = 5,
			Parent = card,
		}, function()
			claim("quest.claim", which)
		end)
		if not done then
			Kit.setEnabled(b, false)
		end
	end
end

function QuestBoard.refresh()
	if not panel or not data then
		return
	end
	local p = panel :: Frame
	for _, c in p:GetChildren() do
		if not c:IsA("UICorner") and not c:IsA("UIStroke") and not c:IsA("UIScale") then
			c:Destroy()
		end
	end
	Kit.label({
		Name = "Title",
		Text = "GIFTS & QUESTS",
		Size = UDim2.new(1, -120, 0, 40),
		Position = UDim2.new(0.5, 0, 0, 10),
		AnchorPoint = Vector2.new(0.5, 0),
		TextColor3 = U.gold,
		ZIndex = 3,
		Parent = p,
	})

	-- Gifts: the welcome gift until it's opened, then the daily streak.
	local gifts = data.gifts or { welcome = true, day = -1, streak = 0 }
	local step = data.giftStep
	local y = 60
	local giftRow = Kit.new("Frame", {
		Name = "Gifts",
		Size = UDim2.new(1, -32, 0, 112),
		Position = UDim2.new(0, 16, 0, y),
		BackgroundColor3 = U.card,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = p,
	})
	Kit.corner(14).Parent = giftRow
	if not gifts.welcome then
		Kit.label({
			Text = "WELCOME TO HIT 95!",
			Size = UDim2.new(0, 360, 0, 34),
			Position = UDim2.new(0, 16, 0, 16),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = U.gold,
			ZIndex = 4,
			Parent = giftRow,
		})
		Kit.label({
			Text = string.upper(Quests.describe(Quests.Gifts.welcome))
				.. ": ENOUGH FOR YOUR FIRST AURA CRATE AFTER A GAME",
			Size = UDim2.new(0, 360, 0, 40),
			Position = UDim2.new(0, 16, 0, 56),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			FontFace = Kit.BodyHeavy,
			Stroke = 2,
			MaxText = 16,
			ZIndex = 4,
			Parent = giftRow,
		})
		Kit.button({
			Name = "OpenWelcome",
			Text = "OPEN GIFT",
			Size = UDim2.new(0, 190, 0, 50),
			Position = UDim2.new(1, -16, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			ZIndex = 5,
			Parent = giftRow,
		}, function()
			claim("gift.claim", "welcome")
		end)
	else
		-- seven boxes: days already opened in this streak, today, days to come
		local today = step or ((gifts.streak - 1) % #Quests.Gifts.daily + 1)
		Kit.label({
			Text = if step then "DAILY GIFT: DAY " .. step else "DAILY GIFT: COME BACK TOMORROW",
			Size = UDim2.new(0, 380, 0, 26),
			Position = UDim2.new(0, 14, 0, 6),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = U.gold,
			MaxText = 20,
			ZIndex = 4,
			Parent = giftRow,
		})
		local boxW = 54
		for i, reward in Quests.Gifts.daily do
			local past = i < today or (i == today and not step)
			local box = Kit.new("Frame", {
				Name = "Day" .. i,
				Size = UDim2.new(0, boxW, 0, 64),
				Position = UDim2.new(0, 14 + (i - 1) * (boxW + 6), 0, 38),
				BackgroundColor3 = if i == today and step
					then U.gold
					elseif past then Color3.fromRGB(40, 140, 90)
					else U.panel,
				BorderSizePixel = 0,
				ZIndex = 4,
				Parent = giftRow,
			})
			Kit.corner(10).Parent = box
			Kit.label({
				Text = "DAY " .. i,
				Size = UDim2.new(1, -6, 0, 16),
				Position = UDim2.new(0.5, 0, 0, 4),
				AnchorPoint = Vector2.new(0.5, 0),
				Stroke = 2,
				MaxText = 12,
				ZIndex = 5,
				Parent = box,
			})
			Kit.label({
				Text = if past then "DONE" else tostring(reward.coins),
				Size = UDim2.new(1, -6, 0, 24),
				Position = UDim2.new(0.5, 0, 0, 22),
				AnchorPoint = Vector2.new(0.5, 0),
				Stroke = 2,
				MaxText = 20,
				ZIndex = 5,
				Parent = box,
			})
			if reward.gems and not past then
				Kit.label({
					Text = "+" .. reward.gems .. " GEMS",
					Size = UDim2.new(1, -4, 0, 12),
					Position = UDim2.new(0.5, 0, 0, 48),
					AnchorPoint = Vector2.new(0.5, 0),
					TextColor3 = U.pink,
					Stroke = 1,
					MaxText = 11,
					ZIndex = 5,
					Parent = box,
				})
			end
		end
		local b = Kit.button({
			Name = "OpenDaily",
			Text = if step then "OPEN" else "OPENED",
			Size = UDim2.new(0, 130, 0, 50),
			Position = UDim2.new(1, -14, 0, 44),
			AnchorPoint = Vector2.new(1, 0),
			ZIndex = 5,
			Parent = giftRow,
		}, function()
			claim("gift.claim", "daily")
		end)
		if not step then
			Kit.setEnabled(b, false)
		end
	end

	-- Quests: today's three, then the week's.
	y += 122
	Kit.label({
		Text = "TODAY'S QUESTS · NEW IN " .. Util.formatDuration(Util.secondsUntilReset()),
		Size = UDim2.new(1, -40, 0, 22),
		Position = UDim2.new(0, 20, 0, y),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = U.muted,
		Stroke = 2,
		MaxText = 16,
		ZIndex = 3,
		Parent = p,
	})
	y += 26
	for i, q in (data.quests and data.quests.list) or {} do
		questRow(p, y, q, i, false)
		y += 58
	end
	if data.weekly and data.weekly.id ~= "" then
		Kit.label({
			Text = "THIS WEEK · NEW IN " .. Util.formatDuration(Util.secondsUntilWeekReset()),
			Size = UDim2.new(1, -40, 0, 22),
			Position = UDim2.new(0, 20, 0, y + 2),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = U.muted,
			MaxText = 16,
			Stroke = 2,
			ZIndex = 3,
			Parent = p,
		})
		questRow(p, y + 28, data.weekly, "weekly", true)
	end

	Kit.label({
		Name = "Message",
		Text = message,
		Size = UDim2.new(0, 400, 0, 22),
		Position = UDim2.new(0, 20, 1, -14),
		AnchorPoint = Vector2.new(0, 1),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = messageColor,
		Stroke = 2,
		MaxText = 18,
		ZIndex = 3,
		Parent = p,
	})
	Kit.button({
		Name = "CloseQuests",
		Text = "CLOSE",
		Color = U.disabled,
		Size = UDim2.new(0, 130, 0, 40),
		Position = UDim2.new(1, -16, 1, -12),
		AnchorPoint = Vector2.new(1, 1),
		ZIndex = 5,
		Parent = p,
	}, function()
		QuestBoard.close()
	end)
end

function QuestBoard.setData(view: any)
	if type(view) ~= "table" then
		return
	end
	data = view
	if QuestBoard.isOpen() then
		QuestBoard.refresh()
	end
end

-- Is there something to claim (the "!" on the button)?
function QuestBoard.waiting(): boolean
	return not claimedAll()
end

-- Is a gift waiting (opens the board by itself once per session)?
function QuestBoard.giftWaiting(): boolean
	return data ~= nil and ((data.gifts and not data.gifts.welcome) or data.giftStep ~= nil)
end

function QuestBoard.open()
	if not root then
		build()
	end
	message = ""
	(root :: Frame).Visible = true
	local cam = workspace.CurrentCamera
	if cam then
		QuestBoard.layout(cam.ViewportSize.X, cam.ViewportSize.Y)
	end
	Kit.sound("pop")
	QuestBoard.refresh()
end

function QuestBoard.close()
	if root then
		(root :: Frame).Visible = false
	end
end

function QuestBoard.layout(w: number, h: number)
	-- (during start-up Roblox can report a screen a few pixels wide: a board
	-- sized from that shrank to nothing while its backdrop caught every click)
	if w < 320 or h < 240 then
		return
	end
	if panel then
		local s = math.clamp(math.min(math.min(w / 1280, h / 720) * 1.1, (w - 20) / W, (h - 20) / H), 0.45, 1.25)
		local fit = (panel :: Frame):FindFirstChild("Fit") :: UIScale
		fit.Scale = s
	end
end

return QuestBoard
