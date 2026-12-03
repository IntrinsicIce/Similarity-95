-- Podium skins and clue styles (build prompt 15) on real Lune instances:
--   * every podium skin dresses a real chamber podium from its own sheet
--     (pod_<id>), keeps the player's colour band, and re-dressing doesn't
--     stack textures;
--   * every skin with a signature effect builds it on clients from its own
--     sheets only, keeping the effect rules (locked, unlit, under the cap,
--     solid images white-tinted), follows a rising lift, and Gold Rush spills
--     coins on a score;
--   * every clue style flies and bursts from its own sheets only and clears;
--   * no two skins or styles share a sheet, and none borrows an aura's.
-- Planted faults prove the checks.
--   lune run tests/styles
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local H = require("./harness")
local M = require("./mock_client")

local env = M.environment(H.node("src/shared"), function()
	return { ok = true }
end)
H.setGlobals(env)
local Auras = H.load("src/client/Auras")
local PodiumFx = H.load("src/client/PodiumFx")
local ClueStyles = H.load("src/client/ClueStyles")
local PodiumLooks = H.shared("PodiumLooks")
local Collectibles = H.shared("Collectibles")
local TexIds = H.shared("TexIds")
local ChamberBuilder = H.load("src/server/World/ChamberBuilder")
local V3, CF = roblox.Vector3, roblox.CFrame
local world = M.unwrap(M.world)

local uploaded = {}
for name, id in TexIds do
	uploaded["rbxassetid://" .. id] = name
end

local function texturesOf(root: Instance): { [string]: boolean }
	local out = {}
	for _, d in root:GetDescendants() do
		local url = nil
		if d:IsA("ParticleEmitter") or d:IsA("Beam") or d:IsA("Trail") then
			url = d.Texture
		elseif d:IsA("ImageLabel") then
			url = d.Image
		end
		if url and url ~= "" then
			out[uploaded[url] or url] = true
		end
	end
	return out
end

local function problems(root: Instance): { string }
	local out = {}
	for _, d in root:GetDescendants() do
		if d:IsA("ParticleEmitter") then
			if d.LightInfluence ~= 0 then
				table.insert(out, d:GetFullName() .. " is lit by the scene")
			end
			if d.Rate > Auras.RateCap then
				table.insert(out, d:GetFullName() .. " is over the rate cap")
			end
		elseif d:IsA("PointLight") and d.Brightness > 1.5 then
			table.insert(out, "a light brighter than 1.5")
		elseif d:IsA("BillboardGui") then
			local img = d:FindFirstChildOfClass("ImageLabel")
			if img and not d.Parent:GetAttribute("Glow") and img.ImageColor3 ~= roblox.Color3.new(1, 1, 1) then
				table.insert(out, d.Parent.Name .. ": a solid image without a white tint")
			end
		end
	end
	for name in texturesOf(root) do
		if not TexIds[name] then
			table.insert(out, "a texture that was never uploaded: " .. name)
		end
	end
	return out
end

local function itemsOf(category: string)
	local out = {}
	for _, item in Collectibles.List do
		if item.category == category then
			table.insert(out, item)
		end
	end
	return out
end

local chamber = ChamberBuilder.build(world, CF.new(0, 0, 0), 6, "StyleTest")

H.test("every podium skin dresses a real podium from its own sheet; the colour band stays the player's", function()
	for _, item in itemsOf("Podium") do
		if item.id ~= PodiumLooks.Default then
			local look = PodiumLooks.Looks[item.id]
			H.truthy(look ~= nil, item.id .. " has no look")
			H.eq(look.tex, "pod_" .. item.id, item.id .. "'s sheet")
			H.truthy(TexIds[look.tex] ~= nil, item.id .. "'s sheet was never uploaded")
			if item.signature then
				H.truthy(look.fx ~= nil, item.id .. " has a signature but no effect")
			end
		end
	end
	local pod = chamber.podiums[1]
	local band = pod.folder:FindFirstChild("Band")
	local before = band.Color
	PodiumLooks.apply(pod.folder, "lava")
	PodiumLooks.apply(pod.folder, "galaxy")
	H.eq(pod.folder:GetAttribute("Skin"), "galaxy")
	H.eq(band.Color, before, "the colour band changed")
	H.eq(pod.folder:FindFirstChild("Body").Color, PodiumLooks.Looks.galaxy.body)
	local n = 0
	for _, d in pod.folder:GetDescendants() do
		if d:IsA("Texture") then
			n += 1
			H.eq(uploaded[d.Texture], "pod_galaxy", "a leftover texture")
		end
	end
	H.eq(n, 4, "the body's sides")
	local discs = 0
	for _, d in pod.folder:GetDescendants() do
		if d:IsA("SurfaceGui") then
			discs += 1
			H.eq(d.Name, "SkinDisc")
			H.eq(d.Face, roblox.Enum.NormalId.Right, "the lift's top")
			local img = d:FindFirstChildOfClass("ImageLabel")
			H.eq(uploaded[img.Image], "pod_galaxy")
			H.truthy(img:FindFirstChildOfClass("UICorner") ~= nil, "the lift top isn't clipped round")
		end
	end
	H.eq(discs, 1, "one round lift top")
	PodiumLooks.apply(pod.folder, nil)
	H.eq(pod.folder:GetAttribute("Skin"), PodiumLooks.Default)
end)

