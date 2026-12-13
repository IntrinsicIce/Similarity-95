--!nocheck
-- Live 3D Podium Effects (Showtime 2.0): every collectible podium skin gets
-- bespoke animated 3D geometry, glowing orbital halos, neon rings, and (on
-- top tiers) multi-layered particle storms + scoring explosions! Built with
-- Auras' toolkit so every skin strictly obeys the effect rules (locked,
-- unlit, under rate cap, solid sprites white-tinted, lights <= 1.5) and draws
-- only its own texture sheets (PodiumFx.Prefix).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local PodiumLooks = require(Shared:WaitForChild("PodiumLooks") :: any)
local Meshes = require(Shared:WaitForChild("Meshes") :: any)
local Auras = require(script.Parent:WaitForChild("Auras") :: any)

local PodiumFx = {}
PodiumFx.Prefix = {
	bubblegum = "pfx_gum_",
	candy_stripe = "pfx_candy_",
	ocean = "pfx_ocean_",
	retro_arcade = "pfx_arcade_",
	neon_grid = "pfx_neon_",
	frost = "pfx_frost_",
	lava = "pfx_lava_",
	galaxy = "pfx_galaxy_",
	gold_rush = "pfx_gold_",
	royal = "pfx_royal_",
	vip_podium = "pfx_vip_",
}
PodiumFx.live = {} :: { any }
PodiumFx.lastError = nil :: string?
PodiumFx.clock = nil :: (() -> number)?

local function now(): number
	return if PodiumFx.clock then PodiumFx.clock() else os.clock()
end

local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function liftTop(lift: BasePart): CFrame
	return lift.CFrame * CFrame.Angles(0, 0, -math.pi / 2)
end

-- Creates a non-colliding anchored 3D accent piece parented to `rig.model`.
local function piece(
	rig,
	name: string,
	size: Vector3,
	color: Color3,
	mat: Enum.Material?,
	shape: Enum.PartType?,
	tr: number?
): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.Shape = shape or Enum.PartType.Block
	p.Size = size
	p.Color = color
	p.Material = mat or Enum.Material.Neon
	p.Transparency = tr or 0
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = rig.model
	table.insert(rig.parts, p)
	return p
end

local function ringMesh(
	rig,
	name: string,
	radius: number,
	tube: number,
	color: Color3,
	mat: Enum.Material?,
	tr: number?
): BasePart
	local r = Meshes.ring(radius, tube)
	r.Name = name
	r.Color = color
	r.Material = mat or Enum.Material.Neon
	r.Transparency = tr or 0
	r.CanCollide = false
	r.CanQuery = false
	r.Parent = rig.model
	table.insert(rig.parts, r)
	return r
end

local Build = {}

---------------------------------------------------------------- LOWER-TIER 3D PODIUM SPECTACLES

-- BUBBLEGUM: glossy candy-pink halo ring + 6 buoyant iridescent bubblegum orbs rising & swelling
Build.bubblegum = function(rig, T)
	local PINK = C(255, 118, 198)
	local HOT = C(255, 76, 174)
	local halo = ringMesh(rig, "GumHalo", 4.15, 0.16, PINK, Enum.Material.Neon, 0.15)
	local orbs = {}
	for i = 1, 6 do
		local sz = 0.55 + (i % 3) * 0.22
		orbs[i] = {
			part = piece(
				rig,
				"GumOrb" .. i,
				Vector3.new(sz, sz, sz),
				if i % 2 == 0 then PINK else HOT,
				Enum.Material.Glass,
				Enum.PartType.Ball,
				0.25
			),
			phase = i * 1.05,
			rad = 3.2 + (i % 2) * 0.7,
			sz = sz,
		}
	end
	T.light(rig, halo, PINK, 11, 0.85)
	rig.step = function(t, lift, _lectern)
		local top = liftTop(lift)
		halo.CFrame = top * CFrame.new(0, 0.35 + math.sin(t * 2.2) * 0.08, 0) * CFrame.Angles(0, t * 0.6, 0)
		for _, o in orbs do
			local a = t * 0.85 + o.phase
			local rise = ((t * 0.7 + o.phase) % 2.4)
			local pulse = 1 + 0.18 * math.sin(t * 4 + o.phase)
			o.part.Size = Vector3.new(o.sz * pulse, o.sz * pulse, o.sz * pulse)
			o.part.CFrame = top * CFrame.new(math.cos(a) * o.rad, 0.6 + rise * 1.4, math.sin(a) * o.rad)
		end
	end
