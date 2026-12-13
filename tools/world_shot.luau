-- Dumps the real chamber (ChamberBuilder) and Atrium (LobbyBuilder) to JSON
-- from the angles that matter (a podium's view, the setter's view, the
-- gallery, the overview; the Atrium from the spawn) so tools/scene/shoot.js
-- can draw them with three.js. An estimate, not Roblox: rough materials, no
-- SurfaceGui text, lights approximated.
--   lune run tools/world_shot build/world [players]
--   lune run tools/world_shot build/skins 11 skins   (every podium skin on a
--     lectern, seen from beside the Core)
--   node tools/scene/shoot.js build/world
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")
local H = require("../tests/harness")
local Mock = require("../tests/mock_roblox")

local out = process.args[1] or "build/world"
local players = tonumber(process.args[2]) or 6
fs.writeDir(out)

local env = Mock.environment(H.node("src/shared"))
local world = roblox.Instance.new("Folder")
world.Name = "Workspace"
H.setGlobals({
	game = env.game,
	workspace = world,
	Instance = roblox.Instance,
	Enum = roblox.Enum,
	CFrame = roblox.CFrame,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	Color3 = roblox.Color3,
	UDim2 = roblox.UDim2,
	UDim = roblox.UDim,
	ColorSequence = roblox.ColorSequence,
	NumberSequence = roblox.NumberSequence,
	NumberRange = roblox.NumberRange,
})
local ChamberBuilder = H.load("src/server/World/ChamberBuilder")
local LobbyBuilder = H.load("src/server/World/LobbyBuilder")
local V3 = roblox.Vector3
local CF = roblox.CFrame

local function safe(inst, key)
	local ok, v = pcall(function()
		return inst[key]
	end)
	return if ok then v else nil
end

local texName = {}
for k, v in H.shared("TexIds") do
	texName["rbxassetid://" .. v] = k
