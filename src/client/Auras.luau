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
local function sprite(rig: any, name: string, texture: string, size: Vector2, tall: boolean?): (Part, ImageLabel?)
	local p = holder(rig, name)
	local tex = Auras.url(texture)
	if not tex then
		return p, nil
	end
	local g = Instance.new("BillboardGui")
	g.Name = "Sprite"
	g.Size = UDim2.new(size.X, 0, size.Y, 0)
	g.LightInfluence = 0
	g.Brightness = 1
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
-- halo). Returns the part and the images (one per face).
local function plate(
	rig: any,
	name: string,
	size: Vector3,
	texture: string,
	faces: { Enum.NormalId }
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
			g.Brightness = 1
			g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
			g.PixelsPerStud = 50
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
	t.LightEmission = 0.6
	t.LightInfluence = 0
	t.Brightness = 1.2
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
				emission = 0.45,
				brightness = 1,
				shape = Enum.ParticleEmitterShape.Box,
			})
			if e then
				table.insert(rig.envelope, e)
			end
		end
	end
end

-- A flare's pieces live in their own folder and clear after `seconds`.
local function flareFolder(rig: any, seconds: number): Folder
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
Auras.Variants = { the_95 = { "A", "B", "C", "D", "E" } }
Auras.VariantNames = {
	["the_95/A"] = "CORE CROWN",
	["the_95/B"] = "HEAT RISING",
	["the_95/C"] = "LOCK-IN WHEEL",
	["the_95/D"] = "LIGHT PILLAR",
	["the_95/E"] = "WORD COMETS",
}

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
local function disc(rig: any, name: string, size: number, texture: string, colour: Color3, transparency: number)
	local p, imgs = plate(rig, name, Vector3.new(size, 0.02, size), texture, { TOP, BOTTOM })
	for _, img in imgs do
		img.ImageColor3 = colour
		img.ImageTransparency = transparency
	end
	return p, imgs
end

-- The two grounds: a dark one under a bright one, turning opposite ways.
local function grounds(rig: any, texture: string, dark: Color3, bright: Color3, darkSize: number, brightSize: number)
	local d, dImgs = plate(rig, "GroundDark", Vector3.new(darkSize, 0.04, darkSize), texture, { TOP })
	for _, img in dImgs do
		img.ImageColor3 = dark
		img.ImageTransparency = 0.1
	end
	local b, bImgs = plate(rig, "GroundBright", Vector3.new(brightSize, 0.04, brightSize), texture, { TOP })
	for _, img in bImgs do
		img.ImageColor3 = bright
		img.ImageTransparency = 0.3
	end
	rig.groundPart = d
	table.insert(rig.grounds, { part = d, lift = 0.06, speed = 0.35 })
	table.insert(rig.grounds, { part = b, lift = 0.12, speed = -0.6, images = bImgs })
	return bImgs
end

-- A pulse waving out from the feet every `period` seconds, in the band
-- colours one after another.
local function pulse(rig: any, texture: string, period: number, reach: number)
	local w, imgs = disc(rig, "Pulse", 1, texture, GOLD, 0)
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
local function shell(rig: any, mote: string, glow: string, colour: Color3, size: number)
	local h = holder(rig, "Shell", Vector3.new(size, size, size))
	table.insert(rig.followers, { part = h, offset = CFrame.new(0, 0.6, 0) })
	emitter(rig, h, "Shimmer", {
		texture = mote,
		color = hot(colour),
		size = seq({ { 0, 0 }, { 0.5, 0.6 }, { 1, 0 } }),
		transparency = seq({ { 0, 0.2 }, { 1, 0.6 } }),
		rate = 50,
		life = { 0.7, 1.1 },
		speed = { 0.01, 0.02 },
		emission = 0.8,
		brightness = 2.5,
		shape = SPHERE,
	}, true)
	emitter(rig, h, "Skin", {
		texture = glow,
		color = colour,
		size = seq({ { 0, size * 0.22 }, { 1, size * 0.3 } }),
		transparency = seq({ { 0, 1 }, { 0.4, 0.75 }, { 1, 1 } }),
		rate = 12,
		life = { 1, 1.4 },
		speed = { 0.01, 0.02 },
		emission = 0.55,
		brightness = 1.4,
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
		emission = 0.8,
		brightness = 2.5,
		orient = PARALLEL,
		shape = SPHERE,
		inward = true,
	})
