--!strict
-- The Atrium (build prompt 11.1): a bright round plaza at golden hour, the
-- chamber hall's curved cream front with six arched doors (a pad and a sign
-- for each) under a navy dome, the Core sculpture on a white fountain in the
-- middle, kiosks under parasols round it, topiary trees and green hills.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Palette = require(Shared:WaitForChild("Palette") :: any)
local Meshes = require(Shared:WaitForChild("Meshes") :: any)
local TexIds = require(Shared:WaitForChild("TexIds") :: any)
local Collectibles = require(Shared:WaitForChild("Collectibles") :: any)

local LobbyBuilder = {}

local P = Palette.Atrium
LobbyBuilder.PlazaRadius = 70
LobbyBuilder.HallRadius = 62
LobbyBuilder.HedgeRadius = 84
LobbyBuilder.SculptureHeight = 14.25

export type Pad = {
	index: number,
	cframe: CFrame, -- pad centre on the ground, facing the plaza
	radius: number,
	sign: Part,
	door: Part,
}

export type Lobby = {
	model: Model,
	spawn: SpawnLocation,
	pads: { Pad },
	kiosks: { [string]: Part },
	boards: { [string]: Part },
}

local function part(parent: Instance, props: { [string]: any }): Part
	local p = Instance.new("Part")
	p.Anchored = true
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Material = Enum.Material.SmoothPlastic
	for k, v in props do
		(p :: any)[k] = v
	end
	p.Parent = parent
	return p
end

local function disc(
	parent: Instance,
	name: string,
	cf: CFrame,
	radius: number,
	height: number,
	color: Color3,
	mat: Enum.Material?
): Part
	return part(parent, {
		Name = name,
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(height, radius * 2, radius * 2),
		CFrame = cf * CFrame.Angles(0, 0, math.rad(90)),
		Color = color,
		Material = mat or Enum.Material.SmoothPlastic,
	})
end

local function polar(angleDeg: number, r: number, y: number): Vector3
	local a = math.rad(angleDeg)
	return Vector3.new(math.cos(a) * r, y, -math.sin(a) * r)
end

local function facing(pos: Vector3, target: Vector3): CFrame
	return CFrame.lookAt(pos, Vector3.new(target.X, pos.Y, target.Z))
end

