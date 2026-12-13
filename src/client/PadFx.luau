-- The lobby pads' energy, to the graphics standard (CLAUDE.md), built with
-- Auras' toolkit from sheets of their own (lpd_, PadFx.Prefix), tinted in each
-- pad's colour:
--   * always: a dark pool under the pad's bright chevron ring, turning
--     opposite ways, and a soft light;
--   * someone on it: motes rise off the pad and the ring turns faster;
--   * the countdown: a column of rising chevrons climbs off the pad, a pulse
--     waves out every second and everything speeds up as it nears zero;
--   * the game starts: a staged launch flare (about 2.4 s): rings close in,
--     light is dragged down onto the pad, a flash and a burst, then the
--     column shoots up and fades;
--   * a game in progress: a slow, dim ring (the pad is busy).
-- Client only. Fed by the lobby push (PadFx.update) and stepped in the lobby.
local Auras = require(script.Parent:WaitForChild("Auras") :: any)

local PadFx = {}

PadFx.Prefix = "lpd_"
PadFx.PoolSize, PadFx.RingSize = 12, 10.4 -- the pad is 12 across, its lit top 10.4
PadFx.ColumnHeight = 22
PadFx.FlareTime = 2.4
PadFx.MoteRate = 26 -- a second, with someone on the pad
PadFx.lastError = nil :: string?

type Pad = {
	index: number,
	cf: CFrame,
	colour: Color3,
	rig: any,
	pool: BasePart,
	ring: BasePart,
	ringImages: { ImageLabel },
	motes: ParticleEmitter?,
	foot: BasePart,
	top: BasePart,
	column: Beam?,
	pulse: BasePart,
	pulseImages: { ImageLabel },
	light: PointLight,
	spin: number,
	state: string, -- "open", "waiting", "countdown", "live"
	countdown: number?,
	pulseAt: number,
	flare: { at: number, folder: Instance, step: (number) -> () }?,
}

local pads: { [number]: Pad } = {}
local holder: Instance? = nil
local clock = 0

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

local function span(k: number, a: number, b: number): number
	return math.clamp((k - a) / (b - a), 0, 1)
end

local function build(parent: Instance, index: number, cf: CFrame, colour: Color3): Pad?
	local T = Auras.Toolkit
	if not T then
		return nil
	end
	local rig = newRig(parent, "PadEnergy" .. index)
	local pool, poolImgs =
		T.plate(rig, "PadPool", Vector3.new(PadFx.PoolSize, 0.04, PadFx.PoolSize), "lpd_pool", { T.TOP }, 1)
	for _, img in poolImgs do
		img.ImageColor3 = colour:Lerp(Color3.new(0, 0, 0), 0.72)
		img.ImageTransparency = 0.15
	end
	local ring, ringImgs =
		T.plate(rig, "PadRing", Vector3.new(PadFx.RingSize, 0.04, PadFx.RingSize), "lpd_ring", { T.TOP }, 1.9)
	for _, img in ringImgs do
		img.ImageColor3 = colour:Lerp(Color3.new(1, 1, 1), 0.2)
	end
	local foot = T.holder(rig, "PadFoot", Vector3.new(8, 0.2, 8))
	foot.CFrame = cf * CFrame.new(0, 0.5, 0)
	local motes = T.emitter(rig, foot, "Motes", {
		texture = "lpd_mote",
		color = T.hot(colour),
		size = T.seq({ { 0, 0 }, { 0.2, 0.7 }, { 1, 0 } }),
		rate = 0,
		life = { 1.4, 2.2 },
		speed = { 3, 6 },
		spread = 8,
		emission = 0.75,
		brightness = 2,
		shape = T.DISC,
		orient = T.PARALLEL,
		squash = 1.2,
	})
	local top = T.holder(rig, "PadTop")
	top.CFrame = cf * CFrame.new(0, PadFx.ColumnHeight, 0)
	local column = T.beam(rig, "PadColumn", foot, top, "lpd_column", {
		width = 7,
		width1 = 3,
		length = 6,
		speed = 3,
		transparency = 1,
		emission = 0.6,
		brightness = 1.3,
		color = colour,
	})
	local pulse, pulseImgs = T.disc(rig, "PadPulse", 1, "lpd_pulse", colour, 1)
	local light = Instance.new("PointLight")
	light.Color = colour
	light.Range = 14
	light.Brightness = 0.6
	light.Shadows = false
	light.Parent = foot
	return {
		index = index,
		cf = cf,
		colour = colour,
		rig = rig,
		pool = pool,
		ring = ring,
		ringImages = ringImgs,
		motes = motes,
		foot = foot,
		top = top,
		column = column,
		pulse = pulse,
		pulseImages = pulseImgs,
		light = light,
		spin = 0,
		state = "open",
		countdown = nil,
		pulseAt = -10,
		flare = nil,
	}
