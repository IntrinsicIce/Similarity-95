--!strict
-- The owner's admin panel (handoff 4.8, build prompt 18). The ADMIN button
-- (admins only) and the P key open it. Every command is checked on the server
-- (AdminService, GameAdmin). Pick a target (ME, ALL, OTHERS or a player: it
-- stays highlighted), type an amount or word if the command needs one (empty
-- = the command's own default) and press the command. Tabs come from the
-- server's list; REPORTS is the score-report queue (ReportService): FINE, BAN
-- CLUE, PULL WORD or SET SCORE (the score typed in the box).
-- Also here: the admin effects that run on a target's own screen (fly,
-- noclip, blind, spin, confetti) and the pacing overlay.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net") :: any)
local Kit = require(script.Parent:WaitForChild("Kit") :: any)

local AdminPanel = {}

local U = Kit.Colors
local player = Players.LocalPlayer

AdminPanel.isAdmin = false
AdminPanel.commands = {} :: { any }
AdminPanel.reports = {} :: { any }
AdminPanel.tab = "Give"
AdminPanel.target = "me"
AdminPanel.lastError = nil :: string?
AdminPanel.TabOrder = { "Give", "Powers", "Trolls", "Game", "Words", "Reports", "Owner" }
AdminPanel.Key = Enum.KeyCode.P
AdminPanel.onConfetti = nil :: (() -> ())?

local W, H = 860, 560
local ui: { [string]: any } = {}

function AdminPanel.isOpen(): boolean
	return ui.back ~= nil and ui.back.Visible
end

local function status(text: string, ok: boolean?)
	if ui.status then
		ui.status.Text = string.upper(text)
		ui.status.TextColor3 = if ok == false then U.pink else U.gold
	end
end

-- The words a command gets: the target first if it takes a player, then
-- whatever is in the box.
function AdminPanel.argsFor(cmd: any, box: string): { string }
	local args = {}
	if string.find(cmd.usage or "", "<player>", 1, true) then
		table.insert(args, AdminPanel.target)
	end
	for word in string.gmatch(box or "", "%S+") do
		table.insert(args, word)
	end
	if cmd.name == "admin" or cmd.name == "unadmin" then
		args = { AdminPanel.target, box or "" }
	end
	return args
end

function AdminPanel.run(cmd: any)
	local args = AdminPanel.argsFor(cmd, if ui.box then ui.box.Text else "")
	local r = Net.invoke("admin.run", { command = cmd.name, args = args })
	if type(r) == "table" then
		status(tostring(r.msg or r.err or ""), r.ok == true)
	else
		status("No answer from the server", false)
	end
	return r
end

local function pill(parent: Instance, name: string, text: string, w: number, on: boolean, fn: () -> ())
	local b = Kit.button({
		Name = name,
		Text = text,
		Color = if on then U.button else U.panelHi,
		Shadow = if on then U.buttonShadow else U.ink,
		Size = UDim2.new(0, w, 0, 34),
		ZIndex = 5,
		Parent = parent,
	}, fn)
	return b
end

local function refreshTargets()
	local row = ui.targets
	if not row then
		return
	end
	Kit.clear(row, true)
	local list = { "me", "all", "others" }
	for _, p in Players:GetPlayers() do
		if p ~= player then
			table.insert(list, p.Name)
		end
	end
	for i, name in list do
		local b = pill(
			row,
			"Target_" .. name,
			string.upper(name),
			if i <= 3 then 96 else 140,
			string.lower(AdminPanel.target) == string.lower(name),
			function()
				AdminPanel.target = name
				refreshTargets()
			end
		)
		b.LayoutOrder = i
	end
end

