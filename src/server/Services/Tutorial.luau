--!strict
-- The tutorial offer and its one-time reward (build prompt 16, handoff 10.8).
-- On a player's first launch (nothing played, never offered) the client
-- shows the offer; the server saves that it was offered the moment it shows
-- (`tutorial.offered`), so a rejoin never brings it back. NO THANKS twice
-- gives the reward up for good (`tutorial.decline`). The tutorial itself is
-- a real game (TableService.startTutorial) with a clearly labelled TUTORIAL
-- HOST; finishing it (both turns played, still there at the results) pays
-- the reward once ever. It can be replayed later without the reward.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: any)
local Net = require(Shared:WaitForChild("Net") :: any)
local DataService = require(script.Parent:WaitForChild("DataService") :: any)

local Tutorial = {}
-- TableService sets this: starts a tutorial game for a player.
Tutorial.start = nil :: ((Player) -> { [string]: any })?
-- TableService sets this: takes a player out of their game, back to the lobby.
Tutorial.leave = nil :: ((Player) -> ())?

local function flags(data: any): any
	data.tutorial = data.tutorial or { offered = false, done = false, forfeit = false }
	return data.tutorial
end

-- Can the reward still be won?
function Tutorial.rewardOpen(data: any): boolean
	local f = flags(data)
	return not f.done and not f.forfeit
end

-- A tutorial game reached its results. Pays once ever.
function Tutorial.finished(player: Player): number
	local data = DataService.get(player)
	if not data then
		return 0
	end
	local f = flags(data)
	local paid = 0
	if Tutorial.rewardOpen(data) then
		data.coins += Config.Tutorial.Reward
		paid = Config.Tutorial.Reward
	end
	f.done = true
	f.offered = true
	DataService.markDirty(player)
	task.spawn(DataService.saveNow, player)
	Net.push(player, "tutorial.done", { coins = paid })
	return paid
end

function Tutorial.init()
	Net.handle("tutorial.offered", function(player: Player)
		local data = DataService.get(player)
		if not data then
			return { ok = false }
		end
		flags(data).offered = true
		DataService.markDirty(player)
		task.spawn(DataService.saveNow, player)
		return { ok = true }
	end)
	Net.handle("tutorial.decline", function(player: Player)
		local data = DataService.get(player)
		if not data then
			return { ok = false }
		end
		local f = flags(data)
		f.offered = true
		if not f.done then
			f.forfeit = true
		end
		DataService.markDirty(player)
		task.spawn(DataService.saveNow, player)
		return { ok = true }
	end)
	-- SKIP TUTORIAL mid-game: the one-time reward is gone for good (the
	-- client asks first), and the player goes back to the lobby.
	Net.handle("tutorial.skip", function(player: Player)
		local data = DataService.get(player)
		if not data then
			return { ok = false }
		end
		local f = flags(data)
		f.offered = true
		if not f.done then
			f.forfeit = true
		end
		DataService.markDirty(player)
		task.spawn(DataService.saveNow, player)
		if Tutorial.leave then
			Tutorial.leave(player)
		end
		return { ok = true }
	end)
	Net.handle("tutorial.start", function(player: Player)
		local data = DataService.get(player)
		if not data then
			return { ok = false, text = "STILL LOADING" }
		end
		flags(data).offered = true
		DataService.markDirty(player)
		if not Tutorial.start then
			return { ok = false, text = "THE TUTORIAL ISN'T READY" }
		end
		return Tutorial.start(player)
	end)
	DataService.addViewExtra(function(player, view)
		local data = DataService.get(player)
		if data then
			local f = flags(data)
			view.tutorial = { offered = f.offered, done = f.done, forfeit = f.forfeit }
			view.tutorialReward = if Tutorial.rewardOpen(data) then Config.Tutorial.Reward else 0
		end
	end)
end

return Tutorial