function LobbyBuilder.build(parent: Instance): Lobby
	local model = Instance.new("Model")
	model.Name = "Atrium"

	-- Ground: grass to the horizon; the plaza a cream disc with its paving
	-- art on a thin opaque slab on top. (It was a decal on an invisible
	-- sheet: Roblox sorts a see-through part with the effects, and a sheet
	-- this big was drawn last, over every glow on the floor. A decal on an
	-- opaque part is drawn before any effect.)
	part(model, {
		Name = "Grass",
		Size = Vector3.new(1600, 2, 1600),
		CFrame = CFrame.new(0, -1.05, 0),
		Color = P.grass,
		Material = Enum.Material.Grass,
	})
	disc(model, "Plaza", CFrame.new(0, -0.45, 0), LobbyBuilder.PlazaRadius, 1, P.stone)
	local art = disc(model, "PlazaArt", CFrame.new(0, 0.005, 0), LobbyBuilder.PlazaRadius - 0.3, 0.17, P.stone)
	art.CanCollide = false
	art.CanQuery = false
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Right -- (the cylinder's top end)
	decal.Texture = "rbxassetid://" .. TexIds.atrium_plaza
	decal.Parent = art
	local edge = Meshes.ring(LobbyBuilder.PlazaRadius, 0.5)
	edge.Name = "PlazaEdge"
	edge.Color = P.white
	edge.CFrame = CFrame.new(0, 0.05, 0)
	edge.Parent = model

	-- The chamber hall: a curved cream front on the north side with six
	-- arched doors, a gold cornice, a drum and a navy dome behind.
	local hall = Instance.new("Folder")
	hall.Name = "Hall"
	hall.Parent = model
	local R = LobbyBuilder.HallRadius
	local frontH = 26
	local pads = {}
	for i = 0, 17 do
		local a = 45 + (i + 0.5) * 5
		local chord = 2 * R * math.sin(math.rad(2.5)) + 0.2
		part(hall, {
			Name = "Front" .. i,
			Size = Vector3.new(chord, frontH, 3),
			CFrame = facing(polar(a, R, frontH / 2), Vector3.zero),
			Color = P.hall,
		})
		part(hall, {
			Name = "Cornice" .. i,
			Size = Vector3.new(chord + 0.1, 1.6, 4.2),
			CFrame = facing(polar(a, R - 0.4, frontH + 0.2), Vector3.zero),
			Color = P.gold,
			Reflectance = 0.1,
		})
		part(hall, {
			Name = "Plinth" .. i,
			Size = Vector3.new(chord + 0.1, 1.2, 3.8),
			CFrame = facing(polar(a, R - 0.3, 0.6), Vector3.zero),
			Color = P.white,
		})
	end
	local drumCentre = polar(90, R + 52, 0)
	disc(hall, "Drum", CFrame.new(drumCentre + Vector3.new(0, 20, 0)), LobbyBuilder.DrumRadius, 40, P.hall)
	part(hall, {
		Name = "Dome",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(96, 96, 96),
		CFrame = CFrame.new(drumCentre + Vector3.new(0, 40, 0)),
		Color = P.dome,
		Reflectance = 0.12,
	})
	local band = Meshes.ring(48.6, 2.4)
	band.Name = "DomeBand"
	band.Color = P.gold
	band.Material = Enum.Material.SmoothPlastic
	band.CFrame = CFrame.new(drumCentre + Vector3.new(0, 40.6, 0))
	band.Parent = hall
	part(hall, {
		Name = "DomeTop",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(5, 5, 5),
		CFrame = CFrame.new(drumCentre + Vector3.new(0, 88.5, 0)),
		Color = P.gold,
		Reflectance = 0.15,
	})
	for i = 1, 6 do
		local a = 54 + (i - 1) * 14.4
		local doorCF = facing(polar(a, R - 1.9, 0), Vector3.zero)
		local colour = P.pads[i]
		local pieces = Meshes.place("DoorArch", hall, doorCF)
		pieces.Leaf.Color = colour
		pieces.Panels.Color = colour:Lerp(Color3.new(1, 1, 1), 0.25)
		-- the door itself, for anything that looks for it (not solid: the
		-- hall front behind it is)
		local door = part(hall, {
			Name = "Door" .. i,
			Size = Vector3.new(10, 16, 0.6),
			CFrame = doorCF * CFrame.new(0, 8, 0.6),
			Transparency = 1,
			CanCollide = false,
		})
		local sign = part(hall, {
			Name = "Sign" .. i,
			Size = Vector3.new(13, 4, 0.4),
			CFrame = doorCF * CFrame.new(0, 21.2, 0.2),
			Color = Color3.fromRGB(27, 31, 74),
		})
		sign:SetAttribute("Pad", i)
		local frame = Meshes.round(Vector3.new(13.8, 4.8, 0.3), true)
		frame.Name = "SignFrame"
		frame.Color = colour
		frame.CFrame = doorCF * CFrame.new(0, 21.2, 0.35)
		frame.Parent = hall
		local padCF = facing(polar(a, R - 11, 0.2), Vector3.zero)
		local pad = disc(hall, "Pad" .. i, padCF, 6, 0.4, P.white)
		pad:SetAttribute("Pad", i)
		disc(hall, "PadTop" .. i, padCF * CFrame.new(0, 0.22, 0), 5.2, 0.06, colour, Enum.Material.Neon)
		local rim = Meshes.ring(6.05, 0.3)
		rim.Name = "PadRim"
		rim.Color = colour
		rim.CFrame = padCF * CFrame.new(0, 0.1, 0)
		rim.Parent = hall
		table.insert(pads, { index = i, cframe = padCF, radius = 6, sign = sign, door = door })
	end

	-- The Core sculpture on its fountain in the middle (the landmark).
	Meshes.place("Fountain", model, CFrame.new(0, 0, 0))
	local solid = disc(model, "FountainSolid", CFrame.new(0, 0.75, 0), 14.4, 1.5, P.white)
	solid.Transparency = 1
	local sculpture = Instance.new("Folder")
	sculpture.Name = "CoreSculpture"
	sculpture.Parent = model
	local cp = Meshes.place("Core", sculpture, CFrame.new(0, LobbyBuilder.SculptureHeight, 0), 1.35)
	cp.Gem.Color = P.gold
	cp.Gem.Material = Enum.Material.SmoothPlastic
	cp.Gem.Transparency = 0
	cp.Gem.Reflectance = 0.15
	cp.Heart.Color = Color3.fromRGB(255, 240, 190)
	for i, colour in { P.coral, P.teal, P.gold } do
		local ring = cp["Ring" .. i]
		ring.Color = colour
		ring.Reflectance = 0.12
		ring.CFrame = ring.CFrame
			* ({
				CFrame.Angles(math.rad(70), 0, 0),
				CFrame.Angles(0, 0, math.rad(64)),
				CFrame.Angles(math.rad(10), 0, 0),
			})[i]
		ring:SetAttribute("SculptureRing", i)
	end

	-- Kiosks round the sculpture, each under its own parasol; none between
	-- the spawn (south) and the hall, so the first view is the doors.
	local kiosks = {}
	for _, k in
		{
			{ name = "CoreLab", angle = 228, colour = P.teal, label = "CORE LAB" },
			{ name = "DailyWord", angle = 195, colour = P.coral, label = "DAILY WORD" },
			{ name = "WordBook", angle = 345, colour = Color3.fromRGB(62, 160, 255), label = "WORD BOOK" },
			{ name = "Crates", angle = 312, colour = P.violet, label = "CRATES" },
			{ name = "Store", angle = 18, colour = Color3.fromRGB(255, 176, 32), label = "STORE" },
			{ name = "Rules", angle = 160, colour = Color3.fromRGB(62, 224, 122), label = "HOW TO PLAY" },
		}
	do
		local cf = facing(polar(k.angle, 38, 0), Vector3.zero)
		local kp = Meshes.place("Kiosk", model, cf)
		kp.Band.Color = k.colour
		kp.Canopy.Color = k.colour
		kp.CanopyUnder.Color = k.colour:Lerp(Color3.new(0, 0, 0), 0.12)
		local base = part(model, {
			Name = k.name,
			Size = Vector3.new(8, 4, 4.6),
			CFrame = cf * CFrame.new(0, 2, 0),
			Transparency = 1,
		})
		base:SetAttribute("Kiosk", k.name)
		base:SetAttribute("Label", k.label)
		kiosks[k.name] = base
	end

	-- Leaderboards by the hall's corners, facing the plaza (build prompt 15):
	-- all-time wins on one corner, today's Daily Word on the other.
	-- Clients write the rows (WorldArt) from the server's "board" pushes.
	local boards = {}
	boards.wins = LobbyBuilder.board(model, "WinsBoard", LobbyBuilder.BoardAngles.wins, "ALL-TIME WINS", P.violet)
	boards.daily =
		LobbyBuilder.board(model, "DailyBoard", LobbyBuilder.BoardAngles.daily, "TODAY'S DAILY WORD", P.coral)
	boards.live = LobbyBuilder.liveBoard(model)

	-- The aura gallery: a labelled stand for every aura, in two arcs round
	-- the plaza either side of the spawn's view of the hall.
	local stands = LobbyBuilder.auraStands(model, LobbyBuilder.Gallery)

	-- Topiary trees in white pots round the edge (not in front of the hall).
	for i = 0, 27 do
		local a = i * (360 / 28) + 6
		if a < 40 or a > 140 then
			local tcf = CFrame.new(polar(a, 66, 0)) * CFrame.Angles(0, math.rad(i * 47), 0)
			local tp = Meshes.place("Tree", model, tcf)
			if i % 3 == 0 then
				tp.Crown.Color = Color3.fromRGB(122, 220, 110)
			end
			part(model, {
				Name = "TreeSolid",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(2.5, 4.6, 4.6),
				CFrame = tcf * CFrame.new(0, 1.25, 0) * CFrame.Angles(0, 0, math.rad(90)),
				Transparency = 1,
			})
		end
	end

	-- The plaza's edge: a ring of clipped hedges (with an invisible wall over
	-- them) so nobody wanders off across the grass to the edge of the world.
	-- It opens only where the hall stands (the hall closes that side).
	local hedges = Instance.new("Folder")
	hedges.Name = "Hedges"
	hedges.Parent = model
	local HR = LobbyBuilder.HedgeRadius
	local hn = 60
	local hchord = 2 * HR * math.sin(math.pi / hn) + 0.4
	for i = 0, hn - 1 do
		local a = (i + 0.5) / hn * 360
		if a < 43 or a > 137 then
			local hedge = Meshes.round(Vector3.new(hchord, 3.2, 3), true)
			hedge.Name = "Hedge"
			hedge.Color = Color3.fromRGB(70, 172, 82)
			hedge.Material = Enum.Material.Grass
			hedge.CFrame = facing(polar(a, HR, 1.6), Vector3.zero)
			hedge.CanCollide = true
			hedge.Parent = hedges
			part(hedges, {
				Name = "HedgeWall",
				Size = Vector3.new(hchord, 20, 1),
				CFrame = facing(polar(a, HR, 11), Vector3.zero),
				Transparency = 1,
				CanQuery = false,
			})
		end
	end
	-- the hall's sides close the ring between the hedges and the front
	for _, a in { 43.5, 136.5 } do
		part(hedges, {
			Name = "HallSide",
			Size = Vector3.new(2, 26, HR - LobbyBuilder.HallRadius + 6),
			CFrame = facing(polar(a, (HR + LobbyBuilder.HallRadius) / 2, 13), Vector3.zero),
			Color = P.hall,
		})
	end

	-- A world out there: soft green hills all round the horizon.
	for i = 0, 13 do
		local a = i * (360 / 14) + 11
		local dist = 420 + (i * 53) % 160
		local w = 260 + (i * 71) % 160
		local h = 38 + (i * 29) % 46
		local hill = Meshes.piece("Hill", "Hill", Vector3.new(w, h, w * 0.8))
		hill.Name = "Hill"
		hill.CFrame = CFrame.new(polar(a, dist, h / 2 - 2)) * CFrame.Angles(0, math.rad(a), 0)
		hill.Color = if i % 2 == 0 then Color3.fromRGB(124, 204, 96) else Color3.fromRGB(104, 190, 86)
		hill.Parent = model
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.CFrame = CFrame.new(polar(270, 50, 0.5))
	spawn.Color = P.teal
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = model

	model.Parent = parent
	return { model = model, spawn = spawn, pads = pads, kiosks = kiosks, stands = stands, boards = boards }
