--!strict
-- Podium skins (build prompt 15): what each skin does to a podium's lectern
-- and lift. The server applies the look when a game starts (everyone sees
-- the same parts); the colour band and the wall strip keep the player's own
-- colour so you can always tell whose podium it is. Each skin's surface is
-- its own sheet (pod_<id>); the top tiers' signature effects are built on
-- clients by PodiumFx from sheets of their own (pfx_<id>_*).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local TexIds = require(Shared:WaitForChild("TexIds") :: any)

local PodiumLooks = {}

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

export type Look = {
	body: Color3,
	top: Color3,
	frame: Color3,
	lift: Color3,
	material: Enum.Material?,
	topMaterial: Enum.Material?,
	frameMaterial: Enum.Material?,
	reflectance: number?,
	tex: string?, -- the surface sheet
	fx: string?, -- live 3D podium effect (PodiumFx)
}

PodiumLooks.Looks = {
	bubblegum = {
		body = rgb(255, 150, 210),
		top = rgb(255, 92, 176),
		frame = rgb(255, 196, 232),
		lift = rgb(255, 196, 228),
		reflectance = 0.14,
		tex = "pod_bubblegum",
		fx = "bubblegum",
	},
	candy_stripe = {
		body = rgb(255, 250, 252),
		top = rgb(255, 59, 92),
		frame = rgb(255, 226, 234),
		lift = rgb(255, 228, 234),
		reflectance = 0.12,
		tex = "pod_candy_stripe",
		fx = "candy_stripe",
	},
	ocean = {
		body = rgb(42, 125, 255),
		top = rgb(20, 220, 255),
		frame = rgb(10, 40, 120),
		lift = rgb(150, 210, 255),
		topMaterial = Enum.Material.Neon,
		reflectance = 0.16,
		tex = "pod_ocean",
		fx = "ocean",
	},
	retro_arcade = {
		body = rgb(30, 22, 82),
		top = rgb(255, 79, 168),
		frame = rgb(63, 224, 255),
		lift = rgb(60, 44, 140),
		frameMaterial = Enum.Material.Neon,
		tex = "pod_retro_arcade",
		fx = "retro_arcade",
	},
	neon_grid = {
		body = rgb(18, 10, 36),
		top = rgb(63, 224, 255),
		frame = rgb(255, 79, 168),
		lift = rgb(30, 18, 60),
		topMaterial = Enum.Material.Neon,
		frameMaterial = Enum.Material.Neon,
		tex = "pod_neon_grid",
		fx = "neon_grid",
	},
	frost = {
		body = rgb(220, 242, 255),
		top = rgb(160, 232, 255),
		frame = rgb(110, 196, 255),
		lift = rgb(235, 248, 255),
		material = Enum.Material.Glass,
		topMaterial = Enum.Material.Neon,
		reflectance = 0.24,
		tex = "pod_frost",
		fx = "frost",
	},
	lava = {
		body = rgb(40, 34, 46),
		top = rgb(255, 106, 0),
		frame = rgb(255, 74, 18),
		lift = rgb(60, 50, 66),
		topMaterial = Enum.Material.Neon,
		frameMaterial = Enum.Material.Neon,
		tex = "pod_lava",
		fx = "lava",
	},
	galaxy = {
		body = rgb(48, 24, 130),
		top = rgb(170, 90, 255),
		frame = rgb(110, 220, 255),
		lift = rgb(70, 40, 160),
		topMaterial = Enum.Material.Neon,
		frameMaterial = Enum.Material.Neon,
		tex = "pod_galaxy",
		fx = "galaxy",
	},
	gold_rush = {
		body = rgb(255, 214, 90),
		top = rgb(255, 210, 56),
		frame = rgb(255, 235, 130),
		lift = rgb(255, 226, 130),
		material = Enum.Material.Metal,
		topMaterial = Enum.Material.Metal,
		frameMaterial = Enum.Material.Neon,
		reflectance = 0.28,
		tex = "pod_gold_rush",
		fx = "gold_rush",
	},
	royal = {
		body = rgb(180, 18, 58),
		top = rgb(255, 207, 74),
		frame = rgb(255, 218, 96),
		lift = rgb(140, 10, 44),
		material = Enum.Material.Fabric,
		topMaterial = Enum.Material.Metal,
		frameMaterial = Enum.Material.Metal,
		reflectance = 0.18,
		tex = "pod_royal",
		fx = "royal",
	},
	vip_podium = {
		body = rgb(30, 30, 40),
		top = rgb(255, 215, 84),
		frame = rgb(255, 215, 84),
		lift = rgb(24, 24, 32),
		material = Enum.Material.Glass,
		topMaterial = Enum.Material.Metal,
		frameMaterial = Enum.Material.Neon,
		reflectance = 0.28,
		tex = "pod_vip_podium",
		fx = "vip_podium",
	},
} :: { [string]: Look }

