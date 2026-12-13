--!strict
-- Auras on characters and stands (build prompt 15; handoff 5.2). The server
-- sets the attribute "Aura" (and "AuraVariant") on a character or an aura
-- stand; this client builds that aura round it from our own textures
-- (TexIds) and keeps it with the body every frame. Auras are cosmetic: no
-- powers; each has a flare for big moments (a 95% hit, a correct guess, a
-- defence, the lobby FLARE).
--
-- Rules from Delivery Chaos's seven aura passes:
--   * every emitter is locked to its holder (LockedToPart), or walking leaves
--     a trail behind;
--   * body energy stays at least 45% see-through, so you always see yourself;
--   * solid things (the Core, chips, tiles, the gauge) are images drawn in
--     colour, white tint, brightness about 1, never big additive particles
--     (they turn to clouds in daylight);
--   * anything that turns or tilts (rings, the gauge, the halo) is drawn on an
--     unlit SurfaceGui (LightInfluence 0): decals are lit by the sun and flip
--     dark when they face away from it;
--   * far auras switch off (FarHide); your own tall layers hide in first
--     person; errors land in Auras.lastError for the tests.
--
-- "The 95" comes first, in five versions (A-E) for the owner's pick; its
-- versions may share a spark sheet, since only one will stay.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local TexIds = require(Shared:WaitForChild("TexIds") :: any)

local Auras = {}

Auras.live = {} :: { [Instance]: any }
Auras.lastError = nil :: string?
Auras.FarHide = 160
Auras.RateScale = 1 -- every layer's rate (phones: 0.5)
Auras.RateCap = 400
Auras.FirstPersonReach = 3.5
Auras.MaxBrightness = 2.5
Auras.EnvelopeClear = 0.45 -- the least see-through body energy may be
Auras.FlareSeconds = 2.6
Auras.clock = nil :: (() -> number)? -- tests drive time
Auras.Flares = 0 -- flares played (tests count them)

local WHITE = Color3.new(1, 1, 1)
local GOLD = Color3.fromRGB(255, 205, 60)
local GOLD_HOT = Color3.fromRGB(255, 240, 170)
local PINK = Color3.fromRGB(255, 80, 160)
local BAND = {
	cold = Color3.fromRGB(70, 160, 255),
	warm = Color3.fromRGB(255, 140, 60),
	hot = Color3.fromRGB(255, 60, 120),
	gold = GOLD,
}

local function now(): number
	return if Auras.clock then (Auras.clock :: () -> number)() else os.clock()
end

function Auras.url(name: string): string?
	local id = TexIds[name]
	return if id then "rbxassetid://" .. tostring(id) else nil
end

local function seq(points: { { number } }): NumberSequence
	local keys = {}
	for _, p in points do
		table.insert(keys, NumberSequenceKeypoint.new(p[1], p[2]))
	end
	return NumberSequence.new(keys)
end

---------------------------------------------------------------- the toolkit
-- Everything a design builds goes in the rig's model, named, so tests and
-- previews can find it.

-- An invisible, anchored holder part.
local function holder(rig: any, name: string, size: Vector3?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Size = size or Vector3.new(0.2, 0.2, 0.2)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = rig.model
	table.insert(rig.parts, p)
	return p
end

-- A particle emitter locked to its holder. spec: texture, color, size,
-- transparency, rate, life, speed, spread, accel, rot, rotSpeed, emission,
-- shape, zOffset, orient.
local function emitter(rig: any, parent: Instance, name: string, spec: any, tall: boolean?): ParticleEmitter?
	local tex = Auras.url(spec.texture)
	if not tex then
		return nil
	end
	local e = Instance.new("ParticleEmitter")
	e.Name = name
	e.Texture = tex
	e.Color = if typeof(spec.color) == "ColorSequence" then spec.color else ColorSequence.new(spec.color or WHITE)
	e.Size = if typeof(spec.size) == "NumberSequence" then spec.size else NumberSequence.new(spec.size or 1)
	e.Transparency = spec.transparency or seq({ { 0, 1 }, { 0.15, 0.2 }, { 0.8, 0.4 }, { 1, 1 } })
	e.Lifetime = NumberRange.new(spec.life and spec.life[1] or 1, spec.life and spec.life[2] or 1.5)
	e.Speed = NumberRange.new(spec.speed and spec.speed[1] or 1, spec.speed and spec.speed[2] or 2)
	e.SpreadAngle = Vector2.new(spec.spread or 20, spec.spread or 20)
	e.Acceleration = spec.accel or Vector3.new()
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-(spec.rotSpeed or 40), spec.rotSpeed or 40)
	e.LightEmission = spec.emission or 0.5
	e.LightInfluence = 0
	e.Brightness = math.min(spec.brightness or 1.2, Auras.MaxBrightness)
	e.LockedToPart = true
	e.ZOffset = spec.zOffset or 0
	e.EmissionDirection = spec.direction or Enum.NormalId.Top
	if spec.orient then
		e.Orientation = spec.orient
	end
	if spec.shape then
		e.Shape = spec.shape
		e.ShapeStyle = if spec.volume
			then Enum.ParticleEmitterShapeStyle.Volume
			else Enum.ParticleEmitterShapeStyle.Surface
	end
	if spec.inward then
		e.ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward
	end
	if spec.squash then
		e.Squash = NumberSequence.new(spec.squash)
	end
	local rate = math.min((spec.rate or 10) * Auras.RateScale, Auras.RateCap)
	e.Rate = rate
	e:SetAttribute("BaseRate", rate)
	e.Parent = parent
	table.insert(rig.emitters, { e = e, tall = tall == true })
	return e
end

-- A camera-facing image drawn in colour (solid things: the Core, chips,
-- tiles). Returns the part it sits on and the ImageLabel.
local function sprite(
	rig: any,
	name: string,
	texture: string,
	size: Vector2,
	tall: boolean?,
	brightness: number?
): (Part, ImageLabel?)
	local p = holder(rig, name)
	local tex = Auras.url(texture)
	if not tex then
		return p, nil
	end
	local g = Instance.new("BillboardGui")
	g.Name = "Sprite"
	g.Size = UDim2.new(size.X, 0, size.Y, 0)
	g.LightInfluence = 0
	g.Brightness = brightness or 1
	g.AlwaysOnTop = false
	g.MaxDistance = Auras.FarHide
	g.Adornee = p
	local img = Instance.new("ImageLabel")
	img.Name = "Image"
	img.Size = UDim2.new(1, 0, 1, 0)
	img.BackgroundTransparency = 1
	img.Image = tex
	img.Parent = g
	g.Parent = p
	table.insert(rig.sprites, { part = p, gui = g, image = img, tall = tall == true })
	return p, img
end

-- A flat part carrying an unlit image on its faces (rings, the gauge, the
-- halo). Uses FixedSize 512x512 so tiny gears stay razor-sharp and 46-stud
-- domain floors never blow up SurfaceGui backing buffers.
local function plate(
	rig: any,
	name: string,
	size: Vector3,
	texture: string,
	faces: { Enum.NormalId },
	brightness: number?,
	tall: boolean?
): (Part, { ImageLabel })
	local p = holder(rig, name, size)
	local tex = Auras.url(texture)
	local images = {}
	if tex then
		for _, face in faces do
			local g = Instance.new("SurfaceGui")
			g.Name = "Face" .. face.Name
			g.Face = face
			g.LightInfluence = 0
			g.Brightness = brightness or 1.65
			g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			g.CanvasSize = Vector2.new(512, 512)
			g.AlwaysOnTop = false
			local img = Instance.new("ImageLabel")
			img.Name = "Image"
			img.Size = UDim2.new(1, 0, 1, 0)
			img.BackgroundTransparency = 1
			img.Image = tex
			img.Parent = g
			g.Parent = p
			table.insert(images, img)
			if rig.surfaces then
				table.insert(rig.surfaces, { gui = g, tall = tall == true })
			end
		end
	end
	return p, images
end

-- A flat ground decal under the feet (turns slowly).
local function ground(rig: any, name: string, size: number, texture: string, colour: Color3, transparency: number)
	local p, images = plate(rig, name, Vector3.new(size, 0.05, size), texture, { Enum.NormalId.Top })
	for _, img in images do
		img.ImageColor3 = colour
		img.ImageTransparency = transparency
	end
	rig.groundPart = p
	return p, images
end

-- A light in the aura's colour (brightness about 1, range 12-20: brighter
-- dyes the scenery).
local function light(rig: any, parent: Part, colour: Color3, range: number, brightness: number)
	local l = Instance.new("PointLight")
	l.Name = "AuraLight"
	l.Color = colour
	l.Range = range
	l.Brightness = math.min(brightness, 1.5)
	l.Shadows = false
	l.Parent = parent
	rig.light = l
	return l
end

