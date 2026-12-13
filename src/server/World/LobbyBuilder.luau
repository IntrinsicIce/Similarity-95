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
local Config = require(Shared:WaitForChild("Config") :: any)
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

-- Golden-hour Showtime lighting, sky clouds, warm bloom, and crisp color grade.
-- Makes the sunlit Atrium pop and gives every aura and neon accent true glow.
function LobbyBuilder.setupLighting()
	local ok = pcall(function()
		local Lighting = game:GetService("Lighting")
		Lighting.ClockTime = 16.25
		Lighting.GeographicLatitude = 36
		Lighting.Brightness = 2.65
		Lighting.GlobalShadows = true
		Lighting.Ambient = Color3.fromRGB(78, 72, 122)
		Lighting.OutdoorAmbient = Color3.fromRGB(132, 140, 188)
		Lighting.ColorShift_Top = Color3.fromRGB(255, 226, 180)
		Lighting.ColorShift_Bottom = Color3.fromRGB(98, 86, 138)
		Lighting.EnvironmentDiffuseScale = 0.72
		Lighting.EnvironmentSpecularScale = 0.85

		local atmo = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
		atmo.Density = 0.24
		atmo.Offset = 0.25
		atmo.Color = Color3.fromRGB(202, 228, 255)
		atmo.Decay = Color3.fromRGB(122, 146, 214)
		atmo.Glare = 0.35
		atmo.Haze = 1.6
		atmo.Parent = Lighting

		local bloom = Lighting:FindFirstChildOfClass("BloomEffect") or Instance.new("BloomEffect")
		bloom.Intensity = 0.48
		bloom.Size = 24
		bloom.Threshold = 1.15
		bloom.Parent = Lighting

		local rays = Lighting:FindFirstChildOfClass("SunRaysEffect") or Instance.new("SunRaysEffect")
		rays.Intensity = 0.08
		rays.Spread = 0.72
		rays.Parent = Lighting

		local cc = Lighting:FindFirstChildOfClass("ColorCorrectionEffect") or Instance.new("ColorCorrectionEffect")
		cc.Saturation = 0.16
		cc.Contrast = 0.08
		cc.Brightness = 0.02
		cc.TintColor = Color3.fromRGB(255, 250, 244)
		cc.Parent = Lighting

		local terrain = workspace:FindFirstChildOfClass("Terrain")
		if terrain then
			local clouds = terrain:FindFirstChildOfClass("Clouds") or Instance.new("Clouds")
			clouds.Cover = 0.48
			clouds.Density = 0.58
			clouds.Color = Color3.fromRGB(255, 248, 238)
			clouds.Parent = terrain
		end
	end)
	local _ = ok
end

