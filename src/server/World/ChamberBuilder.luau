--!strict
-- Builds a chamber for one game (build prompt 10.1) in its own slot, far from
-- the lobby and other chambers, with exactly as many podiums as players.
-- Phase 2 blockout in the Showtime palette: the true layout and sizes; the
-- sculpted meshes and textures come in Phase 3. The client draws the ring
-- display, the latest-clue billboard and nameplates on these parts.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: any)
local Palette = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Palette") :: any)

local ChamberBuilder = {}

local C = Config.Chamber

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

-- A ring of thin blocks approximating a circle in the XZ plane.
local function ring(
	parent: Instance,
	name: string,
	origin: CFrame,
	radius: number,
	y: number,
	width: number,
	thick: number,
	color: Color3,
	neon: boolean,
	segments: number?
)
	local n = segments or 48
	local folder = Instance.new("Folder")
	folder.Name = name
	folder.Parent = parent
	local chord = 2 * radius * math.sin(math.pi / n) + 0.05
	for i = 0, n - 1 do
		local a = (i + 0.5) / n * math.pi * 2
		local pos = Vector3.new(math.cos(a) * radius, y, -math.sin(a) * radius)
		part(folder, {
			Name = name .. i,
			Size = Vector3.new(width, thick, chord),
			CFrame = origin * CFrame.new(pos) * CFrame.Angles(0, a, 0),
			Color = color,
			Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic,
			CanCollide = false,
			CastShadow = false,
		})
	end
	return folder
end

local function polar(angleDeg: number, r: number, y: number): Vector3
	local a = math.rad(angleDeg)
	return Vector3.new(math.cos(a) * r, y, -math.sin(a) * r)
end

-- Facing the centre from a point at angleDeg.
local function faceCentre(origin: CFrame, pos: Vector3): CFrame
	local world = origin * CFrame.new(pos)
	local centre = origin * CFrame.new(0, pos.Y, 0)
	return CFrame.lookAt(world.Position, centre.Position)
end

export type Podium = {
	index: number,
	angle: number,
	stand: CFrame, -- where the player stands (feet), facing the Core
	lift: Part,
	lectern: Part,
	plate: Part,
	strip: Part,
	lamp: Part,
}

