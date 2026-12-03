--!strict
-- Tables in the Atrium (build prompt 6 and 11): stand on a pad to join; the
-- first PLAY makes you host and starts a 15 s countdown; then everyone goes
-- to their own chamber, built for the game in a far-off slot. Also: the live
-- games list and watching from the gallery (owner's request), PLAY AGAIN,
-- rejoining within 60 s, and Studio test bots.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: any)
local Net = require(Shared:WaitForChild("Net") :: any)
local Palette = require(Shared:WaitForChild("Palette") :: any)
local Rules = require(Shared:WaitForChild("Rules") :: any)

local Core = script.Parent.Parent:WaitForChild("Core")
local Engine = require(Core:WaitForChild("Engine") :: any)
local WordData = require(Core:WaitForChild("WordData") :: any)
local Spelling = require(Core:WaitForChild("Spelling") :: any)
local Match = require(script.Parent:WaitForChild("Match") :: any)
local Bots = require(script.Parent:WaitForChild("Bots") :: any)
local Rewards = require(script.Parent:WaitForChild("Rewards") :: any)
local WordRules = require(Core:WaitForChild("WordRules") :: any)
local DailyWord = require(script.Parent:WaitForChild("DailyWord") :: any)
local Tutorial = require(script.Parent.Parent:WaitForChild("Services"):WaitForChild("Tutorial") :: any)
local WordBook = require(script.Parent.Parent:WaitForChild("Services"):WaitForChild("WordBook") :: any)
local Inventory = require(script.Parent.Parent:WaitForChild("Services"):WaitForChild("Inventory") :: any)
local Analytics = require(script.Parent.Parent:WaitForChild("Services"):WaitForChild("Analytics") :: any)
local PodiumLooks = require(Shared:WaitForChild("PodiumLooks") :: any)
local ChamberBuilder = require(script.Parent.Parent:WaitForChild("World"):WaitForChild("ChamberBuilder") :: any)

local TableService = {}

type Table = {
	index: number,
	pad: any,
	members: { Player },
	bots: number,
	host: Player?,
	quick: boolean,
	countdown: number?,
	match: any?,
	chamber: any?,
	watchers: { Player },
	again: { [number]: boolean },
	liftTarget: { number }?,
	liftHeight: { number }?,
	seatOf: { [number]: number }, -- key -> podium index
}

local tables: { Table } = {}
-- tutorial games: one player and the TUTORIAL HOST, in chamber slots of
-- their own (indexes from TutorialSlot up)
local tutorials: { Table } = {}
TableService.TutorialSlot = 50
local inMatch: { [number]: Table } = {} -- userId -> table
local recentMatch: { [number]: { tbl: Table, at: number } } = {}
local lobby: any = nil
local rngState = os.time() % 2147483647

local function rng(n: number): number
	rngState = (rngState * 1103515245 + 12345) % 2147483648
	return (rngState % n) + 1
end

TableService.IsStudio = RunService:IsStudio()
-- Where chambers are built (tests point this at their own folder).
TableService.world = workspace

-- Helpers -------------------------------------------------------------------

local function rootOf(player: Player): BasePart?
	local ch = player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function onPad(player: Player, pad: any): boolean
	local root = rootOf(player)
	if not root then
		return false
	end
	local rel = pad.cframe:PointToObjectSpace(root.CFrame.Position)
	return Vector2.new(rel.X, rel.Z).Magnitude <= pad.radius and rel.Y > -2 and rel.Y < 8
end

local function estimateMinutes(n: number, quick: boolean): number
	local perTurn = 145
	local setup = 65
	return math.round((setup + Rules.rounds(quick) * n * perTurn) / 60)
end

local function tableOf(player: Player): Table?
	for _, t in tables do
		if table.find(t.members, player) then
			return t
		end
	end
	return nil
end

local function count(t: Table): number
	return #t.members + t.bots
end

local function placeCharacter(player: Player, cf: CFrame, anchored: boolean)
	local root = rootOf(player)
	if root then
		root.Anchored = anchored
		root.CFrame = cf + Vector3.new(0, 3, 0)
	end
end

local function toLobby(player: Player)
	local root = rootOf(player)
	if root and lobby then
		root.Anchored = false
		root.CFrame = lobby.spawn.CFrame + Vector3.new(rng(6) - 3, 4, rng(6) - 3)
	end
	Net.push(player, "camera", { mode = "lobby" })
end

-- Lobby signs ----------------------------------------------------------------