-- Decorative ornate garden lamp post (grounded on plaza/curb).
local function lampPost(parent: Instance, cf: CFrame, lit: boolean)
	-- Stepped marble base
	part(parent, {
		Name = "LampBase",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(1.2, 2.2, 2.2),
		CFrame = cf * CFrame.new(0, 0.6, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = P.white,
	})
	part(parent, {
		Name = "LampCollar",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.4, 1.5, 1.5),
		CFrame = cf * CFrame.new(0, 1.4, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = P.gold,
		Reflectance = 0.15,
	})
	-- Navy fluted shaft
	part(parent, {
		Name = "LampShaft",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(11.4, 0.65, 0.65),
		CFrame = cf * CFrame.new(0, 7.2, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = P.dome,
	})
	-- Golden capital & lantern housing
	part(parent, {
		Name = "LampNeck",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.5, 1.4, 1.4),
		CFrame = cf * CFrame.new(0, 12.9, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = P.gold,
		Reflectance = 0.15,
	})
	local globe = part(parent, {
		Name = "LampGlobe",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(2.0, 2.0, 2.0),
		CFrame = cf * CFrame.new(0, 14.0, 0),
		Color = Color3.fromRGB(255, 240, 195),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	part(parent, {
		Name = "LampCap",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.35, 1.5, 1.5),
		CFrame = cf * CFrame.new(0, 15.05, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = P.gold,
		CanCollide = false,
	})
	part(parent, {
		Name = "LampFinial",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(0.65, 0.65, 0.65),
		CFrame = cf * CFrame.new(0, 15.45, 0),
		Color = P.gold,
		CanCollide = false,
	})
	if lit then
		local pl = Instance.new("PointLight")
		pl.Color = Color3.fromRGB(255, 224, 158)
		pl.Range = 24
		pl.Brightness = 0.8
		pl.Shadows = false
		pl.Parent = globe
	end
end

-- Cozy sunlit wood-and-marble plaza bench (grounded).
local function bench(parent: Instance, cf: CFrame)
	for _, x in { -2.8, 2.8 } do
		part(parent, {
			Name = "BenchLeg",
			Size = Vector3.new(0.7, 1.4, 2.2),
			CFrame = cf * CFrame.new(x, 0.7, 0),
			Color = P.white,
		})
		part(parent, {
			Name = "BenchArm",
			Size = Vector3.new(0.35, 0.9, 2.1),
			CFrame = cf * CFrame.new(x, 1.85, 0),
			Color = P.gold,
			Reflectance = 0.12,
		})
	end
	part(parent, {
		Name = "BenchSeat",
		Size = Vector3.new(6.8, 0.35, 2.2),
		CFrame = cf * CFrame.new(0, 1.48, 0),
		Color = Color3.fromRGB(196, 134, 78),
		Material = Enum.Material.WoodPlanks,
	})
	part(parent, {
		Name = "BenchBack",
		Size = Vector3.new(6.8, 1.5, 0.3),
		CFrame = cf * CFrame.new(0, 2.35, 0.95) * CFrame.Angles(math.rad(-10), 0, 0),
		Color = Color3.fromRGB(196, 134, 78),
		Material = Enum.Material.WoodPlanks,
	})
end

-- Ornate decorative conservatory garden pergola arch (grounded in the outer garden).
local function gardenArch(parent: Instance, cf: CFrame, accent: Color3)
	for _, s in { -1, 1 } do
		local x = s * 7.2
		part(parent, {
			Name = "ArchPlinth",
			Size = Vector3.new(2.4, 1.4, 2.4),
			CFrame = cf * CFrame.new(x, 0.7, 0),
			Color = P.white,
		})
		part(parent, {
			Name = "ArchColumn",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(13, 1.5, 1.5),
			CFrame = cf * CFrame.new(x, 7.8, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Color = P.hall,
		})
		part(parent, {
			Name = "ArchCap",
			Size = Vector3.new(2.2, 0.8, 2.2),
			CFrame = cf * CFrame.new(x, 14.6, 0),
			Color = P.gold,
			Reflectance = 0.15,
		})
	end
	part(parent, {
		Name = "ArchBeam",
		Size = Vector3.new(16.8, 1.3, 1.8),
		CFrame = cf * CFrame.new(0, 15.5, 0),
		Color = P.white,
	})
	part(parent, {
		Name = "ArchTrim",
		Size = Vector3.new(17.4, 0.55, 2.1),
		CFrame = cf * CFrame.new(0, 16.3, 0),
		Color = P.gold,
	})
	part(parent, {
		Name = "ArchGlow",
		Size = Vector3.new(14.0, 0.32, 0.35),
		CFrame = cf * CFrame.new(0, 14.8, -0.85),
		Color = accent,
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	-- Festive glowing string bulbs under the beam
	for b = -3, 3 do
		part(parent, {
			Name = "ArchBulb",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.75, 0.75, 0.75),
			CFrame = cf * CFrame.new(b * 2.0, 14.65, 0),
			Color = Color3.fromRGB(255, 238, 175),
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
	end
end

-- Colorful floral garden bed (grounded on grass between plaza and hedges).
local function flowerBed(parent: Instance, cf: CFrame, flowerCol: Color3, accentCol: Color3)
	part(parent, {
		Name = "BedCurb",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.75, 7.6, 7.6),
		CFrame = cf * CFrame.new(0, 0.35, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = P.white,
	})
	part(parent, {
		Name = "BedSoil",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(0.45, 6.5, 6.5),
		CFrame = cf * CFrame.new(0, 0.65, 0) * CFrame.Angles(0, 0, math.rad(90)),
		Color = Color3.fromRGB(108, 72, 46),
		CanCollide = false,
	})
	for j = 1, 5 do
		local a = (j - 1) / 5 * math.pi * 2
		local r = if j == 1 then 0 else 1.85
		local sz = if j == 1 then 3.2 else 2.4
		part(parent, {
			Name = "Bush" .. j,
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(sz, sz * 0.75, sz),
			CFrame = cf * CFrame.new(math.cos(a) * r, 1.35, math.sin(a) * r),
			Color = if j % 2 == 0 then Color3.fromRGB(76, 186, 86) else Color3.fromRGB(98, 206, 98),
			Material = Enum.Material.Grass,
			CanCollide = false,
		})
	end
	for j = 1, 7 do
		local a = (j - 1) / 7 * math.pi * 2 + 0.4
		local r = if j == 1 then 0.3 else 1.7 + (j % 2) * 0.7
		part(parent, {
			Name = "Bloom" .. j,
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.15, 0.9, 1.15),
			CFrame = cf * CFrame.new(math.cos(a) * r, 2.05 + (if j == 1 then 0.35 else 0), math.sin(a) * r),
			Color = if j % 2 == 0 then accentCol else flowerCol,
			CanCollide = false,
		})
	end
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
	-- arched doors, classical pilasters, marquee gold lighting, illuminated drum
	-- clerestory windows, and a gold-ribbed observatory dome with lantern cupola.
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
			Size = Vector3.new(chord + 0.1, 1.6, 4.4),
			CFrame = facing(polar(a, R - 0.5, frontH + 0.2), Vector3.zero),
			Color = P.gold,
			Reflectance = 0.14,
		})
		-- Warm neon marquee strip tucked under the golden cornice
		part(hall, {
			Name = "CorniceGlow" .. i,
			Size = Vector3.new(chord + 0.1, 0.35, 0.35),
			CFrame = facing(polar(a, R - 2.35, frontH - 0.65), Vector3.zero),
			Color = Color3.fromRGB(255, 232, 155),
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		-- Decorative rooftop parapet fin above the cornice
		part(hall, {
			Name = "Parapet" .. i,
			Size = Vector3.new(chord - 0.3, 1.8, 1.2),
			CFrame = facing(polar(a, R - 0.4, frontH + 1.8), Vector3.zero),
			Color = P.white,
		})
		part(hall, {
			Name = "Plinth" .. i,
			Size = Vector3.new(chord + 0.1, 1.2, 3.8),
			CFrame = facing(polar(a, R - 0.3, 0.6), Vector3.zero),
			Color = P.white,
		})
	end
	-- Seven grand fluted pilaster columns framing the six arched doors
	for i = 0, 6 do
		local a = 46.8 + i * 14.4
		local pcf = facing(polar(a, R - 1.7, 0), Vector3.zero)
		part(hall, {
			Name = "PilasterBase" .. i,
			Size = Vector3.new(2.6, 2.2, 2.6),
			CFrame = pcf * CFrame.new(0, 1.1, 0),
			Color = P.white,
		})
		part(hall, {
			Name = "PilasterShaft" .. i,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(22.2, 1.8, 1.8),
			CFrame = pcf * CFrame.new(0, 13.0, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Color = P.hall,
		})
		part(hall, {
			Name = "PilasterCap" .. i,
			Size = Vector3.new(2.8, 1.4, 2.8),
			CFrame = pcf * CFrame.new(0, 24.6, 0),
			Color = P.gold,
			Reflectance = 0.14,
		})
		part(hall, {
			Name = "PilasterFinial" .. i,
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.6, 1.6, 1.6),
			CFrame = pcf * CFrame.new(0, 28.4, 0.8),
			Color = P.gold,
			Reflectance = 0.18,
			CanCollide = false,
		})
		part(hall, {
			Name = "PilasterPost" .. i,
			Size = Vector3.new(1.1, 1.8, 1.1),
			CFrame = pcf * CFrame.new(0, 27.1, 0.8),
			Color = P.white,
		})
		-- Warm golden lantern sconce mounted halfway up each pilaster
		part(hall, {
			Name = "SconceBracket" .. i,
			Size = Vector3.new(0.7, 0.7, 1.1),
			CFrame = pcf * CFrame.new(0, 11.5, -1.1),
			Color = P.gold,
			CanCollide = false,
		})
		part(hall, {
			Name = "SconceGlobe" .. i,
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.3, 1.3, 1.3),
			CFrame = pcf * CFrame.new(0, 12.2, -1.45),
			Color = Color3.fromRGB(255, 238, 178),
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
	end

	local drumCentre = polar(90, R + 52, 0)
	disc(hall, "Drum", CFrame.new(drumCentre + Vector3.new(0, 20, 0)), LobbyBuilder.DrumRadius, 40, P.hall)
	-- Illuminated clerestory windows + gold pilasters encircling the observatory drum
	for i = 0, 15 do
		local a = i * (360 / 16)
		local wPos = drumCentre + polar(a, LobbyBuilder.DrumRadius - 0.1, 31)
		local wCF = facing(wPos, drumCentre + Vector3.new(0, 31, 0)) * CFrame.Angles(0, math.pi, 0)
		part(hall, {
			Name = "DrumFrame" .. i,
			Size = Vector3.new(6.2, 9.2, 1.4),
			CFrame = wCF,
			Color = P.white,
		})
		part(hall, {
			Name = "DrumGlass" .. i,
			Size = Vector3.new(4.8, 7.6, 0.8),
			CFrame = wCF * CFrame.new(0, 0, -0.55),
			Color = Color3.fromRGB(165, 232, 255),
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		part(hall, {
			Name = "DrumSill" .. i,
			Size = Vector3.new(7.2, 1.1, 2.2),
			CFrame = wCF * CFrame.new(0, -4.8, -0.3),
			Color = P.gold,
		})
	end
	part(hall, {
		Name = "Dome",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(96, 96, 96),
		CFrame = CFrame.new(drumCentre + Vector3.new(0, 40, 0)),
		Color = P.dome,
		Reflectance = 0.16,
	})
	local band = Meshes.ring(48.6, 2.6)
	band.Name = "DomeBand"
	band.Color = P.gold
	band.Material = Enum.Material.SmoothPlastic
	band.Reflectance = 0.18
	band.CFrame = CFrame.new(drumCentre + Vector3.new(0, 40.6, 0))
	band.Parent = hall
	-- 12 gleaming gold meridian ribs arcing up the navy observatory dome
	for i = 0, 11 do
		local a = math.rad(i * 30)
		for seg = 1, 5 do
			local el = math.rad(seg * 15 - 6)
			local r = 48.2 * math.cos(el)
			local y = 40 + 48.2 * math.sin(el)
			local p = drumCentre + Vector3.new(math.cos(a) * r, y, -math.sin(a) * r)
			local cf = CFrame.lookAt(p, drumCentre + Vector3.new(0, 40, 0))
			part(hall, {
				Name = "DomeRib" .. i .. "_" .. seg,
				Size = Vector3.new(1.5, 13.5, 1.4),
				CFrame = cf,
				Color = P.gold,
				Reflectance = 0.16,
				CanCollide = false,
			})
		end
	end
	-- Grand Rooftop Observatory Lantern Cupola & Golden Spire
	disc(hall, "CupolaBase", CFrame.new(drumCentre + Vector3.new(0, 87.6, 0)), 10.5, 3.2, P.white)
	disc(hall, "CupolaTrim", CFrame.new(drumCentre + Vector3.new(0, 89.5, 0)), 11.2, 0.9, P.gold)
	disc(
		hall,
		"CupolaLantern",
		CFrame.new(drumCentre + Vector3.new(0, 93.4, 0)),
		7.6,
		7.2,
		Color3.fromRGB(255, 232, 155),
		Enum.Material.Neon
	)
	for i = 0, 7 do
		local a = i * 45
		local lp = drumCentre + polar(a, 8.6, 93.4)
		part(hall, {
			Name = "CupolaPillar" .. i,
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(7.8, 1.1, 1.1),
			CFrame = CFrame.new(lp) * CFrame.Angles(0, 0, math.rad(90)),
			Color = P.white,
		})
	end
	disc(hall, "CupolaCap", CFrame.new(drumCentre + Vector3.new(0, 97.6, 0)), 9.6, 1.6, P.gold)
	part(hall, {
		Name = "CupolaDome",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(14, 14, 14),
		CFrame = CFrame.new(drumCentre + Vector3.new(0, 98.4, 0)),
		Color = P.dome,
		Reflectance = 0.18,
	})
	part(hall, {
		Name = "DomeSpire",
		Shape = Enum.PartType.Cylinder,
		Size = Vector3.new(10, 1.1, 1.1),
		CFrame = CFrame.new(drumCentre + Vector3.new(0, 108.5, 0)) * CFrame.Angles(0, 0, math.rad(90)),
		Color = P.gold,
		Reflectance = 0.22,
	})
	part(hall, {
		Name = "DomeTop",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(3.6, 3.6, 3.6),
		CFrame = CFrame.new(drumCentre + Vector3.new(0, 114.2, 0)),
		Color = Color3.fromRGB(255, 234, 145),
		Material = Enum.Material.Neon,
		CanCollide = false,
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

	-- The Core sculpture on its fountain in the middle (the landmark), accented
	-- with four cardinal golden fountain spouts and glowing aqua basin lights.
	Meshes.place("Fountain", model, CFrame.new(0, 0, 0))
	local solid = disc(model, "FountainSolid", CFrame.new(0, 0.75, 0), 14.4, 1.5, P.white)
	solid.Transparency = 1
	local fountainAcc = Instance.new("Folder")
	fountainAcc.Name = "FountainAccents"
	fountainAcc.Parent = model
	local waterGlow = Meshes.ring(13.3, 0.25)
	waterGlow.Name = "FountainGlowRim"
	waterGlow.Color = Color3.fromRGB(90, 240, 255)
	waterGlow.Material = Enum.Material.Neon
	waterGlow.CFrame = CFrame.new(0, 1.35, 0)
	waterGlow.Parent = fountainAcc
	for i = 0, 3 do
		local a = i * 90 + 45
		local scf = facing(polar(a, 13.7, 0), Vector3.zero)
		part(fountainAcc, {
			Name = "SpoutPillar" .. i,
			Size = Vector3.new(2.2, 2.6, 2.2),
			CFrame = scf * CFrame.new(0, 1.3, 0),
			Color = P.white,
		})
		part(fountainAcc, {
			Name = "SpoutCap" .. i,
			Size = Vector3.new(2.5, 0.45, 2.5),
			CFrame = scf * CFrame.new(0, 2.75, 0),
			Color = P.gold,
			Reflectance = 0.16,
		})
		part(fountainAcc, {
			Name = "SpoutOrb" .. i,
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.25, 1.25, 1.25),
			CFrame = scf * CFrame.new(0, 3.45, 0),
			Color = Color3.fromRGB(255, 232, 150),
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
	end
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

	-- Kiosks round the sculpture, each under its own parasol with a glowing accent
	-- ring under the canopy; none between the spawn (south) and the hall.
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
		-- Crisp glowing accent strip along the kiosk counter front
		part(model, {
			Name = k.name .. "Accent",
			Size = Vector3.new(6.8, 0.25, 0.25),
			CFrame = cf * CFrame.new(0, 3.25, -2.18),
			Color = k.colour,
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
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

	-- Sunlit conservatory garden: varied emerald & cherry-blossom trees, ornate
	-- lantern posts, festive garden pergolas, colorful flowerbeds, and cozy benches.
	local decor = Instance.new("Folder")
	decor.Name = "PlazaDecor"
	decor.Parent = model

	-- Topiary trees in white pots round the edge (clear of hall, showcase & spawn vista)
	local CROWN_PAL = {
		Color3.fromRGB(96, 206, 98),
		Color3.fromRGB(124, 224, 112),
		Color3.fromRGB(255, 162, 206), -- cherry blossom accent!
		Color3.fromRGB(82, 192, 108),
	}
	for i = 0, 27 do
		local a = i * (360 / 28) + 6
		if (a < 40 or a > 140) and not (a > 235 and a < 355) then
			local tcf = CFrame.new(polar(a, 66.5, 0)) * CFrame.Angles(0, math.rad(i * 47), 0)
			local tp = Meshes.place("Tree", model, tcf)
			tp.Crown.Color = CROWN_PAL[(i % #CROWN_PAL) + 1]
			part(model, {
				Name = "TreeSolid",
				Shape = Enum.PartType.Cylinder,
				Size = Vector3.new(2.5, 4.6, 4.6),
				CFrame = tcf * CFrame.new(0, 1.25, 0) * CFrame.Angles(0, 0, math.rad(90)),
				Transparency = 1,
			})
		end
	end

	-- Outer cherry-blossom & emerald grove tucked along the grass belt (r = 76)
	for i = 0, 19 do
		local a = i * 18 + 9
		if a < 41 or a > 139 then
			local tcf = CFrame.new(polar(a, 76.5, 0)) * CFrame.Angles(0, math.rad(i * 73), 0)
			local tp = Meshes.place("Tree", decor, tcf, 1.25)
			tp.Crown.Color = if i % 3 == 0 then Color3.fromRGB(255, 148, 202) else CROWN_PAL[(i % 2) + 1]
		end
	end

	-- 14 Ornate Golden-Hour Lamp Posts around the plaza rim (r = 68.8)
	local lampIdx = 0
	for i = 0, 17 do
		local a = i * 20 + 10
		if a < 42 or a > 138 then
			lampIdx += 1
			lampPost(decor, facing(polar(a, 68.8, 0), Vector3.zero), lampIdx % 2 == 0)
		end
	end

	-- 5 Festive Conservatory Pergola Arches framing the outer garden belt (r = 74)
	for idx, spec in
		{
			{ a = 178, col = P.coral },
			{ a = 212, col = P.teal },
			{ a = 248, col = P.gold },
			{ a = 292, col = P.violet },
			{ a = 12, col = Color3.fromRGB(255, 118, 208) },
		}
	do
		local _ = idx
		gardenArch(decor, facing(polar(spec.a, 74.5, 0), Vector3.zero), spec.col)
	end

	-- Colorful Flowerbeds in the lush grass ring (r = 75)
	local FLOWER_COLS = {
		{ P.coral, P.gold },
		{ Color3.fromRGB(255, 107, 213), Color3.fromRGB(255, 224, 120) },
		{ P.violet, Color3.fromRGB(120, 220, 255) },
		{ P.gold, P.coral },
	}
	for i = 0, 15 do
		local a = i * 22.5 + 3
		if a < 40 or a > 140 then
			local fc = FLOWER_COLS[(i % #FLOWER_COLS) + 1]
			flowerBed(decor, facing(polar(a, 75.2, 0), Vector3.zero), fc[1], fc[2])
		end
	end

	-- 4 Cozy Curved Plaza Benches tucked in scenic outer-plaza bays (r = 58.5)
	for _, a in { 174, 214, 245, 4 } do
		bench(decor, facing(polar(a, 58.5, 0), Vector3.zero))
	end

	-- The plaza's edge: a ring of clipped hedges punctuated by marble garden piers
	-- with gold finials (and invisible wall over them so nobody leaves the grounds).
	local hedges = Instance.new("Folder")
	hedges.Name = "Hedges"
	hedges.Parent = model
	local HR = LobbyBuilder.HedgeRadius
	local hn = 60
	local hchord = 2 * HR * math.sin(math.pi / hn) + 0.4
	for i = 0, hn - 1 do
		local a = (i + 0.5) / hn * 360
		if a < 43 or a > 137 then
			local hcf = facing(polar(a, HR, 0), Vector3.zero)
			local hedge = Meshes.round(Vector3.new(hchord, 3.2, 3), true)
			hedge.Name = "Hedge"
			hedge.Color = Color3.fromRGB(64, 168, 78)
			hedge.Material = Enum.Material.Grass
			hedge.CFrame = hcf * CFrame.new(0, 1.6, 0)
			hedge.CanCollide = true
			hedge.Parent = hedges
			if i % 5 == 0 then
				part(hedges, {
					Name = "GardenPier" .. i,
					Size = Vector3.new(2.4, 5.2, 2.4),
					CFrame = hcf * CFrame.new(0, 2.6, 0),
					Color = P.white,
				})
				part(hedges, {
					Name = "PierCap" .. i,
					Size = Vector3.new(2.8, 0.5, 2.8),
					CFrame = hcf * CFrame.new(0, 5.45, 0),
					Color = P.gold,
				})
				part(hedges, {
					Name = "PierFinial" .. i,
					Shape = Enum.PartType.Ball,
					Size = Vector3.new(1.4, 1.4, 1.4),
					CFrame = hcf * CFrame.new(0, 6.3, 0),
					Color = P.gold,
					Reflectance = 0.16,
					CanCollide = false,
				})
			end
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

	-- A rich multi-layered horizon vista: lush rolling green hills in the
	-- midground and soaring sunlit pastel-lavender mountain peaks in the distance.
	for i = 0, 13 do
		local a = i * (360 / 14) + 11
		local dist = 420 + (i * 53) % 160
		local w = 260 + (i * 71) % 160
		local h = 38 + (i * 29) % 46
		local hill = Meshes.piece("Hill", "Hill", Vector3.new(w, h, w * 0.8))
		hill.Name = "Hill"
		hill.CFrame = CFrame.new(polar(a, dist, h / 2 - 2)) * CFrame.Angles(0, math.rad(a), 0)
		hill.Color = if i % 2 == 0 then Color3.fromRGB(112, 198, 92) else Color3.fromRGB(92, 182, 82)
		hill.Parent = model
	end
	for i = 0, 11 do
		local a = i * 30 + 5
		local dist = 680 + (i * 67) % 140
		local w = 320 + (i * 83) % 180
		local h = 110 + (i * 41) % 95
		local peak = Meshes.piece("Hill", "Hill", Vector3.new(w, h, w * 0.7))
		peak.Name = "DistantPeak" .. i
		peak.CFrame = CFrame.new(polar(a, dist, h / 2 - 4)) * CFrame.Angles(0, math.rad(a + 20), 0)
		peak.Color = if i % 2 == 0 then Color3.fromRGB(122, 152, 206) else Color3.fromRGB(142, 162, 214)
		peak.Material = Enum.Material.SmoothPlastic
		peak.Parent = model
	end

	local spawn = Instance.new("SpawnLocation")
	spawn.Name = "Spawn"
	spawn.Anchored = true
	spawn.Size = Vector3.new(10, 1, 10)
	spawn.CFrame = CFrame.new(polar(270, 50, -0.2)) -- (top at 0.3, the pad's top)
	spawn.Color = P.teal
	spawn.Material = Enum.Material.SmoothPlastic
	spawn.Transparency = 1
	-- Grand Welcome Spawn Medallion: stepped marble collar, glowing teal accent
	-- ring, gold rim, and twin welcoming entrance lantern bollards.
	local padAt = polar(270, 50, 0)
	disc(model, "SpawnStep", CFrame.new(padAt + Vector3.new(0, 0.11, 0)), 7.6, 0.16, P.white)
	disc(model, "SpawnPad", CFrame.new(padAt + Vector3.new(0, 0.15, 0)), 6, 0.3, P.teal)
	local rim = Meshes.ring(6.05, 0.48)
	rim.Name = "SpawnRim"
	rim.Color = Color3.fromRGB(255, 196, 40)
	rim.CFrame = CFrame.new(padAt + Vector3.new(0, 0.22, 0))
	rim.Parent = model
	local glowRim = Meshes.ring(5.05, 0.18)
	glowRim.Name = "SpawnGlowRim"
	glowRim.Color = Color3.fromRGB(115, 250, 245)
	glowRim.Material = Enum.Material.Neon
	glowRim.CFrame = CFrame.new(padAt + Vector3.new(0, 0.32, 0))
	glowRim.Parent = model
	for _, sx in { -8.6, 8.6 } do
		local bcf = CFrame.new(padAt + Vector3.new(sx, 0, 0))
		part(decor, {
			Name = "SpawnBollard",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(3.4, 1.4, 1.4),
			CFrame = bcf * CFrame.new(0, 1.7, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Color = P.white,
		})
		part(decor, {
			Name = "SpawnBollardCap",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.4, 1.65, 1.65),
			CFrame = bcf * CFrame.new(0, 3.5, 0) * CFrame.Angles(0, 0, math.rad(90)),
			Color = P.gold,
		})
		part(decor, {
			Name = "SpawnBollardOrb",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.35, 1.35, 1.35),
			CFrame = bcf * CFrame.new(0, 4.3, 0),
			Color = Color3.fromRGB(115, 250, 245),
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
	end
	spawn.Neutral = true
	spawn.Duration = 0
	spawn.Parent = model

	model.Parent = parent
	LobbyBuilder.previewStage(model)
	return { model = model, spawn = spawn, pads = pads, kiosks = kiosks, stands = stands, boards = boards }
end

LobbyBuilder.BoardAngles = { wins = 39, daily = 141 }
LobbyBuilder.BoardRadius = 54

-- A leaderboard on two posts: a navy face (BoardFace, attributes Board and
-- Title) in a frame of its colour.
-- The aura preview stage (client/AuraStage): a round floor in a ring of
-- starfield panels, far from the lobby and the chambers. Nobody walks there;
-- only the camera visits.
function LobbyBuilder.previewStage(parent: Instance): Folder
	local A = Config.AuraStage
	local at = Vector3.new(A.X, A.Y, A.Z)
	local folder = Instance.new("Folder")
	folder.Name = "AuraPreview"
	folder.Parent = parent
	disc(
		folder,
		"StageFloor",
		CFrame.new(at - Vector3.new(0, 0.5, 0)),
		A.FloorRadius + 1,
		1,
		Color3.fromRGB(34, 16, 92)
	)
	local art = disc(folder, "StageArt", CFrame.new(at + Vector3.new(0, 0.005, 0)), A.FloorRadius, 0.17, P.violet)
	art.CanCollide = false
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Right -- (the cylinder's top end)
	decal.Texture = "rbxassetid://" .. TexIds.stg_floor
	decal.Parent = art
	-- the backdrop: panels in a full circle (VIEW circles the camera), each
	-- with the starfield facing in, lined up so it runs on round the ring
	local n = 32
	local R, H = A.BackdropRadius, A.BackdropHeight
	local w = 2 * R * math.sin(math.pi / n) + 0.3
	for i = 0, n - 1 do
		local a = (i + 0.5) / n * math.pi * 2
		local pos = at + Vector3.new(math.cos(a) * R, H / 2 - 1, math.sin(a) * R)
		local panel = part(folder, {
			Name = "Backdrop",
			Size = Vector3.new(w, H, 1),
			CFrame = CFrame.lookAt(pos, Vector3.new(at.X, pos.Y, at.Z)),
			Color = Color3.fromRGB(20, 10, 56),
			CastShadow = false,
		})
		local tex = Instance.new("Texture")
		tex.Face = Enum.NormalId.Front
		tex.Texture = "rbxassetid://" .. TexIds.stg_stars
		tex.StudsPerTileU = H
		tex.StudsPerTileV = H
		tex.OffsetStudsU = (i * (w - 0.3)) % H
		tex.Parent = panel
	end
	-- a warm key light on whoever stands in the middle
	local lamp = part(folder, {
		Name = "StageLamp",
		Size = Vector3.new(1, 1, 1),
		CFrame = CFrame.new(at + Vector3.new(0, 14, -12)),
		Transparency = 1,
		CanCollide = false,
	})
	local light = Instance.new("PointLight")
	light.Brightness = 1.2
	light.Range = 30
	light.Color = Color3.fromRGB(255, 236, 214)
	light.Parent = lamp
	for _, d in folder:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanQuery = false
		end
	end
	return folder
end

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
-- The showcase (owner, 13 Dec: "maybe you can have a list of the 3 coolest
-- auras displayed and link it to the purchases?"): the three top-tier auras
-- on stands between the CRATES and WORD BOOK kiosks, the best in the middle,
-- under a TOP AURAS board. Each stand's prompt opens the AURAS tab on it:
-- your own avatar wearing it on the preview stage, with the crate to roll.
LobbyBuilder.ShowcaseCount = 3
LobbyBuilder.ShowcaseAngles = { 330, 345, 315 } -- best first: middle, then either side

-- The gallery: { aura id, sign } for the showcase's auras, best first.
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
	for i = 1, LobbyBuilder.ShowcaseCount do
		local item = list[i]
		table.insert(LobbyBuilder.Gallery, { item.id, string.upper(item.name) .. " · " .. string.upper(item.rarity) })
	end
end

-- The angle of stand `i` (1-based).
function LobbyBuilder.standAngle(i: number): number
	return LobbyBuilder.ShowcaseAngles[i] or (LobbyBuilder.ShowcaseAngles[1] + 15 * i)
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
		local best = i == 1
		local cf = facing(polar(angle, LobbyBuilder.StandRadius, 0), Vector3.zero)
		local lift = if best then 1.6 else 1.0
		local plinth = Meshes.round(Vector3.new(8, lift, 8), true)
		plinth.Name = "StandPlinth"
		plinth.Color = if best then Color3.fromRGB(255, 196, 40) else P.violet
		plinth.CFrame = cf * CFrame.new(0, lift / 2, 0)
		plinth.Parent = folder
		-- the prompt (client WorldArt): PREVIEW & ROLL opens the AURAS tab on it
		plinth:SetAttribute("Showcase", entry[1])
		local m = LobbyBuilder.mannequin(folder, cf * CFrame.new(0, lift, 0))
		m:SetAttribute("Aura", entry[1])
		m:SetAttribute("AuraStand", true)
		-- the sign: a board leaning at the plinth's front edge, its name
		-- printed on its face by the client (WorldArt, from StandSign); not solid
		local sign = Meshes.round(Vector3.new(7.6, 2, 0.25), true)
		sign.Name = "StandSign"
		sign.Color = Color3.fromRGB(42, 15, 92)
		sign.CFrame = cf * CFrame.new(0, lift + 0.55, -4.3) * CFrame.Angles(math.rad(-14), 0, 0)
		sign.CanCollide = false
		sign.CanQuery = false
		sign.Parent = folder
		sign:SetAttribute("StandSign", entry[2])
		table.insert(out, m)
	end
	-- the TOP AURAS board behind the middle stand, framed by an illuminated
	-- golden showtime stage arch and velvet-purple gallery dais!
	local mid = facing(polar(LobbyBuilder.standAngle(1), LobbyBuilder.StandRadius + 7, 0), Vector3.zero)
	local dais = Meshes.round(Vector3.new(28, 0.36, 15), true)
	dais.Name = "ShowcaseDais"
	dais.Color = Color3.fromRGB(54, 24, 126)
	dais.CFrame = mid * CFrame.new(0, 0.18, -6.5)
	dais.Parent = folder
	local daisTrim = Meshes.round(Vector3.new(28.6, 0.2, 15.6), true)
	daisTrim.Name = "ShowcaseDaisTrim"
	daisTrim.Color = Color3.fromRGB(255, 196, 40)
	daisTrim.CFrame = mid * CFrame.new(0, 0.1, -6.5)
	daisTrim.Parent = folder
	for _, x in { -9.4, 9.4 } do
		local post = Meshes.round(Vector3.new(0.95, 15, 0.95), true)
		post.Name = "ShowcasePost"
		post.Color = Color3.fromRGB(255, 196, 40)
		post.CFrame = mid * CFrame.new(x, 7.5, 0)
		post.Parent = folder
		part(folder, {
			Name = "ShowcasePostOrb",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(1.75, 1.75, 1.75),
			CFrame = mid * CFrame.new(x, 15.6, 0),
			Color = Color3.fromRGB(255, 224, 120),
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
	end
	part(folder, {
		Name = "ShowcaseArchGlow",
		Size = Vector3.new(18.6, 0.4, 0.4),
		CFrame = mid * CFrame.new(0, 14.55, 0),
		Color = Color3.fromRGB(255, 212, 72),
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	local head = Meshes.round(Vector3.new(18.2, 3.3, 0.55), true)
	head.Name = "ShowcaseSign"
	head.Color = Color3.fromRGB(42, 15, 92)
	head.CFrame = mid * CFrame.new(0, 12.6, 0)
	head.CanCollide = false
	head.Parent = folder
	head:SetAttribute("StandSign", "TOP AURAS · PREVIEW & ROLL")
	return out
end

return LobbyBuilder
