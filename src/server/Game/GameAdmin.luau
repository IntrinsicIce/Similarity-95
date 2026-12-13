--!strict
-- Hit 95's own admin commands (build prompt 18), added to AdminService:
--   Game:  endgame, skip, timescale, tokens, overlay
--   Words: score (any pair), ban / unban, pull / restore, filteraudit
-- The review of score reports is the admin panel's Reports tab
-- (ReportService). No peeking: an admin seated at a table can't score pairs
-- or see the pacing overlay's words (there are none in it anyway).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Net = require(Shared:WaitForChild("Net") :: any)

local Services = script.Parent.Parent:WaitForChild("Services")
local Core = script.Parent.Parent:WaitForChild("Core")
local AdminService = require(Services:WaitForChild("AdminService") :: any)
local ReportService = require(Services:WaitForChild("ReportService") :: any)
local FilterAudit = require(Services:WaitForChild("FilterAudit") :: any)
local Engine = require(Core:WaitForChild("Engine") :: any)
local WordData = require(Core:WaitForChild("WordData") :: any)
local TableService = require(script.Parent:WaitForChild("TableService") :: any)

local GameAdmin = {}

GameAdmin.overlayWatchers = {} :: { [Player]: boolean }
GameAdmin.spawn = task.spawn -- (tests swap it so no loop outlives them)

local function lower(w: string?): string
	return string.lower(w or "")
end

-- The game the target is in, or nil and why.
local function gameOf(admin: Player, target: string?): (any?, string?)
	local list = AdminService.resolve(admin, target or "me")
	for _, p in list do
		local m = TableService.matchOf(p)
		if m and not m.ended then
			return m, nil
		end
	end
	return nil, "Not in a game: " .. AdminService.names(list)
end

-- What the pacing overlay shows (no words, ever).
function GameAdmin.overlayFor(player: Player): { [string]: any }
	local m = TableService.matchOf(player)
	if not m then
		return { on = true, text = "NOT IN A GAME" }
	end
	local turn = m.turn
	local setter = turn and turn.setter and turn.setter.name or "-"
	return {
		on = true,
		text = string.format(
			"%s  %.0fs  ROUND %d  STAGE %s  SETTER %s  CLUES %d  TURNS %d  x%.2f",
			string.upper(tostring(m.phase)),
			math.max(0, m.timer or 0),
			m.round or 1,
			turn and tostring(turn.stage) or "-",
			string.upper(setter),
			turn and #turn.clues or 0,
			m.turnsDone or 0,
			TableService.TimeScale
		),
	}
end

local add = AdminService.add

add(
	"endgame",
	"Game",
	"endgame <player>",
	"End the game they're in now (it goes to the results).",
	function(admin, args)
		local m, why = gameOf(admin, args[1])
		if not m then
			return why or "No game", false
		end
		TableService.endGame(m)
		return "Ended the game"
	end
)

add("skip", "Game", "skip <player>", "Skip the phase their game is in.", function(admin, args)
	local m, why = gameOf(admin, args[1])
	if not m then
		return why or "No game", false
	end
	local phase = m.phase
	m.timer = 0
	return "Skipping " .. string.upper(tostring(phase))
end)

add(
	"timescale",
	"Game",
	"timescale <0.25-4>",
	"Run every game faster or slower (empty = normal).",
	function(_admin, args)
		local n = tonumber(args[1]) or 1
		n = math.clamp(n, 0.25, 4)
		TableService.TimeScale = n
		return string.format("Games run at x%.2f", n)
	end
)

add(
	"tokens",
	"Game",
	"tokens <player> <amount>",
	"Give Extra Guess tokens in their game (empty = 1).",
	function(admin, args)
		local n = math.floor(tonumber(args[2]) or 1)
		local list = AdminService.forEach(admin, args[1], function(p)
			local m = TableService.matchOf(p)
			local s = m and m.byKey[p.UserId]
			if s then
				s.tokens = math.max(0, s.tokens + n)
				m:pushState()
			end
		end)
		return string.format("Gave %d tokens to %s", n, AdminService.names(list))
	end
)

add("overlay", "Game", "overlay", "Show or hide the pacing overlay (phase, time, stage, setter).", function(admin)
	local on = not GameAdmin.overlayWatchers[admin]
	GameAdmin.overlayWatchers[admin] = if on then true else nil
	Net.push(admin, "admin.overlay", if on then GameAdmin.overlayFor(admin) else { on = false })
	return if on then "Overlay on" else "Overlay off"
end)

add("score", "Words", "score <secret> <clue>", "Score any pair (debug). Not while you're seated.", function(admin, args)
	if TableService.seated(admin) then
		return "Leave the table first: no peeking at words", false
	end
	local secretWord, clueWord = lower(args[1]), lower(args[2])
	local secret = WordData.secret(secretWord)
	if not secret then
		return string.upper(secretWord) .. " isn't a secret word", false
	end
	local id, why = Engine.lookup(clueWord)
	if not id then
		return string.upper(clueWord) .. ": " .. (Engine.Messages[why] or tostring(why)), false
	end
	local score = Engine.scoreClue(secret, id)
	local stop = Engine.checkClue(secret, id, {})
	return string.format(
		"%s + %s = %.1f%%%s",
		string.upper(secretWord),
		string.upper(clueWord),
		score,
		if stop then " (" .. Engine.Messages[stop] .. ")" else ""
	)
end)

local function rule(kind: string, label: string, help: string)
	add(kind, "Words", kind .. " <word>", help, function(_admin, args)
		local ok, msg = ReportService.change({ kind = kind, word = lower(args[1]) })
		return msg, ok
	end)
	local _ = label
end
rule("ban", "BAN", "Ban a word live on every server: never accepted again.")
rule("unban", "UNBAN", "Lift a ban.")
rule("pull", "PULL", "Take a secret word out of envelopes on every server.")
rule("restore", "RESTORE", "Put a pulled secret word back in envelopes.")

-- The word list's filter pre-check (Services/FilterAudit): live servers only.
add(
	"filteraudit",
	"Words",
	"filteraudit start|stop|status",
	"Run the whole word list through Roblox's filter (live server, about 2.5 h, resumes); bans any word it hides.",
	function(admin, args)
		return FilterAudit.command(admin, args[1])
	end,
	true
)

function GameAdmin.init()
	Players.PlayerRemoving:Connect(function(p)
		GameAdmin.overlayWatchers[p] = nil
	end)
end

-- The overlay's loop (returns at once).
function GameAdmin.start()
	GameAdmin.spawn(function()
		while true do
			task.wait(0.5)
			GameAdmin.tick()
		end
	end)
end

-- Pushes the overlay to everyone who has it on.
function GameAdmin.tick()
	for p in GameAdmin.overlayWatchers do
		if AdminService.isAdmin(p) then
			Net.push(p, "admin.overlay", GameAdmin.overlayFor(p))
		end
	end
end

return GameAdmin