local function refreshReports()
	local list = ui.reportList
	Kit.clear(list, true)
	for i, r in AdminPanel.reports do
		local row = Kit.new("Frame", {
			Name = "Report" .. i,
			Size = UDim2.new(1, -8, 0, 60),
			BackgroundColor3 = U.card,
			BorderSizePixel = 0,
			LayoutOrder = i,
			ZIndex = 4,
			Parent = list,
		})
		Kit.corner(12).Parent = row
		Kit.label({
			Text = string.format("%s + %s", r.secret, r.clue),
			Size = UDim2.new(0, 330, 0, 26),
			Position = UDim2.new(0, 12, 0, 6),
			TextXAlignment = Enum.TextXAlignment.Left,
			MaxText = 22,
			ZIndex = 5,
			Parent = row,
		})
		Kit.label({
			Text = string.format(
				"SHOWED %.1f%% · NOW %s · %dx",
				r.score or 0,
				if r.now then string.format("%.1f%%", r.now) else "?",
				r.count or 1
			),
			Size = UDim2.new(0, 330, 0, 20),
			Position = UDim2.new(0, 12, 0, 34),
			TextXAlignment = Enum.TextXAlignment.Left,
			FontFace = Kit.BodyHeavy,
			TextColor3 = U.muted,
			Stroke = false,
			MaxText = 15,
			ZIndex = 5,
			Parent = row,
		})
		local x = 350
		for _, a in
			{
				{ "fine", "FINE", 70 },
				{ "ban", "BAN CLUE", 104 },
				{ "pull", "PULL WORD", 110 },
				{ "score", "SET SCORE", 110 },
			}
		do
			local b = Kit.button({
				Name = "Review_" .. a[1],
				Text = a[2],
				Color = if a[1] == "fine" then U.green elseif a[1] == "score" then U.blue else U.pink,
				Size = UDim2.new(0, a[3], 0, 36),
				Position = UDim2.new(0, x, 0.5, 0),
				AnchorPoint = Vector2.new(0, 0.5),
				ZIndex = 6,
				Parent = row,
			}, function()
				AdminPanel.review(r.id, a[1])
			end)
			local _ = b
			x += a[3] + 6
		end
	end
	if #AdminPanel.reports == 0 then
		Kit.label({
			Name = "Empty",
			Text = "NO REPORTS WAITING",
			Size = UDim2.new(1, -8, 0, 40),
			TextColor3 = U.muted,
			ZIndex = 5,
			Parent = list,
		})
	end
end

