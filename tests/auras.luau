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

local versions = Auras.Variants.the_95
local rigs = {}

H.test("every version of The 95 builds on a mannequin and keeps the rules", function()
	for i, v in versions do
		local m = mannequin(i * 14)
		local rig = Auras.build(m, "the_95", v)
		H.truthy(rig, "no rig for the_95/" .. v .. ": " .. tostring(Auras.lastError))
		local list = problems(rig, m)
		H.eq(#list, 0, "the_95/" .. v .. ": " .. table.concat(list, "; "))
		H.truthy(rig.light ~= nil, "the_95/" .. v .. " has no light")
		H.truthy(#rig.envelope > 0, "the_95/" .. v .. " has no body energy")
		H.truthy(#rig.parts >= 3, "the_95/" .. v .. " is too thin")
		rigs[v] = { rig = rig, m = m }
	end
end)

H.test("no two versions share a texture, not even a glow or a spark (no reused assets)", function()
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

H.test("every version uses only its own sheets (t95a_ for A, t95b_ for B ...)", function()
	for _, v in versions do
		local prefix = "t95" .. string.lower(v) .. "_"
		for _, root in { rigs[v].rig.model, rigs[v].m } do
			for url in texturesOf(root) do
				local name = uploaded[url] or "?"
				H.truthy(string.sub(name, 1, #prefix) == prefix, "the_95/" .. v .. " uses " .. name)
			end
		end
	end
end)

H.test("a full cycle and a flare run without errors; the flare clears; layers follow the body", function()
	Auras.lastError = nil
	for _, v in versions do
		local r = rigs[v]
		local before = r.rig.parts[1].CFrame.Position
		-- walk the mannequin 10 studs while the cycle runs
		for step = 1, 12 * 30 do
			clock += 1 / 30
			if step == 60 then
				H.truthy(Auras.flare(r.m), "the_95/" .. v .. ": no flare")
			end
			for _, p in r.m:GetChildren() do
				if p:IsA("BasePart") then
					p.CFrame = p.CFrame + V3.new(0, 0, 10 / (12 * 30))
				end
			end
			Auras.update(1 / 30)
		end
		H.eq(Auras.lastError, nil, "the_95/" .. v .. ": " .. tostring(Auras.lastError))
		H.truthy(r.rig.model:FindFirstChild("Flare") == nil, "the_95/" .. v .. ": the flare didn't clear")
		local after = r.rig.parts[1].CFrame.Position
		H.truthy((after - before).Z > 5, "the_95/" .. v .. "'s layers didn't follow the body")
	end
	H.truthy(Auras.Flares >= #versions, "flares not counted")
end)

H.test("far auras switch off and come back", function()
	local r = rigs.A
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

H.test("the AuraVariant attribute picks a version; clearing Aura removes it", function()
	local m = M.wrap(mannequin(200))
	m:SetAttribute("Aura", "the_95")
	m:SetAttribute("AuraVariant", "C")
	Auras.watch(m)
	H.eq(Auras.live[m] and Auras.live[m].key, "the_95/C")
	m:SetAttribute("AuraVariant", "D")
	task.wait()
	H.eq(Auras.live[m] and Auras.live[m].key, "the_95/D")
	local folder = Auras.live[m].model
	m:SetAttribute("Aura", "")
	task.wait()
	H.eq(Auras.live[m], nil)
	H.truthy(folder.Parent == nil, "the aura's parts stayed behind")
end)

H.test("planted faults: an unlocked emitter, a lit face and see-through-less body energy are caught", function()
	local r = rigs.B
	local e = r.rig.model:FindFirstChildWhichIsA("ParticleEmitter", true)
	e.LockedToPart = false
	H.truthy(#problems(r.rig, r.m) > 0, "an unlocked emitter wasn't caught")
	e.LockedToPart = true
	local face = rigs.A.rig.model:FindFirstChildWhichIsA("SurfaceGui", true)
	face.LightInfluence = 1
	H.truthy(#problems(rigs.A.rig, rigs.A.m) > 0, "a lit face wasn't caught")
	face.LightInfluence = 0
	local env1 = r.rig.envelope[1]
	local old = env1.Transparency
	env1.Transparency = roblox.NumberSequence.new(0.1)
	H.truthy(#problems(r.rig, r.m) > 0, "solid body energy wasn't caught")
	env1.Transparency = old
	H.eq(#problems(r.rig, r.m), 0)
end)

H.test("the Atrium has the five labelled stands, each wearing its version", function()
	local LobbyBuilder = H.load("src/server/World/LobbyBuilder")
	local folder = roblox.Instance.new("Folder")
	local stands = LobbyBuilder.auraStands(folder, "the_95", versions)
	H.eq(#stands, 5)
	for i, m in stands do
		H.eq(m:GetAttribute("Aura"), "the_95")
		H.eq(m:GetAttribute("AuraVariant"), versions[i])
		H.truthy(m:FindFirstChild("HumanoidRootPart"), "a stand without a body")
	end
	local signs = 0
	for _, d in folder:GetDescendants() do
		if d.Name == "StandSign" then
			signs += 1
			H.truthy(string.find(d:GetAttribute("Label"), ":") ~= nil, "a sign without its letter and name")
		end
	end
	H.eq(signs, 5)
end)

if not H.summary() then
	process.exit(1)
end
