--!strict
-- Text drawn on world parts, on this screen only: the door signs in the
-- Atrium, kiosk labels, and in a chamber the ring display (setter and stage,
-- the clue history with scores, the timer, repeated round the wall), the
-- nameplates and the latest-clue billboard above the Core.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: any)
local Kit = require(script.Parent:WaitForChild("Kit") :: any)

local WorldArt = {}

local U = Kit.Colors
local signs: { [number]: { top: TextLabel, sub: TextLabel } } = {}
local display: { { kind: number, frame: Frame } } = {}
-- the lobby's leaderboards: id -> its rows (name label, value label)
local boards: { [string]: { { name: TextLabel, value: TextLabel } } } = {}
local boardIds: { [string]: string } = { WinsBoard = "wins", DailyBoard = "daily", LiveBoard = "live" }
-- what an empty board says
WorldArt.EmptyText = {
	wins = "NO WINS YET: BE THE FIRST!",
	daily = "NOBODY HAS FOUND IT YET!",
	live = "NO GAMES ON: STAND ON A PAD AND PRESS PLAY!",
}
WorldArt.BoardRows = 10
WorldArt.onKiosk = nil :: ((string) -> ())?
WorldArt.onShowcase = nil :: ((string) -> ())?
local plates: { [number]: { name: TextLabel, pts: TextLabel } } = {}
local billboard: BillboardGui? = nil
local bbWord: TextLabel? = nil
local bbScore: TextLabel? = nil
local seatNames: { [number]: string } = {}

local function surface(part: BasePart, face: Enum.NormalId, ppsd: number): SurfaceGui
	local g = Instance.new("SurfaceGui")
	g.Face = face
	g.Adornee = part
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = ppsd
	g.LightInfluence = 0
	g.Brightness = 1.2
	g.AlwaysOnTop = false
	g.Parent = part
	return g
end

-- The Atrium's Core sculpture: its rings turn slowly, each its own way.
local sculptureRings: { { part: BasePart, base: CFrame, centre: CFrame, speed: number } } = {}
local sculptureT = 0

function WorldArt.stepLobby(dt: number)
	sculptureT += dt
	for _, r in sculptureRings do
		r.part.CFrame = r.centre
			* CFrame.Angles(0, sculptureT * 0.15, 0)
			* r.base
			* CFrame.Angles(0, sculptureT * r.speed, 0)
	end
end

