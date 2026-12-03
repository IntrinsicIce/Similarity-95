-- Admin powers for the game owner (handoff 4.8, build prompt 18), through
-- the Admin panel (ADMIN button or the P key) and chat commands starting with
-- ";". (From Delivery Chaos's AdminService; Hit 95's game commands are added
-- with AdminService.add in GameAdmin.) No free-text commands: nothing an
-- admin types is shown to other players (build prompt 8.2), so there's no
-- announce or rename. Trolls work in the lobby only (AdminService.inGame).
--
-- Two kinds of admin:
--   * Owners: the experience owner (or the owner rank of the group that owns
--     it), Config.OwnerUserId, anyone in Config.Admins, and everyone while
--     testing in Studio.
--   * Granted admins: anyone an owner makes an admin in-game with the
--     "admin" command. Grants are saved in a DataStore and pushed to every
--     server (MessagingService), so they last and work everywhere. Owners
--     can take them back with "unadmin".
-- Granted admins can use every command except granting and removing admin,
-- and their commands never touch an owner. Every command is checked here on
-- the server. Admin tools leave things in their normal state (no hidden
-- looks), and an empty amount means the command's own default.
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Collectibles = require(Shared.Collectibles)
local Config = require(Shared.Config)
local Net = require(Shared.Net)

local DataService = require(script.Parent.DataService)
local Inventory = require(script.Parent.Inventory)

local AdminService = {}

local admins: { [Player]: boolean } = {}
local owners: { [Player]: boolean } = {}

-- Saved grants, keyed by user ID (as a string).
type Grant = { name: string, by: string, at: number }
local GRANT_STORE = "Hit95_Admins_v1"
local GRANT_KEY = "granted"
local GRANT_TOPIC = "H95_AdminGrants"
local granted: { [string]: Grant } = {}
local grantsLoaded = false
local grantStore: DataStore? = nil

local function computeOwner(player: Player): boolean
	if RunService:IsStudio() then
		return true
	end
	if table.find(Config.Admins, player.UserId) or player.UserId == Config.OwnerUserId then
		return true
	end
	if game.CreatorType == Enum.CreatorType.User then
		return player.UserId == game.CreatorId
	end
	local ok, rank = pcall(function()
		return player:GetRankInGroup(game.CreatorId)
	end)
	return ok and rank == 255
end

function AdminService.isAdmin(player: Player): boolean
	return admins[player] == true
end

function AdminService.isOwner(player: Player): boolean
	return owners[player] == true
end

-- Brings a player's admin status up to date with the owner rules and the
-- saved grants, and tells them if it changed.
local function refresh(player: Player)
	if not player.Parent then
		return
	end
	local was = admins[player] == true
	local now = owners[player] == true or granted[tostring(player.UserId)] ~= nil
	admins[player] = now
	if was ~= now then
		DataService.markDirty(player)
		Net.push(player, "toast", {
			text = if now
				then "You're now an admin. Press ADMIN or P to open the admin panel."
				else "Your admin powers were removed.",
			kind = if now then "gold" else "error",
		})
	end
end

local function loadGrants()
	local ok, store = pcall(function()
		return DataStoreService:GetDataStore(GRANT_STORE)
	end)
	if not ok then
		grantsLoaded = true
		return
	end
	grantStore = store
	for attempt = 1, 5 do
		local okGet, result = pcall(function()
			return store:GetAsync(GRANT_KEY)
		end)
		if okGet then
			if type(result) == "table" then
				granted = result
			end
			break
		end
		if RunService:IsStudio() then
			-- Studio without API access: grants last until you stop testing.
			grantStore = nil
			break
		end
		warn("[Admin] couldn't load admin grants (attempt " .. attempt .. "): " .. tostring(result))
		task.wait(attempt * 2)
	end
	grantsLoaded = true
end

local function messaging(): any?
	local ok, service = pcall(function()
		return game:GetService("MessagingService")
	end)
	return if ok then service else nil
end