end

LobbyBuilder.BoardAngles = { wins = 39, daily = 141 }
LobbyBuilder.BoardRadius = 54

-- A leaderboard on two posts: a navy face (BoardFace, attributes Board and
-- Title) in a frame of its colour.
function LobbyBuilder.board(parent: Instance, name: string, angle: number, title: string, colour: Color3): Part
	local f = facing(polar(angle, LobbyBuilder.BoardRadius, 0), Vector3.zero)
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	for _, x in { -4.6, 4.6 } do
		local post = Meshes.round(Vector3.new(0.8, 14, 0.8))
		post.Name = "BoardPost"
		post.Color = P.white
		post.CFrame = f * CFrame.new(x, 7, 0.4)
		post.CanCollide = true
		post.Parent = folder
	end
	local frame = Meshes.round(Vector3.new(10.6, 9.4, 0.5), true)
	frame.Name = "BoardFrame"
	frame.Color = colour
	frame.CFrame = f * CFrame.new(0, 8.6, 0.1)
	frame.Parent = folder
	local face = part(folder, {
		Name = "BoardFace",
		Size = Vector3.new(9.8, 8.6, 0.2),
		CFrame = f * CFrame.new(0, 8.6, -0.25),
		Color = Color3.fromRGB(27, 31, 74),
		CanCollide = false,
	})
	face:SetAttribute("Board", name)
	face:SetAttribute("Title", title)
	return face
