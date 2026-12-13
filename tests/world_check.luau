-- Builds the Atrium and a chamber with real Lune instances and checks what
-- players will run into (handoff 11.4):
--   * the Atrium: the spawn is on the floor with nothing over it; you can
--     walk from the spawn to every pad and every kiosk; nobody can walk out
--     past the hedges; nothing floats;
--   * a chamber: spectators can walk all round the gallery from where they
--     arrive, and can never drop into the game below; nothing floats (but
--     the Core, which hovers on purpose);
--   * both: no two visible horizontal faces share a plane (they flicker),
--     counting a decal on an invisible sheet, which Roblox still draws.
-- Each check is proved by planting a fault and watching it fail.
--   lune run tests/world_check
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local H = require("./harness")
local Mock = require("./mock_roblox")
local Probe = require("./probe")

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
})
local LobbyBuilder = H.load("src/server/World/LobbyBuilder")
local ChamberBuilder = H.load("src/server/World/ChamberBuilder")
local Config = H.shared("Config")
local V3 = roblox.Vector3

local function allParts(root): { any }
	local out = {}
	for _, d in root:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(out, d)
		end
	end
	return out
end

local function boxOf(p): (any, any)
	local cf, half = p.CFrame, p.Size / 2
	local lo, hi = nil, nil
	for _, sx in { -1, 1 } do
		for _, sy in { -1, 1 } do
			for _, sz in { -1, 1 } do
				local w = cf * V3.new(sx * half.X, sy * half.Y, sz * half.Z)
				lo = if lo then lo:Min(w) else w
				hi = if hi then hi:Max(w) else w
			end
		end
	end
	return lo, hi
end

-- Visible parts that don't connect (through touching boxes) to anything
-- reaching the floor. `skip` names folders that float on purpose.
local function floating(root, skip: { [string]: boolean }?): { string }
	local parts = {}
	for _, p in allParts(root) do
		local hidden = false
		local a = p.Parent
		while a and a ~= root do
			if skip and skip[a.Name] then
				hidden = true
			end
			a = a.Parent
		end
		if p.Transparency < 1 and not hidden then
			local lo, hi = boxOf(p)
			table.insert(parts, { lo = lo, hi = hi, name = p.Name .. " in " .. (p.Parent and p.Parent.Name or "?") })
		end
	end
	local T = 0.12
	local function touches(a, b): boolean
		return a.lo.X <= b.hi.X + T
			and b.lo.X <= a.hi.X + T
			and a.lo.Y <= b.hi.Y + T
			and b.lo.Y <= a.hi.Y + T
			and a.lo.Z <= b.hi.Z + T
			and b.lo.Z <= a.hi.Z + T
	end
	local grounded, queue = {}, {}
	local floorY = nil
	for _, p in parts do
		floorY = if floorY then math.min(floorY, p.lo.Y) else p.lo.Y
	end
	for i, p in parts do
		if p.lo.Y <= (floorY or 0) + 1.2 then
			grounded[i] = true
			table.insert(queue, i)
		end
	end
	local head = 1
	while queue[head] do
		local i = queue[head]
		head += 1
		for j, q in parts do
			if not grounded[j] and touches(parts[i], q) then
				grounded[j] = true
				table.insert(queue, j)
			end
		end
	end
	local out = {}
	for i, p in parts do
		if not grounded[i] then
			table.insert(out, string.format("%s at (%.1f, %.1f, %.1f)", p.name, p.lo.X, p.lo.Y, p.lo.Z))
		end
	end
	return out
end