-- Saves a grant (or removes it with entry = nil), then tells other servers.
local function saveGrant(userId: number, entry: Grant?): (boolean, string?)
	local key = tostring(userId)
	local before = granted[key]
	granted[key] = entry
	if grantStore then
		local ok, result = pcall(function()
			return (grantStore :: DataStore):UpdateAsync(GRANT_KEY, function(old)
				old = if type(old) == "table" then old else {}
				old[key] = entry
				return old
			end)
		end)
		if not ok then
			granted[key] = before
			warn("[Admin] couldn't save admin grant: " .. tostring(result))
			return false, "Couldn't save that. Try again in a moment."
		end
		if type(result) == "table" then
			granted = result
		end
	end
	local service = messaging()
	if service then
		task.spawn(pcall, function()
			service:PublishAsync(GRANT_TOPIC, { userId = userId, entry = entry or false })
		end)
	end
	local player = Players:GetPlayerByUserId(userId)
	if player then
		refresh(player)
	end
	return true
end

local function listenForGrants()
	local service = messaging()
	if not service then
		return
	end
	pcall(function()
		service:SubscribeAsync(GRANT_TOPIC, function(message)
			local data = message.Data
			if type(data) ~= "table" or type(data.userId) ~= "number" then
				return
			end
			granted[tostring(data.userId)] = if type(data.entry) == "table" then data.entry else nil
			local player = Players:GetPlayerByUserId(data.userId)
			if player then
				refresh(player)
			end
		end)
	end)
end