local fxRigs = {}
H.test("every signature effect builds from its own sheets, keeps the rules and follows the lift", function()
	local i = 1
	for id, look in PodiumLooks.Looks do
		if look.fx then
			i += 1
			local pod = chamber.podiums[(i - 1) % #chamber.podiums + 1]
			PodiumLooks.apply(pod.folder, id)
			local rig = PodiumFx.build(pod.folder, 1000 + i)
			H.truthy(rig, id .. ": " .. tostring(PodiumFx.lastError))
			local list = problems(rig.model)
			H.eq(#list, 0, id .. ": " .. table.concat(list, "; "))
			local prefix = PodiumFx.Prefix[look.fx]
			H.truthy(prefix ~= nil, id .. " has no prefix")
			for name in texturesOf(rig.model) do
				H.truthy(string.sub(name, 1, #prefix) == prefix, id .. " uses " .. name)
			end
			fxRigs[id] = { rig = rig, pod = pod }
			-- follows the lift as it rises (Galaxy's stars sit on the wall
			-- strip, which stays put)
			local p = rig.parts[1]
			local y0 = p.CFrame.Position.Y
			ChamberBuilder.raise(pod, 3)
			PodiumFx.step(1 / 30)
			if look.fx == "galaxy" then
				H.truthy(math.abs(p.CFrame.Position.Y - y0) < 0.01, "galaxy's stars left the strip")
			else
				H.truthy(p.CFrame.Position.Y > y0 + 2, id .. "'s effect stayed behind the lift")
			end
			ChamberBuilder.raise(pod, -3)
			rig.model:Destroy()
		end
	end
	H.eq(PodiumFx.lastError, nil)
end)

H.test("Gold Rush spills coins off the lift when its player scores", function()
	local pod = chamber.podiums[1]
	PodiumLooks.apply(pod.folder, "gold_rush")
	PodiumFx.attach({ { key = 77, folder = pod.folder } })
	PodiumFx.scored(77, 96)
	local coins = 0
	for _, d in pod.folder:GetDescendants() do
		if d:IsA("ParticleEmitter") and d.Name == "Coins" then
			coins += 1
		end
	end
	H.truthy(coins > 0, "no coins")
	PodiumFx.detach()
	H.eq(#PodiumFx.live, 0)
	H.eq(pod.folder:FindFirstChild("PodiumFx"), nil, "the effects stayed after detach")
end)

H.test("every clue style flies and bursts from its own sheets, then clears", function()
	local parent = roblox.Instance.new("Folder")
	parent.Parent = world
	for _, item in itemsOf("ClueStyle") do
		if item.id ~= "classic_clue" then
			local prefix = ClueStyles.Prefix[item.id]
			H.truthy(prefix ~= nil, item.id .. " has no prefix")
			local flight = ClueStyles.fly(item.id, parent, V3.new(25, 6, 0), V3.new(0, 12, 0), 1)
			H.truthy(flight, item.id .. " didn't fly: " .. tostring(ClueStyles.lastError))
			for _ = 1, 10 do
				ClueStyles.step(1 / 20)
			end
			local burst = ClueStyles.burst(item.id, parent, V3.new(0, 12, 0))
			H.truthy(burst, item.id .. " didn't burst: " .. tostring(ClueStyles.lastError))
			ClueStyles.step(1 / 30)
			for _, root in { flight.model, burst.model } do
				local list = problems(root)
				H.eq(#list, 0, item.id .. ": " .. table.concat(list, "; "))
				for name in texturesOf(root) do
					H.truthy(string.sub(name, 1, #prefix) == prefix, item.id .. " uses " .. name)
				end
			end
			for _ = 1, 80 do
				ClueStyles.step(1 / 20)
			end
			H.eq(#ClueStyles.live, 0, item.id .. " didn't clear")
			H.eq(#parent:GetChildren(), 0, item.id .. " left pieces behind")
		end
	end
	H.eq(ClueStyles.lastError, nil)
	H.eq(ClueStyles.fly("classic_clue", parent, V3.new(), V3.new(1, 1, 1)), nil, "Classic adds nothing")
end)

H.test("no skin, style or aura shares a sheet prefix with another", function()
	local seen = {}
	local function claim(prefix, owner)
		for other, who in seen do
			local a, b = prefix, other
			H.truthy(
				string.sub(a, 1, #b) ~= b and string.sub(b, 1, #a) ~= a,
				owner .. " (" .. prefix .. ") overlaps " .. who .. " (" .. other .. ")"
			)
		end
		seen[prefix] = owner
	end
	for id, p in Auras.TexturePrefix do
		claim(p, "aura " .. id)
	end
	for id, p in PodiumFx.Prefix do
		claim(p, "podium " .. id)
	end
	for id, p in ClueStyles.Prefix do
		claim(p, "clue style " .. id)
	end
	claim("pod_", "podium surfaces")
	claim(H.load("src/client/CoreFx").Prefix, "the Core's effects")
	claim(H.load("src/client/PadFx").Prefix, "the lobby pads")
	claim(H.load("src/client/SculptureFx").Prefix, "the Atrium sculpture")
end)

H.test("planted faults: a borrowed sheet and a lit emitter are caught", function()
	local pod = chamber.podiums[2]
	PodiumLooks.apply(pod.folder, "royal")
	local rig = PodiumFx.build(pod.folder, 5)
	local e = rig.model:FindFirstChildWhichIsA("ParticleEmitter", true)
	e.LightInfluence = 1
	H.truthy(#problems(rig.model) > 0, "a lit emitter wasn't caught")
	e.LightInfluence = 0
	e.Texture = "rbxassetid://" .. TexIds.pfx_vip_glint
	local borrowed = false
	for name in texturesOf(rig.model) do
		if string.sub(name, 1, #PodiumFx.Prefix.royal) ~= PodiumFx.Prefix.royal then
			borrowed = true
		end
	end
	H.truthy(borrowed, "a borrowed sheet wasn't caught")
	rig.model:Destroy()
end)

if not H.summary() then
	process.exit(1)
end