end

-- LIVE GAMES: a marquee screen on the drum over the doors, above the
-- cornice (the door signs fill the band under it), held off the curved drum
-- by two brackets; six rows, one per pad (WorldArt).
LobbyBuilder.LiveBoard = { radius = 65.3, y = 32.6, width = 30, height = 8.4, rows = 6 }
LobbyBuilder.DrumRadius = 48
function LobbyBuilder.liveBoard(parent: Instance): Part
	local L = LobbyBuilder.LiveBoard
	local f = facing(polar(90, L.radius, 0), Vector3.zero)
	local folder = Instance.new("Folder")
	folder.Name = "LiveBoard"
	folder.Parent = parent
	local drumAt = LobbyBuilder.HallRadius + 52
	for _, x in { -L.width * 0.3, L.width * 0.3 } do
		-- reach back to the drum's curved face (and a little into it)
		local depth = drumAt - math.sqrt(LobbyBuilder.DrumRadius ^ 2 - x * x) - L.radius + 0.4
		local bracket = part(folder, {
			Name = "LiveBracket",
			Size = Vector3.new(1, 1.6, depth),
			CFrame = f * CFrame.new(x, L.y, depth / 2),
			Color = P.gold,
			Reflectance = 0.1,
		})
		local _ = bracket
	end
	local frame = Meshes.round(Vector3.new(L.width + 0.8, L.height + 0.8, 0.5), true)
	frame.Name = "LiveFrame"
	frame.Color = P.gold
	frame.CFrame = f * CFrame.new(0, L.y, 0)
	frame.Parent = folder
	local face = part(folder, {
		Name = "BoardFace",
		Size = Vector3.new(L.width, L.height, 0.2),
		CFrame = f * CFrame.new(0, L.y, -0.35),
		Color = Color3.fromRGB(27, 31, 74),
		CanCollide = false,
	})
	face:SetAttribute("Board", "LiveBoard")
	face:SetAttribute("Title", "LIVE GAMES · PRESS LIVE GAMES TO WATCH")
	face:SetAttribute("Rows", L.rows)
	return face