---------------------------------------------------------------- helpers
-- "me", "all", "others", "random", or part of a name. A granted admin's
-- commands never reach an owner.
local function resolveAny(admin: Player, text: string?): { Player }
	text = string.lower(text or "me")
	local all = Players:GetPlayers()
	if text == "me" then
		return { admin }
	elseif text == "all" or text == "everyone" then
		return all
	elseif text == "others" then
		local out = {}
		for _, p in all do
			if p ~= admin then
				table.insert(out, p)
			end
		end
		return out
	elseif text == "random" then
		return if #all > 0 then { all[math.random(1, #all)] } else {}
	end
	for _, p in all do
		if string.lower(p.Name) == text or string.lower(p.DisplayName) == text or tostring(p.UserId) == text then
			return { p }
		end
	end
	for _, p in all do
		if
			string.sub(string.lower(p.Name), 1, #text) == text
			or string.sub(string.lower(p.DisplayName), 1, #text) == text
		then
			return { p }
		end
	end
	return {}
end

function AdminService.resolve(admin: Player, text: string?): { Player }
	local list = resolveAny(admin, text)
	if owners[admin] then
		return list
	end
	local out = {}
	for _, p in list do
		if p == admin or not owners[p] then
			table.insert(out, p)
		end
	end
	return out
end

function AdminService.rootOf(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

function AdminService.humanoidOf(player: Player): Humanoid?
	local character = player.Character
	return character and character:FindFirstChildOfClass("Humanoid")
end

function AdminService.names(list: { Player }): string
	if #list == #Players:GetPlayers() and #list > 1 then
		return "everyone"
	end
	local out = {}
	for _, p in list do
		table.insert(out, p.DisplayName)
	end
	return if #out > 0 then table.concat(out, ", ") else "nobody"
end

-- Client-side effects (fly, noclip, blind, confetti...) run by the target's client.
function AdminService.fx(players: { Player }, action: string, extra: { [string]: any }?)
	for _, p in players do
		local data = { action = action }
		for k, v in extra or {} do
			data[k] = v
		end
		Net.push(p, "admin.fx", data)
	end
end

local function setVisible(player: Player, visible: boolean)
	local character = player.Character
	if not character then
		return
	end
	for _, d in character:GetDescendants() do
		if (d:IsA("BasePart") and d.Name ~= "HumanoidRootPart") or d:IsA("Decal") then
			(d :: any).Transparency = if visible then 0 else 1
		elseif d:IsA("BillboardGui") then
			d.Enabled = visible
		end
	end
	character:SetAttribute("H95_Invisible", not visible)
end

local jails: { [Player]: Model } = {}
local function jail(player: Player)
	local root = AdminService.rootOf(player)
	if not root then
		return
	end
	if jails[player] then
		jails[player]:Destroy()
	end
	local cage = Instance.new("Model")
	cage.Name = "H95_Jail_" .. player.UserId
	local center = root.Position
	local size = 7
	for i = 0, 9 do
		local angle = i / 10 * math.pi * 2
		local bar = Instance.new("Part")
		bar.Anchored = true
		bar.Size = Vector3.new(0.4, 9, 0.4)
		bar.Material = Enum.Material.Metal
		bar.Color = Color3.fromRGB(255, 200, 61)
		bar.Position = center + Vector3.new(math.cos(angle) * size / 2, 1.5, math.sin(angle) * size / 2)
		bar.Parent = cage
	end
	for _, y in { -3.2, 6 } do
		local plate = Instance.new("Part")
		plate.Anchored = true
		plate.Size = Vector3.new(size + 1, 0.5, size + 1)
		plate.Material = Enum.Material.Metal
		plate.Color = Color3.fromRGB(110, 70, 30)
		plate.Position = center + Vector3.new(0, y, 0)
		plate.Parent = cage
	end
	for _, offset in
		{
			Vector3.new(size / 2, 1.5, 0),
			Vector3.new(-size / 2, 1.5, 0),
			Vector3.new(0, 1.5, size / 2),
			Vector3.new(0, 1.5, -size / 2),
		}
	do
		local wall = Instance.new("Part")
		wall.Anchored = true
		wall.Transparency = 1
		wall.Size = if offset.X ~= 0 then Vector3.new(0.5, 9, size) else Vector3.new(size, 9, 0.5)
		wall.Position = center + offset
		wall.Parent = cage
	end
	cage.Parent = workspace
	jails[player] = cage
end

---------------------------------------------------------------- commands
type Command = {
	name: string,
	category: string,
	usage: string,
	description: string,
	-- Returns the message to show; a second value of false marks a refusal.
	run: (Player, { string }) -> (string, boolean?),
	ownerOnly: boolean?,
}

local commands: { Command } = {}
local byName: { [string]: Command } = {}

function AdminService.add(
	name: string,
	category: string,
	usage: string,
	description: string,
	run: (Player, { string }) -> (string, boolean?),
	ownerOnly: boolean?
)
	assert(not byName[name], "duplicate admin command " .. name)
	local cmd =
		{ name = name, category = category, usage = usage, description = description, run = run, ownerOnly = ownerOnly }
	table.insert(commands, cmd)
	byName[name] = cmd
end
local add = AdminService.add

-- Is a player in a game (seated or watching)? TableService sets this:
-- trolls never reach a game.
AdminService.inGame = function(_player: Player): boolean
	return false
end
local currentCategory: string? = nil

local function amountArg(args: { string }, index: number, default: number): number
	return tonumber(args[index]) or default
end

function AdminService.forEach(admin: Player, target: string?, fn: (Player) -> ()): { Player }
	local list = AdminService.resolve(admin, target)
	if currentCategory == "Trolls" then
		local lobbyOnly = {}
		for _, p in list do
			if not AdminService.inGame(p) then
				table.insert(lobbyOnly, p)
			end
		end
		list = lobbyOnly
	end
	for _, p in list do
		fn(p)
	end
	return list
end
local forEach = AdminService.forEach

-- Give ---------------------------------------------------------------------
for _, currency in { "coins", "gems" } do
	add(
		currency,
		"Give",
		currency .. " <player> <amount>",
		"Give " .. currency .. ". A negative number takes them away.",
		function(admin, args)
			local amount = math.floor(amountArg(args, 2, if currency == "gems" then 500 else 1000))
			local list = forEach(admin, args[1], function(p)
				local data = DataService.get(p)
				if data then
					data[currency] = math.max(0, data[currency] + amount)
					DataService.markDirty(p)
				end
			end)
			return string.format("Gave %d %s to %s", amount, currency, AdminService.names(list))
		end
	)
end

add(
	"item",
	"Give",
	"item <player> <itemId|all>",
	"Give one aura, podium skin or clue style, or every one of them (all).",
	function(admin, args)
		local id = args[2] or "all"
		if id ~= "all" and not Collectibles.get(id) then
			return "Unknown item " .. id, false
		end
		local list = forEach(admin, args[1], function(p)
			for _, item in Collectibles.List do
				if (id == "all" or item.id == id) and not Inventory.owns(p, item.id) then
					Inventory.grant(p, item.id)
				end
			end
			Inventory.dress(p)
		end)
		return string.format("Gave %s to %s", id, AdminService.names(list))
	end
)

add(
	"max",
	"Give",
	"max <player>",
	"Everything: every aura, podium skin and clue style, plus lots of coins and gems.",
	function(admin, args)
		local list = forEach(admin, args[1], function(p)
			local data = DataService.get(p)
			if not data then
				return
			end
			for _, item in Collectibles.List do
				if not Inventory.owns(p, item.id) then
					Inventory.grant(p, item.id)
				end
			end
			data.coins += 1000000
			data.gems += 100000
			Inventory.dress(p)
			DataService.markDirty(p)
		end)
		return "Maxed out " .. AdminService.names(list)
	end
)

add("reset", "Give", "reset <player>", "Wipe a save back to a new player's (careful).", function(admin, args)
	local list = forEach(admin, args[1], function(p)
		local data = DataService.get(p)
		if not data then
			return
		end
		local receipts = data.receipts
		for k in data do
			data[k] = nil
		end
		for k, v in DataService.Template do
			data[k] = if type(v) == "table" then table.clone(v) else v
		end
		-- (deep-copy nested tables so players never share one)
		for k, v in data do
			if type(v) == "table" then
				local copy = {}
				for k2, v2 in v do
					copy[k2] = if type(v2) == "table" then table.clone(v2) else v2
				end
				data[k] = copy
			end
		end
		data.receipts = receipts
		data.firstJoin = os.time()
		Inventory.dress(p)
		DataService.markDirty(p)
	end)
	return "Reset " .. AdminService.names(list)
end)

-- Powers -------------------------------------------------------------------
add("fly", "Powers", "fly <player>", "Toggle flying. Space goes up, Ctrl goes down.", function(admin, args)
	local list = forEach(admin, args[1], function() end)
	AdminService.fx(list, "fly")
	return "Toggled fly for " .. AdminService.names(list)
end)

add("noclip", "Powers", "noclip <player>", "Toggle walking through walls.", function(admin, args)
	local list = forEach(admin, args[1], function() end)
	AdminService.fx(list, "noclip")
	return "Toggled noclip for " .. AdminService.names(list)
end)

add("speed", "Powers", "speed <player> <speed>", "Set walk speed (normal is 16).", function(admin, args)
	local speed = math.clamp(amountArg(args, 2, 40), 0, 200)
	local list = forEach(admin, args[1], function(p)
		local h = AdminService.humanoidOf(p)
		if h then
			h.WalkSpeed = speed
		end
		if p.Character then
			p.Character:SetAttribute("WH_AdminSpeed", speed)
		end
	end)
	return string.format("Speed %d for %s", speed, AdminService.names(list))
end)

add("invisible", "Powers", "invisible <player>", "Turn invisible.", function(admin, args)
	local list = forEach(admin, args[1], function(p)
		setVisible(p, false)
	end)
	return "Invisible: " .. AdminService.names(list)
end)

add("visible", "Powers", "visible <player>", "Turn visible again.", function(admin, args)
	local list = forEach(admin, args[1], function(p)
		setVisible(p, true)
	end)
	return "Visible: " .. AdminService.names(list)
end)

add("bring", "Powers", "bring <player>", "Teleport players to you.", function(admin, args)
	local root = AdminService.rootOf(admin)
	if not root then
		return "You have no character"
	end
	local list = forEach(admin, args[1] or "others", function(p)
		local r = AdminService.rootOf(p)
		if r and p ~= admin then
			r.CFrame = root.CFrame * CFrame.new(math.random(-3, 3), 0, -4)
		end
	end)
	return "Brought " .. AdminService.names(list)
end)

add("goto", "Powers", "goto <player>", "Teleport to a player.", function(admin, args)
	local target = AdminService.resolve(admin, args[1])[1]
	local root = AdminService.rootOf(admin)
	local r = target and AdminService.rootOf(target)
	if not root or not r then
		return "Can't find them"
	end
	root.CFrame = r.CFrame * CFrame.new(0, 0, 4)
	return "Went to " .. target.DisplayName
end)

-- Trolls -------------------------------------------------------------------
add("confetti", "Trolls", "confetti <player>", "Shower them in confetti. Harmless.", function(admin, args)
	local list = forEach(admin, args[1] or "others", function() end)
	AdminService.fx(list, "confetti")
	return "Confetti for " .. AdminService.names(list)
end)

add(
	"blind",
	"Trolls",
	"blind <player> <seconds>",
	"Their screen goes black for a few seconds (4 if the amount is empty).",
	function(admin, args)
		local seconds = math.clamp(amountArg(args, 2, 4), 1, 20)
		local list = forEach(admin, args[1] or "others", function() end)
		AdminService.fx(list, "blind", { seconds = seconds })
		return string.format("Blinded %s for %ds", AdminService.names(list), seconds)
	end
)

add("fling", "Trolls", "fling <player>", "Send them flying.", function(admin, args)
	local list = forEach(admin, args[1] or "others", function(p)
		local r = AdminService.rootOf(p)
		if r then
			r.AssemblyLinearVelocity = Vector3.new(math.random(-80, 80), 120, math.random(-80, 80))
		end
	end)
	return "Flung " .. AdminService.names(list)
end)

add("spin", "Trolls", "spin <player>", "Spin them around for 3 seconds.", function(admin, args)
	local list = forEach(admin, args[1] or "others", function() end)
	AdminService.fx(list, "spin")
	return "Spinning " .. AdminService.names(list)
end)

add("freeze", "Trolls", "freeze <player>", "Freeze in place.", function(admin, args)
	local list = forEach(admin, args[1] or "others", function(p)
		local r = AdminService.rootOf(p)
		if r then
			r.Anchored = true
		end
	end)
	return "Froze " .. AdminService.names(list)
end)

add("thaw", "Trolls", "thaw <player>", "Unfreeze.", function(admin, args)
	local list = forEach(admin, args[1] or "all", function(p)
		local r = AdminService.rootOf(p)
		if r then
			r.Anchored = false
		end
	end)
	return "Thawed " .. AdminService.names(list)
end)

add("jail", "Trolls", "jail <player>", "Lock them in a cage.", function(admin, args)
	local list = forEach(admin, args[1] or "others", jail)
	return "Jailed " .. AdminService.names(list)
end)

add("unjail", "Trolls", "unjail <player>", "Let them out.", function(admin, args)
	local list = forEach(admin, args[1] or "all", function(p)
		if jails[p] then
			jails[p]:Destroy()
			jails[p] = nil
		end
	end)
	return "Released " .. AdminService.names(list)
end)

add("kick", "Trolls", "kick <player>", "Remove a player from the server.", function(admin, args)
	local list = AdminService.resolve(admin, args[1] or "")
	for _, p in list do
		if p ~= admin then
			p:Kick("Removed by the game owner.")
		end
	end
	return "Kicked " .. AdminService.names(list)
end)

-- Owner --------------------------------------------------------------------
-- Finds who an admin command means: someone in this server, a user ID, or
-- a Roblox username (they don't need to be here).
local function lookUpUser(admin: Player, text: string): (number?, string?)
	local lowered = string.lower(text)
	if lowered == "all" or lowered == "everyone" or lowered == "others" or lowered == "random" then
		return nil, "Name one player at a time."
	end
	local here = resolveAny(admin, text)[1]
	if here then
		return here.UserId, here.Name
	end
	local id = tonumber(text)
	if id then
		local ok, name = pcall(function()
			return Players:GetNameFromUserIdAsync(id)
		end)
		return id, if ok and name then name else tostring(id)
	end
	local ok, found = pcall(function()
		return Players:GetUserIdFromNameAsync(text)
	end)
	if ok and found then
		return found, text
	end
	return nil, "There's no Roblox user called " .. text .. "."
end

local function isOwnerId(userId: number): boolean
	local player = Players:GetPlayerByUserId(userId)
	if player then
		return owners[player] == true
	end
	if table.find(Config.Admins, userId) then
		return true
	end
	return game.CreatorType == Enum.CreatorType.User and userId == game.CreatorId
end

-- The panel sends the target button first and the text box second, so a
-- typed name wins over the selected button.
local function whoFrom(args: { string }): string?
	local typed = args[2]
	if typed and typed ~= "" then
		return typed
	end
	return args[1]
end

-- Shared by admin and unadmin: who they mean, and whether they're an owner.
-- Returns the user ID and name, or nil and why not.
local function grantTarget(admin: Player, args: { string }): (number?, string)
	local who = whoFrom(args)
	if not who or who == "" or string.lower(who) == "me" then
		return nil, "Pick a player, or type a username or user ID."
	end
	local userId, nameOrErr = lookUpUser(admin, who)
	if not userId then
		return nil, nameOrErr or "Can't find them."
	end
	local name = nameOrErr or tostring(userId)
	if isOwnerId(userId) then
		return nil,
			name .. " is an owner. Owners come from the game's settings and Config.Admins, so this doesn't change them."
	end
	return userId, name
end

add(
	"admin",
	"Owner",
	"admin <player> <name or user ID>",
	"Make someone an admin. Pick them, or type their username or user ID. It's saved and works in every server.",
	function(admin, args)
		local userId, name = grantTarget(admin, args)
		if not userId then
			return name, false
		end
		if granted[tostring(userId)] then
			return name .. " is already an admin.", false
		end
		local ok, err = saveGrant(userId, { name = name, by = admin.Name, at = os.time() })
		if not ok then
			return err or "Couldn't save that.", false
		end
		return name .. " is now an admin."
	end,
	true
)

add(
	"unadmin",
	"Owner",
	"unadmin <player> <name or user ID>",
	"Take someone's admin away. Works even if they're offline.",
	function(admin, args)
		local userId, name = grantTarget(admin, args)
		if not userId then
			return name, false
		end
		if not granted[tostring(userId)] then
			return name .. " isn't an admin.", false
		end
		local ok, err = saveGrant(userId, nil)
		if not ok then
			return err or "Couldn't save that.", false
		end
		return name .. " is no longer an admin."
	end,
	true
)

add("admins", "Owner", "admins", "List everyone you've made an admin.", function()
	local names = {}
	for _, entry in granted do
		table.insert(names, entry.name)
	end
	table.sort(names)
	if #names == 0 then
		return "You haven't made anyone an admin yet."
	end
	return "Admins: " .. table.concat(names, ", ")
end, true)

---------------------------------------------------------------- running
function AdminService.run(admin: Player, name: string, args: { string }): (boolean, string)
	if not admins[admin] then
		return false, "Admins only"
	end
	local cmd = byName[string.lower(name)]
	if not cmd then
		return false, "Unknown command: " .. name
	end
	if cmd.ownerOnly and not owners[admin] then
		return false, "Only the game's owner can do that"
	end
	currentCategory = cmd.category
	local ok, result, success = pcall(cmd.run, admin, args)
	currentCategory = nil
	if not ok then
		warn("[Admin] " .. name .. " failed: " .. tostring(result))
		return false, "That command failed"
	end
	if success == false then
		return false, tostring(result)
	end
	print(string.format("[Admin] %s ran %s %s -> %s", admin.Name, name, table.concat(args, " "), tostring(result)))
	return true, tostring(result)
end

local function hookChat(player: Player)
	player.Chatted:Connect(function(message)
		if not admins[player] then
			return
		end
		local prefix = string.sub(message, 1, 1)
		if prefix ~= ";" then
			return
		end
		local cleaned = {}
		for _, part in string.split(string.sub(message, 2), " ") do
			if part ~= "" then
				table.insert(cleaned, part)
			end
		end
		local name = table.remove(cleaned, 1)
		if not name then
			return
		end
		local ok, msg = AdminService.run(player, name, cleaned)
		Net.push(player, "toast", { text = msg, kind = if ok then "success" else "error" })
	end)
end
function AdminService.init()
	task.spawn(loadGrants)
	task.spawn(listenForGrants)
	local function onJoin(player: Player)
		hookChat(player)
		owners[player] = computeOwner(player)
		admins[player] = owners[player]
		if admins[player] then
			DataService.markDirty(player)
			return
		end
		local waited = 0
		while not grantsLoaded and waited < 20 do
			waited += task.wait(0.25)
		end
		if granted[tostring(player.UserId)] then
			admins[player] = true
			DataService.markDirty(player)
		end
	end
	Players.PlayerAdded:Connect(onJoin)
	for _, p in Players:GetPlayers() do
		task.spawn(onJoin, p)
	end
	Players.PlayerRemoving:Connect(function(player)
		admins[player] = nil
		owners[player] = nil
		if jails[player] then
			jails[player]:Destroy()
			jails[player] = nil
		end
	end)

	DataService.addViewExtra(function(player, view)
		view.isAdmin = admins[player] == true
		view.isOwner = owners[player] == true
	end)

	Net.handle("admin.commands", function(player)
		if not admins[player] then
			return { ok = false }
		end
		local list = {}
		for _, cmd in commands do
			if cmd.ownerOnly and not owners[player] then
				continue
			end
			table.insert(
				list,
				{ name = cmd.name, category = cmd.category, usage = cmd.usage, description = cmd.description }
			)
		end
		return { ok = true, commands = list }
	end)

	Net.handle("admin.run", function(player, payload)
		if type(payload) ~= "table" or type(payload.command) ~= "string" then
			return { ok = false, err = "Bad request" }
		end
		local args = {}
		for _, a in payload.args or {} do
			if type(a) == "string" or type(a) == "number" then
				table.insert(args, tostring(a))
			end
		end
		local ok, msg = AdminService.run(player, payload.command, args)
		return { ok = ok, msg = msg, err = if ok then nil else msg }
	end)
end

return AdminService
