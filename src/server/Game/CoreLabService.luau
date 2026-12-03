--!strict
-- The Core Lab (build prompt 5.6 and 11.3): a private room to learn how the
-- Core thinks. Pick a practice word, type clues, see each score and its
-- band, toggle the 95% list, try misspellings and see every rejection.
-- Players use practice words only (never envelope words); admin mode
-- (the owner, or anyone in Studio) can test any word in the list.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config") :: any)
local Net = require(Shared:WaitForChild("Net") :: any)

local Core = script.Parent.Parent:WaitForChild("Core")
local Engine = require(Core:WaitForChild("Engine") :: any)
local WordData = require(Core:WaitForChild("WordData") :: any)
local Spelling = require(Core:WaitForChild("Spelling") :: any)

local CoreLabService = {}

local OWNER_ID = 7677100027

type Session =
	{ secret: any, clues: number, used: { [number]: boolean }, best: number, lastAt: number, solved: boolean }
local sessions: { [Player]: Session } = {}

function CoreLabService.isAdmin(player: Player): boolean
	return RunService:IsStudio() or player.UserId == OWNER_ID or player.UserId == game.CreatorId
end

-- A secret record for any word (admin mode): anchors worked out on the spot.
local function adhocSecret(id: number): any
	local anchors, top = Engine.anchorsFor(id)
	local fam = WordData.family(id)
	local banned = {}
	return {
		id = id,
		word = WordData.word(id),
		kind = "A",
		category = "admin",
		anchors = anchors,
		top = top,
		banned = banned,
		accepted = {},
		family = fam,
	}
end

local function startSession(player: Player, word: string?): any
	local secret
	local admin = CoreLabService.isAdmin(player)
	if word and word ~= "" then
		local w = Engine.tidy(word)
		local id = w and WordData.id(w)
		if not id then
			return { ok = false, text = "NOT A WORD I KNOW" }
		end
		local rec = WordData.secretById(id)
		if rec and (rec.kind == "P" or admin) then
			secret = rec
		elseif admin then
			if not WordData.fullRow(id) then
				return { ok = false, text = "ADMIN: THAT WORD HAS NO FULL VECTOR; PICK A COMMON WORD" }
			end
			secret = adhocSecret(id)
		else
			return { ok = false, text = "PICK ONE OF THE PRACTICE WORDS" }
		end
	else
		local list = WordData.practice()
		secret = list[math.random(1, #list)]
	end
	sessions[player] = { secret = secret, clues = 0, used = {}, best = 0, lastAt = 0, solved = false }
	return { ok = true, word = string.upper(secret.word), admin = admin, category = secret.category }
end

function CoreLabService.init()
	Net.handle("labWords", function(player: Player)
		local out = {}
		for _, s in WordData.practice() do
			table.insert(out, string.upper(s.word))
		end
		table.sort(out)
		return { words = out, admin = CoreLabService.isAdmin(player) }
	end)

	Net.handle("labStart", function(player: Player, payload: any)
		local word = type(payload) == "table" and payload.word or nil
		return startSession(player, if type(word) == "string" then word else nil)
	end)

	Net.handle("labClue", function(player: Player, payload: any)
		local s = sessions[player]
		if not s then
			return { ok = false, code = "nolab", text = "PICK A WORD FIRST" }
		end
		local now = os.clock()
		if now - s.lastAt < Config.Typing.MinEntryGap then
			return { ok = false, code = "slow_down", text = Engine.Messages.slow_down }
		end
		s.lastAt = now
		local text = type(payload) == "table" and payload.text or nil
		if type(text) ~= "string" or #text > 64 then
			return { ok = false, code = "bad", text = Engine.Messages.letters_only }
		end
		local word, why = Engine.tidy(text)
		if not word then
			return { ok = false, code = why, text = Engine.Messages[why] }
		end
		local id, lookupWhy = Engine.lookup(word)
		if not id then
			if lookupWhy == "not_a_word" then
				local choices = Spelling.suggest(word, function(cid)
					return cid == s.secret.id or s.secret.banned[cid] == true
				end)
				if #choices > 0 then
					local out = {}
					for _, c in choices do
						table.insert(out, string.upper(c.word))
					end
					return { ok = false, code = "suggest", choices = out }
				end
			end
			return { ok = false, code = lookupWhy, text = Engine.Messages[lookupWhy] }
		end
		local reject = Engine.checkClue(s.secret, id, s.used)
		if reject then
			return { ok = false, code = reject, text = Engine.Messages[reject] }
		end
		s.used[WordData.family(id)] = true
		s.clues += 1
		local shown = Engine.scoreClue(s.secret, id)
		local band, label = Engine.band(shown)
		local first95 = false
		if Engine.passes(shown) and not s.solved then
			s.solved = true
			first95 = true
		end
		s.best = math.max(s.best, shown)
		return {
			ok = true,
			word = string.upper(WordData.word(id)),
			score = shown,
			band = band,
			label = label,
			clues = s.clues,
			first95 = first95,
		}
	end)

	Net.handle("labList", function(player: Player)
		local s = sessions[player]
		if not s then
			return { ok = false }
		end
		local out = {}
		for _, id in s.secret.top do
			table.insert(out, { word = string.upper(WordData.word(id)), score = Engine.scoreClue(s.secret, id) })
		end
		return { ok = true, list = out }
	end)

	Net.handle("labEnd", function(player: Player)
		sessions[player] = nil
		return true
	end)

	Players.PlayerRemoving:Connect(function(player)
		sessions[player] = nil
	end)
end

return CoreLabService
