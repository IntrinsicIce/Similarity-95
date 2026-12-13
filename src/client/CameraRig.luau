--!strict
-- Scripted cameras in the chamber (build prompt 10.4): a crane shot for the
-- intro; the setter looks over their own shoulder at the Core; guessers see
-- the raised setter and the Core from their podium; a calm wide shot while
-- guessing; a sweep from lectern to lectern at the reveal; the Core and the
-- ring display at the turn's end; a low orbit at the results so the lifts
-- read. A gentle sway; each score gets a short push toward the Core. The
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
local flareUntil = 0
local shakeLeft, shakeTime, shakeStrength = 0, 0, 0
CameraRig.ShakeScale = 1 -- 0.25 with "reduce camera shake"

-- A short shake (SO CLOSE, the 95% jackpot), only on this screen.
function CameraRig.shake(strength: number, seconds: number?)
	shakeStrength = strength * CameraRig.ShakeScale
	shakeTime = seconds or 0.4
	shakeLeft = shakeTime
end

-- Swoops out to a front-3/4 hero shot of your own podium so you can enjoy
-- your own aura FLARE in full glory during a match, then glides back!
function CameraRig.flareShowcase(seconds: number?)
	if not active then
		return
	end
	flareUntil = math.max(flareUntil, os.clock() + (seconds or 2.8))
end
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
	local near = (cam.CFrame.Position - head.Position).Magnitude < 6.5
	for _, d in ch:GetDescendants() do
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = if near then 1 else 0
		end
	end
end

local phaseStart = 0
local lastPhase = ""

-- Where the camera wants to be for the phase, and who's in the shot.
local function target(): CFrame?
	if not info then
		return nil
	end
	local core = info.core :: Vector3
	local origin = info.origin :: Vector3
	local phase = state.phase
	local t = os.clock()
	local since = t - phaseStart
	local sway = Vector3.new(math.sin(t * 0.35) * 0.6, math.sin(t * 0.5) * 0.3, 0)
	local floorY = origin.Y
	if phase == "intro" then
		-- A crane shot round the gallery that comes down and ends on the Core.
		local k = math.clamp(since / 7, 0, 1)
		local ease = 1 - (1 - k) ^ 3
		local a = math.rad(200) + ease * math.rad(150)
		local r = 38 - ease * 6
		local pos = origin + Vector3.new(math.cos(a) * r, 34 - ease * 12, math.sin(a) * r)
		return CFrame.lookAt(pos + sway, core:Lerp(origin + Vector3.new(0, 8, 0), 0.4 * (1 - ease)))
	elseif phase == "reveal" then
		-- A sweep from the Core to each lectern in turn as answers flip.
		local pods = info.podiums
		local n = math.max(1, #pods)
		local per = 1.2
		local i = math.clamp(math.floor(since / per), 0, n - 1) + 1
		local nexti = math.min(n, i + 1)
		local f = math.clamp((since / per) % 1 * 1.6 - 0.6, 0, 1)
		local function head(p): Vector3
			return (p.stand :: CFrame).Position + Vector3.new(0, 4.5, 0)
		end
		local look = head(pods[i]):Lerp(head(pods[nexti]), f)
		local pos = core - Vector3.new(0, 7, 0) + (look - core).Unit * 6
		return CFrame.lookAt(pos + sway * 0.5, look)
	elseif phase == "turnEnd" then
		-- The word on the ring display, the Core in front of it.
		local a = since * 0.05
		local pos = origin + Vector3.new(math.cos(a) * 14, 6, math.sin(a) * 14)
		return CFrame.lookAt(pos + sway, core + Vector3.new(0, 9, 0))
	elseif phase == "results" then
		-- Low and slow so the lifts rising by placement read.
		local a = since * 0.07
		local pos = origin + Vector3.new(math.cos(a) * 34, 12, math.sin(a) * 34)
		return CFrame.lookAt(pos + sway, origin + Vector3.new(0, 7, 0))
	elseif phase == "guess" or phase == "lots" or myKey == 0 then
		-- Calm wide shot from the gallery (the HUD's clue list is the focus).
		local a = t * 0.02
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
	-- Cinematic front-3/4 pullback while your own FLARE is playing (> 10 studs away so full aura shows!)
	if t < flareUntil then
		local center = stand.Position + Vector3.new(0, 4.2 + rise, 0)
		local eye = center + stand.LookVector * 14.5 + stand.RightVector * 4.5 + Vector3.new(0, 3.2, 0)
		return CFrame.lookAt(eye + sway * 0.4, center + Vector3.new(0, 1.0, 0))
	end
	if setterKey == myKey then
		-- Perched cleanly over the setter's lectern looking straight at the Core (clear of back auras!).
		local eye = stand.Position + Vector3.new(0, 6.2 + rise, 0) + stand.LookVector * 1.6 + stand.RightVector * 0.4
		local look = core:Lerp(eye, push * 0.25)
		return CFrame.lookAt(eye + sway, look)
	end
	-- A guesser: perched cleanly over the front of their lectern (avatar & back aura stay behind the lens!).
	local eye = stand.Position + Vector3.new(0, 5.8, 0) + stand.LookVector * 1.4
	local focus = core
	local sp = setterKey and podiumOf(setterKey)
	if sp then
		local setterHead = (sp.stand :: CFrame).Position + Vector3.new(0, Config.Chamber.SetterRise + 4.5, 0)
		focus = setterHead:Lerp(core + Vector3.new(0, 2.5, 0), 0.5)
	end
	eye = eye:Lerp(core, push * 0.06)
	local _ = floorY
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
		if shakeLeft > 0 then
			shakeLeft = math.max(0, shakeLeft - dt)
			local k = shakeStrength * (shakeLeft / shakeTime)
			local t = os.clock() * 40
			cam.CFrame = cam.CFrame * CFrame.Angles(math.sin(t) * k * 0.02, math.cos(t * 1.3) * k * 0.02, 0)
				+ Vector3.new(math.sin(t * 0.9) * k * 0.3, math.cos(t * 1.1) * k * 0.3, 0)
		end
		hideSelf(cam)
	end)
end

function CameraRig.setState(s: any)
	state = s
	if s.phase ~= lastPhase then
		lastPhase = s.phase
		phaseStart = os.clock()
	end
end

-- A short push toward the Core on each score.
function CameraRig.punch()
	push = 1
end

function CameraRig.lobby()
	active = false
	flareUntil = 0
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