-- A beam between two holders with a scrolling texture.
local function beam(rig: any, name: string, a: Part, b: Part, texture: string, spec: any): Beam?
	local tex = Auras.url(texture)
	if not tex then
		return nil
	end
	local a0 = Instance.new("Attachment")
	a0.Parent = a
	local a1 = Instance.new("Attachment")
	a1.Parent = b
	local bm = Instance.new("Beam")
	bm.Name = name
	bm.Attachment0 = a0
	bm.Attachment1 = a1
	bm.Texture = tex
	bm.TextureMode = Enum.TextureMode.Wrap
	bm.TextureLength = spec.length or 4
	bm.TextureSpeed = spec.speed or 1
	bm.Width0 = spec.width or 2
	bm.Width1 = spec.width1 or spec.width or 2
	bm.Color = ColorSequence.new(spec.color or WHITE)
	bm.Transparency = NumberSequence.new(spec.transparency or 0.2)
	bm.LightEmission = spec.emission or 0.6
	bm.LightInfluence = 0
	bm.Brightness = math.min(spec.brightness or 1.2, Auras.MaxBrightness)
	bm.FaceCamera = true
	bm.Segments = 2
	bm.Parent = a
	table.insert(rig.beams, bm)
	return bm
end

-- A trail behind a moving holder.
local function trail(rig: any, parent: Part, texture: string, colour: Color3, width: number): Trail?
	local tex = Auras.url(texture)
	if not tex then
		return nil
	end
	local a0 = Instance.new("Attachment")
	a0.Position = Vector3.new(0, width / 2, 0)
	a0.Parent = parent
	local a1 = Instance.new("Attachment")
	a1.Position = Vector3.new(0, -width / 2, 0)
	a1.Parent = parent
	local t = Instance.new("Trail")
	t.Name = "Trail"
	t.Attachment0 = a0
	t.Attachment1 = a1
	t.Texture = tex
	t.Color = ColorSequence.new(colour)
	t.Transparency = seq({ { 0, 0.15 }, { 1, 1 } })
	t.Lifetime = 0.45
	t.LightEmission = 0.7
	t.LightInfluence = 0
	t.Brightness = 1.6
	t.FaceCamera = true
	t.Parent = parent
	table.insert(rig.trails, t)
	return t
end

-- Body energy: a soft emitter on each body part, emitting from its surface,
-- at least 45% see-through and dimmer than the rest.
Auras.BodyParts = {
	"UpperTorso",
	"LowerTorso",
	"Head",
	"LeftUpperArm",
	"RightUpperArm",
	"LeftUpperLeg",
	"RightUpperLeg",
	"Torso",
	"Left Arm",
	"Right Arm",
	"Left Leg",
	"Right Leg",
}
local function envelope(rig: any, spec: any)
	local clear = math.max(Auras.EnvelopeClear, spec.clear or 0.55)
	for _, name in Auras.BodyParts do
		local bp = rig.body:FindFirstChild(name)
		if bp and bp:IsA("BasePart") then
			local e = emitter(rig, bp, "Envelope", {
				texture = spec.texture,
				color = spec.color,
				size = spec.size or seq({ { 0, 0.2 }, { 0.5, 0.45 }, { 1, 0 } }),
				transparency = seq({ { 0, 1 }, { 0.2, clear }, { 0.8, clear + 0.15 }, { 1, 1 } }),
				rate = spec.rate or 5,
				life = { 0.6, 1.1 },
				speed = { 0.4, 1.2 },
				accel = Vector3.new(0, 2.5, 0),
				emission = 0.62,
				brightness = 1.35,
				shape = Enum.ParticleEmitterShape.Box,
			})
			if e then
				table.insert(rig.envelope, e)
			end
		end
	end
end

-- Pushes a billboard `dist` studs away from the camera along the look ray
-- (positive = behind, negative = in front), preventing Z-fighting from
-- every 360-degree camera angle.
local function camPush(pos: Vector3, dist: number): CFrame
	local cam = workspace.CurrentCamera
	if cam then
		local dir = pos - cam.CFrame.Position
		if dir.Magnitude > 0.01 then
			return CFrame.new(pos + dir.Unit * dist)
		end
	end
	return CFrame.new(pos + Vector3.new(0, 0, dist))
end

-- Builds flare pieces with the toolkit, then hands them to the flare's
-- folder (so they clear with it and the steady lists never hold them).
local function flarePieces(rig: any, f: Instance, fn: () -> ...any): ...any
	local n = {
		parts = #rig.parts,
		sprites = #rig.sprites,
		surfaces = if rig.surfaces then #rig.surfaces else 0,
		beams = #rig.beams,
		trails = #rig.trails,
		emitters = #rig.emitters,
	}
	local out = table.pack(fn())
	for i = #rig.parts, n.parts + 1, -1 do
		rig.parts[i].Parent = f
		table.remove(rig.parts, i)
	end
	for _, k in { "sprites", "surfaces", "beams", "trails", "emitters" } do
		if rig[k] then
			while #rig[k] > n[k] do
				table.remove(rig[k])
			end
		end
	end
	return table.unpack(out, 1, out.n)
end

local function clearFlare(rig: any)
	if rig.flareCleanup then
		local fn = rig.flareCleanup
		rig.flareCleanup = nil
		pcall(fn)
	end
	if rig.flareFolder then
		if rig.flareFolder.Parent then
			rig.flareFolder:Destroy()
		end
		rig.flareFolder = nil
	end
	rig.flareStep = nil
end

-- A flare's pieces live in their own folder and clear after `seconds`.
-- Always clears any overlapping previous flare first so nothing leaks or gets stuck.
local function flareFolder(rig: any, seconds: number): Folder
	clearFlare(rig)
	local f = Instance.new("Folder")
	f.Name = "Flare"
	f.Parent = rig.model
	rig.flareUntil = now() + seconds
	rig.flareFolder = f
	return f
end

-- An emitter that bursts once (a flare's sparks), on a holder at `cf`.
local function burst(rig: any, folder: Instance, cf: CFrame, spec: any, count: number)
	local p = Instance.new("Part")
	p.Name = "Burst"
	p.Size = Vector3.new(0.2, 0.2, 0.2)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CFrame = cf
	p.Parent = folder
	local before = #rig.emitters
	local e = emitter(rig, p, "BurstFx", spec)
	-- (burst emitters belong to the flare, not the aura's steady layers)
	while #rig.emitters > before do
		table.remove(rig.emitters)
	end
	if e then
		e.Rate = 0
		e:Emit(math.floor(count * Auras.RateScale))
	end
	return p
end

---------------------------------------------------------------- designs
-- Built the Delivery Chaos way (CLAUDE.md, the graphics standard): energy
-- line art tinted in the engine, big, 10+ layers, a dark ground under a
-- bright one turning the other way, a shimmer shell, light pulled inward,
-- body energy, a pulse every few seconds, and a flare staged in phases.
-- Every version draws only its own textures (no shared assets).

local Designs = {}
Auras.Designs = Designs
-- (an aura offered in versions for the owner's pick lists them here)
Auras.Variants = {} :: { [string]: { string } }
Auras.VariantNames = {} :: { [string]: string }
-- Each aura's own sheets (the owner picked from five versions of The 95 on
-- 3 Dec: D LIGHT PILLAR became The 95, A CORE CROWN became Core Crown; the
-- other three were dropped).
Auras.TexturePrefix = { the_95 = "t95d_", core_crown = "t95a_" }

local SPHERE = Enum.ParticleEmitterShape.Sphere
local CYLINDER = Enum.ParticleEmitterShape.Cylinder
local DISC = Enum.ParticleEmitterShape.Disc
local PARALLEL = Enum.ParticleOrientation.VelocityParallel
local TOP, BOTTOM = Enum.NormalId.Top, Enum.NormalId.Bottom
local DEEP_VIOLET = Color3.fromRGB(40, 10, 70)
local DEEP_BLUE = Color3.fromRGB(10, 25, 70)
local DEEP_GOLD = Color3.fromRGB(70, 35, 0)

local function hot(c: Color3): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.25, c),
		ColorSequenceKeypoint.new(1, c),
	})
end
local function bandSeq(): ColorSequence
	return ColorSequence.new({
		ColorSequenceKeypoint.new(0, BAND.cold),
		ColorSequenceKeypoint.new(0.45, BAND.warm),
		ColorSequenceKeypoint.new(0.75, BAND.hot),
		ColorSequenceKeypoint.new(1, GOLD),
	})
end
local BAND_ORDER = { BAND.cold, BAND.warm, BAND.hot, GOLD }

-- A flat disc (unlit image on both faces) a step can move and size.
local function disc(
	rig: any,
	name: string,
	size: number,
	texture: string,
	colour: Color3,
	transparency: number,
	brightness: number?
)
	local p, imgs = plate(rig, name, Vector3.new(size, 0.02, size), texture, { TOP, BOTTOM }, brightness or 1.75)
	for _, img in imgs do
		img.ImageColor3 = colour
		img.ImageTransparency = transparency
	end
	return p, imgs
