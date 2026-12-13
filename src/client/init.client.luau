-- Client boot for Hit 95!: the HUD, world text and cameras.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local StarterGui = game:GetService("StarterGui")

local Hud = require(script:WaitForChild("Hud"))
local WorldArt = require(script:WaitForChild("WorldArt"))
local PadFx = require(script:WaitForChild("PadFx"))
local SculptureFx = require(script:WaitForChild("SculptureFx"))
local CameraRig = require(script:WaitForChild("CameraRig"))
local CoreFx = require(script:WaitForChild("CoreFx"))
local Payoffs = require(script:WaitForChild("Payoffs"))
local Sfx = require(script:WaitForChild("Sfx"))
local Music = require(script:WaitForChild("Music"))
local Kit = require(script:WaitForChild("Kit"))
local Collection = require(script:WaitForChild("Collection"))
local QuestBoard = require(script:WaitForChild("QuestBoard"))
local BookBoard = require(script:WaitForChild("BookBoard"))
local Auras = require(script:WaitForChild("Auras"))
local AuraStage = require(script:WaitForChild("AuraStage"))
local PodiumFx = require(script:WaitForChild("PodiumFx"))
local ClueStyles = require(script:WaitForChild("ClueStyles"))
local Store = require(script:WaitForChild("Store"))
local ScoreGuide = require(script:WaitForChild("ScoreGuide"))
local DailyPanel = require(script:WaitForChild("DailyPanel"))
local TutorialCard = require(script:WaitForChild("TutorialCard"))
local AdminPanel = require(script:WaitForChild("AdminPanel"))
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
local MusicTracks = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MusicTracks") :: any)
local Net = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Net") :: any)

-- Sound: our own effects through one hook, the music by the moment.
Sfx.preload()
Kit.sound = Sfx.play
Payoffs.sound = Sfx.play
Hud.onSettings(function(s)
	Sfx.enabled = s.sfx
	Music.setEnabled(s.music)
	CameraRig.ShakeScale = if s.shake then 1 else 0.25
end)
local function onData(view: any)
	if type(view) ~= "table" then
		return
	end
	Hud.setWallet(view.coins or 0, view.gems or 0)
	Collection.setData(view)
	QuestBoard.setData(view)
	BookBoard.setData(view)
	Store.setData(view)
	TutorialCard.setData(view)
	Hud.tutorialReward = view.tutorialReward or 0
	AdminPanel.setAdmin(view.isAdmin == true)
	Hud.setAdmin(view.isAdmin == true)
	Hud.setQuestBadge(QuestBoard.waiting())
	-- first launch: the tutorial offer comes first (the gifts wait for it)
	if not TutorialCard.shown and TutorialCard.shouldOffer(view) and Hud.state().phase == "lobby" then
		TutorialCard.shown = true
		task.spawn(function()
			local cam = workspace.CurrentCamera
			local waited = 0
			while cam and cam.ViewportSize.X < 320 and waited < 10 do
				waited += task.wait(0.2)
			end
			if Hud.state().phase == "lobby" then
				TutorialCard.offer()
			end
		end)
		return
	end
	-- a gift waiting opens the board by itself, once, in the lobby
	if
		not QuestBoard.autoOpened
		and not TutorialCard.isOpen()
		and QuestBoard.giftWaiting()
		and Hud.state().phase == "lobby"
	then
		QuestBoard.autoOpened = true
		task.spawn(function()
			-- wait for the window to settle (start-up can report a tiny screen)
			local cam = workspace.CurrentCamera
			local waited = 0
			while cam and cam.ViewportSize.X < 320 and waited < 10 do
				waited += task.wait(0.2)
			end
			if Hud.state().phase == "lobby" then
				QuestBoard.open()
			end
		end)
	end
end
task.spawn(function()
	local r = Net.invoke("data.get")
	if r and r.ok and r.data then
		Hud.loadSettings(r.data.settings)
		onData(r.data)
	end
end)
Net.on("data", onData)
-- FLARE: someone's aura flares for everyone (the server kept the cooldown);
-- if it's your own flare during a match, swoop the camera out to show it off!
Net.on("aura.flare", function(d)
	local p = type(d) == "table" and Players:GetPlayerByUserId(d.userId)
	if p and p.Character then
		if p == player then
			CameraRig.flareShowcase(2.8)
		end
		Auras.flare(p.Character)
	end
end)
-- the lobby's leaderboards (all-time wins)
-- short server messages ("toast")
Net.on("toast", function(d)
	if type(d) == "table" and type(d.text) == "string" then
		Hud.message(string.upper(d.text))
	end
end)
Net.on("board", function(d)
	if type(d) == "table" then
		WorldArt.updateBoard(d.id, d.rows or {})
	end
end)
Music.want("lobby")
local lastRound = 0
local drumroll: Sound? = nil

