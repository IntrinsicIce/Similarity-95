--!nocheck
-- Clue styles (Showtime 2.0): theatrical, multi-layered carriers & impact
-- explosions for every collectible clue style! The word itself is
-- Payoffs.flyWord's; each style adds an animated projectile riding the same
-- path (Payoffs.flightPos) and a showstopping multi-stage burst at the Core
-- when the score lands. Built with Auras' toolkit so every style obeys the
-- effect rules (unlit, under rate cap, lights <= 1.5, solid sprites
-- white-tinted) and draws only its own sheets (ClueStyles.Prefix).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: any)
local Auras = require(script.Parent:WaitForChild("Auras") :: any)
local Payoffs = require(script.Parent:WaitForChild("Payoffs") :: any)

local ClueStyles = {}
ClueStyles.Prefix = {
	paper_plane = "clp_",
	bubble = "clb_",
	rocket = "clr_",
	lightning = "cll_",
	butterfly = "clf_",
	comet = "clc_",
	neon_sign = "cln_",
	gold_coin = "clg_",
	firework = "clw_",
}
ClueStyles.live = {} :: { any }
ClueStyles.lastError = nil :: string?
ClueStyles.BurstLife = 1.6

local function C(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local function newRig(parent: Instance, name: string)
	local model = Instance.new("Folder")
	model.Name = name
	model.Parent = parent
	return {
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
end

-- The angle (degrees) an image pointing right should turn to point along
-- `vel` as seen on screen.
local function aim(vel: Vector3): number
	local cam = workspace.CurrentCamera
	if not cam or vel.Magnitude < 1e-4 then
		return 0
	end
	local r, u = cam.CFrame.RightVector, cam.CFrame.UpVector
	return -math.deg(math.atan2(vel:Dot(u), vel:Dot(r)))
end

local function size(p: Instance, w: number, h: number?)
	local bb = p:FindFirstChild("Sprite")
	if bb then
		bb.Size = UDim2.new(w, 0, h or w, 0)
	end
end

local function glow(rig, T, name, tex, w, h, colour, tr)
	local p, img = T.sprite(rig, name, tex, Vector2.new(w, h or w))
	p:SetAttribute("Glow", true)
	if img then
		img.ImageColor3 = colour
		img.ImageTransparency = tr or 0
	end
	return p, img
end

-- A one-off burst of particles at `cf`.
local function pop(rig, T, cf: CFrame, spec, count: number)
	local h = T.holder(rig, "Pop")
	h.CFrame = cf
	local e = T.emitter(rig, h, "Pop", spec)
	if e then
		e.Rate = 0
		e:Emit(count)
	end
	return e
end

-- A trailing emitter: particles stay where they're born (a trail, not a halo).
local function trailFx(rig, T, parent, spec)
	local e = T.emitter(rig, parent, "Trail", spec)
	if e then
		e.LockedToPart = false
	end
	return e
end

-- Quick non-colliding 3D neon orb/core accent parented inside `rig.model`.
local function orb(rig, name: string, sz: number, col: Color3, tr: number?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CastShadow = false
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.new(sz, sz, sz)
	p.Color = col
	p.Material = Enum.Material.Neon
	p.Transparency = tr or 0.1
	p.Parent = rig.model
	table.insert(rig.parts, p)
	return p
end

---------------------------------------------------------------- CARRIERS
-- Each returns step(k, pos, vel) for the flight, k from 0 to 1.
local Carrier = {}

-- PAPER PLANE: swooping banking origami glider + fluttering paper-scrap slipstream wake!
Carrier.paper_plane = function(rig, T)
	local p, img = T.sprite(rig, "Plane", "clp_plane", Vector2.new(3.8, 3.8))
	trailFx(rig, T, p, {
		texture = "clp_scrap",
		color = C(255, 255, 255),
		size = T.seq({ { 0, 0.55 }, { 1, 0 } }),
		transparency = T.seq({ { 0, 0 }, { 0.8, 0.1 }, { 1, 1 } }),
		rate = 26,
		life = { 0.45, 0.75 },
		speed = { 0.4, 1.2 },
		spread = 35,
		rotSpeed = 240,
		emission = 0.25,
		brightness = 1.4,
	})
	return function(k, pos, vel)
		local bank = Vector3.new(math.sin(k * 10) * 0.7, -1.35 + math.cos(k * 10) * 0.25, 0)
		p.CFrame = CFrame.new(pos + bank)
		if img then
			img.Rotation = aim(vel) + math.sin(k * 14) * 10
		end
	end
end

-- BUBBLE: giant wobbling iridescent soap-bubble surrounded by 3 orbiting mini bubbles + droplet wake!
Carrier.bubble = function(rig, T)
	local p = T.sprite(rig, "Bubble", "clb_bubble", Vector2.new(6.8, 6.8))
	local minis = {}
	for i = 1, 3 do
		minis[i] = T.sprite(rig, "MiniBubble" .. i, "clb_bubble", Vector2.new(2.0 + i * 0.35, 2.0 + i * 0.35))
	end
	trailFx(rig, T, p, {
		texture = "clb_drop",
		color = T.hot(C(170, 238, 255)),
		size = T.seq({ { 0, 0.55 }, { 1, 0 } }),
		rate = 32,
		life = { 0.35, 0.65 },
		speed = { 0.6, 1.8 },
		spread = 90,
		emission = 0.85,
		brightness = 2.4,
	})
	T.light(rig, p, C(160, 235, 255), 14, 1.0)
	return function(k, pos)
		p.CFrame = CFrame.new(pos)
		size(p, 6.8 + math.sin(k * 22) * 0.45, 6.8 - math.sin(k * 22) * 0.45)
		for i, m in minis do
			local a = k * 14 + i * (math.pi * 2 / 3)
			m.CFrame = CFrame.new(pos + Vector3.new(math.cos(a) * 2.6, math.sin(a) * 2.1, math.sin(a * 0.7) * 1.4))
		end
	end
end

-- ROCKET: supersonic blazing rocket with dual-layer white-hot plasma thruster & spiral flame wake!
Carrier.rocket = function(rig, T)
	local p, img = T.sprite(rig, "Rocket", "clr_rocket", Vector2.new(4.0, 4.0))
	local afterburner = orb(rig, "Afterburner", 1.15, C(255, 195, 72), 0.15)
	trailFx(rig, T, p, {
		texture = "clr_flame",
		color = T.hot(C(255, 145, 36)),
		size = T.seq({ { 0, 1.45 }, { 0.5, 0.9 }, { 1, 0 } }),
		rate = 72,
		life = { 0.35, 0.6 },
		speed = { 0.8, 2.2 },
		spread = 35,
		emission = 0.95,
		brightness = 2.8,
	})
	trailFx(rig, T, afterburner, {
		texture = "clr_burst",
		color = T.hot(C(255, 230, 130)),
		size = T.seq({ { 0, 0.7 }, { 1, 0 } }),
		rate = 24,
		life = { 0.25, 0.42 },
		speed = { 0.4, 1.0 },
		spread = 60,
		emission = 0.95,
		brightness = 2.6,
	})
	T.light(rig, afterburner, C(255, 155, 42), 18, 1.35)
	return function(k, pos, vel)
		local at = pos + Vector3.new(0, -1.3, 0)
		p.CFrame = CFrame.new(at)
		local dir = if vel.Magnitude > 1e-3 then vel.Unit else Vector3.new(0, 0, -1)
		afterburner.CFrame = CFrame.new(at - dir * 1.2)
		local pulse = 1.0 + 0.25 * math.sin(k * 60)
		afterburner.Size = Vector3.new(pulse, pulse, pulse)
		if img then
			img.Rotation = aim(vel)
		end
	end
end

-- LIGHTNING: TRIPLE crackling jagged Zeus lightning arcs (blinding cyan core + 2 wild side forks)
-- + sizzling ball-lightning tip!
Carrier.lightning = function(rig, T)
	local N = 6
	local chains = {}
	local styles = {
		{ w = 1.05, col = C(220, 245, 255), jit = 1.1 },
		{ w = 0.52, col = C(110, 200, 255), jit = 2.4 },
		{ w = 0.46, col = C(180, 130, 255), jit = 2.2 },
	}
	for c, st in styles do
		local pts = {}
		for i = 0, N do
			pts[i] = T.holder(rig, "Bolt" .. c .. "Pt" .. i)
		end
		for i = 1, N do
			local bm = T.beam(rig, "Bolt" .. c .. "_" .. i, pts[i - 1], pts[i], "cll_bolt", {
				width = st.w,
				width1 = st.w * 0.85,
				length = 2,
				speed = 0,
				color = st.col,
				transparency = 0,
				emission = 1,
				brightness = 3.0,
			})
			if bm then
				bm.TextureMode = Enum.TextureMode.Stretch
			end
		end
		chains[c] = { pts = pts, jit = st.jit }
	end
	local tip = orb(rig, "BallLightning", 1.3, C(190, 238, 255), 0.1)
	T.light(rig, tip, C(140, 215, 255), 20, 1.45)
	local start
	return function(k, pos)
		start = start or pos
		tip.CFrame = CFrame.new(pos)
		local pulse = 1.1 + 0.35 * math.sin(k * 75)
		tip.Size = Vector3.new(pulse, pulse, pulse)
		for c, ch in chains do
			local rnd = Random.new(math.floor(k * 36) + c * 97)
			for i = 0, N do
				local q = i / N
				local jit = if i == 0 or i == N then 0 else ch.jit
				ch.pts[i].CFrame = CFrame.new(
					start:Lerp(pos, q)
						+ Vector3.new(
							(rnd:NextNumber() - 0.5) * jit,
							(rnd:NextNumber() - 0.5) * jit,
							(rnd:NextNumber() - 0.5) * jit
						)
				)
			end
		end
	end
end

-- BUTTERFLY: a radiant swarm of 3 fluttering prismatic butterflies + bi-color fairy-dust vortex!
Carrier.butterfly = function(rig, T)
	local leader = T.sprite(rig, "ButterflyLead", "clf_wing", Vector2.new(3.8, 3.8))
	local wingA = T.sprite(rig, "ButterflyA", "clf_wing", Vector2.new(2.4, 2.4))
	local wingB = T.sprite(rig, "ButterflyB", "clf_wing", Vector2.new(2.2, 2.2))
	local dust = T.holder(rig, "Dust")
	trailFx(rig, T, dust, {
		texture = "clf_scatter",
		color = T.hot(C(110, 230, 255)),
		size = T.seq({ { 0, 0.75 }, { 1, 0 } }),
		rate = 34,
		life = { 0.6, 1.0 },
		speed = { 0.4, 1.2 },
		spread = 180,
		rotSpeed = 220,
		emission = 0.9,
		brightness = 2.6,
	})
	trailFx(rig, T, wingA, {
		texture = "clf_scatter",
		color = T.hot(C(255, 108, 198)),
		size = T.seq({ { 0, 0.55 }, { 1, 0 } }),
		rate = 22,
		life = { 0.5, 0.85 },
		speed = { 0.3, 0.9 },
		spread = 180,
		emission = 0.9,
		brightness = 2.4,
	})
	T.light(rig, leader, C(168, 210, 255), 14, 1.05)
	return function(k, pos)
		local wob = Vector3.new(math.sin(k * 14) * 1.3, math.cos(k * 9) * 0.9 - 1.1, 0)
		leader.CFrame = CFrame.new(pos + wob)
		dust.CFrame = leader.CFrame
		size(leader, 3.8 * (0.3 + 0.7 * math.abs(math.cos(k * 42))), 3.8)
		local a1 = k * 16
		wingA.CFrame = CFrame.new(pos + Vector3.new(math.cos(a1) * 2.3, math.sin(a1) * 1.4 - 0.8, math.sin(a1) * 1.2))
		size(wingA, 2.4 * (0.3 + 0.7 * math.abs(math.cos(k * 48 + 1.2))), 2.4)
		local a2 = -k * 18 + 2.4
		wingB.CFrame = CFrame.new(pos + Vector3.new(math.cos(a2) * 2.1, math.sin(a2) * 1.6 - 1.4, math.cos(a2) * 1.2))
		size(wingB, 2.2 * (0.3 + 0.7 * math.abs(math.cos(k * 45 + 2.5))), 2.2)
	end
end

-- COMET: hyper-velocity blazing celestial comet with twin braided icy-cyan & violet ribbon tails!
Carrier.comet = function(rig, T)
	local p, img = T.sprite(rig, "Comet", "clc_head", Vector2.new(4.4, 4.4))
	local coma = orb(rig, "ComaCore", 1.35, C(165, 228, 255), 0.2)
	local tr1 = T.trail(rig, p, "clc_tail", C(120, 215, 255), 2.1)
	if tr1 then
		tr1.Lifetime = 0.65
	end
	local braid = T.holder(rig, "BraidNode")
	local tr2 = T.trail(rig, braid, "clc_tail", C(185, 118, 255), 1.3)
	if tr2 then
		tr2.Lifetime = 0.55
	end
	trailFx(rig, T, p, {
		texture = "clc_head",
		color = T.hot(C(145, 224, 255)),
		size = T.seq({ { 0, 0.8 }, { 1, 0 } }),
		rate = 38,
		life = { 0.4, 0.7 },
		speed = { 0.8, 2.2 },
		spread = 65,
		emission = 0.95,
		brightness = 2.8,
	})
	T.light(rig, coma, C(130, 212, 255), 20, 1.4)
	return function(k, pos, vel)
		local at = pos + Vector3.new(0, -1.1, 0)
		p.CFrame = CFrame.new(at)
		coma.CFrame = CFrame.new(at)
		local ang = k * 24
		braid.CFrame = CFrame.new(at + Vector3.new(math.cos(ang) * 1.2, math.sin(ang) * 1.2, 0))
		if img then
			img.Rotation = aim(vel)
		end
	end
end

-- NEON SIGN: Vegas Showtime dual-layered magenta & electric-cyan buzzing neon marquee + plasma wake!
Carrier.neon_sign = function(rig, T)
	local frame, fimg = glow(rig, T, "Frame", "cln_frame", 7.6, 2.5, C(255, 74, 174), 0)
	local frame2, fimg2 = glow(rig, T, "FrameCyan", "cln_frame", 8.2, 2.9, C(64, 232, 255), 0.35)
	local halo, himg = glow(rig, T, "Halo", "cln_glow", 9.0, 4.2, C(255, 79, 168), 0.4)
	trailFx(rig, T, frame, {
		texture = "cln_glow",
		color = T.hot(C(255, 92, 198)),
		size = T.seq({ { 0, 1.2 }, { 1, 0 } }),
		rate = 28,
		life = { 0.3, 0.55 },
		speed = { 0.6, 1.6 },
		spread = 90,
		emission = 0.95,
		brightness = 2.6,
	})
	T.light(rig, frame, C(255, 79, 168), 18, 1.35)
	return function(k, pos)
		frame.CFrame = CFrame.new(pos)
		frame2.CFrame = CFrame.new(pos + Vector3.new(0.18, -0.14, 0))
		halo.CFrame = CFrame.new(pos)
		local buzz = if (k * 25) % 1 < 0.14 then 0.65 else 0
		if fimg then
			fimg.ImageTransparency = buzz
		end
		if fimg2 then
			fimg2.ImageTransparency = 0.3 + buzz * 0.55
		end
		if himg then
			himg.ImageTransparency = 0.38 + buzz * 0.5
		end
	end
end

-- GOLD COIN: spinning Sovereign gold centerpiece flanked by 3 orbiting mini coins + radiant gold glint trail!
Carrier.gold_coin = function(rig, T)
	local p = T.sprite(rig, "Coin", "clg_coin", Vector2.new(3.4, 3.4))
	local orbitCoins = {}
	for i = 1, 3 do
		orbitCoins[i] = T.sprite(rig, "MiniCoin" .. i, "clg_coin", Vector2.new(1.5, 1.5))
	end
	trailFx(rig, T, p, {
		texture = "clg_glint",
		color = T.hot(C(255, 224, 86)),
		size = T.seq({ { 0, 0.95 }, { 1, 0 } }),
		rate = 44,
		life = { 0.35, 0.65 },
		speed = { 0.5, 1.6 },
		spread = 180,
		emission = 0.95,
		brightness = 2.9,
	})
	T.light(rig, p, C(255, 214, 68), 18, 1.3)
	return function(k, pos)
		local at = pos + Vector3.new(0, -1.4, 0)
		p.CFrame = CFrame.new(at)
		size(p, 3.4 * math.max(0.14, math.abs(math.cos(k * 20))), 3.4)
		for i, c in orbitCoins do
			local a = k * 18 + i * (math.pi * 2 / 3)
			c.CFrame = CFrame.new(at + Vector3.new(math.cos(a) * 2.1, math.sin(a) * 1.6, math.sin(a) * 1.1))
			size(c, 1.5 * math.max(0.18, math.abs(math.cos(k * 26 + i))), 1.5)
		end
	end
end

-- FIREWORK: whistling high-arcing golden comet shell with roaring dual-color crimson & gold tail plume!
Carrier.firework = function(rig, T)
	local p = T.sprite(rig, "Shell", "clw_shell", Vector2.new(2.8, 2.8))
	local core = orb(rig, "ShellGlow", 1.1, C(255, 212, 96), 0.15)
	trailFx(rig, T, p, {
		texture = "clw_spark",
		color = T.hot(C(255, 192, 64)),
		size = T.seq({ { 0, 0.9 }, { 1, 0 } }),
		rate = 68,
		life = { 0.45, 0.8 },
		speed = { 1.5, 3.2 },
		spread = 32,
		direction = Enum.NormalId.Bottom,
		emission = 0.95,
		brightness = 2.8,
	})
	trailFx(rig, T, core, {
		texture = "clw_spark",
		color = T.hot(C(255, 76, 138)),
		size = T.seq({ { 0, 0.65 }, { 1, 0 } }),
		rate = 28,
		life = { 0.35, 0.65 },
		speed = { 1.2, 2.5 },
		spread = 45,
		emission = 0.95,
		brightness = 2.6,
	})
	T.light(rig, core, C(255, 180, 72), 20, 1.4)
	return function(_k, pos)
		local at = pos + Vector3.new(0, -1.2, 0)
		p.CFrame = CFrame.new(at)
		core.CFrame = CFrame.new(at)
	end
end

---------------------------------------------------------------- BURSTS
-- Each builds its burst at `at` and returns step(q) for q from 0 to 1.
local Burst = {}

local function grow(rig, T, name, tex, colour, from, to, delayQ: number?)
	local p, img = glow(rig, T, name, tex, from, from, colour, if delayQ then 1 else 0)
	local startQ = delayQ or 0
	return function(q, at)
		p.CFrame = CFrame.new(at)
		if q < startQ then
			if img then
				img.ImageTransparency = 1
			end
			return
		end
		local lq = math.clamp((q - startQ) / math.max(1 - startQ, 0.01), 0, 1)
		size(p, from + (to - from) * lq ^ 0.48)
		if img then
			img.ImageTransparency = lq
		end
	end
end

-- PAPER PLANE BURST: whirling origami tornado of 48 fluttering paper scraps + spinning unfolding shockwave!
Burst.paper_plane = function(rig, T, at)
	pop(rig, T, CFrame.new(at), {
		texture = "clp_scrap",
		color = C(255, 255, 255),
		size = NumberSequence.new(0.8),
		transparency = T.seq({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }),
		life = { 1.1, 1.55 },
		speed = { 9, 16 },
		spread = 180,
		accel = Vector3.new(0, -9, 0),
		rotSpeed = 380,
		emission = 0.25,
		brightness = 1.4,
	}, 48)
	local p, img = T.sprite(rig, "Unfold", "clp_plane", Vector2.new(4, 4))
	return function(q)
		p.CFrame = CFrame.new(at)
		size(p, 4 + q * 11)
		if img then
			img.Rotation = q * 240
			img.ImageTransparency = q
		end
	end
end

-- BUBBLE BURST: triple concentric rainbow shockwaves + 48 shimmering high-speed soap droplets!
Burst.bubble = function(rig, T, at)
	local g1 = grow(rig, T, "PopRing1", "clb_pop", C(145, 235, 255), 2.5, 19, 0)
	local g2 = grow(rig, T, "PopRing2", "clb_pop", C(255, 155, 235), 2, 16, 0.12)
	local g3 = grow(rig, T, "PopRing3", "clb_pop", C(200, 255, 240), 1.5, 13, 0.24)
	pop(rig, T, CFrame.new(at), {
		texture = "clb_drop",
		color = T.hot(C(165, 238, 255)),
		size = T.seq({ { 0, 0.85 }, { 1, 0 } }),
		life = { 0.6, 1.1 },
		speed = { 9, 18 },
		spread = 180,
		emission = 0.9,
		brightness = 2.6,
	}, 48)
	return function(q)
		g1(q, at)
		g2(q, at)
		g3(q, at)
	end
end

-- ROCKET BURST: twin-stage blazing plasma bloom + 65 roaring fireballs + flash light!
Burst.rocket = function(rig, T, at)
	local g1 = grow(rig, T, "BoomOuter", "clr_burst", C(255, 145, 36), 3, 22, 0)
	local g2 = grow(rig, T, "BoomCore", "clr_burst", C(255, 235, 140), 2, 15, 0.08)
	local flash = orb(rig, "RocketFlash", 2.5, C(255, 200, 96), 0.1)
	flash.CFrame = CFrame.new(at)
	T.light(rig, flash, C(255, 155, 42), 26, 1.5)
	pop(rig, T, CFrame.new(at), {
		texture = "clr_flame",
		color = T.hot(C(255, 118, 28)),
		size = T.seq({ { 0, 1.6 }, { 1, 0 } }),
		life = { 0.6, 1.15 },
		speed = { 12, 22 },
		spread = 180,
		accel = Vector3.new(0, -6, 0),
		emission = 0.95,
		brightness = 2.9,
	}, 65)
	return function(q)
		g1(q, at)
		g2(q, at)
		flash.Transparency = math.min(1, 0.1 + q * 1.4)
		local s = 2.5 + q * 4.5
		flash.Size = Vector3.new(s, s, s)
	end
end

-- LIGHTNING BURST: Zeus Thunderclap — double strobe-flashing storm core + 6 snapping radial lightning tendrils!
Burst.lightning = function(rig, T, at)
	local g1 = grow(rig, T, "ThunderA", "cll_flash", C(205, 238, 255), 5, 24, 0)
	local g2 = grow(rig, T, "ThunderB", "cll_flash", C(145, 185, 255), 4, 20, 0.14)
	local core = T.holder(rig, "StormCenter")
	core.CFrame = CFrame.new(at)
	T.light(rig, core, C(165, 225, 255), 28, 1.5)
	local tips = {}
	for i = 1, 6 do
		local tip = T.holder(rig, "TendrilTip" .. i)
		local bm = T.beam(rig, "Tendril" .. i, core, tip, "cll_bolt", {
			width = 0.9,
			width1 = 0.25,
			length = 2,
			speed = 0,
			color = if i % 2 == 0 then C(140, 215, 255) else C(225, 245, 255),
			transparency = 0,
			emission = 1,
			brightness = 3.0,
		})
		if bm then
			bm.TextureMode = Enum.TextureMode.Stretch
		end
		tips[i] = { tip = tip, bm = bm }
	end
	return function(q)
		g1(math.min(1, q * 1.35), at)
		g2(q, at)
		local rnd = Random.new(math.floor(q * 32) + 7)
		local reach = 4 + q * 12
		for i, td in tips do
			local a = (i / 6) * math.pi * 2 + (rnd:NextNumber() - 0.5) * 0.45
			local el = (rnd:NextNumber() - 0.5) * 8
			td.tip.CFrame = CFrame.new(at + Vector3.new(math.cos(a) * reach, el, math.sin(a) * reach))
			if td.bm then
				td.bm.Transparency = NumberSequence.new(math.clamp(q * 1.25, 0, 1))
			end
		end
	end
end

-- BUTTERFLY BURST: dazzling kaleidoscope prism explosion + 3 spiraling expanding wings!
Burst.butterfly = function(rig, T, at)
	for _, colour in { C(63, 224, 255), C(158, 92, 255), C(255, 79, 168), C(255, 214, 82) } do
		pop(rig, T, CFrame.new(at), {
			texture = "clf_scatter",
			color = T.hot(colour),
			size = T.seq({ { 0, 1.15 }, { 1, 0 } }),
			life = { 0.9, 1.45 },
			speed = { 7, 14 },
			spread = 180,
			rotSpeed = 260,
			emission = 0.95,
			brightness = 2.6,
		}, 18)
	end
	local wings = {}
	for i = 1, 3 do
		wings[i] = T.sprite(rig, "Wings" .. i, "clf_wing", Vector2.new(3.5, 3.5))
	end
	return function(q)
		for i, p in wings do
			local a = q * 7 + i * (math.pi * 2 / 3)
			local r = q * 6.5
			p.CFrame = CFrame.new(at + Vector3.new(math.cos(a) * r, q * 3.2 + math.sin(a) * 1.5, math.sin(a) * r))
			local w = (3.5 + q * 5.5) * math.max(0.2, math.abs(math.cos(q * 24 + i)))
			size(p, w, 3.5 + q * 5.5)
		end
	end
end

-- COMET BURST: colossal celestial impact crater + dual sapphire/violet shockwaves + meteor shower!
Burst.comet = function(rig, T, at)
	local g1 = grow(rig, T, "CraterOuter", "clc_crater", C(110, 205, 255), 3.5, 24, 0)
	local g2 = grow(rig, T, "CraterInner", "clc_crater", C(200, 145, 255), 2.5, 17, 0.14)
	local flash = orb(rig, "CometFlash", 2.6, C(165, 232, 255), 0.1)
	flash.CFrame = CFrame.new(at)
	T.light(rig, flash, C(120, 205, 255), 26, 1.5)
	pop(rig, T, CFrame.new(at), {
		texture = "clc_head",
		color = T.hot(C(145, 224, 255)),
		size = T.seq({ { 0, 1.3 }, { 1, 0 } }),
		life = { 0.75, 1.3 },
		speed = { 10, 20 },
		spread = 180,
		emission = 0.95,
		brightness = 2.9,
	}, 42)
	return function(q)
		g1(q, at)
		g2(q, at)
		flash.Transparency = math.min(1, 0.1 + q * 1.35)
		local s = 2.6 + q * 5.5
		flash.Size = Vector3.new(s, s, s)
	end
end

-- NEON SIGN BURST: electrifying Vegas showtime strobe + dual expanding pink/cyan frames + neon sparks!
Burst.neon_sign = function(rig, T, at)
	local p, img = glow(rig, T, "FlickerPink", "cln_glow", 14, 7, C(255, 72, 174), 0)
	local f1 = grow(rig, T, "FrameOutPink", "cln_frame", C(255, 72, 174), 5, 20, 0)
	local f2 = grow(rig, T, "FrameOutCyan", "cln_frame", C(64, 232, 255), 4, 17, 0.12)
	pop(rig, T, CFrame.new(at), {
		texture = "cln_glow",
		color = T.hot(C(255, 86, 192)),
		size = T.seq({ { 0, 1.4 }, { 1, 0 } }),
		life = { 0.55, 1.0 },
		speed = { 9, 17 },
		spread = 180,
		emission = 0.95,
		brightness = 2.8,
	}, 36)
	T.light(rig, p, C(255, 79, 168), 24, 1.45)
	return function(q)
		p.CFrame = CFrame.new(at)
		f1(q, at)
		f2(q, at)
		if img then
			img.ImageTransparency = if (q * 11) % 1 < 0.55 then q * 0.65 else 0.92
		end
	end
end

-- GOLD COIN BURST: JACKPOT TREASURE EXPLOSION — 48 heavy spinning coins + dual blinding gold starbursts!
Burst.gold_coin = function(rig, T, at)
	pop(rig, T, CFrame.new(at), {
		texture = "clg_coin",
		color = C(255, 255, 255),
		size = NumberSequence.new(0.95),
		transparency = T.seq({ { 0, 0 }, { 0.85, 0 }, { 1, 1 } }),
		life = { 1.15, 1.55 },
		speed = { 10, 19 },
		spread = 180,
		accel = Vector3.new(0, -22, 0),
		rotSpeed = 380,
		emission = 0.2,
		brightness = 1.4,
	}, 48)
	pop(rig, T, CFrame.new(at), {
		texture = "clg_glint",
		color = T.hot(C(255, 224, 96)),
		size = T.seq({ { 0, 1.5 }, { 1, 0 } }),
		life = { 0.6, 1.1 },
		speed = { 8, 16 },
		spread = 180,
		emission = 0.95,
		brightness = 3.0,
	}, 32)
	local g1 = grow(rig, T, "ShineA", "clg_glint", C(255, 218, 76), 3, 18, 0)
	local g2 = grow(rig, T, "ShineB", "clg_glint", C(255, 245, 185), 2, 13, 0.14)
	local flash = orb(rig, "GoldFlash", 2.2, C(255, 220, 88), 0.1)
	flash.CFrame = CFrame.new(at)
	T.light(rig, flash, C(255, 214, 68), 26, 1.5)
	return function(q)
		g1(q, at)
		g2(q, at)
		flash.Transparency = math.min(1, 0.1 + q * 1.4)
	end
end

-- FIREWORK BURST: GRAND FINALE 3-SHELL CHRYSANTHEMUM DISPLAY — huge primary multi-color bloom
-- followed by 2 offset secondary peony sub-bursts flanking the Core!
Burst.firework = function(rig, T, at)
	local g1 = grow(rig, T, "ShellMain", "clw_burst", C(255, 96, 152), 3, 24, 0)
	local g2 = grow(rig, T, "ShellLeft", "clw_burst", C(255, 214, 64), 2, 16, 0.18)
	local g3 = grow(rig, T, "ShellRight", "clw_burst", C(64, 232, 255), 2, 16, 0.26)
	local flash = orb(rig, "FwFlash", 2.4, C(255, 232, 145), 0.1)
	flash.CFrame = CFrame.new(at)
	T.light(rig, flash, C(255, 200, 120), 28, 1.5)
	for _, colour in { C(255, 76, 132), C(255, 214, 63), C(63, 228, 255) } do
		pop(rig, T, CFrame.new(at), {
			texture = "clw_spark",
			color = T.hot(colour),
			size = T.seq({ { 0, 1.05 }, { 1, 0 } }),
			life = { 0.85, 1.35 },
			speed = { 14, 24 },
			spread = 180,
			accel = Vector3.new(0, -10, 0),
			emission = 0.95,
			brightness = 2.9,
		}, 32)
	end
	local leftAt = at + Vector3.new(-6.5, 3.2, 1.5)
	local rightAt = at + Vector3.new(6.5, 2.6, -1.5)
	local firedL, firedR = false, false
	return function(q)
		g1(q, at)
		g2(q, leftAt)
		g3(q, rightAt)
		flash.Transparency = math.min(1, 0.1 + q * 1.45)
		if not firedL and q >= 0.18 then
			firedL = true
			pop(rig, T, CFrame.new(leftAt), {
				texture = "clw_spark",
				color = T.hot(C(255, 214, 64)),
				size = T.seq({ { 0, 0.9 }, { 1, 0 } }),
				life = { 0.7, 1.1 },
				speed = { 10, 18 },
				spread = 180,
				accel = Vector3.new(0, -9, 0),
				emission = 0.95,
				brightness = 2.8,
			}, 26)
		end
		if not firedR and q >= 0.26 then
			firedR = true
			pop(rig, T, CFrame.new(rightAt), {
				texture = "clw_spark",
				color = T.hot(C(64, 232, 255)),
				size = T.seq({ { 0, 0.9 }, { 1, 0 } }),
				life = { 0.7, 1.1 },
				speed = { 10, 18 },
				spread = 180,
				accel = Vector3.new(0, -9, 0),
				emission = 0.95,
				brightness = 2.8,
			}, 26)
		end
	end
end

---------------------------------------------------------------- DRIVING
local function add(rig, life: number, step)
	rig.age, rig.life, rig.update = 0, life, step
	table.insert(ClueStyles.live, rig)
end

-- The carrier for a clue flying from `from` to `to` over `time` seconds.
function ClueStyles.fly(style: string?, parent: Instance, from: Vector3, to: Vector3, time: number?)
	local build = style and Carrier[style]
	local T = Auras.Toolkit
	if not build or not T then
		return nil
	end
	local rig = newRig(parent, "ClueFlight")
	local ok, step = pcall(build, rig, T)
	if not ok then
		ClueStyles.lastError = tostring(style) .. ": " .. tostring(step)
		rig.model:Destroy()
		return nil
	end
	local lift = if style == "firework" then 9 else 4
	local last = from
	add(rig, time or Config.Feel.SpinUp, function(it)
		local k = math.clamp(it.age / it.life, 0, 1)
		local pos = Payoffs.flightPos(from, to, k, lift)
		step(k, pos, pos - last)
		last = pos
	end)
	return rig
end

-- The burst at the Core when the clue's score lands.
function ClueStyles.burst(style: string?, parent: Instance, at: Vector3)
	local build = style and Burst[style]
	local T = Auras.Toolkit
	if not build or not T then
		return nil
	end
	local rig = newRig(parent, "ClueBurst")
	local ok, step = pcall(build, rig, T, at)
	if not ok then
		ClueStyles.lastError = tostring(style) .. " burst: " .. tostring(step)
		rig.model:Destroy()
		return nil
	end
	add(rig, ClueStyles.BurstLife, function(it)
		step(math.clamp(it.age / it.life, 0, 1))
	end)
	return rig
end

function ClueStyles.step(dt: number)
	for i = #ClueStyles.live, 1, -1 do
		local rig = ClueStyles.live[i]
		rig.age += dt
		if rig.age >= rig.life or not rig.model.Parent then
			if rig.model.Parent then
				rig.model:Destroy()
			end
			table.remove(ClueStyles.live, i)
		else
			local ok, err = pcall(rig.update, rig)
			if not ok then
				ClueStyles.lastError = tostring(err)
			end
		end
	end
end

function ClueStyles.clear()
	for _, rig in ClueStyles.live do
		if rig.model.Parent then
			rig.model:Destroy()
		end
	end
	ClueStyles.live = {}
end

return ClueStyles