end
local MeshLooks = nil
local function dump(root)
	local parts, lights = {}, {}
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") then
			local tr = safe(p, "Transparency") or 0
			-- (a decal still draws on an invisible part, as in Roblox)
			if tr < 1 or p:FindFirstChildOfClass("Decal") then
				local col = safe(p, "Color") or roblox.Color3.fromRGB(163, 162, 165)
				local shape = "Block"
				local s = safe(p, "Shape")
				if s then
					shape = s.Name
				end
				local cf = p.CFrame
				table.insert(parts, {
					size = { p.Size.X, p.Size.Y, p.Size.Z },
					cf = { cf:GetComponents() },
					color = { col.R, col.G, col.B },
					material = (safe(p, "Material") or roblox.Enum.Material.Plastic).Name,
					shape = shape,
					transparency = tr,
					reflectance = safe(p, "Reflectance") or 0,
					decals = (function()
						local list = {}
						for _, d in p:GetChildren() do
							local img = d:IsA("SurfaceGui") and d:FindFirstChildOfClass("ImageLabel")
							if img and texName[img.Image] then
								-- a round tiled image (podium skins' lift tops)
								table.insert(list, {
									texture = texName[img.Image],
									face = d.Face.Name,
									color = { 1, 1, 1 },
									round = img:FindFirstChildOfClass("UICorner") ~= nil,
									tiles = if img.ScaleType == roblox.Enum.ScaleType.Tile
										then 1 / img.TileSize.X.Scale
										else nil,
								})
							end
							if (d:IsA("Decal") or d:IsA("Texture")) and texName[d.Texture] then
								local col = safe(d, "Color3") or roblox.Color3.new(1, 1, 1)
								table.insert(list, {
									texture = texName[d.Texture],
									face = d.Face.Name,
									color = { col.R, col.G, col.B },
								})
							end
						end
						return list
					end)(),
					round = p:GetAttribute("RoundShape"),
					mesh = p:GetAttribute("MeshPiece"),
					meshFile = p:GetAttribute("MeshFile"),
					meshCenter = (function()
						local c = p:GetAttribute("MeshCenter")
						return if c then { c.X, c.Y, c.Z } else nil
					end)(),
					meshScale = p:GetAttribute("MeshScale"),
					meshScale3 = (function()
						local k = p:GetAttribute("MeshScale3")
						return if k then { k.X, k.Y, k.Z } else nil
					end)(),
				})
			end
		elseif p:IsA("PointLight") or p:IsA("SpotLight") or p:IsA("SurfaceLight") then
			local host = p.Parent
			if host and host:IsA("BasePart") and safe(p, "Enabled") ~= false then
				local col = safe(p, "Color") or roblox.Color3.new(1, 1, 1)
				local entry = {
					pos = { host.CFrame.Position.X, host.CFrame.Position.Y, host.CFrame.Position.Z },
					color = { col.R, col.G, col.B },
					range = safe(p, "Range") or 16,
					brightness = safe(p, "Brightness") or 1,
				}
				if p:IsA("SpotLight") or p:IsA("SurfaceLight") then
					local face = (safe(p, "Face") or roblox.Enum.NormalId.Front).Name
					local dirs = {
						Front = host.CFrame.LookVector,
						Back = -host.CFrame.LookVector,
						Top = host.CFrame.UpVector,
						Bottom = -host.CFrame.UpVector,
						Right = host.CFrame.RightVector,
						Left = -host.CFrame.RightVector,
					}
					local d = dirs[face]
					entry.kind = "spot"
					entry.dir = { d.X, d.Y, d.Z }
					entry.angle = safe(p, "Angle") or 90
				end
				table.insert(lights, entry)
			end
		end
	end
	local _ = MeshLooks
	return parts, lights
end

local function scene(name, title, data, eye, look, light, fov)
	fs.writeFile(
		out .. "/" .. name .. ".json",
		serde.encode("json", {
			name = name,
			title = title,
			parts = data.parts,
			lights = data.lights,
			camera = { eye = { eye.X, eye.Y, eye.Z }, look = { look.X, look.Y, look.Z }, fov = fov },
			light = light,
		})
	)
	print("wrote " .. name .. " (" .. #data.parts .. " parts, " .. #data.lights .. " lights)")
end

-- The chamber, for N players, at the origin.
local origin = CF.new(0, 0, 0)
local chamber = ChamberBuilder.build(world, origin, players, "Chamber")
if process.args[3] == "skins" then
	local PodiumLooks = H.shared("PodiumLooks")
	local ids = {}
	for id in PodiumLooks.Looks do
		table.insert(ids, id)
	end
	table.sort(ids)
	for i, pod in chamber.podiums do
		if ids[i] then
			PodiumLooks.apply(pod.folder, ids[i])
		end
	end
	local cp0, cl0 = dump(chamber.model)
	local data0 = { parts = cp0, lights = cl0 }
	local lit = {
		indoor = true,
		clock = 0,
		brightness = 1.2,
		ambient = { 0.45, 0.4, 0.6 },
		haze = { 0.2, 0.1, 0.35 },
		density = 0,
	}
	for i, pod in chamber.podiums do
		if ids[i] then
			local at = pod.stand.Position
			local out2 = (at - chamber.core.CFrame.Position).Unit
			local eye = at - out2 * 9 + V3.new(0, 4, 0) + pod.stand.RightVector * 3.5
			scene("skin_" .. ids[i], "Podium skin: " .. ids[i], data0, eye, at + V3.new(0, 2.5, 0), lit, 55)
		end
	end
	return
end
local cp, cl = dump(chamber.model)
local cdata = { parts = cp, lights = cl }
local indoor = {
	indoor = true,
	clock = 0,
	brightness = 1,
	ambient = { 0.32, 0.22, 0.5 },
	haze = { 0.2, 0.1, 0.35 },
	density = 0,
}
local core = chamber.core.CFrame.Position
local p1 = chamber.podiums[1]
local eyeAt = function(pod, rise)
	return (pod.stand * CF.new(0, 4.6 + (rise or 0), 2.2)).Position
end
scene("c1_podium", "Chamber: from a podium (eye height)", cdata, eyeAt(p1), core, indoor)
local p2 = chamber.podiums[2]
scene(
	"c2_guesser_to_setter",
	"Chamber: a guesser looking at the setter's podium",
	cdata,
	eyeAt(p2),
	(p1.stand * CF.new(0, 4, 0)).Position:Lerp(core, 0.35),
	indoor
)
scene(
	"c3_wide",
	"Chamber: wide from the gallery",
	cdata,
	(origin * CF.new(0, 24, 30)).Position,
	V3.new(0, 8, -10),
	indoor
)
scene("c4_overview", "Chamber: overview from above", cdata, V3.new(0, 70, 55), V3.new(0, 4, 0), indoor)
scene(
	"c5_display",
	"Chamber: the ring display and dome",
	cdata,
	eyeAt(p1),
	V3.new(0, 38, 0) + (core - eyeAt(p1)).Unit * 30,
	indoor
)

-- The Atrium.
world:ClearAllChildren()
local lobby = LobbyBuilder.build(world)
local lp, ll = dump(lobby.model)
local ldata = { parts = lp, lights = ll }
local day =
	{ clock = 17.4, brightness = 1.8, ambient = { 0.6, 0.5, 0.45 }, haze = { 0.85, 0.85, 0.95 }, density = 0.01 }
local sp = lobby.spawn.CFrame.Position
scene(
	"l1_spawn",
	"Atrium: from the spawn",
	ldata,
	sp + V3.new(0, 6, 0),
	lobby.pads[3].cframe.Position + V3.new(0, 8, 0),
	day
)
do
	local mid, n = V3.new(0, 0, 0), 0
	for _, d in lobby.model:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Showcase") then
			mid += d.CFrame.Position
			n += 1
		end
	end
	if n > 0 then
		mid /= n
		local out2 = V3.new(mid.X, 0, mid.Z).Unit
		scene(
			"l4_showcase",
			"Atrium: the top auras",
			ldata,
			mid - out2 * 26 + V3.new(0, 9, 0),
			mid + V3.new(0, 4, 0),
			day
		)
	end
end
scene("l2_overview", "Atrium: overview", ldata, V3.new(0, 120, 160), V3.new(0, 0, -20), day)
scene(
	"l3_pad",
	"Atrium: a pad and its door",
	ldata,
	(lobby.pads[3].cframe * CF.new(0, 7, -26)).Position,
	lobby.pads[3].cframe.Position + V3.new(0, 9, 0),
	day
)
