--!nocheck
-- Clue styles (build prompt 15): how the setter's clue word flies to the
-- Core and how its score bursts, seen by everyone in the chamber. The word
-- itself is Payoffs.flyWord's; a style adds a carrier that rides the same
-- path (Payoffs.flightPos) and a burst at the Core when the score lands.
-- Built with Auras' toolkit (the effect rules); each style draws only its
-- own sheets (ClueStyles.Prefix). The starter, Classic, adds nothing.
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

---------------------------------------------------------------- carriers
-- Each returns step(k, pos, vel) for the flight, k from 0 to 1.
local Carrier = {}

Carrier.paper_plane = function(rig, T)
	local p, img = T.sprite(rig, "Plane", "clp_plane", Vector2.new(3, 3))
	return function(k, pos, vel)
		p.CFrame = CFrame.new(pos + Vector3.new(0, -1.4, 0))
		if img then
			img.Rotation = aim(vel) + math.sin(k * 12) * 6
		end
	end
end

Carrier.bubble = function(rig, T)
	local p = T.sprite(rig, "Bubble", "clb_bubble", Vector2.new(6, 6))
	return function(k, pos)
		p.CFrame = CFrame.new(pos)
		size(p, 6 + math.sin(k * 20) * 0.3, 6 - math.sin(k * 20) * 0.3)
	end
end

Carrier.rocket = function(rig, T)
	local p, img = T.sprite(rig, "Rocket", "clr_rocket", Vector2.new(3.2, 3.2))
	trailFx(rig, T, p, {
		texture = "clr_flame",
		color = T.hot(C(255, 140, 40)),
		size = T.seq({ { 0, 1 }, { 1, 0 } }),
		rate = 70,
		life = { 0.3, 0.5 },
		speed = { 0.5, 1 },
		spread = 30,
		emission = 0.8,
		brightness = 2.2,
	})
	return function(_k, pos, vel)
		p.CFrame = CFrame.new(pos + Vector3.new(0, -1.4, 0))
		if img then
			img.Rotation = aim(vel)
		end
	end
end

Carrier.lightning = function(rig, T)
	local N = 5
	local pts, segs = {}, {}
	for i = 0, N do
		pts[i] = T.holder(rig, "BoltPt" .. i)
	end
	for i = 1, N do
		segs[i] = T.beam(rig, "Bolt" .. i, pts[i - 1], pts[i], "cll_bolt", {
			width = 0.6,
			width1 = 0.5,
			length = 2,
			speed = 0,
			color = C(190, 220, 255),
			transparency = 0,
			emission = 0.9,
			brightness = 2.4,
		})
		if segs[i] then
			segs[i].TextureMode = Enum.TextureMode.Stretch
		end
	end
	local start
	return function(k, pos)
		start = start or pos
		local rnd = Random.new(math.floor(k * 30))
		for i = 0, N do
			local q = i / N
			local jit = if i == 0 or i == N then 0 else 1
			pts[i].CFrame = CFrame.new(
				start:Lerp(pos, q) + Vector3.new((rnd:NextNumber() - 0.5) * jit, (rnd:NextNumber() - 0.5) * jit, 0)
			)
		end
	end
end

Carrier.butterfly = function(rig, T)
	local p = T.sprite(rig, "Butterfly", "clf_wing", Vector2.new(3, 3))
	local dust = T.holder(rig, "Dust")
	trailFx(rig, T, dust, {
		texture = "clf_scatter",
		color = T.hot(C(140, 220, 255)),
		size = T.seq({ { 0, 0.5 }, { 1, 0 } }),
		rate = 20,
		life = { 0.5, 0.8 },
		speed = { 0.2, 0.5 },
		spread = 180,
		emission = 0.8,
		brightness = 2.2,
	})
	return function(k, pos)
		local wob = Vector3.new(math.sin(k * 14) * 1.2, math.cos(k * 9) * 0.8 - 1.2, 0)
		p.CFrame = CFrame.new(pos + wob)
		dust.CFrame = p.CFrame
		size(p, 3 * (0.35 + 0.65 * math.abs(math.cos(k * 40))), 3)
	end
