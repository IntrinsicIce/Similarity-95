--!strict
-- Sculpted meshes (tools/mesh/models/*.js, built by tools/mesh/build_mesh.py):
-- the MeshParts live in Shared/MeshPieces/<Key>, each piece's centre and size
-- in Shared/MeshData/<Key>, and each piece's look in Shared/MeshLooks. Where
-- the MeshParts aren't there (Lune tests), plain parts of the same size stand
-- in, so the rest of the game sees the same model. Every piece carries
-- preview hints (MeshFile, MeshPiece, MeshCenter, MeshScale3) so
-- tools/world_shot draws it from its .glb.
-- From Delivery Chaos's EnemyMeshes (code only).
local Meshes = {}

local Pieces = script.Parent:FindFirstChild("MeshPieces")
local Data = script.Parent:FindFirstChild("MeshData")

Meshes.Looks = require(script.Parent:WaitForChild("MeshLooks") :: any)
-- the model file each key was built from (for the preview hints)
Meshes.Files = {
	Shapes = "shapes",
	Core = "core",
	Lectern = "lectern",
	Chamber = "chamber",
	DoorArch = "door_arch",
	Kiosk = "kiosk",
	Tree = "tree",
	Fountain = "fountain",
	Hill = "hill",
}
Meshes.Default = { Color3.fromRGB(200, 200, 200) }

function Meshes.look(key: string, name: string): { any }
	local looks = Meshes.Looks[key] or {}
	if looks[name] then
		return looks[name]
	end
	for pattern, look in looks do
		if string.sub(pattern, -1) == "*" and string.sub(name, 1, #pattern - 1) == string.sub(pattern, 1, -2) then
			return look
		elseif string.sub(pattern, 1, 1) == "*" and string.sub(name, -(#pattern - 1)) == string.sub(pattern, 2) then
			return look
		end
	end
	return Meshes.Default
end

local dataCache: { [string]: any } = {}
function Meshes.data(key: string): { [string]: { center: Vector3, size: Vector3 } }?
	if dataCache[key] ~= nil then
		return dataCache[key] or nil
	end
	local found = nil
	if Data ~= nil then
		local node = (Data :: any):FindFirstChild(key)
		if node then
			local ok, d = pcall(require, node)
			if ok and type(d) == "table" and d.Pieces then
				found = d.Pieces
			end
		end
	end
	dataCache[key] = found or false
	return found
end

local function template(key: string, name: string): BasePart?
	if typeof(Pieces) ~= "Instance" then
		return nil
	end
	local model = (Pieces :: Instance):FindFirstChild(key)
	local found = model and model:FindFirstChild(name, true)
	return if found and found:IsA("MeshPart") then found else nil
end

-- One piece, sized `size` (default its own size), with its look. The caller
-- places and parents it.
function Meshes.piece(key: string, name: string, size: Vector3?): BasePart
	local pieces = Meshes.data(key)
	local info = pieces and pieces[name]
	assert(info, "no mesh piece " .. key .. "/" .. name)
	local look = Meshes.look(key, name)
	local t = template(key, name)
	local p: BasePart = if t then t:Clone() else Instance.new("Part")
	local s = size or info.size
	p.Name = name
	p.Size = s
	p.Color = look[1]
	p.Material = look[2] or Enum.Material.SmoothPlastic
	p.Transparency = look[3] or 0
	p.Anchored = true
	p.CanCollide = false
	p.CastShadow = false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p:SetAttribute("MeshFile", "/build/mesh/" .. (Meshes.Files[key] or string.lower(key)) .. ".glb")
	p:SetAttribute("MeshPiece", name)
	p:SetAttribute("MeshCenter", info.center)
	p:SetAttribute("MeshScale3", Vector3.new(s.X / info.size.X, s.Y / info.size.Y, s.Z / info.size.Z))
	return p
end

-- Every piece of a model at `cf` (the model's origin), scaled by `k`.
-- Returns the parts by piece name.
function Meshes.place(key: string, parent: Instance, cf: CFrame, k: number?): { [string]: BasePart }
	local pieces = Meshes.data(key)
	assert(pieces, "no mesh data for " .. key)
	local s = k or 1
	local out = {}
	for name, info in pieces do
		local p = Meshes.piece(key, name, info.size * s)
		p.CFrame = cf * CFrame.new(info.center * s)
		p.Parent = parent
		out[name] = p
	end
	return out
end

-- A rounded block of any size (soft = the big bevel).
function Meshes.round(size: Vector3, soft: boolean?): BasePart
	return Meshes.piece("Shapes", if soft then "SoftBox" else "RoundBox", size)
end

-- A flat ring of radius r lying in its CFrame's XZ plane; `height` is its
-- vertical thickness (default the mesh's own, in proportion), `fat` the
-- thicker tube.
function Meshes.ring(r: number, height: number?, fat: boolean?): BasePart
	local name = if fat then "TorusFat" else "Torus"
	local info = (Meshes.data("Shapes") :: any)[name]
	local outer = info.size.X / 2 -- radius 1 plus the tube
	local h = height or info.size.Y * r
	return Meshes.piece("Shapes", name, Vector3.new(outer * 2 * r, h, outer * 2 * r))
end

return Meshes