export type Chamber = {
	model: Model,
	origin: CFrame,
	podiums: { Podium },
	core: Part,
	coreRings: { Part },
	display: { Part },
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

function ChamberBuilder.build(parent: Instance, origin: CFrame, players: number, name: string?): Chamber
	local model = Instance.new("Model")
	model.Name = name or "Chamber"
	local P = Palette.Showtime

	-- Floor, dais and floor rings.
	disc(model, "Floor", origin * CFrame.new(0, -0.5, 0), C.FloorRadius, 1, P.floor)
	disc(model, "FloorInlay", origin * CFrame.new(0, 0.02, 0), C.PodiumRadius + 3.6, 0.06, P.inlay)
	disc(model, "FloorCentre", origin * CFrame.new(0, 0.05, 0), C.PodiumRadius - 3.6, 0.06, P.floor)
	disc(model, "Dais", origin * CFrame.new(0, C.DaisHeight / 2, 0), C.DaisRadius, C.DaisHeight, P.dais)
	ring(model, "DaisTrim", origin, C.DaisRadius + 0.1, C.DaisHeight + 0.05, 0.3, 0.12, P.trim, true, 40)
	for i, r in C.FloorRings do
		ring(model, "FloorRing" .. i, origin, r, 0.1, 0.55, 0.06, P.rings[(i - 1) % #P.rings + 1], true, 64)
	end

	-- Lower wall: 24 panels with seams; one panel left open for the door.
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
		local colour = P.panels[i % #P.panels + 1]
		if not isDoor then
			part(walls, {
				Name = "Panel" .. i,
				Size = Vector3.new(chord - 0.3, C.WallHeight, 1),
				CFrame = faceCentre(origin, polar(centre, C.FloorRadius + 0.5, C.WallHeight / 2)),
				Color = colour,
			})
		end
		part(walls, {
			Name = "Upper" .. i,
			Size = Vector3.new(chord - 0.3, C.DomeLow - C.WallHeight, 1),
			CFrame = faceCentre(origin, polar(centre, C.FloorRadius + 0.5, (C.WallHeight + C.DomeLow) / 2)),
			Color = P.upper,
		})
		part(walls, {
			Name = "Seam" .. i,
			Size = Vector3.new(0.3, C.WallHeight, 0.3),
			CFrame = faceCentre(origin, polar(i * step, C.FloorRadius, C.WallHeight / 2)),
			Color = P.seam,
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
	end
	-- The grand entrance (10 wide, 16 high).
	local doorCF = faceCentre(origin, polar(doorAngle, C.FloorRadius, C.DoorHeight / 2))
	part(model, {
		Name = "Door",
		Size = Vector3.new(C.DoorWidth, C.DoorHeight, 0.4),
		CFrame = doorCF * CFrame.new(0, 0, 0.8),
		Color = P.door,
		Material = Enum.Material.Neon,
	})
	for _, x in { -5.8, 5.8 } do
		part(model, {
			Name = "DoorPost",
			Size = Vector3.new(1.6, C.DoorHeight + 1, 1.8),
			CFrame = doorCF * CFrame.new(x, 0.5, 0),
			Color = P.trimSolid,
		})
	end
	part(model, {
		Name = "DoorLintel",
		Size = Vector3.new(13.2, 1.6, 1.8),
		CFrame = doorCF * CFrame.new(0, C.DoorHeight / 2 + 0.8, 0),
		Color = P.trimSolid,
	})

	-- Gallery: a balcony ring at 18 with a glass balustrade.
	local gallery = Instance.new("Folder")
	gallery.Name = "Gallery"
	gallery.Parent = model
	local depth = C.FloorRadius - C.GalleryInner
	local gn = 48
	local gchord = 2 * (C.GalleryInner + depth / 2) * math.sin(math.pi / gn) + 0.6
	for i = 0, gn - 1 do
		local a = (i + 0.5) / gn * 360
		part(gallery, {
			Name = "Deck" .. i,
			Size = Vector3.new(gchord, 1.2, depth),
			CFrame = faceCentre(origin, polar(a, C.GalleryInner + depth / 2, C.GalleryHeight - 0.6)),
			Color = P.gallery,
		})
		part(gallery, {
			Name = "Glass" .. i,
			Size = Vector3.new(2 * C.GalleryInner * math.sin(math.pi / gn) + 0.05, C.BalustradeHeight, 0.2),
			CFrame = faceCentre(origin, polar(a, C.GalleryInner, C.GalleryHeight + C.BalustradeHeight / 2)),
			Color = P.glass,
			Material = Enum.Material.Glass,
			Transparency = 0.6,
		})
	end
	ring(model, "Rail", origin, C.GalleryInner, C.GalleryHeight + C.BalustradeHeight, 0.6, 0.6, P.rail, false, 48)
	ring(model, "Fascia", origin, C.GalleryInner - 0.1, C.GalleryHeight - 0.7, 0.3, 0.3, P.trim, true, 48)

	-- Ring display: 24 flat segments from 29 to 37 (the client draws on them).
	local display = {}
	local dfolder = Instance.new("Folder")
	dfolder.Name = "RingDisplay"
	dfolder.Parent = model
	local dr = C.FloorRadius - 0.6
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
	ring(model, "MarqueeLow", origin, dr - 0.3, C.DisplayLow - 0.6, 0.5, 0.5, P.bulbs, true, 96)
	ring(model, "MarqueeHigh", origin, dr - 0.3, C.DisplayHigh + 0.6, 0.5, 0.5, P.bulbs, true, 96)

	-- Ceiling: a shallow dome stepped in rings, with a glowing oculus.
	for k = 0, 5 do
		local r0 = C.FloorRadius - k * (C.FloorRadius - C.OculusRadius) / 6
		local y = C.DomeLow + (C.DomeHigh - C.DomeLow) * math.sin((k / 6) * math.pi / 2)
		ring(model, "Dome" .. k, origin, r0 - 2.5, y, 6, 1, P.dome, false, 48)
	end
	ring(model, "Oculus", origin, C.OculusRadius, C.DomeHigh, 1, 1, P.oculus, true, 40)
	disc(model, "Sky", origin * CFrame.new(0, C.DomeHigh + 2, 0), C.OculusRadius, 0.5, P.sky, Enum.Material.Neon)

	-- The Core: a gem with three rings (Phase 3 swaps in the sculpted mesh).
	local core = part(model, {
		Name = "Core",
		Shape = Enum.PartType.Ball,
		Size = Vector3.new(4.5, 4.5, 4.5),
		CFrame = origin * CFrame.new(0, C.CoreHeight, 0),
		Color = P.core,
		Material = Enum.Material.Neon,
		CanCollide = false,
	})
	local coreRings = {}
	for i, r in { 3.5, 4.3, 5.1 } do
		local rr =
			ring(model, "CoreRing" .. i, origin * CFrame.new(0, C.CoreHeight, 0), r, 0, 0.5, 0.5, P.coreRing, false, 28)
		rr:SetAttribute("CoreRing", i)
		table.insert(coreRings, rr :: any)
	end

	-- Podiums: one per player at radius 25, all facing the centre.
	local podiums = {}
	for i, a in podiumAngles do
		local colour = P.players[(i - 1) % #P.players + 1]
		local pf = Instance.new("Folder")
		pf.Name = "Podium" .. i
		pf.Parent = model
		local centreCF = faceCentre(origin, polar(a, C.PodiumRadius, 0))
		local lift = disc(pf, "Lift", centreCF * CFrame.new(0, -0.15, 0), C.LiftRadius, 0.3, P.lift)
		lift:SetAttribute("Podium", i)
		ring(pf, "LiftEdge", centreCF, C.LiftRadius, 0.02, 0.25, 0.08, colour, true, 24)
		-- The lectern on the inner edge (towards the centre: -Z of centreCF).
		local lectern = part(pf, {
			Name = "Lectern",
			Size = Vector3.new(3, 3.1, 1.6),
			CFrame = centreCF * CFrame.new(0, 1.55, -(C.LiftRadius - 1)),
			Color = P.lectern,
		})
		local top = part(pf, {
			Name = "LecternTop",
			Size = Vector3.new(3.4, 0.32, 2),
			CFrame = centreCF * CFrame.new(0, 3.35, -(C.LiftRadius - 1.1)) * CFrame.Angles(math.rad(14), 0, 0),
			Color = P.lecternTop,
		})
		local _ = top
		local plate = part(pf, {
			Name = "Nameplate",
			Size = Vector3.new(2.5, 0.95, 0.1),
			CFrame = centreCF * CFrame.new(0, 2.15, -(C.LiftRadius - 1) - 0.85),
			Color = colour,
			CanCollide = false,
		})
		local lamp = part(pf, {
			Name = "LockLamp",
			Shape = Enum.PartType.Ball,
			Size = Vector3.new(0.6, 0.6, 0.6),
			CFrame = centreCF * CFrame.new(0, 3.75, -(C.LiftRadius - 1.4)),
			Color = P.lampOff,
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		-- Colour strip in the lower wall behind the podium.
		local strip = part(pf, {
			Name = "Strip",
			Size = Vector3.new(1.6, 15.5, 0.4),
			CFrame = faceCentre(origin, polar(a, C.FloorRadius - 0.1, 9)),
			Color = colour,
			Material = Enum.Material.Neon,
			CanCollide = false,
		})
		-- A spotlight from the gallery fascia so no podium is in the dark.
		local spotHolder = part(pf, {
			Name = "SpotHolder",
			Size = Vector3.new(0.5, 0.5, 0.5),
			CFrame = CFrame.lookAt(
				(origin * CFrame.new(polar(a, 14, 40))).Position,
				(origin * CFrame.new(polar(a, C.PodiumRadius, 0))).Position
			),
			Transparency = 1,
			CanCollide = false,
		})
		local spot = Instance.new("SpotLight")
		spot.Face = Enum.NormalId.Front
		spot.Angle = 40
		spot.Range = 60
		spot.Brightness = 3
		spot.Color = Color3.fromRGB(255, 244, 230)
		spot.Parent = spotHolder
		local stand = centreCF * CFrame.new(0, 0, 0.9)
		table.insert(podiums, {
			index = i,
			angle = a,
			stand = stand,
			lift = lift,
			lectern = lectern,
			plate = plate,
			strip = strip,
			lamp = lamp,
		})
	end

	-- Light: a warm point light under the Core.
	local glow = Instance.new("PointLight")
	glow.Range = 40
	glow.Brightness = 2
	glow.Color = P.coreLight
	glow.Parent = core

	model.Parent = parent
	return {
		model = model,
		origin = origin,
		podiums = podiums,
		core = core,
		coreRings = coreRings,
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
