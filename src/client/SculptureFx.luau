-- The Atrium's Core sculpture (the landmark on the fountain), to the graphics
-- standard (CLAUDE.md), built with Auras' toolkit from sheets of its own
-- (lsc_, SculptureFx.Prefix):
--   * on the fountain's water: a dark pool under a bold wave-crest ring,
--     turning opposite ways, and a ripple rolling out every few seconds;
--   * round the gem: a shimmer shell and glow skin, light pulled in;
--   * a shaft of light falling onto the gem from the sky (about 30 studs);
--   * four wisps of light spiralling up the column into the gem, with trails;
--   * a warm light.
-- Client only; attached with the lobby and stepped while you're in it.
local Auras = require(script.Parent:WaitForChild("Auras") :: any)

local SculptureFx = {}

SculptureFx.Prefix = "lsc_"
SculptureFx.WaterY = 1.17 -- the fountain's water surface (MeshData/Fountain)
SculptureFx.WaterSize = 26 -- across, inside the basin's rim
SculptureFx.ShaftHeight = 30
SculptureFx.RipplePeriod = 4
SculptureFx.lastError = nil :: string?

local GOLD = Color3.fromRGB(255, 205, 90)
local TEAL = Color3.fromRGB(80, 225, 235)

local S: any = nil
local clock = 0

local function newRig(parent: Instance)
	local model = Instance.new("Folder")
	model.Name = "SculptureEnergy"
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