end

Carrier.comet = function(rig, T)
	local p, img = T.sprite(rig, "Comet", "clc_head", Vector2.new(3.4, 3.4))
	local tr = T.trail(rig, p, "clc_tail", C(140, 200, 255), 1.4)
	if tr then
		tr.Lifetime = 0.5
	end
	return function(_k, pos, vel)
		p.CFrame = CFrame.new(pos + Vector3.new(0, -1.2, 0))
		if img then
			img.Rotation = aim(vel)
		end
	end
end

Carrier.neon_sign = function(rig, T)
	local frame, fimg = glow(rig, T, "Frame", "cln_frame", 6.5, 2, C(255, 79, 168), 0)
	local halo, himg = glow(rig, T, "Halo", "cln_glow", 7, 3, C(255, 79, 168), 0.5)
	return function(k, pos)
		frame.CFrame = CFrame.new(pos)
		halo.CFrame = CFrame.new(pos)
		local buzz = if (k * 23) % 1 < 0.12 then 0.6 else 0
		if fimg then
			fimg.ImageTransparency = buzz
		end
		if himg then
			himg.ImageTransparency = 0.5 + buzz * 0.5
		end
	end
end

Carrier.gold_coin = function(rig, T)
	local p = T.sprite(rig, "Coin", "clg_coin", Vector2.new(2.6, 2.6))
	trailFx(rig, T, p, {
		texture = "clg_glint",
		color = T.hot(C(255, 220, 90)),
		size = T.seq({ { 0, 0.6 }, { 1, 0 } }),
		rate = 24,
		life = { 0.3, 0.5 },
		speed = { 0.2, 0.6 },
		spread = 180,
		emission = 0.8,
		brightness = 2.4,
	})
	return function(k, pos)
		p.CFrame = CFrame.new(pos + Vector3.new(0, -1.5, 0))
		size(p, 2.6 * math.max(0.1, math.abs(math.cos(k * 18))), 2.6)
	end
end

Carrier.firework = function(rig, T)
	local p = T.sprite(rig, "Shell", "clw_shell", Vector2.new(2, 2))
	trailFx(rig, T, p, {
		texture = "clw_spark",
		color = T.hot(C(255, 180, 80)),
		size = T.seq({ { 0, 0.6 }, { 1, 0 } }),
		rate = 60,
		life = { 0.4, 0.6 },
		speed = { 1, 2 },
		spread = 25,
		direction = Enum.NormalId.Bottom,
		emission = 0.8,
		brightness = 2.4,
	})
	return function(_k, pos)
		p.CFrame = CFrame.new(pos + Vector3.new(0, -1.3, 0))
	end
end

---------------------------------------------------------------- bursts
-- Each builds its burst at `at` and returns step(q) for q from 0 to 1.
local Burst = {}

local function grow(rig, T, name, tex, colour, from, to)
	local p, img = glow(rig, T, name, tex, from, from, colour, 0)
	return function(q, at)
		p.CFrame = CFrame.new(at)
		size(p, from + (to - from) * q ^ 0.5)
		if img then
			img.ImageTransparency = q
		end
	end
end

Burst.paper_plane = function(rig, T, at)
	pop(rig, T, CFrame.new(at), {
		texture = "clp_scrap",
		color = C(255, 255, 255),
		size = NumberSequence.new(0.6),
		transparency = T.seq({ { 0, 0 }, { 0.8, 0 }, { 1, 1 } }),
		life = { 1, 1.4 },
		speed = { 6, 10 },
		spread = 180,
		accel = Vector3.new(0, -8, 0),
		rotSpeed = 300,
		emission = 0.1,
		brightness = 1.2,
	}, 24)
	local p, img = T.sprite(rig, "Unfold", "clp_plane", Vector2.new(3, 3))
	return function(q)
		p.CFrame = CFrame.new(at)
		size(p, 3 + q * 6)
		if img then
			img.ImageTransparency = q
		end
	end
end