end

-- The ground seal: a dark filled pool under a breathing core glow and a bright
-- counter-rotating energy seal (blooms cleanly in Roblox without washing out).
local function grounds(
	rig: any,
	pool: string,
	texture: string,
	dark: Color3,
	bright: Color3,
	darkSize: number,
	brightSize: number,
	glowTex: string?
)
	local d, dImgs = plate(rig, "GroundDark", Vector3.new(darkSize, 0.04, darkSize), pool, { TOP }, 1)
	for _, img in dImgs do
		img.ImageColor3 = dark
		img.ImageTransparency = 0.12
	end
	rig.groundPart = d
	table.insert(rig.grounds, { part = d, lift = 0.06, speed = 0.35 })
	if glowTex then
		local gSize = brightSize * 0.88
		local c, cImgs = plate(rig, "GroundCore", Vector3.new(gSize, 0.04, gSize), glowTex, { TOP }, 1.75)
		for _, img in cImgs do
			img.ImageColor3 = bright
			img.ImageTransparency = 0.38
		end
		table.insert(rig.grounds, { part = c, lift = 0.09, speed = 0.22, images = cImgs, breathe = 0.38 })
	end
	local b, bImgs = plate(rig, "GroundBright", Vector3.new(brightSize, 0.04, brightSize), texture, { TOP }, 1.8)
	for _, img in bImgs do
		img.ImageColor3 = bright
		img.ImageTransparency = 0.04
	end
	table.insert(rig.grounds, { part = b, lift = 0.12, speed = -0.6, images = bImgs })
	return bImgs
end

-- A pulse waving out from the feet every `period` seconds, in the band
-- colours one after another.
local function pulse(rig: any, texture: string, period: number, reach: number)
	local w, imgs = disc(rig, "Pulse", 1, texture, GOLD, 0, 1.9)
	table.insert(rig.steps, function(t: number, cf: CFrame)
		local k = (t % period) / (period * 0.6)
		local s = 2 + reach * math.clamp(k, 0, 1) ^ 0.6
		w.Size = Vector3.new(s, 0.02, s)
		w.CFrame = cf * CFrame.new(0, -rig.feet + 0.2, 0)
		local colour = BAND_ORDER[math.floor(t / period) % 4 + 1]
		for _, img in imgs do
			img.ImageColor3 = colour
			img.ImageTransparency = if k > 1 then 1 else 0.1 + 0.9 * k
		end
	end)
end

-- The shimmer shell: motes on a sphere's surface round you, and a soft glow skin.
local function shell(rig: any, mote: string, glow: string, colour: Color3, size: number, accent: Color3?)
	local h = holder(rig, "Shell", Vector3.new(size, size, size))
	table.insert(rig.followers, { part = h, offset = CFrame.new(0, 0.6, 0) })
	emitter(rig, h, "Shimmer", {
		texture = mote,
		color = hot(colour),
		size = seq({ { 0, 0 }, { 0.45, 0.65 }, { 1, 0 } }),
		transparency = seq({ { 0, 0.15 }, { 0.7, 0.35 }, { 1, 0.9 } }),
		rate = 58,
		life = { 0.75, 1.15 },
		speed = { 0.02, 0.05 },
		emission = 0.85,
		brightness = 2.5,
		shape = SPHERE,
	}, true)
	emitter(rig, h, "Skin", {
		texture = glow,
		color = if accent then ColorSequence.new(colour, accent) else colour,
		size = seq({ { 0, size * 0.22 }, { 0.5, size * 0.28 }, { 1, size * 0.32 } }),
		transparency = seq({ { 0, 1 }, { 0.35, 0.72 }, { 1, 1 } }),
		rate = 14,
		life = { 1, 1.45 },
		speed = { 0.01, 0.03 },
		emission = 0.65,
		brightness = 1.65,
		shape = SPHERE,
	}, true)
	return h
end

-- Light pulled in toward a holder from a sphere round it.
local function pullIn(rig: any, parent: Part, mote: string, from: Color3, to: Color3, rate: number)
	return emitter(rig, parent, "Pull", {
		texture = mote,
		color = ColorSequence.new(from, to),
		size = seq({ { 0, 0.45 }, { 1, 0.1 } }),
		squash = 1.5,
		rate = rate,
		life = { 0.6, 0.9 },
		speed = { 5, 8 },
		emission = 0.85,
		brightness = 2.5,
		orient = PARALLEL,
		shape = SPHERE,
		inward = true,
	})
end

local function bodyEnergy(rig: any, glow: string, colour: Color3)
	envelope(rig, {
		texture = glow,
		color = hot(colour),
		rate = 7,
		size = seq({ { 0, 0.85 }, { 0.5, 1.25 }, { 1, 1.5 } }),
		clear = 0.56,
	})
end

-- A flare's burst of motes from `cf`.
local function blast(rig: any, folder: Instance, cf: CFrame, mote: string, colour: Color3, count: number, speed: number)
	burst(rig, folder, cf, {
		texture = mote,
		color = hot(colour),
		size = seq({ { 0, 1.2 }, { 1, 0 } }),
		rate = 0,
		life = { 0.5, 0.9 },
		speed = { speed, speed * 1.5 },
		spread = 180,
		emission = 0.8,
		brightness = 2.5,
	}, count)
end

-- 0 before a, 1 after b, a straight line between.
local function span(k: number, a: number, b: number): number
	return math.clamp((k - a) / (b - a), 0, 1)
end

-- A staged flare: build(folder) returns step(k, dt, cf) with k from 0 to 1
-- over `seconds`; the pieces clear at the end. The wearer's camera shakes.
local function stagedFlare(rig: any, seconds: number, build: (Folder) -> (number, number, CFrame) -> ())
	local f = flareFolder(rig, seconds)
	local t0 = now()
	local step = build(f)
	rig.flareStep = function(t: number, dt: number, cf: CFrame)
		local k = math.clamp((t - t0) / seconds, 0, 1)
		step(k, dt, cf)
	end
	Auras.shake(rig, 0.35, 0.4)
end

