--!strict
-- The Core comes alive (build prompt 10.2 and 13), on this screen only:
--   * the three gimbal rings spin at their own speeds and precess slowly;
--   * on each clue they spin up for about 0.6 s, then the score lands: each
--     ring's light segments fill to the score, the gem shifts from cold blue
--     through amber to white-gold, and a ripple crosses the floor rings that
--     reaches further the higher the score;
--   * at 95% or more, a staged flare (about 2.4 s): a ring closes in on the
--     Core and light is dragged in, a crushing flash and burst, a shaft of
--     light up through the oculus, a shockwave across the floor and sparks
--     falling down the shaft;
--   * idle, the gem's heart pulses slowly.
-- Energy layers to the graphics standard (CLAUDE.md), built with Auras'
-- toolkit from the Core's own sheets (cfx_, CoreFx.Prefix): a dark pool and
-- a bold segment well turning opposite ways on the dais, a shimmer shell and
-- glow skin round the gem, light pulled in (much faster during a spin-up), a
-- column of light feeding the Core from the well, three orbiting light orbs
-- with trails; all tinted to the score's colour.
-- Everything is driven by CoreFx.step(dt), so tests can play it frame by
-- frame (CoreFx.clock is the time it has run).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Palette = require(Shared:WaitForChild("Palette") :: any)
local Config = require(Shared:WaitForChild("Config") :: any)
local Auras = require(script.Parent:WaitForChild("Auras") :: any)

local CoreFx = {}

CoreFx.SpinUp = Config.Feel.SpinUp -- seconds of spin-up before a score lands
CoreFx.FillTime = 0.45 -- seconds for the segments to count up
CoreFx.RingSpeeds = { 0.55, -0.8, 0.38 } -- radians a second, idle
CoreFx.SpinBoost = 9 -- times faster during a spin-up
CoreFx.FlareTime = 2.4 -- the 95% flare
CoreFx.Prefix = "cfx_" -- every texture the Core's effects use
CoreFx.PullIdle, CoreFx.PullBoost = 16, 110 -- light pulled in a second

local Colors = {
	cold = Color3.fromRGB(70, 160, 255),
	warm = Color3.fromRGB(255, 186, 60),
	hot = Color3.fromRGB(255, 120, 40),
	gold = Color3.fromRGB(255, 236, 170),
	idle = Color3.fromRGB(255, 120, 196),
}
CoreFx.Colors = Colors

-- The gem's colour for a score: blue under 50, amber to 85, orange to 95,
-- white-gold from 95 (blended between).
function CoreFx.colorFor(score: number): Color3
	if score >= Config.Scale.Pass then
		return Colors.gold
	elseif score >= 85 then
		return Colors.hot:Lerp(Colors.gold, (score - 85) / 10 * 0.5)
	elseif score >= 50 then
		return Colors.warm:Lerp(Colors.hot, (score - 50) / 35)
	end
	return Colors.cold:Lerp(Colors.warm, math.max(0, score - 20) / 30 * 0.4)
end

