-- Networking for both places (from Word Hinge, which took it from Midnight
-- Line), with two channels added for the van:
--   * "Invoke" (RemoteFunction): client requests that want an answer (buy a
--     card, claim a gift). Per-player rate limit.
--   * "Push" (RemoteEvent): reliable server -> client events (spawns,
--     defeats, payouts, offers).
--   * "Act" (RemoteEvent): reliable client -> server actions that need no
--     answer (a shot fired at time T, a task step). Its own rate limit.
--   * "Stream" (UnreliableRemoteEvent): the van's state snapshots (server ->
--     client, about 20 a second) and station input (client -> server, at
--     most 30 a second). Payloads are buffers; Roblox drops any unreliable
--     payload over 1,000 bytes, so senders keep under Net.StreamMaxBytes.
-- Every handler validates its own input. The server never trusts a client
-- for cash, payouts, rolls, damage or purchases.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Net = {}

local IS_SERVER = RunService:IsServer()
local RATE_WINDOW = 1

-- Max requests per player per second. Tests set these to math.huge.
Net.RateLimit = 30
Net.ActRateLimit = 45
Net.StreamRateLimit = 35
-- Unreliable payloads above 1,000 bytes are dropped by Roblox; stay clear.
Net.StreamMaxBytes = 900

local folder: Folder
local invoke: RemoteFunction
local push: RemoteEvent
local act: RemoteEvent
local stream: any -- UnreliableRemoteEvent

local function make(className: string, name: string): any
	local r = Instance.new(className)
	r.Name = name
	r.Parent = folder
	return r
end

if IS_SERVER then
	folder = ReplicatedStorage:FindFirstChild("Remotes") :: Folder
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = "Remotes"
		folder.Parent = ReplicatedStorage
	end
	invoke = make("RemoteFunction", "Invoke")
	push = make("RemoteEvent", "Push")
	act = make("RemoteEvent", "Act")
	stream = make("UnreliableRemoteEvent", "Stream")
else
	folder = ReplicatedStorage:WaitForChild("Remotes") :: Folder
	invoke = folder:WaitForChild("Invoke") :: RemoteFunction
	push = folder:WaitForChild("Push") :: RemoteEvent
	act = folder:WaitForChild("Act") :: RemoteEvent
	stream = folder:WaitForChild("Stream")
end

-- A per-player counter for one channel. Returns true while under the limit.
local function limiter()
	local rate: { [Player]: { start: number, count: number } } = {}
	if IS_SERVER then
		Players.PlayerRemoving:Connect(function(player)
			rate[player] = nil
		end)
	end
	return function(player: Player, limit: number): boolean
		local now = os.clock()
		local r = rate[player]
		if not r or now - r.start > RATE_WINDOW then
			r = { start = now, count = 0 }
			rate[player] = r
		end
		r.count += 1
		return r.count <= limit
	end
end

---------------------------------------------------------------- server side
local handlers: { [string]: (Player, any) -> any } = {}
local actHandlers: { [string]: (Player, any) -> () } = {}
local streamHandlers: { (Player, buffer) -> () } = {}

function Net.handle(action: string, fn: (Player, any) -> any)
	assert(IS_SERVER, "Net.handle is server only")
	assert(not handlers[action], "duplicate handler " .. action)
	handlers[action] = fn
end

function Net.onAct(action: string, fn: (Player, any) -> ())
	assert(IS_SERVER, "Net.onAct is server only")
	assert(not actHandlers[action], "duplicate act handler " .. action)
	actHandlers[action] = fn
end

-- Station input from clients: (player, buffer).
function Net.onStream(fn: (Player, buffer) -> ())
	assert(IS_SERVER, "Net.onStream is server only")
	table.insert(streamHandlers, fn)
end

-- For tests: call a handler directly, the way the remote would.
function Net.call(player: Player, action: string, payload: any): any
	return (invoke :: any).OnServerInvoke(player, action, payload)
end

-- For tests: run an act handler the way the remote would.
function Net.callAct(player: Player, action: string, payload: any)
	local h = actHandlers[action]
	if h then
		h(player, payload)
	end
end

-- For tests and the leak audit: every reliable push goes through here.
local pushWatchers: { (Player, string, any) -> () } = {}
function Net.watchPushes(fn: (Player, string, any) -> ()): () -> ()
	table.insert(pushWatchers, fn)
	return function()
		local i = table.find(pushWatchers, fn)
		if i then
			table.remove(pushWatchers, i)
		end
	end