end

-- Builds every pad's layers from the Atrium's pads (parts named PadTop<i>,
-- whose colour is the pad's).
function PadFx.attach(atrium: Instance)
	PadFx.detach()
	local folder = Instance.new("Folder")
	folder.Name = "PadEnergy"
	folder.Parent = atrium
	holder = folder
	for _, d in atrium:GetDescendants() do
		local i = if d:IsA("BasePart") then tonumber(string.match(d.Name, "^PadTop(%d+)$")) else nil
		if i then
			-- (a Roblox cylinder lies along x: undo its turn onto the side, then
			-- stand just above its top face)
			local top = d :: BasePart
			local flat = top.CFrame * CFrame.Angles(0, 0, -math.rad(90))
			local ok, pad = pcall(build, folder, i, flat * CFrame.new(0, top.Size.X / 2 + 0.01, 0), top.Color)
			if ok and pad then
				pads[i] = pad
			elseif not ok then
				PadFx.lastError = "build: " .. tostring(pad)
			end
		end
	end
end

function PadFx.detach()
	for _, pad in pads do
		if pad.flare then
			pad.flare.folder:Destroy()
		end
	end
	pads = {}
	if holder then
		holder:Destroy()
		holder = nil
	end
end

function PadFx.pad(i: number): Pad?
	return pads[i]
end

-- The launch flare (see the top).
local function startFlare(pad: Pad)
	local T = Auras.Toolkit
	if not T then
		return
	end
	if pad.flare then
		pad.flare.folder:Destroy()
	end
	local rig = pad.rig
	local folder = Instance.new("Folder")
	folder.Name = "PadFlare"
	folder.Parent = rig.model
	local close, closeImgs = T.disc(rig, "Close", 20, "lpd_pulse", pad.colour, 0)
	close.Parent = folder
	local flash, flashImg = T.sprite(rig, "Flash", "lpd_flash", Vector2.new(4, 4))
	flash.Parent = folder
	flash.CFrame = pad.cf * CFrame.new(0, 2, 0)
	local pull = T.pullIn(rig, flash, "lpd_mote", Color3.new(1, 1, 1), pad.colour, 0)
	local burst = false
	local function step(k: number)
		-- 1. (0 - 0.35) the ring closes on the pad, light is dragged in
		local c = span(k, 0, 0.35)
		local size = 20 - 15 * c ^ 1.5
		close.Size = Vector3.new(size, 0.02, size)
		close.CFrame = pad.cf * CFrame.new(0, 0.3 + 2 * c, 0) * CFrame.Angles(0, k * 6, 0)
		for _, img in closeImgs do
			img.ImageTransparency = if k < 0.35 then 0.05 else 1
		end
		if pull then
			pull.Rate = if k < 0.35 then 140 else 0
		end
		-- 2. (0.35) the flash and a burst of motes
		if k >= 0.35 and not burst then
			burst = true
			T.blast(rig, folder, pad.cf * CFrame.new(0, 2, 0), "lpd_mote", pad.colour, 40, 18)
		end
		local f = span(k, 0.35, 0.6)
		local g = flash:FindFirstChild("Sprite") :: BillboardGui?
		if g then
			local fs = 4 + 16 * f ^ 0.5
			g.Size = UDim2.new(fs, 0, fs, 0)
		end
		if flashImg then
			flashImg.ImageTransparency = if k < 0.35 then 1 else 0.05 + 0.95 * f
		end
		-- 3. (0.35 - 1) the column shoots up, then fades
		if pad.column then
			local up = span(k, 0.35, 0.5)
			pad.top.CFrame = pad.cf * CFrame.new(0, 2 + (PadFx.ColumnHeight * 1.6 - 2) * up, 0)
			pad.column.Width0 = 7 + 3 * up
			pad.column.Transparency = NumberSequence.new(if k < 0.35 then 1 else 0.15 + 0.85 * span(k, 0.6, 1))
		end
	end
	pad.flare = { at = clock, folder = folder, step = step }
	step(0)
end

-- The lobby push: { [index] = { count, countdown, live } }.
function PadFx.update(tables: { [number]: any })
	for _, t in tables do
		local pad = pads[t.index]
		if pad then
			local state = if t.live
				then "live"
				elseif t.countdown then "countdown"
				elseif (t.count or 0) > 0 then "waiting"
				else "open"
			if state == "live" and pad.state == "countdown" then
				startFlare(pad)
			end
			pad.state = state
			pad.countdown = t.countdown
		end
	end
end

local Speeds = { open = 0.35, waiting = 0.8, countdown = 1.4, live = 0.15 }

function PadFx.step(dt: number)
	clock += dt
	local ok, err = pcall(function()
		for _, pad in pads do
			local mult = Speeds[pad.state] or 0.35
			if pad.state == "countdown" and pad.countdown then
				mult += math.max(0, 15 - pad.countdown) * 0.12
			end
			pad.spin += dt * mult
			pad.pool.CFrame = pad.cf * CFrame.new(0, 0.06, 0) * CFrame.Angles(0, pad.spin * 0.4, 0)
			pad.ring.CFrame = pad.cf * CFrame.new(0, 0.12, 0) * CFrame.Angles(0, -pad.spin, 0)
			local dim = pad.state == "live"
			for _, img in pad.ringImages do
				img.ImageTransparency = if dim then 0.6 else 0.05 + 0.12 * math.sin(clock * 2.4 + pad.index)
			end
			pad.light.Brightness = if dim then 0.3 elseif pad.state == "open" then 0.6 else 1
			if pad.motes then
				pad.motes.Rate = if pad.state == "waiting" or pad.state == "countdown"
					then PadFx.MoteRate * (if pad.state == "countdown" then 1.8 else 1)
					else 0
			end
			-- the column during the countdown (the flare drives it after)
			if pad.column and not pad.flare then
				pad.top.CFrame = pad.cf * CFrame.new(0, PadFx.ColumnHeight, 0)
				pad.column.Width0 = 7
				pad.column.Transparency =
					NumberSequence.new(if pad.state == "countdown" then 0.35 + 0.15 * math.sin(clock * 6) else 1)
			end
			-- a pulse every second of the countdown
			if pad.state == "countdown" and clock - pad.pulseAt >= 1 then
				pad.pulseAt = clock
			end
			local k = (clock - pad.pulseAt) / 0.8
			local s = 4 + 14 * math.clamp(k, 0, 1) ^ 0.6
			pad.pulse.Size = Vector3.new(s, 0.02, s)
			pad.pulse.CFrame = pad.cf * CFrame.new(0, 0.2, 0)
			for _, img in pad.pulseImages do
				img.ImageTransparency = if k > 1 then 1 else 0.1 + 0.9 * k
			end
			if pad.flare then
				local fk = (clock - pad.flare.at) / PadFx.FlareTime
				if fk >= 1 then
					pad.flare.folder:Destroy()
					pad.flare = nil
				else
					pad.flare.step(fk)
				end
			end
		end
	end)
	if not ok then
		PadFx.lastError = tostring(err)
	end
end

return PadFx