end

local function bodyEnergy(rig: any, glow: string, colour: Color3)
	envelope(rig, { texture = glow, color = colour, rate = 6, size = seq({ { 0, 0.9 }, { 1, 1.5 } }), clear = 0.6 })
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

---------------------------------------------------------------- A: CORE CROWN
-- The golden Core floats over your head in a soft glow, ringed by a gyroscope
-- of segment rings; light streams into it; a well of the Core's lights turns
-- under your feet; score waves pulse out cold, warm, hot, gold. Flare (the 95%
-- beam): the rings close in on the Core, light is dragged in, the Core swells,
-- then a beam fires into the sky and a ring blasts out across the floor.
Designs["the_95/A"] = function(rig: any)
	grounds(rig, "t95a_well", DEEP_VIOLET, GOLD, 15, 10)
	pulse(rig, "t95a_wave", 2.6, 22)
	local core, coreImg = sprite(rig, "Core", "t95a_core", Vector2.new(3.6, 3.6), true)
	local glowP = sprite(rig, "CoreGlow", "t95a_glow", Vector2.new(8, 8), true)
	glowP:SetAttribute("Glow", true) -- (energy, tinted)
	local glowGui = glowP:FindFirstChild("Sprite") :: BillboardGui
	local glowImg = glowGui and glowGui:FindFirstChildOfClass("ImageLabel")
	if glowImg then
		glowImg.ImageColor3 = GOLD
		glowImg.ImageTransparency = 0.45
	end
	light(rig, core, GOLD, 16, 1)
	pullIn(rig, core, "t95a_mote", GOLD_HOT, GOLD, 26)
	emitter(rig, core, "CoinRain", {
		texture = "t95a_mote",
		color = hot(GOLD),
		size = seq({ { 0, 0.5 }, { 1, 0.2 } }),
		rate = 14,
		life = { 1.2, 1.8 },
		speed = { 1.5, 3 },
		spread = 70,
		accel = Vector3.new(0, -7, 0),
		emission = 0.7,
		brightness = 2,
	}, true)
	local rings = {}
	for i, spec in
		{
			{ size = 7, tilt = 0.4, speed = 0.9, colour = GOLD_HOT, y = 4.6 },
			{ size = 5.6, tilt = -0.6, speed = -1.3, colour = PINK, y = 4.6 },
			{ size = 10, tilt = 0.18, speed = 0.5, colour = GOLD, y = 1.2 },
		}
	do
		local r = disc(rig, "SegRing" .. i, spec.size, "t95a_segring", spec.colour, 0.1)
		table.insert(rings, { part = r, spec = spec })
	end
	shell(rig, "t95a_mote", "t95a_glow", GOLD, 10)
	bodyEnergy(rig, "t95a_glow", GOLD)
	local swell = 0
	rig.step = function(t: number, dt: number, cf: CFrame)
		local head = cf * CFrame.new(0, 4.6 + math.sin(t * 1.6) * 0.15, 0)
		core.CFrame = head
		glowP.CFrame = head
		if coreImg then
			local s = 3.6 * (1 + swell * 0.7 + math.sin(t * 3) * 0.03)
			local bb = core:FindFirstChild("Sprite") :: BillboardGui
			bb.Size = UDim2.new(s, 0, s, 0)
		end
		for _, r in rings do
			local sp = r.spec
			local centre = if sp.y > 3 then head else cf * CFrame.new(0, sp.y, 0)
			r.part.CFrame = centre * CFrame.Angles(0, t * sp.speed, 0) * CFrame.Angles(sp.tilt, 0, 0)
		end
		swell = math.max(0, swell - dt * 0.8)
	end
	rig.flare = function()
		stagedFlare(rig, 2.4, function(f)
			local closing = {}
			for i = 1, 3 do
				local p, imgs = disc(rig, "FlareRing" .. i, 12, "t95a_segring", GOLD, 1)
				p.Parent = f
				closing[i] = { p = p, imgs = imgs, at = (i - 1) * 0.15 }
			end
			local beamBase = holder(rig, "BeamBase")
			beamBase.Parent = f
			local beamTop = holder(rig, "BeamTop")
			beamTop.Parent = f
			local bm = beam(rig, "Beam95", beamBase, beamTop, "t95a_beam", {
				width = 0.1,
				length = 10,
				speed = 6,
				color = GOLD_HOT,
				transparency = 0.1,
				emission = 0.7,
				brightness = 2.5,
			})
			local wave, waveImgs = disc(rig, "FlareWave", 2, "t95a_wave", GOLD, 1)
			wave.Parent = f
			local fired = false
			return function(k, _dt, cf)
				local head = cf * CFrame.new(0, 4.6, 0)
				for _, r in closing do
					local q = span(k, r.at, r.at + 0.35)
					local s = 14 * (1 - q) + 1
					r.p.Size = Vector3.new(s, 0.02, s)
					r.p.CFrame = head * CFrame.Angles(0, k * 12, 0) * CFrame.Angles(0.5 * (r.at * 4 - 1), 0, 0)
					for _, img in r.imgs do
						img.ImageTransparency = if q <= 0 or q >= 1 then 1 else 0.05
					end
				end
				swell = math.max(swell, span(k, 0, 0.5))
				beamBase.CFrame = head
				beamTop.CFrame = head * CFrame.new(0, 60, 0)
				if bm then
					local on = span(k, 0.5, 0.58) * (1 - span(k, 0.85, 1))
					bm.Width0 = 0.1 + on * 3.2
					bm.Width1 = 0.1 + on * 1.6
				end
				local q = span(k, 0.52, 1)
				local s = 2 + 30 * q ^ 0.6
				wave.Size = Vector3.new(s, 0.02, s)
				wave.CFrame = cf * CFrame.new(0, -rig.feet + 0.3, 0)
				for _, img in waveImgs do
					img.ImageTransparency = if q <= 0 then 1 else 0.05 + 0.95 * q
				end
				if k > 0.5 and not fired then
					fired = true
					blast(rig, f, head, "t95a_mote", GOLD, 70, 22)
				end
			end
		end)
	end
