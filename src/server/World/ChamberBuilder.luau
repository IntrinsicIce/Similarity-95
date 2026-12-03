--!strict
-- Builds a chamber for one game (build prompt 10.1) in its own slot, far from
-- the lobby and other chambers, with exactly as many podiums as players.
-- The Showtime look (owner's pick, concept C): a candy-bright show room.
-- Sculpted shells (dome, upper wall, gallery), the Core (a faceted gem in
-- three gold gimbal rings with light segments), lectern meshes, perfect
-- light rings in the floor, a pink tube balustrade, marquee bulbs round the
-- gallery and the ring display, a light-tunnel entrance, and lift shafts that
-- rise with the setter. The client draws the ring display, the latest-clue
-- billboard and nameplates on these parts, and animates the Core.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: any)
local Palette = require(Shared:WaitForChild("Palette") :: any)
local Meshes = require(Shared:WaitForChild("Meshes") :: any)
local TexIds = require(Shared:WaitForChild("TexIds") :: any)

local ChamberBuilder = {}

local C = Config.Chamber
ChamberBuilder.CoreSegments = 24 -- light segments on each gimbal ring
ChamberBuilder.BulbSpacing = 2.1 -- studs between marquee bulbs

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

-- A vertical disc (cylinder lying on its side so its axis points up).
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

-- A sculpted piece with props, parented.
local function mesh(parent: Instance, piece: BasePart, props: { [string]: any }): BasePart
	for k, v in props do
		(piece :: any)[k] = v
	end
	piece.Parent = parent
	return piece
end

-- A perfect flat light ring (a torus mesh) of radius r at height y.
local function lightRing(
	parent: Instance,
	name: string,
	origin: CFrame,
	r: number,
	y: number,
	color: Color3,
	height: number?,
	neon: boolean?
): BasePart
	return mesh(parent, Meshes.ring(r, height), {
		Name = name,
		CFrame = origin * CFrame.new(0, y, 0),
		Color = color,
		Material = if neon == false then Enum.Material.SmoothPlastic else Enum.Material.Neon,
	})
end

local function polar(angleDeg: number, r: number, y: number): Vector3
	local a = math.rad(angleDeg)
	return Vector3.new(math.cos(a) * r, y, -math.sin(a) * r)
end

-- At a point, facing the centre.
local function faceCentre(origin: CFrame, pos: Vector3): CFrame
	local world = origin * CFrame.new(pos)
	local centre = origin * CFrame.new(0, pos.Y, 0)
	return CFrame.lookAt(world.Position, centre.Position)
end

-- A row of marquee bulbs round a circle.
local function bulbs(parent: Instance, name: string, origin: CFrame, r: number, y: number, size: number, color: Color3)
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	local n = math.floor(2 * math.pi * r / ChamberBuilder.BulbSpacing)
	for i = 0, n - 1 do
		part(folder, {
			Name = "Bulb",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(size, size, size),
			CFrame = origin * CFrame.new(polar((i + 0.5) / n * 360, r, y)),
			Color = color,
			Material = Enum.Material.Neon,
			CanCollide = false,
			CanQuery = false,
			CastShadow = false,
		})
	end
	return folder
end

export type Podium = {
	index: number,
	angle: number,
	stand: CFrame, -- where the player stands (feet), facing the Core
	lift: BasePart,
	lectern: BasePart,
	plate: BasePart,
	strip: BasePart,
	lamp: BasePart,
	folder: Folder,
}

export type Chamber = {
	model: Model,
	origin: CFrame,
	podiums: { Podium },
	core: BasePart, -- the Core's centre (invisible anchor for light and billboard)
	gem: BasePart,
	heart: BasePart,
	coreRings: { BasePart },
	coreLights: { { BasePart } }, -- each ring's light segments (RingLocal attribute)
	display: { BasePart },
	gallerySpawn: CFrame,
	door: CFrame,
}

function ChamberBuilder.podiumAngles(n: number): { number }
	local out = {}
	local step = 360 / n
	for i = 0, n - 1 do
		table.insert(out, 7.5 + i * step)
	end
	return out
end