---------------------------------------------------------------- Core Crown (Divine)
-- The golden Core floats over your head in a soft glow, ringed by a gyroscope
-- of segment rings; light streams into it; a well of the Core's lights turns
-- under your feet; score waves pulse out cold, warm, hot, gold. Flare (the 95%
-- beam): the rings close in on the Core, light is dragged in, the Core swells,
-- then a beam fires into the sky and a ring blasts out across the floor.
Designs.core_crown = function(rig: any)
	grounds(rig, "t95a_pool", "t95a_well", DEEP_VIOLET, GOLD, 15.5, 10.6, "t95a_glow")
	pulse(rig, "t95a_wave", 2.6, 22)
	local core, coreImg = sprite(rig, "Core", "t95a_core", Vector2.new(3.8, 3.8), true, 1.15)
	local glowP = sprite(rig, "CoreGlow", "t95a_glow", Vector2.new(9.2, 9.2), true, 1.9)
	glowP:SetAttribute("Glow", true) -- (energy, tinted)
	local glowGui = glowP:FindFirstChild("Sprite") :: BillboardGui
	local glowImg = glowGui and glowGui:FindFirstChildOfClass("ImageLabel")
	if glowImg then
		glowImg.ImageColor3 = GOLD
		glowImg.ImageTransparency = 0.35
	end
	light(rig, core, GOLD, 16, 1.2)
	pullIn(rig, core, "t95a_mote", GOLD_HOT, GOLD, 28)
	emitter(rig, core, "CoinRain", {
		texture = "t95a_mote",
		color = hot(GOLD),
		size = seq({ { 0, 0.55 }, { 1, 0.2 } }),
		rate = 16,
		life = { 1.2, 1.8 },
		speed = { 1.5, 3 },
		spread = 70,
		accel = Vector3.new(0, -7, 0),
		emission = 0.75,
		brightness = 2.2,
	}, true)
	local rings = {}
	for i, spec in
		{
			{ size = 7.4, tilt = 0.4, speed = 0.9, colour = GOLD_HOT, y = 4.6 },
			{ size = 5.8, tilt = -0.6, speed = -1.3, colour = PINK, y = 4.6 },
			{ size = 10.6, tilt = 0.18, speed = 0.5, colour = GOLD, y = 1.2 },
		}
	do
		local r = disc(rig, "SegRing" .. i, spec.size, "t95a_segring", spec.colour, 0.08, 1.95)
		table.insert(rings, { part = r, spec = spec })
	end
	shell(rig, "t95a_mote", "t95a_glow", GOLD, 10.5, PINK)
	bodyEnergy(rig, "t95a_glow", GOLD)
	-- three small satellite cores orbit the crown on tilted paths, with glows and trails
	local sats = {}
	for i = 1, 3 do
		local c = if i == 2 then PINK else GOLD
		local p = sprite(rig, "Satellite" .. i, "t95a_orb", Vector2.new(1.4, 1.4), true, 1.15)
		local sg, sgImg = sprite(rig, "SatGlow" .. i, "t95a_glow", Vector2.new(2.8, 2.8), true, 1.7)
		sg:SetAttribute("Glow", true)
		if sgImg then
			sgImg.ImageColor3 = c
			sgImg.ImageTransparency = 0.35
		end
		trail(rig, p, "t95a_trail", c, 0.55)
		table.insert(sats, { part = p, glow = sg, tilt = (i - 2) * 0.7, speed = 1.6 + i * 0.3, phase = i * 2.1 })
	end
	-- light streaming down from the Core onto you
	local streams = {}
	local streamFoot = {}
	for i = 1, 4 do
		streamFoot[i] = holder(rig, "StreamFoot" .. i)
		local bm = beam(rig, "Stream" .. i, core, streamFoot[i], "t95a_beam", {
			width = 0.7,
			width1 = 0.2,
			length = 4,
			speed = -3.2,
			color = GOLD_HOT,
			transparency = 0.3,
			emission = 0.65,
			brightness = 1.75,
		})
		streams[i] = bm
	end
	-- four rising golden energy pillars from the outer rune circle
	local pillarFoot, pillarTop, pillars = {}, {}, {}
	for i = 1, 4 do
		pillarFoot[i] = holder(rig, "PillarFoot" .. i)
		pillarTop[i] = holder(rig, "PillarTop" .. i)
		pillars[i] = beam(rig, "Pillar" .. i, pillarFoot[i], pillarTop[i], "t95a_beam", {
			width = 0.65,
			width1 = 0.15,
			length = 5,
			speed = 2.4,
			color = if i % 2 == 0 then PINK:Lerp(GOLD_HOT, 0.55) else GOLD_HOT,
			transparency = 0.4,
			emission = 0.65,
			brightness = 1.7,
		})
	end
	-- sparkle flashes popping round you
	local flashes = holder(rig, "Flashes", Vector3.new(7.5, 7.5, 7.5))
	table.insert(rig.followers, { part = flashes, offset = CFrame.new(0, 1.5, 0) })
	emitter(rig, flashes, "Flash", {
		texture = "t95a_mote",
		color = hot(GOLD_HOT),
		size = seq({ { 0, 0 }, { 0.3, 1.7 }, { 1, 0 } }),
		transparency = NumberSequence.new(0.1),
		rate = 6,
		life = { 0.25, 0.4 },
		speed = { 0.01, 0.02 },
		emission = 0.85,
		brightness = 2.5,
		shape = SPHERE,
		volume = true,
	}, true)
	-- a double crown of light rays turning behind the Core, an orbit belt of
	-- light round the crown, and a luminous rune circle round the well
	local rays, raysImg = sprite(rig, "CrownRays", "t95a_rays", Vector2.new(10.2, 10.2), true, 1.85)
	rays:SetAttribute("Glow", true) -- (energy, tinted)
	if raysImg then
		raysImg.ImageColor3 = GOLD
	end
	local raysIn, raysInImg = sprite(rig, "CrownRaysInner", "t95a_rays", Vector2.new(6.8, 6.8), true, 1.95)
	raysIn:SetAttribute("Glow", true)
	if raysInImg then
		raysInImg.ImageColor3 = PINK:Lerp(GOLD_HOT, 0.55)
	end
	local belt, beltImgs = disc(rig, "OrbitBelt", 9, "t95a_belt", GOLD_HOT, 0.08, 1.95)
	local runeRing, runeImgs = disc(rig, "RuneCircle", 13.6, "t95a_runes", GOLD, 0.12, 1.9)
	local swell = 0
	rig.step = function(t: number, dt: number, cf: CFrame)
		local head = cf * CFrame.new(0, 4.6 + math.sin(t * 1.6) * 0.15, 0)
		core.CFrame = head
		glowP.CFrame = camPush(head.Position, 0.35)
		if coreImg then
			local s = 3.8 * (1 + swell * 0.75 + math.sin(t * 3) * 0.03)
			local bb = core:FindFirstChild("Sprite") :: BillboardGui
			bb.Size = UDim2.new(s, 0, s, 0)
		end
		for _, st in sats do
			local a = t * st.speed + st.phase
			local pos = head * CFrame.Angles(st.tilt, 0, 0) * CFrame.new(math.cos(a) * 3.8, 0, math.sin(a) * 3.8)
			st.part.CFrame = pos
			st.glow.CFrame = camPush(pos.Position, 0.22)
		end
		for i, f in streamFoot do
			local a = (i - 1) / 4 * math.pi * 2 + t * 0.6
			f.CFrame = cf * CFrame.new(math.cos(a) * 1.4, 0.4, math.sin(a) * 1.4)
			local bm = streams[i]
			if bm then
				bm.Transparency = NumberSequence.new(0.25 + 0.3 * math.abs(math.sin(t * 2 + i)), 0.85)
			end
		end
		for i = 1, 4 do
			local a = (i - 1) / 4 * math.pi * 2 - t * 0.35
			local h = 3.2 + 1.4 * math.sin(t * 1.5 + i * 1.57) + swell * 5
			pillarFoot[i].CFrame = cf * CFrame.new(math.cos(a) * 4.8, -rig.feet + 0.2, math.sin(a) * 4.8)
			pillarTop[i].CFrame = cf * CFrame.new(math.cos(a) * 4.4, -rig.feet + 0.2 + h, math.sin(a) * 4.4)
			local pm = pillars[i]
			if pm then
				pm.Transparency = NumberSequence.new(0.3 + 0.25 * math.abs(math.sin(t * 1.4 + i)), 0.95)
			end
		end
		for _, r in rings do
			local sp = r.spec
			local centre = if sp.y > 3 then head else cf * CFrame.new(0, sp.y, 0)
			r.part.CFrame = centre * CFrame.Angles(0, t * sp.speed, 0) * CFrame.Angles(sp.tilt, 0, 0)
		end
		rays.CFrame = camPush(head.Position, 0.75)
		raysIn.CFrame = camPush(head.Position, 0.55)
		if raysImg then
			raysImg.Rotation = (t * 12) % 360
			raysImg.ImageTransparency = math.max(0.02, 0.22 + 0.18 * math.sin(t * 2) - swell * 0.25)
			local bb = rays:FindFirstChild("Sprite") :: BillboardGui
			local s = 10.2 * (1 + swell * 1.1)
			bb.Size = UDim2.new(s, 0, s, 0)
		end
		if raysInImg then
			raysInImg.Rotation = (-t * 20) % 360
			raysInImg.ImageTransparency = math.max(0.02, 0.28 + 0.2 * math.cos(t * 2.4) - swell * 0.25)
			local bb = raysIn:FindFirstChild("Sprite") :: BillboardGui
			local s = 6.8 * (1 + swell * 0.95)
			bb.Size = UDim2.new(s, 0, s, 0)
		end
		belt.CFrame = head * CFrame.Angles(0.35 + math.sin(t * 0.8) * 0.12, t * 1.1, 0)
		for _, img in beltImgs do
			img.ImageColor3 = GOLD_HOT:Lerp(PINK, 0.5 + 0.5 * math.sin(t * 0.6))
		end
		runeRing.CFrame = cf * CFrame.new(0, -rig.feet + 0.18, 0) * CFrame.Angles(0, t * 0.2, 0)
		for _, img in runeImgs do
			img.ImageTransparency = 0.1 + 0.18 * math.abs(math.sin(t * 0.9))
		end
		swell = math.max(0, swell - dt * 0.8)
	end
	rig.flare = function()
		-- 95% Orbital Overload: 3 closing rings + 4 converging energy beams drag power
		-- into the Core, firing a twin-layer golden-pink orbital sky cannon & dual shockwaves!
		stagedFlare(rig, 3.2, function(f)
			local closing, convStarts, convBeams, beamBase, beamTop, bmOuter, bmCore, corona, coronaImg, wave1, wave1Imgs, wave2, wave2Imgs = flarePieces(
				rig,
				f,
				function()
					local cl = {}
					for i = 1, 3 do
						local p, imgs =
							disc(rig, "FlareRing" .. i, 16, "t95a_segring", if i == 2 then PINK else GOLD_HOT, 1, 2.2)
						cl[i] = { p = p, imgs = imgs, at = (i - 1) * 0.1 }
					end
					local bb = holder(rig, "BeamBase")
					local bt = holder(rig, "BeamTop")
					local cs, cb = {}, {}
					for i = 1, 4 do
						cs[i] = holder(rig, "ConvStart" .. i)
						cb[i] = beam(rig, "ConvBeam" .. i, cs[i], bb, "t95a_beam", {
							width = 0.8,
							width1 = 0.2,
							length = 4,
							speed = 8,
							color = if i % 2 == 0 then PINK else GOLD_HOT,
							transparency = 1,
							emission = 0.85,
							brightness = 2.3,
						})
					end
					local bo = beam(rig, "Beam95Outer", bb, bt, "t95a_beam", {
						width = 0.2,
						width1 = 0.2,
						length = 12,
						speed = 9,
						color = GOLD,
						transparency = 0.2,
						emission = 0.8,
						brightness = 2.2,
					})
					local bc = beam(rig, "Beam95Core", bb, bt, "t95a_beam", {
						width = 0.1,
						width1 = 0.1,
						length = 10,
						speed = 14,
						color = GOLD_HOT,
						transparency = 0.05,
						emission = 0.95,
						brightness = 2.5,
					})
					local cor, corImg = sprite(rig, "OrbitalCorona", "t95a_rays", Vector2.new(4, 4), true, 2.2)
					cor:SetAttribute("Glow", true)
					if corImg then
						corImg.ImageColor3 = GOLD_HOT
						corImg.ImageTransparency = 1
					end
					local w1, w1i = disc(rig, "FlareWave1", 2, "t95a_wave", GOLD_HOT, 1, 2.2)
					local w2, w2i = disc(rig, "FlareWave2", 2, "t95a_runes", PINK, 1, 2.1)
					return cl, cs, cb, bb, bt, bo, bc, cor, corImg, w1, w1i, w2, w2i
				end
			)
			local fired = false
			return function(k, _dt, cf)
				local head = cf * CFrame.new(0, 4.6, 0)
				for _, r in closing do
					local q = span(k, r.at, r.at + 0.34)
					local s = 18 * (1 - q) + 1.4
					r.p.Size = Vector3.new(s, 0.02, s)
					r.p.CFrame = head * CFrame.Angles(0, k * 14, 0) * CFrame.Angles(0.55 * (r.at * 6 - 1), 0, 0)
					for _, img in r.imgs do
						img.ImageTransparency = if q <= 0 or q >= 1 then 1 else 0.04
					end
				end
				local charge = span(k, 0, 0.42) * (1 - span(k, 0.42, 0.5))
				for i = 1, 4 do
					local a = (i - 1) / 4 * math.pi * 2 + k * 4
					local rad = 11 * (1 - span(k, 0, 0.42) * 0.75)
					convStarts[i].CFrame = head * CFrame.new(math.cos(a) * rad, -3.5 + charge * 2, math.sin(a) * rad)
					if convBeams[i] then
						convBeams[i].Transparency =
							NumberSequence.new(if charge > 0.02 then 0.15 + 0.85 * (1 - charge) else 1)
					end
				end
				swell = math.max(swell, span(k, 0, 0.44) * (1 - span(k, 0.78, 1)))
				beamBase.CFrame = head
				beamTop.CFrame = head * CFrame.new(0, 75, 0)
				local on = span(k, 0.42, 0.5) * (1 - span(k, 0.82, 1))
				if bmOuter then
					bmOuter.Width0 = 0.2 + on * 6.8
					bmOuter.Width1 = 0.2 + on * 4.2
					bmOuter.Transparency = NumberSequence.new(if on > 0.01 then 0.18 + 0.82 * (1 - on) else 1)
				end
				if bmCore then
					bmCore.Width0 = 0.1 + on * 2.8
					bmCore.Width1 = 0.1 + on * 1.8
					bmCore.Transparency = NumberSequence.new(if on > 0.01 then 0.02 + 0.98 * (1 - on) else 1)
				end
				corona.CFrame = camPush(head.Position, 0.95)
				if coronaImg then
					local bb = corona:FindFirstChild("Sprite") :: BillboardGui
					local cs = 6 + on * 20
					bb.Size = UDim2.new(cs, 0, cs, 0)
					coronaImg.Rotation = (k * 260) % 360
					coronaImg.ImageTransparency = if on > 0.01 then 0.12 + 0.88 * (1 - on) else 1
				end
				local q1 = span(k, 0.44, 0.94)
				local s1 = 2 + 34 * q1 ^ 0.55
				wave1.Size = Vector3.new(s1, 0.02, s1)
				wave1.CFrame = cf * CFrame.new(0, -rig.feet + 0.26, 0) * CFrame.Angles(0, k * 3, 0)
				for _, img in wave1Imgs do
					img.ImageTransparency = if q1 <= 0 or q1 >= 1 then 1 else 0.04 + 0.96 * q1
				end
				local q2 = span(k, 0.52, 1)
				local s2 = 2 + 28 * q2 ^ 0.58
				wave2.Size = Vector3.new(s2, 0.02, s2)
				wave2.CFrame = cf * CFrame.new(0, -rig.feet + 0.34, 0) * CFrame.Angles(0, -k * 5, 0)
				for _, img in wave2Imgs do
					img.ImageTransparency = if q2 <= 0 or q2 >= 1 then 1 else 0.08 + 0.92 * q2
				end
				if k > 0.43 and not fired then
					fired = true
					blast(rig, f, head, "t95a_mote", GOLD_HOT, 85, 24)
					blast(rig, f, cf * CFrame.new(0, 1.5, 0), "t95a_mote", PINK, 45, 18)
					Auras.shake(rig, 0.65, 0.8)
				end
			end
		end)
	end