local function signInfo(t: Table): any
	return {
		index = t.index,
		mode = if t.quick then "QUICK" else "FULL",
		count = count(t),
		max = Config.Rules.MaxPlayers,
		minutes = estimateMinutes(math.max(2, count(t)), t.quick),
		countdown = t.countdown and math.ceil(t.countdown) or nil,
		live = t.match ~= nil,
		host = t.host and t.host.Name or nil,
		bots = t.bots,
	}
end

local lastSigns = ""
local function pushSigns(force: boolean?)
	local info = {}
	for _, t in tables do
		table.insert(info, signInfo(t))
	end
	local key = ""
	for _, i in info do
		key ..= string.format("%d:%s:%d:%s:%s;", i.index, i.mode, i.count, tostring(i.countdown), tostring(i.live))
	end
	if force or key ~= lastSigns then
		lastSigns = key
		Net.broadcast("lobby", { tables = info })
	end
end

-- Matches ---------------------------------------------------------------------

local function slotFor(t: Table): CFrame
	return CFrame.new(t.index * Config.Chamber.SlotSpacing, 400, 3000)
end

local function syncWorld(t: Table, event: string, data: any)
	local chamber = t.chamber
	local m = t.match
	if not chamber or not m then
		return
	end
	if event == "state" then
		-- The setter's lift rises during their turn; at the results every
		-- lift rises by placement, first place highest. The lifts glide
		-- there (stepLifts).
		local targets = {}
		for i = 1, #chamber.podiums do
			targets[i] = 0
		end
		if m.phase == "results" and m.results then
			for _, row in m.results.rows do
				local idx = t.seatOf[row.key]
				if idx then
					targets[idx] = Config.Chamber.PlaceRise[row.place] or 0
				end
			end
		elseif m.turn and m.phase ~= "turnEnd" then
			local idx = t.seatOf[m.turn.setter.key]
			if idx then
				targets[idx] = Config.Chamber.SetterRise
			end
		end
		t.liftTarget = targets
		if data.phase == "clue" or data.phase == "guess" and #(data.turn and data.turn.locked or {}) == 0 then
			for _, pod in chamber.podiums do
				pod.lamp.Color = Palette.Showtime.lampOff
			end
		end
	elseif event == "locked" then
		local idx = t.seatOf[data.key]
		if idx then
			chamber.podiums[idx].lamp.Color = Palette.Showtime.lampOn
		end
	end
end

-- Moves each lift a little toward its target, carrying its player.
local function stepLifts(t: Table, dt: number)
	local chamber, m = t.chamber, t.match
	if not chamber or not m or not t.liftTarget then
		return
	end
	t.liftHeight = t.liftHeight or {}
	for idx, pod in chamber.podiums do
		local h = t.liftHeight[idx] or 0
		local want = t.liftTarget[idx] or 0
		if math.abs(want - h) > 1e-3 then
			local speed = Config.Chamber.LiftSpeed
			local dh = math.clamp(want - h, -speed * dt, speed * dt)
			ChamberBuilder.raise(pod, dh)
			t.liftHeight[idx] = h + dh
			for key, i in t.seatOf do
				if i == idx then
					local s = m.byKey[key]
					local root = s and s.player and s.connected and not s.isBot and rootOf(s.player)
					if root and root.Anchored then
						root.CFrame += Vector3.new(0, dh, 0)
					end
				end
			end
		end
	end
end
TableService.stepLifts = stepLifts

local function endMatch(t: Table)
	local m = t.match
	if not m then
		return
	end
	if (t :: any).tutorial then
		Bots.forget(m)
		for _, seat in m.seats do
			if seat.player and not seat.isBot then
				inMatch[seat.key] = nil
				recentMatch[seat.key] = nil
				if seat.connected then
					toLobby(seat.player)
				end
			end
		end
		if t.chamber then
			t.chamber.model:Destroy()
			t.chamber = nil
		end
		t.match = nil
		local i = table.find(tutorials, t)
		if i then
			table.remove(tutorials, i)
		end
		return
	end
	Bots.forget(m)
	local stay = {}
	for _, s in m.seats do
		if s.player and s.connected and not s.isBot then
			inMatch[s.key] = nil
			recentMatch[s.key] = nil
			if t.again[s.key] then
				table.insert(stay, s.player)
			else
				toLobby(s.player)
			end
		end
	end
	for _, w in t.watchers do
		toLobby(w)
	end
	t.watchers = {}
	if t.chamber then
		t.chamber.model:Destroy()
		t.chamber = nil
	end
	t.match = nil
	t.liftTarget = nil
	t.liftHeight = nil
	t.again = {}
	t.members = stay
	if #stay + t.bots >= Config.Rules.MinPlayers and #stay > 0 then
		t.host = stay[1]
		TableService.startMatch(t)
	else
		for _, p in stay do
			toLobby(p)
		end
		t.members = {}
		t.host = nil
		t.bots = 0
	end
	pushSigns(true)
