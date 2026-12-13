--!strict
-- The player's screen: the lobby (PLAY bottom middle, table mode, test bots,
-- live games, Core Lab), the game (goal line, timer, scoreboard, clue list,
-- the text box with spelling help, the envelope, the reveal, the turn end,
-- results) and the Core Lab panel. One layout: zones from the screen size,
-- the middle of the screen left to the game.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ProximityPromptService = game:GetService("ProximityPromptService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net") :: any)
local Config = require(Shared:WaitForChild("Config") :: any)
local Kit = require(script.Parent:WaitForChild("Kit") :: any)

local Hud = {}

local player = Players.LocalPlayer
local U = Kit.Colors

local gui: ScreenGui
local state: any = { phase = "lobby" }
local myKey = 0
local seatsByKey: { [number]: any } = {}
local envelope: { any } = {}
local mySecret: string? = nil
local clues: { any } = {}
local watching = false
local onPadIndex: number? = nil
local lobbyTables: { any } = {}
local labOpen = false
local listeners: { (string, any) -> () } = {}

-- Elements
local goal: TextLabel
local timerLabel: TextLabel
local scoreList: Frame
local clueList: ScrollingFrame
local dock: Frame
local box: TextBox
local box2: TextBox
local chips: Frame
local message: TextLabel
local lockBtn: TextButton
local tokenBtn: TextButton
local readyBtn: TextButton
local playBtn: TextButton
local modeBtn: TextButton
local botsBtn: TextButton
local liveBtn: TextButton
local labBtn: TextButton
local lobbyBtn: TextButton
local envelopePanel: Frame
local banner: Frame
local bannerTitle: TextLabel
local bannerSub: TextLabel
local burst: TextLabel
local resultsPanel: Frame
local livePanel: Frame
local labPanel: Frame
local practiceBoard: Frame
local secretChip: TextLabel
local settingsBtn: TextButton
local guideBtn: TextButton
local adminBtn: TextButton
local skipTutBtn: TextButton
local skipTutPanel: Frame
Hud.tutorialReward = 0 -- (the one-time reward still on offer, from the data view)
Hud.onGuide = nil :: (() -> ())?
Hud.onAdmin = nil :: (() -> ())?
local collectBtn: TextButton
local podiumsBtn: TextButton
local cluesBtn: TextButton
local questsBtn: TextButton
local bookBtn: TextButton
local storeBtn: TextButton
local flareBtn: TextButton
local flareReadyAt = 0
local choicePanel: Frame
local wallet: TextLabel
local settingsPanel: Frame
local settings = { music = true, sfx = true, shake = true }
local settingsListeners: { (any) -> () } = {}

local guessDraft = { "", "" }
local tokenOpen = false
local lastDraftSent = 0
local lastDraft = ""

-- Small helpers -------------------------------------------------------------

function Hud.on(fn: (string, any) -> ())
	table.insert(listeners, fn)
end

local function emit(e: string, d: any)
	for _, fn in listeners do
		task.spawn(fn, e, d)
	end
end

local function nameOf(key: number): string
	local s = seatsByKey[key]
	return if s then string.upper(s.name) else "?"
end

local function isSetter(): boolean
	return state.turn ~= nil and state.turn.setter == myKey
end

local function setMessage(text: string, color: Color3?)
	message.Text = text
	message.TextColor3 = color or Color3.fromRGB(255, 120, 140)
	message.Visible = text ~= ""
	local stamp = os.clock()
	message:SetAttribute("At", stamp)
	task.delay(3, function()
		if message:GetAttribute("At") == stamp then
			message.Visible = false
		end
	end)
end

local function showBanner(title: string, sub: string?, seconds: number?)
	Kit.sound("pop")
	bannerTitle.Text = title
	bannerSub.Text = sub or ""
	bannerSub.Visible = sub ~= nil and sub ~= ""
	banner.Visible = true
	banner.Size = UDim2.new(0.5, 0, 0, 10)
	Kit.tween(banner, 0.25, { Size = UDim2.new(0.62, 0, 0, 110) }, Enum.EasingStyle.Back)
	local stamp = os.clock()
	banner:SetAttribute("At", stamp)
	task.delay(seconds or 3, function()
		if banner:GetAttribute("At") == stamp then
			banner.Visible = false
		end
	end)
end