end

---------------------------------------------------------------- The 95 (Sovereign): Light Pillar
-- A shaft of light falls on you from the sky; rings in the scale's colours
-- climb it one after another; a sunburst turns behind your head under a halo
-- whose cells fill like the Core's lights; motes rise through the shaft; a
-- mandala turns under you. Flare: the halo fills at once, the shaft floods
-- wide and every ring blasts out across the floor.
Designs.the_95 = function(rig: any)
	grounds(rig, "t95d_pool", "t95d_mandala", DEEP_GOLD, GOLD_HOT, 16, 11, "t95d_glow")
	pulse(rig, "t95d_ring", 3.2, 18)
	local shaftTop = {}
	local shaftFoot = {}
	local shafts = {}
	for i = 1, 3 do
		shaftTop[i] = holder(rig, "ShaftTop" .. i)
		shaftFoot[i] = holder(rig, "ShaftFoot" .. i)
		local bm = beam(rig, "Shaft" .. i, shaftTop[i], shaftFoot[i], "t95d_shaft", {
			width = 3.2,
			width1 = 5.4,
			length = 12,
			speed = -1.6,
			color = GOLD_HOT,
			transparency = 0.55,
			emission = 0.65,
			brightness = 1.9,
		})
		if bm then
			bm.Transparency = NumberSequence.new(0.85, 0.45)
		end
		shafts[i] = bm
	end
	local foot = holder(rig, "PillarFoot", Vector3.new(3, 0.2, 3))
	table.insert(rig.followers, { part = foot, offset = CFrame.new(0, -rig.feet + 0.3, 0) })
	light(rig, foot, GOLD_HOT, 18, 1.25)
	emitter(rig, foot, "Motes", {
		texture = "t95d_mote",
		color = hot(GOLD),
		size = seq({ { 0, 0 }, { 0.3, 0.75 }, { 1, 0 } }),
		rate = 34,
		life = { 1.6, 2.2 },
		speed = { 3, 5 },
		spread = 6,
		emission = 0.85,
		brightness = 2.4,
		shape = CYLINDER,
	}, true)
	local rings = {}
	for i = 1, 4 do
		local r, imgs = disc(rig, "Rise" .. i, 3, "t95d_ring", BAND_ORDER[i], 0.08, 2)
		table.insert(rings, { part = r, images = imgs, phase = (i - 1) / 4 })
	end
	local burstP, burstImg = sprite(rig, "Sunburst", "t95d_sunburst", Vector2.new(8.2, 8.2), true, 1.95)
	burstP:SetAttribute("Glow", true) -- (energy, tinted)
	if burstImg then
		burstImg.ImageColor3 = GOLD
	end
	local burstIn, burstInImg = sprite(rig, "SunburstInner", "t95d_sunburst", Vector2.new(5.4, 5.4), true, 2.1)
	burstIn:SetAttribute("Glow", true)
	if burstInImg then
		burstInImg.ImageColor3 = GOLD_HOT
	end
	local pillarGlow, pillarGlowImg = sprite(rig, "PillarCore", "t95d_glow", Vector2.new(7.4, 7.4), true, 1.65)
	pillarGlow:SetAttribute("Glow", true)
	if pillarGlowImg then
		pillarGlowImg.ImageColor3 = GOLD_HOT
		pillarGlowImg.ImageTransparency = 0.52
	end
	local halo, haloImgs = disc(rig, "Halo", 3.6, "t95d_halo", GOLD_HOT, 0.04, 2)
	local cells = {}
	local cellTex = Auras.url("t95d_cell")
	if cellTex then
		for _, face in { TOP, BOTTOM } do
			local g = Instance.new("SurfaceGui")
			g.Name = "HaloCells" .. face.Name
			g.Face = face
			g.LightInfluence = 0
			g.Brightness = 1.9
			g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			g.CanvasSize = Vector2.new(512, 512)
			for k = 1, 24 do
				local a = (k - 1) / 24 * math.pi * 2
				local img = Instance.new("ImageLabel")
				img.Name = "Cell" .. k
				img.BackgroundTransparency = 1
				img.Image = cellTex
				img.AnchorPoint = Vector2.new(0.5, 0.5)
				img.Size = UDim2.new(0, 30, 0, 60)
				img.Position = UDim2.new(0, 256 + math.cos(a) * 202, 0, 256 + math.sin(a) * 202)
				img.Rotation = math.deg(a) + 90
				img.ImageColor3 = GOLD
				img.Parent = g
				table.insert(cells, { image = img, k = k })
			end
			g.Parent = halo
			if rig.surfaces then
				table.insert(rig.surfaces, { gui = g, tall = true })
			end
		end
	end
	shell(rig, "t95d_mote", "t95d_glow", GOLD_HOT, 10.5, BAND.hot)
	bodyEnergy(rig, "t95d_glow", GOLD_HOT)
	-- gold dust spiralling up round the column (a spinning ring of emitters)
	local dust = holder(rig, "DustRing", Vector3.new(6.4, 0.2, 6.4))
	emitter(rig, dust, "Dust", {
		texture = "t95d_mote",
		color = hot(GOLD),
		size = seq({ { 0, 0 }, { 0.2, 0.48 }, { 1, 0 } }),
		rate = 44,
		life = { 1.6, 2.2 },
		speed = { 3, 4.5 },
		spread = 4,
		emission = 0.85,
		brightness = 2.4,
		shape = DISC,
	}, true)
	-- spokes of light rising round your feet, pulsing
	local spokeFoot, spokeTop, spokes = {}, {}, {}
	for i = 1, 8 do
		spokeFoot[i] = holder(rig, "SpokeFoot" .. i)
		spokeTop[i] = holder(rig, "SpokeTop" .. i)
		spokes[i] = beam(rig, "Spoke" .. i, spokeFoot[i], spokeTop[i], "t95d_spoke", {
			width = 0.8,
			width1 = 0.12,
			length = 5,
			speed = 0,
			color = GOLD_HOT,
			transparency = 0.2,
			emission = 0.65,
			brightness = 1.9,
		})
		if spokes[i] then
			spokes[i].TextureMode = Enum.TextureMode.Stretch
		end
	end
	-- sparkle flashes round you, and light falling softly down the shaft
	local flashes = holder(rig, "Flashes", Vector3.new(7.5, 7.5, 7.5))
	table.insert(rig.followers, { part = flashes, offset = CFrame.new(0, 1.5, 0) })
	emitter(rig, flashes, "Flash", {
		texture = "t95d_mote",
		color = hot(GOLD_HOT),
		size = seq({ { 0, 0 }, { 0.3, 1.9 }, { 1, 0 } }),
		transparency = NumberSequence.new(0.1),
		rate = 7,
		life = { 0.25, 0.4 },
		speed = { 0.01, 0.02 },
		emission = 0.85,
		brightness = 2.5,
		shape = SPHERE,
		volume = true,
	}, true)
	local sky = holder(rig, "FallingLight", Vector3.new(3.2, 0.2, 3.2))
	table.insert(rig.followers, { part = sky, offset = CFrame.new(0, 12, 0) })
	emitter(rig, sky, "Falling", {
		texture = "t95d_glow",
		color = GOLD_HOT,
		size = seq({ { 0, 0.45 }, { 1, 0.9 } }),
		transparency = seq({ { 0, 1 }, { 0.2, 0.45 }, { 1, 1 } }),
		rate = 12,
		life = { 2.5, 3 },
		speed = { 3, 4 },
		spread = 5,
		emission = 0.7,
		brightness = 1.8,
		direction = Enum.NormalId.Bottom,
		shape = DISC,
	}, true)
	-- the sky gate the shaft falls from, turning; twin rune bands (waist and
	-- crown); four band-coloured light orbs with glows & ribbons on a helix
	local gate, gateImgs = disc(rig, "SkyGate", 15, "t95d_gate", GOLD_HOT, 0.12, 2)
	local runes, runeImgs = disc(rig, "RuneBand", 6.8, "t95d_runes", GOLD, 0.08, 1.95)
	local upperRunes, upperRuneImgs = disc(rig, "UpperRunes", 5.2, "t95d_runes", GOLD_HOT, 0.14, 1.9)
	local orbs = {}
	for i = 1, 4 do
		local p, img = sprite(rig, "LightOrb" .. i, "t95d_orb", Vector2.new(2.4, 2.4), true, 2)
		p:SetAttribute("Glow", true) -- (energy, tinted)
		if img then
			img.ImageColor3 = BAND_ORDER[i]
		end
		local og, ogImg = sprite(rig, "OrbGlow" .. i, "t95d_glow", Vector2.new(3.6, 3.6), true, 1.55)
		og:SetAttribute("Glow", true)
		if ogImg then
			ogImg.ImageColor3 = BAND_ORDER[i]
			ogImg.ImageTransparency = 0.45
		end
		trail(rig, p, "t95d_ribbon", BAND_ORDER[i], 0.8)
		table.insert(orbs, { part = p, glow = og, image = img, phase = (i - 1) / 4 * math.pi * 2 })
	end
	local boom = 0
	rig.step = function(t: number, dt: number, cf: CFrame)
		for i = 1, 3 do
			local a = (i - 1) / 3 * math.pi * 2 + t * 0.2
			shaftTop[i].CFrame = cf * CFrame.new(math.cos(a) * 0.8, 28, math.sin(a) * 0.8)
			shaftFoot[i].CFrame = cf * CFrame.new(math.cos(a) * 1.4, -rig.feet, math.sin(a) * 1.4)
			local bm = shafts[i]
			if bm then
				bm.Width0 = 3.2 + boom * 5
				bm.Width1 = 5.4 + boom * 7
			end
		end
		for _, r in rings do
			local u = (t * 0.4 + r.phase) % 1
			local s = 3 + u * 4.4 + boom * 12
			r.part.Size = Vector3.new(s, 0.02, s)
			r.part.CFrame = cf * CFrame.new(0, -rig.feet + 0.3 + u * (8.5 - boom * 7), 0)
			for _, img in r.images do
				img.ImageTransparency = if u < 0.1 then 1 - u / 0.1 else 0.08 + (u - 0.1) * 0.92
			end
		end
		dust.CFrame = cf * CFrame.new(0, -rig.feet + 0.4, 0) * CFrame.Angles(0, t * 2.4, 0)
		for i = 1, 8 do
			local a = (i - 1) / 8 * math.pi * 2 + t * 0.3
			local h = 3.2 + 2.2 * math.abs(math.sin(t * 1.7 + i * 0.8)) + boom * 6
			spokeFoot[i].CFrame = cf * CFrame.new(math.cos(a) * 2.9, -rig.feet + 0.2, math.sin(a) * 2.9)
			spokeTop[i].CFrame = cf * CFrame.new(math.cos(a) * 2.9, -rig.feet + 0.2 + h, math.sin(a) * 2.9)
		end
		local bPos = (cf * CFrame.new(0, 2.2, 0)).Position
		burstP.CFrame = camPush(bPos, 0.85)
		burstIn.CFrame = camPush(bPos, 0.55)
		pillarGlow.CFrame = camPush((cf * CFrame.new(0, 0.6, 0)).Position, 0.4)
		if burstImg then
			burstImg.Rotation = (t * 8) % 360
			burstImg.ImageTransparency = math.max(0.05, 0.28 - boom * 0.25)
		end
		if burstInImg then
			burstInImg.Rotation = (-t * 16) % 360
			burstInImg.ImageTransparency = math.max(0.05, 0.32 + 0.15 * math.sin(t * 2.5) - boom * 0.28)
		end
		if pillarGlowImg then
			pillarGlowImg.ImageTransparency = math.max(0.2, 0.52 + 0.12 * math.sin(t * 1.8) - boom * 0.3)
		end
		halo.CFrame = cf * CFrame.new(0, 4 + math.sin(t * 1.4) * 0.1, 0) * CFrame.Angles(0, t * 0.5, 0)
		local cycle = t % 6
		local lit = if boom > 0 then 24 else math.floor(math.min(cycle / 4.8, 1) * 24)
		local full = lit >= 24
		for _, c in cells do
			c.image.ImageTransparency = if c.k <= lit
				then (if full then math.abs(math.sin(t * 7)) * 0.25 else 0)
				else 0.85
		end
		for _, img in haloImgs do
			img.ImageTransparency = if full then 0 else 0.08
		end
		gate.Size = Vector3.new(15 + boom * 18, 0.02, 15 + boom * 18)
		gate.CFrame = cf * CFrame.new(0, 26, 0) * CFrame.Angles(0, -t * (0.25 + boom * 2.5), 0)
		for _, img in gateImgs do
			img.ImageTransparency = math.max(0, 0.12 + 0.14 * math.sin(t * 1.3) - boom * 0.12)
		end
		runes.CFrame = cf
			* CFrame.new(0, 0.2 + math.sin(t * 0.9) * 0.25, 0)
			* CFrame.Angles(math.sin(t * 0.7) * 0.08, -t * 0.7, math.cos(t * 0.6) * 0.08)
		for _, img in runeImgs do
			img.ImageTransparency = 0.08 + 0.2 * math.abs(math.sin(t * 1.1))
		end
		upperRunes.CFrame = cf
			* CFrame.new(0, 3.1 + math.cos(t * 1.1) * 0.15, 0)
			* CFrame.Angles(math.cos(t * 0.5) * 0.06, t * 0.9, -math.sin(t * 0.6) * 0.06)
		for _, img in upperRuneImgs do
			img.ImageTransparency = 0.14 + 0.22 * math.abs(math.cos(t * 1.3))
		end
		for _, o in orbs do
			local a = t * 1.5 + o.phase
			local y = -rig.feet + 1 + 4.4 * (1 + math.sin(t * 0.8 + o.phase))
			local r = 2.6 + boom * 3.8
			local pos = cf * CFrame.new(math.cos(a) * r, y, math.sin(a) * r)
			o.part.CFrame = pos
			o.glow.CFrame = camPush(pos.Position, 0.25)
			if o.image then
				o.image.ImageTransparency = 0.04 + 0.16 * math.abs(math.sin(t * 3 + o.phase))
			end
		end
		boom = math.max(0, boom - dt * 0.7)
	end
	rig.flare = function()
		-- Grand Ascension Judgment: Sky Gate opens 34 studs wide, 4 band-colored
		-- heaven pillars slam down in a diamond around you, blazing starburst corona
		-- swells overhead, and 3 staggered colossal shockwaves sweep 38 studs!
		stagedFlare(rig, 3.6, function(f)
			local pilTops, pilBots, pilBeams, haloExp, haloExpImgs, waves, starFlash, starFlashImg = flarePieces(
				rig,
				f,
				function()
					local pt, pb, pm = {}, {}, {}
					for i = 1, 4 do
						pt[i] = holder(rig, "JudgTop" .. i)
						pb[i] = holder(rig, "JudgBot" .. i)
						pm[i] = beam(rig, "JudgPillar" .. i, pt[i], pb[i], "t95d_shaft", {
							width = 3.2,
							width1 = 4.6,
							length = 12,
							speed = -10,
							color = BAND_ORDER[i],
							transparency = 1,
							emission = 0.9,
							brightness = 2.4,
						})
					end
					local he, hei = disc(rig, "AscendHalo", 4, "t95d_gate", GOLD_HOT, 1, 2.2)
					local ws = {}
					for i = 1, 3 do
						local p, imgs = disc(
							rig,
							"AscendWave" .. i,
							2,
							if i == 2 then "t95d_mandala" else "t95d_ring",
							if i == 1 then GOLD_HOT elseif i == 2 then BAND.hot else BAND.cold,
							1,
							2.2
						)
						ws[i] = { p = p, imgs = imgs, at = 0.16 + (i - 1) * 0.14 }
					end
					local sf, sfi = sprite(rig, "AscendStar", "t95d_sunburst", Vector2.new(6, 6), true, 2.3)
					sf:SetAttribute("Glow", true)
					if sfi then
						sfi.ImageColor3 = GOLD_HOT
						sfi.ImageTransparency = 1
					end
					return pt, pb, pm, he, hei, ws, sf, sfi
				end
			)
			local hit1, hit2 = false, false
			return function(k, _dt, cf)
				boom = math.max(boom, span(k, 0, 0.25) * (1 - span(k, 0.78, 1)))
				local drop = span(k, 0.08, 0.24)
				local fade = 1 - span(k, 0.72, 0.96)
				local vis = drop * fade
				for i = 1, 4 do
					local a = (i - 1) / 4 * math.pi * 2 + k * 1.4
					local rad = 8.5 + (1 - drop) * 4
					local topY = 42
					local botY = -rig.feet + (1 - drop) * 34
					pilTops[i].CFrame = cf * CFrame.new(math.cos(a) * rad, topY, math.sin(a) * rad)
					pilBots[i].CFrame = cf * CFrame.new(math.cos(a) * rad, botY, math.sin(a) * rad)
					if pilBeams[i] then
						pilBeams[i].Width0 = 2.6 + vis * 2.4
						pilBeams[i].Width1 = 3.8 + vis * 3.2
						pilBeams[i].Transparency = NumberSequence.new(1 - 0.85 * vis, 1 - 0.55 * vis)
					end
				end
				local hs = 4 + 22 * span(k, 0.18, 0.55)
				haloExp.Size = Vector3.new(hs, 0.02, hs)
				haloExp.CFrame = cf * CFrame.new(0, 4.4 + span(k, 0.18, 0.9) * 14, 0) * CFrame.Angles(0, k * 6, 0)
				local hVis = span(k, 0.18, 0.28) * (1 - span(k, 0.65, 0.92))
				for _, img in haloExpImgs do
					img.ImageTransparency = 1 - 0.92 * hVis
				end
				starFlash.CFrame = camPush((cf * CFrame.new(0, 3.8, 0)).Position, 0.9)
				if starFlashImg then
					local bb = starFlash:FindFirstChild("Sprite") :: BillboardGui
					local ss = 8 + 18 * vis
					bb.Size = UDim2.new(ss, 0, ss, 0)
					starFlashImg.Rotation = (k * 240) % 360
					starFlashImg.ImageTransparency = 1 - 0.85 * vis
				end
				for _, w in waves do
					local q = span(k, w.at, math.min(1, w.at + 0.55))
					local s = 2 + 38 * q ^ 0.55
					w.p.Size = Vector3.new(s, 0.02, s)
					w.p.CFrame = cf * CFrame.new(0, -rig.feet + 0.28, 0) * CFrame.Angles(0, k * 3, 0)
					for _, img in w.imgs do
						img.ImageTransparency = if q <= 0 or q >= 1 then 1 else 0.04 + 0.96 * q
					end
				end
				if k > 0.2 and not hit1 then
					hit1 = true
					blast(rig, f, cf * CFrame.new(0, 4.2, 0), "t95d_mote", GOLD_HOT, 95, 25)
					Auras.shake(rig, 0.7, 0.9)
				end
				if k > 0.45 and not hit2 then
					hit2 = true
					blast(rig, f, cf * CFrame.new(0, 1.8, 0), "t95d_mote", BAND.hot, 65, 20)
				end
			end
		end)
	end
