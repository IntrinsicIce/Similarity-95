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

local W, H = 680, 596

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

local GREEN_DEEP = Color3.fromRGB(30, 160, 70)
local DONE_BG = Color3.fromRGB(38, 118, 92)
local GEM_PINK = Color3.fromRGB(255, 120, 200)

-- Each quest kind has its own icon (tools/icons3d/models/quests.js).
function QuestBoard.iconFor(def: any): string
	return "q_" .. tostring(def.stat)
end

local function bar(parent: Instance, x: number, y: number, w: number, frac: number, done: boolean, count: string)
	local back = Kit.new("Frame", {
		Name = "Bar",
		Size = UDim2.new(0, w, 0, 18),
		Position = UDim2.new(0, x, 0, y),
		BackgroundColor3 = U.ink,
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = parent,
	})
	Kit.corner(9).Parent = back
	if frac > 0 then
		local fill = Kit.new("Frame", {
			Name = "Fill",
			Size = UDim2.new(math.clamp(frac, 0.06, 1), 0, 1, 0),
			BackgroundColor3 = if done then U.green else U.gold,
			BorderSizePixel = 0,
			ZIndex = 5,
			Parent = back,
		})
		Kit.corner(9).Parent = fill
		Kit.new("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(200, 200, 200)),
		}).Parent =
			fill
	end
	Kit.label({
		Name = "Count",
		Text = count,
		Size = UDim2.new(1, -12, 1, 0),
		Position = UDim2.new(0, 6, 0, 0),
		TextXAlignment = Enum.TextXAlignment.Center,
		FontFace = Kit.BodyHeavy,
		Stroke = 2,
		MaxText = 14,
		ZIndex = 6,
		Parent = back,
	})
end