function AdminPanel.loadReports()
	local r = Net.invoke("report.list", {})
	if type(r) == "table" and r.ok then
		AdminPanel.reports = r.reports or {}
		status(string.format("%d reports waiting", #AdminPanel.reports), true)
	else
		AdminPanel.reports = {}
		status(type(r) == "table" and tostring(r.err or "No reports") or "No answer from the server", false)
	end
	refreshReports()
end

function AdminPanel.review(id: string, action: string)
	local score = if ui.box then tonumber(ui.box.Text) else nil
	if action == "score" and not score then
		status("Type the score in the box first (0 to 99.9)", false)
		return
	end
	local r = Net.invoke("report.review", { id = id, action = action, score = score })
	if type(r) == "table" then
		status(tostring(r.msg or r.err or ""), r.ok == true)
	end
	AdminPanel.loadReports()
end

local function refreshCommands()
	if not ui.list then
		return
	end
	Kit.clear(ui.list, true)
	local reports = AdminPanel.tab == "Reports"
	ui.list.Visible = not reports
	ui.targets.Visible = not reports
	ui.reportList.Visible = reports
	local n = 0
	for _, cmd in AdminPanel.commands do
		if cmd.category == AdminPanel.tab then
			n += 1
			local b = Kit.button({
				Name = "Cmd_" .. cmd.name,
				Text = string.upper(cmd.name),
				Color = U.blue,
				Shadow = U.blueShadow,
				Size = UDim2.new(0, 150, 0, 40),
				LayoutOrder = n,
				ZIndex = 5,
				Parent = ui.list,
			}, function()
				AdminPanel.run(cmd)
			end)
			b.MouseEnter:Connect(function()
				status(cmd.usage .. ": " .. cmd.description, true)
			end)
		end
	end
	for name, t in ui.tabs do
		local has = name == "Reports"
		for _, cmd in AdminPanel.commands do
			if cmd.category == name then
				has = true
			end
		end
		t.Visible = has
		Kit.setEnabled(t, true, if name == AdminPanel.tab then U.button else U.panelHi)
	end
	if reports then
		AdminPanel.loadReports()
	end
end

function AdminPanel.setTab(name: string)
	AdminPanel.tab = name
	refreshCommands()
end

function AdminPanel.load()
	local r = Net.invoke("admin.commands", {})
	if type(r) == "table" and r.ok then
		AdminPanel.commands = r.commands or {}
	end
	refreshCommands()
end

local function build()
	local g = Instance.new("ScreenGui")
	g.Name = "Hit95Admin"
	g.ResetOnSpawn = false
	g.DisplayOrder = 9
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	g.Parent = player:WaitForChild("PlayerGui")
	ui.gui = g
	local back = Kit.new("TextButton", {
		Name = "Admin",
		Text = "",
		AutoButtonColor = false,
		Size = UDim2.new(1, 0, 1, 0),
		BackgroundColor3 = Color3.fromRGB(16, 6, 40),
		BackgroundTransparency = 0.4,
		BorderSizePixel = 0,
		Visible = false,
		Parent = g,
	})
	back.Activated:Connect(function()
		AdminPanel.setOpen(false)
	end)
	ui.back = back
	local p = Kit.panel({
		Name = "AdminPanel",
		Size = UDim2.new(0, W, 0, H),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		AnchorPoint = Vector2.new(0.5, 0.5),
		Active = true,
		ZIndex = 2,
		Parent = back,
	})
	ui.panel = p
	Kit.new("UIScale", { Name = "Fit" }).Parent = p
	Kit.label({
		Name = "Title",
		Text = "ADMIN",
		Size = UDim2.new(0, 300, 0, 40),
		Position = UDim2.new(0, 20, 0, 12),
		TextXAlignment = Enum.TextXAlignment.Left,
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
		AdminPanel.setOpen(false)
	end)
	local tabs = Kit.new("Frame", {
		Name = "Tabs",
		Size = UDim2.new(1, -40, 0, 36),
		Position = UDim2.new(0, 20, 0, 62),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Parent = p,
	})
	Kit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}).Parent =
		tabs
	ui.tabs = {}
	for i, name in AdminPanel.TabOrder do
		local t = Kit.button({
			Name = "Tab_" .. name,
			Text = string.upper(name),
			Color = U.panelHi,
			Size = UDim2.new(0, 108, 0, 36),
			LayoutOrder = i,
			ZIndex = 4,
			Parent = tabs,
		}, function()
			AdminPanel.setTab(name)
		end)
		ui.tabs[name] = t
	end
	ui.targets = Kit.new("Frame", {
		Name = "Targets",
		Size = UDim2.new(1, -40, 0, 76),
		Position = UDim2.new(0, 20, 0, 108),
		BackgroundTransparency = 1,
		ZIndex = 3,
		Parent = p,
	})
	Kit.new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
		Wraps = true,
		SortOrder = Enum.SortOrder.LayoutOrder,
	}).Parent =
		ui.targets
	local box = Kit.new("TextBox", {
		Name = "Box",
		Text = "",
		PlaceholderText = "AMOUNT, WORD OR SCORE (EMPTY = THE DEFAULT)",
		ClearTextOnFocus = false,
		FontFace = Kit.Body,
		TextSize = 18,
		TextColor3 = U.ink,
		PlaceholderColor3 = Color3.fromRGB(150, 150, 175),
		BackgroundColor3 = Color3.new(1, 1, 1),
		Size = UDim2.new(1, -40, 0, 40),
		Position = UDim2.new(0, 20, 0, 190),
		ZIndex = 4,
		Parent = p,
	})
	Kit.corner(12).Parent = box
	Kit.stroke(U.ink, 3, true).Parent = box
	ui.box = box
	ui.list = Kit.new("ScrollingFrame", {
		Name = "Commands",
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, -40, 0, 236),
		Position = UDim2.new(0, 20, 0, 242),
		ZIndex = 3,
		Parent = p,
	})
	Kit.new("UIGridLayout", {
		CellSize = UDim2.new(0, 150, 0, 40),
		CellPadding = UDim2.new(0, 8, 0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}).Parent =
		ui.list
	ui.reportList = Kit.new("ScrollingFrame", {
		Name = "Reports",
		BackgroundTransparency = 1,
		ScrollBarThickness = 6,
		CanvasSize = UDim2.new(0, 0, 0, 0),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Size = UDim2.new(1, -40, 0, 316),
		Position = UDim2.new(0, 20, 0, 108),
		Visible = false,
		ZIndex = 3,
		Parent = p,
	})
	Kit.new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }).Parent = ui.reportList
	ui.status = Kit.label({
		Name = "Status",
		Text = "",
		Size = UDim2.new(1, -40, 0, 40),
		Position = UDim2.new(0, 20, 1, -16),
		AnchorPoint = Vector2.new(0, 1),
		FontFace = Kit.BodyHeavy,
		TextColor3 = U.gold,
		TextXAlignment = Enum.TextXAlignment.Left,
		Stroke = 1.5,
		MaxText = 17,
		ZIndex = 4,
		Parent = p,
	})
	-- the admin's pacing overlay (phase, time, stage; never words)
	ui.overlay = Kit.label({
		Name = "Overlay",
		Text = "",
		Size = UDim2.new(0, 520, 0, 22),
		Position = UDim2.new(0.5, 0, 0, 96),
		AnchorPoint = Vector2.new(0.5, 0),
		BackgroundTransparency = 0.3,
		BackgroundColor3 = U.ink,
		FontFace = Kit.BodyHeavy,
		Stroke = false,
		MaxText = 14,
		Visible = false,
		Parent = g,
	})
	ui.blind = Kit.new("Frame", {
		Name = "Blind",
		BackgroundColor3 = Color3.new(0, 0, 0),
		Size = UDim2.new(1, 0, 1, 0),
		Visible = false,
		ZIndex = 20,
		Parent = g,
	})
	local cam = workspace.CurrentCamera
	if cam then
		cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
			AdminPanel.layout(cam.ViewportSize.X, cam.ViewportSize.Y)
		end)
	end