end

---------------------------------------------------------------- the other auras
-- The other 18 designs live in AuraDesigns, built with this toolkit; each
-- draws only its own sheets (their prefixes join Auras.TexturePrefix).
do
	local T = {
		holder = holder,
		emitter = emitter,
		sprite = sprite,
		plate = plate,
		disc = disc,
		grounds = grounds,
		light = light,
		beam = beam,
		trail = trail,
		shell = shell,
		pullIn = pullIn,
		bodyEnergy = bodyEnergy,
		blast = blast,
		burst = burst,
		span = span,
		stagedFlare = stagedFlare,
		flarePieces = flarePieces,
		camPush = camPush,
		seq = seq,
		hot = hot,
		url = Auras.url,
		rateScale = function(): number
			return Auras.RateScale
		end,
		RateCap = Auras.RateCap,
		shake = function(rig: any, seconds: number, strength: number)
			Auras.shake(rig, seconds, strength)
		end,
		SPHERE = SPHERE,
		CYLINDER = CYLINDER,
		DISC = DISC,
		PARALLEL = PARALLEL,
		TOP = TOP,
		BOTTOM = BOTTOM,
		GOLD = GOLD,
		GOLD_HOT = GOLD_HOT,
		PINK = PINK,
		BAND = BAND,
	}
	Auras.Toolkit = T -- (PodiumFx and ClueStyles build with it too)
	local install = require(script.Parent:WaitForChild("AuraDesigns") :: any)
	for id, prefix in install(Designs, T) do
		Auras.TexturePrefix[id] = prefix
	end