task.spawn(function()
	local atrium = workspace:WaitForChild("Atrium", 30)
	if atrium then
		WorldArt.lobby(atrium)
		PadFx.attach(atrium)
		SculptureFx.attach(atrium)
		-- the aura stands (the versions for the owner's pick)
		local stands = atrium:FindFirstChild("AuraStands")
		if stands then
			for _, m in stands:GetChildren() do
				if m:IsA("Model") and m:GetAttribute("Aura") then
					Auras.watch(m)
				end
			end
		end
	end
end)

-- Everyone's aura (the server sets the character's Aura attribute).
local function watchPlayer(p: Player)
	if p.Character then
		Auras.watch(p.Character)
	end
	p.CharacterAdded:Connect(function(c)
		Auras.watch(c)
	end)
end
for _, p in Players:GetPlayers() do
	watchPlayer(p)
end
Players.PlayerAdded:Connect(watchPlayer)

TutorialCard.onRules = Hud.showRules
-- the "?" beside SETTINGS: HOW SCORES WORK
Hud.onGuide = ScoreGuide.toggle
-- ADMIN (and P): the owner's panel
Hud.onAdmin = AdminPanel.toggle
AdminPanel.onConfetti = function()
	Payoffs.confetti(Config.Feel.ConfettiJackpot)
end
AdminPanel.init()
TutorialCard.onMessage = Hud.message
Net.on("tutorial.done", function(d)
	local coins = type(d) == "table" and d.coins or 0
	Hud.banner(
		"TUTORIAL DONE!",
		if coins > 0 then string.format("+%d COINS · NOW FIND A REAL TABLE", coins) else "NOW FIND A REAL TABLE",
		5
	)
end)

-- the lobby's kiosks open their screens
WorldArt.onKiosk = function(kiosk: string)
	if Hud.state().phase ~= "lobby" then
		return
	end
	if kiosk == "DailyWord" then
		DailyPanel.open()
	elseif kiosk == "Store" then
		Store.open()
	elseif kiosk == "WordBook" then
		BookBoard.open()
	elseif kiosk == "Crates" then
		Collection.open("Aura")
	elseif kiosk == "CoreLab" then
		Hud.openLab()
	elseif kiosk == "Rules" then
		TutorialCard.replay()
	end
end

-- the lobby HUD steps aside while the collection is open (the AURAS tab
-- shows your avatar on the preview stage behind the screen)
Collection.onOpen(function()
	Hud.setCovered(true)
end)
Collection.onClose(function()
	Hud.setCovered(false)
end)

WorldArt.onShowcase = function(id: string)
	if Hud.state().phase == "lobby" then
		Collection.openAura(id)
	end
end
Collection.onGetGems = function()
	Store.open()
end

