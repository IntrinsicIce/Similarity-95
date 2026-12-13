--!strict
-- The Word Book and titles (build prompt 15). WORD BOOK: a tile per category
-- with its stamps out of its size; tap one to see the words you've stamped,
-- the bonus and the title for finishing it. TITLES: every title, how to earn
-- it, your progress and WEAR. The client knows only its own stamps and each
-- page's size (the envelope list stays on the server).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Titles = require(Shared:WaitForChild("Titles") :: any)
local Net = require(Shared:WaitForChild("Net") :: any)
local Kit = require(script.Parent:WaitForChild("Kit") :: any)

local BookBoard = {}

local U = Kit.Colors
local player = Players.LocalPlayer
local root: Frame? = nil
local panel: Frame? = nil
local data: any = nil
local tab = "book"
local selected = Titles.Categories[1].id
local message = ""
local messageColor = U.gold

local W, H = 780, 520

function BookBoard.isOpen(): boolean
	return root ~= nil and (root :: Frame).Visible
end

local function build()
	local g = Instance.new("ScreenGui")
	g.Name = "Hit95Book"
	g.ResetOnSpawn = false
	g.DisplayOrder = 6
	g.IgnoreGuiInset = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = player:WaitForChild("PlayerGui")
	root = Kit.new("TextButton", {
		Name = "Book",
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(16, 6, 40),
		BackgroundTransparency = 0.35,
		BorderSizePixel = 0,
		Visible = false,
		Parent = g,
	})
	panel = Kit.panel({
		Name = "Board",
		Size = UDim2.new(0, W, 0, H),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		ZIndex = 2,
		Active = true, -- (clicks on the board stay on the board)
		Parent = root,
	})
	Kit.new("UIScale", { Name = "Fit" }).Parent = panel; -- a click on the dark backdrop closes the board
	(root :: TextButton).Activated:Connect(function()
		BookBoard.close()
	end)
	-- re-fit whenever the window changes size
	local cam = workspace.CurrentCamera
	if cam then
		cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			BookBoard.layout(cam.ViewportSize.X, cam.ViewportSize.Y)
		end)
	end
end

-- Stamps on one page, its size, and the stamped words (sorted).
function BookBoard.page(category: string): (number, number, { string })
	local words = {}
	for word, cat in (data and data.wordBook) or {} do
		if cat == category then
			table.insert(words, string.upper(word))
		end
	end
	table.sort(words)
	local total = (data and data.bookTotals and data.bookTotals[category]) or 0
	return #words, total, words
end

-- Progress toward a title (have, goal).
function BookBoard.progress(t: any): (number, number)
	if t.category then
		local have, total = BookBoard.page(t.category)
		return have, total
	end
	local stats = (data and data.stats) or {}
	return math.min(stats[t.stat] or 0, t.goal), t.goal
end

local function bar(parent: Instance, x: number, y: number, w: number, frac: number, done: boolean, z: number)
	local back = Kit.new("Frame", {
		Name = "Bar",
		Size = UDim2.new(0, w, 0, 10),
		Position = UDim2.new(0, x, 0, y),
		BackgroundColor3 = U.ink,
		BorderSizePixel = 0,
		ZIndex = z,
		Parent = parent,
	})
	Kit.corner(5).Parent = back
	local fill = Kit.new("Frame", {
		Name = "Fill",
		Size = UDim2.new(math.clamp(frac, 0, 1), 0, 1, 0),
		BackgroundColor3 = if done then U.green else U.gold,
		BorderSizePixel = 0,
		ZIndex = z + 1,
		Parent = back,
	})
	Kit.corner(5).Parent = fill
end

local function small(parent: Instance, props: any)
	props.FontFace = props.FontFace or Kit.BodyHeavy
	props.Stroke = props.Stroke or 2
	props.Parent = parent
	return Kit.label(props)
end