-- Builds the layers round the sculpture in `atrium` (its CoreSculpture folder;
-- the gem is the sculpture's Gem part).
function SculptureFx.attach(atrium: Instance)
	SculptureFx.detach()
	local T = Auras.Toolkit
	local sculpture = atrium:FindFirstChild("CoreSculpture")
	local gem = sculpture and sculpture:FindFirstChild("Gem", true)
	if not T or not gem or not gem:IsA("BasePart") then
		return
	end
	local ok, err = pcall(function()
		local rig = newRig(atrium)
		local centre = gem.CFrame.Position
		local base = CFrame.new(centre.X, 0, centre.Z)
		local water = base * CFrame.new(0, SculptureFx.WaterY, 0)
		local size = SculptureFx.WaterSize
		local pool, poolImgs = T.plate(rig, "WaterPool", Vector3.new(size, 0.04, size), "lsc_pool", { T.TOP }, 1)
		for _, img in poolImgs do
			img.ImageColor3 = Color3.fromRGB(16, 40, 90)
			img.ImageTransparency = 0.25
		end
		local ring, ringImgs =
			T.plate(rig, "WaterRing", Vector3.new(size - 1, 0.04, size - 1), "lsc_ring", { T.TOP }, 1.9)
		for _, img in ringImgs do
			img.ImageColor3 = TEAL
		end
		local ripple, rippleImgs = T.disc(rig, "Ripple", 17, "lsc_ripple", TEAL, 1, 1.95)
		local shell = T.shell(rig, "lsc_star", "lsc_glow", GOLD, 9)
		shell.CFrame = gem.CFrame
		local pull = T.pullIn(rig, shell, "lsc_star", Color3.new(1, 1, 1), GOLD, 22)
		local sky = T.holder(rig, "ShaftTop")
		sky.CFrame = CFrame.new(centre + Vector3.new(0, SculptureFx.ShaftHeight, 0))
		local foot = T.holder(rig, "ShaftFoot")
		foot.CFrame = CFrame.new(centre + Vector3.new(0, 1.5, 0))
		local shaft = T.beam(rig, "SkyShaft", sky, foot, "lsc_shaft", {
			width = 9,
			width1 = 4,
			length = 10,
			speed = 4,
			transparency = 0.7, -- (softer: at 0.45 it read as a blotchy strip against the hall's dome)
			emission = 0.55,
			brightness = 0.8,
			color = Color3.fromRGB(255, 236, 190),
		})
		local wisps = {}
		for i = 1, 4 do
			local p, img = T.sprite(rig, "Wisp" .. i, "lsc_wisp", Vector2.new(3.6, 3.6))
			p:SetAttribute("Glow", true)
			if img then
				img.ImageColor3 = if i % 2 == 0 then TEAL else GOLD
			end
			local tr = T.trail(rig, p, "lsc_trail", if i % 2 == 0 then TEAL else GOLD, 1.6)
			table.insert(wisps, { part = p, trail = tr, phase = (i - 1) / 4 })
		end
		-- Four sparkling fountain water arcs spraying inward from the cardinal spouts
		for i = 0, 3 do
			local a = math.rad(i * 90 + 45)
			local jet = T.holder(rig, "FountainJet" .. i)
			jet.CFrame = CFrame.lookAt(
				base.Position + Vector3.new(math.cos(a) * 12.6, SculptureFx.WaterY + 2.2, -math.sin(a) * 12.6),
				base.Position + Vector3.new(0, SculptureFx.WaterY + 5.8, 0)
			)
			T.emitter(rig, jet, "WaterSpray", {
				texture = "lsc_star",
				color = ColorSequence.new(Color3.new(1, 1, 1), TEAL),
				size = T.seq({ { 0, 0.35 }, { 0.5, 0.55 }, { 1, 0.15 } }),
				transparency = T.seq({ { 0, 0.25 }, { 0.75, 0.4 }, { 1, 1 } }),
				rate = 18,
				life = { 1.15, 1.4 },
				speed = { 10.5, 12.2 },
				spread = 7,
				accel = Vector3.new(0, -14, 0),
				direction = Enum.NormalId.Front,
				emission = 0.65,
				brightness = 1.6,
			})
		end
		local light = Instance.new("PointLight")
		light.Color = GOLD
		light.Range = 16
		light.Brightness = 1
		light.Shadows = false
		light.Parent = shell
		S = {
			rig = rig,
			water = water,
			gem = gem,
			centre = centre,
			pool = pool,
			ring = ring,
			ringImages = ringImgs,
			ripple = ripple,
			rippleImages = rippleImgs,
			shell = shell,
			pull = pull,
			shaft = shaft,
			wisps = wisps,
			light = light,
		}
	end)
	if not ok then
		SculptureFx.lastError = "attach: " .. tostring(err)
	end
end

function SculptureFx.detach()
	if S and S.rig.model.Parent then
		S.rig.model:Destroy()
	end
	S = nil
end

function SculptureFx.state(): any
	return S
end

function SculptureFx.step(dt: number)
	local s = S
	if not s then
		return
	end
	clock += dt
	local ok, err = pcall(function()
		s.pool.CFrame = s.water * CFrame.new(0, 0.06, 0) * CFrame.Angles(0, clock * 0.12, 0)
		s.ring.CFrame = s.water * CFrame.new(0, 0.12, 0) * CFrame.Angles(0, -clock * 0.25, 0)
		for _, img in s.ringImages do
			img.ImageTransparency = 0.08 + 0.1 * math.sin(clock * 1.7)
		end
		-- a ripple rolls out from the plinth to the rim
		local k = (clock % SculptureFx.RipplePeriod) / (SculptureFx.RipplePeriod * 0.7)
		local r = 17 + (SculptureFx.WaterSize - 17) * math.clamp(k, 0, 1) ^ 0.7
		s.ripple.Size = Vector3.new(r, 0.02, r)
		s.ripple.CFrame = s.water * CFrame.new(0, 0.18, 0)
		for _, img in s.rippleImages do
			img.ImageTransparency = if k > 1 then 1 else 0.1 + 0.9 * k
		end
		s.shell.CFrame = s.gem.CFrame
		-- wisps climb a helix from the water into the gem, then start again
		local top = s.centre.Y - SculptureFx.WaterY
		for i, w in s.wisps do
			local t = (clock / 5 + w.phase) % 1
			if t < 0.03 and w.trail then
				w.trail.Enabled = false -- no streak when it jumps back down
			elseif w.trail then
				w.trail.Enabled = true
			end
			local a = t * math.pi * 4 + i * math.pi / 2
			local rad = 9.6 * (1 - t) + 1.4 -- clear of the plinth (8.4 across to 4.7 up)
			w.part.CFrame = s.water * CFrame.new(math.cos(a) * rad, 0.5 + top * t, math.sin(a) * rad)
		end
	end)
	if not ok then
		SculptureFx.lastError = tostring(err)
	end
end

return SculptureFx