Hud.on(function(e, d)
	if e == "openCollection" then
		Collection.open(d)
	elseif e == "openQuests" then
		QuestBoard.open()
	elseif e == "openBook" then
		BookBoard.open()
	elseif e == "openStore" then
		Store.open()
	elseif e == "openDaily" then
		DailyPanel.open()
	elseif e == "lobbyTables" then
		WorldArt.updateSigns(d)
		PadFx.update(d)
	elseif e == "chamber" then
		chamberInfo = d.info
		-- taken to a game: put the collection (and the aura stage's camera) away
		if Collection.isOpen() then
			Collection.close()
		end
		WorldArt.chamber(d.info)
		CameraRig.chamber(d.info, d.you)
		if d.info.model then
			CoreFx.attach(d.info.model)
		end
		PodiumFx.attach(d.info.podiums or {})
	elseif e == "state" then
		CameraRig.setState(d)
		WorldArt.updateDisplay(d)
		if d.phase == "turnIntro" or d.phase == "pick" or d.phase == "practice" and lastPhase ~= "practice" then
			CoreFx.reset()
		end
		if d.phase ~= lastPhase then
			Music.want(MusicTracks.ForPhase[d.phase] or "practice")
			if d.phase == "lots" then
				Sfx.play("lots")
			elseif d.phase == "turnIntro" then
				Sfx.play("lift")
			elseif d.phase == "reveal" and drumroll then
				drumroll:Stop()
			end
			if d.phase == "guess" then
				-- the drumroll builds under the last seconds of guessing
				task.delay(math.max(0, (d.timer or 0) - 1.6), function()
					if lastPhase == "guess" then
						drumroll = drumroll or Sfx.loop("drumroll")
						if drumroll then
							drumroll.Volume = Sfx.Volumes.drumroll
							drumroll:Play()
							task.delay(2.4, function()
								if drumroll then
									drumroll:Stop()
								end
							end)
						end
					end
				end)
			end
		end
		if (d.round or 0) == 2 and lastRound == 1 then
			Sfx.play("round2")
		end
		lastRound = d.round or 0
		if d.phase ~= lastPhase and not WorldArt.ScorePhases[d.phase] then
			WorldArt.clearScore()
		end
		lastPhase = d.phase
	elseif e == "clue" or e == "practiceScore" then
		-- the word flies from the setter's lectern into the Core, which spins
		-- up; then the score lands on it, the billboard and the HUD together
		CoreFx.clue(d.score)
		Sfx.play("spinup")
		if e == "clue" then
			Sfx.play("whoosh")
		end
		local setterPod = nil
		if e == "clue" and chamberInfo and chamberInfo.model then
			local st = Hud.state()
			local setter = st.turn and st.turn.setter
			for _, p in chamberInfo.podiums do
				if p.key == setter then
					setterPod = p
					local from = (p.stand :: CFrame).Position + Vector3.new(0, Config.Chamber.SetterRise + 4, 0)
					Payoffs.flyWord(chamberInfo.model, d.word, from, chamberInfo.core)
					-- the setter's clue style rides along
					ClueStyles.fly(p.clueStyle, chamberInfo.model, from, chamberInfo.core)
				end
			end
		end
		local info = chamberInfo
		task.delay(CoreFx.SpinUp, function()
			if setterPod and info and info.model and info.model.Parent then
				ClueStyles.burst(setterPod.clueStyle, info.model, info.core)
				PodiumFx.scored(setterPod.key, d.score)
				if d.score >= Config.Scale.Pass then
					-- a 95% hit: the setter's aura flares
					local who = Players:GetPlayerByUserId(setterPod.key)
					if who and who.Character then
						Auras.flare(who.Character)
					end
				end
			end
			WorldArt.clue(d.word, d.score)
			CameraRig.punch()
			-- the score's bell rings higher the higher the score
			Sfx.play("score", { pitch = 0.7 + math.clamp(d.score, 0, 100) / 100 * 0.75 })
			if d.score >= Config.Scale.Pass then
				Sfx.play("jackpot")
				Payoffs.flash(Color3.fromRGB(255, 226, 120), 0.6)
				Payoffs.confetti(Config.Feel.ConfettiJackpot)
				CameraRig.shake(Config.Feel.JackpotShake, 0.5)
			elseif d.score >= 90 then
				Sfx.play("soclose")
				CameraRig.shake(Config.Feel.SoCloseShake, 0.4)
			end
		end)
	elseif e == "corePick" then
		CoreFx.corePick()
		Sfx.play("corepick")
	elseif e == "locked" then
		Sfx.play("lockin")
	elseif e == "envelope" then
		Sfx.play("envelope")
	elseif e == "reveal" then
		if chamberInfo and chamberInfo.model then
			Payoffs.revealCards(chamberInfo.model, d.results, chamberInfo.podiums, d.guessPoints)
		end
		if d.anyCorrect then
			task.delay(0.6, function()
				Payoffs.flash(Color3.fromRGB(120, 255, 170), 0.35)
			end)
		end
		-- big moments flare the player's aura: each correct answer as its
		-- card flips, or the setter's when nobody cracked the word
		local function flareFor(key, delay)
			task.delay(delay, function()
				local who = typeof(key) == "number" and key > 0 and Players:GetPlayerByUserId(key) or nil
				if who and who.Character then
					Auras.flare(who.Character)
				end
			end)
		end
		for i, r in d.results or {} do
			if r.correct then
				flareFor(r.key, 0.6 + (i - 1) * Payoffs.CardGap)
			end
		end
		if not d.anyCorrect then
			local st = Hud.state()
			if st.turn and st.turn.setter then
				flareFor(st.turn.setter, 0.8)
			end
		end
	elseif e == "results" then
		Payoffs.confetti(Config.Feel.ConfettiResults)
		Sfx.play("fanfare")
	elseif e == "stage" then
		CoreFx.reset()
		Sfx.play("stage")
	elseif e == "lobby" then
		chamberInfo = nil
		Music.want("lobby")
		Music.setIntensity(1)
		Payoffs.clear()
		ClueStyles.clear()
		PodiumFx.detach()
		CoreFx.detach()
		WorldArt.clearChamber()
		CameraRig.lobby()
	end
end)

local timerTick = 0
RunService.RenderStepped:Connect(function(dt)
	CoreFx.step(dt)
	Payoffs.step(dt)
	ClueStyles.step(dt)
	PodiumFx.step(dt)
	Auras.update(dt)
	AuraStage.update(dt)
	-- the clue phase's bed swells as its timer runs low
	local st = Hud.state()
	if st.phase == "clue" and st.timer then
		Music.setIntensity(0.35 + 0.65 * (1 - math.clamp(st.timer / 25, 0, 1)))
	elseif st.phase == "guess" then
		Music.setIntensity(0.6)
	else
		Music.setIntensity(1)
	end
	Music.update(dt)
	if Hud.state().phase == "lobby" then
		WorldArt.stepLobby(dt)
		PadFx.step(dt)
		SculptureFx.step(dt)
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
