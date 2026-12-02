-- Minimal fake Roblox environment for running server services under Lune
-- (from Midnight Line via Word Hinge). Only what the services touch on the
-- tested paths is implemented. It copies the Roblox quirks players hit:
--   * DataStores serialize to JSON like the real ones, so nothing survives a
--     rejoin by sharing a table in memory;
--   * Seats: touching a seat never sits you down when CanTouch is off,
--     Seat:Sit is ignored for 3 s after that character left that seat
--     (silently, like Roblox), and a jump gets you out unless JumpPower and
--     JumpHeight are 0.
local serde = require("@lune/serde")
local task = require("@lune/task")

local Mock = {}

---------------------------------------------------------------- signals
local Signal = {}
Signal.__index = Signal
function Signal.new()
	return setmetatable({ handlers = {} }, Signal)
end
function Signal:Connect(fn)
	table.insert(self.handlers, fn)
	local conn = {}
	function conn.Disconnect()
		local i = table.find(self.handlers, fn)
		if i then
			table.remove(self.handlers, i)
		end
	end
	return conn
end
function Signal:Fire(...)
	for _, fn in table.clone(self.handlers) do
		task.spawn(fn, ...)
	end
end
function Signal:Wait()
	local thread = coroutine.running()
	local conn
	conn = self:Connect(function(...)
		conn.Disconnect()
		task.spawn(thread, ...)
	end)
	return coroutine.yield()
end
Mock.Signal = Signal

---------------------------------------------------------------- instances
local Inst = {}
Inst.__index = function(self, key)
	local raw = rawget(self, "_props")[key]
	if raw ~= nil then
		return raw
	end
	if Inst[key] then
		return Inst[key]
	end
	local child = Inst.FindFirstChild(self, key)
	if child then
		return child
	end
	return nil