Burst.bubble = function(rig, T, at)
	local g = grow(rig, T, "PopRing", "clb_pop", C(170, 230, 255), 2, 14)
	pop(rig, T, CFrame.new(at), {
		texture = "clb_drop",
		color = T.hot(C(170, 230, 255)),
		size = T.seq({ { 0, 0.6 }, { 1, 0 } }),
		life = { 0.5, 0.8 },
		speed = { 6, 12 },
		spread = 180,
		emission = 0.8,
		brightness = 2.2,
	}, 24)
	return function(q)
		g(q, at)
	end
end

Burst.rocket = function(rig, T, at)
	local g = grow(rig, T, "Boom", "clr_burst", C(255, 170, 60), 2, 16)
	pop(rig, T, CFrame.new(at), {
		texture = "clr_flame",
		color = T.hot(C(255, 120, 40)),
		size = T.seq({ { 0, 1.2 }, { 1, 0 } }),
		life = { 0.5, 0.9 },
		speed = { 10, 16 },
		spread = 180,
		emission = 0.8,
		brightness = 2.4,
	}, 40)
	return function(q)
		g(q, at)
	end
end

Burst.lightning = function(rig, T, at)
	local g = grow(rig, T, "Thunder", "cll_flash", C(200, 225, 255), 4, 18)
	return function(q)
		g(math.min(1, q * 1.4), at)
	end
end

Burst.butterfly = function(rig, T, at)
	for _, colour in { C(63, 224, 255), C(138, 92, 255), C(255, 79, 168) } do
		pop(rig, T, CFrame.new(at), {
			texture = "clf_scatter",
			color = T.hot(colour),
			size = T.seq({ { 0, 0.9 }, { 1, 0 } }),
			life = { 0.8, 1.2 },
			speed = { 5, 9 },
			spread = 180,
			rotSpeed = 200,
			emission = 0.8,
			brightness = 2.2,
		}, 14)
	end
	local p = T.sprite(rig, "Wings", "clf_wing", Vector2.new(3, 3))
	return function(q)
		p.CFrame = CFrame.new(at)
		size(p, (3 + q * 5) * math.abs(math.cos(q * 20)), 3 + q * 5)
	end
end

Burst.comet = function(rig, T, at)
	local g = grow(rig, T, "Crater", "clc_crater", C(140, 200, 255), 3, 18)
	return function(q)
		g(q, at)
	end
end

Burst.neon_sign = function(rig, T, at)
	local p, img = glow(rig, T, "Flicker", "cln_glow", 10, 5, C(255, 79, 168), 0)
	return function(q)
		p.CFrame = CFrame.new(at)
		if img then
			img.ImageTransparency = if (q * 9) % 1 < 0.5 then q * 0.6 else 1
		end
	end
end

Burst.gold_coin = function(rig, T, at)
	pop(rig, T, CFrame.new(at), {
		texture = "clg_coin",
		color = C(255, 255, 255),
		size = NumberSequence.new(0.8),
		transparency = T.seq({ { 0, 0 }, { 0.85, 0 }, { 1, 1 } }),
		life = { 1.1, 1.5 },
		speed = { 8, 14 },
		spread = 180,
		accel = Vector3.new(0, -18, 0),
		rotSpeed = 300,
		emission = 0.1,
		brightness = 1.2,
	}, 20)
	local g = grow(rig, T, "Shine", "clg_glint", C(255, 220, 90), 2, 9)
	return function(q)
		g(q, at)
	end
end

Burst.firework = function(rig, T, at)
	local g = grow(rig, T, "Shell", "clw_burst", C(255, 120, 160), 2, 18)
	for _, colour in { C(255, 80, 120), C(255, 210, 63), C(63, 224, 255) } do
		pop(rig, T, CFrame.new(at), {
			texture = "clw_spark",
			color = T.hot(colour),
			size = T.seq({ { 0, 0.8 }, { 1, 0 } }),
			life = { 0.8, 1.2 },
			speed = { 12, 18 },
			spread = 180,
			accel = Vector3.new(0, -8, 0),
			emission = 0.8,
			brightness = 2.4,
		}, 25)
	end
	return function(q)
		g(q, at)
	end
end

---------------------------------------------------------------- driving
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