end

function TableService.startMatch(t: Table)
	local list = {}
	for _, p in t.members do
		table.insert(list, {
			key = p.UserId,
			player = p,
			name = p.DisplayName,
			title = WordBook.titleOf(p),
			skin = Inventory.equipped(p, "Podium"),
			clueStyle = Inventory.equipped(p, "ClueStyle"),
		})
	end
	for b = 1, t.bots do
		table.insert(list, {
			key = -(t.index * 100 + b),
			player = nil,
			name = if (t :: any).tutorial then Config.Tutorial.HostName else "TEST BOT " .. b,
			isBot = true,
		})
	end
	local n = #list
	t.chamber = ChamberBuilder.build(TableService.world, slotFor(t), n, "Chamber" .. t.index)
	t.seatOf = {}
	for i, entry in list do
		t.seatOf[entry.key] = i
		-- each player's podium skin, seen by everyone
		PodiumLooks.apply(t.chamber.podiums[i].folder, entry.skin)
	end
	local recent = {}
	t.match = Match.new({
		players = list,
		quick = t.quick,
		tutorial = (t :: any).tutorial,
		engine = Engine,
		words = WordData,
		spelling = Spelling,
		rng = rng,
		recent = recent,
		-- today's Daily Word never goes in an envelope, nor does any word
		-- the owner pulled (WordRules, from a score report)
		avoid = WordRules.pulledIds({ [DailyWord.todayId()] = true }),
		send = function(player, event, data)
			if player then
				Net.push(player, "m", { e = event, d = data })
			end
		end,
		track = function(player, name, value, fields)
			Analytics.log(player, name, value, fields)
		end,
		watchers = function()
			return t.watchers
		end,
		onEnd = function()
			endMatch(t)
		end,
	})
	-- Intercept broadcasts for the world (lifts and lamps).
	local m = t.match
	local baseBroadcast = m.broadcast
	m.broadcast = function(self, event, data)
		baseBroadcast(self, event, data)
		syncWorld(t, event, data)
		if event == "results" and (t :: any).tutorial then
			-- the tutorial's reward: both turns played and still here
			for _, seat in m.seats do
				if seat.player and seat.connected and m.turnsDone >= #m.seats then
					Tutorial.finished(seat.player)
				end
			end
		elseif event == "results" then
			-- pay everyone at the table (coins, stats) as the results show
			Rewards.award(data, function(key)
				local s = m.byKey[key]
				return s and s.player or nil
			end, function(key)
				local s = m.byKey[key]
				return s and s.found or nil
			end)
		end
	end
	local chamberInfo = {
		podiums = {},
		core = t.chamber.core.CFrame.Position,
		origin = t.chamber.origin.Position,
		display = {},
		model = t.chamber.model,
	}
	for i, pod in t.chamber.podiums do
		chamberInfo.podiums[i] = {
			stand = pod.stand,
			plate = pod.plate,
			key = list[i].key,
			name = list[i].name,
			title = list[i].title,
			color = i,
			skin = list[i].skin,
			clueStyle = list[i].clueStyle,
			folder = pod.folder,
		}
	end
	for i, seg in t.chamber.display do
		chamberInfo.display[i] = seg
	end
	for i, entry in list do
		if entry.player then
			inMatch[entry.key] = t
			placeCharacter(entry.player, t.chamber.podiums[i].stand, true)
			Net.push(entry.player, "chamber", { info = chamberInfo, you = entry.key })
		end
	end
	t.countdown = nil
	m:start()
	pushSigns(true)
end

-- Lobby loop -------------------------------------------------------------------