end

---------------------------------------------------------------- B: HEAT RISING
-- The 95% scale climbing through you: a tornado of twisting tendrils that run
-- cold blue at your feet to gold over your head, embers rising and turning
-- gold as they climb, band rings of beads lifting off the floor, a whirl
-- turning under you. Flare: the whole column floods gold and erupts.
Designs["the_95/B"] = function(rig: any)
	grounds(rig, "t95b_whirl", DEEP_BLUE, BAND.warm, 14, 9)
	pulse(rig, "t95b_band", 3, 18)
	local base = holder(rig, "TornadoBase", Vector3.new(4, 0.2, 4))
	table.insert(rig.followers, { part = base, offset = CFrame.new(0, -rig.feet + 0.4, 0) })
	light(rig, base, BAND.hot, 14, 1)
	-- the tendrils: curved beams from the feet up, round you
	local tendrils = {}
	for i = 1, 6 do
		local a = holder(rig, "TendrilFoot" .. i)
		local b = holder(rig, "TendrilTop" .. i)
		local bm = beam(rig, "Tendril" .. i, a, b, "t95b_twist", {
			width = 0.9,
			width1 = 0.4,
			length = 5,
			speed = 2.2,
			color = BAND.cold,
			transparency = 0.15,
			emission = 0.35,
			brightness = 1.2,
		})
		if bm then
			bm.Color = bandSeq()
			bm.Segments = 12
		end
		table.insert(tendrils, { a = a, b = b, bm = bm, phase = (i - 1) / 6 })
	end
	emitter(rig, base, "Embers", {
		texture = "t95b_ember",
		color = bandSeq(),
		size = seq({ { 0, 0.5 }, { 0.6, 0.6 }, { 1, 0 } }),
		rate = 40,
		life = { 1.4, 2 },
		speed = { 3.5, 5.5 },
		spread = 8,
		emission = 0.75,
		brightness = 2,
		orient = PARALLEL,
		shape = CYLINDER,
	}, true)
	local rings = {}
	for i = 1, 4 do
		local r, imgs = disc(rig, "BandRing" .. i, 3, "t95b_band", BAND_ORDER[i], 0.1)
		table.insert(rings, { part = r, images = imgs, phase = (i - 1) / 4, colour = BAND_ORDER[i] })
	end
	local core = holder(rig, "HeatCore")
	table.insert(rig.followers, { part = core, offset = CFrame.new(0, 3, 0) })
	pullIn(rig, core, "t95b_mote", BAND.cold, BAND.hot, 20)
	shell(rig, "t95b_mote", "t95b_glow", BAND.hot, 9)
	bodyEnergy(rig, "t95b_glow", BAND.warm)
	local flood = 0
	rig.step = function(t: number, dt: number, cf: CFrame)
		for _, td in tendrils do
			local a0 = td.phase * math.pi * 2 + t * 1.6
			td.a.CFrame = cf * CFrame.new(math.cos(a0) * 1.6, -rig.feet + 0.2, math.sin(a0) * 1.6)
			local a1 = a0 + 2.2
			local r1 = 3.4 + flood * 2
			td.b.CFrame = cf * CFrame.new(math.cos(a1) * r1, 6.8 + flood * 3, math.sin(a1) * r1)
			if td.bm then
				td.bm.CurveSize0 = 3
				td.bm.CurveSize1 = -2
				td.bm.Width0 = 0.9 + flood * 1.2
				td.bm.Width1 = 0.4 + flood * 1.5
			end
		end
		for _, r in rings do
			local u = (t * 0.35 + r.phase) % 1
			local s = 2.6 + u * 3.4 + flood * 6
			r.part.Size = Vector3.new(s, 0.02, s)
			r.part.CFrame = cf * CFrame.new(0, -rig.feet + 0.3 + u * 7.5, 0) * CFrame.Angles(0, t, 0)
			for _, img in r.images do
				img.ImageTransparency = if u < 0.1 then 1 - u / 0.1 else 0.1 + (u - 0.1)
				img.ImageColor3 = r.colour:Lerp(GOLD, flood)
			end
		end
		flood = math.max(0, flood - dt * 0.6)
	end
	rig.flare = function()
		stagedFlare(rig, 2.4, function(f)
			local column = holder(rig, "Column")
			column.Parent = f
			local done = false
			return function(k, _dt, cf)
				flood = math.max(flood, span(k, 0, 0.4))
				column.CFrame = cf * CFrame.new(0, 3, 0)
				if k > 0.4 and not done then
					done = true
					blast(rig, f, column.CFrame, "t95b_mote", GOLD, 90, 24)
					blast(rig, f, column.CFrame * CFrame.new(0, 3, 0), "t95b_ember", BAND.hot, 40, 18)
				end
			end
		end)
	end