end

-- CANDY STRIPE: twin counter-rotating peppermint rings + 6 orbiting red & white peppermint tokens
Build.candy_stripe = function(rig, T)
	local RED = C(255, 58, 92)
	local WHITE = C(255, 248, 250)
	local r1 = ringMesh(rig, "MintRing1", 4.2, 0.18, RED, Enum.Material.Neon, 0.1)
	local r2 = ringMesh(rig, "MintRing2", 3.9, 0.12, WHITE, Enum.Material.Neon, 0.15)
	local mints = {}
	for i = 1, 6 do
		mints[i] = piece(
			rig,
			"Peppermint" .. i,
			Vector3.new(0.22, 0.72, 0.72),
			if i % 2 == 0 then RED else WHITE,
			Enum.Material.Neon,
			Enum.PartType.Cylinder,
			0.1
		)
	end
	T.light(rig, r1, RED, 10, 0.8)
	rig.step = function(t, lift, _lectern)
		local top = liftTop(lift)
		r1.CFrame = top * CFrame.new(0, 0.32, 0) * CFrame.Angles(math.rad(6), t * 1.4, 0)
		r2.CFrame = top * CFrame.new(0, 0.52, 0) * CFrame.Angles(math.rad(-6), -t * 1.8, 0)
		for i, m in mints do
			local a = t * 1.3 + i * (math.pi * 2 / 6)
			m.CFrame = top
				* CFrame.new(math.cos(a) * 3.85, 1.3 + math.sin(t * 3 + i) * 0.35, math.sin(a) * 3.85)
				* CFrame.Angles(0, a + t * 2, math.rad(20))
		end
	end
end

-- OCEAN: undulating aqua wave rings rippling up the lift + 6 glowing sea-pearl droplets
Build.ocean = function(rig, T)
	local AQUA = C(42, 232, 255)
	local DEEP = C(28, 132, 255)
	local waves = {}
	for i = 1, 3 do
		waves[i] = ringMesh(
			rig,
			"WaveRing" .. i,
			4.0 + i * 0.25,
			0.14,
			if i % 2 == 0 then AQUA else DEEP,
			Enum.Material.Neon,
			0.2
		)
	end
	local pearls = {}
	for i = 1, 6 do
		pearls[i] = piece(
			rig,
			"SeaPearl" .. i,
			Vector3.new(0.45, 0.45, 0.45),
			AQUA,
			Enum.Material.Neon,
			Enum.PartType.Ball,
			0.2
		)
	end
	T.light(rig, waves[1], AQUA, 12, 0.9)
	rig.step = function(t, lift, _lectern)
		local top = liftTop(lift)
		for i, w in waves do
			local h = 0.28 + ((t * 0.9 + i * 0.7) % 2.1)
			local tilt = math.sin(t * 2.2 + i) * 0.12
			w.CFrame = top * CFrame.new(0, h, 0) * CFrame.Angles(tilt, t * (0.5 + i * 0.2), -tilt)
		end
		for i, p in pearls do
			local a = t * 1.1 + i * (math.pi * 2 / 6)
			p.CFrame = top
				* CFrame.new(math.cos(a) * 3.55, 1.5 + math.sin(t * 2.8 + i * 1.1) * 0.65, math.sin(a) * 3.55)
		end
	end
end

-- RETRO ARCADE: glowing synthwave floor marquee + 6 orbiting 8-bit pixel power-up cubes!
Build.retro_arcade = function(rig, T)
	local MAG = C(255, 79, 168)
	local CYAN = C(63, 224, 255)
	local GOLD = C(255, 214, 62)
	local ring = ringMesh(rig, "ArcadeRim", 4.3, 0.18, MAG, Enum.Material.Neon, 0.08)
	local cubes = {}
	local cols = { MAG, CYAN, GOLD, C(82, 245, 138), MAG, CYAN }
	for i = 1, 6 do
		cubes[i] = piece(
			rig,
			"PixelCube" .. i,
			Vector3.new(0.56, 0.56, 0.56),
			cols[i],
			Enum.Material.Neon,
			Enum.PartType.Block,
			0.05
		)
	end
	T.light(rig, ring, MAG, 12, 0.95)
	rig.step = function(t, lift, _lectern)
		local top = liftTop(lift)
		ring.CFrame = top * CFrame.new(0, 0.28, 0)
		for i, cb in cubes do
			local a = t * 1.35 + i * (math.pi * 2 / 6)
			local stepY = 1.1 + math.floor((math.sin(t * 4 + i) + 1) * 2.5) * 0.25
			cb.CFrame = top
				* CFrame.new(math.cos(a) * 3.8, stepY, math.sin(a) * 3.8)
				* CFrame.Angles(t * 2.2, t * 2.8 + i, 0)
		end
	end