-- The starter: white with your colour (what ChamberBuilder builds).
PodiumLooks.Default = "classic_podium"

local SIDES = { Enum.NormalId.Front, Enum.NormalId.Back, Enum.NormalId.Left, Enum.NormalId.Right }

local function texture(part: BasePart, tex: string, face: Enum.NormalId, studs: number)
	local id = TexIds[tex]
	if not id then
		return
	end
	local t = Instance.new("Texture")
	t.Name = "SkinTex"
	t.Texture = "rbxassetid://" .. tostring(id)
	t.Face = face
	t.StudsPerTileU = studs
	t.StudsPerTileV = studs
	t.Parent = part
end

-- The lift's round top. A Texture on a cylinder's end face draws on the
-- whole square (its corners would hang off the lift), so the sheet goes on a
-- SurfaceGui, once across the top, in an image clipped to a circle by a UICorner. (The
-- lift is a cylinder along X turned upright: its top is the Right face.)
local function disc(lift: BasePart, tex: string)
	local id = TexIds[tex]
	if not id then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "SkinDisc"
	gui.Face = Enum.NormalId.Right
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 40
	gui.Adornee = lift
	local img = Instance.new("ImageLabel")
	img.Name = "Disc"
	img.Image = "rbxassetid://" .. tostring(id)
	img.BackgroundTransparency = 1
	img.Size = UDim2.fromScale(1, 1)
	img.ScaleType = Enum.ScaleType.Stretch
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = img
	img.Parent = gui
	gui.Parent = lift
end

-- Dresses a podium folder (ChamberBuilder's PodiumN) in a skin. An unknown
-- id, nil or the starter leave the podium as built. Marks the folder with
-- its skin (attribute Skin) for the clients' signature effects.
function PodiumLooks.apply(folder: Instance, id: string?)
	local look = if id then PodiumLooks.Looks[id] else nil
	folder:SetAttribute("Skin", if look then id else PodiumLooks.Default)
	if not look then
		return
	end
	for _, d in folder:GetDescendants() do
		if (d:IsA("Texture") or d:IsA("SurfaceGui")) and (d.Name == "SkinTex" or d.Name == "SkinDisc") then
			d:Destroy()
		end
	end
	local body = folder:FindFirstChild("Body") :: BasePart?
	local top = folder:FindFirstChild("Top") :: BasePart?
	local frame = folder:FindFirstChild("Frame") :: BasePart?
	local lift = folder:FindFirstChild("Lift") :: BasePart?
	if body then
		body.Color = look.body
		body.Material = look.material or Enum.Material.SmoothPlastic
		body.Reflectance = look.reflectance or 0
		if look.tex then
			for _, face in SIDES do
				texture(body, look.tex, face, 3.2)
			end
		end
	end
	if top then
		top.Color = look.top
		top.Material = look.topMaterial or Enum.Material.SmoothPlastic
		top.Reflectance = look.reflectance or 0
	end
	if frame then
		frame.Color = look.frame
		frame.Material = look.frameMaterial or Enum.Material.SmoothPlastic
	end
	if lift then
		lift.Color = look.lift
		lift.Reflectance = (look.reflectance or 0) * 0.6
		if look.tex then
			disc(lift, look.tex)
		end
	end
end

return PodiumLooks