-- The band's stamp ("SO CLOSE!") over the Core's own score. The word and the
-- score are shown big on the Core's billboard (WorldArt.clue); the HUD used
-- to repeat them here, and its outline stayed on screen after the text faded
-- (a UIStroke doesn't fade with TextTransparency): the owner's "ghost".
local function showBurst(_word: string, score: number, band: string, label: string?)
	if not label or score < 85 then
		return
	end
	local stroke = burst:FindFirstChildOfClass("UIStroke")
	burst.Text = label
	burst.TextColor3 = Kit.bandColor(band)
	burst.Visible = true
	burst.TextTransparency = 0
	if stroke then
		stroke.Transparency = 0
	end
	burst.Size = UDim2.new(0.3, 0, 0, 40)
	Kit.tween(burst, 0.3, { Size = UDim2.new(0.5, 0, 0, 80) }, Enum.EasingStyle.Back)
	local stamp = os.clock()
	burst:SetAttribute("At", stamp)
	task.delay(1.8, function()
		if burst:GetAttribute("At") == stamp then
			Kit.tween(burst, 0.3, { TextTransparency = 1 })
			if stroke then
				Kit.tween(stroke, 0.3, { Transparency = 1 })
			end
			task.delay(0.35, function()
				if burst:GetAttribute("At") == stamp then
					burst.Visible = false
				end
			end)
		end
	end)
end
Hud.showBurst = showBurst

local function bandOf(score: number): (string, string)
	for _, b in Config.Bands do
		if score >= b.min then
			return b.key, b.label
		end
	end
	return "cold", "COLD"
end

-- Building the screen ----------------------------------------------------------

local function build()
	gui = Kit.new("ScreenGui", {
		Name = "Hit95",
		ResetOnSpawn = false,
		IgnoreGuiInset = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Parent = player:WaitForChild("PlayerGui"),
	})

	-- Goal line, top middle (below Roblox's top bar; chat keeps top left).
	goal = Kit.label({
		Name = "Goal",
		Size = UDim2.new(0.56, 0, 0, 34),
		Position = UDim2.new(0.5, 0, 0, 8),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 0.08,
		BackgroundColor3 = Color3.fromRGB(30, 12, 74),
		TextColor3 = U.text,
		Text = "STAND ON A PAD BY A DOOR, THEN PRESS PLAY",
		MaxText = 30,
		Stroke = 0,
		Parent = gui,
	})
	Kit.corner(16).Parent = goal
	Kit.new("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(165, 145, 225)),
	}).Parent =
		goal
	local goalStroke = Kit.stroke(U.gold, 3, true)
	Kit.new("UIGradient", {
		Rotation = 0,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(175, 130, 255)),
			ColorSequenceKeypoint.new(0.5, Color3.fromRGB(255, 225, 110)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(255, 110, 195)),
		}),
	}).Parent =
		goalStroke
	goalStroke.Parent = goal
	Kit.new("UIPadding", {
		PaddingLeft = UDim.new(0, 16),
		PaddingRight = UDim.new(0, 16),
		PaddingTop = UDim.new(0, 4),
		PaddingBottom = UDim.new(0, 4),
	}).Parent =
		goal

	timerLabel = Kit.label({
		Name = "Timer",
		Size = UDim2.new(0, 96, 0, 44),
		Position = UDim2.new(1, -12, 0, 8),
		AnchorPoint = Vector2.new(1, 0),
		Text = "",
		MaxText = 40,
		Parent = gui,
	})

	secretChip = Kit.label({
		Name = "Secret",
		Size = UDim2.new(0.26, 0, 0, 30),
		Position = UDim2.new(0.5, 0, 0, 48),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundColor3 = U.gold,
		BackgroundTransparency = 0,
		TextColor3 = U.ink,
		Stroke = 0,
		Visible = false,
		MaxText = 22,
		Parent = gui,
	})
	Kit.corner(12).Parent = secretChip
	Kit.stroke(U.ink, 3, true).Parent = secretChip

	-- Scoreboard, left column (below the chat corner).
	scoreList = Kit.new("Frame", {
		Name = "Scores",
		Size = UDim2.new(0, 210, 0.5, 0),
		Position = UDim2.new(0, 10, 0.3, 0),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = gui,
	})
	Kit.new("UIListLayout", { Padding = UDim.new(0, 12), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = scoreList

	-- Clue list, right column.
	clueList = Kit.new("ScrollingFrame", {
		Name = "Clues",
		Size = UDim2.new(0, 290, 0.56, 0),
		Position = UDim2.new(1, -10, 0, 64),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		Visible = false,
		Parent = gui,
	})
	Kit.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = clueList
	Kit.new("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingLeft = UDim.new(0, 4) }).Parent =
		clueList

	-- Bottom dock: chips, message, text box(es), buttons.
	dock = Kit.new("Frame", {
		Name = "Dock",
		Size = UDim2.new(0, 560, 0, 190),
		Position = UDim2.new(0.5, 0, 1, -12),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundTransparency = 1,
		Parent = gui,
	})
	Kit.new("UISizeConstraint", { MaxSize = Vector2.new(560, 190) }).Parent = dock
	message = Kit.label({
		Name = "Message",
		Size = UDim2.new(1, 0, 0, 26),
		Position = UDim2.new(0.5, 0, 0, 0),
		AnchorPoint = Vector2.new(0.5, 0),
		Visible = false,
		MaxText = 22,
		Parent = dock,
	})
	chips = Kit.new("Frame", {
		Name = "Chips",
		Size = UDim2.new(1, 0, 0, 44),
		Position = UDim2.new(0, 0, 0, 28),
		BackgroundTransparency = 1,
		Visible = false,
		Parent = dock,
	})
	Kit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 8),
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}).Parent =
		chips

	local function makeBox(name: string, y: number): TextBox
		local b = Kit.new("TextBox", {
			Name = name,
			Size = UDim2.new(1, 0, 0, 56),
			Position = UDim2.new(0, 0, 0, y),
			BackgroundColor3 = Color3.new(1, 1, 1),
			FontFace = Kit.Display,
			TextColor3 = U.ink,
			PlaceholderColor3 = Color3.fromRGB(150, 150, 175),
			PlaceholderText = "TYPE A CLUE",
			Text = "",
			TextSize = 30,
			ClearTextOnFocus = false,
			Visible = false,
			Parent = dock,
		})
		Kit.corner(16).Parent = b
		Kit.stroke(U.ink, 4, true).Parent = b
		Kit.new("UIPadding", { PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16) }).Parent = b
		return b
	end
	box = makeBox("Box", 76)
	box2 = makeBox("Box2", 18)

	lockBtn = Kit.button({
		Name = "Lock",
		Icon = "hud_lock",
		Text = "LOCK IN",
		Size = UDim2.new(0, 170, 0, 46),
		Position = UDim2.new(0, 0, 0, 140),
		Visible = false,
		Parent = dock,
	}, function()
		Hud.sendGuess(true)
	end)
	tokenBtn = Kit.button({
		Name = "Token",
		Icon = "token_extra",
		Text = "EXTRA GUESS",
		Color = U.blue,
		Shadow = U.blueShadow,
		Size = UDim2.new(0, 200, 0, 46),
		Position = UDim2.new(0, 180, 0, 140),
		Visible = false,
		Parent = dock,
	}, function()
		Net.act("m", { k = "token" })
	end)
	readyBtn = Kit.button({
		Name = "Ready",
		Text = "READY",
		Size = UDim2.new(0, 170, 0, 46),
		Position = UDim2.new(1, -170, 0, 140),
		Visible = false,
		Parent = dock,
	}, function()
		Net.act("m", { k = "ready" })
		Kit.setEnabled(readyBtn, false)
	end)

	-- Lobby buttons: PLAY bottom middle (handoff 4.6).
	playBtn = Kit.button({
		Name = "Play",
		Icon = "hud_play",
		Text = "PLAY",
		Size = UDim2.new(0, 240, 0, 70),
		Position = UDim2.new(0.5, 0, 1, -16),
		AnchorPoint = Vector2.new(0.5, 1),
		Parent = gui,
	}, function()
		Hud.play()
	end)
	modeBtn = Kit.button({
		Name = "Mode",
		Text = "FULL GAME",
		Color = U.pink,
		Shadow = Color3.fromRGB(176, 40, 110),
		Size = UDim2.new(0, 170, 0, 48),
		Position = UDim2.new(0.5, -136, 1, -22),
		AnchorPoint = Vector2.new(1, 1),
		Visible = false,
		Parent = gui,
	}, function()
		local quick = modeBtn:GetAttribute("Quick") ~= true
		Net.invoke("mode", { quick = quick })
	end)
	botsBtn = Kit.button({
		Name = "Bots",
		Text = "+ TEST BOT",
		Color = U.blue,
		Shadow = U.blueShadow,
		Size = UDim2.new(0, 170, 0, 48),
		Position = UDim2.new(0.5, 136, 1, -22),
		AnchorPoint = Vector2.new(0, 1),
		Visible = false,
		Parent = gui,
	}, function()
		local r = Net.invoke("addBots", { n = 1 })
		if r and not r.ok then
			setMessage(r.text)
		end
	end)
	liveBtn = Kit.button({
		Name = "Live",
		Icon = "hud_live",
		Text = "LIVE GAMES",
		Color = U.pink,
		Shadow = Color3.fromRGB(176, 40, 110),
		Size = UDim2.new(0, 170, 0, 46),
		Position = UDim2.new(1, -12, 1, -16),
		AnchorPoint = Vector2.new(1, 1),
		Parent = gui,
	}, function()
		Hud.openLive()
	end)
	labBtn = Kit.button({
		Name = "Lab",
		Icon = "hud_lab",
		Text = "CORE LAB",
		Color = Color3.fromRGB(47, 224, 200),
		Shadow = Color3.fromRGB(20, 150, 130),
		Size = UDim2.new(0, 170, 0, 46),
		Position = UDim2.new(1, -12, 1, -70),
		AnchorPoint = Vector2.new(1, 1),
		Parent = gui,
	}, function()
		Hud.openLab()
	end)
	lobbyBtn = Kit.button({
		Name = "ToLobby",
		Icon = "hud_leave",
		Text = "LEAVE",
		Color = U.disabled,
		Shadow = Color3.fromRGB(90, 90, 110),
		Size = UDim2.new(0, 120, 0, 40),
		Position = UDim2.new(0, 40, 1, -16),
		AnchorPoint = Vector2.new(0, 1),
		Visible = false,
		Parent = gui,
	}, function()
		Net.invoke("toLobby")
		Hud.toLobby()
	end)

	-- SKIP TUTORIAL (tutorial games only): asks first while the one-time
	-- reward is still on offer, because skipping gives it up for good.
	skipTutBtn = Kit.button({
		Name = "SkipTutorial",
		Text = "SKIP TUTORIAL",
		Color = U.disabled,
		Shadow = Color3.fromRGB(90, 90, 110),
		Size = UDim2.new(0, 190, 0, 40),
		Position = UDim2.new(0, 40, 1, -16),
		AnchorPoint = Vector2.new(0, 1),
		Visible = false,
		Parent = gui,
	}, function()
		if Hud.tutorialReward > 0 then
			skipTutPanel.Visible = true
		else
			Hud.skipTutorial()
		end
	end)
	skipTutPanel = Kit.panel({
		Name = "SkipTutorialAsk",
		Size = UDim2.new(0, 460, 0, 250),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Visible = false,
		ZIndex = 40,
		Active = true,
		Parent = gui,
	})
	Kit.label({
		Name = "Title",
		Text = "SKIP THE TUTORIAL?",
		Size = UDim2.new(1, -40, 0, 44),
		Position = UDim2.new(0.5, 0, 0, 16),
		AnchorPoint = Vector2.new(0.5, 0),
		TextColor3 = U.gold,
		ZIndex = 41,
		Parent = skipTutPanel,
	})
	Kit.label({
		Name = "Lose",
		Text = "YOU'LL LOSE THE TUTORIAL COINS FOR GOOD!",
		Size = UDim2.new(1, -50, 0, 60),
		Position = UDim2.new(0.5, 0, 0, 74),
		AnchorPoint = Vector2.new(0.5, 0),
		FontFace = Kit.BodyHeavy,
		TextColor3 = U.pink,
		Stroke = 2,
		MaxText = 22,
		ZIndex = 41,
		Parent = skipTutPanel,
	})
	Kit.button({
		Name = "KeepPlaying",
		Text = "KEEP PLAYING",
		Color = U.green,
		Size = UDim2.new(0, 200, 0, 52),
		Position = UDim2.new(0.5, -8, 1, -18),
		AnchorPoint = Vector2.new(1, 1),
		ZIndex = 42,
		Parent = skipTutPanel,
	}, function()
		skipTutPanel.Visible = false
	end)
	Kit.button({
		Name = "SkipAnyway",
		Text = "SKIP, NO COINS",
		Color = U.disabled,
		Size = UDim2.new(0, 200, 0, 52),
		Position = UDim2.new(0.5, 8, 1, -18),
		AnchorPoint = Vector2.new(0, 1),
		ZIndex = 42,
		Parent = skipTutPanel,
	}, function()
		Hud.skipTutorial()
	end)

	-- Envelope picker (setter, pick phase), centred.
	envelopePanel = Kit.panel({
		Name = "Envelope",
		Size = UDim2.new(0, 420, 0, 300),
		Position = UDim2.new(0.5, 0, 0.5, 20),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = Color3.fromRGB(52, 24, 128),
		Visible = false,
		Parent = gui,
	})

	-- Banner for new moments; the score burst.
	banner = Kit.panel({
		Name = "Banner",
		Size = UDim2.new(0.62, 0, 0, 110),
		Position = UDim2.new(0.5, 0, 0.26, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = U.ink,
		Visible = false,
		ZIndex = 20,
		Parent = gui,
	})
	bannerTitle = Kit.label({
		Size = UDim2.new(1, -24, 0.56, 0),
		Position = UDim2.new(0.5, 0, 0, 8),
		AnchorPoint = Vector2.new(0.5, 0),
		TextColor3 = U.gold,
		MaxText = 44,
		ZIndex = 21,
		Parent = banner,
	})
	bannerSub = Kit.label({
		Size = UDim2.new(1, -24, 0.3, 0),
		Position = UDim2.new(0.5, 0, 1, -8),
		AnchorPoint = Vector2.new(0.5, 1),
		MaxText = 24,
		ZIndex = 21,
		Parent = banner,
	})
	burst = Kit.label({
		Name = "Burst",
		Size = UDim2.new(0.5, 0, 0, 80),
		Position = UDim2.new(0.5, 0, 0.16, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Visible = false,
		MaxText = 70,
		Stroke = 5,
		ZIndex = 15,
		Parent = gui,
	})

	-- Practice board (five closest: names and scores only).
	practiceBoard = Kit.panel({
		Name = "PracticeBoard",
		Size = UDim2.new(0, 260, 0, 210),
		Position = UDim2.new(1, -10, 0, 64),
		AnchorPoint = Vector2.new(1, 0),
		Visible = false,
		Parent = gui,
	})

	resultsPanel = Kit.panel({
		Name = "Results",
		Size = UDim2.new(0, 520, 0, 420),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		ClipsDescendants = true,
		Visible = false,
		ZIndex = 30,
		Parent = gui,
	})
	livePanel = Kit.panel({
		Name = "LiveGames",
		Size = UDim2.new(0, 460, 0, 380),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Visible = false,
		ZIndex = 30,
		Parent = gui,
	})
	labPanel = Kit.panel({
		Name = "CoreLab",
		Size = UDim2.new(0, 560, 0, 420),
		Position = UDim2.new(0.5, 0, 0.45, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Visible = false,
		ZIndex = 25,
		Parent = gui,
	})
	-- The collection, one lobby button per kind (owner, 13 Dec: "i need the
	-- collection in seperate tabs in the lobby"): AURAS, PODIUMS and CLUE
	-- STYLES each open their own tab (with its crates).
	local function collectButton(
		name: string,
		icon: string,
		text: string,
		tabName: string,
		colour: Color3,
		shade: Color3,
		slot: number
	)
		return Kit.button({
			Name = name,
			Icon = icon,
			Text = text,
			Color = colour,
			Shadow = shade,
			Size = UDim2.new(0, 190, 0, 50),
			Position = UDim2.new(0, 40, 1, -16 - 58 * slot),
			AnchorPoint = Vector2.new(0, 1),
			Parent = gui,
		}, function()
			emit("openCollection", tabName)
		end)
	end
	collectBtn = collectButton("AurasBtn", "hud_auras", "AURAS", "Aura", U.gold, Color3.fromRGB(190, 140, 20), 2)
	podiumsBtn = collectButton(
		"PodiumsBtn",
		"hud_podiums",
		"PODIUMS",
		"Podium",
		Color3.fromRGB(47, 224, 200),
		Color3.fromRGB(20, 150, 130),
		1
	)
	cluesBtn = collectButton(
		"CluesBtn",
		"hud_clues",
		"CLUE STYLES",
		"ClueStyle",
		Color3.fromRGB(143, 99, 255),
		Color3.fromRGB(90, 56, 190),
		0
	)
	-- Gifts and quests (the board is client/QuestBoard), with a "!" badge.
	questsBtn = Kit.button({
		Name = "QuestsBtn",
		Icon = "hud_quests",
		Text = "QUESTS",
		Color = U.pink,
		Shadow = Color3.fromRGB(190, 50, 120),
		Size = UDim2.new(0, 190, 0, 50),
		Position = UDim2.new(0, 40, 1, -16 - 174),
		AnchorPoint = Vector2.new(0, 1),
		Parent = gui,
	}, function()
		emit("openQuests")
	end)
	bookBtn = Kit.button({
		Name = "BookBtn",
		Icon = "hud_book",
		Text = "WORD BOOK",
		Color = U.blue,
		Shadow = U.blueShadow,
		Size = UDim2.new(0, 190, 0, 50),
		Position = UDim2.new(0, 40, 1, -16 - 232),
		AnchorPoint = Vector2.new(0, 1),
		Parent = gui,
	}, function()
		emit("openBook")
	end)
	-- PLAY off a pad: DAILY WORD or FIND A TABLE, above PLAY
	choicePanel = Kit.panel({
		Name = "PlayChoice",
		Size = UDim2.new(0, 400, 0, 120),
		Position = UDim2.new(0.5, 0, 1, -100),
		AnchorPoint = Vector2.new(0.5, 1),
		Visible = false,
		ZIndex = 20,
		Parent = gui,
	})
	Kit.button({
		Name = "DailyChoice",
		Icon = "hud_daily",
		Text = "DAILY WORD",
		Color = Color3.fromRGB(255, 120, 110),
		Shadow = Color3.fromRGB(190, 70, 60),
		Size = UDim2.new(0, 180, 0, 54),
		Position = UDim2.new(0.25, 0, 0, 16),
		AnchorPoint = Vector2.new(0.5, 0),
		ZIndex = 21,
		Parent = choicePanel,
	}, function()
		Hud.showChoice(false)
		emit("openDaily")
	end)
	Kit.button({
		Name = "FindChoice",
		Icon = "hud_findtable",
		Text = "FIND A TABLE",
		Color = U.green,
		Size = UDim2.new(0, 180, 0, 54),
		Position = UDim2.new(0.75, 0, 0, 16),
		AnchorPoint = Vector2.new(0.5, 0),
		ZIndex = 21,
		Parent = choicePanel,
	}, function()
		Hud.findTable()
	end)
	Kit.button({
		Name = "ChoiceClose",
		Text = "NOT NOW",
		Color = U.disabled,
		Size = UDim2.new(0, 120, 0, 30),
		Position = UDim2.new(0.5, 0, 1, -8),
		AnchorPoint = Vector2.new(0.5, 1),
		ZIndex = 21,
		Parent = choicePanel,
	}, function()
		Hud.showChoice(false)
	end)

	-- FLARE: your aura's flare for everyone to see, with a short cooldown the
	-- server keeps (CrateService.flare).
	flareBtn = Kit.button({
		Name = "FlareBtn",
		Icon = "hud_flare",
		Text = "FLARE",
		Color = Color3.fromRGB(255, 106, 31),
		Shadow = Color3.fromRGB(180, 60, 10),
		Size = UDim2.new(0, 190, 0, 50),
		Position = UDim2.new(0, 40, 1, -16 - 290),
		AnchorPoint = Vector2.new(0, 1),
		Parent = gui,
	}, function()
		Hud.flare()
	end)
	-- the store (client/Store)
	storeBtn = Kit.button({
		Name = "StoreBtn",
		Icon = "hud_store",
		Text = "STORE",
		Color = U.gold,
		Shadow = Color3.fromRGB(190, 140, 20),
		Size = UDim2.new(0, 170, 0, 46),
		Position = UDim2.new(1, -12, 1, -124),
		AnchorPoint = Vector2.new(1, 1),
		Parent = gui,
	}, function()
		emit("openStore")
	end)
	local badge = Kit.label({
		Name = "Badge",
		Text = "!",
		Size = UDim2.new(0, 30, 0, 30),
		Position = UDim2.new(1, 6, 0, -8),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(255, 50, 70),
		Visible = false,
		ZIndex = questsBtn.ZIndex + 3,
		Parent = questsBtn,
	})
	Kit.corner(15).Parent = badge
	wallet = Kit.label({
		Name = "Wallet",
		Text = "0 COINS · 0 GEMS",
		Size = UDim2.new(0, 230, 0, 30),
		Position = UDim2.new(1, -12, 0, 56),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundTransparency = 0.08,
		BackgroundColor3 = Color3.fromRGB(30, 12, 74),
		TextColor3 = U.gold,
		Stroke = 0,
		MaxText = 19,
		Parent = gui,
	})
	Kit.corner(14).Parent = wallet
	Kit.stroke(U.gold, 2.5, true).Parent = wallet
	Kit.new("UIPadding", { PaddingLeft = UDim.new(0, 22), PaddingRight = UDim.new(0, 10) }).Parent = wallet
	Kit.icon("coin", {
		Size = UDim2.new(0, 40, 0, 40),
		Position = UDim2.new(0, -34, 0.5, 0),
		AnchorPoint = Vector2.new(0, 0.5),
		ZIndex = wallet.ZIndex + 1,
		Parent = wallet,
	})

	-- Settings (handoff 8.4): music, sound effects and camera shake, saved.
	settingsBtn = Kit.button({
		Name = "SettingsBtn",
		Icon = "hud_settings",
		IconOnly = true,
		Text = "",
		Color = Color3.fromRGB(143, 99, 255),
		Shadow = Color3.fromRGB(90, 56, 190),
		Size = UDim2.new(0, 44, 0, 40),
		Position = UDim2.new(1, -120, 0, 8),
		AnchorPoint = Vector2.new(1, 0),
		Parent = gui,
	}, function()
		Hud.openSettings()
	end)
	-- "?": HOW SCORES WORK (client/ScoreGuide), always one tap away
	guideBtn = Kit.button({
		Name = "GuideBtn",
		Text = "",
		Icon = "hud_guide",
		IconOnly = true,
		Color = Color3.fromRGB(61, 214, 255),
		Shadow = Color3.fromRGB(20, 130, 190),
		Size = UDim2.new(0, 44, 0, 40),
		Position = UDim2.new(1, -172, 0, 8),
		AnchorPoint = Vector2.new(1, 0),
		Parent = gui,
	}, function()
		if Hud.onGuide then
			Hud.onGuide()
		end
	end)
	-- ADMIN (admins only; P too): client/AdminPanel
	adminBtn = Kit.button({
		Name = "AdminBtn",
		Icon = "hud_admin",
		Text = "ADMIN",
		Color = Color3.fromRGB(255, 92, 120),
		Shadow = Color3.fromRGB(170, 40, 70),
		Size = UDim2.new(0, 96, 0, 40),
		Position = UDim2.new(1, -224, 0, 8),
		AnchorPoint = Vector2.new(1, 0),
		Visible = false,
		Parent = gui,
	}, function()
		if Hud.onAdmin then
			Hud.onAdmin()
		end
	end)
	settingsPanel = Kit.panel({
		Name = "Settings",
		Size = UDim2.new(0, 400, 0, 300),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Visible = false,
		ZIndex = 40,
		Parent = gui,
	})

	-- Typing: Enter sends and the box keeps focus; game keys and prompts off.
	box.FocusLost:Connect(function(enter)
		ProximityPromptService.Enabled = true
		if enter then
			Hud.submit(box.Text, 1)
			task.defer(function()
				if box.Visible then
					box:CaptureFocus()
				end
			end)
		end
	end)
	box.Focused:Connect(function()
		ProximityPromptService.Enabled = false
	end)
	box2.FocusLost:Connect(function(enter)
		if enter then
			Hud.submit(box2.Text, 2)
		end
	end)
	for slot, b in { box, box2 } do
		b:GetPropertyChangedSignal("Text"):Connect(function()
			if #b.Text > Config.Typing.MaxChars then
				b.Text = string.sub(b.Text, 1, Config.Typing.MaxChars)
			end
			if b == box then
				chips.Visible = false
			end
			if b:IsFocused() then
				Kit.sound("key", { pitch = 0.92 + (#b.Text % 5) * 0.04 })
			end
			if state.phase == "guess" or (state.phase == "clue" and not isSetter()) then
				guessDraft[slot] = b.Text
			end
		end)
	end
	-- Gamepads: a button focuses the box; F triggers FLARE when not typing.
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed then
			return
		end
		if input.KeyCode == Enum.KeyCode.ButtonY and box.Visible then
			box:CaptureFocus()
		elseif input.KeyCode == Enum.KeyCode.F and flareBtn.Visible then
			Hud.flare()
		end
	end)
end

-- Lobby -------------------------------------------------------------------------

function Hud.play()
	local r = Net.invoke("play", {})
	if r and not r.ok then
		setMessage(r.text)
		if r.offerDaily then
			Hud.showChoice(true)
		end
	end
end

-- PLAY off a pad (or alone on one) offers DAILY WORD or FIND A TABLE.
function Hud.showChoice(on: boolean)
	choicePanel.Visible = on
end

function Hud.findTable()
	Hud.showChoice(false)
	local r = Net.invoke("findTable", {})
	if r and not r.ok and r.text then
		setMessage(r.text)
	end
end

-- Skips the tutorial game: the reward is given up (the server keeps that),
-- and the player goes back to the lobby.
function Hud.skipTutorial()
	skipTutPanel.Visible = false
	Hud.tutorialReward = 0
	Net.invoke("tutorial.skip", {})
	Hud.toLobby()
end

function Hud.toLobby()
	resultsPanel.Visible = false
	state = { phase = "lobby" }
	watching = false
	mySecret = nil
	clues = {}
	Hud.refresh()
	emit("lobby", nil)
end

local function updateLobbyButtons()
	local inLobby = state.phase == "lobby"
	playBtn.Visible = inLobby and not labOpen
	liveBtn.Visible = inLobby and not labOpen
	labBtn.Visible = inLobby and not labOpen
	local t = onPadIndex and lobbyTables[onPadIndex]
	modeBtn.Visible = inLobby and t ~= nil and t.host == player.Name and not labOpen
	botsBtn.Visible = inLobby and t ~= nil and RunService:IsStudio() and not labOpen
	if t then
		modeBtn:SetAttribute("Quick", t.mode == "QUICK")
		Kit.setText(modeBtn, if t.mode == "QUICK" then "QUICK GAME" else "FULL GAME")
		if t.countdown then
			Kit.setText(playBtn, "STARTING " .. t.countdown)
		else
			Kit.setText(playBtn, "PLAY")
		end
	else
		Kit.setText(playBtn, "PLAY")
	end
	lobbyBtn.Visible = watching
	skipTutBtn.Visible = state.tutorial == true and not watching and state.phase ~= "lobby" and state.phase ~= "ended"
	if not skipTutBtn.Visible then
		skipTutPanel.Visible = false
	end
	collectBtn.Visible = inLobby and not labOpen
	podiumsBtn.Visible = collectBtn.Visible
	cluesBtn.Visible = collectBtn.Visible
	questsBtn.Visible = inLobby and not labOpen
	bookBtn.Visible = inLobby and not labOpen
	storeBtn.Visible = inLobby and not labOpen
	if not inLobby then
		choicePanel.Visible = false
	end
	-- FLARE works both in the lobby AND during in-game matches (bottom-left when playing)!
	flareBtn.Visible = (inLobby or (not watching and state.tutorial ~= true and state.phase ~= "ended")) and not labOpen
	wallet.Visible = inLobby
	-- Keep FlareBtn anchored cleanly in its lobby stack or bottom-left game corner
	local cam = workspace.CurrentCamera
	if cam and cam.ViewportSize.X >= 320 then
		local k = math.clamp(math.min(cam.ViewportSize.X / 1280, cam.ViewportSize.Y / 720), Hud.MinScale, Hud.MaxScale)
		if inLobby then
			flareBtn.Size = UDim2.new(0, 190, 0, 50)
			flareBtn.Position = UDim2.new(0, 12 + 28 * k, 1, -16 - 290 * k)
		else
			flareBtn.Size = UDim2.new(0, 150, 0, 40)
			flareBtn.Position = UDim2.new(0, 12 + 28 * k, 1, -16)
		end
	end
end

-- FLARE pressed: the server checks the aura and the cooldown, then tells
-- everyone ("aura.flare"); the button counts the cooldown down.
function Hud.flare()
	if os.clock() < flareReadyAt then
		return
	end
	local res = Net.invoke("aura.flare", {})
	if res and res.ok then
		flareReadyAt = os.clock() + (res.wait or 8)
	elseif res and res.wait then
		flareReadyAt = os.clock() + res.wait
	elseif res and res.err then
		setMessage(string.upper(res.err), U.gold)
	end
	Hud.updateFlare()
end

function Hud.updateFlare()
	local left = flareReadyAt - os.clock()
	if left > 0 then
		Kit.setText(flareBtn, "FLARE " .. tostring(math.ceil(left)))
		Kit.setEnabled(flareBtn, false)
	elseif flareBtn:GetAttribute("Cooling") ~= false then
		Kit.setText(flareBtn, "FLARE")
		Kit.setEnabled(flareBtn, true, Color3.fromRGB(255, 106, 31))
	end
	flareBtn:SetAttribute("Cooling", left > 0)
end

-- The red "!" on QUESTS: a gift to open or a finished quest to claim.
function Hud.setQuestBadge(on: boolean)
	(questsBtn:FindFirstChild("Badge") :: TextLabel).Visible = on
end

-- The player's coins and gems (from their save).
function Hud.setWallet(coins: number, gems: number)
	wallet.Text = string.format("%s COINS · %s GEMS", Kit.formatNum(coins), Kit.formatNum(gems))
	wallet:SetAttribute("Coins", coins)
end

function Hud.lobby(data: any)
	lobbyTables = {}
	for _, t in data.tables do
		lobbyTables[t.index] = t
	end
	emit("lobbyTables", lobbyTables)
	if state.phase == "lobby" then
		Hud.refresh()
	end
end

function Hud.setPad(index: number?)
	if onPadIndex ~= index then
		onPadIndex = index
		if state.phase == "lobby" then
			Hud.refresh()
		end
	end
end

-- The list refreshes every LiveRefresh seconds while it's open.
Hud.LiveRefresh = 3
local liveOpenedAt = 0
function Hud.openLive()
	local wasOpen = livePanel.Visible
	Kit.clear(livePanel)
	livePanel.Visible = true
	if not wasOpen then
		liveOpenedAt = os.clock()
		local stamp = liveOpenedAt
		task.spawn(function()
			while livePanel.Visible and liveOpenedAt == stamp do
				task.wait(Hud.LiveRefresh)
				if livePanel.Visible and liveOpenedAt == stamp then
					Hud.openLive()
				end
			end
		end)
	end
	Kit.label({
		Text = "LIVE GAMES",
		Size = UDim2.new(1, -20, 0, 40),
		Position = UDim2.new(0.5, 0, 0, 10),
		AnchorPoint = Vector2.new(0.5, 0),
		TextColor3 = U.gold,
		ZIndex = 31,
		Parent = livePanel,
	})
	local list = Kit.new("Frame", {
		Size = UDim2.new(1, -30, 1, -120),
		Position = UDim2.new(0.5, 0, 0, 60),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		ZIndex = 31,
		Parent = livePanel,
	})
	Kit.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = list
	local games = Net.invoke("liveGames") or {}
	if #games == 0 then
		Kit.label({
			Text = "NO GAMES ON RIGHT NOW",
			Size = UDim2.new(1, 0, 0, 30),
			TextColor3 = U.muted,
			ZIndex = 31,
			Parent = list,
		})
	end
	for i, g in games do
		local row = Kit.glassCard({
			Size = UDim2.new(1, 0, 0, 62),
			BackgroundColor3 = Color3.fromRGB(36, 16, 86),
			LayoutOrder = i,
			ZIndex = 31,
			Parent = list,
		}, U.pink, 2)
		Kit.label({
			Name = "Title",
			Text = string.format(
				"%s'S GAME · %s · ROUND %d%s",
				string.upper(g.host or "?"),
				g.mode,
				g.round,
				if (g.stage or 0) > 0 then " STAGE " .. g.stage else ""
			),
			Size = UDim2.new(0.66, 0, 0.5, 0),
			Position = UDim2.new(0, 10, 0, 4),
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 32,
			Parent = row,
		})
		Kit.label({
			Name = "Detail",
			Text = string.format(
				"%s · %d:%02d · %s",
				g.phaseLabel or "",
				(g.seconds or 0) // 60,
				(g.seconds or 0) % 60,
				string.upper(table.concat(g.players, ", "))
			),
			FontFace = Kit.Body,
			Size = UDim2.new(0.66, 0, 0.36, 0),
			Position = UDim2.new(0, 10, 0.55, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = U.muted,
			Stroke = false,
			ZIndex = 32,
			Parent = row,
		})
		Kit.button({
			Name = "Watch",
			Text = "WATCH",
			Size = UDim2.new(0, 120, 0, 44),
			Position = UDim2.new(1, -8, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			ZIndex = 33,
			Parent = row,
		}, function()
			if Net.invoke("watch", { index = g.index }) then
				livePanel.Visible = false
			end
		end)
	end
	Kit.button({
		Text = "CLOSE",
		Size = UDim2.new(0, 160, 0, 46),
		Position = UDim2.new(0.5, 0, 1, -12),
		AnchorPoint = Vector2.new(0.5, 1),
		Color = U.disabled,
		ZIndex = 33,
		Parent = livePanel,
	}, function()
		livePanel.Visible = false
	end)
end

-- Core Lab ------------------------------------------------------------------------

-- A line on the message strip, and a banner, for other screens.
function Hud.message(text: string)
	setMessage(text, U.gold)
end

function Hud.banner(title: string, sub: string?, seconds: number?)
	showBanner(title, sub, seconds)
end

-- HOW TO PLAY (the kiosk): the game in three lines.
Hud.RulesLines = {
	{ "HOW TO PLAY 1/3", "TAKE TURNS AS THE WORD SETTER: PICK A SECRET WORD FROM YOUR ENVELOPE" },
	{ "HOW TO PLAY 2/3", "GIVE ONE-WORD CLUES: THE CORE SCORES EACH ONE. 95% LOCKS IT IN FOR EVERYONE" },
	{ "HOW TO PLAY 3/3", "GUESS THE OTHER SETTERS' WORDS FROM THEIR CLUES. RIGHT GUESSES AND DEFENCES SCORE" },
}
function Hud.showRules()
	for i, line in Hud.RulesLines do
		task.delay((i - 1) * 4.5, function()
			if state.phase == "lobby" then
				showBanner(line[1], line[2], 4.2)
			end
		end)
	end
end

-- A full-screen board (the collection) covers the HUD: hide it all, so
-- nothing shows through (the AURAS tab's backdrop is clear for the stage).
Hud.covered = false
function Hud.setCovered(on: boolean)
	Hud.covered = on
	if gui then
		gui.Enabled = not on
	end
end

function Hud.openLab()
	labOpen = true
	Hud.refresh()
	Kit.clear(labPanel)
	labPanel.Visible = true
	local info = Net.invoke("labWords") or { words = {}, admin = false }
	Kit.label({
		Text = "CORE LAB",
		Size = UDim2.new(1, -20, 0, 40),
		Position = UDim2.new(0.5, 0, 0, 10),
		AnchorPoint = Vector2.new(0.5, 0),
		TextColor3 = U.gold,
		ZIndex = 26,
		Parent = labPanel,
	})
	local sub = Kit.label({
		Text = "PICK A PRACTICE WORD, THEN TYPE CLUES TO SEE HOW CLOSE THE CORE THINKS THEY ARE",
		FontFace = Kit.BodyHeavy,
		Size = UDim2.new(1, -30, 0, 22),
		Position = UDim2.new(0.5, 0, 0, 54),
		AnchorPoint = Vector2.new(0.5, 0),
		Stroke = false,
		TextColor3 = U.muted,
		ZIndex = 26,
		Parent = labPanel,
	})
	local _ = sub
	local wordLabel = Kit.label({
		Text = "",
		Size = UDim2.new(1, -30, 0, 36),
		Position = UDim2.new(0.5, 0, 0, 82),
		AnchorPoint = Vector2.new(0.5, 0),
		ZIndex = 26,
		Parent = labPanel,
	})
	local results = Kit.new("ScrollingFrame", {
		Size = UDim2.new(1, -30, 0, 170),
		Position = UDim2.new(0.5, 0, 0, 124),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		CanvasSize = UDim2.new(),
		ScrollBarThickness = 4,
		ZIndex = 26,
		Parent = labPanel,
	})
	Kit.new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = results
	local input = Kit.new("TextBox", {
		Size = UDim2.new(1, -30, 0, 48),
		Position = UDim2.new(0.5, 0, 1, -66),
		AnchorPoint = Vector2.new(0.5, 1),
		BackgroundColor3 = Color3.new(1, 1, 1),
		FontFace = Kit.Display,
		TextSize = 26,
		TextColor3 = U.ink,
		PlaceholderText = if info.admin then "TYPE A CLUE (ADMIN: /WORD TO TEST ANY WORD)" else "TYPE A CLUE",
		Text = "",
		ClearTextOnFocus = false,
		ZIndex = 26,
		Parent = labPanel,
	})
	Kit.corner(14).Parent = input
	Kit.stroke(U.ink, 3, true).Parent = input
	local order = 0
	local function addRow(text: string, color: Color3)
		order -= 1
		local rowCard = Kit.glassCard({
			Size = UDim2.new(1, -10, 0, 30),
			BackgroundColor3 = color:Lerp(Color3.fromRGB(26, 11, 66), 0.84),
			LayoutOrder = order,
			ZIndex = 27,
			Parent = results,
		}, color, 1.5)
		Kit.label({
			Text = text,
			Size = UDim2.new(1, -16, 1, -4),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			TextColor3 = color,
			ZIndex = 28,
			Parent = rowCard,
		})
	end
	local function start(word: string?)
		local r = Net.invoke("labStart", { word = word })
		if r and r.ok then
			wordLabel.Text = "THE WORD: " .. r.word
			Kit.clear(results, true)
		elseif r then
			addRow(r.text, Color3.fromRGB(255, 120, 140))
		end
	end
	input.FocusLost:Connect(function(enter)
		if not enter or input.Text == "" then
			return
		end
		local text = input.Text
		input.Text = ""
		if string.sub(text, 1, 1) == "/" then
			start(string.sub(text, 2))
		else
			local r = Net.invoke("labClue", { text = text })
			if r and r.ok then
				addRow(
					string.format("%s  %.1f%%  %s", r.word, r.score, if r.score >= 90 then r.label else ""),
					Kit.bandColor(r.band)
				)
				if r.first95 then
					addRow(string.format("95%% IN %d CLUES!", r.clues), U.gold)
				end
			elseif r and r.code == "suggest" then
				addRow("DID YOU MEAN: " .. table.concat(r.choices, " · ") .. "?", U.gold)
			elseif r then
				addRow(r.text or "?", Color3.fromRGB(255, 120, 140))
			end
		end
		task.defer(function()
			input:CaptureFocus()
		end)
	end)
	Kit.button({
		Text = "NEW WORD",
		Size = UDim2.new(0, 150, 0, 42),
		Position = UDim2.new(0, 15, 1, -12),
		AnchorPoint = Vector2.new(0, 1),
		ZIndex = 27,
		Parent = labPanel,
	}, function()
		start(nil)
	end)
	Kit.button({
		Text = "95% LIST",
		Color = U.blue,
		Shadow = U.blueShadow,
		Size = UDim2.new(0, 150, 0, 42),
		Position = UDim2.new(0.5, 0, 1, -12),
		AnchorPoint = Vector2.new(0.5, 1),
		ZIndex = 27,
		Parent = labPanel,
	}, function()
		local r = Net.invoke("labList")
		if r and r.ok then
			local parts = {}
			for _, e in r.list do
				table.insert(parts, string.format("%s %.1f", e.word, e.score))
			end
			addRow(table.concat(parts, " · "), U.muted)
		end
	end)
	Kit.button({
		Text = "CLOSE",
		Color = U.disabled,
		Size = UDim2.new(0, 150, 0, 42),
		Position = UDim2.new(1, -15, 1, -12),
		AnchorPoint = Vector2.new(1, 1),
		ZIndex = 27,
		Parent = labPanel,
	}, function()
		labPanel.Visible = false
		labOpen = false
		Net.invoke("labEnd")
		Hud.refresh()
	end)
	start(nil)
	input:CaptureFocus()
end

-- The game -------------------------------------------------------------------------

-- The coins a game paid, on the results panel's right: the total counts up,
-- then the reasons deal in (or the reason it paid nothing).
function Hud.showRewards(d: any)
	local old = resultsPanel:FindFirstChild("Rewards")
	if old then
		old:Destroy()
	end
	local box = Kit.glassCard({
		Name = "Rewards",
		Size = UDim2.new(0.42, -10, 0, 250),
		Position = UDim2.new(1, -14, 0, 70),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = Color3.fromRGB(42, 18, 98),
		ZIndex = 31,
		Parent = resultsPanel,
	}, U.gold, 3)
	local total = Kit.label({
		Name = "Total",
		Text = "+0 COINS",
		Size = UDim2.new(1, -16, 0, 44),
		Position = UDim2.new(0.5, 0, 0, 8),
		AnchorPoint = Vector2.new(0.5, 0),
		TextColor3 = U.gold,
		MaxText = 40,
		ZIndex = 32,
		Parent = box,
	})
	if d.why then
		total.Text = "NO COINS"
		Kit.label({
			Text = d.why,
			FontFace = Kit.BodyHeavy,
			Size = UDim2.new(1, -16, 0, 60),
			Position = UDim2.new(0.5, 0, 0, 60),
			AnchorPoint = Vector2.new(0.5, 0),
			Stroke = false,
			TextColor3 = U.muted,
			ZIndex = 32,
			Parent = box,
		})
		return
	end
	-- rows close up when there are many (stamps and a page bonus add lines)
	local nLines = #(d.lines or {})
	local gap = math.min(25, math.floor((250 - 62) / math.max(1, nLines)))
	for i, line in d.lines or {} do
		local row = Kit.label({
			Name = "Line",
			Text = string.format("%s  +%d", line.label, line.coins),
			FontFace = Kit.BodyHeavy,
			Size = UDim2.new(1, -16, 0, gap - 3),
			Position = UDim2.new(0.5, 0, 0, 56 + (i - 1) * gap),
			AnchorPoint = Vector2.new(0.5, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			Stroke = false,
			TextTransparency = 1,
			ZIndex = 32,
			MaxText = 18,
			Parent = box,
		})
		task.delay(0.6 + 0.18 * i, function()
			Kit.tween(row, 0.25, { TextTransparency = 0 })
			Kit.sound("click", { pitch = 1 + i * 0.06 })
		end)
	end
	if d.titles and #d.titles > 0 then
		local name = d.titles[1]
		task.delay(2.2, function() -- after the rows have dealt in
			showBanner("NEW TITLE!", name .. " (WEAR IT FROM THE WORD BOOK)", 3)
		end)
	elseif d.questsDone and #d.questsDone > 0 then
		setMessage("QUEST DONE: " .. string.upper(d.questsDone[1]) .. ". CLAIM IT IN THE LOBBY", U.green)
	end
	-- the total counts up with ticks
	local want = d.coins or 0
	total:SetAttribute("Coins", want)
	task.spawn(function()
		local steps = 20
		for k = 1, steps do
			if not total.Parent then
				return
			end
			total.Text = string.format("+%d COINS", math.floor(want * k / steps + 0.5))
			task.wait(0.04)
		end
		total.Text = string.format("+%d COINS", want)
	end)
end

-- Settings --------------------------------------------------------------------

function Hud.onSettings(fn: (any) -> ())
	table.insert(settingsListeners, fn)
	fn(settings)
end

local function applySettings()
	for _, fn in settingsListeners do
		task.spawn(fn, settings)
	end
end

-- The saved settings (from the player's data) without saving them again.
function Hud.loadSettings(saved: any)
	if type(saved) ~= "table" then
		return
	end
	for _, k in { "music", "sfx", "shake" } do
		if type(saved[k]) == "boolean" then
			settings[k] = saved[k]
		end
	end
	applySettings()
end

function Hud.settings(): any
	return settings
end

function Hud.openSettings()
	Kit.clear(settingsPanel)
	settingsPanel.Visible = true
	Kit.label({
		Text = "SETTINGS",
		Size = UDim2.new(1, -20, 0, 44),
		Position = UDim2.new(0.5, 0, 0, 10),
		AnchorPoint = Vector2.new(0.5, 0),
		TextColor3 = U.gold,
		ZIndex = 41,
		Parent = settingsPanel,
	})
	local rows = {
		{ key = "music", label = "MUSIC", on = "ON", off = "OFF" },
		{ key = "sfx", label = "SOUND EFFECTS", on = "ON", off = "OFF" },
		{ key = "shake", label = "CAMERA SHAKE", on = "FULL", off = "REDUCED" },
	}
	for i, r in rows do
		local y = 64 + (i - 1) * 58
		local rowCard = Kit.glassCard({
			Size = UDim2.new(1, -32, 0, 50),
			Position = UDim2.new(0, 16, 0, y),
			BackgroundColor3 = Color3.fromRGB(34, 15, 80),
			ZIndex = 41,
			Parent = settingsPanel,
		}, if settings[r.key] then U.green else Color3.fromRGB(110, 92, 168), 2)
		Kit.label({
			Text = r.label,
			Size = UDim2.new(0.55, 0, 0, 38),
			Position = UDim2.new(0, 14, 0.5, 0),
			AnchorPoint = Vector2.new(0, 0.5),
			TextXAlignment = Enum.TextXAlignment.Left,
			ZIndex = 42,
			MaxText = 22,
			Parent = rowCard,
		})
		local b
		b = Kit.button({
			Name = "Toggle_" .. r.key,
			Text = if settings[r.key] then r.on else r.off,
			Color = if settings[r.key] then U.green else U.disabled,
			Size = UDim2.new(0, 134, 0, 38),
			Position = UDim2.new(1, -8, 0.5, 0),
			AnchorPoint = Vector2.new(1, 0.5),
			ZIndex = 43,
			Parent = rowCard,
		}, function()
			settings[r.key] = not settings[r.key]
			Net.invoke("settings.set", { music = settings.music, sfx = settings.sfx, shake = settings.shake })
			applySettings()
			Hud.openSettings()
		end)
		local _ = b
	end
	Kit.button({
		Name = "CloseSettings",
		Text = "CLOSE",
		Color = U.disabled,
		Size = UDim2.new(0, 160, 0, 44),
		Position = UDim2.new(0.5, 0, 1, -14),
		AnchorPoint = Vector2.new(0.5, 1),
		ZIndex = 42,
		Parent = settingsPanel,
	}, function()
		settingsPanel.Visible = false
	end)
end

function Hud.submit(text: string, slot: number)
	if text == "" then
		return
	end
	if state.phase == "practice" then
		Net.act("m", { k = "practice", d = { text = text } })
		box.Text = ""
	elseif state.phase == "clue" and isSetter() then
		Net.act("m", { k = "clue", d = { text = text } })
		box.Text = ""
	elseif state.phase == "guess" and not isSetter() then
		Hud.sendGuess(true)
	end
	local _ = slot
end

function Hud.sendGuess(lock: boolean)
	Net.act("m", { k = "guess", d = { slot = 1, text = guessDraft[1], lock = lock and not tokenOpen } })
	if tokenOpen then
		Net.act("m", { k = "guess", d = { slot = 2, text = guessDraft[2], lock = lock } })
	end
end

local function chip(text: string, top: boolean)
	local b = Kit.button({
		Text = if top then text .. "?" else text,
		Color = if top then U.gold else Color3.new(1, 1, 1),
		Size = UDim2.new(0, if top then 200 else 150, 0, 40),
		LayoutOrder = if top then 0 else 1,
		Parent = chips,
	}, function()
		chips.Visible = false
		Hud.submit(text, 1)
	end)
	return b
end

-- Score reports (build prompt 18): after a turn each clue gets a small FLAG
-- ("score seem wrong?"); the server checks it against the turn just played.
local flagged: { [number]: boolean } = {}
Hud.flagged = flagged
local renderClues: () -> ()
function Hud.flag(i: number)
	if flagged[i] then
		return
	end
	local r = Net.invoke("report.clue", { index = i })
	if type(r) == "table" and r.ok then
		flagged[i] = true
		Hud.message(r.text or "THANKS! THE OWNER WILL CHECK IT")
	else
		Hud.message(type(r) == "table" and r.text or "THAT DIDN'T WORK")
	end
	renderClues()
end

function renderClues()
	Kit.clear(clueList, true)
	local canFlag = state.phase == "turnEnd" and not watching
	local best = 0
	for _, c in clues do
		best = math.max(best, c.score)
	end
	for i, c in clues do
		local band = bandOf(c.score)
		local bCol = Kit.bandColor(band)
		local card = Kit.glassCard({
			Size = UDim2.new(1, 0, 0, 56),
			BackgroundColor3 = bCol:Lerp(Color3.fromRGB(28, 12, 70), 0.8),
			LayoutOrder = i,
			Parent = clueList,
		}, if c.score >= 95 then U.gold else bCol, if c.score >= 95 then 3.5 else 2.5)
		Kit.label({
			Text = c.word,
			Size = UDim2.new(0.62, 0, 0, 24),
			Position = UDim2.new(0, 10, 0, 9),
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = card,
		})
		Kit.label({
			Text = string.format("%.1f%%", c.score),
			TextColor3 = Kit.bandColor(band),
			Size = UDim2.new(0.34, 0, 0, 24),
			Position = UDim2.new(1, -8, 0, 9),
			AnchorPoint = Vector2.new(1, 0),
			TextXAlignment = Enum.TextXAlignment.Right,
			Parent = card,
		})
		local flaggable = canFlag and not c.core
		if flaggable then
			local f = Kit.button({
				Name = "Flag" .. i,
				Text = if flagged[i] then "SENT" else "FLAG",
				Color = if flagged[i] then U.disabled else U.pink,
				Size = UDim2.new(0, 56, 0, 20),
				Position = UDim2.new(1, -8, 1, -5),
				AnchorPoint = Vector2.new(1, 1),
				ZIndex = card.ZIndex + 2,
				Parent = card,
			}, function()
				Hud.flag(i)
			end)
			f:SetAttribute("Enabled", not flagged[i])
		end
		local bar = Kit.new("Frame", {
			Size = UDim2.new(1, if flaggable then -80 else -20, 0, 9),
			Position = UDim2.new(0, 10, 1, -14),
			BackgroundColor3 = Color3.fromRGB(90, 60, 170),
			BorderSizePixel = 0,
			Parent = card,
		})
		Kit.corner(5).Parent = bar
		local fill = Kit.new("Frame", {
			Size = UDim2.new(math.clamp(c.score / 100, 0, 1), 0, 1, 0),
			BackgroundColor3 = Kit.bandColor(band),
			BorderSizePixel = 0,
			Parent = bar,
		})
		Kit.corner(5).Parent = fill
		local tag = if c.core
			then "CORE'S PICK"
			elseif c.locked then "LOCKED"
			elseif c.score == best and best >= 85 then "BEST"
			else nil
		if tag then
			local t = Kit.label({
				Text = tag,
				Size = UDim2.new(0, 96, 0, 18),
				Position = UDim2.new(1, -10, 0, -11),
				AnchorPoint = Vector2.new(1, 0),
				BackgroundTransparency = 0,
				BackgroundColor3 = if c.core then Color3.fromRGB(122, 215, 255) elseif c.locked then U.green else U.gold,
				TextColor3 = U.ink,
				Stroke = 0,
				Rotation = 2,
				Parent = card,
			})
			Kit.corner(6).Parent = t
		end
		Kit.label({
			Text = "STAGE " .. c.stage,
			FontFace = Kit.BodyHeavy,
			Size = UDim2.new(0, 60, 0, 14),
			Position = UDim2.new(0, 10, 0, -7),
			BackgroundTransparency = 0,
			BackgroundColor3 = U.ink,
			TextColor3 = U.muted,
			Stroke = false,
			Parent = card,
		})
	end
	clueList.CanvasPosition = Vector2.new(0, 1e6)
end

local function renderScores()
	Kit.clear(scoreList, true)
	local seats = state.seats or {}
	local sorted = table.clone(seats)
	table.sort(sorted, function(a, b)
		return a.points > b.points
	end)
	local locked = {}
	for _, k in (state.turn and state.turn.locked or {}) do
		locked[k] = true
	end
	local colors = {
		Color3.fromRGB(255, 59, 107),
		Color3.fromRGB(255, 154, 31),
		Color3.fromRGB(46, 230, 107),
		Color3.fromRGB(31, 184, 255),
		Color3.fromRGB(154, 92, 255),
		Color3.fromRGB(255, 225, 31),
	}
	for i, s in sorted do
		local pCol = colors[s.color] or U.panelHi
		local row = Kit.glassCard({
			Size = UDim2.new(1, 0, 0, 42),
			BackgroundColor3 = if i == 1
				then pCol:Lerp(Color3.fromRGB(36, 16, 86), 0.72)
				else Color3.fromRGB(32, 14, 78),
			LayoutOrder = i,
			Parent = scoreList,
		}, if i == 1 then U.gold else pCol, if i == 1 then 3 else 2.5)
		local stripe = Kit.new("Frame", {
			Size = UDim2.new(0, 5, 1, -10),
			Position = UDim2.new(0, 3, 0, 5),
			BackgroundColor3 = pCol,
			BorderSizePixel = 0,
			Parent = row,
		})
		Kit.corner(3).Parent = stripe
		local tag, tagColor = nil, U.gold
		if state.turn and state.turn.setter == s.key then
			tag, tagColor = "SETTER", U.pink
		elseif locked[s.key] then
			tag, tagColor = "LOCKED IN", U.green
		end
		if tag then
			local chip = Kit.label({
				Text = tag,
				Size = UDim2.new(0, 78, 0, 16),
				Position = UDim2.new(1, -8, 0, -9),
				AnchorPoint = Vector2.new(1, 0),
				BackgroundTransparency = 0,
				BackgroundColor3 = tagColor,
				TextColor3 = U.ink,
				Stroke = 0,
				ZIndex = 2,
				Parent = row,
			})
			Kit.corner(6).Parent = chip
		end
		Kit.label({
			Text = string.upper(s.name) .. (if s.key == myKey then " (YOU)" else ""),
			Size = UDim2.new(0.74, 0, 0.7, 0),
			Position = UDim2.new(0, 8, 0.15, 0),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = if s.connected then U.text else U.disabled,
			Parent = row,
		})
		Kit.label({
			Text = tostring(s.points),
			Size = UDim2.new(0.22, 0, 0.7, 0),
			Position = UDim2.new(1, -8, 0.15, 0),
			AnchorPoint = Vector2.new(1, 0),
			TextColor3 = U.gold,
			Parent = row,
		})
	end
end

local function renderEnvelope()
	Kit.clear(envelopePanel)
	Kit.label({
		Text = "PICK YOUR SECRET WORD",
		Size = UDim2.new(1, -20, 0, 40),
		Position = UDim2.new(0.5, 0, 0, 12),
		AnchorPoint = Vector2.new(0.5, 0),
		Parent = envelopePanel,
	})
	for i, w in envelope do
		local col = (i - 1) % 2
		local row = (i - 1) // 2
		local b = Kit.button({
			Text = w.word,
			Color = if w.used then U.disabled else Color3.new(1, 1, 1),
			Size = UDim2.new(0.44, 0, 0, 52),
			Position = UDim2.new(if i == 5 then 0.5 else (0.27 + col * 0.46), 0, 0, 64 + row * 70),
			AnchorPoint = Vector2.new(0.5, 0),
			Parent = envelopePanel,
		}, function()
			Net.act("m", { k = "pick", d = { id = w.id } })
			envelopePanel.Visible = false
		end)
		if w.used then
			Kit.setEnabled(b, false)
		end
	end
end

local function renderPractice(board: { any })
	Kit.clear(practiceBoard)
	Kit.label({
		Text = "CLOSEST SO FAR",
		Size = UDim2.new(1, -20, 0, 30),
		Position = UDim2.new(0.5, 0, 0, 8),
		AnchorPoint = Vector2.new(0.5, 0),
		TextColor3 = U.gold,
		Parent = practiceBoard,
	})
	for i, e in board do
		local bCol = Kit.bandColor(bandOf(e.score))
		local row = Kit.glassCard({
			Size = UDim2.new(1, -20, 0, 28),
			Position = UDim2.new(0.5, 0, 0, 10 + i * 32),
			AnchorPoint = Vector2.new(0.5, 0),
			BackgroundColor3 = bCol:Lerp(Color3.fromRGB(24, 10, 62), 0.82),
			Parent = practiceBoard,
		}, if i == 1 then U.gold else bCol, if i == 1 then 2 else 1.5)
		Kit.label({
			Text = string.format("%d. %s  %.1f%%", i, string.upper(e.name), e.score),
			Size = UDim2.new(1, -14, 1, -4),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			TextColor3 = if i == 1 then U.gold else U.text,
			TextXAlignment = Enum.TextXAlignment.Left,
			Parent = row,
		})
	end
end

local function renderResults(res: any)
	Kit.clear(resultsPanel)
	resultsPanel.Visible = true
	local title = Kit.label({
		Name = "Title",
		Text = "RESULTS",
		Size = UDim2.new(1, -20, 0, 54),
		Position = UDim2.new(0.5, 0, 0, 10),
		AnchorPoint = Vector2.new(0.5, 0),
		TextColor3 = U.gold,
		MaxText = 52,
		ZIndex = 31,
		Parent = resultsPanel,
	})
	-- the title slams in (handoff 8.5)
	local slam = Instance.new("UIScale")
	slam.Scale = 2.4
	slam.Parent = title
	Kit.tween(slam, 0.45, { Scale = 1 }, Enum.EasingStyle.Back)
	local medalCols = { U.gold, Color3.fromRGB(205, 218, 240), Color3.fromRGB(235, 152, 84) }
	for i, r in res.rows do
		local mCol = medalCols[r.place] or U.panelHi
		local rowCard = Kit.glassCard({
			Size = UDim2.new(0.56, -22, 0, 38),
			Position = UDim2.new(0, 70, 0, 70 + (i - 1) * 44),
			BackgroundColor3 = if r.place == 1
				then U.gold:Lerp(Color3.fromRGB(46, 20, 110), 0.72)
				else Color3.fromRGB(34, 15, 82),
			ZIndex = 31,
			Parent = resultsPanel,
		}, if r.key == myKey then U.gold else mCol, if r.place == 1 then 3 else 2)
		local row = Kit.label({
			Text = string.format(
				"%d.  %s%s  %d",
				r.place,
				string.upper(r.name),
				if r.key == myKey then " (YOU!)" else "",
				r.points
			),
			Size = UDim2.new(1, -18, 1, -6),
			Position = UDim2.new(0.5, 0, 0.5, 0),
			AnchorPoint = Vector2.new(0.5, 0.5),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = if r.key == myKey or r.place == 1 then U.gold else U.text,
			ZIndex = 32,
			Parent = rowCard,
		})
		row.TextTransparency = 1
		task.delay(0.15 * i, function()
			Kit.tween(rowCard, 0.35, { Position = UDim2.new(0, 16, 0, 70 + (i - 1) * 44) }, Enum.EasingStyle.Back)
			Kit.tween(row, 0.3, { TextTransparency = 0 })
		end)
	end
	local stats = {}
	if res.stats.bestClue then
		table.insert(
			stats,
			string.format("BEST CLUE: %s %.1f%%", string.upper(res.stats.bestClue.name), res.stats.bestClue.score)
		)
	end
	if res.stats.fastest then
		table.insert(
			stats,
			string.format("FASTEST GUESS: %s %.1fs", string.upper(res.stats.fastest.name), res.stats.fastest.time)
		)
	end
	if res.stats.defence then
		table.insert(
			stats,
			string.format("BEST DEFENCE: %s +%d", string.upper(res.stats.defence.name), res.stats.defence.points)
		)
	end
	Kit.label({
		Text = table.concat(stats, "   "),
		FontFace = Kit.BodyHeavy,
		Size = UDim2.new(1, -30, 0, 22),
		Position = UDim2.new(0.5, 0, 1, -76),
		AnchorPoint = Vector2.new(0.5, 1),
		TextColor3 = U.muted,
		Stroke = false,
		ZIndex = 31,
		Parent = resultsPanel,
	})
	if not watching then
		local again
		again = Kit.button({
			Text = "PLAY AGAIN",
			Size = UDim2.new(0, 200, 0, 50),
			Position = UDim2.new(0.5, -8, 1, -14),
			AnchorPoint = Vector2.new(1, 1),
			ZIndex = 32,
			Parent = resultsPanel,
		}, function()
			if Net.invoke("again") then
				Kit.setText(again, "WAITING...")
				Kit.setEnabled(again, false)
			end
		end)
		Kit.button({
			Text = "LOBBY",
			Color = U.disabled,
			Size = UDim2.new(0, 160, 0, 50),
			Position = UDim2.new(0.5, 8, 1, -14),
			AnchorPoint = Vector2.new(0, 1),
			ZIndex = 32,
			Parent = resultsPanel,
		}, function()
			Net.invoke("toLobby")
			resultsPanel.Visible = false
			Hud.toLobby()
		end)
	end
end

-- The goal line: what to do right now, for each role and phase (12).
-- The tutorial's four steps (build prompt 16), on the goal line.
local function tutorialGoal(): string?
	local p = state.phase
	local t = state.turn
	local mine = t ~= nil and t.setter == myKey
	if p == "intro" or p == "lots" or p == "envelopes" then
		return "TUTORIAL · THE TUTORIAL HOST WILL PLAY WITH YOU"
	elseif p == "practice" then
		return "STEP 1/4 · TYPE ANY WORD AND SEE ITS SCORE (OPPOSITES SCORE HIGH TOO!)"
	elseif (p == "turnIntro" or p == "pick") and mine then
		return "STEP 2/4 · YOU'RE THE SETTER: PICK ONE WORD FROM YOUR ENVELOPE"
	elseif p == "clue" and mine then
		return "STEP 2/4 · GIVE CLUES UNTIL ONE SCORES 95% (MISS 8 AND THE CORE PICKS ONE)"
	elseif p == "guess" and not mine then
		if tokenOpen then
			return "STEP 4/4 · TWO GUESSES THIS STAGE: TYPE ONE IN EACH BOX"
		elseif guessDraft[1] ~= "" then
			return "STEP 4/4 · PRESS EXTRA GUESS TO USE A TOKEN FOR A SECOND TRY"
		end
		return "STEP 3/4 · GUESS THE HOST'S SECRET WORD FROM ITS CLUES"
	elseif p == "results" then
		return "TUTORIAL DONE! YOU'RE READY FOR A REAL TABLE"
	end
	return nil
end

local function goalText(): string
	local p = state.phase
	local t = state.turn
	if state.tutorial then
		local line = tutorialGoal()
		if line then
			return line
		end
	end
	if watching then
		return if t then "WATCHING · " .. nameOf(t.setter) .. " IS SETTING" else "WATCHING"
	end
	if p == "lobby" then
		if onPadIndex then
			return "PRESS PLAY TO START THIS TABLE · OTHERS CAN HOP ON THE PAD"
		end
		return "STAND ON A PAD BY A DOOR, THEN PRESS PLAY"
	elseif p == "intro" then
		return "WELCOME TO THE CHAMBER"
	elseif p == "lots" then
		return "DRAWING LOTS FOR THE ORDER"
	elseif p == "envelopes" then
		return "YOUR ENVELOPE: FIVE SECRET WORDS ONLY YOU CAN SEE"
	elseif p == "practice" then
		return "PRACTICE: TYPE ANY WORD AND SEE HOW CLOSE IT IS · PRESS READY"
	elseif p == "turnIntro" then
		return if t and t.setter == myKey
			then "YOU ARE THE WORD SETTER!"
			else nameOf(t and t.setter or 0) .. " IS THE WORD SETTER"
	elseif p == "pick" then
		return if isSetter() then "PICK ONE WORD FROM YOUR ENVELOPE" else nameOf(t.setter) .. " IS PICKING A WORD"
	elseif p == "clue" then
		if isSetter() then
			return string.format("TYPE A CLUE THAT HITS 95%% · %d CLUES LEFT", t.cluesLeft)
		end
		return nameOf(t.setter) .. " IS GIVING CLUES. YOU CAN START TYPING YOUR ANSWER"
	elseif p == "guess" then
		if isSetter() then
			return "THE OTHERS ARE GUESSING YOUR WORD"
		end
		local mine = false
		for _, k in t.locked do
			if k == myKey then
				mine = true
			end
		end
		if mine then
			return "LOCKED IN. WAITING FOR THE OTHERS"
		end
		return string.format("GUESS %s'S WORD · %ds", nameOf(t.setter), math.ceil(state.timer))
	elseif p == "reveal" then
		return "THE ANSWERS..."
	elseif p == "turnEnd" then
		return "THE WORD WAS..."
	elseif p == "roundSummary" then
		return "ROUND 2: DOUBLE POINTS"
	elseif p == "results" then
		return "GAME OVER"
	end
	return ""
end

function Hud.refresh()
	local p = state.phase
	local inGame = p ~= "lobby"
	goal.Text = goalText()
	timerLabel.Visible = inGame and state.timer ~= nil and state.timer > 0
	scoreList.Visible = inGame and p ~= "results"
	clueList.Visible = inGame and (p == "clue" or p == "guess" or p == "reveal" or p == "turnEnd")
	practiceBoard.Visible = p == "practice"
	secretChip.Visible = inGame and isSetter() and mySecret ~= nil and (p == "clue" or p == "guess" or p == "reveal")
	if mySecret then
		secretChip.Text = "YOUR WORD: " .. mySecret
	end
	local typing = (p == "practice")
		or (p == "clue" and isSetter())
		or ((p == "clue" or p == "guess") and not isSetter() and not watching)
	box.Visible = typing and not watching
	box.PlaceholderText = if p == "practice" then "TYPE ANY WORD" elseif isSetter() then "TYPE A CLUE" else "YOUR ANSWER"
	box2.Visible = box.Visible and tokenOpen and not isSetter() and p ~= "practice"
	box2.PlaceholderText = "SECOND ANSWER"
	-- with the second box open, the message and the spelling choices move up
	-- above both boxes (the boxes covered them: the owner's screenshot)
	message.Position = UDim2.new(0.5, 0, 0, if box2.Visible then -74 else 0)
	chips.Position = UDim2.new(0, 0, 0, if box2.Visible then -46 else 28)
	lockBtn.Visible = p == "guess" and not isSetter() and not watching
	tokenBtn.Visible = (p == "clue" or p == "guess") and not isSetter() and not watching and not tokenOpen
	readyBtn.Visible = p == "practice" and not watching
	envelopePanel.Visible = p == "pick" and isSetter() and not watching
	if not box.Visible then
		chips.Visible = false
	end
	updateLobbyButtons()
end

-- Events from the match ----------------------------------------------------------

local function onMatch(e: string, d: any)
	if e == "state" then
		local prev = state.phase
		state = d
		seatsByKey = {}
		for _, s in d.seats do
			seatsByKey[s.key] = s
		end
		if d.turn then
			clues = d.turn.clues
		else
			clues = {}
		end
		if prev ~= d.phase then
			if d.phase == "clue" or d.phase == "pick" then
				chips.Visible = false
			end
			if d.phase == "turnIntro" then
				table.clear(flagged)
				mySecret = nil
				tokenOpen = false
				guessDraft = { "", "" }
				box.Text = ""
				box2.Text = ""
				showBanner(
					if d.turn.setter == myKey
						then "YOU ARE THE WORD SETTER"
						else nameOf(d.turn.setter) .. " IS THE WORD SETTER",
					nil,
					2.5
				)
			elseif d.phase == "guess" and not isSetter() and not watching then
				-- Send what was typed early; focus the answer box.
				if guessDraft[1] ~= "" then
					Hud.sendGuess(false)
				end
				box:CaptureFocus()
			elseif d.phase == "clue" and isSetter() then
				box:CaptureFocus()
			elseif d.phase == "lots" then
				local order = {}
				for i, k in d.order do
					table.insert(order, i .. ". " .. nameOf(k))
				end
				showBanner("THE ORDER", table.concat(order, "   "), 5)
			elseif d.phase == "practice" then
				Kit.setEnabled(readyBtn, true)
				box:CaptureFocus()
			elseif d.phase == "roundSummary" then
				showBanner("ROUND 2: DOUBLE POINTS", "THE WORDS YOU USED ARE GREYED OUT", 5)
			elseif d.phase == "results" then
				box:ReleaseFocus()
			end
		end
		renderClues()
		renderScores()
		Hud.refresh()
	elseif e == "envelope" then
		envelope = d.words
		renderEnvelope()
		Hud.refresh()
	elseif e == "secret" then
		mySecret = d.word
		Hud.refresh()
	elseif e == "clue" then
		-- the score lands with the Core, after its spin-up
		local band, label = bandOf(d.score)
		task.delay(Config.Feel.SpinUp, function()
			showBurst(d.word, d.score, band, label)
			if d.locked and not d.core then
				showBanner(string.format("%s  %.1f%%", d.word, d.score), "LOCKED IN! NOW EVERYONE ELSE GUESSES", 2.5)
			end
		end)
	elseif e == "corePick" then
		showBanner("THE CORE STEPS IN", "A RANDOM 95% CLUE", 2.5)
	elseif e == "reject" then
		setMessage(d.text or "")
	elseif e == "suggest" then
		Kit.clear(chips, true)
		chips.Visible = true
		Kit.label({ Text = "DID YOU MEAN:", Size = UDim2.new(0, 150, 0, 30), LayoutOrder = -1, Parent = chips })
		for i, c in d.choices do
			chip(c, i == 1)
		end
	elseif e == "practiceScore" then
		local band = bandOf(d.score)
		showBurst(d.word, d.score, band)
	elseif e == "practice" then
		renderPractice(d.board)
	elseif e == "tokenOpen" then
		tokenOpen = true
		Hud.refresh()
	elseif e == "reveal" then
		local lines = {}
		for _, r in d.results do
			local words = {}
			for _, a in r.answers do
				table.insert(
					words,
					a.word .. (if a.fixed then " (FIXED)" else "") .. (if a.correct then " (RIGHT)" else " (WRONG)")
				)
			end
			table.insert(lines, nameOf(r.key) .. ": " .. (if #words > 0 then table.concat(words, ", ") else "—"))
		end
		if d.anyCorrect then
			showBanner("GOT IT!", table.concat(lines, "   "), 4)
		else
			showBanner(
				string.format("NOBODY GOT IT! %s +%d", nameOf(d.setter), d.setterPoints),
				table.concat(lines, "   "),
				4
			)
		end
	elseif e == "stage" then
		showBanner("STAGE " .. d.stage, "NEW CLUES, THE OLD ONES STAY UP", 3)
	elseif e == "turnEnd" then
		local best = {}
		for _, b in d.best do
			table.insert(best, string.format("%s %.1f%%", b.word, b.score))
		end
		showBanner(
			if d.word ~= "" then "THE WORD: " .. d.word else "TURN OVER",
			"BEST CLUES: " .. table.concat(best, " · "),
			5
		)
	elseif e == "rewards" then
		Hud.showRewards(d)
	elseif e == "results" then
		renderResults(d)
	elseif e == "areYouThere" then
		showBanner("ARE YOU THERE?", "TYPE A CLUE NEXT TIME OR YOU'LL BE SKIPPED", 4)
	elseif e == "left" then
		setMessage(string.upper(d.name) .. " LEFT", U.muted)
	end
	emit(e, d)
end

-- Boot -------------------------------------------------------------------------------

-- One layout for the whole HUD (handoff 8.1). Every piece is sized and placed
-- here from the real screen size: k scales the pieces down on phones and up on
-- big screens; the side columns end above the dock whenever they would reach
-- it, and centred panels shrink to fit. tests/client_smoke checks no two
-- pieces overlap at desktop, phone, tablet and ultrawide sizes.
local function scaleOf(inst: GuiObject, k: number)
	local s = inst:FindFirstChild("LayoutScale") :: UIScale?
	if not s then
		local n = Instance.new("UIScale")
		n.Name = "LayoutScale"
		n.Parent = inst
		s = n
	end
	(s :: UIScale).Scale = k
end

Hud.MinScale = 0.5
Hud.MaxScale = 1.25

function Hud.setAdmin(on: boolean)
	if adminBtn and adminBtn.Visible ~= on then
		adminBtn.Visible = on
		local cam = workspace.CurrentCamera
		if cam then
			Hud.layout(cam.ViewportSize.X, cam.ViewportSize.Y)
		end
	end
end

function Hud.layout(w: number, h: number)
	local k = math.clamp(math.min(w / 1280, h / 720), Hud.MinScale, Hud.MaxScale)
	local goalH = math.max(28, math.floor(44 * k))
	-- the goal line stays clear of the ? and SETTINGS on the right
	local guideLeft = w - (12 + 96 * k + 8 + 130 * k + 8) - 44 * k
	if adminBtn.Visible then
		guideLeft -= 96 * k + 8
	end
	goal.Size = UDim2.new(0, math.floor(math.min(w * 0.5, 2 * (guideLeft - w / 2 - 8))), 0, goalH)
	timerLabel.Size = UDim2.new(0, math.floor(96 * k), 0, math.floor(44 * k))
	local secretH = math.max(20, math.floor(30 * k))
	secretChip.Position = UDim2.new(0.5, 0, 0, 8 + goalH + 6)
	secretChip.Size = UDim2.new(0.26, 0, 0, secretH)
	local topBottom = 8 + goalH + 6 + secretH + 8
	scaleOf(settingsBtn, k)
	settingsBtn.Position = UDim2.new(1, -12 - 96 * k - 8, 0, 8)
	scaleOf(guideBtn, k)
	guideBtn.Position = UDim2.new(1, -12 - 96 * k - 8 - 44 * k - 8, 0, 8)
	scaleOf(adminBtn, k)
	adminBtn.Position = UDim2.new(1, -12 - 96 * k - 8 - 44 * k - 8 - 44 * k - 8, 0, 8)
	-- the left column, bottom up: CLUE STYLES, PODIUMS, AURAS, QUESTS,
	-- WORD BOOK, FLARE
	for i, b in { cluesBtn, podiumsBtn, collectBtn, questsBtn, bookBtn } do
		scaleOf(b, k)
		b.Position = UDim2.new(0, 12 + 28 * k, 1, -16 - 58 * (i - 1) * k)
	end
	scaleOf(choicePanel, k)
	choicePanel.Position = UDim2.new(0.5, 0, 1, -16 - 70 * k - 10)
	scaleOf(flareBtn, k)
	if state.phase == "lobby" then
		flareBtn.Size = UDim2.new(0, 190, 0, 50)
		flareBtn.Position = UDim2.new(0, 12 + 28 * k, 1, -16 - 290 * k)
	else
		flareBtn.Size = UDim2.new(0, 150, 0, 40)
		flareBtn.Position = UDim2.new(0, 12 + 28 * k, 1, -16)
	end
	scaleOf(storeBtn, k)
	storeBtn.Position = UDim2.new(1, -12, 1, -16 - (46 + 8) * 2 * k)
	scaleOf(wallet, k)
	wallet.Position = UDim2.new(1, -12, 0, 8 + 48 * k)

	-- The dock, bottom middle.
	scaleOf(dock, k)
	local dockW, dockH = 560 * k, 190 * k
	local dockTop = h - 12 - dockH
	local dockLeft, dockRight = w / 2 - dockW / 2, w / 2 + dockW / 2

	-- Left column: the scoreboard (below the chat corner), above LEAVE.
	scaleOf(lobbyBtn, k)
	scaleOf(skipTutBtn, k)
	local leaveTop = h - 16 - 40 * k
	local scoresW = 210 * k
	local scoresTop = math.max(topBottom, math.floor(h * 0.3))
	local scoresBottom = leaveTop - 8
	if 10 + scoresW > dockLeft - 8 then
		scoresBottom = math.min(scoresBottom, dockTop - 8)
	end
	scaleOf(scoreList, k)
	scoreList.Position = UDim2.new(0, 10, 0, scoresTop)
	scoreList.Size = UDim2.new(0, 210, 0, math.max(0, (scoresBottom - scoresTop) / k))

	-- Right column: the clue list or the practice board, below the timer.
	local rightTop = 8 + 44 * k + 8
	local function rightColumn(widthBase: number): number
		local left = w - 10 - widthBase * k
		if left < dockRight + 8 then
			return dockTop - 8
		end
		return h - 12
	end
	scaleOf(clueList, k)
	clueList.Position = UDim2.new(1, -10, 0, rightTop)
	clueList.Size = UDim2.new(0, 290, 0, math.max(0, (rightColumn(290) - rightTop) / k))
	scaleOf(practiceBoard, k)
	practiceBoard.Position = UDim2.new(1, -10, 0, rightTop)
	practiceBoard.Size = UDim2.new(0, 260, 0, math.min(210, math.max(0, (rightColumn(260) - rightTop) / k)))

	-- Lobby buttons: PLAY bottom middle, the host's choices either side,
	-- LIVE GAMES and CORE LAB stacked bottom right.
	scaleOf(playBtn, k)
	scaleOf(modeBtn, k)
	scaleOf(botsBtn, k)
	scaleOf(liveBtn, k)
	scaleOf(labBtn, k)
	modeBtn.Position = UDim2.new(0.5, -(120 + 16) * k, 1, -22)
	botsBtn.Position = UDim2.new(0.5, (120 + 16) * k, 1, -22)
	labBtn.Position = UDim2.new(1, -12, 1, -16 - (46 + 8) * k)

	-- Centred panels shrink to fit the screen.
	local function fit(panel: GuiObject, bw: number, bh: number)
		scaleOf(panel, math.min(k * 1.1, (w - 20) / bw, (h - 20) / bh, 1.25))
	end
	fit(envelopePanel, 420, 300)
	fit(resultsPanel, 520, 420)
	fit(livePanel, 460, 380)
	fit(labPanel, 560, 420)
	fit(settingsPanel, 400, 300)
	fit(skipTutPanel, 460, 250)
	-- the banner sits between the scoreboard and the clue list (it covered
	-- the clue list in the owner's screenshot)
	scaleOf(banner, k)
	local leftEdge = 10 + 210 * k + 10
	local rightEdge = w - 10 - 290 * k - 10
	local half = math.min(w / 2 - leftEdge, rightEdge - w / 2, w * 0.31)
	banner.Size = UDim2.new(0, math.max(160, 2 * half / k), 0, 110)
	scaleOf(burst, k)
	burst.Size = UDim2.new(0.5 / k, 0, 0, 80)
end

function Hud.init()
	build()
	Net.on("lobby", Hud.lobby)
	Net.on("m", function(p)
		onMatch(p.e, p.d)
	end)
	Net.on("chamber", function(p)
		myKey = p.you
		watching = p.watching == true
		resultsPanel.Visible = false
		labPanel.Visible = false
		labOpen = false
		state = { phase = "intro", seats = {} }
		emit("chamber", p)
		Hud.refresh()
	end)
	Net.on("camera", function(p)
		if p.mode == "lobby" then
			Hud.toLobby()
		end
	end)
	Net.on("notice", function(p)
		setMessage(p.text, U.gold)
	end)
	local lastSize = Vector2.new()
	RunService.Heartbeat:Connect(function(dt)
		local cam = workspace.CurrentCamera
		if cam and cam.ViewportSize ~= lastSize then
			lastSize = cam.ViewportSize
			-- The HUD sits under Roblox's top bar (IgnoreGuiInset off).
			local ok, inset = pcall(function()
				return GuiService:GetGuiInset()
			end)
			Hud.layout(lastSize.X, lastSize.Y - (if ok and inset then inset.Y else 0))
		end
		if flareBtn.Visible then
			Hud.updateFlare()
		end
		if state.timer then
			state.timer = math.max(0, state.timer - dt)
			-- the same "0:05" as the chamber's timer rings
			local secs = math.ceil(state.timer)
			timerLabel.Text = string.format("%d:%02d", secs // 60, secs % 60)
			timerLabel.TextColor3 = if state.timer <= 10 then Color3.fromRGB(255, 106, 31) else U.text
			if state.phase == "guess" and os.clock() - lastDraftSent > 0.6 and not isSetter() and not watching then
				lastDraftSent = os.clock()
				-- the goal line counts down; the draft reaches the server for the buzzer
				goal.Text = goalText()
				local key = guessDraft[1] .. "|" .. guessDraft[2]
				if key ~= lastDraft then
					lastDraft = key
					Hud.sendGuess(false)
				end
			end
		end
	end)
	Hud.refresh()
end

function Hud.state(): any
	return state
end

function Hud.myKey(): number
	return myKey
end

return Hud