end

-- NEON GRID: dual counter-rotating cyber cyan & hot-pink synthwave rings + 4 pulsing laser corner pillars!
Build.neon_grid = function(rig, T)
	local CYAN = C(63, 232, 255)
	local PINK = C(255, 72, 174)
	local r1 = ringMesh(rig, "GridRingA", 4.35, 0.16, CYAN, Enum.Material.Neon, 0.05)
	local r2 = ringMesh(rig, "GridRingB", 4.05, 0.12, PINK, Enum.Material.Neon, 0.1)
	local pillars = {}
	for i = 1, 4 do
		pillars[i] = piece(
			rig,
			"LaserBar" .. i,
			Vector3.new(0.16, 4.2, 0.16),
			if i % 2 == 0 then PINK else CYAN,
			Enum.Material.Neon,
			Enum.PartType.Block,
			0.15
		)
	end
	T.light(rig, r1, CYAN, 13, 1.05)
	rig.step = function(t, lift, _lectern)
		local top = liftTop(lift)
		r1.CFrame = top * CFrame.new(0, 0.26, 0) * CFrame.Angles(0, t * 1.2, 0)
		r2.CFrame = top * CFrame.new(0, 2.2 + math.sin(t * 2.6) * 0.85, 0) * CFrame.Angles(0, -t * 1.6, 0)
		for i, pl in pillars do
			local a = t * 0.55 + i * (math.pi / 2)
			pl.CFrame = top * CFrame.new(math.cos(a) * 4.1, 2.35, math.sin(a) * 4.1)
		end
	end
end

-- FROST: crystalline glacial floor aura + 6 orbiting diamond ice shards + hovering crown crystal
Build.frost = function(rig, T)
	local ICE = C(145, 235, 255)
	local WHITE = C(235, 250, 255)
	local ring = ringMesh(rig, "FrostRing", 4.25, 0.16, ICE, Enum.Material.Neon, 0.18)
	local shards = {}
	for i = 1, 6 do
		shards[i] = piece(
			rig,
			"IceShard" .. i,
			Vector3.new(0.36, 1.35, 0.36),
			if i % 2 == 0 then ICE else WHITE,
			Enum.Material.Neon,
			Enum.PartType.Block,
			0.15
		)
	end
	T.light(rig, ring, ICE, 12, 1.0)
	rig.step = function(t, lift, _lectern)
		local top = liftTop(lift)
		ring.CFrame = top * CFrame.new(0, 0.28, 0) * CFrame.Angles(0, t * 0.7, 0)
		for i, sh in shards do
			local a = t * 0.95 + i * (math.pi * 2 / 6)
			local h = 1.6 + math.sin(t * 2.4 + i) * 0.45
			sh.CFrame = top
				* CFrame.new(math.cos(a) * 3.85, h, math.sin(a) * 3.85)
				* CFrame.Angles(math.rad(18), a, math.rad(14))
		end
	end
end

---------------------------------------------------------------- TOP-TIER SIGNATURE PODIUM SPECTACLES

