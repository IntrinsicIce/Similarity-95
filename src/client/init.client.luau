-- Client boot for Hit 95!: the HUD, world text and cameras.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Hud = require(script:WaitForChild("Hud"))
local WorldArt = require(script:WaitForChild("WorldArt"))
local CameraRig = require(script:WaitForChild("CameraRig"))
local CoreFx = require(script:WaitForChild("CoreFx"))
local Payoffs = require(script:WaitForChild("Payoffs"))
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config") :: any)

local player = Players.LocalPlayer
local lastPhase = ""

-- Roblox's player list would cover the scoreboard (handoff 8.2).
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
end)

Hud.init()
do
	-- the payoffs draw on their own layer above the HUD
	local layer = Instance.new("ScreenGui")
	layer.Name = "Hit95Payoffs"
	layer.ResetOnSpawn = false
	layer.IgnoreGuiInset = true
	layer.DisplayOrder = 10
	layer.Parent = player:WaitForChild("PlayerGui")
	Payoffs.attach(layer)
end
local chamberInfo: any = nil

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
		chamberInfo = d.info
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
		-- the word flies from the setter's lectern into the Core, which spins
		-- up; then the score lands on it, the billboard and the HUD together
		CoreFx.clue(d.score)
		if e == "clue" and chamberInfo and chamberInfo.model then
			local st = Hud.state()
			local setter = st.turn and st.turn.setter
			for _, p in chamberInfo.podiums do
				if p.key == setter then
					local from = (p.stand :: CFrame).Position + Vector3.new(0, Config.Chamber.SetterRise + 4, 0)
					Payoffs.flyWord(chamberInfo.model, d.word, from, chamberInfo.core)
				end
			end
		end
		task.delay(CoreFx.SpinUp, function()
			WorldArt.clue(d.word, d.score)
			CameraRig.punch()
			if d.score >= Config.Scale.Pass then
				Payoffs.flash(Color3.fromRGB(255, 226, 120), 0.6)
				Payoffs.confetti(Config.Feel.ConfettiJackpot)
				CameraRig.shake(Config.Feel.JackpotShake, 0.5)
			elseif d.score >= 90 then
				CameraRig.shake(Config.Feel.SoCloseShake, 0.4)
			end
		end)
	elseif e == "corePick" then
		CoreFx.corePick()
	elseif e == "reveal" then
		if chamberInfo and chamberInfo.model then
			Payoffs.revealCards(chamberInfo.model, d.results, chamberInfo.podiums, d.guessPoints)
		end
		if d.anyCorrect then
			task.delay(0.6, function()
				Payoffs.flash(Color3.fromRGB(120, 255, 170), 0.35)
			end)
		end
	elseif e == "results" then
		Payoffs.confetti(Config.Feel.ConfettiResults)
	elseif e == "stage" then
		CoreFx.reset()
	elseif e == "lobby" then
		chamberInfo = nil
		Payoffs.clear()
		CoreFx.detach()
		WorldArt.clearChamber()
		CameraRig.lobby()
	end
end)

local timerTick = 0
RunService.RenderStepped:Connect(function(dt)
	CoreFx.step(dt)
	Payoffs.step(dt)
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