end

function AdminPanel.setOpen(on: boolean)
	if not ui.back then
		build()
	end
	local open = on and AdminPanel.isAdmin
	ui.back.Visible = open
	if open then
		local cam = workspace.CurrentCamera
		if cam then
			AdminPanel.layout(cam.ViewportSize.X, cam.ViewportSize.Y)
		end
		refreshTargets()
		AdminPanel.load()
	end
end

function AdminPanel.toggle()
	AdminPanel.setOpen(not AdminPanel.isOpen())
end

function AdminPanel.layout(w: number, h: number)
	if w < 320 or h < 240 or not ui.panel then
		return
	end
	local s = math.clamp(math.min(math.min(w / 1280, h / 720) * 1.1, (w - 20) / W, (h - 20) / H), 0.45, 1.25)
	local fit = ui.panel:FindFirstChild("Fit") :: UIScale
	fit.Scale = s
end

---------------------------------------------------------------- effects
AdminPanel.flying = false
AdminPanel.noclip = false
local blindUntil, spinUntil = 0, 0
local flyMover: any = nil

local function rootPart(): BasePart?
	local char = player.Character
	return char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function AdminPanel.effect(d: any)
	if type(d) ~= "table" then
		return
	end
	if not ui.gui then
		build()
	end
	local a = d.action
	if a == "blind" then
		blindUntil = os.clock() + math.clamp(tonumber(d.seconds) or 4, 1, 20)
	elseif a == "spin" then
		spinUntil = os.clock() + 3
	elseif a == "fly" then
		AdminPanel.flying = not AdminPanel.flying
	elseif a == "noclip" then
		AdminPanel.noclip = not AdminPanel.noclip
	elseif a == "confetti" and AdminPanel.onConfetti then
		AdminPanel.onConfetti()
	end
end

function AdminPanel.overlay(d: any)
	if not ui.gui then
		build()
	end
	if type(d) == "table" and d.on then
		ui.overlay.Text = tostring(d.text or "")
		ui.overlay.Visible = true
	else
		ui.overlay.Visible = false
	end
end

function AdminPanel.step(_dt: number)
	local ok, err = pcall(function()
		local t = os.clock()
		if ui.blind then
			ui.blind.Visible = t < blindUntil
		end
		local root = rootPart()
		if root and t < spinUntil then
			root.CFrame = root.CFrame * CFrame.Angles(0, math.rad(25), 0)
		end
		if root and AdminPanel.noclip then
			for _, part in (root.Parent :: Instance):GetDescendants() do
				if part:IsA("BasePart") then
					part.CanCollide = false
				end
			end
		end
		if root and AdminPanel.flying then
			if not flyMover or flyMover.Parent ~= root then
				flyMover = Instance.new("BodyVelocity")
				flyMover.MaxForce = Vector3.new(1e5, 1e5, 1e5)
				flyMover.Parent = root
			end
			local move = Vector3.zero
			local hum = (root.Parent :: Instance):FindFirstChildOfClass("Humanoid")
			if hum then
				move = hum.MoveDirection * 60
			end
			if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
				move += Vector3.new(0, 40, 0)
			elseif UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
				move -= Vector3.new(0, 40, 0)
			end
			flyMover.Velocity = move
		elseif flyMover then
			flyMover:Destroy()
			flyMover = nil
		end
	end)
	if not ok then
		AdminPanel.lastError = tostring(err)
	end
end

function AdminPanel.setAdmin(on: boolean)
	AdminPanel.isAdmin = on
	if not on and AdminPanel.isOpen() then
		AdminPanel.setOpen(false)
	end
end

function AdminPanel.init()
	Net.on("admin.fx", AdminPanel.effect)
	Net.on("admin.overlay", AdminPanel.overlay)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or UserInputService:GetFocusedTextBox() then
			return
		end
		if input.KeyCode == AdminPanel.Key and AdminPanel.isAdmin then
			AdminPanel.toggle()
		end
	end)
	Players.PlayerAdded:Connect(refreshTargets)
	Players.PlayerRemoving:Connect(function()
		task.defer(refreshTargets)
	end)
	RunService.RenderStepped:Connect(AdminPanel.step)
end

return AdminPanel