-- LAVA (Rare): Volcanic Magma Forge — orbiting obsidian & molten-core boulders,
-- pulsing magma floor ring, roaring ember storm, molten lectern glow + volcanic score eruption!
Build.lava = function(rig, T)
	local ORANGE = C(255, 112, 18)
	local MAGMA = C(255, 58, 12)
	local ROCK = C(36, 30, 42)
	local ring = T.holder(rig, "EmberRing", Vector3.new(6.8, 0.25, 6.8))
	T.emitter(rig, ring, "Embers", {
		texture = "pfx_lava_ember",
		color = T.hot(ORANGE),
		size = T.seq({ { 0, 0.65 }, { 0.6, 0.45 }, { 1, 0 } }),
		rate = 34,
		life = { 1.3, 2.0 },
		speed = { 3.2, 6.2 },
		spread = 18,
		emission = 0.9,
		brightness = 2.6,
		shape = T.DISC,
	})
	local floorRing = ringMesh(rig, "MagmaRing", 4.4, 0.24, ORANGE, Enum.Material.Neon, 0.08)
	local rocks = {}
	for i = 1, 5 do
		local rock = piece(
			rig,
			"LavaRock" .. i,
			Vector3.new(0.85, 0.65, 0.75),
			ROCK,
			Enum.Material.Slate,
			Enum.PartType.Block,
			0
		)
		local vein =
			piece(rig, "LavaVein" .. i, Vector3.new(0.92, 0.2, 0.82), MAGMA, Enum.Material.Neon, Enum.PartType.Block, 0)
		rocks[i] = { rock = rock, vein = vein }
	end
	local glow, img = T.sprite(rig, "MoltenGlow", "pfx_lava_glow", Vector2.new(6.8, 4.2))
	glow:SetAttribute("Glow", true)
	if img then
		img.ImageColor3 = ORANGE
		img.ImageTransparency = 0.32
	end
	T.light(rig, ring, ORANGE, 16, 1.25)
	local erupt = T.holder(rig, "MagmaErupt")
	rig.scored = function(score: number)
		local e = T.emitter(rig, erupt, "EruptEmbers", {
			texture = "pfx_lava_ember",
			color = T.hot(C(255, 165, 40)),
			size = T.seq({ { 0, 1.0 }, { 1, 0 } }),
			rate = 0,
			life = { 1.0, 1.6 },
			speed = { 10, 18 },
			spread = 45,
			accel = Vector3.new(0, -16, 0),
			emission = 0.95,
			brightness = 3.0,
		})
		if e then
			e:Emit(math.clamp(math.floor(score / 3), 16, 40))
			task.delay(2, function()
				e:Destroy()
			end)
		end
	end
	rig.step = function(t, lift, lectern)
		local top = liftTop(lift)
		ring.CFrame = top * CFrame.new(0, 0.25, 0)
		erupt.CFrame = top * CFrame.new(0, 0.5, 0)
		floorRing.CFrame = top * CFrame.new(0, 0.26, 0)
		glow.CFrame = lectern.CFrame * CFrame.new(0, -1.2, -1.35)
		if img then
			img.ImageTransparency = 0.28 + 0.16 * math.sin(t * 2.8)
		end
		for i, r in rocks do
			local a = t * 0.72 + i * (math.pi * 2 / 5)
			local rcf = top
				* CFrame.new(math.cos(a) * 4.2, 1.25 + math.sin(t * 2.1 + i) * 0.45, math.sin(a) * 4.2)
				* CFrame.Angles(t * 0.8 + i, t * 1.1, math.rad(15))
			r.rock.CFrame = rcf
			r.vein.CFrame = rcf
		end
	end
end