local function bookPage(p: Frame)
	-- the tiles: three columns
	local tileW, tileH, gap = 150, 48, 8
	for i, c in Titles.Categories do
		local col, row = (i - 1) % 3, (i - 1) // 3
		local have, total = BookBoard.page(c.id)
		local done = total > 0 and have >= total
		local sel = c.id == selected
		local tile = Kit.new("TextButton", {
			Name = "Page_" .. c.id,
			Text = "",
			AutoButtonColor = false,
			Size = UDim2.new(0, tileW, 0, tileH),
			Position = UDim2.new(0, 16 + col * (tileW + gap), 0, 112 + row * (tileH + gap)),
			BackgroundColor3 = if sel
				then Color3.fromRGB(92, 42, 188)
				elseif done then Color3.fromRGB(34, 124, 84)
				else Color3.fromRGB(34, 14, 82),
			BorderSizePixel = 0,
			ZIndex = 3,
			Parent = p,
		})
		Kit.corner(12).Parent = tile
		Kit.new("UIGradient", {
			Rotation = 90,
			Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(178, 162, 224)),
		}).Parent =
			tile
		Kit.stroke(
			if sel then U.gold elseif done then U.green else Color3.fromRGB(110, 78, 200),
			if sel then 3 elseif done then 2.5 else 1.5,
			true
		).Parent =
			tile
		small(tile, {
			Text = c.name,
			Size = UDim2.new(1, -12, 0, 20),
			Position = UDim2.new(0, 8, 0, 5),
			TextXAlignment = Enum.TextXAlignment.Left,
			FontFace = Kit.Display,
			TextColor3 = if sel then U.gold else U.text,
			MaxText = 17,
			ZIndex = 4,
		})
		small(tile, {
			Text = string.format("%d/%d", have, total),
			Size = UDim2.new(0, 70, 0, 16),
			Position = UDim2.new(1, -8, 0, 7),
			AnchorPoint = Vector2.new(1, 0),
			TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = if done then U.green else U.gold,
			MaxText = 14,
			ZIndex = 4,
		})
		bar(tile, 8, 30, tileW - 16, if total > 0 then have / total else 0, done, 4)
		tile.Activated:Connect(function()
			selected = c.id
			Kit.sound("click")
			BookBoard.refresh()
		end)
	end
	-- the selected page
	local c = Titles.CategoryById[selected]
	local have, total, words = BookBoard.page(selected)
	local pageDone = total > 0 and have >= total
	local side = Kit.glassCard({
		Name = "PageDetail",
		Size = UDim2.new(0, 262, 0, 384),
		Position = UDim2.new(1, -16, 0, 112),
		AnchorPoint = Vector2.new(1, 0),
		BackgroundColor3 = Color3.fromRGB(30, 12, 74),
		BackgroundTransparency = 0.02,
		ZIndex = 3,
		Parent = p,
	}, if pageDone then U.green else U.gold, 2.5)
	Kit.label({
		Text = c.name,
		Size = UDim2.new(1, -20, 0, 30),
		Position = UDim2.new(0, 10, 0, 10),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = U.gold,
		ZIndex = 4,
		Parent = side,
	})
	small(side, {
		Text = string.format("%d OF %d STAMPED", have, total),
		Size = UDim2.new(1, -20, 0, 18),
		Position = UDim2.new(0, 10, 0, 42),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = if pageDone then U.green else Color3.fromRGB(220, 210, 255),
		MaxText = 15,
		ZIndex = 4,
	})
	local rewBox = Kit.new("Frame", {
		Size = UDim2.new(1, -20, 0, 38),
		Position = UDim2.new(0, 10, 0, 64),
		BackgroundColor3 = Color3.fromRGB(48, 18, 108),
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = side,
	})
	Kit.corner(8).Parent = rewBox
	Kit.stroke(U.pink, 1.5, true).Parent = rewBox
	small(rewBox, {
		Name = "Reward",
		Text = string.format("FINISH IT: +%d COINS AND THE TITLE %s", Titles.categoryBonus(total), c.title),
		Size = UDim2.new(1, -12, 1, -4),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextWrapped = true,
		TextColor3 = U.pink,
		MaxText = 13,
		ZIndex = 5,
	})
	-- the stamped words, wrapped; the height is worked out here (about 8 px a
	-- letter at size 15) so the list scrolls without AutomaticSize
	local text = if #words > 0
		then table.concat(words, " · ")
		else "Guess a word from this page in a game to stamp it here."
	local lines = math.max(1, math.ceil(#text * 8.2 / 232) + 1)
	local textH = lines * 19
	local listTray = Kit.new("Frame", {
		Size = UDim2.new(1, -20, 1, -118),
		Position = UDim2.new(0, 10, 0, 108),
		BackgroundColor3 = Color3.fromRGB(18, 7, 46),
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		ZIndex = 4,
		Parent = side,
	})
	Kit.corner(10).Parent = listTray
	local list = Kit.new("ScrollingFrame", {
		Name = "Words",
		Size = UDim2.new(1, -12, 1, -12),
		Position = UDim2.new(0, 6, 0, 6),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 6,
		ClipsDescendants = true,
		CanvasSize = UDim2.new(0, 0, 0, textH),
		ZIndex = 5,
		Parent = listTray,
	})
	Kit.new("TextLabel", {
		Name = "WordList",
		Size = UDim2.new(1, -8, 0, textH),
		BackgroundTransparency = 1,
		FontFace = Kit.BodyHeavy,
		TextSize = 15,
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
		TextColor3 = if #words > 0 then U.text else U.muted,
		Text = text,
		ZIndex = 6,
		Parent = list,
	})
end

local function titlesPage(p: Frame)
	local colW, rowH = 352, 54
	-- owned titles first, then the closest to earning
	local list = table.clone(Titles.All)
	local function key(t: any): number
		if data and data.titles and data.titles[t.id] then
			return 2
		end
		local have, goal = BookBoard.progress(t)
		return if goal > 0 then have / goal else 0
	end
	table.sort(list, function(a, b)
		local ka, kb = key(a), key(b)
		if ka ~= kb then
			return ka > kb
		end
		return a.id < b.id
	end)
	local scroll = Kit.new("ScrollingFrame", {
		Name = "TitleList",
		Size = UDim2.new(1, -24, 0, 344),
		Position = UDim2.new(0, 12, 0, 112),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 8,
		ClipsDescendants = true,
		CanvasSize = UDim2.new(0, 0, 0, math.ceil(#list / 2) * rowH + 4),
		ZIndex = 3,
		Parent = p,
	})
	for i, t in list do
		local col, row = (i - 1) % 2, (i - 1) // 2
		local have, goal = BookBoard.progress(t)
		local owned = data and data.titles and data.titles[t.id] == true
		local worn = data and data.title == t.id
		local card = Kit.glassCard(
			{
				Name = "Title_" .. t.id,
				Size = UDim2.new(0, colW, 0, rowH - 6),
				Position = UDim2.new(0, 4 + col * (colW + 16), 0, row * rowH),
				BackgroundColor3 = if worn
					then Color3.fromRGB(82, 36, 174)
					elseif owned then Color3.fromRGB(42, 18, 98)
					else Color3.fromRGB(26, 11, 64),
				BackgroundTransparency = 0.04,
				ZIndex = 3,
				Parent = scroll,
			},
			if worn then U.gold elseif owned then Color3.fromRGB(162, 124, 255) else Color3.fromRGB(88, 66, 152),
			if worn then 3 else 1.8
		)
		Kit.label({
			Text = t.name,
			Size = UDim2.new(0, 222, 0, 20),
			Position = UDim2.new(0, 10, 0, 4),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = if owned then U.gold else U.muted,
			MaxText = 17,
			ZIndex = 4,
			Parent = card,
		})
		small(card, {
			Text = if owned then string.upper(t.how) else string.format("%s (%d/%d)", string.upper(t.how), have, goal),
			Size = UDim2.new(0, 222, 0, 15),
			Position = UDim2.new(0, 10, 0, 26),
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = if owned then Color3.fromRGB(220, 212, 255) else U.muted,
			Stroke = 1,
			MaxText = 12,
			ZIndex = 4,
		})
		local b
		b = Kit.button({
			Name = "Wear",
			Text = if worn then "TAKE OFF" elseif owned then "WEAR" else "LOCKED",
			Color = if worn then U.disabled elseif owned then U.green else U.disabled,
			Shadow = if owned and not worn then Color3.fromRGB(30, 160, 70) else nil,
			Size = UDim2.new(0, 112, 0, 34),
			Position = UDim2.new(1, -8, 0.5, -1),
			AnchorPoint = Vector2.new(1, 0.5),
			ZIndex = 5,
			Parent = card,
		}, function()
			local r = Net.invoke("title.equip", { id = if worn then "" else t.id })
			if r and r.ok then
				data.title = if worn then "" else t.id
				message = if worn then "TITLE TAKEN OFF" else "YOU'RE WEARING " .. t.name
				messageColor = U.green
			else
				message = r and r.err or "That didn't work. Try again."
				messageColor = U.pink
			end
			BookBoard.refresh()
		end)
		if not owned then
			Kit.setEnabled(b, false)
		end
	end
end

function BookBoard.refresh()
	if not panel or not data then
		return
	end
	local p = panel :: Frame
	for _, c in p:GetChildren() do
		if not c:IsA("UICorner") and not c:IsA("UIStroke") and not c:IsA("UIScale") and not c:IsA("UIGradient") then
			c:Destroy()
		end
	end
	Kit.label({
		Name = "Heading",
		Text = if tab == "book" then "WORD BOOK" else "TITLES",
		Size = UDim2.new(0, 300, 0, 40),
		Position = UDim2.new(0, 20, 0, 10),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = U.gold,
		ZIndex = 3,
		Parent = p,
	})
	for i, t in { { "book", "WORD BOOK" }, { "titles", "TITLES" } } do
		Kit.button({
			Name = "Tab_" .. t[1],
			Text = t[2],
			Color = if tab == t[1] then U.button else U.disabled,
			Size = UDim2.new(0, 186, 0, 40),
			Position = UDim2.new(1, -16 - (2 - i) * 196, 0, 12),
			AnchorPoint = Vector2.new(1, 0),
			ZIndex = 4,
			Parent = p,
		}, function()
			tab = t[1]
			message = ""
			BookBoard.refresh()
		end)
	end
	local worn = data.title and Titles.ById[data.title]
	small(p, {
		Name = "Sub",
		Text = if tab == "book"
			then "EVERY ENVELOPE WORD YOU GUESS RIGHT GETS A STAMP (+" .. Titles.StampCoins .. " COINS THE FIRST TIME)"
			else "WEARING: " .. (if worn then worn.name else "NOTHING") .. ". IT SHOWS ON YOUR NAMEPLATE AND LECTERN",
		Size = UDim2.new(1, -40, 0, 20),
		Position = UDim2.new(0, 20, 0, 62),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = U.muted,
		MaxText = 15,
		ZIndex = 3,
	})
	if tab == "book" then
		bookPage(p)
	else
		titlesPage(p)
	end
	small(p, {
		Name = "Message",
		Text = message,
		Size = UDim2.new(0, 420, 0, 20),
		Position = UDim2.new(0, 20, 0, 86),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = messageColor,
		MaxText = 15,
		ZIndex = 3,
	})
	Kit.button({
		Name = "CloseBook",
		Text = "CLOSE",
		Color = U.disabled,
		Size = UDim2.new(0, 130, 0, 40),
		Position = UDim2.new(0, 16, 1, -12),
		AnchorPoint = Vector2.new(0, 1),
		ZIndex = 5,
		Parent = p,
	}, function()
		BookBoard.close()
	end)
end

function BookBoard.setData(view: any)
	if type(view) ~= "table" then
		return
	end
	data = view
	if BookBoard.isOpen() then
		BookBoard.refresh()
	end
end

function BookBoard.open(which: string?)
	if not root then
		build()
	end
	tab = which or tab
	message = ""
	(root :: Frame).Visible = true
	local cam = workspace.CurrentCamera
	if cam then
		BookBoard.layout(cam.ViewportSize.X, cam.ViewportSize.Y)
	end
	Kit.sound("pop")
	BookBoard.refresh()
end

function BookBoard.close()
	if root then
		(root :: Frame).Visible = false
	end
end

function BookBoard.layout(w: number, h: number)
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

return BookBoard