end

---------------------------------------------------------------- C: LOCK-IN WHEEL
-- A great wheel of 24 light cells stands behind you like the Core's own ring:
-- its cells light in a chase, blue, then orange, pink and gold, until the
-- whole wheel locks in and flashes gold; light spokes join it to your back;
-- gold flames lick up off your shoulders; a ticked seal turns under you.
-- Flare: the wheel slams full, spins up and launches out as a shockwave.
Designs["the_95/C"] = function(rig: any)
	grounds(rig, "t95c_seal", DEEP_GOLD, GOLD, 14, 10)
	pulse(rig, "t95c_seal", 2.8, 16)
	local wheel, wheelImgs =
		plate(rig, "Wheel", Vector3.new(9, 9, 0.02), "t95c_wheel", { Enum.NormalId.Front, Enum.NormalId.Back })
	for _, img in wheelImgs do
		img.ImageColor3 = GOLD_HOT
		img.ImageTransparency = 0.1
	end
	-- the cells: lit images round the wheel (both faces)
	local cells = {}
	local cellTex = Auras.url("t95c_cell")
	if cellTex then
		for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
			local g = Instance.new("SurfaceGui")
			g.Name = "Cells" .. face.Name
			g.Face = face
			g.LightInfluence = 0
			g.Brightness = 1.4
			g.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			g.CanvasSize = Vector2.new(1024, 1024)
			for k = 1, 24 do
				local a = (k - 1) / 24 * math.pi * 2 - math.pi / 2
				local img = Instance.new("ImageLabel")
				img.Name = "Cell" .. k
				img.BackgroundTransparency = 1
				img.Image = cellTex
				img.AnchorPoint = Vector2.new(0.5, 0.5)
				img.Size = UDim2.new(0, 70, 0, 140)
				img.Position = UDim2.new(0, 512 + math.cos(a) * 410, 0, 512 + math.sin(a) * 410)
				img.Rotation = math.deg(a) + 90
				img.ImageTransparency = 1
				img.Parent = g
				table.insert(cells, { image = img, k = k })
			end
			g.Parent = wheel
		end
	end
	light(rig, wheel, GOLD, 15, 1)
	emitter(rig, wheel, "RimSparks", {
		texture = "t95c_mote",
		color = hot(GOLD),
		size = seq({ { 0, 0 }, { 0.4, 0.5 }, { 1, 0 } }),
		rate = 30,
		life = { 0.6, 1 },
		speed = { 0.5, 1.5 },
		emission = 0.8,
		brightness = 2.4,
		shape = DISC,
		direction = Enum.NormalId.Front,
	}, true)
	-- spokes of light from your back to the wheel
	local back = holder(rig, "Back")
	local spokes = {}
	for i = 1, 4 do
		local tip = holder(rig, "SpokeTip" .. i)
		local bm = beam(rig, "Spoke" .. i, back, tip, "t95c_spoke", {
			width = 0.25,
			length = 2,
			speed = 0,
			color = GOLD,
			transparency = 0.4,
			emission = 0.6,
			brightness = 1.4,
		})
		table.insert(spokes, { tip = tip, a = (i - 1) * math.pi / 2 + math.pi / 4, bm = bm })
	end
	-- flames off the shoulders
	for _, side in { -1, 1 } do
		local sh = holder(rig, "Shoulder" .. side, Vector3.new(0.8, 0.2, 0.8))
		table.insert(rig.followers, { part = sh, offset = CFrame.new(side * 1.1, 1.6, 0.2) })
		emitter(rig, sh, "Flame", {
			texture = "t95c_flame",
			color = ColorSequence.new(GOLD_HOT, Color3.fromRGB(255, 120, 30)),
			size = seq({ { 0, 1.1 }, { 1, 0.2 } }),
			transparency = seq({ { 0, 0.4 }, { 0.6, 0.55 }, { 1, 1 } }),
			rate = 18,
			life = { 0.5, 0.8 },
			speed = { 2.5, 4 },
			spread = 10,
			emission = 0.6,
			brightness = 1.6,
			shape = DISC,
		}, true)
	end
	shell(rig, "t95c_mote", "t95c_glow", GOLD, 9)
	bodyEnergy(rig, "t95c_glow", GOLD)
	local slam = 0
	local spin = 0
	rig.step = function(t: number, dt: number, cf: CFrame)
		local at = cf * CFrame.new(0, 2.6, 1.6)
		spin += dt * (0.25 + slam * 6)
		wheel.CFrame = at * CFrame.Angles(0, 0, spin)
		back.CFrame = cf * CFrame.new(0, 1.2, 0.6)
		for _, sp in spokes do
			local a = sp.a + spin
			sp.tip.CFrame = at * CFrame.new(math.cos(a) * 3.3, math.sin(a) * 3.3, 0)
		end
		-- the chase: 24 cells over 4.8 s, hold full 1.2 s (a flash), reset
		local cycle = t % 6
		local lit = if slam > 0 then 24 else math.floor(math.min(cycle / 4.8, 1) * 24)
		local full = lit >= 24
		for _, c in cells do
			local band = BAND_ORDER[math.min(4, math.floor((c.k - 1) / 6) + 1)]
			c.image.ImageColor3 = if full then GOLD_HOT else band
			c.image.ImageTransparency = if c.k <= lit
				then (if full then math.abs(math.sin(t * 8)) * 0.35 else 0.05)
				else 0.85
		end
		for _, img in wheelImgs do
			img.ImageTransparency = if full then 0 else 0.15
		end
		slam = math.max(0, slam - dt * 0.5)
	end
	rig.flare = function()
		stagedFlare(rig, 2.4, function(f)
			local ring, imgs = plate(
				rig,
				"Shockwave",
				Vector3.new(9, 9, 0.02),
				"t95c_wheel",
				{ Enum.NormalId.Front, Enum.NormalId.Back }
			)
			ring.Parent = f
			for _, img in imgs do
				img.ImageColor3 = GOLD
				img.ImageTransparency = 1
			end
			local done = false
			return function(k, _dt, cf)
				slam = math.max(slam, span(k, 0, 0.3))
				local q = span(k, 0.35, 1)
				local s = 9 + 34 * q ^ 0.7
				ring.Size = Vector3.new(s, s, 0.02)
				ring.CFrame = cf * CFrame.new(0, 2.6, 1.6 - q * 6)
				for _, img in imgs do
					img.ImageTransparency = if q <= 0 then 1 else 0.05 + 0.95 * q
				end
				if k > 0.35 and not done then
					done = true
					blast(rig, f, cf * CFrame.new(0, 2.6, 1.6), "t95c_mote", GOLD, 80, 22)
				end
			end
		end)
	end
