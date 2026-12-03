-- Auras (build prompt 15; handoff 5.2) on real Lune instances: every design
-- builds on a mannequin from our own uploaded textures; emitters are locked
-- to their holders, unlit and under the rate cap; body energy stays at
-- least 45% see-through; lights stay soft; solid images keep a white tint;
-- a full cycle and a flare run without errors and the flare clears; far
-- auras switch off; the Atrium's stands wear the five versions. Planted
-- faults prove the checks.
--   lune run tests/auras
local process = require("@lune/process")
local task = require("@lune/task")
local roblox = require("@lune/roblox")
local H = require("./harness")
local M = require("./mock_client")

local env = M.environment(H.node("src/shared"), function()
	return { ok = true }
end)
H.setGlobals(env)
local Auras = H.load("src/client/Auras")
local TexIds = H.shared("TexIds")
local clock = 0
Auras.clock = function()
	return clock
end
local V3, CF = roblox.Vector3, roblox.CFrame
local world = M.unwrap(M.world)

local uploaded = {}
for name, id in TexIds do
	uploaded["rbxassetid://" .. id] = name
end

local function mannequin(x: number)
	local m = roblox.Instance.new("Model")
	m.Name = "Mannequin"
	local function p(name, size, pos)
		local part = roblox.Instance.new("Part")
		part.Name = name
		part.Size = size
		part.CFrame = CF.new(x, 0, 0) * CF.new(pos)
		part.Anchored = true
		part.Parent = m
		return part
	end
	local root = p("HumanoidRootPart", V3.new(2, 2, 1), V3.new(0, 3, 0))
	p("UpperTorso", V3.new(2, 1.6, 1), V3.new(0, 3.4, 0))
	p("LowerTorso", V3.new(2, 0.6, 1), V3.new(0, 2.3, 0))
	p("Head", V3.new(1.2, 1.2, 1.2), V3.new(0, 4.8, 0))
	p("LeftUpperArm", V3.new(1, 2, 1), V3.new(-1.5, 3.3, 0))
	p("RightUpperArm", V3.new(1, 2, 1), V3.new(1.5, 3.3, 0))
	p("LeftUpperLeg", V3.new(1, 2, 1), V3.new(-0.5, 1, 0))
	p("RightUpperLeg", V3.new(1, 2, 1), V3.new(0.5, 1, 0))
	m.PrimaryPart = root
	m.Parent = world
	return m
end

-- Every texture an aura's layers use (emitters, images, beams, trails).
local function texturesOf(root: Instance): { [string]: boolean }
	local out = {}
	local function add(url)
		if url and url ~= "" then
			out[url] = true
		end
	end
	for _, d in root:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then
			add(d.Texture)
		elseif d:IsA("ImageLabel") then
			add(d.Image)
		end
	end
	return out
end

-- The rules every built aura keeps; returns a list of problems.
local function problems(rig: any, model: Instance): { string }
	local out = {}
	local function all(root)
		for _, d in root:GetDescendants() do
			if d:IsA("ParticleEmitter") then
				if not d.LockedToPart then
					table.insert(out, d:GetFullName() .. " isn't locked to its holder")
				end
				if d.LightInfluence ~= 0 then
					table.insert(out, d:GetFullName() .. " is lit by the scene")
				end
				if d.Rate > Auras.RateCap then
					table.insert(out, d:GetFullName() .. " is over the rate cap")
				end
				if d.Name == "Envelope" then
					for _, k in d.Transparency.Keypoints do
						if k.Value < Auras.EnvelopeClear - 1e-6 then
							table.insert(out, "body energy under 45% see-through")
						end
					end
				end
			elseif d:IsA("PointLight") and d.Brightness > 1.5 then
				table.insert(out, "a light brighter than 1.5")
			elseif d:IsA("BillboardGui") then
				local img = d:FindFirstChildOfClass("ImageLabel")
				if img and not d.Parent:GetAttribute("Glow") and img.ImageColor3 ~= roblox.Color3.new(1, 1, 1) then
					table.insert(out, d.Parent.Name .. ": a solid image without a white tint")
				end
				if d.LightInfluence ~= 0 then
					table.insert(out, d.Parent.Name .. ": a sprite lit by the scene")
				end
			elseif d:IsA("SurfaceGui") and d.LightInfluence ~= 0 then
				table.insert(out, d.Parent.Name .. ": a turning face lit by the sun")
			end
		end
	end
	all(rig.model)
	all(model) -- (body energy lives on the body parts)
	for url in texturesOf(rig.model) do
		if not uploaded[url] then
			table.insert(out, "a texture that was never uploaded: " .. url)
		end
	end
	return out