local function updatePads(dt: number)
	for _, t in tables do
		if not t.match then
			-- membership by standing on the pad
			for _, p in Players:GetPlayers() do
				local here = table.find(t.members, p) ~= nil
				local on = not inMatch[p.UserId] and onPad(p, t.pad)
				if on and not here then
					local other = tableOf(p)
					if other and other ~= t then
						table.remove(other.members, table.find(other.members, p) :: number)
					end
					if count(t) >= Config.Rules.MaxPlayers then
						Net.push(p, "notice", { text = "THIS TABLE IS FULL" })
					else
						table.insert(t.members, p)
					end
				elseif here and not on then
					table.remove(t.members, table.find(t.members, p) :: number)
				end
			end
			if t.host and not table.find(t.members, t.host) then
				t.host = t.members[1]
			end
			if #t.members == 0 then
				t.host = nil
				t.countdown = nil
				t.bots = 0
			end
			if t.countdown then
				if count(t) < Config.Rules.MinPlayers then
					t.countdown = nil
				else
					t.countdown -= dt
					if t.countdown <= 0 then
						TableService.startMatch(t)
					end
				end
			end
		end
	end
end

-- The admin's time scale (build prompt 18): every game runs faster or slower.
TableService.TimeScale = 1

-- LIVE GAMES (owner, 2 Dec: "people can see a list of ongoing games and
-- choose to spectate"): every game on a pad (never a tutorial), public info
-- only: host, players, Full/Quick, round and stage, what's happening, time.
TableService.PhaseLabels = {
	intro = "STARTING",
	lots = "STARTING",
	practice = "WARM-UP",
	pick = "PICKING A WORD",
	clue = "GIVING CLUES",
	guess = "GUESSING",
	reveal = "REVEAL",
	turnEnd = "TURN OVER",
	roundSummary = "ROUND OVER",
	results = "RESULTS",
}
function TableService.liveList(): { any }
	local out = {}
	for _, t in tables do
		local m = t.match
		if m and not m.ended then
			local names = {}
			for _, s in m.seats do
				if s.connected then
					table.insert(names, s.name)
				end
			end
			table.insert(out, {
				index = t.index,
				host = if t.host then t.host.DisplayName else (names[1] or "?"),
				players = names,
				mode = if t.quick then "QUICK" else "FULL",
				round = m.round,
				rounds = m:rounds(),
				stage = if m.turn then m.turn.stage else 0,
				phase = m.phase,
				phaseLabel = TableService.PhaseLabels[m.phase] or string.upper(m.phase),
				seconds = math.floor(m.clock),
				watchers = #t.watchers,
			})
		end
	end
	return out
end

-- The LIVE GAMES board over the hall's middle doors: a "board" push of rows
-- { name, value }, sent when it changes (checked every LiveBoardEvery s).
TableService.LiveBoardEvery = 5
local liveClock, lastLive = 0, ""
function TableService.liveRows(): { any }
	local rows = {}
	for _, g in TableService.liveList() do
		local extra = #g.players - 1
		table.insert(rows, {
			name = string.format(
				"DOOR %d · %s%s · %s",
				g.index,
				string.upper(g.host),
				if extra > 0 then " +" .. extra else "",
				g.phaseLabel
			),
			value = string.format("R%d · %d:%02d", g.round, g.seconds // 60, g.seconds % 60),
		})
	end
	return rows
end
local function pushLive(dt: number)
	liveClock += dt
	if liveClock < TableService.LiveBoardEvery then
		return
	end
	liveClock = 0
	local rows = TableService.liveRows()
	local key = ""
	for _, r in rows do
		key ..= r.name .. r.value .. ";"
	end
	if key ~= lastLive then
		lastLive = key
		Net.broadcast("board", { id = "live", rows = rows })
	end
end

local function step(dt: number)
	updatePads(dt)
	pushLive(dt)
	dt *= TableService.TimeScale
	for _, t in tables do
		local m = t.match
		if m and not m.ended then
			m:step(dt)
			stepLifts(t, dt)
			if TableService.IsStudio and t.match == m then
				Bots.think(m, Engine, WordData, rng)
			end
		end
	end
	-- (the TUTORIAL HOST plays in live games too)
	for _, t in table.clone(tutorials) do
		local m = t.match
		if m and not m.ended then
			m:step(dt)
			stepLifts(t, dt)
			if t.match == m then
				Bots.think(m, Engine, WordData, rng)
			end
		end
	end
	pushSigns()
end

-- A tutorial game for one player (Tutorial.start).
function TableService.startTutorial(player: Player): { [string]: any }
	if inMatch[player.UserId] then
		return { ok = false, text = "FINISH YOUR GAME FIRST" }
	end
	local other = tableOf(player)
	if other then
		table.remove(other.members, table.find(other.members, player) :: number)
	end
	local used = {}
	for _, t in tutorials do
		used[t.index] = true
	end
	local index = TableService.TutorialSlot
	while used[index] do
		index += 1
	end
	local t: any = {
		index = index,
		pad = nil,
		members = { player },
		bots = 1,
		host = player,
		quick = true,
		countdown = nil,
		match = nil,
		chamber = nil,
		watchers = {},
		again = {},
		seatOf = {},
		tutorial = true,
	}
	table.insert(tutorials, t)
	TableService.startMatch(t)
	return { ok = true }
end

-- For admin and reports --------------------------------------------------------

-- Seated at a table (playing): no peeking at words for admins.
function TableService.seated(player: Player): boolean
	return inMatch[player.UserId] ~= nil
end

local function watchedBy(player: Player): Table?
	for _, t in tables do
		if t.match and table.find(t.watchers, player) then
			return t
		end
	end
	return nil
end

-- In a game at all (playing or watching): trolls never reach a game.
function TableService.inGame(player: Player): boolean
	return inMatch[player.UserId] ~= nil or watchedBy(player) ~= nil
end

-- The match a player is playing or watching.
function TableService.matchOf(player: Player): any?
	local t = inMatch[player.UserId] or watchedBy(player)
	return t and t.match
end

-- The turn a player just played (for a score report): only while its
-- turnEnd is up or until the next turn starts, and only for players seated.
function TableService.lastTurnFor(player: Player): any?
	local t = inMatch[player.UserId]
	local m = t and t.match
	if not m or not m.lastTurn then
		return nil
	end
	return m.lastTurn
end

-- Admin: end a game now (it goes to the results, as if it had finished).
function TableService.endGame(m: any): boolean
	if not m or m.ended then
		return false
	end
	if m.phase == "results" then
		m:finish()
	else
		m:showResults()
	end
	return true
end

function TableService.tutorialCount(): number
	return #tutorials
end

-- Network ---------------------------------------------------------------------

function TableService.init(lobbyWorld: any)
	lobby = lobbyWorld
	Tutorial.start = TableService.startTutorial
	tables = {}
	for _, pad in lobby.pads do
		table.insert(tables, {
			index = pad.index,
			pad = pad,
			members = {},
			bots = 0,
			host = nil,
			quick = false,
			countdown = nil,
			match = nil,
			chamber = nil,
			watchers = {},
			again = {},
			raised = nil,
			seatOf = {},
		})
	end

	Net.handle("play", function(player: Player, payload: any)
		local t = tableOf(player)
		if not t then
			return { ok = false, text = "STAND ON A PAD BY A DOOR TO JOIN A TABLE", offerDaily = true }
		end
		if t.match then
			return { ok = false, text = "A GAME IS ALREADY ON" }
		end
		if not t.host then
			t.host = player
		end
		if player == t.host and type(payload) == "table" and payload.mode ~= nil then
			t.quick = payload.mode == "Quick"
		end
		if count(t) < Config.Rules.MinPlayers then
			return { ok = false, text = "NEED 1 MORE PLAYER", offerDaily = true }
		end
		if not t.countdown then
			t.countdown = Config.Timers.LobbyCountdown
		end
		pushSigns(true)
		return { ok = true }
	end)

	-- FIND A TABLE (PLAY off a pad): the busiest open pad, else the first.
	Net.handle("findTable", function(player: Player)
		local best, bestCount = nil, -1
		for _, t in tables do
			local n = count(t)
			if not t.match and n < Config.Rules.MaxPlayers and n > bestCount then
				best, bestCount = t, n
			end
		end
		if not best then
			return { ok = false, text = "EVERY TABLE IS PLAYING: WATCH ONE FROM LIVE GAMES" }
		end
		placeCharacter(player, best.pad.cframe, false)
		return { ok = true, pad = best.index }
	end)

	Net.handle("mode", function(player: Player, payload: any)
		local t = tableOf(player)
		if t and t.host == player and not t.match and type(payload) == "table" then
			t.quick = payload.quick == true
			pushSigns(true)
			return true
		end
		return false
	end)

	Net.handle("cancel", function(player: Player)
		local t = tableOf(player)
		if t and t.host == player then
			t.countdown = nil
			pushSigns(true)
			return true
		end
		return false
	end)

	Net.onAct("m", function(player: Player, payload: any)
		local t = inMatch[player.UserId]
		if t and t.match and type(payload) == "table" and type(payload.k) == "string" then
			t.match:input(player.UserId, payload.k, payload.d)
		end
	end)

	Net.handle("again", function(player: Player)
		local t = inMatch[player.UserId]
		if t and t.match and t.match.phase == "results" then
			t.again[player.UserId] = true
			return true
		end
		return false
	end)

	-- Leaving a game (or watching) for the lobby. A tutorial with only the
	-- host left ends at once.
	local function leaveGame(player: Player)
		local t = inMatch[player.UserId]
		if t and t.match then
			t.match:leave(player.UserId)
			inMatch[player.UserId] = nil
			if (t :: any).tutorial then
				endMatch(t)
			end
		end
		for _, tt in tables do
			local i = table.find(tt.watchers, player)
			if i then
				table.remove(tt.watchers, i)
			end
		end
		toLobby(player)
	end
	Tutorial.leave = leaveGame
	Net.handle("toLobby", function(player: Player)
		leaveGame(player)
		return true
	end)

	Net.handle("liveGames", function()
		return TableService.liveList()
	end)

	Net.handle("watch", function(player: Player, payload: any)
		local idx = type(payload) == "table" and tonumber(payload.index) or nil
		local t = idx and tables[idx]
		if not t or not t.match or inMatch[player.UserId] then
			return false
		end
		if not table.find(t.watchers, player) then
			table.insert(t.watchers, player)
		end
		placeCharacter(player, t.chamber.gallerySpawn, false)
		local info = {
			podiums = {},
			core = t.chamber.core.CFrame.Position,
			origin = t.chamber.origin.Position,
			display = t.chamber.display,
			model = t.chamber.model,
		}
		for i, pod in t.chamber.podiums do
			local s = t.match.seats[i]
			info.podiums[i] = {
				stand = pod.stand,
				plate = pod.plate,
				key = s.key,
				name = s.name,
				title = if s.player then WordBook.titleOf(s.player) else nil,
				color = i,
				skin = pod.folder:GetAttribute("Skin"),
				clueStyle = if s.player then Inventory.equipped(s.player, "ClueStyle") else nil,
				folder = pod.folder,
			}
		end
		Net.push(player, "chamber", { info = info, you = 0, watching = true })
		Net.push(player, "m", { e = "state", d = t.match:publicState() })
		return true
	end)

	Net.handle("addBots", function(player: Player, payload: any)
		if not TableService.IsStudio then
			return { ok = false, text = "TEST BOTS ARE STUDIO ONLY" }
		end
		local t = tableOf(player)
		if not t or t.match then
			return { ok = false, text = "STAND ON A PAD FIRST" }
		end
		local n = math.clamp(tonumber(type(payload) == "table" and payload.n or 1) or 1, 1, 5)
		t.bots = math.clamp(t.bots + n, 0, Config.Rules.MaxPlayers - #t.members)
		pushSigns(true)
		return { ok = true, bots = t.bots }
	end)

	Players.PlayerRemoving:Connect(function(player)
		local t = inMatch[player.UserId]
		if t and t.match then
			t.match:leave(player.UserId)
			recentMatch[player.UserId] = { tbl = t, at = os.clock() }
		end
		inMatch[player.UserId] = nil
		for _, tt in tables do
			local i = table.find(tt.members, player)
			if i then
				table.remove(tt.members, i)
			end
			i = table.find(tt.watchers, player)
			if i then
				table.remove(tt.watchers, i)
			end
		end
	end)

	Players.PlayerAdded:Connect(function(player)
		task.delay(3, function()
			if player.Parent then
				Net.push(player, "board", { id = "live", rows = TableService.liveRows() })
			end
		end)
		player.CharacterAdded:Connect(function()
			local r = recentMatch[player.UserId]
			if r and r.tbl.match and os.clock() - r.at <= Config.Timers.RejoinGrace then
				task.wait(1)
				if r.tbl.match:rejoin(player.UserId, player) then
					inMatch[player.UserId] = r.tbl
					recentMatch[player.UserId] = nil
					local idx = r.tbl.seatOf[player.UserId]
					local h = (r.tbl.liftHeight and r.tbl.liftHeight[idx]) or 0
					placeCharacter(player, r.tbl.chamber.podiums[idx].stand + Vector3.new(0, h, 0), true)
				end
			end
		end)
		task.defer(pushSigns, true)
	end)
end

-- Background loop (the only start()).
function TableService.start()
	RunService.Heartbeat:Connect(step)
end

-- For tests: run one step.
TableService.step = step
TableService.tables = function()
	return tables
end

return TableService