-- GALAXY (Rare): Living Cosmic Observatory — wall-strip starfield + nebula mist
-- (rig.parts[1] stays on Strip for tests!), PLUS twin tilted cosmic orbital rings
-- & miniature ringed Saturn planets orbiting the rising lift + supernova score burst!
Build.galaxy = function(rig, T, folder)
	local VIOLET = C(178, 108, 255)
	local CYAN = C(88, 224, 255)
	local strip = folder:FindFirstChild("Strip")
	local h = T.holder(rig, "StarStrip", if strip then strip.Size + Vector3.new(0.6, 0, 0.6) else Vector3.new(2, 15, 1))
	T.emitter(rig, h, "Stars", {
		texture = "pfx_galaxy_star",
		color = T.hot(VIOLET),
		size = T.seq({ { 0, 0 }, { 0.3, 0.75 }, { 1, 0 } }),
		rate = 22,
		life = { 2.4, 3.6 },
		speed = { 1.8, 3.2 },
		spread = 8,
		emission = 0.9,
		brightness = 2.6,
		shape = Enum.ParticleEmitterShape.Box,
		volume = true,
	})
	T.emitter(rig, h, "Dust", {
		texture = "pfx_galaxy_dust",
		color = C(132, 92, 255),
		size = T.seq({ { 0, 1.2 }, { 1, 2.8 } }),
		transparency = T.seq({ { 0, 1 }, { 0.3, 0.52 }, { 1, 1 } }),
		rate = 7,
		life = { 3, 4.2 },
		speed = { 0.6, 1.3 },
		emission = 0.75,
		brightness = 1.7,
		shape = Enum.ParticleEmitterShape.Box,
		volume = true,
	})
	-- Cosmic orbiting rings & ringed mini-planets circling the lift!
	local orbitA = ringMesh(rig, "GalaxyOrbitA", 4.45, 0.14, VIOLET, Enum.Material.Neon, 0.1)
	local orbitB = ringMesh(rig, "GalaxyOrbitB", 4.1, 0.11, CYAN, Enum.Material.Neon, 0.15)
	local planet = piece(
		rig,
		"SaturnCore",
		Vector3.new(0.85, 0.85, 0.85),
		C(210, 155, 255),
		Enum.Material.Neon,
		Enum.PartType.Ball,
		0
	)
	local planetRing = ringMesh(rig, "SaturnRing", 0.75, 0.08, CYAN, Enum.Material.Neon, 0.05)
	local moon =
		piece(rig, "GalaxyMoon", Vector3.new(0.45, 0.45, 0.45), CYAN, Enum.Material.Neon, Enum.PartType.Ball, 0)
	local burstHold = T.holder(rig, "GalaxyBurst")
	T.light(rig, orbitA, VIOLET, 15, 1.15)
	rig.scored = function(score: number)
		local e = T.emitter(rig, burstHold, "SupernovaStars", {
			texture = "pfx_galaxy_star",
			color = T.hot(CYAN),
			size = T.seq({ { 0, 1.1 }, { 1, 0 } }),
			rate = 0,
			life = { 1.0, 1.6 },
			speed = { 8, 15 },
			spread = 180,
			emission = 0.95,
			brightness = 3.0,
		})
		if e then
			e:Emit(math.clamp(math.floor(score / 3), 18, 42))
			task.delay(2, function()
				e:Destroy()
			end)
		end
	end
	rig.step = function(t, lift, _lectern)
		if strip then
			h.CFrame = strip.CFrame
		end
		local top = liftTop(lift)
		burstHold.CFrame = top * CFrame.new(0, 2.2, 0)
		orbitA.CFrame = top * CFrame.new(0, 0.4, 0) * CFrame.Angles(math.rad(12), t * 0.7, 0)
		orbitB.CFrame = top * CFrame.new(0, 1.25, 0) * CFrame.Angles(math.rad(-16), -t * 1.05, math.rad(10))
		local pa = t * 0.9
		local pcf = top * CFrame.new(math.cos(pa) * 4.25, 2.1 + math.sin(t * 1.8) * 0.35, math.sin(pa) * 4.25)
		planet.CFrame = pcf
		planetRing.CFrame = pcf * CFrame.Angles(math.rad(28), t * 2, math.rad(12))
		local ma = -t * 1.45 + 2.1
		moon.CFrame = top * CFrame.new(math.cos(ma) * 3.7, 2.8 + math.cos(t * 2.2) * 0.3, math.sin(ma) * 3.7)
	end
end