-- How many floor rings a score's ripple reaches (all four at 95%+).
function CoreFx.ringsReached(score: number): number
	if score >= Config.Scale.Pass then
		return #Config.Chamber.FloorRings
	end
	return math.clamp(math.floor(score / 25) + 1, 1, #Config.Chamber.FloorRings)
end

type State = {
	model: Instance,
	coreCF: CFrame,
	gem: BasePart?,
	heart: BasePart?,
	light: PointLight?,
	rings: { BasePart },
	tilts: { CFrame },
	lights: { { BasePart } },
	floorRings: { BasePart },
	floorBase: { number },
	angles: { number },
	precess: number,
	boost: number,
	pending: { score: number, at: number }?,
	score: number?,
	shown: number, -- segments lit so far (fills toward the target)
	target: number,
	color: Color3,
	ripple: { at: number, reach: number }?,
	flare: { at: number, folder: Instance, step: (number) -> () }?,
	gold: boolean,
	fx: any,
}

local S: State? = nil
CoreFx.clock = 0
CoreFx.lastError = nil :: string?

local function find(model: Instance, name: string): Instance?
	return model:FindFirstChild(name, true)
end

-- Starts animating the Core in a chamber model (from ChamberBuilder).
function CoreFx.attach(model: Instance)
	local assembly = model:FindFirstChild("CoreAssembly")
	if not assembly then
		S = nil
		return
	end
	local core = assembly:FindFirstChild("Core") :: BasePart
	local rings, tilts, lights = {}, {}, {}
	for i = 1, 3 do
		local r = assembly:FindFirstChild("Ring" .. i) :: BasePart?
		if r then
			table.insert(rings, r)
			table.insert(tilts, core.CFrame:ToObjectSpace(r.CFrame))
			local lf = assembly:FindFirstChild("Ring" .. i .. "Lights")
			local list = {}
			if lf then
				for s = 0, 999 do
					local seg = lf:FindFirstChild("Light" .. s) :: BasePart?
					if not seg then
						break
					end
					table.insert(list, seg)
				end
			end
			table.insert(lights, list)
		end
	end
	local floorRings, floorBase = {}, {}
	for i = 1, #Config.Chamber.FloorRings do
		local fr = model:FindFirstChild("FloorRing" .. i) :: BasePart?
		if fr then
			table.insert(floorRings, fr)
			table.insert(floorBase, fr.Transparency)
		end
	end
	S = {
		model = model,
		coreCF = core.CFrame,
		gem = find(assembly, "Gem") :: BasePart?,
		heart = find(assembly, "Heart") :: BasePart?,
		light = core:FindFirstChildOfClass("PointLight"),
		rings = rings,
		tilts = tilts,
		lights = lights,
		floorRings = floorRings,
		floorBase = floorBase,
		angles = { 0, 0, 0 },
		precess = 0,
		boost = 0,
		pending = nil,
		score = nil,
		shown = 0,
		target = 0,
		color = Colors.idle,
		ripple = nil,
		flare = nil,
		gold = false,
		fx = nil,
	}
	CoreFx.clock = 0
	local ok, rig = pcall(CoreFx.buildEnergy, S :: any)
	if ok then
		(S :: any).fx = rig
	else
		CoreFx.lastError = "energy: " .. tostring(rig)
	end
end

local function newRig(parent: Instance)
	local model = Instance.new("Folder")
	model.Name = "CoreEnergy"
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

-- The steady layers (see the top).
function CoreFx.buildEnergy(s: any): any
	local T = Auras.Toolkit
	if not T then
		return nil
	end
	local rig = newRig(s.model)
	local C = Config.Chamber
	local floor = s.coreCF * CFrame.new(0, -C.CoreHeight, 0)
	local pool, poolImgs = T.plate(rig, "CorePool", Vector3.new(13.6, 0.04, 13.6), "cfx_pool", { T.TOP })
	local well, wellImgs = T.plate(rig, "CoreWell", Vector3.new(11.6, 0.04, 11.6), "cfx_well", { T.TOP })
	for _, img in poolImgs do
		img.ImageColor3 = Color3.fromRGB(40, 14, 90)
		img.ImageTransparency = 0.2
	end
	local shell = T.shell(rig, "cfx_spark", "cfx_glow", s.color, 7)
	shell.CFrame = s.coreCF
	local pull = T.pullIn(rig, shell, "cfx_spark", Color3.new(1, 1, 1), s.color, CoreFx.PullIdle)
	local foot = T.holder(rig, "ColumnFoot")
	foot.CFrame = floor * CFrame.new(0, C.DaisHeight + 0.3, 0)
	local head = T.holder(rig, "ColumnHead")
	head.CFrame = s.coreCF * CFrame.new(0, -1.6, 0)
	local column = T.beam(rig, "Column", foot, head, "cfx_column", {
		width = 2.6,
		width1 = 1.2,
		length = 5,
		speed = 1.6,
		transparency = 0.35,
		emission = 0.6,
		color = s.color,
	})
	local orbs = {}
	for i = 1, 3 do
		local p, img = T.sprite(rig, "Orb" .. i, "cfx_orb", Vector2.new(3.2, 3.2))
		p:SetAttribute("Glow", true)
		local tr = T.trail(rig, p, "cfx_trail", s.color, 1.2)
		table.insert(
			orbs,
			{ part = p, image = img, trail = tr, tilt = CFrame.Angles(math.rad(25 + i * 35), i * 2.1, 0) }
		)
	end
	return {
		rig = rig,
		floor = floor,
		pool = pool,
		well = well,
		wellImages = wellImgs,
		shell = shell,
		pull = pull,
		column = column,
		orbs = orbs,
		spin = 0,
		tint = nil,
	}
end

-- Recolours every tinted layer to the score's colour.
local function tint(fx: any, colour: Color3)
	if fx.tint == colour then
		return
	end
	fx.tint = colour
	for _, img in fx.wellImages do
		img.ImageColor3 = colour
	end
	for _, e in fx.shell:GetChildren() do
		if e:IsA("ParticleEmitter") and e.Name ~= "Pull" then
			e.Color = ColorSequence.new(colour:Lerp(Color3.new(1, 1, 1), 0.4), colour)
		end
	end
	if fx.pull then
		fx.pull.Color = ColorSequence.new(Color3.new(1, 1, 1), colour)
	end
	if fx.column then
		fx.column.Color = ColorSequence.new(colour)
	end
	for _, o in fx.orbs do
		if o.image then
			o.image.ImageColor3 = colour:Lerp(Color3.new(1, 1, 1), 0.3)
		end
		if o.trail then
			o.trail.Color = ColorSequence.new(colour)
		end
	end
end

local function stepEnergy(s: any, dt: number, mult: number, now: number)
	local fx = s.fx
	if not fx then
		return
	end
	local C = Config.Chamber
	tint(fx, s.color)
	fx.spin += dt * mult
	local top = C.DaisHeight + 0.12
	fx.pool.CFrame = fx.floor * CFrame.new(0, top, 0) * CFrame.Angles(0, fx.spin * 0.3, 0)
	fx.well.CFrame = fx.floor * CFrame.new(0, top + 0.06, 0) * CFrame.Angles(0, -fx.spin * 0.55, 0)
	for _, img in fx.wellImages do
		img.ImageTransparency = 0.12 + 0.1 * math.sin(now * 2.2)
	end
	if fx.pull then
		fx.pull.Rate = CoreFx.PullIdle + CoreFx.PullBoost * s.boost * s.boost
	end
	if fx.column then
		fx.column.Transparency = NumberSequence.new(0.3 + 0.15 * math.sin(now * 3))
	end
	for i, o in fx.orbs do
		local a = now * (0.9 + i * 0.25) * (1 + 0.6 * s.boost) + i * 2.1
		o.part.CFrame = s.coreCF * o.tilt * CFrame.new(math.cos(a) * 6.4, 0, math.sin(a) * 6.4)
	end
end

-- The 95% flare: built on landing, stepped by k from 0 to 1, then cleared.
local function span(k: number, a: number, b: number): number
	return math.clamp((k - a) / (b - a), 0, 1)
end

local function startFlare(s: any)
	local T = Auras.Toolkit
	local fx = s.fx
	if not T or not fx then
		return
	end
	if s.flare then
		s.flare.folder:Destroy()
	end
	local rig = fx.rig
	local C = Config.Chamber
	local folder = Instance.new("Folder")
	folder.Name = "CoreFlare"
	folder.Parent = rig.model
	local GOLD = Colors.gold
	local function own(p: Instance)
		p.Parent = folder
		return p
	end
	-- 1. a ring closes in on the Core
	local close, closeImgs = T.disc(rig, "Close", 24, "cfx_close", GOLD, 0)
	own(close)
	-- 2. the crushing flash
	local flash, flashImg = T.sprite(rig, "Flash", "cfx_flash", Vector2.new(4, 4))
	own(flash)
	flash.CFrame = s.coreCF
	-- 3. the shaft up the oculus
	local a = own(T.holder(rig, "ShaftFoot")) :: Part
	a.CFrame = s.coreCF
	local b = own(T.holder(rig, "ShaftTop")) :: Part
	b.CFrame = s.coreCF * CFrame.new(0, C.DomeHigh + 6 - C.CoreHeight, 0)
	local shaft = T.beam(rig, "Shaft", a, b, "cfx_shaft", {
		width = 2,
		length = 8,
		speed = 6,
		transparency = 1,
		emission = 0.6,
		brightness = 1.3,
		color = GOLD,
	})
	-- 4. the shockwave across the floor
	local shock, shockImgs = T.disc(rig, "Shock", C.DaisRadius * 2, "cfx_shock", GOLD, 1)
	own(shock)
	shock.CFrame = fx.floor * CFrame.new(0, C.DaisHeight + 0.3, 0)
	-- 5. sparks falling down the shaft
	local rain = own(T.holder(rig, "SparkRain", Vector3.new(7, 0.4, 7))) :: Part
	rain.CFrame = s.coreCF * CFrame.new(0, 22, 0)
	local fall = T.emitter(rig, rain, "Fall", {
		texture = "cfx_fall",
		color = T.hot(GOLD),
		size = T.seq({ { 0, 0.5 }, { 1, 0.2 } }),
		rate = 0,
		life = { 1.0, 1.4 },
		speed = { 6, 10 },
		accel = Vector3.new(0, -24, 0),
		direction = Enum.NormalId.Bottom,
		emission = 0.8,
		brightness = 2,
		orient = T.PARALLEL,
		shape = T.DISC,
	})
	local burstDone = false
	local function step(k: number)
		-- 1. (0 - 0.3) the ring closes, light is dragged in hard
		local c = span(k, 0, 0.3)
		local size = 24 - 21 * c ^ 1.6
		close.Size = Vector3.new(size, 0.02, size)
		close.CFrame = s.coreCF * CFrame.Angles(0, k * 8, 0)
		for _, img in closeImgs do
			img.ImageTransparency = if k < 0.3 then 0.1 else 1
		end
		if fx.pull then
			fx.pull.Rate = if k < 0.3 then 220 else fx.pull.Rate
		end
		-- 2. (0.3) the crush: a burst of sparks and a flash
		if k >= 0.3 and not burstDone then
			burstDone = true
			T.blast(rig, folder, s.coreCF, "cfx_spark", GOLD, 60, 26)
		end
		local f = span(k, 0.3, 0.55)
		if flashImg then
			local fs = 4 + 22 * f ^ 0.5
			local g = flash:FindFirstChild("Sprite") :: BillboardGui?
			if g then
				g.Size = UDim2.new(fs, 0, fs, 0)
			end
			flashImg.ImageTransparency = if k < 0.3 then 1 else 0.05 + 0.95 * f
		end
		-- 3. (0.3 - 1) the shaft: widens fast, then fades
		if shaft then
			local w = 2 + 6 * span(k, 0.3, 0.42)
			shaft.Width0, shaft.Width1 = w, w * 1.3
			shaft.Transparency = NumberSequence.new(if k < 0.3 then 1 else 0.25 + 0.75 * span(k, 0.55, 1))
		end
		-- 4. (0.32 - 0.75) the shockwave
		local w2 = span(k, 0.32, 0.75)
		local r = C.DaisRadius * 2 + (C.FloorRadius * 2 - 8 - C.DaisRadius * 2) * (1 - (1 - w2) ^ 3)
		shock.Size = Vector3.new(r, 0.02, r)
		for _, img in shockImgs do
			img.ImageTransparency = if k < 0.32 then 1 else 0.05 + 0.95 * w2
		end
		-- 5. (0.4 - 0.85) sparks rain down the shaft
		if fall then
			fall.Rate = if k > 0.4 and k < 0.85 then 45 else 0
		end
	end
	s.flare = { at = CoreFx.clock, folder = folder, step = step }
	step(0)
end

function CoreFx.detach()
	local s = S
	if s and s.fx and s.fx.rig.model.Parent then
		s.fx.rig.model:Destroy()
	end
	S = nil
end

function CoreFx.attached(): boolean
	return S ~= nil
end

-- A clue was scored: spin up, then land the score.
function CoreFx.clue(score: number)
	local s = S
	if not s then
		return
	end
	s.pending = { score = score, at = CoreFx.clock + CoreFx.SpinUp }
	s.boost = 1
end

-- The Core's pick: the room's lights dip and it spins up hard.
function CoreFx.corePick()
	local s = S
	if not s then
		return
	end
	s.boost = 1.4
	for _, d in s.model:GetChildren() do
		if d.Name == "Wash" then
			local l = d:FindFirstChildOfClass("PointLight")
			if l then
				local was = l:GetAttribute("Base") or l.Brightness
				l:SetAttribute("Base", was)
				l.Brightness = was * 0.25
				task.delay(1.4, function()
					l.Brightness = was
				end)
			end
		end
	end
end

-- A new word: the segments empty and the gem goes back to its idle colour.
function CoreFx.reset()
	local s = S
	if not s then
		return
	end
	s.score = nil
	s.pending = nil
	s.target = 0
	s.shown = 0
	s.color = Colors.idle
	s.gold = false
end

local function land(s: State, score: number)
	s.score = score
	local n = #(s.lights[1] or {})
	s.target = math.floor(score / 100 * n + 0.5)
	s.color = CoreFx.colorFor(score)
	s.ripple = { at = CoreFx.clock, reach = CoreFx.ringsReached(score) }
	s.gold = score >= Config.Scale.Pass
	if s.gold then
		startFlare(s)
	end
end

function CoreFx.step(dt: number)
	local s = S
	if not s then
		return
	end
	local ok, err = pcall(function()
		CoreFx.clock += dt
		local now = CoreFx.clock
		-- land a pending score once the spin-up is over
		if s.pending and now >= s.pending.at then
			local sc = s.pending.score
			s.pending = nil
			land(s, sc)
		end
		s.boost = math.max(0, s.boost - dt / (CoreFx.SpinUp + 0.5))
		local mult = 1 + CoreFx.SpinBoost * s.boost * s.boost
		s.precess += dt * 0.12 * mult
		local precess = CFrame.Angles(0, s.precess, 0)
		local parts, cfs = {}, {}
		for i, ring in s.rings do
			s.angles[i] += dt * CoreFx.RingSpeeds[i] * mult
			local cf = s.coreCF * precess * s.tilts[i] * CFrame.Angles(0, s.angles[i], 0)
			table.insert(parts, ring)
			table.insert(cfs, cf)
			for _, seg in s.lights[i] do
				table.insert(parts, seg)
				table.insert(cfs, cf * (seg:GetAttribute("RingLocal") :: CFrame))
			end
		end
		for k, p in parts do
			p.CFrame = cfs[k]
		end
		-- the segments count up toward the score
		if s.shown ~= s.target then
			local n = #(s.lights[1] or {})
			local rate = math.max(1, n) / CoreFx.FillTime
			if s.shown < s.target then
				s.shown = math.min(s.target, s.shown + rate * dt)
			else
				s.shown = math.max(s.target, s.shown - rate * dt * 2)
			end
		end
		local lit = math.floor(s.shown + 1e-6)
		for _, list in s.lights do
			for idx, seg in list do
				seg.Color = if idx <= lit then s.color else Palette.Showtime.coreSegOff
				seg.Transparency = if idx <= lit then 0 else 0.35
			end
		end
		-- the gem and its heart: the score's colour; idle, a slow pulse
		local pulse = 0.5 + 0.5 * math.sin(now * 2.2)
		if s.gem then
			s.gem.Color = s.color
		end
		if s.heart then
			s.heart.Color = s.color:Lerp(Color3.new(1, 1, 1), 0.35)
			s.heart.Transparency = if s.score then 0 else 0.15 + 0.25 * pulse
		end
		if s.light then
			s.light.Color = s.color
			s.light.Brightness = (if s.gold then 3 else 2)
				+ (if s.score then 0 else 0.4 * pulse)
				+ 4 * s.boost * s.boost
		end
		-- the ripple across the floor rings
		if s.ripple then
			local t = now - s.ripple.at
			for i, fr in s.floorRings do
				if i <= s.ripple.reach then
					local local_t = t - (i - 1) * 0.09
					local glow = if local_t > 0 then math.max(0, 1 - local_t / 0.45) else 0
					fr.Transparency = s.floorBase[i] * (1 - glow)
					fr.Color = if glow > 0.05
						then s.color
						else Palette.Showtime.rings[(i - 1) % #Palette.Showtime.rings + 1]
				end
			end
			if t > 0.09 * #s.floorRings + 0.5 then
				for i, fr in s.floorRings do
					fr.Transparency = s.floorBase[i]
					fr.Color = Palette.Showtime.rings[(i - 1) % #Palette.Showtime.rings + 1]
				end
				s.ripple = nil
			end
		end
		-- the energy layers and the 95% flare
		stepEnergy(s, dt, mult, now)
		if s.flare then
			local k = (now - s.flare.at) / CoreFx.FlareTime
			if k >= 1 then
				s.flare.folder:Destroy()
				s.flare = nil
			else
				s.flare.step(k)
			end
		end
	end)
	if not ok then
		CoreFx.lastError = tostring(err)
	end
end

-- (for tests)
function CoreFx.state(): any
	return S
end

return CoreFx
