-- Previews auras without Studio: builds each design on a mannequin with the
-- real client code (src/client/Auras) at a moment of its cycle (or of its
-- flare), then dumps the solid layers (parts, unlit faces, sprites, beams,
-- lights) for tools/scene/shoot.js. Particles aren't drawn. An estimate, not
-- Roblox.
--   lune run tools/aura_shot build/aurashots [id] [seconds] [flare]
--   cp build/tex/*.png build/aurashots/tex/ && node tools/scene/shoot.js build/aurashots
-- The Core's energy and its 95% flare (src/client/CoreFx) on a real chamber,
-- `seconds` after a 95% score lands (no flare before 0, so try -1 for the
-- steady layers during a spin-up and 0.4 / 1 / 1.6 for the flare's phases):
--   lune run tools/aura_shot build/coreshots core 1
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local H = require("../tests/harness")
local M = require("../tests/mock_client")

local out = process.args[1] or "build/aurashots"
local only = process.args[2] or "the_95,core_crown"
local at = tonumber(process.args[3]) or 4.1
local flare = process.args[4] == "flare"
fs.writeDir(out)
fs.writeDir(out .. "/tex")

local env = M.environment(H.node("src/shared"), function()
	return { ok = true }
end)
H.setGlobals(env)
local Auras = H.load("src/client/Auras")
local clock = 0
Auras.clock = function()
	return clock
end
local V3, CF = roblox.Vector3, roblox.CFrame

local texName = {}
for k, v in H.shared("TexIds") do
	texName["rbxassetid://" .. v] = k
end
local function safe(inst, key)
	local ok, v = pcall(function()
		return inst[key]
	end)
	return if ok then v else nil
end

-- A blocky mannequin (R15 names) standing on a plinth at `x`.
local function mannequin(x: number)
	local m = roblox.Instance.new("Model")
	m.Name = "Mannequin"
	local function p(name, size, pos, col)
		local part = roblox.Instance.new("Part")
		part.Name = name
		part.Size = size
		part.CFrame = CF.new(x, 0, 0) * CF.new(pos)
		part.Color = col or roblox.Color3.fromRGB(225, 225, 232)
		part.Anchored = true
		part.Parent = m
		return part
	end
	local root = p("HumanoidRootPart", V3.new(2, 2, 1), V3.new(0, 3.1, 0))
	root.Transparency = 1
	p("LowerTorso", V3.new(2, 0.6, 1), V3.new(0, 2.4, 0))
	p("UpperTorso", V3.new(2, 1.6, 1), V3.new(0, 3.5, 0))
	p("Head", V3.new(1.2, 1.2, 1.2), V3.new(0, 4.9, 0))
	p("LeftUpperArm", V3.new(1, 2, 1), V3.new(-1.5, 3.4, 0))
	p("RightUpperArm", V3.new(1, 2, 1), V3.new(1.5, 3.4, 0))
	p("LeftUpperLeg", V3.new(1, 2, 1), V3.new(-0.5, 1.1, 0))
	p("RightUpperLeg", V3.new(1, 2, 1), V3.new(0.5, 1.1, 0))
	p("Plinth", V3.new(6, 0.4, 6), V3.new(0, -0.2, 0), roblox.Color3.fromRGB(123, 77, 255))
	local hum = roblox.Instance.new("Humanoid")
	hum.HipHeight = 2.1
	hum.Parent = m
	m.PrimaryPart = root
	m.Parent = M.unwrap(M.world)
	return m
end

local parts, sprites, beams, lights = {}, {}, {}, {}
local function dumpPart(p)
	local tr = safe(p, "Transparency") or 0
	local decals = {}
	for _, g in p:GetChildren() do
		if g:IsA("SurfaceGui") then
			-- an unlit image face: drawn as a decal (only its first image)
			local img = g:FindFirstChildOfClass("ImageLabel")
			local full = img and img.Size.X.Scale >= 0.99 and img.Size.Y.Scale >= 0.99
			if full and texName[img.Image] and (safe(img, "ImageTransparency") or 0) < 0.98 then
				local c = img.ImageColor3
				table.insert(decals, { texture = texName[img.Image], face = g.Face.Name, color = { c.R, c.G, c.B } })
			end
		elseif g:IsA("PointLight") and g.Enabled then
			local c = g.Color
			local pos = p.CFrame.Position
			table.insert(
				lights,
				{ pos = { pos.X, pos.Y, pos.Z }, color = { c.R, c.G, c.B }, range = g.Range, brightness = g.Brightness }
			)
		elseif g:IsA("BillboardGui") and g.Enabled then
			local img = g:FindFirstChildOfClass("ImageLabel")
			if img and texName[img.Image] then
				local c = img.ImageColor3
				local pos = p.CFrame.Position
				table.insert(sprites, {
					texture = texName[img.Image],
					pos = { pos.X, pos.Y, pos.Z },
					size = math.max(g.Size.X.Scale, g.Size.Y.Scale),
					color = { c.R, c.G, c.B },
					transparency = img.ImageTransparency,
					brightness = 1.4,
					rotation = 0,
				})
			end
		end
	end
	if tr < 1 or #decals > 0 then
		local col = safe(p, "Color") or roblox.Color3.new(1, 1, 1)
		table.insert(parts, {
			size = { p.Size.X, p.Size.Y, p.Size.Z },
			cf = { p.CFrame:GetComponents() },
			color = { col.R, col.G, col.B },
			material = "SmoothPlastic",
			shape = "Block",
			transparency = tr,
			reflectance = 0,
			decals = decals,
		})
	end
	for _, b in p:GetDescendants() do
		if b:IsA("Beam") and b.Enabled and texName[b.Texture] then
			local a0 = b.Attachment0.Parent.CFrame.Position
			local a1 = b.Attachment1.Parent.CFrame.Position
			local c = b.Color.Keypoints[1].Value
			local cEnd = b.Color.Keypoints[#b.Color.Keypoints].Value
			table.insert(beams, {
				texture = texName[b.Texture],
				p0 = { a0.X, a0.Y, a0.Z },
				p1 = { a1.X, a1.Y, a1.Z },
				w0 = b.Width0,
				w1 = b.Width1,
				c0 = { c.R, c.G, c.B },
				c1 = { cEnd.R, cEnd.G, cEnd.B },
				t0 = b.Transparency.Keypoints[1].Value,
				t1 = b.Transparency.Keypoints[#b.Transparency.Keypoints].Value,
				brightness = b.Brightness,
				glow = b.LightEmission > 0.5,
			})
		end
	end
end

local function writeScene(name, title, eye, look)
	fs.writeFile(
		out .. "/" .. name .. ".json",
		serde.encode("json", {
			name = name,
			title = title,
			parts = parts,
			lights = lights,
			sprites = sprites,
			beams = beams,
			camera = { eye = { eye.X, eye.Y, eye.Z }, look = { look.X, look.Y, look.Z }, fov = 50 },
			light = {
				clock = 15,
				brightness = 1.6,
				ambient = { 0.6, 0.55, 0.6 },
				haze = { 0.75, 0.8, 0.95 },
				density = 0,
			},
		})
	)
	print("wrote " .. name)
end

-- The lobby pads (src/client/PadFx) in their states: 1 open, 2 waiting,
-- 3 counting down, 4 in a game, 5 launching (`seconds` into its flare), 6 open.
--   lune run tools/aura_shot build/padshots pads 0.9
if only == "pads" then
	local LobbyBuilder = H.load("src/server/World/LobbyBuilder")
	local PadFx = H.load("src/client/PadFx")
	local SculptureFx = H.load("src/client/SculptureFx")
	local lobby = LobbyBuilder.build(M.unwrap(M.world))
	PadFx.attach(lobby.model)
	SculptureFx.attach(lobby.model)
	for _ = 1, 40 do
		SculptureFx.step(1 / 30)
	end
	PadFx.update({
		{ index = 2, count = 1 },
		{ index = 3, count = 3, countdown = 6 },
		{ index = 4, count = 4, live = true },
		{ index = 5, count = 2, countdown = 1 },
	})
	for _ = 1, 30 do
		PadFx.step(1 / 30)
	end
	PadFx.update({ { index = 5, count = 2, live = true } })
	local t = 0
	while t < at do
		PadFx.step(1 / 30)
		t += 1 / 30
	end
	assert(PadFx.lastError == nil, tostring(PadFx.lastError))
	for _, d in lobby.model:GetDescendants() do
		if d:IsA("BasePart") and (string.match(d.Name, "^Pad%d") or d.Name == "PadRim") then
			dumpPart(d)
		end
	end
	for _, folder in { "PadEnergy", "SculptureEnergy" } do
		for _, d in lobby.model:FindFirstChild(folder):GetDescendants() do
			if d:IsA("BasePart") then
				dumpPart(d)
			end
		end
	end
	-- the fountain's water and the plinth as plain slabs, the gem as a block
	for _, spec in { { 26.6, 1.12, 0.1, { 120, 200, 240 } }, { 16.8, 2.8, 3.8, { 245, 240, 250 } } } do
		local p = roblox.Instance.new("Part")
		p.Size = V3.new(spec[1], spec[3], spec[1])
		p.CFrame = CF.new(0, spec[2], 0)
		p.Color = roblox.Color3.fromRGB(spec[4][1], spec[4][2], spec[4][3])
		dumpPart(p)
	end
	local gem = lobby.model:FindFirstChild("Gem", true)
	if gem then
		dumpPart(gem)
	end
	local ground = roblox.Instance.new("Part")
	ground.Size = V3.new(200, 0.2, 200)
	ground.CFrame = CF.new(0, -0.1, 0)
	ground.Color = roblox.Color3.fromRGB(235, 225, 245)
	dumpPart(ground)
	for i, pad in lobby.pads do
		local at2 = pad.cframe.Position
		local out2 = V3.new(at2.X, 0, at2.Z).Unit
		writeScene("pad" .. i, "pad " .. i, at2 - out2 * 16 + V3.new(0, 8, 0), at2 + V3.new(0, 2, 0))
	end
	local mid = (lobby.pads[3].cframe.Position + lobby.pads[4].cframe.Position) / 2
	writeScene("pads_all", "the pads from the fountain", V3.new(0, 10, 0) + mid * 0.1, mid + V3.new(0, 2, 0))
	writeScene("sculpture", "the sculpture from the spawn side", V3.new(0, 9, -42), V3.new(0, 10, 0))
	return
end

if only == "core" then
	local ChamberBuilder = H.load("src/server/World/ChamberBuilder")
	local CoreFx = H.load("src/client/CoreFx")
	local C = H.shared("Config").Chamber
	local chamber = ChamberBuilder.build(M.unwrap(M.world), CF.new(0, 0, 0), 6, "Chamber")
	CoreFx.attach(chamber.model)
	for _ = 1, 30 do
		CoreFx.step(1 / 30)
	end
	CoreFx.clue(96.4)
	local t = -CoreFx.SpinUp
	while t < at do
		CoreFx.step(1 / 30)
		t += 1 / 30
	end
	assert(CoreFx.lastError == nil, tostring(CoreFx.lastError))
	-- the floor and the dais as plain slabs, then every energy layer
	local floor = roblox.Instance.new("Part")
	floor.Size = V3.new(C.FloorRadius * 2, 0.2, C.FloorRadius * 2)
	floor.CFrame = CF.new(0, -0.1, 0)
	floor.Color = roblox.Color3.fromRGB(38, 24, 70)
	dumpPart(floor)
	local dais = roblox.Instance.new("Part")
	dais.Size = V3.new(C.DaisRadius * 2, C.DaisHeight, C.DaisRadius * 2)
	dais.CFrame = CF.new(0, C.DaisHeight / 2, 0)
	dais.Color = roblox.Color3.fromRGB(70, 50, 120)
	dumpPart(dais)
	local gem = chamber.gem
	if gem then
		dumpPart(gem)
	end
	for _, d in chamber.model:FindFirstChild("CoreEnergy"):GetDescendants() do
		if d:IsA("BasePart") then
			dumpPart(d)
		end
	end
	local tag = "core_" .. string.gsub(tostring(at), "%.", "_")
	local mid = V3.new(0, C.CoreHeight * 0.6, 0)
	writeScene(tag, "the Core at " .. tostring(at) .. " s", V3.new(26, 12, -30), mid)
	writeScene(tag .. "_lectern", "from a lectern", V3.new(0, 6, -C.FloorRadius + 8), V3.new(0, C.CoreHeight, 0))
	return
end

-- `only` is an aura id or a comma list ("the_95,core_crown"); an aura with
-- versions (Auras.Variants) shows each version side by side.
local list = {}
for id in string.gmatch(only, "[^,]+") do
	local versions = Auras.Variants[id]
	if versions then
		for _, v in versions do
			table.insert(list, { id = id, v = v, name = Auras.VariantNames[id .. "/" .. v] or (id .. " " .. v) })
		end
	else
		table.insert(list, { id = id, v = nil, name = id })
	end
end
local rigs = {}
for i, e in list do
	local m = mannequin((i - (#list + 1) / 2) * 16)
	local rig = Auras.build(m, e.id, e.v)
	assert(rig, "no design for " .. e.id .. ": " .. tostring(Auras.lastError))
	table.insert(rigs, { m = m, rig = rig, e = e })
end
-- step to the moment (and play the flare a little before it, if asked)
local dt = 1 / 30
local flareAt = at - 0.7
local flared = false
while clock < at do
	clock += dt
	if flare and not flared and clock >= flareAt then
		flared = true
		for _, r in rigs do
			Auras.flare(r.m)
		end
	end
	Auras.update(dt)
end
assert(Auras.lastError == nil, tostring(Auras.lastError))

for _, d in M.unwrap(M.world):GetDescendants() do
	if d:IsA("BasePart") then
		dumpPart(d)
	end
end
local tag = if flare then "_flare" else ""
local mid = V3.new(0, 4, 0)
writeScene("row" .. tag, "All", V3.new(0, 9, -12 - 10 * #list), mid)
for i, r in rigs do
	local x = (i - (#list + 1) / 2) * 16
	local key = r.e.id .. (if r.e.v then "_" .. r.e.v else "")
	writeScene(key .. tag, r.e.name, V3.new(x + 4, 5.5, -13), V3.new(x, 3.6, 0))
	writeScene(key .. "_back" .. tag, "from behind", V3.new(x - 4, 5.5, 13), V3.new(x, 3.6, 0))
	writeScene(key .. "_far" .. tag, "as a player sees it (22 studs)", V3.new(x + 8, 6, -20), V3.new(x, 3, 0))
end
