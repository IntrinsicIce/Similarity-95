--!strict
-- The Core comes alive (build prompt 10.2 and 13), on this screen only:
--   * the three gimbal rings spin at their own speeds and precess slowly;
--   * on each clue they spin up for about 0.6 s, then the score lands: each
--     ring's light segments fill to the score, the gem shifts from cold blue
--     through amber to white-gold, and a ripple crosses the floor rings that
--     reaches further the higher the score;
--   * at 95% or more: a gold burst, a beam up through the oculus, a shockwave
--     across the floor and a flash of light;
--   * idle, the gem's heart pulses slowly.
-- Everything is driven by CoreFx.step(dt), so tests can play it frame by
-- frame (CoreFx.clock is the time it has run).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Palette = require(Shared:WaitForChild("Palette") :: any)
local Config = require(Shared:WaitForChild("Config") :: any)
local Meshes = require(Shared:WaitForChild("Meshes") :: any)

local CoreFx = {}

CoreFx.SpinUp = Config.Feel.SpinUp -- seconds of spin-up before a score lands
CoreFx.FillTime = 0.45 -- seconds for the segments to count up
CoreFx.RingSpeeds = { 0.55, -0.8, 0.38 } -- radians a second, idle
CoreFx.SpinBoost = 9 -- times faster during a spin-up
CoreFx.BeamTime = 1.6
CoreFx.WaveTime = 0.9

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
	burst: { at: number, beam: BasePart?, wave: BasePart? }?,
	gold: boolean,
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
		burst = nil,
		gold = false,
	}
	CoreFx.clock = 0
end

function CoreFx.detach()
	local s = S
	if s and s.burst then
		for _, p in { s.burst.beam, s.burst.wave } do
			if p then
				p:Destroy()
			end
		end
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
		local beam = Instance.new("Part")
		beam.Name = "CoreBeam"
		beam.Anchored = true
		beam.CanCollide = false
		beam.CanQuery = false
		beam.CastShadow = false
		beam.Material = Enum.Material.Neon
		beam.Color = Colors.gold
		beam.Shape = Enum.PartType.Cylinder
		local top = Config.Chamber.DomeHigh + 4 - Config.Chamber.CoreHeight
		beam.Size = Vector3.new(top, 2.4, 2.4)
		beam.CFrame = s.coreCF * CFrame.new(0, top / 2, 0) * CFrame.Angles(0, 0, math.rad(90))
		beam.Transparency = 0.2
		beam.Parent = s.model
		local wave = Meshes.ring(Config.Chamber.DaisRadius, 0.25, true)
		wave.Name = "CoreWave"
		wave.CanQuery = false
		wave.Material = Enum.Material.Neon
		wave.Color = Colors.gold
		wave.CFrame = s.coreCF - Vector3.new(0, Config.Chamber.CoreHeight - 0.15, 0)
		wave.Parent = s.model
		s.burst = { at = CoreFx.clock, beam = beam, wave = wave }
	end
end

local function ease(t: number): number
	t = math.clamp(t, 0, 1)
	return 1 - (1 - t) ^ 3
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
		-- the 95% burst: the beam fades up the oculus, the shockwave spreads
		if s.burst then
			local t = now - s.burst.at
			local beam, wave = s.burst.beam, s.burst.wave
			if beam then
				beam.Transparency = 0.2 + 0.8 * ease(t / CoreFx.BeamTime)
				local w = 2.4 + 2 * ease(t / 0.4)
				beam.Size = Vector3.new(beam.Size.X, w, w)
			end
			if wave then
				local r = Config.Chamber.DaisRadius + (Config.Chamber.FloorRadius - 9) * ease(t / CoreFx.WaveTime)
				local unit = (Meshes.data("Shapes") :: any).TorusFat.size.X -- across, at radius 1
				wave.Size = Vector3.new(unit * r, 0.25, unit * r)
				wave.Transparency = 0.1 + 0.9 * ease(t / CoreFx.WaveTime)
			end
			if t >= math.max(CoreFx.BeamTime, CoreFx.WaveTime) then
				if beam then
					beam:Destroy()
				end
				if wave then
					wave:Destroy()
				end
				s.burst = nil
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