function WorldArt.lobby(root: Instance)
	sculptureRings = {}
	local sculpture = root:FindFirstChild("CoreSculpture")
	local gem = sculpture and sculpture:FindFirstChild("Gem") :: BasePart?
	if sculpture and gem then
		local centre = CFrame.new(gem.Position)
		for _, d in sculpture:GetChildren() do
			local i = d:GetAttribute("SculptureRing")
			if d:IsA("BasePart") and i then
				table.insert(sculptureRings, {
					part = d,
					base = centre:ToObjectSpace(d.CFrame),
					centre = centre,
					speed = ({ 0.4, -0.55, 0.3 })[i] or 0.3,
				})
			end
		end
	end
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Pad") and string.find(d.Name, "^Sign") then
			local g = surface(d, Enum.NormalId.Front, 30)
			local top = Kit.label({
				Size = UDim2.new(1, -20, 0.55, 0),
				Position = UDim2.new(0.5, 0, 0, 8),
				AnchorPoint = Vector2.new(0.5, 0),
				Text = "OPEN TABLE",
				MaxText = 100,
				Parent = g,
			})
			local sub = Kit.label({
				Size = UDim2.new(1, -20, 0.35, 0),
				Position = UDim2.new(0.5, 0, 1, -8),
				AnchorPoint = Vector2.new(0.5, 1),
				Text = "STAND HERE",
				TextColor3 = U.gold,
				MaxText = 100,
				Parent = g,
			})
			signs[d:GetAttribute("Pad") :: number] = { top = top, sub = sub }
		elseif d:IsA("BasePart") and d:GetAttribute("Showcase") then
			-- a showcase stand (LobbyBuilder.auraStands): PREVIEW & ROLL opens
			-- the AURAS tab with your avatar wearing it
			local id = d:GetAttribute("Showcase") :: string
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "ShowcasePrompt"
			prompt.ActionText = "PREVIEW & ROLL"
			prompt.ObjectText = "TOP AURA"
			prompt.MaxActivationDistance = 12
			prompt.RequiresLineOfSight = false
			prompt.Parent = d
			prompt.Triggered:Connect(function()
				if WorldArt.onShowcase then
					WorldArt.onShowcase(id)
				end
			end)
		elseif d:IsA("BasePart") and d:GetAttribute("StandSign") then
			-- an aura stand's name, printed on its sign board's face (unlit)
			local g = Instance.new("SurfaceGui")
			g.Face = Enum.NormalId.Front
			g.LightInfluence = 0
			g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			g.PixelsPerStud = 40
			g.Parent = d
			Kit.label({
				Size = UDim2.new(1, -16, 1, -10),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Text = d:GetAttribute("StandSign") :: string,
				TextColor3 = U.gold,
				MaxText = 100,
				Parent = g,
			})
		elseif d:IsA("BasePart") and d:GetAttribute("Board") then
			-- a leaderboard: its title and ten rows (filled by "board" pushes)
			local g = Instance.new("SurfaceGui")
			g.Name = "BoardGui"
			g.Face = Enum.NormalId.Front
			g.LightInfluence = 0
			g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			g.PixelsPerStud = 40
			g.Parent = d
			Kit.label({
				Name = "Title",
				Size = UDim2.new(1, -20, 0, 50),
				Position = UDim2.new(0.5, 0, 0, 8),
				AnchorPoint = Vector2.new(0.5, 0),
				Text = d:GetAttribute("Title") :: string,
				TextColor3 = U.gold,
				MaxText = 100,
				Parent = g,
			})
			local rows = {}
			local id = boardIds[d:GetAttribute("Board") :: string] or (d:GetAttribute("Board") :: string)
			local count = (d:GetAttribute("Rows") :: number?) or WorldArt.BoardRows
			local top, rowH = 66, 26
			if count < WorldArt.BoardRows then
				-- a short, wide board (LIVE GAMES): fit the rows to its height
				top = 56
				rowH = math.floor((d.Size.Y * 40 - top - 4) / count)
			end
			for i = 1, count do
				local y = top + (i - 1) * rowH
				local name = Kit.label({
					Name = "Name" .. i,
					Size = UDim2.new(0.72, -16, 0, rowH - 4),
					Position = UDim2.new(0, 14, 0, y),
					TextXAlignment = Enum.TextXAlignment.Left,
					FontFace = Kit.BodyHeavy,
					Text = if i == 1 then WorldArt.EmptyText[id] or "" else "",
					Stroke = 2,
					MaxText = 40,
					Parent = g,
				})
				local value = Kit.label({
					Name = "Value" .. i,
					Size = UDim2.new(0.28, -14, 0, rowH - 4),
					Position = UDim2.new(1, -14, 0, y),
					AnchorPoint = Vector2.new(1, 0),
					TextXAlignment = Enum.TextXAlignment.Right,
					TextColor3 = U.gold,
					Text = "",
					MaxText = 40,
					Parent = g,
				})
				table.insert(rows, { name = name, value = value })
			end
			boards[id] = rows
		elseif d:IsA("BasePart") and d:GetAttribute("Kiosk") then
			local bb = Instance.new("BillboardGui")
			-- sized in studs (it shrinks with distance like the kiosk), and only
			-- from nearby: fixed-pixel labels from across the plaza piled up on
			-- each other ("DAILY WORD" over "CORE LAB" from the spawn)
			bb.Size = UDim2.new(11, 0, 2.4, 0)
			bb.StudsOffset = Vector3.new(0, (d:GetAttribute("SignHeight") or 11.5) :: number, 0)
			bb.MaxDistance = 60
			bb.Adornee = d
			bb.Parent = d
			Kit.label({ Size = UDim2.new(1, 0, 1, 0), Text = d:GetAttribute("Label") :: string, Parent = bb })
			-- walk up and press to open the kiosk's screen
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "KioskPrompt"
			prompt.ActionText = "OPEN"
			prompt.ObjectText = d:GetAttribute("Label") :: string
			prompt.MaxActivationDistance = 12
			prompt.RequiresLineOfSight = false
			prompt.Parent = d
			local kiosk = d:GetAttribute("Kiosk") :: string
			prompt.Triggered:Connect(function()
				if WorldArt.onKiosk then
					WorldArt.onKiosk(kiosk)
				end
			end)
		end
	end