end

---------------------------------------------------------------- building
local function rootOf(model: Instance): BasePart?
	local r = model:FindFirstChild("HumanoidRootPart") or (model:IsA("Model") and model.PrimaryPart) or nil
	return if r and r:IsA("BasePart") then r else nil
end

-- How far the feet are below the root (hip height + half the root).
local function feetDrop(model: Instance, root: BasePart): number
	local hum = model:FindFirstChildOfClass("Humanoid")
	local hip = 2
	if hum then
		local ok, h = pcall(function()
			return hum.HipHeight
		end)
		if ok and h and h > 0 then
			hip = h
		end
	end
	return hip + root.Size.Y / 2
end

function Auras.key(id: string, variant: string?): string
	local versions = Auras.Variants[id]
	if versions then
		local v = if variant and table.find(versions, variant) then variant else versions[1]
		return id .. "/" .. v
	end
	return id
end

function Auras.hasDesign(id: string, variant: string?): boolean
	return Designs[Auras.key(id, variant)] ~= nil
end

function Auras.remove(model: Instance)
	local rig = Auras.live[model]
	if rig then
		Auras.live[model] = nil
		clearFlare(rig)
		-- Restore camera offset if the wearer's aura was removed mid-shake
		if rig.shakeUntil and Players.LocalPlayer and rig.owner == Players.LocalPlayer.Character then
			local hum = rig.owner:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.CameraOffset = Vector3.new()
			end
		end
		-- Body energy emitters live on character body parts, not inside rig.model,
		-- so destroy them explicitly to prevent leaks when switching/previewing auras.
		if rig.envelope then
			for _, e in rig.envelope do
				if e and e.Parent then
					e:Destroy()
				end
			end
		end
		if rig.model then
			rig.model:Destroy()
		end
	end
