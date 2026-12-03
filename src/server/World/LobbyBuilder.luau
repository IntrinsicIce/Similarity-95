--!strict
-- The Atrium (build prompt 11.1), Phase 2 blockout: a bright round plaza,
-- the chamber hall's curved front with six doors and a pad before each, a
-- giant Core sculpture in the middle and the kiosks round it. The sculpted
-- version comes in Phase 3.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Palette = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Palette") :: any)

local LobbyBuilder = {}

local P = Palette.Atrium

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

	-- Ground: grass to the horizon, a paved plaza in rings.
	part(model, {
		Name = "Grass",
		Size = Vector3.new(1200, 2, 1200),
		CFrame = CFrame.new(0, -1.05, 0),
		Color = P.grass,
		Material = Enum.Material.Grass,
	})
	for k = 0, 8 do
		local r = 70 - k * 8
		disc(model, "Paving" .. k, CFrame.new(0, -0.5 + k * 0.07, 0), r, 1, if k % 2 == 0 then P.stone else P.stoneDark)
	end
	disc(model, "TealRing", CFrame.new(0, 0.1, 0), 26.5, 0.12, P.teal)
	disc(model, "TealRingInner", CFrame.new(0, 0.13, 0), 25.5, 0.12, P.stone)

	-- The chamber hall: a curved front on the north side with six doors.
	local hall = Instance.new("Folder")
	hall.Name = "Hall"
	hall.Parent = model
	local R = 62
	local pads = {}
	for i = 0, 17 do
		local a = 45 + (i + 0.5) * 5
		local pos = polar(a, R, 17)
		part(hall, {
			Name = "Front" .. i,
			Size = Vector3.new(2 * R * math.sin(math.rad(2.5)) + 0.2, 34, 3),
			CFrame = facing(pos, Vector3.zero),
			Color = P.hall,
		})
	end
	local drumCentre = polar(90, R + 52, 0)
	disc(hall, "Drum", CFrame.new(drumCentre + Vector3.new(0, 20, 0)), 48, 40, P.hall)
	local dome = part(hall, {
		Name = "Dome",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(96, 96, 96),
		CFrame = CFrame.new(drumCentre + Vector3.new(0, 40, 0)),
		Color = P.dome,
		Material = Enum.Material.SmoothPlastic,
	})
	local _ = dome
	for i = 1, 6 do
		local a = 54 + (i - 1) * 14.4
		local doorPos = polar(a, R - 1.6, 8)
		local doorCF = facing(doorPos, Vector3.zero)
		local colour = P.pads[i]
		local door =
			part(hall, { Name = "Door" .. i, Size = Vector3.new(10, 16, 0.6), CFrame = doorCF, Color = colour })
		for _, x in { -6, 6 } do
			part(
				hall,
				{ Name = "Post", Size = Vector3.new(2, 18, 2), CFrame = doorCF * CFrame.new(x, 1, 0), Color = P.white }
			)
		end
		part(
			hall,
			{ Name = "Arch", Size = Vector3.new(14, 2, 2), CFrame = doorCF * CFrame.new(0, 9, 0), Color = P.white }
		)
		local sign = part(hall, {
			Name = "Sign" .. i,
			Size = Vector3.new(13, 4, 0.4),
			CFrame = doorCF * CFrame.new(0, 13, -0.6),
			Color = Color3.fromRGB(27, 31, 74),
		})
		sign:SetAttribute("Pad", i)
		local padCF = facing(polar(a, R - 11, 0.2), Vector3.zero)
		local pad = disc(hall, "Pad" .. i, padCF, 6, 0.4, P.white)
		pad:SetAttribute("Pad", i)
		disc(hall, "PadTop" .. i, padCF * CFrame.new(0, 0.22, 0), 5.2, 0.06, colour, Enum.Material.Neon)
		table.insert(pads, { index = i, cframe = padCF, radius = 6, sign = sign, door = door })
	end

	-- The Core sculpture in the middle (a landmark).
	disc(model, "Pool", CFrame.new(0, 0.4, 0), 14, 0.8, Color3.fromRGB(63, 216, 255), Enum.Material.Glass)
	disc(model, "Plinth", CFrame.new(0, 1.5, 0), 9, 3, P.white)
	part(model, { Name = "Column", Size = Vector3.new(2, 8, 2), CFrame = CFrame.new(0, 7, 0), Color = P.white })
	local sculpture = part(model, {
		Name = "CoreSculpture",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(8, 8, 8),
		CFrame = CFrame.new(0, 14, 0),
		Color = P.gold,
		Material = Enum.Material.SmoothPlastic,
	})
	local _2 = sculpture

	-- Kiosks round the sculpture.
	local kiosks = {}
	for _, k in
		{
			{ name = "CoreLab", angle = 232, colour = P.teal, label = "CORE LAB" },
			{ name = "DailyWord", angle = 200, colour = P.coral, label = "DAILY WORD" },
			{ name = "WordBook", angle = 304, colour = Color3.fromRGB(62, 160, 255), label = "WORD BOOK" },
			{ name = "Crates", angle = 268, colour = P.violet, label = "CRATES" },
			{ name = "Store", angle = 336, colour = Color3.fromRGB(255, 176, 32), label = "STORE" },
			{ name = "Rules", angle = 170, colour = Color3.fromRGB(62, 224, 122), label = "HOW TO PLAY" },
		}
	do
		local cf = facing(polar(k.angle, 38, 2), Vector3.zero)
		local base = part(model, { Name = k.name, Size = Vector3.new(8, 4, 5), CFrame = cf, Color = P.white })
		base:SetAttribute("Kiosk", k.name)
		base:SetAttribute("Label", k.label)
		part(model, {
			Name = k.name .. "Stripe",
			Size = Vector3.new(8.1, 0.8, 5.1),
			CFrame = cf * CFrame.new(0, 1.2, 0),
			Color = k.colour,
		})
		part(model, {
			Name = k.name .. "Canopy",
			Size = Vector3.new(9, 0.6, 6),
			CFrame = cf * CFrame.new(0, 6.5, 0),
			Color = k.colour,
		})
		for _, x in { -3.6, 3.6 } do
			part(model, {
				Name = "Pole",
				Size = Vector3.new(0.5, 4.5, 0.5),
				CFrame = cf * CFrame.new(x, 4.25, 2),
				Color = P.white,
			})
		end
		kiosks[k.name] = base
	end

	-- Trees round the edge, and a skyline beyond.
	for i = 0, 27 do
		local a = i * (360 / 28) + 6
		if a < 40 or a > 140 then
			local pos = polar(a, 66, 0)
			part(model, {
				Name = "Trunk",
				Size = Vector3.new(1.2, 5, 1.2),
				CFrame = CFrame.new(pos + Vector3.new(0, 2.5, 0)),
				Color = Color3.fromRGB(138, 90, 58),
			})
			part(model, {
				Name = "Crown",
				Shape = Enum.PartType.Ball,
				Size = Vector3.new(8, 8, 8),
				CFrame = CFrame.new(pos + Vector3.new(0, 7.5, 0)),
				Color = if i % 3 == 0 then Color3.fromRGB(111, 211, 106) else Color3.fromRGB(79, 191, 90),
			})
		end
	end
	for i = 0, 40 do
		local a = 190 + i * 4
		local h = 30 + (i * 37) % 70
		local pos = polar(a, 250 + (i * 13) % 50, h / 2)
		part(model, {
			Name = "Tower",
			Size = Vector3.new(16, h, 16),
			CFrame = CFrame.new(pos),
			Color = ({ Color3.fromRGB(246, 239, 230), Color3.fromRGB(223, 233, 247), Color3.fromRGB(255, 228, 204) })[i % 3 + 1],
		})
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
	return { model = model, spawn = spawn, pads = pads, kiosks = kiosks }
end

return LobbyBuilder
