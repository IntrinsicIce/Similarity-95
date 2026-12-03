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

function WorldArt.lobby(root: Instance)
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
		elseif d:IsA("BasePart") and d:GetAttribute("Kiosk") then
			local bb = Instance.new("BillboardGui")
			bb.Size = UDim2.new(0, 220, 0, 50)
			bb.StudsOffset = Vector3.new(0, 8, 0)
			bb.MaxDistance = 90
			bb.Adornee = d
			bb.Parent = d
			Kit.label({ Size = UDim2.new(1, 0, 1, 0), Text = d:GetAttribute("Label") :: string, Parent = bb })
		end
	end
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
			local name = Kit.label({
				Size = UDim2.new(1, -10, 0.6, 0),
				Position = UDim2.new(0.5, 0, 0, 2),
				AnchorPoint = Vector2.new(0.5, 0),
				Text = string.upper(pod.name),
				Parent = g,
			})
			local pts = Kit.label({
				Size = UDim2.new(1, -10, 0.36, 0),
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
			local g = surface(part, Enum.NormalId.Front, 12)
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
		bbWord = Kit.label({ Size = UDim2.new(1, 0, 0.4, 0), Text = "", Parent = bb })
		bbScore = Kit.label({
			Size = UDim2.new(1, 0, 0.6, 0),
			Position = UDim2.new(0, 0, 0.4, 0),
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

function WorldArt.clue(word: string, score: number)
	if bbWord and bbScore then
		bbWord.Text = word
		bbScore.Text = string.format("%.1f%%", score)
		bbScore.TextColor3 = bandColor(score)
	end
end

-- The ring display: four kinds of segment repeat every 60 degrees.
function WorldArt.updateDisplay(state: any)
	for key, p in plates do
		for _, s in state.seats or {} do
			if s.key == key then
				p.pts.Text = s.points .. " PTS"
			end
		end
	end
	local turn = state.turn
	for _, seg in display do
		Kit.clear(seg.frame)
		if seg.kind == 0 then
			local setter = turn and seatNames[turn.setter] or ""
			Kit.label({
				Size = UDim2.new(1, -8, 0.45, 0),
				Position = UDim2.new(0.5, 0, 0, 4),
				AnchorPoint = Vector2.new(0.5, 0),
				Text = if turn then string.upper(setter) .. " IS SETTING" else "HIT 95!",
				Parent = seg.frame,
			})
			Kit.label({
				Size = UDim2.new(1, -8, 0.35, 0),
				Position = UDim2.new(0.5, 0, 1, -4),
				AnchorPoint = Vector2.new(0.5, 1),
				Text = if turn
					then string.format("STAGE %d · ROUND %d", turn.stage, state.round)
					else string.upper(state.phase or ""),
				TextColor3 = U.gold,
				Parent = seg.frame,
			})
		elseif seg.kind == 1 or seg.kind == 2 then
			local clues = turn and turn.clues or {}
			local start = #clues - (if seg.kind == 1 then 3 else 1)
			for k = 0, 1 do
				local c = clues[start + k]
				if c then
					Kit.label({
						Size = UDim2.new(1, -8, 0.45, 0),
						Position = UDim2.new(0.5, 0, 0, 4 + k * 46),
						AnchorPoint = Vector2.new(0.5, 0),
						Text = string.format("%s %.1f%%", c.word, c.score),
						TextColor3 = bandColor(c.score),
						Parent = seg.frame,
					})
				end
			end
		else
			Kit.label({
				Size = UDim2.new(1, -8, 0.8, 0),
				Position = UDim2.new(0.5, 0, 0.5, 0),
				AnchorPoint = Vector2.new(0.5, 0.5),
				Text = tostring(math.ceil(state.timer or 0)),
				MaxText = 100,
				Parent = seg.frame,
			})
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