end

-- Builds the aura `id` (version `variant`) on a character or stand. Returns
-- the rig (or nil if there's no design for it yet).
function Auras.build(model: Instance, id: string, variant: string?): any
	Auras.remove(model)
	local key = Auras.key(id, variant)
	local design = Designs[key]
	local root = rootOf(model)
	if not design or not root then
		return nil
	end
	local folder = Instance.new("Model")
	folder.Name = "Aura_" .. (string.gsub(key, "/", "_"))
	folder.Parent = workspace
	local rig = {
		key = key,
		owner = model,
		body = model,
		root = root,
		model = folder,
		feet = feetDrop(model, root),
		parts = {},
		emitters = {},
		sprites = {},
		surfaces = {},
		beams = {},
		trails = {},
		envelope = {},
		grounds = {},
		steps = {},
		followers = {},
		light = nil,
		step = nil,
		flare = nil,
		hidden = false,
	}
	local ok, err = pcall(design, rig)
	if not ok then
		Auras.lastError = key .. ": " .. tostring(err)
		for _, e in rig.envelope do
			if e and e.Parent then
				e:Destroy()
			end
		end
		folder:Destroy()
		return nil
	end
	Auras.live[model] = rig
	Auras.follow(rig, 0)
	return rig
end

local function setHidden(rig: any, hide: boolean, tallOnly: boolean)
	for _, e in rig.emitters do
		if not tallOnly or e.tall then
			e.e.Enabled = not hide
		end
	end
	for _, s in rig.sprites do
		if not tallOnly or s.tall then
			s.gui.Enabled = not hide
		end
	end
	if rig.surfaces then
		for _, sf in rig.surfaces do
			if not tallOnly or sf.tall then
				sf.gui.Enabled = not hide
			end
		end
	end
	for _, b in rig.beams do
		b.Enabled = not hide
	end
	if not tallOnly then
		for _, tr in rig.trails do
			tr.Enabled = not hide
		end
		for _, env in rig.envelope do
			if env and env.Parent then
				env.Enabled = not hide
			end
		end
		if rig.flareFolder and rig.flareFolder.Parent then
			for _, d in rig.flareFolder:GetDescendants() do
				if
					d:IsA("BillboardGui")
					or d:IsA("SurfaceGui")
					or d:IsA("ParticleEmitter")
					or d:IsA("Beam")
					or d:IsA("Trail")
					or d:IsA("PointLight")
				then
					d.Enabled = not hide
				elseif d:IsA("BasePart") then
					d.LocalTransparencyModifier = if hide then 1 else 0
				end
			end
		end
	end
	if rig.light then
		rig.light.Enabled = not hide
	end
end

-- Moves every layer with the body (and switches far auras off, and hides the
-- local player's own aura whenever the scripted chamber camera sits close to
-- their podium so massive auras never block their view of the game!).
function Auras.follow(rig: any, dt: number)
	local root = rig.root
	if not root or not root.Parent then
		return
	end
	local _, yaw, _ = root.CFrame:ToEulerAnglesYXZ()
	local cf = CFrame.new(root.CFrame.Position) * CFrame.Angles(0, yaw, 0)
	local t = now()
	local cam = workspace.CurrentCamera
	if cam then
		local d = (cam.CFrame.Position - root.CFrame.Position).Magnitude
		local far = d > Auras.FarHide
		local mine = Players.LocalPlayer and rig.owner == Players.LocalPlayer.Character
		local chamberClose = mine and cam.CameraType == Enum.CameraType.Scriptable and d < 10
		local hideAll = far or chamberClose
		local firstPerson = mine and not hideAll and d < Auras.FirstPersonReach
		if hideAll ~= rig.hidden then
			rig.hidden = hideAll
			setHidden(rig, hideAll, false)
		elseif hideAll and rig.flareFolder and rig.flareFolder.Parent then
			-- Keep newly-spawned flare effects hidden while camera sits right inside the podium
			setHidden(rig, true, false)
		end
		if not hideAll then
			if firstPerson ~= (rig.firstPerson == true) then
				rig.firstPerson = firstPerson
				setHidden(rig, firstPerson, true)
			end
		end
		if far then
			return
		end
	end
	local ok, err = pcall(function()
		for _, g in rig.grounds do
			g.part.CFrame = cf * CFrame.new(0, -rig.feet + g.lift, 0) * CFrame.Angles(0, t * g.speed, 0)
			if g.breathe and g.images then
				local alpha = math.clamp(g.breathe + 0.14 * math.sin(t * 1.8), 0.1, 0.9)
				for _, img in g.images do
					img.ImageTransparency = alpha
				end
			end
		end
		for _, f in rig.followers do
			f.part.CFrame = cf * f.offset
		end
		for _, step in rig.steps do
			step(t, cf)
		end
		if rig.step then
			rig.step(t, dt, cf)
		end
		if rig.flareStep and rig.flareFolder then
			rig.flareStep(t, dt, cf)
		end
		-- the wearer's camera shakes on a flare (their screen only)
		local hum = rig.owner:FindFirstChildOfClass("Humanoid")
		if hum and Players.LocalPlayer and rig.owner == Players.LocalPlayer.Character then
			if t < (rig.shakeUntil or 0) then
				local k = rig.shakeStrength * Auras.ShakeScale
				hum.CameraOffset = Vector3.new((math.random() - 0.5) * k, (math.random() - 0.5) * k, 0)
			elseif rig.shakeUntil then
				rig.shakeUntil = nil
				hum.CameraOffset = Vector3.new()
			end
		end
	end)
	if not ok then
		Auras.lastError = rig.key .. ": " .. tostring(err)
	end
	if rig.flareFolder and t > (rig.flareUntil or 0) then
		clearFlare(rig)
	end
end

Auras.ShakeScale = 1 -- (settings: reduced camera shake)
function Auras.shake(rig: any, seconds: number, strength: number)
	rig.shakeUntil = now() + seconds
	rig.shakeStrength = strength
end

-- Plays the aura's flare on a model (a 95% hit, a correct guess, a defence,
-- the lobby FLARE).
function Auras.flare(model: Instance): boolean
	local rig = Auras.live[model]
	if not rig or not rig.flare then
		return false
	end
	local ok, err = pcall(rig.flare, now())
	if not ok then
		Auras.lastError = rig.key .. " flare: " .. tostring(err)
		return false
	end
	Auras.Flares += 1
	return true
end

-- Builds or rebuilds a model's aura from its attributes.
local function refresh(model: Instance)
	local id = model:GetAttribute("Aura")
	if type(id) ~= "string" or id == "" then
		Auras.remove(model)
		return
	end
	local variant = model:GetAttribute("AuraVariant")
	local rig = Auras.live[model]
	local key = Auras.key(id, if type(variant) == "string" then variant else nil)
	if rig and rig.key == key then
		return
	end
	Auras.build(model, id, if type(variant) == "string" then variant else nil)
end

local watched: { [Instance]: boolean } = {}
function Auras.watch(model: Instance)
	if watched[model] then
		return
	end
	watched[model] = true
	model:GetAttributeChangedSignal("Aura"):Connect(function()
		refresh(model)
	end)
	model:GetAttributeChangedSignal("AuraVariant"):Connect(function()
		refresh(model)
	end)
	model.AncestryChanged:Connect(function(_, parent)
		if not parent then
			Auras.remove(model)
			watched[model] = nil
		end
	end)
	refresh(model)
end

function Auras.update(dt: number)
	for model, rig in Auras.live do
		if not model.Parent then
			Auras.remove(model)
		else
			Auras.follow(rig, dt)
		end
	end
end

return Auras