-- GOLD RUSH (Epic): Gilded Sovereign Vault — gleaming orbiting gold bullion bars &
-- emerald/ruby gems, radiant gold floor ring, intense sparkle shimmer + massive coin fountain on score!
Build.gold_rush = function(rig, T)
	local GOLDEN = C(255, 214, 68)
	local sparkle = T.holder(rig, "Glints", Vector3.new(5, 5, 4))
	T.emitter(rig, sparkle, "Glint", {
		texture = "pfx_gold_glint",
		color = T.hot(GOLDEN),
		size = T.seq({ { 0, 0 }, { 0.35, 1.1 }, { 1, 0 } }),
		transparency = NumberSequence.new(0.05),
		rate = 14,
		life = { 0.35, 0.65 },
		speed = { 0.1, 0.4 },
		emission = 0.9,
		brightness = 2.8,
		shape = Enum.ParticleEmitterShape.Box,
		volume = true,
	})
	local goldRing = ringMesh(rig, "GoldVaultRing", 4.4, 0.22, GOLDEN, Enum.Material.Neon, 0.05)
	local bars = {}
	local gems = {}
	local gemCols = { C(62, 238, 138), C(255, 68, 128), C(72, 224, 255) }
	for i = 1, 4 do
		bars[i] = piece(
			rig,
			"GoldBar" .. i,
			Vector3.new(0.82, 0.34, 0.42),
			GOLDEN,
			Enum.Material.Metal,
			Enum.PartType.Block,
			0
		)
		bars[i].Reflectance = 0.35
	end
	for i = 1, 3 do
		gems[i] = piece(
			rig,
			"VaultGem" .. i,
			Vector3.new(0.46, 0.72, 0.46),
			gemCols[i],
			Enum.Material.Neon,
			Enum.PartType.Block,
			0
		)
	end
	T.light(rig, goldRing, GOLDEN, 15, 1.15)
	local spill = T.holder(rig, "CoinSpill")
	rig.scored = function(score: number)
		local e = T.emitter(rig, spill, "Coins", {
			texture = "pfx_gold_coin",
			color = C(255, 255, 255),
			size = NumberSequence.new(0.75),
			transparency = T.seq({ { 0, 0 }, { 0.85, 0 }, { 1, 1 } }),
			rate = 0,
			life = { 1.2, 1.8 },
			speed = { 8, 14 },
			spread = 58,
			accel = Vector3.new(0, -24, 0),
			rotSpeed = 360,
			emission = 0.15,
			brightness = 1.4,
		})
		local g = T.emitter(rig, spill, "ScoreGlint", {
			texture = "pfx_gold_glint",
			color = T.hot(GOLDEN),
			size = T.seq({ { 0, 1.3 }, { 1, 0 } }),
			rate = 0,
			life = { 0.5, 0.9 },
			speed = { 6, 12 },
			spread = 120,
			emission = 0.95,
			brightness = 3.0,
		})
		if e then
			e:Emit(math.clamp(math.floor(score / 3.5), 10, 32))
			task.delay(2.2, function()
				e:Destroy()
			end)
		end
		if g then
			g:Emit(18)
			task.delay(1.5, function()
				g:Destroy()
			end)
		end
	end
	rig.step = function(t, lift, lectern)
		local top = liftTop(lift)
		sparkle.CFrame = lectern.CFrame
		spill.CFrame = top * CFrame.new(0, 0.45, 0)
		goldRing.CFrame = top * CFrame.new(0, 0.28, 0) * CFrame.Angles(0, t * 0.8, 0)
		for i, b in bars do
			local a = t * 1.0 + i * (math.pi / 2)
			b.CFrame = top
				* CFrame.new(math.cos(a) * 4.15, 1.1 + math.sin(t * 2.5 + i) * 0.3, math.sin(a) * 4.15)
				* CFrame.Angles(math.rad(15), -a, math.rad(10))
		end
		for i, gm in gems do
			local a = -t * 1.25 + i * (math.pi * 2 / 3)
			gm.CFrame = top
				* CFrame.new(math.cos(a) * 3.7, 2.25 + math.cos(t * 2.8 + i) * 0.35, math.sin(a) * 3.7)
				* CFrame.Angles(math.rad(25), t * 2.2 + i, math.rad(25))
		end
	end
end