-- Visible horizontal faces at (nearly) the same height that overlap, with a
-- different colour or material: they z-fight. Upright cylinders' tops and
-- bottoms and axis-aligned blocks' tops count; a decal on an invisible
-- sheet counts as that sheet's top.
local function flicker(root): { string }
	local faces = {}
	for _, p in allParts(root) do
		local decal = p:FindFirstChildOfClass("Decal")
		local visible = p.Transparency < 0.5 or decal ~= nil
		-- (sculpted pieces aren't flat: under Lune they stand in as blocks)
		local isPart = p:IsA("Part") and p:GetAttribute("MeshPiece") == nil
		if visible and isPart then
			local cf, size = p.CFrame, p.Size
			local up = cf.UpVector
			local cyl = p.Shape == roblox.Enum.PartType.Cylinder
			local c = cf.Position
			if cyl and math.abs(cf.RightVector.Y) > 0.99 then
				local r = size.Y / 2
				local inset = r * 0.29 -- a square inside the circle
				for _, sgn in { 1, -1 } do
					table.insert(faces, {
						y = c.Y + sgn * size.X / 2,
						up = sgn > 0,
						x0 = c.X - r + inset,
						x1 = c.X + r - inset,
						z0 = c.Z - r + inset,
						z1 = c.Z + r - inset,
						look = if decal then "decal" else tostring(p.Color) .. p.Material.Name,
						name = p.Name,
					})
				end
			elseif not cyl and p.Shape == roblox.Enum.PartType.Block and math.abs(up.Y) > 0.999 then
				local lo, hi = boxOf(p)
				-- round art on a square sheet (the floor, the plaza): only the
				-- circle inside the sheet is drawn
				local inset = if decal then (hi.X - lo.X) * 0.146 else 0
				table.insert(faces, {
					y = hi.Y,
					up = true,
					x0 = lo.X + inset,
					x1 = hi.X - inset,
					z0 = lo.Z + inset,
					z1 = hi.Z - inset,
					look = if decal then "decal" else tostring(p.Color) .. p.Material.Name,
					name = p.Name,
				})
			end
		end
	end
	table.sort(faces, function(a, b)
		return a.y < b.y
	end)
	local out = {}
	for i = 1, #faces do
		local a = faces[i]
		for j = i + 1, #faces do
			local b = faces[j]
			if b.y - a.y > 0.03 then
				break
			end
			if
				a.up == b.up
				and a.look ~= b.look
				and a.x0 < b.x1 - 0.05
				and b.x0 < a.x1 - 0.05
				and a.z0 < b.z1 - 0.05
				and b.z0 < a.z1 - 0.05
			then
				table.insert(out, string.format("%s and %s at y %.2f", a.name, b.name, a.y))
			end
		end
	end
	return out
end

-- Anything solid over a spawn (a character spawns on top of it).
local function overSpawn(root, spawn): { string }
	local lo, hi = boxOf(spawn)
	local c = spawn.CFrame.Position
	local over = {}
	for _, part in allParts(root) do
		if part ~= spawn and part.CanCollide then
			local s = Probe.solidOf(part)
			local hit = false
			for _, dx in { lo.X - c.X, 0, hi.X - c.X } do
				for _, dz in { lo.Z - c.Z, 0, hi.Z - c.Z } do
					if Probe.covers(s, c.X + dx, c.Z + dz, 0.5) then
						hit = true
					end
				end
			end
			if hit and s.top > hi.Y + 0.05 and s.bottom < hi.Y + 24 then
				table.insert(over, part.Name)
			end
		end
	end
	return over
end

---------------------------------------------------------------- the Atrium
print("The Atrium")
local lobby = LobbyBuilder.build(world)
local atrium = lobby.model
local HR = LobbyBuilder.HedgeRadius

local function atriumWalk(root)
	local sp = lobby.spawn.CFrame.Position
	local spots = Probe.reachable(root, { math.floor(sp.X), math.floor(sp.Z) - 7 }, 0.1, function(x, z)
		return x * x + z * z < (HR + 30) ^ 2
	end, 1)
	local escapes = {}
	for _, s in spots do
		if s[1] * s[1] + s[2] * s[2] > (HR + 2) ^ 2 then
			table.insert(escapes, string.format("(%d, %d)", s[1], s[2]))
		end
	end
	return spots, escapes
end

H.test("the spawn is on the plaza with nothing over it", function()
	local p = lobby.spawn.CFrame.Position
	-- the SpawnLocation is invisible, its top level with the visible spawn pad's
	local top = p.Y + lobby.spawn.Size.Y / 2
	local pad = atrium:FindFirstChild("SpawnPad", true)
	H.truthy(pad ~= nil, "no spawn pad")
	local padTop = pad.CFrame.Position.Y + pad.Size.X / 2 -- a disc: a cylinder on its side, height along x
	H.truthy(math.abs(top - padTop) < 0.02, string.format("spawn top %.2f, pad top %.2f", top, padTop))
	H.eq(lobby.spawn.Transparency, 1, "the SpawnLocation shows (the pad is its look)")
	local over = overSpawn(atrium, lobby.spawn)
	H.eq(#over, 0, over[1])
end)

local spots, escapes = atriumWalk(atrium)
local function reached(list, x: number, z: number, r: number): boolean
	for _, s in list do
		if math.abs(s[1] - x) <= r and math.abs(s[2] - z) <= r then
			return true
		end
	end
	return false
end

H.test("you can walk from the spawn to every pad and every kiosk", function()
	H.truthy(#spots > 500, "only " .. #spots .. " spots reachable")
	for _, pad in lobby.pads do
		local c = pad.cframe.Position
		H.truthy(reached(spots, c.X, c.Z, 2), "can't reach pad " .. pad.index)
	end
	for name, k in lobby.kiosks do
		local front = k.CFrame.Position + k.CFrame.LookVector * 5
		H.truthy(reached(spots, front.X, front.Z, 2), "can't reach the " .. name .. " kiosk")
	end
end)

H.test("nobody can walk out past the hedges", function()
	H.eq(#escapes, 0, escapes[1])
end)

H.test("nothing in the Atrium floats", function()
	-- (the aura preview stage is a camera-only set far away: its own test below)
	local f = floating(atrium, { CoreSculpture = true, AuraPreview = true })
	H.eq(#f, 0, f[1])
end)

H.test(
	"the aura preview stage: far from the plaza and every chamber, a floor with its art, a full ring of starfield",
	function()
		local stage = atrium:FindFirstChild("AuraPreview")
		H.truthy(stage ~= nil, "no preview stage")
		local Config = H.shared("Config")
		local TexIds = H.shared("TexIds")
		local at = roblox.Vector3.new(Config.AuraStage.X, Config.AuraStage.Y, Config.AuraStage.Z)
		H.truthy(at.Magnitude > 1000, "the stage is near the plaza")
		for i = 0, 60 do -- chamber slots (TableService: x = i * spacing, y 400, z 3000)
			local slot = roblox.Vector3.new(i * Config.Chamber.SlotSpacing, 400, 3000)
			H.truthy((slot - at).Magnitude > 600, "the stage is near chamber slot " .. i)
		end
		local panels, starred = 0, 0
		for _, d in stage:GetChildren() do
			if d.Name == "Backdrop" then
				panels += 1
				local t = d:FindFirstChildOfClass("Texture")
				if t and string.find(t.Texture, tostring(TexIds.stg_stars), 1, true) then
					starred += 1
				end
			end
		end
		H.eq(panels, 32, "the backdrop isn't a full ring")
		H.eq(starred, 32, "a backdrop panel has no starfield")
		local art = stage:FindFirstChild("StageArt")
		H.truthy(art and art.Transparency == 0, "the floor art is on an invisible part (it would draw over the aura)")
		local decal = art and art:FindFirstChildOfClass("Decal")
		H.truthy(decal and string.find(decal.Texture, tostring(TexIds.stg_floor), 1, true), "the floor has no art")
		local floor = stage:FindFirstChild("StageFloor")
		H.truthy(
			floor and math.abs(floor.CFrame.Position.Y + floor.Size.X / 2 - at.Y) < 0.05,
			"the floor's top isn't at the stage height"
		)
	end
)

H.test("no two horizontal faces in the Atrium share a plane", function()
	local f = flicker(atrium)
	H.eq(#f, 0, f[1])
end)

---------------------------------------------------------------- a chamber
print("A chamber")
local chamber = ChamberBuilder.build(world, roblox.CFrame.new(1000, 0, 0), 6, "Check")
local C = Config.Chamber

local function galleryWalk(c)
	local o = c.origin.Position
	local g = c.gallerySpawn.Position
	local spots = Probe.reachable(c.model, { math.floor(g.X), math.floor(g.Z) }, C.GalleryHeight, function(x, z)
		return (x - o.X) ^ 2 + (z - o.Z) ^ 2 < (C.FloorRadius + 4) ^ 2
	end, 1)
	return spots
end

local gspots = galleryWalk(chamber)
H.test("spectators can walk all round the gallery", function()
	H.truthy(#gspots > 200, "only " .. #gspots .. " gallery spots")
	local o = chamber.origin.Position
	local quadrants = {}
	for _, s in gspots do
		local a = math.atan2(s[2] - o.Z, s[1] - o.X)
		quadrants[math.floor((a + math.pi) / (math.pi / 2)) % 4] = true
	end
	for q = 0, 3 do
		H.truthy(quadrants[q], "the gallery is cut off in quarter " .. q)
	end
end)

H.test("spectators can never drop into the game below", function()
	for _, s in gspots do
		H.truthy(s[3] > C.GalleryHeight - 1, string.format("a spectator reaches (%d, %d) at %.1f", s[1], s[2], s[3]))
	end
end)

H.test("the gallery spawn is clear above", function()
	local holder = roblox.Instance.new("Part")
	holder.Size = V3.new(3, 1, 3) -- a body and a bit
	holder.CFrame = roblox.CFrame.new(chamber.gallerySpawn.Position - V3.new(0, 3, 0))
	local over = overSpawn(chamber.model, holder)
	H.eq(#over, 0, over[1])
end)

H.test("nothing in the chamber floats (the Core hovers on purpose)", function()
	local f = floating(chamber.model, { CoreAssembly = true })
	H.eq(#f, 0, f[1])
end)

H.test("no two horizontal faces in the chamber share a plane", function()
	local f = flicker(chamber.model)
	H.eq(#f, 0, f[1])
end)

H.test("the lifts sit on top of the floor art, not under it", function()
	local art = chamber.model:FindFirstChild("FloorArt")
	local artTop = art.CFrame.Position.Y + art.Size.X / 2 -- (a disc: its height is X)
	for _, pod in chamber.podiums do
		local top = pod.lift.CFrame.Position.Y + pod.lift.Size.X / 2
		H.truthy(top > artTop + 0.05, "lift " .. pod.index .. " top " .. top .. " under the floor art " .. artTop)
	end
end)

---------------------------------------------------------------- planted faults
print("Planted faults")
H.test("a floating part is caught", function()
	local p = roblox.Instance.new("Part")
	p.Size = V3.new(2, 2, 2)
	p.CFrame = roblox.CFrame.new(0, 40, -20)
	p.Parent = atrium
	local f = floating(atrium, { CoreSculpture = true })
	p:Destroy()
	H.truthy(#f > 0, "missed a floating part")
end)

H.test("a gap in the hedges is caught", function()
	local removed = {}
	for _, h in atrium.Hedges:GetChildren() do
		local pos = h.CFrame.Position
		if pos.Z > 0 and math.abs(pos.X) < 8 then -- the hedge and its wall, south
			table.insert(removed, h)
			h.Parent = nil
		end
	end
	local _, esc = atriumWalk(atrium)
	for _, h in removed do
		h.Parent = atrium.Hedges
	end
	H.truthy(#removed > 0, "no hedge removed")
	H.truthy(#esc > 0, "missed a gap in the hedges")
end)

H.test("something over the spawn is caught", function()
	local p = roblox.Instance.new("Part")
	p.Size = V3.new(4, 1, 4)
	p.CFrame = lobby.spawn.CFrame + V3.new(0, 10, 0)
	p.Parent = atrium
	local over = overSpawn(atrium, lobby.spawn)
	p:Destroy()
	H.truthy(#over > 0, "missed a roof over the spawn")
end)

H.test("a gallery with no barrier over the glass is caught", function()
	local held = {}
	for _, d in chamber.model.Gallery:GetChildren() do
		if string.match(d.Name, "^Barrier") then
			table.insert(held, d)
			d.Parent = nil
		end
	end
	local s = galleryWalk(chamber)
	for _, d in held do
		d.Parent = chamber.model.Gallery
	end
	local dropped = false
	for _, sp in s do
		if sp[3] < C.GalleryHeight - 1 then
			dropped = true
		end
	end
	H.truthy(dropped, "missed a jump over the balustrade")
end)

H.test("a lift level with the floor art is caught", function()
	local pod = chamber.podiums[1]
	local art = chamber.model:FindFirstChild("FloorArt")
	local was = pod.lift.CFrame
	local artTop = art.CFrame.Position.Y + art.Size.X / 2 -- (a disc: its height is X)
	pod.lift.CFrame = was + V3.new(0, artTop - (was.Position.Y + pod.lift.Size.X / 2), 0)
	local f = flicker(chamber.model)
	pod.lift.CFrame = was
	H.truthy(#f > 0, "missed a lift in the floor art's plane")
end)

if not H.summary() then
	process.exit(1)
end