end
Inst.__newindex = function(self, key, value)
	if key == "Parent" then
		local old = rawget(self, "_props").Parent
		if old then
			local list = rawget(old, "_children")
			local i = table.find(list, self)
			if i then
				table.remove(list, i)
			end
		end
		rawget(self, "_props").Parent = value
		if value then
			table.insert(rawget(value, "_children"), self)
		end
		return
	end
	-- (like Roblox: setting a seated Humanoid's Sit to false gets it out of
	-- the seat, starting that seat's cooldown)
	if key == "Sit" and value == false and rawget(self, "_props").SeatPart then
		Mock.unseat(self)
		return
	end
	rawget(self, "_props")[key] = value
end

function Mock.new(className: string, props: { [string]: any }?)
	local self =
		setmetatable({ _props = { ClassName = className, Name = className }, _children = {}, _attrs = {} }, Inst)
	if className == "BindableEvent" then
		self._props.Event = Signal.new()
	elseif className == "RemoteEvent" or className == "UnreliableRemoteEvent" then
		self._props.OnServerEvent = Signal.new()
		self._props.fired = {}
	elseif className == "Seat" then
		self._props.Occupant = nil
		self._props.CanTouch = true
		self._props.Disabled = false
		self._props.leftAt = {} -- [humanoid] = clock time it left this seat
	elseif className == "TeleportOptions" then
		self._props.SetTeleportData = function(this, data)
			rawget(this, "_props").teleportData = data
		end
	end
	for k, v in props or {} do
		self[k] = v
	end
	return self
end

function Inst:FindFirstChild(name)
	for _, c in rawget(self, "_children") do
		if rawget(c, "_props").Name == name then
			return c
		end
	end
	return nil
end
function Inst:WaitForChild(name)
	return Inst.FindFirstChild(self, name)
end
function Inst:GetChildren()
	return table.clone(rawget(self, "_children"))
end
local BASE = {
	Seat = "BasePart",
	Part = "BasePart",
	BasePart = "BasePart",
	Model = "PVInstance",
}
function Inst:IsA(className)
	local own = rawget(self, "_props").ClassName
	return own == className or BASE[own] == className
end
function Inst:FindFirstChildOfClass(className)
	for _, c in rawget(self, "_children") do
		if rawget(c, "_props").ClassName == className then
			return c
		end
	end
	return nil
end
function Inst:GetDescendants()
	local out = {}
	local function walk(node)
		for _, c in rawget(node, "_children") do
			table.insert(out, c)
			walk(c)
		end
	end
	walk(self)
	return out
end
function Inst:Destroy()
	self.Parent = nil
end
function Inst:SetAttribute(k, v)
	rawget(self, "_attrs")[k] = v
end
function Inst:GetAttribute(k)
	return rawget(self, "_attrs")[k]
end
function Inst:Fire(...)
	self.Event:Fire(...)
end
function Inst:FireClient(player, event, data)
	table.insert(rawget(self, "_props").fired, { player = player, event = event, data = data })
end
function Inst:FireAllClients(event, data)
	table.insert(rawget(self, "_props").fired, { player = "all", event = event, data = data })
end

---------------------------------------------------------------- seats
-- The clock seats measure their cooldown with (tests advance it).
Mock.seatClock = os.clock
Mock.SeatCooldown = 3

-- Server-side Seat:Sit(humanoid). Like Roblox, a sit into a seat this
-- character left less than 3 s ago is ignored without an error.
function Inst:Sit(humanoid)
	local props = rawget(self, "_props")
	assert(props.ClassName == "Seat", "Sit is a Seat method")
	if props.Disabled or props.Occupant ~= nil then
		return
	end
	local left = props.leftAt[humanoid]
	if left and Mock.seatClock() - left < Mock.SeatCooldown then
		return
	end
	local old = humanoid.SeatPart
	if old and old ~= self then
		Mock.unseat(humanoid)
	end
	props.Occupant = humanoid
	humanoid.SeatPart = self
	humanoid.Sit = true
end

-- A character touching the seat (walking into it).
function Mock.touchSeat(seat, humanoid)
	if seat.CanTouch then
		seat:Sit(humanoid)
	end
end

-- Leaves whatever seat the humanoid is in, starting that seat's cooldown.
function Mock.unseat(humanoid)
	local seat = humanoid.SeatPart
	if seat then
		rawget(seat, "_props").Occupant = nil
		rawget(seat, "_props").leftAt[humanoid] = Mock.seatClock()
	end
	humanoid.SeatPart = nil
	humanoid.Sit = false
end

-- The player pressed jump. Seated characters get out unless jumping is off.
function Mock.jump(humanoid)
	if humanoid.SeatPart and (humanoid.JumpPower > 0 or humanoid.JumpHeight > 0) then
		Mock.unseat(humanoid)
	end
end

function Mock.humanoid(props: { [string]: any }?)
	local h = Mock.new("Humanoid", { JumpPower = 50, JumpHeight = 7.2, Health = 100, Sit = false })
	for k, v in props or {} do
		h[k] = v
	end
	return h
end

---------------------------------------------------------------- services
function Mock.environment(sharedNode)
	local offset = 1000
	local function now()
		return os.clock() + offset
	end
	local services = {}

	local players = Mock.new("Players")
	players._props.PlayerAdded = Signal.new()
	players._props.PlayerRemoving = Signal.new()
	players._props.list = {}
	function players:GetPlayers()
		return table.clone(rawget(self, "_props").list)
	end
	function players:GetPlayerByUserId(id)
		for _, p in rawget(self, "_props").list do
			if p.UserId == id then
				return p
			end
		end
		return nil
	end
	services.Players = players

	local rs = Mock.new("ReplicatedStorage")
	local realFind = Inst.FindFirstChild
	rs._props.WaitForChild = function(self, name)
		if name == "Shared" then
			return sharedNode
		end
		return realFind(self, name)
	end
	services.ReplicatedStorage = rs

	services.RunService = {
		IsServer = function()
			return true
		end,
		-- (tests set RunService.studio = false to act like a live server)
		IsStudio = function(self)
			return self.studio ~= false
		end,
		Heartbeat = Signal.new(),
	}

	local stores = {}
	-- Values are stored as JSON, like the real DataStore, so a later load
	-- gets a fresh copy and never the table the server is still holding.
	local function encode(v)
		return if v == nil then nil else serde.encode("json", v)
	end
	local function decode(v)
		return if v == nil then nil else serde.decode("json", v)
	end
	local function makeStore()
		local data = {}
		return {
			data = data,
			UpdateAsync = function(_, key, fn)
				local result = fn(decode(data[key]))
				if result ~= nil then
					data[key] = encode(result)
				end
				return result
			end,
			GetAsync = function(_, key)
				return decode(data[key])
			end,
			SetAsync = function(_, key, value)
				data[key] = encode(value)
			end,
			-- (an OrderedDataStore's page: numbers sorted, like the real one)
			GetSortedAsync = function(_, ascending, pageSize)
				local list = {}
				for k, v in data do
					local n = decode(v)
					if type(n) == "number" then
						table.insert(list, { key = k, value = n })
					end
				end
				table.sort(list, function(a, b)
					if ascending then
						return a.value < b.value
					end
					return a.value > b.value
				end)
				local page = {}
				for i = 1, math.min(pageSize or 50, #list) do
					page[i] = list[i]
				end
				return {
					GetCurrentPage = function()
						return page
					end,
					IsFinished = true,
				}
			end,
		}
	end
	services.DataStoreService = {
		GetDataStore = function(_, name)
			stores[name] = stores[name] or makeStore()
			return stores[name]
		end,
		GetOrderedDataStore = function(_, name)
			stores[name] = stores[name] or makeStore()
			return stores[name]
		end,
	}
	local guid = 0
	services.HttpService = {
		GenerateGUID = function()
			guid += 1
			return "guid-" .. guid
		end,
	}
	services.MarketplaceService = {
		PromptGamePassPurchaseFinished = Signal.new(),
		UserOwnsGamePassAsync = function()
			return false
		end,
	}
	services.PolicyService = {
		GetPolicyInfoForPlayerAsync = function()
			return { ArePaidRandomItemsRestricted = false }
		end,
	}
	services.TextService = {
		FilterStringAsync = function(_, text)
			return {
				GetNonChatStringForBroadcastAsync = function()
					return text
				end,
			}
		end,
	}
	services.CollectionService = { AddTag = function() end }
	services.Lighting = Mock.new("Lighting")
	services.ServerStorage = Mock.new("ServerStorage")
	-- ServerScriptService.Common: the shared server modules (tests set
	-- Mock.commonNode to H.node("src/server/common"))
	local sss = Mock.new("ServerScriptService")
	local findIn = Inst.FindFirstChild
	sss._props.WaitForChild = function(self, name)
		if name == "Common" and Mock.commonNode then
			return Mock.commonNode
		end
		return findIn(self, name)
	end
	services.ServerScriptService = sss

	-- Teleports are recorded instead of performed.
	local teleports = {}
	services.TeleportService = {
		teleports = teleports,
		TeleportInitFailed = Signal.new(),
		TeleportAsync = function(_, placeId, players, options)
			table.insert(teleports, { placeId = placeId, players = players, options = options })
			return {}
		end,
	}
	-- MemoryStore hash maps: plain tables (tests read env.services.MemoryStoreService.maps).
	local maps = {}
	services.MemoryStoreService = {
		maps = maps,
		GetHashMap = function(_, name)
			maps[name] = maps[name] or {}
			local t = maps[name]
			return {
				SetAsync = function(_, key, value)
					t[key] = value
					return true
				end,
				GetAsync = function(_, key)
					return t[key]
				end,
			}
		end,
	}
	services.AssetService = {
		GetGamePlacesAsync = function()
			local page = {
				{ Name = "Depot", PlaceId = 111 },
				{ Name = "Shift", PlaceId = 222 },
			}
			return {
				IsFinished = true,
				GetCurrentPage = function()
					return page
				end,
				AdvanceToNextPageAsync = function() end,
			}
		end,
	}

	local game = {
		PlaceId = 111,
		PrivateServerId = "",
		JobId = "test-job",
		CreatorType = "CreatorType.User",
		CreatorId = 101,
		GetService = function(_, name)
			return assert(services[name], "service not mocked: " .. name)
		end,
		BindToClose = function() end,
	}
	-- Workspace is a real mock instance, so models can be parented to it.
	local workspace = Mock.new("Workspace")
	workspace:SetAttribute("DCPlace", "Depot")
	workspace._props.GetServerTimeNow = function()
		return now()
	end
	services.Workspace = workspace
	local RandomLib = {
		new = function(seed)
			local state = seed or math.random(1, 1e9)
			local r = {}
			local function nextFloat()
				state = (state * 1103515245 + 12345) % 2147483648
				return state / 2147483648
			end
			function r:NextNumber(a, b)
				local x = nextFloat()
				if a then
					return a + (b - a) * x
				end
				return x
			end
			function r:NextInteger(a, b)
				return a + math.floor(nextFloat() * (b - a + 1))
			end
			return r
		end,
	}
	local EnumProxy = setmetatable({}, {
		__index = function(_, enumName)
			return setmetatable({}, {
				__index = function(_, item)
					return enumName .. "." .. item
				end,
			})
		end,
	})

	return {
		game = game,
		workspace = workspace,
		Instance = { new = Mock.new },
		Enum = EnumProxy,
		Random = RandomLib,
		services = services,
		stores = stores,
		advance = function(seconds)
			offset += seconds
		end,
	}
end

function Mock.player(env, userId: number, name: string)
	local p = Mock.new("Player", { Name = name, DisplayName = name, UserId = userId })
	p._props.CharacterAdded = Signal.new()
	p._props.Parent = env.services.Players
	p._props.Kick = function(_, msg)
		error("kicked: " .. tostring(msg))
	end
	p._props.IsInGroup = function()
		return false
	end
	p._props.GetRankInGroup = function()
		return 0
	end
	p._props.Chatted = Signal.new()
	-- teleport data arriving with the player (tests set p._props.joinData)
	p._props.GetJoinData = function(self)
		return self._props.joinData or {}
	end
	table.insert(env.services.Players._props.list, p)
	return p
end

return Mock