-- a reward as icons and numbers: (coin) 60  (gem) 5
local function rewardChip(parent: Instance, reward: any, x: number, y: number, h: number, anchorRight: boolean): Frame
	local chip = Kit.new("Frame", {
		Name = "Reward",
		BackgroundTransparency = 1,
		Size = UDim2.new(0, 150, 0, h),
		Position = UDim2.new(0, x, 0, y),
		AnchorPoint = Vector2.new(if anchorRight then 1 else 0, 0),
		ZIndex = 4,
		Parent = parent,
	})
	Kit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = if anchorRight then Enum.HorizontalAlignment.Right else Enum.HorizontalAlignment.Left,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
		Padding = UDim.new(0, 4),
	}).Parent =
		chip
	local order = 0
	local function part(icon: string, amount: number, color: Color3)
		order += 1
		Kit.icon(icon, { Size = UDim2.new(0, h, 0, h), LayoutOrder = order, ZIndex = 5, Parent = chip })
		order += 1
		local text = tostring(amount)
		Kit.label({
			Name = "Amount_" .. icon,
			Text = text,
			Size = UDim2.new(0, 12 + #text * math.floor(h * 0.5), 0, h),
			LayoutOrder = order,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = color,
			Stroke = 2,
			MaxText = math.floor(h * 0.8),
			ZIndex = 5,
			Parent = chip,
		})
	end
	if reward.coins and reward.coins > 0 then
		part("coin", reward.coins, U.gold)
	end
	if reward.gems and reward.gems > 0 then
		part("gem", reward.gems, GEM_PINK)
	end
	return chip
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

local ROW_H = 62

local function questRow(parent: Instance, y: number, q: any, which: any, weekly: boolean)
	local def = Quests.ById[q.id]
	if not def then
		return
	end
	local done = q.progress >= def.goal
	local ready = done and not q.claimed
	local rowAccent = if ready
		then U.green
		elseif q.claimed then Color3.fromRGB(66, 175, 130)
		elseif weekly then U.gold
		else Color3.fromRGB(130, 95, 225)
	local card = Kit.glassCard({
		Name = "Quest_" .. tostring(which),
		Size = UDim2.new(1, -32, 0, ROW_H - 6),
		Position = UDim2.new(0, 16, 0, y),
		BackgroundColor3 = if q.claimed
			then DONE_BG:Lerp(Color3.fromRGB(24, 12, 60), 0.35)
			elseif ready then U.green:Lerp(Color3.fromRGB(26, 14, 68), 0.78)
			elseif weekly then Color3.fromRGB(72, 30, 152)
			else Color3.fromRGB(34, 15, 82),
		BackgroundTransparency = 0.04,
		ZIndex = 3,
		Parent = parent,
	}, rowAccent, if ready or weekly then 3 else 2)
	local well = Kit.new("Frame", {
		Size = UDim2.new(0, 48, 0, 48),
		Position = UDim2.new(0, 7, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		BackgroundColor3 = Color3.fromRGB(18, 7, 46),
		BackgroundTransparency = 0.2,
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = card,
	})
	Kit.corner(12).Parent = well
	Kit.stroke(rowAccent, 1.5, true).Parent = well
	local icon = Kit.icon(QuestBoard.iconFor(def), {
		Size = UDim2.new(0, 44, 0, 44),
		Position = UDim2.new(0, 9, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		ZIndex = 5,
		Parent = card,
	})
	Kit.setIconLocked(icon, q.claimed)
	Kit.label({
		Name = "Text",
		Text = string.upper(def.text),
		Size = UDim2.new(0, 326, 0, 22),
		Position = UDim2.new(0, 64, 0, 5),
		TextXAlignment = Enum.TextXAlignment.Left,
		FontFace = Kit.BodyHeavy,
		Stroke = 2,
		MaxText = 17,
		ZIndex = 4,
		Parent = card,
	})
	bar(
		card,
		64,
		31,
		298,
		q.progress / def.goal,
		done,
		string.format("%d/%d", math.min(q.progress, def.goal), def.goal)
	)
	rewardChip(card, def.reward, 376, 14, 26, false)
	if q.claimed then
		local chip = Kit.new("Frame", {
			Name = "ClaimedChip",
			Size = UDim2.new(0, 112, 0, 36),
			Position = UDim2.new(1, -10, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			BackgroundColor3 = Color3.fromRGB(18, 52, 42),
			BackgroundTransparency = 0.15,
			BorderSizePixel = 0,
			ZIndex = 4,
			Parent = card,
		})
		Kit.corner(18).Parent = chip
		Kit.stroke(U.green, 2, true).Parent = chip
		Kit.label({
			Name = "Claimed",
			Text = "CLAIMED",
			Size = UDim2.new(1, -10, 1, -8),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			TextColor3 = U.green,
			MaxText = 17,
			ZIndex = 5,
			Parent = chip,
		})
	elseif ready then
		Kit.button({
			Name = "Claim",
			Text = "CLAIM!",
			Color = U.green,
			Shadow = GREEN_DEEP,
			Size = UDim2.new(0, 112, 0, 40),
			Position = UDim2.new(1, -10, 0.5, -2),
			AnchorPoint = Vector2.new(1, 0.5),
			ZIndex = 5,
			Parent = card,
		}, function()
			claim("quest.claim", which)
		end)
	else
		-- still to do: how far there is to go, not a dead button
		local left = def.goal - q.progress
		Kit.label({
			Name = "ToGo",
			Text = left .. " TO GO",
			Size = UDim2.new(0, 112, 0, 30),
			Position = UDim2.new(1, -10, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			TextColor3 = U.muted,
			Stroke = 2,
			MaxText = 16,
			ZIndex = 4,
			Parent = card,
		})
	end
end

local function sectionHeader(parent: Instance, y: number, text: string, timer: string)
	Kit.label({
		Text = text,
		Size = UDim2.new(0.6, 0, 0, 24),
		Position = UDim2.new(0, 22, 0, y),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = U.gold,
		Stroke = 2,
		MaxText = 18,
		ZIndex = 3,
		Parent = parent,
	})
	local pill = Kit.new("Frame", {
		Name = "Timer",
		Size = UDim2.new(0, 150, 0, 24),
		Position = UDim2.new(1, -18, 0, y),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = U.ink,
		BorderSizePixel = 0,
		ZIndex = 3,
		Parent = parent,
	})
	Kit.corner(12).Parent = pill
	Kit.label({
		Text = timer,
		Size = UDim2.new(1, -12, 1, -4),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		TextColor3 = U.muted,
		FontFace = Kit.BodyHeavy,
		Stroke = 1,
		MaxText = 14,
		ZIndex = 4,
		Parent = pill,
	})
end

function QuestBoard.refresh()
	if not panel or not data then
		return
	end
	local p = panel :: Frame
	for _, c in p:GetChildren() do
		if not c:IsA("UICorner") and not c:IsA("UIStroke") and not c:IsA("UIScale") and not c:IsA("UIGradient") then
			c:Destroy()
		end
	end
	-- the title with the board's own icon
	Kit.icon("hud_quests", {
		Size = UDim2.new(0, 56, 0, 56),
		Position = UDim2.new(0.5, -196, 0, 4),
		ZIndex = 4,
		Parent = p,
	})
	Kit.label({
		Name = "Title",
		Text = "GIFTS & QUESTS",
		Size = UDim2.new(0, 330, 0, 42),
		Position = UDim2.new(0.5, 0, 0, 10),
		AnchorPoint = Vector2.new(0.5, 0),
		TextColor3 = U.gold,
		ZIndex = 3,
		Parent = p,
	})

	-- Gifts: the welcome gift until it's opened, then the daily streak.
	local gifts = data.gifts or { welcome = true, day = -1, streak = 0 }
	local step = data.giftStep
	local y = 62
	local giftRow = Kit.glassCard(
		{
			Name = "Gifts",
			Size = UDim2.new(1, -32, 0, 136),
			Position = UDim2.new(0, 16, 0, y),
			BackgroundColor3 = if not gifts.welcome or step
				then U.gold:Lerp(Color3.fromRGB(32, 14, 78), 0.84)
				else Color3.fromRGB(30, 12, 74),
			BackgroundTransparency = 0.02,
			ZIndex = 3,
			Parent = p,
		},
		if not gifts.welcome or step then U.gold else Color3.fromRGB(148, 108, 255),
		if not gifts.welcome or step then 3 else 2
	)
	if not gifts.welcome then
		Kit.icon("gift_big", {
			Size = UDim2.new(0, 104, 0, 104),
			Position = UDim2.new(0, 14, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			ZIndex = 5,
			Parent = giftRow,
		})
		Kit.label({
			Text = "WELCOME TO HIT 95!",
			Size = UDim2.new(0, 300, 0, 34),
			Position = UDim2.new(0, 130, 0, 18),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = U.gold,
			ZIndex = 4,
			Parent = giftRow,
		})
		rewardChip(giftRow, Quests.Gifts.welcome, 130, 58, 30, false)
		Kit.label({
			Text = "ENOUGH FOR YOUR FIRST AURA CRATE AFTER A GAME",
			Size = UDim2.new(0, 300, 0, 32),
			Position = UDim2.new(0, 130, 0, 94),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			FontFace = Kit.BodyHeavy,
			Stroke = 2,
			MaxText = 14,
			ZIndex = 4,
			Parent = giftRow,
		})
		Kit.button({
			Name = "OpenWelcome",
			Text = "OPEN GIFT",
			Color = U.green,
			Shadow = GREEN_DEEP,
			Size = UDim2.new(0, 170, 0, 54),
			Position = UDim2.new(1, -16, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			ZIndex = 5,
			Parent = giftRow,
		}, function()
			claim("gift.claim", "welcome")
		end)
	else
		-- seven days: opened ones, today, days to come; day 7 is the big one
		local today = step or ((gifts.streak - 1) % #Quests.Gifts.daily + 1)
		Kit.label({
			Name = "GiftTitle",
			Text = if step then "DAILY GIFT: DAY " .. step else "DAILY GIFT",
			Size = UDim2.new(0, 300, 0, 26),
			Position = UDim2.new(0, 14, 0, 6),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = U.gold,
			MaxText = 20,
			ZIndex = 4,
			Parent = giftRow,
		})
		Kit.label({
			Name = "Streak",
			Text = if gifts.streak > 0
				then "STREAK: " .. gifts.streak .. (if gifts.streak == 1 then " DAY" else " DAYS")
				else "",
			Size = UDim2.new(0, 200, 0, 22),
			Position = UDim2.new(0, 246, 0, 8),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = U.muted,
			FontFace = Kit.BodyHeavy,
			Stroke = 2,
			MaxText = 15,
			ZIndex = 4,
			Parent = giftRow,
		})
		local x = 14
		for i, reward in Quests.Gifts.daily do
			local past = i < today or (i == today and not step)
			local now = i == today and step ~= nil
			local big = i == #Quests.Gifts.daily
			local w = if big then 76 else 58
			local dayAccent = if now
				then Color3.new(1, 1, 1)
				elseif big then U.gold
				elseif past then U.green
				else Color3.fromRGB(110, 82, 190)
			local box = Kit.glassCard({
				Name = "Day" .. i,
				Size = UDim2.new(0, w, 0, 92),
				Position = UDim2.new(0, x, 0, 36),
				BackgroundColor3 = if now
					then U.gold
					elseif big then Color3.fromRGB(96, 36, 178)
					elseif past then DONE_BG:Lerp(Color3.fromRGB(22, 14, 54), 0.35)
					else Color3.fromRGB(36, 16, 86),
				BackgroundTransparency = 0.02,
				ZIndex = 4,
				Parent = giftRow,
			}, dayAccent, if now or big then 3 else 1.5)
			x += w + 6
			Kit.label({
				Text = if now then "TODAY" else "DAY " .. i,
				Size = UDim2.new(1, -6, 0, 16),
				Position = UDim2.new(0.5, 0, 0, 4),
				AnchorPoint = Vector2.new(0.5, 0),
				TextColor3 = if now then U.ink elseif big then U.gold else U.text,
				Stroke = if now then 0 else 2,
				MaxText = 12,
				ZIndex = 5,
				Parent = box,
			})
			local ic = Kit.icon(if big then "gift_big" else "gift_daily", {
				Size = UDim2.new(0, 40, 0, 40),
				Position = UDim2.new(0.5, 0, 0, 21),
				AnchorPoint = Vector2.new(0.5, 0),
				ZIndex = 5,
				Parent = box,
			})
			Kit.setIconLocked(ic, past)
			Kit.label({
				Text = if past then "DONE" else tostring(reward.coins),
				Size = UDim2.new(1, -6, 0, 18),
				Position = UDim2.new(0.5, 0, 0, 62),
				AnchorPoint = Vector2.new(0.5, 0),
				TextColor3 = if past then U.green elseif now then U.text else U.gold,
				Stroke = 2,
				MaxText = 17,
				ZIndex = 5,
				Parent = box,
			})
			if reward.gems and not past then
				Kit.label({
					Text = "+" .. reward.gems .. " GEMS",
					Size = UDim2.new(1, -4, 0, 11),
					Position = UDim2.new(0.5, 0, 0, 79),
					AnchorPoint = Vector2.new(0.5, 0),
					TextColor3 = GEM_PINK,
					Stroke = 1,
					MaxText = 10,
					ZIndex = 5,
					Parent = box,
				})
			end
		end
		if step then
			Kit.button({
				Name = "OpenDaily",
				Text = "OPEN!",
				Color = U.green,
				Shadow = GREEN_DEEP,
				Size = UDim2.new(0, 120, 0, 56),
				Position = UDim2.new(1, -14, 0, 54),
				AnchorPoint = Vector2.new(1, 0),
				ZIndex = 5,
				Parent = giftRow,
			}, function()
				claim("gift.claim", "daily")
			end)
		else
			-- opened today: when the next one comes, not a dead button
			local plate = Kit.glassCard({
				Name = "NextGift",
				Size = UDim2.new(0, 120, 0, 72),
				Position = UDim2.new(1, -14, 0, 46),
				AnchorPoint = Vector2.new(1, 0),
				BackgroundColor3 = Color3.fromRGB(22, 9, 56),
				ZIndex = 4,
				Parent = giftRow,
			}, Color3.fromRGB(130, 96, 224), 2)
			Kit.label({
				Text = "NEXT GIFT IN",
				Size = UDim2.new(1, -10, 0, 18),
				Position = UDim2.new(0.5, 0, 0, 10),
				AnchorPoint = Vector2.new(0.5, 0),
				TextColor3 = U.muted,
				FontFace = Kit.BodyHeavy,
				Stroke = 1,
				MaxText = 14,
				ZIndex = 5,
				Parent = plate,
			})
			Kit.label({
				Name = "NextGiftTime",
				Text = Util.formatDuration(Util.secondsUntilReset()),
				Size = UDim2.new(1, -10, 0, 30),
				Position = UDim2.new(0.5, 0, 0, 32),
				AnchorPoint = Vector2.new(0.5, 0),
				TextColor3 = U.gold,
				MaxText = 24,
				ZIndex = 5,
				Parent = plate,
			})
		end
	end

	-- Quests: today's three, then the week's.
	y += 146
	sectionHeader(p, y, "TODAY'S QUESTS", "NEW IN " .. Util.formatDuration(Util.secondsUntilReset()))
	y += 30
	for i, q in (data.quests and data.quests.list) or {} do
		questRow(p, y, q, i, false)
		y += ROW_H
	end
	if data.weekly and data.weekly.id ~= "" then
		y += 4
		sectionHeader(p, y, "THIS WEEK", "NEW IN " .. Util.formatDuration(Util.secondsUntilWeekReset()))
		questRow(p, y + 30, data.weekly, "weekly", true)
	end

	Kit.label({
		Name = "Message",
		Text = message,
		Size = UDim2.new(0, 400, 0, 24),
		Position = UDim2.new(0, 22, 1, -18),
		AnchorPoint = Vector2.new(0, 1),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = messageColor,
		Stroke = 2,
		MaxText = 20,
		ZIndex = 3,
		Parent = p,
	})
	Kit.button({
		Name = "CloseQuests",
		Text = "CLOSE",
		Color = U.disabled,
		Size = UDim2.new(0, 130, 0, 42),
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