end

---------------------------------------------------------------- D: LIGHT PILLAR
-- A shaft of light falls on you from the sky; rings in the scale's colours
-- climb it one after another; a sunburst turns behind your head under a halo
-- whose cells fill like the Core's lights; motes rise through the shaft; a
-- mandala turns under you. Flare: the halo fills at once, the shaft floods
-- wide and every ring blasts out across the floor.
Designs["the_95/D"] = function(rig: any)
	grounds(rig, "t95d_mandala", DEEP_GOLD, GOLD_HOT, 15, 10)
	pulse(rig, "t95d_ring", 3.2, 18)
	local shaftTop = {}
	local shaftFoot = {}
	local shafts = {}
	for i = 1, 3 do
		shaftTop[i] = holder(rig, "ShaftTop" .. i)
		shaftFoot[i] = holder(rig, "ShaftFoot" .. i)
		local bm = beam(rig, "Shaft" .. i, shaftTop[i], shaftFoot[i], "t95d_shaft", {
			width = 3,
			width1 = 5,
			length = 12,
			speed = -1.5,
			color = GOLD_HOT,
			transparency = 0.6,
			emission = 0.55,
			brightness = 1.6,
		})
		if bm then
			bm.Transparency = NumberSequence.new(0.85, 0.5)
		end
		shafts[i] = bm
	end
	local foot = holder(rig, "PillarFoot", Vector3.new(3, 0.2, 3))
	table.insert(rig.followers, { part = foot, offset = CFrame.new(0, -rig.feet + 0.3, 0) })
	light(rig, foot, GOLD_HOT, 16, 1)
	emitter(rig, foot, "Motes", {
		texture = "t95d_mote",
		color = hot(GOLD),
		size = seq({ { 0, 0 }, { 0.3, 0.7 }, { 1, 0 } }),
		rate = 30,
		life = { 1.6, 2.2 },
		speed = { 3, 5 },
		spread = 6,
		emission = 0.8,
		brightness = 2.4,
		shape = CYLINDER,
	}, true)
	local rings = {}
	for i = 1, 4 do
		local r, imgs = disc(rig, "Rise" .. i, 3, "t95d_ring", BAND_ORDER[i], 0.1)
		table.insert(rings, { part = r, images = imgs, phase = (i - 1) / 4 })
	end
	local burstP, burstImg = sprite(rig, "Sunburst", "t95d_sunburst", Vector2.new(7, 7), true)
	burstP:SetAttribute("Glow", true) -- (energy, tinted)
	if burstImg then
		burstImg.ImageColor3 = GOLD
	end
	local halo, haloImgs = disc(rig, "Halo", 3.4, "t95d_halo", GOLD_HOT, 0.05)
	local cells = {}
	local cellTex = Auras.url("t95d_cell")
	if cellTex then
		for _, face in { TOP, BOTTOM } do
			local g = Instance.new("SurfaceGui")
			g.Name = "HaloCells" .. face.Name
			g.Face = face
			g.LightInfluence = 0
			g.Brightness = 1.4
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
		end
	end
	shell(rig, "t95d_mote", "t95d_glow", GOLD_HOT, 9)
	bodyEnergy(rig, "t95d_glow", GOLD_HOT)
	local boom = 0
	rig.step = function(t: number, dt: number, cf: CFrame)
		for i = 1, 3 do
			local a = (i - 1) / 3 * math.pi * 2 + t * 0.2
			shaftTop[i].CFrame = cf * CFrame.new(math.cos(a) * 0.8, 28, math.sin(a) * 0.8)
			shaftFoot[i].CFrame = cf * CFrame.new(math.cos(a) * 1.4, -rig.feet, math.sin(a) * 1.4)
			local bm = shafts[i]
			if bm then
				bm.Width0 = 3 + boom * 5
				bm.Width1 = 5 + boom * 7
			end
		end
		for _, r in rings do
			local u = (t * 0.4 + r.phase) % 1
			local s = 3 + u * 4 + boom * 12
			r.part.Size = Vector3.new(s, 0.02, s)
			r.part.CFrame = cf * CFrame.new(0, -rig.feet + 0.3 + u * (8 - boom * 7), 0)
			for _, img in r.images do
				img.ImageTransparency = if u < 0.1 then 1 - u / 0.1 else 0.1 + (u - 0.1) * 0.9
			end
		end
		burstP.CFrame = cf * CFrame.new(0, 2.2, 0.9)
		if burstImg then
			burstImg.Rotation = (t * 8) % 360
			burstImg.ImageTransparency = 0.35 - boom * 0.3
		end
		halo.CFrame = cf * CFrame.new(0, 3.9 + math.sin(t * 1.4) * 0.1, 0) * CFrame.Angles(0, t * 0.5, 0)
		local cycle = t % 6
		local lit = if boom > 0 then 24 else math.floor(math.min(cycle / 4.8, 1) * 24)
		local full = lit >= 24
		for _, c in cells do
			c.image.ImageTransparency = if c.k <= lit
				then (if full then math.abs(math.sin(t * 7)) * 0.3 else 0)
				else 0.85
		end
		for _, img in haloImgs do
			img.ImageTransparency = if full then 0 else 0.1
		end
		boom = math.max(0, boom - dt * 0.7)
	end
	rig.flare = function()
		stagedFlare(rig, 2.4, function(f)
			local done = false
			return function(k, _dt, cf)
				boom = math.max(boom, span(k, 0, 0.35))
				if k > 0.3 and not done then
					done = true
					blast(rig, f, cf * CFrame.new(0, 3.9, 0), "t95d_mote", GOLD, 80, 20)
				end
			end
		end)
	end
