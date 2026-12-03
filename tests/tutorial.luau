-- The tutorial (build prompt 16, handoff 10.8) on the real game code:
--   * it's a real game with one player and a clearly labelled TUTORIAL HOST
--     (never a fake player), one round, the player setting first;
--   * the host plays in a live game too (not only in Studio);
--   * finishing it pays the reward once ever; a replay pays nothing;
--   * leaving part-way pays nothing (and keeps the reward on offer);
--   * NO THANKS (declining) gives the reward up for good;
--   * the offer is saved as shown, across a rejoin.
--   lune run tests/tutorial
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local task = require("@lune/task")
local H = require("./harness")
local Mock = require("./mock_roblox")

local env = Mock.environment(H.node("src/shared"))
local realWorld = roblox.Instance.new("Folder")
realWorld.Name = "Workspace"
H.setGlobals({
	Instance = roblox.Instance,
	Enum = roblox.Enum,
	workspace = realWorld,
	CFrame = roblox.CFrame,
	Vector3 = roblox.Vector3,
	Vector2 = roblox.Vector2,
	Color3 = roblox.Color3,
	UDim2 = roblox.UDim2,
	UDim = roblox.UDim,
	task = task,
	game = env.game,
})
local LobbyBuilder = H.load("src/server/World/LobbyBuilder")
H.load("src/server/World/ChamberBuilder")
H.setGlobals({ Instance = env.Instance, Enum = env.Enum, workspace = env.workspace, Random = env.Random })
local Net = H.shared("Net")
local Config = H.shared("Config")
Net.RateLimit, Net.ActRateLimit, Net.StreamRateLimit = math.huge, math.huge, math.huge
local WordData = H.load("src/server/Core/WordData")
WordData.init(function(name)
	return luau.load(fs.readFile("src/serverdata/WordData/" .. name .. ".luau"), { debugName = name })()
end)
H.setGlobals({ Enum = roblox.Enum })
local DataService = H.load("src/server/Services/DataService")
local Tutorial = H.load("src/server/Services/Tutorial")
local TableService = H.load("src/server/Game/TableService")
TableService.world = realWorld
TableService.IsStudio = false -- (a live server: the host must still play)
local Players = env.services.Players

local pushes = {}
Net.watchPushes(function(to, event, data)
	table.insert(pushes, { to = to, event = event, data = data })
end)

local lobby = LobbyBuilder.build(realWorld)
DataService.init()
Tutorial.init()
TableService.init(lobby)

local function playerAt(id, name)
	local p = Mock.player(env, id, name)
	local ch = roblox.Instance.new("Model")
	local root = roblox.Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.CFrame = roblox.CFrame.new(lobby.spawn.CFrame.Position + roblox.Vector3.new(0, 3, 0))
	root.Parent = ch
	ch.PrimaryPart = root
	p._props.Character = ch
	Players.PlayerAdded:Fire(p)
	return p, root
end
local function steps(seconds, dt)
	dt = dt or 1
	local t = 0
	while t < seconds do
		TableService.step(dt)
		t += dt
	end
end
local function rejoin(player)
	Players.PlayerRemoving:Fire(player)
	task.wait(0.2)
	local list = Players._props.list
	table.remove(list, table.find(list, player))
	local again = Mock.player(env, player.UserId, player.Name)
	Players.PlayerAdded:Fire(again)
	local data = DataService.waitFor(again, 10)
	task.wait(0.1)
	return again, data
end

local p1 = playerAt(901, "Ana")
local d1 = DataService.waitFor(p1, 10)
task.wait(0.1)

H.test("the offer: not shown before, saved the moment it shows, still saved after a rejoin", function()
	H.eq(DataService.view(p1).tutorial.offered, false)
	H.eq(DataService.view(p1).tutorialReward, Config.Tutorial.Reward)
	H.truthy(Net.call(p1, "tutorial.offered", {}).ok)
	local again, data = rejoin(p1)
	p1 = again
	d1 = data
	local _, root = nil, nil
	local ch = roblox.Instance.new("Model")
	root = roblox.Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.CFrame = roblox.CFrame.new(lobby.spawn.CFrame.Position + roblox.Vector3.new(0, 3, 0))
	root.Parent = ch
	ch.PrimaryPart = root
	p1._props.Character = ch
	H.eq(DataService.view(p1).tutorial.offered, true, "the offer came back after a rejoin")
end)