-- The gimbal rings' resting tilts (the client spins them from here).
ChamberBuilder.RingTilts = {
	CFrame.Angles(math.rad(62), 0, 0),
	CFrame.Angles(0, 0, math.rad(58)),
	CFrame.Angles(math.rad(12), 0, math.rad(-10)),
}

function ChamberBuilder.build(parent: Instance, origin: CFrame, players: number, name: string?): Chamber
	local model = Instance.new("Model")
	model.Name = name or "Chamber"
	local P = Palette.Showtime

	-- Floor: a solid disc, the painted floor on a thin opaque slab on top
	-- (a decal on a see-through sheet was sorted with the effects and drawn
	-- over them), four light rings.
	disc(model, "Floor", origin * CFrame.new(0, -0.5, 0), C.FloorRadius + 0.5, 1, P.floorBase)
	local art = disc(model, "FloorArt", origin * CFrame.new(0, 0.005, 0), C.FloorRadius, 0.1, P.floorBase)
	art.CanCollide = false
	art.CanQuery = false
	local decal = Instance.new("Decal")
	decal.Face = Enum.NormalId.Right -- (the cylinder's top end)
	decal.Texture = "rbxassetid://" .. TexIds.chamber_floor
	decal.Parent = art
	for i, r in C.FloorRings do
		lightRing(model, "FloorRing" .. i, origin, r, 0.08, P.rings[(i - 1) % #P.rings + 1], 0.06)
	end

	-- The dais, with a gold light edge.
	disc(model, "Dais", origin * CFrame.new(0, C.DaisHeight / 2, 0), C.DaisRadius, C.DaisHeight, P.dais)
	disc(model, "DaisTop", origin * CFrame.new(0, C.DaisHeight + 0.04, 0), C.DaisRadius - 0.9, 0.08, P.daisTop)
	lightRing(model, "DaisEdge", origin, C.DaisRadius + 0.05, C.DaisHeight - 0.05, P.trim, 0.3)

	-- Lower wall: 24 rounded candy panels with white seams and two light
	-- lines across each; one panel left open for the entrance.
	local podiumAngles = ChamberBuilder.podiumAngles(players)
	local doorAngle = 7.5 + math.round((360 / players) / 2 / 15) * 15
	local walls = Instance.new("Folder")
	walls.Name = "Walls"
	walls.Parent = model
	local step = 360 / C.Panels
	local chord = 2 * C.FloorRadius * math.sin(math.rad(step / 2))
	for i = 0, C.Panels - 1 do
		local centre = i * step + step / 2
		local isDoor = math.abs(((centre - doorAngle + 540) % 360) - 180) < 0.1
		if not isDoor then
			mesh(walls, Meshes.round(Vector3.new(chord - 0.4, C.WallHeight - 0.4, 0.9)), {
				Name = "Panel" .. i,
				CFrame = faceCentre(origin, polar(centre, C.FloorRadius + 0.45, C.WallHeight / 2)),
				Color = P.panels[i % #P.panels + 1],
				Reflectance = 0.08,
				CanCollide = true,
			})
			for _, y in { C.WallHeight / 3, C.WallHeight * 2 / 3 } do
				part(walls, {
					Name = "Line" .. i,
					Size = Vector3.new(chord - 1.2, 0.12, 0.12),
					CFrame = faceCentre(origin, polar(centre, C.FloorRadius - 0.05, y)),
					Color = P.seam,
					Material = Enum.Material.Neon,
					CanCollide = false,
					CanQuery = false,
					CastShadow = false,
				})
			end
		end
		part(walls, {
			Name = "Seam" .. i,
			Size = Vector3.new(0.28, C.WallHeight, 0.28),
			CFrame = faceCentre(origin, polar(i * step, C.FloorRadius - 0.05, C.WallHeight / 2)),
			Color = P.seam,
			Material = Enum.Material.Neon,
			CanCollide = false,
			CanQuery = false,
			CastShadow = false,
		})
	end

	-- The grand entrance (10 wide, 16 high): a white frame round a tunnel of
	-- light frames, and an invisible door so nobody walks out.
	local doorCF = faceCentre(origin, polar(doorAngle, C.FloorRadius, C.DoorHeight / 2))
	for _, x in { -5.9, 5.9 } do
		mesh(model, Meshes.round(Vector3.new(1.8, C.DoorHeight + 1.6, 2.2), true), {
			Name = "DoorPost",
			CFrame = doorCF * CFrame.new(x, 0.8, 0.2),
			Color = P.trimSolid,
			CanCollide = true,
		})
	end
	mesh(model, Meshes.round(Vector3.new(13.6, 1.8, 2.2), true), {
		Name = "DoorLintel",
		CFrame = doorCF * CFrame.new(0, C.DoorHeight / 2 + 0.9, 0.2),
		Color = P.trimSolid,
	})
	local tunnel = Instance.new("Folder")
	tunnel.Name = "Tunnel"
	tunnel.Parent = model
	local depth = 9
	for _, side in { -1, 1 } do
		part(tunnel, {
			Name = "TunnelSide",
			Size = Vector3.new(0.4, C.DoorHeight, depth),
			CFrame = doorCF * CFrame.new(side * (C.DoorWidth / 2 + 0.2), 0, depth / 2 + 0.6),
			Color = P.tunnel,
		})
	end
	part(tunnel, {
		Name = "TunnelTop",
		Size = Vector3.new(C.DoorWidth + 0.8, 0.4, depth),
		CFrame = doorCF * CFrame.new(0, C.DoorHeight / 2 + 0.2, depth / 2 + 0.6),
		Color = P.tunnel,
	})
	part(tunnel, {
		Name = "TunnelFloor",
		Size = Vector3.new(C.DoorWidth + 0.8, 0.4, depth),
		CFrame = doorCF * CFrame.new(0, -C.DoorHeight / 2 - 0.2, depth / 2 + 0.6),
		Color = P.tunnel,
	})
	part(tunnel, {
		Name = "TunnelEnd",
		Size = Vector3.new(C.DoorWidth + 0.4, C.DoorHeight - 0.2, 0.4),
		CFrame = doorCF * CFrame.new(0, -0.1, depth + 0.8),
		Color = P.tunnelEnd,
	})
	for k = 1, 6 do
		local z = 0.9 + k * 1.25
		local s = 1 - k * 0.075
		local w, h = (C.DoorWidth - 0.4) * s, (C.DoorHeight - 0.4) * s
		local t = 0.1 + k * 0.12
		local yOff = -(C.DoorHeight - h) / 2 -- frames share the floor line
		for _, bar in
			{
				{ Vector3.new(w, 0.16, 0.16), Vector3.new(0, yOff + h / 2, z) },
				{ Vector3.new(w, 0.16, 0.16), Vector3.new(0, yOff - h / 2, z) },
				{ Vector3.new(0.16, h, 0.16), Vector3.new(-w / 2, yOff, z) },
				{ Vector3.new(0.16, h, 0.16), Vector3.new(w / 2, yOff, z) },
			}
		do
			part(tunnel, {
				Name = "TunnelFrame",
				Size = bar[1],
				CFrame = doorCF * CFrame.new(bar[2]),
				Color = P.seam,
				Material = Enum.Material.Neon,
				Transparency = t,
				CanCollide = false,
				CanQuery = false,
				CastShadow = false,
			})
		end
	end
	part(model, {
		Name = "Door",
		Size = Vector3.new(C.DoorWidth, C.DoorHeight, 0.4),
		CFrame = doorCF * CFrame.new(0, 0, 0.6),
		Transparency = 1,
		CanCollide = true,
	})

	-- The shell: upper wall, gallery deck with its underside and front, the
	-- dome with its light arcs (sculpted, one piece each).
	local shell = Meshes.place("Chamber", model, origin)
	for _, p in shell do
		p.CanCollide = false
	end
	-- The gallery's walkable floor and outer wall (invisible, solid).
	local gallery = Instance.new("Folder")
	gallery.Name = "Gallery"
	gallery.Parent = model
	local gdepth = C.FloorRadius - C.GalleryInner
	local gn = 48
	local gchord = 2 * (C.GalleryInner + gdepth / 2) * math.sin(math.pi / gn) + 0.6
	for i = 0, gn - 1 do
		local a = (i + 0.5) / gn * 360
		part(gallery, {
			Name = "DeckSolid" .. i,
			Size = Vector3.new(gchord, 1.2, gdepth),
			CFrame = faceCentre(origin, polar(a, C.GalleryInner + gdepth / 2, C.GalleryHeight - 0.6)),
			Transparency = 1,
		})
		part(gallery, {
			Name = "Glass" .. i,
			Size = Vector3.new(2 * C.GalleryInner * math.sin(math.pi / gn) + 0.05, C.BalustradeHeight - 0.4, 0.15),
			CFrame = faceCentre(origin, polar(a, C.GalleryInner, C.GalleryHeight + (C.BalustradeHeight - 0.4) / 2)),
			Color = P.glass,
			Material = Enum.Material.Glass,
			Transparency = 0.75,
			CastShadow = false,
		})
		-- an invisible barrier over the glass: a jump (about 7 studs) clears
		-- the balustrade, and spectators must never drop into the game
		part(gallery, {
			Name = "Barrier" .. i,
			Size = Vector3.new(2 * C.GalleryInner * math.sin(math.pi / gn) + 0.3, 12, 0.4),
			CFrame = faceCentre(origin, polar(a, C.GalleryInner + 0.1, C.GalleryHeight + C.BalustradeHeight + 5.6)),
			Transparency = 1,
			CanQuery = false,
		})
		-- the balustrade's posts with gold collars
		local postPos = polar(i / gn * 360, C.GalleryInner, C.GalleryHeight + C.BalustradeHeight / 2)
		part(gallery, {
			Name = "Post",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(C.BalustradeHeight, 0.5, 0.5),
			CFrame = origin * CFrame.new(postPos) * CFrame.Angles(0, 0, math.rad(90)),
			Color = P.rail,
			CanCollide = false,
		})
		part(gallery, {
			Name = "Collar",
			Shape = Enum.PartType.Cylinder,
			Size = Vector3.new(0.28, 0.72, 0.72),
			CFrame = origin * CFrame.new(
				polar(i / gn * 360, C.GalleryInner, C.GalleryHeight + C.BalustradeHeight - 0.65)
			) * CFrame.Angles(0, 0, math.rad(90)),
			Color = P.trim,
			Reflectance = 0.15,
			CanCollide = false,
		})
	end
	for i = 0, C.Panels - 1 do
		part(gallery, {
			Name = "OuterWall" .. i,
			Size = Vector3.new(chord, C.DomeLow - C.WallHeight, 1),
			CFrame = faceCentre(origin, polar(i * step + step / 2, C.FloorRadius + 1, (C.WallHeight + C.DomeLow) / 2)),
			Transparency = 1,
		})
	end
	mesh(gallery, Meshes.piece("Shapes", "TorusThin"), {
		Name = "Rail",
		Size = (function()
			local s = (Meshes.data("Shapes") :: any).TorusThin.size
			return Vector3.new(s.X * C.GalleryInner, 0.9, s.Z * C.GalleryInner)
		end)(),
		CFrame = origin * CFrame.new(0, C.GalleryHeight + C.BalustradeHeight, 0),
		Color = P.rail,
		Reflectance = 0.06,
	})
	bulbs(model, "FasciaBulbs", origin, C.GalleryInner - 0.15, C.GalleryHeight - 0.6, 0.5, P.bulbs)

	-- Ring display: 24 flat segments from 29 to 37 (the client draws on them),
	-- framed by marquee bulbs above and below.
	local display = {}
	local dfolder = Instance.new("Folder")
	dfolder.Name = "RingDisplay"
	dfolder.Parent = model
	local dr = C.FloorRadius - 0.8
	local dchord = 2 * dr * math.sin(math.rad(step / 2))
	for i = 0, C.Panels - 1 do
		local centre = i * step + step / 2
		local seg = part(dfolder, {
			Name = "Seg" .. i,
			Size = Vector3.new(dchord + 0.05, C.DisplayHigh - C.DisplayLow, 0.2),
			CFrame = faceCentre(origin, polar(centre, dr, (C.DisplayLow + C.DisplayHigh) / 2)),
			Color = P.displayBg,
			CanCollide = false,
		})
		seg:SetAttribute("Segment", i)
		table.insert(display, seg)
	end
	lightRing(model, "DisplayFrameLow", origin, dr + 0.1, C.DisplayLow - 0.25, P.displayFrame, 0.5, false)
	lightRing(model, "DisplayFrameHigh", origin, dr + 0.1, C.DisplayHigh + 0.25, P.displayFrame, 0.5, false)
	bulbs(model, "DisplayBulbsLow", origin, dr - 0.45, C.DisplayLow - 0.75, 0.6, P.bulbs)
	bulbs(model, "DisplayBulbsHigh", origin, dr - 0.45, C.DisplayHigh + 0.75, 0.6, P.bulbs)

	-- The oculus: a ring of light round the opening, the sky above it.
	lightRing(model, "Oculus", origin, C.OculusRadius, C.DomeHigh, P.oculus, 0.9)
	disc(model, "Sky", origin * CFrame.new(0, C.DomeHigh + 0.7, 0), C.OculusRadius + 1, 0.5, P.sky)

	-- The Core: an invisible anchor at its centre (for the light and the
	-- latest-clue billboard), the gem, its glowing heart and three gold
	-- gimbal rings, each with light segments that fill with the score.
	local coreCF = origin * CFrame.new(0, C.CoreHeight, 0)
	local coreFolder = Instance.new("Folder")
	coreFolder.Name = "CoreAssembly"
	coreFolder.Parent = model
	local core = part(coreFolder, {
		Name = "Core",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(1, 1, 1),
		CFrame = coreCF,
		Transparency = 1,
		CanCollide = false,
		CanQuery = false,
	})
	local cp = Meshes.place("Core", coreFolder, coreCF)
	local coreRings, coreLights = {}, {}
	for i = 1, 3 do
		local ring = cp["Ring" .. i]
		ring.CFrame = coreCF * ChamberBuilder.RingTilts[i]
		ring.Color = P.coreRing
		ring.Reflectance = 0.18
		ring:SetAttribute("CoreRing", i)
		table.insert(coreRings, ring)
		local info = (Meshes.data("Core") :: any)["Ring" .. i]
		local r = info.size.X / 2 - info.size.Y / 2 -- the ring's centre line
		local tube = info.size.Y / 2
		local lights = {}
		local lf = Instance.new("Folder")
		lf.Name = "Ring" .. i .. "Lights"
		lf.Parent = coreFolder
		for s = 0, ChamberBuilder.CoreSegments - 1 do
			local a = (s + 0.5) / ChamberBuilder.CoreSegments * math.pi * 2
			local loc = CFrame.Angles(0, a, 0) * CFrame.new(r + tube * 0.82, 0, 0)
			local seg = part(lf, {
				Name = "Light" .. s,
				Size = Vector3.new(0.22, tube * 1.05, 2 * math.pi * r / ChamberBuilder.CoreSegments * 0.62),
				CFrame = ring.CFrame * loc,
				Color = P.coreSegOff,
				Material = Enum.Material.Neon,
				CanCollide = false,
				CanQuery = false,
				CastShadow = false,
			})
			seg:SetAttribute("RingLocal", loc)
			seg:SetAttribute("Ring", i)
			table.insert(lights, seg)
		end
		table.insert(coreLights, lights)
	end
	local gem, heart = cp.Gem, cp.Heart

	-- Podiums: one per player at radius 25, all facing the centre.
	local podiums = {}
	for i, a in podiumAngles do
		local colour = P.players[(i - 1) % #P.players + 1]
		local pf = Instance.new("Folder")
		pf.Name = "Podium" .. i
		pf.Parent = model
		local centreCF = faceCentre(origin, polar(a, C.PodiumRadius, 0))
		-- (the lift's top stands 0.15 above the floor, clear of the floor art)
		local lift = disc(pf, "Lift", centreCF * CFrame.new(0, C.LiftTop - 0.15, 0), C.LiftRadius, 0.3, P.lift)
		lift:SetAttribute("Podium", i)
		lightRing(pf, "LiftEdge", centreCF, C.LiftRadius, C.LiftTop + 0.04, colour, 0.1)
		-- the shaft below the lift: hidden under the floor, it fills the gap
		-- when the setter's lift rises
		disc(
			pf,
			"Shaft",
			centreCF * CFrame.new(0, -C.SetterRise / 2 - 0.3, 0),
			C.LiftRadius - 0.1,
			C.SetterRise,
			P.lift
		)
		for _, y in { -1.6, -3.4 } do
			lightRing(pf, "ShaftBand", centreCF, C.LiftRadius - 0.05, y, colour, 0.35, false)
		end
		-- the lectern on the inner edge (towards the centre: -Z of centreCF)
		local lcf = centreCF * CFrame.new(0, C.LiftTop, -(C.LiftRadius - 1))
		local lp = Meshes.place("Lectern", pf, lcf)
		lp.Top.Color = colour
		lp.Band.Color = colour
		local lectern = part(pf, {
			Name = "Lectern",
			Size = Vector3.new(3, 3.4, 2),
			CFrame = lcf * CFrame.new(0, 1.7, 0),
			Transparency = 1,
		})
		local plate = part(pf, {
			Name = "Nameplate",
			Size = Vector3.new(2.5, 0.95, 0.04),
			CFrame = lcf * CFrame.new(0, 2.05, -1.12),
			Color = P.plate,
			CanCollide = false,
		})
		local lamp = part(pf, {
			Name = "LockLamp",
			Size = Vector3.new(2.6, 0.16, 0.12),
			CFrame = lcf * CFrame.new(0, 2.84, -1.0),
			Color = P.lampOff,
			Material = Enum.Material.Neon,
			CanCollide = false,
			CanQuery = false,
		})
		-- colour strip in the lower wall behind the podium
		local strip = part(pf, {
			Name = "Strip",
			Size = Vector3.new(1.6, 15.5, 0.3),
			CFrame = faceCentre(origin, polar(a, C.FloorRadius - 0.2, 9)),
			Color = colour,
			Material = Enum.Material.Neon,
			CanCollide = false,
			CanQuery = false,
		})
		-- a spotlight from the gallery so no podium is in the dark
		local spotHolder = part(pf, {
			Name = "SpotHolder",
			Size = Vector3.new(0.5, 0.5, 0.5),
			CFrame = CFrame.lookAt(
				(origin * CFrame.new(polar(a, 14, 40))).Position,
				(origin * CFrame.new(polar(a, C.PodiumRadius, 0))).Position
			),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
		})
		local spot = Instance.new("SpotLight")
		spot.Face = Enum.NormalId.Front
		spot.Angle = 40
		spot.Range = 60
		spot.Brightness = 3
		spot.Color = Color3.fromRGB(255, 244, 230)
		spot.Parent = spotHolder
		local stand = centreCF * CFrame.new(0, C.LiftTop, 0.9)
		table.insert(podiums, {
			index = i,
			angle = a,
			stand = stand,
			lift = lift,
			lectern = lectern,
			plate = plate,
			strip = strip,
			lamp = lamp,
			folder = pf,
		})
	end

	-- Light: the Core's glow (the client colours it with the score) and a
	-- soft wash from under the gallery so the walls and floor read.
	local glow = Instance.new("PointLight")
	glow.Range = 40
	glow.Brightness = 2
	glow.Color = P.coreLight
	glow.Parent = core
	for k = 0, 5 do
		local holder = part(model, {
			Name = "Wash",
			Size = Vector3.new(0.4, 0.4, 0.4),
			CFrame = origin * CFrame.new(polar(k * 60 + 30, C.GalleryInner + 2, C.GalleryHeight - 2)),
			Transparency = 1,
			CanCollide = false,
			CanQuery = false,
		})
		local wash = Instance.new("PointLight")
		wash.Range = 28
		wash.Brightness = 1.1
		wash.Color = P.wash
		wash.Parent = holder
	end

	model.Parent = parent
	return {
		model = model,
		origin = origin,
		podiums = podiums,
		core = core,
		gem = gem,
		heart = heart,
		coreRings = coreRings,
		coreLights = coreLights,
		display = display,
		gallerySpawn = faceCentre(origin, polar(doorAngle + 180, C.GalleryInner + 4, C.GalleryHeight + 3)),
		door = doorCF,
	}
end

-- Raises or lowers a podium's lift (and everything on it) by dy.
function ChamberBuilder.raise(podium: Podium, dy: number)
	for _, p in (podium.lift.Parent :: Instance):GetDescendants() do
		if p:IsA("BasePart") and p.Name ~= "Strip" and p.Name ~= "SpotHolder" then
			p.CFrame += Vector3.new(0, dy, 0)
		end
	end
end

return ChamberBuilder