-- ROYAL (Legendary): Imperial Sovereign Throne — majestic hovering Crown + golden
-- halo ring overhead, 4 orbiting ruby & gold scepter crystals framing the lift,
-- crimson-gold velvet aura ring, dense royal sparkles + coronation score burst!
Build.royal = function(rig, T)
	local GOLD = C(255, 215, 84)
	local RUBY = C(255, 38, 86)
	local crown = T.sprite(rig, "Crown", "pfx_royal_crown", Vector2.new(3.4, 3.4))
	local halo = ringMesh(rig, "CrownHalo", 1.85, 0.14, GOLD, Enum.Material.Neon, 0.06)
	local baseRing = ringMesh(rig, "RoyalFloorRing", 4.5, 0.24, GOLD, Enum.Material.Neon, 0.05)
	local velvetRing = ringMesh(rig, "RoyalVelvetRing", 4.15, 0.14, RUBY, Enum.Material.Neon, 0.12)
	local scepters = {}
	for i = 1, 4 do
		local gem = piece(
			rig,
			"RoyalRuby" .. i,
			Vector3.new(0.48, 0.95, 0.48),
			RUBY,
			Enum.Material.Neon,
			Enum.PartType.Block,
			0
		)
		local cap = piece(
			rig,
			"RoyalCap" .. i,
			Vector3.new(0.62, 0.22, 0.62),
			GOLD,
			Enum.Material.Metal,
			Enum.PartType.Block,
			0
		)
		scepters[i] = { gem = gem, cap = cap }
	end
	local sp = T.holder(rig, "CrownSparkle", Vector3.new(4.5, 3, 4.5))
	T.emitter(rig, sp, "Sparkle", {
		texture = "pfx_royal_sparkle",
		color = T.hot(C(255, 226, 128)),
		size = T.seq({ { 0, 0 }, { 0.35, 1.05 }, { 1, 0 } }),
		transparency = NumberSequence.new(0.05),
		rate = 18,
		life = { 0.4, 0.7 },
		speed = { 0.3, 0.8 },
		emission = 0.9,
		brightness = 2.8,
		shape = T.SPHERE,
		volume = true,
	})
	T.light(rig, sp, GOLD, 16, 1.2)
	rig.scored = function(score: number)
		local e = T.emitter(rig, sp, "CoronationBurst", {
			texture = "pfx_royal_sparkle",
			color = T.hot(GOLD),
			size = T.seq({ { 0, 1.3 }, { 1, 0 } }),
			rate = 0,
			life = { 0.7, 1.2 },
			speed = { 7, 14 },
			spread = 180,
			emission = 0.95,
			brightness = 3.0,
		})
		if e then
			e:Emit(math.clamp(math.floor(score / 3), 18, 40))
			task.delay(1.8, function()
				e:Destroy()
			end)
		end
	end
	rig.step = function(t, lift, lectern)
		local top = liftTop(lift)
		local at = lectern.CFrame * CFrame.new(0, 3.6 + math.sin(t * 1.9) * 0.26, 0)
		crown.CFrame = at
		sp.CFrame = at
		halo.CFrame = at * CFrame.new(0, -1.05, 0) * CFrame.Angles(math.rad(10), t * 1.5, 0)
		baseRing.CFrame = top * CFrame.new(0, 0.26, 0)
		velvetRing.CFrame = top * CFrame.new(0, 0.42, 0) * CFrame.Angles(0, -t * 0.9, 0)
		for i, sc in scepters do
			local a = t * 0.85 + i * (math.pi / 2)
			local cf = top
				* CFrame.new(math.cos(a) * 4.2, 1.85 + math.sin(t * 2.4 + i) * 0.38, math.sin(a) * 4.2)
				* CFrame.Angles(0, t * 1.8 + i, math.rad(12))
			sc.gem.CFrame = cf
			sc.cap.CFrame = cf * CFrame.new(0, -0.52, 0)
		end
	end
end

-- VIP PODIUM (Mythical): Hollywood Premiere Megastar Stage — 4 crisscrossing golden &
-- diamond-white searchlights sweeping into the dome, rotating VIP Star Halo + diamond
-- runway ring, paparazzi flash glints + full premiere strobe overdrive when you score!
Build.vip_podium = function(rig, T)
	local GOLDEN = C(255, 222, 128)
	local DIAMOND = C(240, 248, 255)
	local beams = {}
	for i = 1, 4 do
		local a, b = T.holder(rig, "SpotFoot" .. i), T.holder(rig, "SpotTip" .. i)
		local bm = T.beam(rig, "Spot" .. i, a, b, "pfx_vip_beam", {
			width = 0.65,
			width1 = 5.8,
			length = 12,
			speed = 2.0,
			color = if i <= 2 then GOLDEN else DIAMOND,
			transparency = 0.42,
			emission = 0.75,
			brightness = 1.9,
		})
		if bm then
			bm.Transparency = NumberSequence.new(0.25, 0.92)
		end
		beams[i] = { a = a, b = b }
	end
	local runwayRing = ringMesh(rig, "VipRunwayRing", 4.6, 0.24, GOLDEN, Enum.Material.Neon, 0.04)
	local starRing = ringMesh(rig, "VipStarRing", 4.2, 0.14, DIAMOND, Enum.Material.Neon, 0.12)
	local diamonds = {}
	for i = 1, 6 do
		diamonds[i] = piece(
			rig,
			"VipDiamond" .. i,
			Vector3.new(0.48, 0.82, 0.48),
			if i % 2 == 0 then DIAMOND else GOLDEN,
			Enum.Material.Neon,
			Enum.PartType.Block,
			0
		)
	end
	local sparkle = T.holder(rig, "Glints", Vector3.new(5.5, 5, 4.5))
	T.emitter(rig, sparkle, "Glint", {
		texture = "pfx_vip_glint",
		color = T.hot(GOLDEN),
		size = T.seq({ { 0, 0 }, { 0.3, 1.2 }, { 1, 0 } }),
		transparency = NumberSequence.new(0.05),
		rate = 16,
		life = { 0.25, 0.5 },
		speed = { 0.05, 0.2 },
		emission = 0.95,
		brightness = 3.0,
		shape = Enum.ParticleEmitterShape.Box,
		volume = true,
	})
	T.light(rig, runwayRing, GOLDEN, 18, 1.3)
	rig.scored = function(score: number)
		local e = T.emitter(rig, sparkle, "PaparazziFlash", {
			texture = "pfx_vip_glint",
			color = T.hot(DIAMOND),
			size = T.seq({ { 0, 1.8 }, { 1, 0 } }),
			rate = 0,
			life = { 0.3, 0.65 },
			speed = { 4, 10 },
			spread = 180,
			emission = 1,
			brightness = 3.2,
		})
		if e then
			e:Emit(math.clamp(math.floor(score / 3), 20, 44))
			task.delay(1.5, function()
				e:Destroy()
			end)
		end
	end
	rig.step = function(t, lift, lectern)
		local top = liftTop(lift)
		for i, b in beams do
			local angle = (i - 1) * (math.pi / 2) + math.pi / 4
			b.a.CFrame = top * CFrame.new(math.cos(angle) * 2.8, 0.24, math.sin(angle) * 2.8)
			local sweep = math.sin(t * (0.85 + i * 0.12) + i * 1.5) * 0.85
			b.b.CFrame = top * CFrame.Angles(0, angle + sweep, 0) * CFrame.new(10, 30, 0)
		end
		runwayRing.CFrame = top * CFrame.new(0, 0.26, 0)
		starRing.CFrame = top * CFrame.new(0, 0.45 + math.sin(t * 2.2) * 0.1, 0) * CFrame.Angles(0, t * 1.1, 0)
		for i, d in diamonds do
			local a = t * 1.15 + i * (math.pi * 2 / 6)
			d.CFrame = top
				* CFrame.new(math.cos(a) * 4.3, 1.65 + math.sin(t * 3 + i) * 0.4, math.sin(a) * 4.3)
				* CFrame.Angles(math.rad(35), t * 2.4 + i, math.rad(35))
		end
		sparkle.CFrame = lectern.CFrame
	end