end

---------------------------------------------------------------- E: WORD COMETS
-- Letters written in light, H I T 9 5, streak round you as comets on two
-- tilted orbits, each with a tail; a gold gem heart glows at your chest and
-- pulls light into itself; orbit rings turn under your feet. Flare: the
-- letters swing into a row over your head spelling HIT 95, flash, then dive
-- into the heart, which bursts.
Designs["the_95/E"] = function(rig: any)
	grounds(rig, "t95e_seal", DEEP_VIOLET, PINK, 14, 9)
	pulse(rig, "t95e_seal", 3, 14)
	local heart, heartImg = sprite(rig, "Heart", "t95e_heart", Vector2.new(2, 2), false)
	local heartGlow = sprite(rig, "HeartGlow", "t95e_glow", Vector2.new(6, 6), false)
	heartGlow:SetAttribute("Glow", true) -- (energy, tinted)
	local hgGui = heartGlow:FindFirstChild("Sprite") :: BillboardGui
	local hgImg = hgGui and hgGui:FindFirstChildOfClass("ImageLabel")
	if hgImg then
		hgImg.ImageColor3 = PINK
		hgImg.ImageTransparency = 0.45
	end
	light(rig, heart, PINK, 14, 1)
	pullIn(rig, heart, "t95e_mote", GOLD_HOT, PINK, 24)
	local LETTERS = { "h", "i", "t", "9", "5" }
	local COLS = { PINK, BAND.cold, BAND.warm, GOLD, GOLD }
	local comets = {}
	for i, l in LETTERS do
		local p, img = sprite(rig, "Glyph_" .. l, "t95e_glyph_" .. l, Vector2.new(2.2, 2.2), true)
		p:SetAttribute("Glow", true) -- (energy, tinted)
		if img then
			img.ImageColor3 = COLS[i]
		end
		local tail = holder(rig, "Tail_" .. l)
		local bm = beam(rig, "CometTail_" .. l, p, tail, "t95e_comet", {
			width = 1.3,
			width1 = 0.1,
			length = 3,
			speed = 0,
			color = COLS[i],
			transparency = 0.15,
			emission = 0.7,
			brightness = 1.8,
		})
		if bm then
			bm.TextureMode = Enum.TextureMode.Stretch
		end
		emitter(rig, p, "Sparks", {
			texture = "t95e_mote",
			color = hot(COLS[i]),
			size = seq({ { 0, 0.45 }, { 1, 0 } }),
			rate = 12,
			life = { 0.4, 0.7 },
			speed = { 0.5, 1 },
			spread = 180,
			emission = 0.8,
			brightness = 2.2,
		}, true)
		table.insert(comets, { part = p, tail = tail, i = i })
	end
	shell(rig, "t95e_mote", "t95e_glow", PINK, 9)
	bodyEnergy(rig, "t95e_glow", PINK)
	local spell = -1
	local function orbitPos(cf: CFrame, i: number, t: number): CFrame
		local orbit = if i % 2 == 0 then 1 else 0
		local a = t * (1.1 + orbit * 0.3) + i * math.pi * 2 / 5
		local tilt = if orbit == 1 then 0.5 else -0.35
		return cf * CFrame.new(0, 1.4, 0) * CFrame.Angles(tilt, 0, 0) * CFrame.new(math.cos(a) * 4, 0, math.sin(a) * 4)
	end
	rig.step = function(t: number, dt: number, cf: CFrame)
		local chest = cf * CFrame.new(0, 0.6, -1.3)
		heart.CFrame = chest
		heartGlow.CFrame = chest
		local pulse2 = 1 + math.sin(t * 4) * 0.08 + (if spell > 1.6 then math.max(0, 1 - (spell - 1.6)) * 1.5 else 0)
		if heartImg then
			local bb = heart:FindFirstChild("Sprite") :: BillboardGui
			bb.Size = UDim2.new(2 * pulse2, 0, 2 * pulse2, 0)
		end
		for _, c in comets do
			local pos = orbitPos(cf, c.i, t)
			local behind = orbitPos(cf, c.i, t - 0.35)
			if spell >= 0 then
				local row = cf * CFrame.new((c.i - 3) * 2.2 + (if c.i >= 4 then 0.8 else 0), 5, 0)
				if spell < 0.6 then
					pos = pos:Lerp(row, spell / 0.6)
				elseif spell < 1.6 then
					pos = row
				else
					pos = row:Lerp(chest, math.min(1, (spell - 1.6) / 0.35))
				end
				behind = pos * CFrame.new(0, 1.5, 0)
			end
			c.part.CFrame = pos
			c.tail.CFrame = behind
		end
		if spell >= 0 then
			spell += dt
			if spell > Auras.FlareSeconds then
				spell = -1
			end
		end
	end
	rig.flare = function()
		stagedFlare(rig, 2.4, function(f)
			spell = 0
			local done = false
			return function(k, _dt, _cf)
				if k > 0.75 and not done then
					done = true
					blast(rig, f, heart.CFrame, "t95e_mote", GOLD, 90, 22)
					blast(rig, f, heart.CFrame, "t95e_mote", PINK, 40, 14)
				end
			end
		end)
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
	for _, b in rig.beams do
		b.Enabled = not hide
	end
	if rig.light then
		rig.light.Enabled = not hide
	end
end

-- Moves every layer with the body (and switches far auras off).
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
		local firstPerson = mine and d < Auras.FirstPersonReach
		if far ~= rig.hidden then
			rig.hidden = far
			setHidden(rig, far, false)
		end
		if not far then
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
		rig.flareFolder:Destroy()
		rig.flareFolder = nil
		rig.flareStep = nil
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