end

LobbyBuilder.StandRadius = 56
LobbyBuilder.StandStep = 10.2 -- degrees between stands (10 studs: the grounds are wide)
-- Two arcs either side of the spawn's view of the hall: the east arc from
-- the CRATES kiosk's side round to the STORE, the west arc from the spawn's
-- left round to HOW TO PLAY. The best auras start beside the crates.
LobbyBuilder.StandArcs = { { from = 298, dir = 1 }, { from = 242, dir = -1 } }
LobbyBuilder.StandsPerArc = 10

-- The gallery: { aura id, sign } for every aura, best first.
LobbyBuilder.Gallery = {}
do
	local rank = {}
	for i, t in Collectibles.Tiers do
		rank[t] = i
	end
	local list = {}
	for _, item in Collectibles.List do
		if item.category == "Aura" then
			table.insert(list, item)
		end
	end
	table.sort(list, function(a, b)
		if rank[a.rarity] ~= rank[b.rarity] then
			return rank[a.rarity] > rank[b.rarity]
		end
		return a.id < b.id
	end)
	for _, item in list do
		table.insert(LobbyBuilder.Gallery, { item.id, string.upper(item.name) .. " · " .. string.upper(item.rarity) })
	end
end

-- The angle of stand `i` (1-based) on the arcs.
function LobbyBuilder.standAngle(i: number): number
	local arc = LobbyBuilder.StandArcs[math.floor((i - 1) / LobbyBuilder.StandsPerArc) + 1]
		or LobbyBuilder.StandArcs[#LobbyBuilder.StandArcs]
	local k = (i - 1) % LobbyBuilder.StandsPerArc
	return arc.from + arc.dir * k * LobbyBuilder.StandStep
end

-- A mannequin: a real R15 rig where Roblox can build one (Studio and live),
-- silver and anchored; blocks with the same part names elsewhere (tests).
function LobbyBuilder.mannequin(parent: Instance, cf: CFrame): Model
	local ok, rig = pcall(function()
		local Players = game:GetService("Players")
		local desc = Instance.new("HumanoidDescription")
		return Players:CreateHumanoidModelFromDescription(desc, Enum.HumanoidRigType.R15)
	end)
	local m: Model
	if ok and rig then
		m = rig
		local hum = m:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
		end
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.Color = Color3.fromRGB(214, 218, 232)
				d.Material = Enum.Material.SmoothPlastic
			elseif d:IsA("Decal") or d:IsA("Shirt") or d:IsA("Pants") or d:IsA("Accessory") then
				d:Destroy()
			end
		end
		m:PivotTo(cf * CFrame.new(0, 3, 0))
	else
		m = Instance.new("Model")
		local function body(name: string, size: Vector3, pos: Vector3)
			local b = part(
				m,
				{ Name = name, Size = size, CFrame = cf * CFrame.new(pos), Color = Color3.fromRGB(214, 218, 232) }
			)
			return b
		end
		local root = body("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0))
		root.Transparency = 1
		root.CanCollide = false
		body("LowerTorso", Vector3.new(2, 0.6, 1), Vector3.new(0, 2.3, 0))
		body("UpperTorso", Vector3.new(2, 1.6, 1), Vector3.new(0, 3.4, 0))
		body("Head", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 4.8, 0))
		body("LeftUpperArm", Vector3.new(1, 2, 1), Vector3.new(-1.5, 3.3, 0))
		body("RightUpperArm", Vector3.new(1, 2, 1), Vector3.new(1.5, 3.3, 0))
		body("LeftUpperLeg", Vector3.new(1, 2, 1), Vector3.new(-0.5, 1, 0))
		body("RightUpperLeg", Vector3.new(1, 2, 1), Vector3.new(0.5, 1, 0))
		m.PrimaryPart = root
	end
	m.Name = "Mannequin"
	m.Parent = parent
	return m
end

-- Stands in an arc facing the sculpture, each a low plinth you can step onto,
-- a mannequin wearing one version (attributes Aura / AuraVariant, which the
-- client's Auras reads) and a sign above saying which letter it is.
function LobbyBuilder.auraStands(parent: Instance, gallery: { { string } }): { Model }
	local folder = Instance.new("Folder")
	folder.Name = "AuraStands"
	folder.Parent = parent
	local out = {}
	for i, entry in gallery do
		local angle = LobbyBuilder.standAngle(i)
		local cf = facing(polar(angle, LobbyBuilder.StandRadius, 0), Vector3.zero)
		local plinth = Meshes.round(Vector3.new(6, 0.6, 6), true)
		plinth.Name = "StandPlinth"
		plinth.Color = P.violet
		plinth.CFrame = cf * CFrame.new(0, 0.3, 0)
		plinth.Parent = folder
		local m = LobbyBuilder.mannequin(folder, cf * CFrame.new(0, 0.6, 0))
		m:SetAttribute("Aura", entry[1])
		m:SetAttribute("AuraStand", true)
		-- the sign: a small board leaning at the plinth's front edge, its name
		-- printed on its face by the client (WorldArt, from StandSign); not solid
		local sign = Meshes.round(Vector3.new(5.6, 1.3, 0.25), true)
		sign.Name = "StandSign"
		sign.Color = Color3.fromRGB(42, 15, 92)
		sign.CFrame = cf * CFrame.new(0, 0.95, -3.25) * CFrame.Angles(math.rad(-18), 0, 0)
		sign.CanCollide = false
		sign.CanQuery = false
		sign.Parent = folder
		sign:SetAttribute("StandSign", entry[2])
		table.insert(out, m)
	end
	return out
end

return LobbyBuilder
