--!strict
-- The aura preview (owner, 13 Dec: "can you have a preview of the auras like
-- in the previous delivery game? ... from all my games from now on, i want a
-- preview of the aura"). While the AURAS tab is open the camera cuts to the
-- preview stage (LobbyBuilder.previewStage: a starfield ring far from
-- everything) and a local copy of your own avatar stands there wearing the
-- aura you tapped, full size, owned or not. Only you see it. ViewportFrames
-- can't draw particles, which is why it's a real stage. FLARE plays the
-- aura's flare on it; VIEW circles the camera round you. Closing gives the
-- camera back. (Code from Delivery Chaos's AuraStage; the stage is new.)
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: any)
local Auras = require(script.Parent:WaitForChild("Auras") :: any)

local AuraStage = {}

local A = Config.AuraStage
AuraStage.Stage = Vector3.new(A.X, A.Y, A.Z)
-- Back and looking up a little: you stand low on the screen, above the roll
-- buttons, with the space over your head and either side left for the aura.
AuraStage.CameraOffset = Vector3.new(0, 4.8, -16)
AuraStage.LookOffset = Vector3.new(0, 6.4, 0)
AuraStage.orbiting = false -- VIEW: the camera circles you slowly
AuraStage.OrbitSpeed = 0.35 -- radians a second
AuraStage.angle = 0
AuraStage.active = false
AuraStage.clone = nil :: Model?
AuraStage.auraId = nil :: string?
AuraStage.lastError = nil :: string?

local savedType: Enum.CameraType? = nil
local savedCF: CFrame? = nil

-- A plain stand-in if your avatar can't be copied (blocks named like R15).
local function mannequin(): Model
	local m = Instance.new("Model")
	m.Name = "PreviewMannequin"
	local function p(name: string, size: Vector3, offset: Vector3, colour: Color3)
		local part = Instance.new("Part")
		part.Name = name
		part.Anchored = true
		part.CanCollide = false
		part.Size = size
		part.Color = colour
		part.CFrame = CFrame.new(offset)
		part.Parent = m
		return part
	end
	local skin = Color3.fromRGB(255, 214, 170)
	p("UpperTorso", Vector3.new(2, 1.6, 1), Vector3.new(0, 3.4, 0), Color3.fromRGB(255, 79, 168))
	p("LowerTorso", Vector3.new(2, 0.6, 1), Vector3.new(0, 2.3, 0), Color3.fromRGB(106, 52, 224))
	p("Head", Vector3.new(1.2, 1.2, 1.2), Vector3.new(0, 4.8, 0), skin)
	p("LeftUpperArm", Vector3.new(1, 2, 1), Vector3.new(-1.5, 3.3, 0), skin)
	p("RightUpperArm", Vector3.new(1, 2, 1), Vector3.new(1.5, 3.3, 0), skin)
	p("LeftUpperLeg", Vector3.new(1, 2, 1), Vector3.new(-0.5, 1, 0), Color3.fromRGB(40, 30, 90))
	p("RightUpperLeg", Vector3.new(1, 2, 1), Vector3.new(0.5, 1, 0), Color3.fromRGB(40, 30, 90))
	local root = p("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), Color3.new(1, 1, 1))
	root.Transparency = 1
	m.PrimaryPart = root
	return m
end

local function copyAvatar(): Model
	local player = Players.LocalPlayer
	local char = player and player.Character
	if char and char:FindFirstChild("HumanoidRootPart") then
		local ok, copy = pcall(function()
			local was = char.Archivable
			char.Archivable = true
			local c = char:Clone()
			char.Archivable = was
			return c
		end)
		if ok and copy then
			-- its own aura goes (it wears the one being previewed): the rig's
			-- folder and any emitter, beam, trail or light it hung on the body
			for _, d in copy:GetChildren() do
				if string.sub(d.Name, 1, 5) == "Aura_" then
					d:Destroy()
				end
			end
			for _, d in copy:GetDescendants() do
				if
					d:IsA("Script")
					or d:IsA("LocalScript")
					or d:IsA("Sound")
					or d:IsA("BillboardGui")
					or d:IsA("ParticleEmitter")
					or d:IsA("Beam")
					or d:IsA("Trail")
					or d:IsA("Light")
				then
					d:Destroy()
				elseif d:IsA("BasePart") then
					d.Anchored = true
					d.CanCollide = false
					d.CanQuery = false
					d.LocalTransparencyModifier = 0
				end
			end
			copy:SetAttribute("Aura", nil)
			copy:SetAttribute("AuraVariant", nil)
			copy.Name = "PreviewAvatar"
			return copy
		end
	end
	return mannequin()
end

local function place(model: Model)
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	local feet = 3
	local hum = model:FindFirstChildOfClass("Humanoid")
	if root and hum then
		feet = hum.HipHeight + root.Size.Y / 2
	end
	local at = AuraStage.Stage + Vector3.new(0, feet, 0)
	model:PivotTo(CFrame.lookAt(at, at - Vector3.new(0, 0, 1))) -- facing the camera
end

function AuraStage.cameraAt(angle: number): CFrame
	local offset = CFrame.Angles(0, angle, 0) * AuraStage.CameraOffset
	return CFrame.lookAt(AuraStage.Stage + offset, AuraStage.Stage + AuraStage.LookOffset)
end

-- Show the stage with this aura on your copy.
function AuraStage.show(auraId: string)
	local ok, err = pcall(function()
		local cam = workspace.CurrentCamera
		if not AuraStage.active then
			AuraStage.active = true
			AuraStage.angle = 0
			if cam then
				savedType = cam.CameraType
				savedCF = cam.CFrame
				cam.CameraType = Enum.CameraType.Scriptable
			end
		end
		if cam then
			cam.CFrame = AuraStage.cameraAt(AuraStage.angle)
		end
		if not AuraStage.clone or not (AuraStage.clone :: Model).Parent then
			local c = copyAvatar()
			c.Parent = workspace
			place(c)
			AuraStage.clone = c
		end
		AuraStage.auraId = auraId
		local c = AuraStage.clone :: Model
		c:SetAttribute("Aura", auraId)
		Auras.watch(c)
	end)
	if not ok then
		AuraStage.lastError = tostring(err)
		warn("[AuraStage] " .. tostring(err))
	end
end

-- Each frame: in VIEW the camera circles you; otherwise it eases back to the
-- front. (The camera is set every frame while the stage is up, so nothing
-- else can pull it away.)
function AuraStage.update(dt: number)
	if not AuraStage.active then
		return
	end
	if AuraStage.orbiting then
		AuraStage.angle = (AuraStage.angle + dt * AuraStage.OrbitSpeed) % (math.pi * 2)
	elseif AuraStage.angle ~= 0 then
		local a = AuraStage.angle
		if a > math.pi then
			a -= math.pi * 2 -- (the short way back round)
		end
		a *= math.max(0, 1 - dt * 6)
		AuraStage.angle = if math.abs(a) < 0.002 then 0 else a % (math.pi * 2)
	end
	local cam = workspace.CurrentCamera
	if cam then
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = AuraStage.cameraAt(AuraStage.angle)
	end
end

-- The aura's own staged flare, on the preview.
function AuraStage.flare(): boolean
	if AuraStage.clone and AuraStage.active then
		return Auras.flare(AuraStage.clone)
	end
	return false
end

function AuraStage.setOrbit(on: boolean)
	AuraStage.orbiting = on
end

function AuraStage.hide()
	if not AuraStage.active then
		return
	end
	AuraStage.active = false
	AuraStage.orbiting = false
	AuraStage.auraId = nil
	if AuraStage.clone then
		Auras.remove(AuraStage.clone)
		AuraStage.clone:Destroy()
		AuraStage.clone = nil
	end
	local cam = workspace.CurrentCamera
	if cam then
		cam.CameraType = savedType or Enum.CameraType.Custom
		if savedCF and cam.CameraType == Enum.CameraType.Scriptable then
			cam.CFrame = savedCF
		end
	end
end

return AuraStage