end

local Collectibles = H.shared("Collectibles")
local versions = {} -- every aura in the game
for _, item in Collectibles.List do
	if item.category == "Aura" then
		table.insert(versions, item.id)
	end
end
H.truthy(#versions == 20, "expected 20 auras, got " .. #versions)
local rigs = {}

H.test("every built aura builds on a mannequin and keeps the rules", function()
	for i, v in versions do
		local m = mannequin(i * 30)
		local rig = Auras.build(m, v)
		H.truthy(rig, "no rig for " .. v .. ": " .. tostring(Auras.lastError))
		local list = problems(rig, m)
		H.eq(#list, 0, v .. ": " .. table.concat(list, "; "))
		H.truthy(rig.light ~= nil, v .. " has no light")
		H.truthy(#rig.envelope > 0, v .. " has no body energy")
		H.truthy(#rig.parts >= 3, v .. " is too thin")
		-- the dark ground is a filled pool (hairline art vanished in Roblox)
		local dark = rig.model:FindFirstChild("GroundDark")
		local img = dark and dark:FindFirstChildWhichIsA("ImageLabel", true)
		H.truthy(
			img and string.find(uploaded[img.Image] or "", "_pool$") ~= nil,
			v .. "'s dark ground isn't a filled pool"
		)
		rigs[v] = { rig = rig, m = m }
	end
end)

H.test("no two auras share a texture, not even a glow or a spark (no reused assets)", function()
	local main = {}
	for _, v in versions do
		local own = {}
		for url in texturesOf(rigs[v].rig.model) do
			own[uploaded[url]] = true
		end
		for url in texturesOf(rigs[v].m) do
			own[uploaded[url]] = true
		end
		main[v] = own
	end
	for i, a in versions do
		for j, b in versions do
			if i < j then
				for name in main[a] do
					H.truthy(not main[b][name], a .. " and " .. b .. " share " .. name)
				end
			end
		end
	end
end)

H.test("every aura uses only its own sheets (Auras.TexturePrefix)", function()
	for _, v in versions do
		local prefix = Auras.TexturePrefix[v]
		H.truthy(prefix ~= nil, v .. " has no texture prefix")
		for _, root in { rigs[v].rig.model, rigs[v].m } do
			for url in texturesOf(root) do
				local name = uploaded[url] or "?"
				H.truthy(string.sub(name, 1, #prefix) == prefix, v .. " uses " .. name)
			end
		end
	end
end)

H.test("a full cycle and a flare run without errors; the flare clears; layers follow the body", function()
	Auras.lastError = nil
	for _, v in versions do
		local r = rigs[v]
		local before = r.rig.parts[1].CFrame.Position
		-- (watch from close by: a far aura switches off and stops stepping)
		env.workspace.CurrentCamera.CFrame = CF.new(r.m.PrimaryPart.CFrame.Position + V3.new(0, 4, -14))
		-- walk the mannequin 10 studs while the cycle runs
		for step = 1, 12 * 30 do
			clock += 1 / 30
			if step == 60 then
				H.truthy(Auras.flare(r.m), v .. ": no flare")
			end
			for _, p in r.m:GetChildren() do
				if p:IsA("BasePart") then
					p.CFrame = p.CFrame + V3.new(0, 0, 10 / (12 * 30))
				end
			end
			Auras.update(1 / 30)
		end
		H.eq(Auras.lastError, nil, v .. ": " .. tostring(Auras.lastError))
		H.truthy(r.rig.model:FindFirstChild("Flare") == nil, v .. ": the flare didn't clear")
		local after = r.rig.parts[1].CFrame.Position
		H.truthy((after - before).Z > 5, v .. "'s layers didn't follow the body")
	end
	H.truthy(Auras.Flares >= #versions, "flares not counted")
end)

H.test("far auras switch off and come back", function()
	local r = rigs.the_95
	local cam = env.workspace.CurrentCamera
	cam.CFrame = CF.new(r.m.PrimaryPart.CFrame.Position + V3.new(0, 0, Auras.FarHide + 40))
	Auras.update(1 / 30)
	H.truthy(r.rig.hidden, "a far aura stayed on")
	for _, s in r.rig.sprites do
		H.truthy(not s.gui.Enabled, "a far aura's sprite stayed on")
	end
	cam.CFrame = CF.new(r.m.PrimaryPart.CFrame.Position + V3.new(0, 4, -14))
	Auras.update(1 / 30)
	H.truthy(not r.rig.hidden, "the aura didn't come back")
end)

H.test("the Aura attribute builds and switches auras; clearing it removes the aura", function()
	local m = M.wrap(mannequin(200))
	m:SetAttribute("Aura", "the_95")
	Auras.watch(m)
	H.eq(Auras.live[m] and Auras.live[m].key, "the_95")
	m:SetAttribute("Aura", "core_crown")
	task.wait()
	H.eq(Auras.live[m] and Auras.live[m].key, "core_crown")
	local folder = Auras.live[m].model
	m:SetAttribute("Aura", "")
	task.wait()
	H.eq(Auras.live[m], nil)
	H.truthy(folder.Parent == nil, "the aura's parts stayed behind")
end)

H.test("planted faults: an unlocked emitter, a lit face and see-through-less body energy are caught", function()
	local r = rigs.core_crown
	local e = r.rig.model:FindFirstChildWhichIsA("ParticleEmitter", true)
	e.LockedToPart = false
	H.truthy(#problems(r.rig, r.m) > 0, "an unlocked emitter wasn't caught")
	e.LockedToPart = true
	local face = rigs.the_95.rig.model:FindFirstChildWhichIsA("SurfaceGui", true)
	face.LightInfluence = 1
	H.truthy(#problems(rigs.the_95.rig, rigs.the_95.m) > 0, "a lit face wasn't caught")
	face.LightInfluence = 0
	local env1 = r.rig.envelope[1]
	local old = env1.Transparency
	env1.Transparency = roblox.NumberSequence.new(0.1)
	H.truthy(#problems(r.rig, r.m) > 0, "solid body energy wasn't caught")
	env1.Transparency = old
	H.eq(#problems(r.rig, r.m), 0)
end)

H.test("the Atrium gallery: a labelled stand for each built aura", function()
	local LobbyBuilder = H.load("src/server/World/LobbyBuilder")
	local folder = roblox.Instance.new("Folder")
	local stands = LobbyBuilder.auraStands(folder, LobbyBuilder.Gallery)
	H.eq(#stands, #LobbyBuilder.Gallery)
	for i, m in stands do
		H.eq(m:GetAttribute("Aura"), LobbyBuilder.Gallery[i][1])
		H.truthy(Auras.hasDesign(LobbyBuilder.Gallery[i][1]), "a stand wears an aura with no design")
		H.truthy(m:FindFirstChild("HumanoidRootPart"), "a stand without a body")
	end
	local signs = 0
	for _, d in folder:GetDescendants() do
		if d.Name == "StandSign" then
			signs += 1
			H.truthy(string.find(d:GetAttribute("StandSign"), "·") ~= nil, "a sign without its aura and tier")
			H.truthy(not d.CanCollide, "a solid sign")
		end
	end
	H.eq(signs, #LobbyBuilder.Gallery)
end)

if not H.summary() then
	process.exit(1)
end