H.test("a real game with the TUTORIAL HOST: one round, the player sets first, the host plays live", function()
	local r = Net.call(p1, "tutorial.start", {})
	H.truthy(r.ok, tostring(r.text))
	H.eq(TableService.tutorialCount(), 1)
	local m = nil
	for _, e in pushes do
		if e.to == p1 and e.event == "chamber" then
			m = e
		end
	end
	H.truthy(m ~= nil, "no chamber for the tutorial")
	local names = {}
	for _, pod in m.data.info.podiums do
		table.insert(names, pod.name)
	end
	H.truthy(table.find(names, Config.Tutorial.HostName) ~= nil, "no TUTORIAL HOST: " .. table.concat(names, ", "))
	H.eq(#names, 2)
	-- run it: the state says tutorial, one round, the player first
	local sawState = nil
	local guard = 0
	local coins = d1.coins
	while TableService.tutorialCount() > 0 and guard < 3000 do
		steps(1)
		guard += 1
	end
	for _, e in pushes do
		if e.to == p1 and e.event == "m" and e.data.e == "state" and e.data.d.tutorial then
			sawState = e.data.d
		end
	end
	H.truthy(sawState ~= nil, "the state never says tutorial")
	H.eq(sawState.rounds, 1)
	H.eq(sawState.order[1], p1.UserId, "the player didn't set first")
	-- the host gave clues on its turn (live server, not Studio)
	local hostClues = 0
	for _, e in pushes do
		if
			e.to == p1
			and e.event == "m"
			and e.data.e == "clue"
			and not e.data.d.core
			and e.data.d.setter ~= p1.UserId
		then
			hostClues += 1
		end
	end
	H.truthy(hostClues > 0, "the TUTORIAL HOST gave no clues")
	H.eq(TableService.tutorialCount(), 0, "the tutorial never ended")
	H.eq(d1.coins, coins + Config.Tutorial.Reward, "the reward wasn't paid")
	H.truthy(DataService.view(p1).tutorial.done)
end)

H.test("a replay pays nothing", function()
	local coins = d1.coins
	H.truthy(Net.call(p1, "tutorial.start", {}).ok)
	local guard = 0
	while TableService.tutorialCount() > 0 and guard < 3000 do
		steps(1)
		guard += 1
	end
	H.eq(d1.coins, coins, "paid twice")
	H.eq(DataService.view(p1).tutorialReward, 0)
end)

H.test("leaving part-way pays nothing and keeps the reward on offer; NO THANKS gives it up", function()
	local p2 = playerAt(902, "Ben")
	local d2 = DataService.waitFor(p2, 10)
	task.wait(0.1)
	H.truthy(Net.call(p2, "tutorial.start", {}).ok)
	steps(20)
	local coins = d2.coins
	Net.call(p2, "leave", {})
	Players.PlayerRemoving:Fire(p2)
	local guard = 0
	while TableService.tutorialCount() > 0 and guard < 600 do
		steps(1)
		guard += 1
	end
	H.eq(d2.coins, coins, "paid for leaving")
	H.eq(TableService.tutorialCount(), 0)
	-- a third player declines twice: the reward is gone for good
	local p3 = playerAt(903, "Cai")
	DataService.waitFor(p3, 10)
	task.wait(0.1)
	H.truthy(Net.call(p3, "tutorial.decline", {}).ok)
	H.eq(DataService.view(p3).tutorialReward, 0, "declining kept the reward")
	H.truthy(DataService.view(p3).tutorial.forfeit)
end)

H.test("SKIP TUTORIAL mid-game gives the reward up and goes back to the lobby", function()
	local p4 = playerAt(904, "Dee")
	DataService.waitFor(p4, 10)
	task.wait(0.1)
	H.eq(DataService.view(p4).tutorialReward, Config.Tutorial.Reward)
	H.truthy(Net.call(p4, "tutorial.start", {}).ok)
	steps(5)
	H.truthy(Net.call(p4, "tutorial.skip", {}).ok)
	H.eq(TableService.tutorialCount(), 0, "the tutorial game is still running")
	H.eq(DataService.view(p4).tutorialReward, 0, "skipping kept the reward")
	H.truthy(DataService.view(p4).tutorial.forfeit)
	H.eq(TableService.seated(p4), false, "still seated after skipping")
end)

if not H.summary() then
	process.exit(1)
end