end

-- A leaderboard's rows: { name, value } from the server (display names
-- only; no player text).
function WorldArt.updateBoard(id: string, list: { any })
	local rows = boards[id]
	if not rows then
		return
	end
	for i, row in rows do
		local entry = list[i]
		if entry then
			row.name.Text = if id == "live"
				then string.upper(tostring(entry.name))
				else string.format("%d. %s", i, string.upper(tostring(entry.name)))
			row.value.Text = tostring(entry.value)
		else
			row.name.Text = if i == 1 and #list == 0 then WorldArt.EmptyText[id] or "" else ""
			row.value.Text = ""
		end
	end
end

function WorldArt.board(id: string): { any }?
	return boards[id]
end

-- Door signs: the host's choice, the headcount and the estimate.
function WorldArt.updateSigns(tables: { [number]: any })
	for i, s in signs do
		local t = tables[i]
		if t then
			if t.live then
				s.top.Text = string.format("%s · %d PLAYERS", t.mode, t.count)
				s.sub.Text = "LIVE · WATCH FROM LIVE GAMES"
			elseif t.count == 0 then
				s.top.Text = "OPEN TABLE"
				s.sub.Text = "STAND HERE"
			else
				s.top.Text = string.format("%s · %d/%d · ~%d MIN", t.mode, t.count, t.max, t.minutes)
				s.sub.Text = if t.countdown
					then "STARTING " .. t.countdown
					else (if t.count < 2 then "NEED 1 MORE PLAYER" else "WAITING FOR PLAY")
			end
		end
	end
end

function WorldArt.chamber(info: any)
	display = {}
	plates = {}
	seatNames = {}
	for i, pod in info.podiums do
		seatNames[pod.key] = pod.name
		local plate = pod.plate :: BasePart
		if plate then
			local g = surface(plate, Enum.NormalId.Front, 60)
			local titled = type(pod.title) == "string" and pod.title ~= ""
			local name = Kit.label({
				Size = UDim2.new(1, -10, if titled then 0.42 else 0.6, 0),
				Position = UDim2.new(0.5, 0, 0, 2),
				AnchorPoint = Vector2.new(0.5, 0),
				Text = string.upper(pod.name),
				Parent = g,
			})
			if titled then
				-- the worn title (a preset, never player text)
				Kit.label({
					Name = "Title",
					Size = UDim2.new(1, -10, 0.2, 0),
					Position = UDim2.new(0.5, 0, 0.44, 0),
					AnchorPoint = Vector2.new(0.5, 0),
					Text = pod.title,
					TextColor3 = U.pink,
					Stroke = 2,
					Parent = g,
				})
			end
			local pts = Kit.label({
				Size = UDim2.new(1, -10, if titled then 0.3 else 0.36, 0),
				Position = UDim2.new(0.5, 0, 1, -2),
				AnchorPoint = Vector2.new(0.5, 1),
				Text = "0 PTS",
				TextColor3 = U.gold,
				Parent = g,
			})
			plates[pod.key] = { name = name, pts = pts }
		end
		local _ = i
	end
	for i, seg in info.display do
		local part = seg :: BasePart
		if part then
			local g = surface(part, Enum.NormalId.Front, 25)
			local frame = Kit.new("Frame", {
				Size = UDim2.new(1, 0, 1, 0),
				BackgroundColor3 = Color3.fromRGB(29, 11, 70),
				BorderSizePixel = 0,
				Parent = g,
			})
			table.insert(display, { kind = (i - 1) % 4, frame = frame })
		end
	end
	-- The latest clue just above the Core, facing every camera.
	local corePart = nil
	for _, d in workspace:GetDescendants() do
		if d:IsA("BasePart") and d.Name == "Core" and (d.Position - info.core).Magnitude < 1 then
			corePart = d
			break
		end
	end
	if corePart then
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.new(0, 420, 0, 190)
		bb.StudsOffset = Vector3.new(0, 9.5, 0)
		bb.LightInfluence = 0
		bb.Adornee = corePart
		bb.Parent = corePart
		-- the word as big as the score (the owner: "SAD is too small")
		bbWord = Kit.label({
			Name = "Word",
			Size = UDim2.new(1, 0, 0.47, 0),
			Text = "",
			MaxText = 100,
			Stroke = 5,
			Parent = bb,
		})
		bbScore = Kit.label({
			Name = "Score",
			Size = UDim2.new(1, 0, 0.53, 0),
			Position = UDim2.new(0, 0, 0.47, 0),
			Text = "",
			MaxText = 100,
			Stroke = 5,
			Parent = bb,
		})
		billboard = bb
	end
