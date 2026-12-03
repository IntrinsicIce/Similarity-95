--!nocheck
-- The top podium skins' signature effects (build prompt 15), on every
-- client, built with Auras' toolkit so they keep the effect rules (locked,
-- unlit, under the rate cap, solid objects white-tinted). Each skin draws
-- only its own sheets (PodiumFx.Prefix). The server dresses the podium
-- itself (shared/PodiumLooks) and marks its folder with the skin.
--   lava        embers rise off the lift; a molten glow under the lectern
--   galaxy      stars drift up the colour strip
--   gold_rush   gold glints; coins spill off the lift when you score
--   royal       a crown hovers over the lectern, sparkling
--   vip_podium  two spotlights sweep up from the lift; gold glints
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local PodiumLooks = require(Shared:WaitForChild("PodiumLooks") :: any)
local Auras = require(script.Parent:WaitForChild("Auras") :: any)

local PodiumFx = {}
PodiumFx.Prefix = {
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

local Build = {}

Build.lava = function(rig, T)
	local ORANGE = C(255, 120, 20)
	local ring = T.holder(rig, "EmberRing", Vector3.new(6, 0.2, 6))
	T.emitter(rig, ring, "Embers", {
		texture = "pfx_lava_ember",
		color = T.hot(ORANGE),
		size = T.seq({ { 0, 0.5 }, { 1, 0 } }),
		rate = 22,
		life = { 1.2, 1.8 },
		speed = { 2.5, 4.5 },
		spread = 12,
		emission = 0.8,
		brightness = 2.2,
		shape = T.DISC,
	})
	local glow, img = T.sprite(rig, "MoltenGlow", "pfx_lava_glow", Vector2.new(5, 3))
	glow:SetAttribute("Glow", true)
	if img then
		img.ImageColor3 = ORANGE
		img.ImageTransparency = 0.45
	end
	T.light(rig, ring, ORANGE, 12, 0.8)
	rig.step = function(t, lift, lectern)
		ring.CFrame = lift.CFrame * CFrame.new(0, 0, 0) * CFrame.Angles(0, 0, -math.pi / 2) * CFrame.new(0, 0.2, 0)
		glow.CFrame = lectern.CFrame * CFrame.new(0, -1.4, -1.2)
		if img then
			img.ImageTransparency = 0.4 + 0.15 * math.sin(t * 2.3)
		end
	end
end

Build.galaxy = function(rig, T, folder)
	local VIOLET = C(170, 110, 255)
	local strip = folder:FindFirstChild("Strip")
	local h = T.holder(rig, "StarStrip", if strip then strip.Size + Vector3.new(0.4, 0, 0.4) else Vector3.new(2, 15, 1))
	T.emitter(rig, h, "Stars", {
		texture = "pfx_galaxy_star",
		color = T.hot(VIOLET),
		size = T.seq({ { 0, 0 }, { 0.3, 0.6 }, { 1, 0 } }),
		rate = 14,
		life = { 2.5, 3.5 },
		speed = { 1.5, 2.5 },
		spread = 5,
		emission = 0.8,
		brightness = 2.2,
		shape = Enum.ParticleEmitterShape.Box,
		volume = true,
	})
	T.emitter(rig, h, "Dust", {
		texture = "pfx_galaxy_dust",
		color = C(120, 90, 255),
		size = T.seq({ { 0, 1 }, { 1, 2 } }),
		transparency = T.seq({ { 0, 1 }, { 0.3, 0.6 }, { 1, 1 } }),
		rate = 4,
		life = { 3, 4 },
		speed = { 0.5, 1 },
		emission = 0.6,
		brightness = 1.4,
		shape = Enum.ParticleEmitterShape.Box,
		volume = true,
	})
	rig.step = function(_t, _lift, _lectern)
		if strip then
			h.CFrame = strip.CFrame
		end
	end
end

Build.gold_rush = function(rig, T)
	local GOLDEN = C(255, 210, 70)
	local sparkle = T.holder(rig, "Glints", Vector3.new(4, 4, 3))
	T.emitter(rig, sparkle, "Glint", {
		texture = "pfx_gold_glint",
		color = T.hot(GOLDEN),
		size = T.seq({ { 0, 0 }, { 0.3, 0.9 }, { 1, 0 } }),
		transparency = NumberSequence.new(0.1),
		rate = 5,
		life = { 0.3, 0.5 },
		speed = { 0.01, 0.02 },
		emission = 0.8,
		brightness = 2.4,
		shape = Enum.ParticleEmitterShape.Box,
		volume = true,
	})
	local spill = T.holder(rig, "CoinSpill")
	rig.scored = function(score: number)
		local e = T.emitter(rig, spill, "Coins", {
			texture = "pfx_gold_coin",
			color = C(255, 255, 255),
			size = NumberSequence.new(0.6),
			transparency = T.seq({ { 0, 0 }, { 0.85, 0 }, { 1, 1 } }),
			rate = 0,
			life = { 1.1, 1.5 },
			speed = { 6, 10 },
			spread = 50,
			accel = Vector3.new(0, -22, 0),
			rotSpeed = 300,
			emission = 0.1,
			brightness = 1.2,
		})
		if e then
			e:Emit(math.clamp(math.floor(score / 6), 4, 18))
			task.delay(2, function()
				e:Destroy()
			end)
		end
	end
	rig.step = function(_t, lift, lectern)
		sparkle.CFrame = lectern.CFrame
		spill.CFrame = lift.CFrame * CFrame.Angles(0, 0, -math.pi / 2) * CFrame.new(0, 0.4, 0)
	end
end

Build.royal = function(rig, T)
	local crown = T.sprite(rig, "Crown", "pfx_royal_crown", Vector2.new(2.6, 2.6))
	local sp = T.holder(rig, "CrownSparkle", Vector3.new(3, 2, 3))
	T.emitter(rig, sp, "Sparkle", {
		texture = "pfx_royal_sparkle",
		color = T.hot(C(255, 220, 120)),
		size = T.seq({ { 0, 0 }, { 0.3, 0.8 }, { 1, 0 } }),
		transparency = NumberSequence.new(0.1),
		rate = 7,
		life = { 0.3, 0.5 },
		speed = { 0.01, 0.02 },
		emission = 0.8,
		brightness = 2.4,
		shape = T.SPHERE,
		volume = true,
	})
	T.light(rig, sp, C(255, 210, 120), 10, 0.7)
	rig.step = function(t, _lift, lectern)
		local at = lectern.CFrame * CFrame.new(0, 3.4 + math.sin(t * 1.6) * 0.2, 0)
		crown.CFrame = at
		sp.CFrame = at
	end
end

Build.vip_podium = function(rig, T)
	local GOLDEN = C(255, 220, 140)
	local beams = {}
	for i = 1, 2 do
		local a, b = T.holder(rig, "SpotFoot" .. i), T.holder(rig, "SpotTip" .. i)
		local bm = T.beam(rig, "Spot" .. i, a, b, "pfx_vip_beam", {
			width = 0.6,
			width1 = 5,
			length = 10,
			speed = 1.5,
			color = GOLDEN,
			transparency = 0.5,
			emission = 0.5,
			brightness = 1.4,
		})
		if bm then
			bm.Transparency = NumberSequence.new(0.35, 0.9)
		end
		beams[i] = { a = a, b = b }
	end
	local sparkle = T.holder(rig, "Glints", Vector3.new(4, 4, 3))
	T.emitter(rig, sparkle, "Glint", {
		texture = "pfx_vip_glint",
		color = T.hot(GOLDEN),
		size = T.seq({ { 0, 0 }, { 0.3, 0.9 }, { 1, 0 } }),
		transparency = NumberSequence.new(0.1),
		rate = 5,
		life = { 0.3, 0.5 },
		speed = { 0.01, 0.02 },
		emission = 0.8,
		brightness = 2.4,
		shape = Enum.ParticleEmitterShape.Box,
		volume = true,
	})
	rig.step = function(t, lift, lectern)
		local top = lift.CFrame * CFrame.Angles(0, 0, -math.pi / 2)
		for i, b in beams do
			local side = if i == 1 then -1 else 1
			b.a.CFrame = top * CFrame.new(side * 2.2, 0.2, 1)
			local sweep = math.sin(t * 0.8 + i * 1.7) * 0.9
			b.b.CFrame = top * CFrame.Angles(0, sweep * side, 0) * CFrame.new(side * 9, 26, 6)
		end
		sparkle.CFrame = lectern.CFrame
	end
end

-- Builds the effects for one podium folder (its Skin attribute). Returns the
-- rig, or nil for a skin without a signature effect.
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

-- A clue by `key` landed with `score` (gold coins spill).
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
