--!strict
-- Scripted cameras in the chamber (build prompt 10.4): the setter looks over
-- their own shoulder at the Core; guessers see the raised setter and the
-- Core from their podium; a calm wide shot while guessing; a sweep at the
-- results. A gentle sway; each score gets a short push toward the Core. The
-- player's own avatar is hidden when the camera sits near their head.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: any)

local CameraRig = {}

local player = Players.LocalPlayer
local info: any = nil
local myKey = 0
local state: any = {}
local active = false
local push = 0
local conn: RBXScriptConnection? = nil

local function podiumOf(key: number): any
	if not info then
		return nil
	end
	for _, p in info.podiums do
		if p.key == key then
			return p
		end
	end
	return nil
end

local function hideSelf(cam: Camera)
	local ch = player.Character
	local head = ch and ch:FindFirstChild("Head") :: BasePart?
	if not ch or not head then
		return
	end
	local near = (cam.CFrame.Position - head.Position).Magnitude < 4
	for _, d in ch:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = if near then 1 else 0
		end
	end
end

local function target(): CFrame?
	if not info then
		return nil
	end
	local core = info.core :: Vector3
	local origin = info.origin :: Vector3
	local phase = state.phase
	local t = os.clock()
	local sway = Vector3.new(math.sin(t * 0.35) * 0.6, math.sin(t * 0.5) * 0.3, 0)
	if phase == "guess" or phase == "results" or phase == "lots" or phase == "intro" or myKey == 0 then
		-- Calm wide shot from the gallery.
		local a = t * (if phase == "intro" or phase == "results" then 0.08 else 0.02)
		local pos = origin + Vector3.new(math.cos(a) * 36, 26, math.sin(a) * 36)
		return CFrame.lookAt(pos + sway, core - Vector3.new(0, 6, 0))
	end
	local me = podiumOf(myKey)
	if not me then
		return nil
	end
	local stand = me.stand :: CFrame
	local setterKey = state.turn and state.turn.setter or nil
	local rise = if setterKey == myKey then Config.Chamber.SetterRise else 0
	if setterKey == myKey then
		-- Over the setter's shoulder at the Core.
		local eye = stand.Position + Vector3.new(0, 7 + rise, 0) + stand.LookVector * -4 + stand.RightVector * 2
		local look = core:Lerp(eye, push * 0.25)
		return CFrame.lookAt(eye + sway, look)
	end
	-- A guesser: the raised setter and the Core from their podium.
	local eye = stand.Position + Vector3.new(0, 6.2, 0) + stand.LookVector * -2.5
	local focus = core
	local sp = setterKey and podiumOf(setterKey)
	if sp then
		local setterHead = (sp.stand :: CFrame).Position + Vector3.new(0, Config.Chamber.SetterRise + 4.5, 0)
		focus = setterHead:Lerp(core + Vector3.new(0, 2.5, 0), 0.5)
	end
	eye = eye:Lerp(core, push * 0.06)
	return CFrame.lookAt(eye + sway, focus)
end

function CameraRig.chamber(newInfo: any, key: number)
	info = newInfo
	myKey = key
	active = true
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Scriptable
	if conn then
		conn:Disconnect()
	end
	conn = RunService.RenderStepped:Connect(function(dt)
		if not active then
			return
		end
		push = math.max(0, push - dt * 1.5)
		local cf = target()
		if cf then
			cam.CFrame = cam.CFrame:Lerp(cf, math.min(1, dt * 4))
		end
		hideSelf(cam)
	end)
end

function CameraRig.setState(s: any)
	state = s
end

-- A short push toward the Core on each score.
function CameraRig.punch()
	push = 1
end

function CameraRig.lobby()
	active = false
	info = nil
	if conn then
		conn:Disconnect()
		conn = nil
	end
	local cam = workspace.CurrentCamera
	cam.CameraType = Enum.CameraType.Custom
	local ch = player.Character
	if ch then
		for _, d in ch:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = 0
			end
		end
		local hum = ch:FindFirstChildOfClass("Humanoid")
		if hum then
			cam.CameraSubject = hum
		end
	end
end

return CameraRig