end

if IS_SERVER then
	local invokeOk = limiter()
	local actOk = limiter()
	local streamOk = limiter()

	invoke.OnServerInvoke = function(player: Player, action: any, payload: any)
		if type(action) ~= "string" then
			return { ok = false, err = "Bad request" }
		end
		local handler = handlers[action]
		if not handler then
			return { ok = false, err = "Unknown action" }
		end
		if not invokeOk(player, Net.RateLimit) then
			return { ok = false, err = "Slow down." }
		end
		local ok, result = pcall(handler, player, payload)
		if not ok then
			warn(string.format("[Net] %s failed for %s: %s", action, player.Name, tostring(result)))
			return { ok = false, err = "Something went wrong. Try again." }
		end
		if type(result) ~= "table" then
			return { ok = true }
		end
		return result
	end

	act.OnServerEvent:Connect(function(player: Player, action: any, payload: any)
		if type(action) ~= "string" then
			return
		end
		local handler = actHandlers[action]
		if not handler or not actOk(player, Net.ActRateLimit) then
			return
		end
		local ok, err = pcall(handler, player, payload)
		if not ok then
			warn(string.format("[Net] act %s failed for %s: %s", action, player.Name, tostring(err)))
		end
	end)

	stream.OnServerEvent:Connect(function(player: Player, data: any)
		if typeof(data) ~= "buffer" or buffer.len(data) > Net.StreamMaxBytes then
			return
		end
		if not streamOk(player, Net.StreamRateLimit) then
			return
		end
		for _, fn in streamHandlers do
			local ok, err = pcall(fn, player, data)
			if not ok then
				warn("[Net] stream handler failed: " .. tostring(err))
			end
		end
	end)
end

local function watched(player: Player, event: string, data: any)
	for _, fn in pushWatchers do
		fn(player, event, data)
	end
end

function Net.push(player: Player, event: string, data: any)
	if player.Parent then
		watched(player, event, data)
		push:FireClient(player, event, data)
	end
end

function Net.pushMany(players: { Player }, event: string, data: any)
	for _, player in players do
		Net.push(player, event, data)
	end
end

function Net.broadcast(event: string, data: any)
	for _, player in Players:GetPlayers() do
		watched(player, event, data)
	end
	push:FireAllClients(event, data)
end

-- Van snapshots to everyone (unreliable; the newest one wins).
function Net.streamAll(data: buffer)
	assert(buffer.len(data) <= Net.StreamMaxBytes, "stream payload too big")
	stream:FireAllClients(data)
end

---------------------------------------------------------------- client side
local listeners: { [string]: { (any) -> () } } = {}
local queued: { [string]: { any } } = {}
local streamListeners: { (buffer) -> () } = {}

function Net.invoke(action: string, payload: any?): any
	local ok, result = pcall(function()
		return invoke:InvokeServer(action, payload)
	end)
	if not ok or type(result) ~= "table" then
		return { ok = false, err = "Connection problem. Try again." }
	end
	return result
end

function Net.act(action: string, payload: any?)
	act:FireServer(action, payload)
end

function Net.sendStream(data: buffer)
	assert(buffer.len(data) <= Net.StreamMaxBytes, "stream payload too big")
	stream:FireServer(data)
end

function Net.on(event: string, fn: (any) -> ())
	listeners[event] = listeners[event] or {}
	table.insert(listeners[event], fn)
	local pending = queued[event]
	if pending then
		queued[event] = nil
		for _, data in pending do
			task.spawn(fn, data)
		end
	end
end

function Net.onSnapshot(fn: (buffer) -> ())
	table.insert(streamListeners, fn)
end

if not IS_SERVER then
	push.OnClientEvent:Connect(function(event: string, data: any)
		local list = listeners[event]
		if list then
			for _, fn in list do
				task.spawn(fn, data)
			end
		else
			queued[event] = queued[event] or {}
			table.insert(queued[event], data)
		end
	end)
	stream.OnClientEvent:Connect(function(data: any)
		if typeof(data) ~= "buffer" then
			return
		end
		for _, fn in streamListeners do
			fn(data)
		end
	end)
end

return Net