end

local function bandColor(score: number): Color3
	for _, b in Config.Bands do
		if score >= b.min then
			return Kit.bandColor(b.key)
		end
	end
	return Kit.bandColor("cold")
end

-- The Core's billboard is empty outside a turn's clues and guesses (it kept
-- the last clue over the results in the owner's screenshot).
function WorldArt.clearScore()
	if bbWord and bbScore then
		bbWord.Text = ""
		bbScore.Text = ""
	end
end
WorldArt.ScorePhases = { clue = true, guess = true, reveal = true, practice = true }

function WorldArt.clue(word: string, score: number)
	if bbWord and bbScore then
		bbWord.Text = word
		bbScore.Text = string.format("%.1f%%", score)
		bbScore.TextColor3 = bandColor(score)
	end
end

-- The ring display (build prompt 10.1): four kinds of segment repeat every
-- 60 degrees: who is setting (with the stage and clues left), the clue
-- history with score bars (two segments), and the timer in a gold ring.
local timerLabels: { TextLabel } = {}
local timerArcs: { Frame } = {}
local lastTimerText = ""

local function row(parent: Instance, y: number, c: any)
	local band = bandColor(c.score)
	Kit.label({
		Size = UDim2.new(0.5, -8, 0, 40),
		Position = UDim2.new(0, 10, 0, y),
		Text = c.word,
		TextXAlignment = Enum.TextXAlignment.Left,
		MaxText = 34,
		Parent = parent,
	})
	Kit.label({
		Size = UDim2.new(0.4, 0, 0, 40),
		Position = UDim2.new(1, -10, 0, y),
		AnchorPoint = Vector2.new(1, 0),
		Text = string.format("%.1f%%", c.score),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextColor3 = band,
		MaxText = 34,
		Parent = parent,
	})
	local track = Kit.new("Frame", {
		Size = UDim2.new(1, -20, 0, 9),
		Position = UDim2.new(0, 10, 0, y + 44),
		BackgroundColor3 = Color3.fromRGB(70, 44, 140),
		BorderSizePixel = 0,
		Parent = parent,
	})
	Kit.corner(5).Parent = track
	local fill = Kit.new("Frame", {
		Size = UDim2.new(math.clamp(c.score / 100, 0, 1), 0, 1, 0),
		BackgroundColor3 = band,
		BorderSizePixel = 0,
		Parent = track,
	})
	Kit.corner(5).Parent = fill
end

function WorldArt.updateDisplay(state: any)
	for key, p in plates do
		for _, s in state.seats or {} do
			if s.key == key then
				p.pts.Text = s.points .. " PTS"
			end
		end
	end
	local turn = state.turn
	timerLabels = {}
	timerArcs = {}
	lastTimerText = ""
	for _, seg in display do
		Kit.clear(seg.frame)
		if seg.kind == 0 then
			local setter = turn and seatNames[turn.setter] or ""
			Kit.label({
				Size = UDim2.new(1, -16, 0, 56),
				Position = UDim2.new(0.5, 0, 0, 14),
				AnchorPoint = Vector2.new(0.5, 0),
				Text = if turn then string.upper(setter) .. " IS SETTING" else "HIT 95!",
				MaxText = 44,
				Parent = seg.frame,
			})
			Kit.label({
				Size = UDim2.new(1, -16, 0, 34),
				Position = UDim2.new(0.5, 0, 0, 82),
				AnchorPoint = Vector2.new(0.5, 0),
				Text = if turn
					then string.format("STAGE %d · ROUND %d", turn.stage, state.round)
					else string.upper(state.phase or ""),
				TextColor3 = U.gold,
				MaxText = 30,
				Parent = seg.frame,
			})
			if turn and turn.cluesLeft then
				Kit.label({
					Size = UDim2.new(1, -16, 0, 28),
					Position = UDim2.new(0.5, 0, 0, 124),
					AnchorPoint = Vector2.new(0.5, 0),
					Text = "CLUES LEFT " .. turn.cluesLeft,
					TextColor3 = U.muted,
					FontFace = Kit.BodyHeavy,
					Stroke = false,
					MaxText = 26,
					Parent = seg.frame,
				})
			end
		elseif seg.kind == 1 or seg.kind == 2 then
			local clues = turn and turn.clues or {}
			-- segment 1 shows the two before the newest pair, segment 2 the newest
			local start = #clues - (if seg.kind == 1 then 3 else 1)
			for k = 0, 1 do
				local c = clues[start + k]
				if c then
					row(seg.frame, 16 + k * 92, c)
				end
			end
		else
			local ring = Kit.new("Frame", {
				Size = UDim2.new(0, 150, 0, 150),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				AnchorPoint = Vector2.new(0.5, 0.5),
				BackgroundTransparency = 1,
				Parent = seg.frame,
			})
			Kit.corner(75).Parent = ring
			Kit.stroke(Color3.fromRGB(70, 44, 140), 10, true).Parent = ring
			local arc = Kit.new("Frame", {
				Size = UDim2.new(1, 0, 1, 0),
				BackgroundTransparency = 1,
				Parent = ring,
			})
			Kit.corner(75).Parent = arc
			local st = Kit.stroke(U.gold, 10, true)
			st.Parent = arc
			table.insert(timerArcs, arc)
			local label = Kit.label({
				Size = UDim2.new(0.8, 0, 0.5, 0),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Text = "",
				MaxText = 64,
				Parent = ring,
			})
			table.insert(timerLabels, label)
		end
	end
	WorldArt.updateTimer(state.timer, state.timerMax)
end

-- The timer on the ring display (called a few times a second).
function WorldArt.updateTimer(seconds: number?, total: number?)
	local secs = math.max(0, math.ceil(seconds or 0))
	local text = if seconds and seconds > 0 then string.format("%d:%02d", secs // 60, secs % 60) else "--"
	if text == lastTimerText then
		return
	end
	lastTimerText = text
	local low = seconds ~= nil and seconds <= 10
	for _, l in timerLabels do
		l.Text = text
		l.TextColor3 = if low then Color3.fromRGB(255, 106, 31) else U.text
	end
	for _, arc in timerArcs do
		local st = arc:FindFirstChildOfClass("UIStroke")
		if st then
			st.Color = if low then Color3.fromRGB(255, 106, 31) else U.gold
			st.Transparency = if seconds and total and total > 0 then 0.6 * (1 - seconds / total) else 0
		end
	end
end

function WorldArt.clearChamber()
	display = {}
	plates = {}
	if billboard then
		billboard:Destroy()
		billboard = nil
	end
end

return WorldArt
