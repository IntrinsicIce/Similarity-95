-- Client boot for Hit 95!: the HUD, world text and cameras.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Hud = require(script:WaitForChild("Hud"))
local WorldArt = require(script:WaitForChild("WorldArt"))
local CameraRig = require(script:WaitForChild("CameraRig"))
local CoreFx = require(script:WaitForChild("CoreFx"))

local player = Players.LocalPlayer
local lastPhase = ""

-- Roblox's player list would cover the scoreboard (handoff 8.2).
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

Hud.init()

task.spawn(function()
	local atrium = workspace:WaitForChild("Atrium", 30)
	if atrium then
		WorldArt.lobby(atrium)
	end
end)

Hud.on(function(e, d)
	if e == "lobbyTables" then
		WorldArt.updateSigns(d)
	elseif e == "chamber" then
		WorldArt.chamber(d.info)
		CameraRig.chamber(d.info, d.you)
		if d.info.model then
			CoreFx.attach(d.info.model)
		end
	elseif e == "state" then
		CameraRig.setState(d)
		WorldArt.updateDisplay(d)
		if d.phase == "turnIntro" or d.phase == "pick" or d.phase == "practice" and lastPhase ~= "practice" then
			CoreFx.reset()
		end
		lastPhase = d.phase
	elseif e == "clue" or e == "practiceScore" then
		-- the Core spins up, then the score lands on it and the billboard
		CoreFx.clue(d.score)
		task.delay(CoreFx.SpinUp, function()
			WorldArt.clue(d.word, d.score)
			CameraRig.punch()
		end)
	elseif e == "stage" then
		CoreFx.reset()
	elseif e == "lobby" then
		CoreFx.detach()
		WorldArt.clearChamber()
		CameraRig.lobby()
	end
end)

local timerTick = 0
RunService.RenderStepped:Connect(function(dt)
	CoreFx.step(dt)
	if Hud.state().phase == "lobby" then
		WorldArt.stepLobby(dt)
	end
	timerTick += dt
	if timerTick >= 0.25 then
		timerTick = 0
		local st = Hud.state()
		WorldArt.updateTimer(st.timer, st.timerMax)
	end
end)

-- Which pad am I standing on (for the PLAY button and the host's mode).
RunService.Heartbeat:Connect(function()
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	local atrium = workspace:FindFirstChild("Atrium")
	if not root or not atrium or Hud.state().phase ~= "lobby" then
		Hud.setPad(nil)
		return
	end
	local found = nil
	local hall = atrium:FindFirstChild("Hall")
	if hall then
		for _, pad in hall:GetChildren() do
			if pad:IsA("BasePart") and string.match(pad.Name, "^Pad%d+$") then
				local rel = pad.CFrame:PointToObjectSpace(root.Position)
				-- the pad is a cylinder on its side: its axis is local X
				if math.abs(rel.X) < 6 and Vector2.new(rel.Y, rel.Z).Magnitude <= 6 then
					found = pad:GetAttribute("Pad")
				end
			end
		end
	end
	Hud.setPad(found)
end)