end

-- Builds the effects for one podium folder (its Skin attribute). Returns the
-- rig, or nil for Classic.
function PodiumFx.build(folder: Instance, key: any?): any?
	local id = folder:GetAttribute("Skin")
	local look = PodiumLooks.Looks[id]
	local fx = look and look.fx
	local build = fx and Build[fx]
	local T = Auras.Toolkit
	if not build or not T then
		return nil
	end
	local model = Instance.new("Folder")
	model.Name = "PodiumFx"
	model.Parent = folder
	local rig = {
		key = key,
		skin = id,
		folder = folder,
		model = model,
		feet = 0,
		parts = {},
		emitters = {},
		sprites = {},
		beams = {},
		trails = {},
		envelope = {},
		grounds = {},
		steps = {},
		followers = {},
	}
	local ok, err = pcall(build, rig, T, folder)
	if not ok then
		PodiumFx.lastError = tostring(id) .. ": " .. tostring(err)
		model:Destroy()
		return nil
	end
	table.insert(PodiumFx.live, rig)
	PodiumFx.step(0)
	return rig
end

-- The chamber's podiums (chamber info: { key, folder }).
function PodiumFx.attach(podiums: { any })
	PodiumFx.detach()
	for _, p in podiums do
		if p.folder then
			PodiumFx.build(p.folder, p.key)
		end
	end
end

function PodiumFx.detach()
	for _, rig in PodiumFx.live do
		if rig.model.Parent then
			rig.model:Destroy()
		end
	end
	PodiumFx.live = {}
end

-- A clue by `key` landed with `score` (triggers podium scoring bursts!).
function PodiumFx.scored(key: any, score: number)
	for _, rig in PodiumFx.live do
		if rig.key == key and rig.scored then
			local ok, err = pcall(rig.scored, score)
			if not ok then
				PodiumFx.lastError = tostring(err)
			end
		end
	end
end

function PodiumFx.step(_dt: number)
	local t = now()
	for i = #PodiumFx.live, 1, -1 do
		local rig = PodiumFx.live[i]
		local lift = rig.folder:FindFirstChild("Lift")
		local lectern = rig.folder:FindFirstChild("Lectern")
		if not rig.folder.Parent or not lift or not lectern then
			table.remove(PodiumFx.live, i)
		elseif rig.step then
			local ok, err = pcall(rig.step, t, lift, lectern)
			if not ok then
				PodiumFx.lastError = tostring(rig.skin) .. ": " .. tostring(err)
			end
		end
	end
end

return PodiumFx
