-- Minimal fake Roblox environment for running server services under Lune
-- (from Midnight Line, plus ServerStorage for the word data).
-- Only what the services touch on the tested paths is implemented.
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
function Inst:IsA(className)
	return rawget(self, "_props").ClassName == className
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

---------------------------------------------------------------- services
function Mock.environment(sharedNode, dataNode)
	Mock.dataNode = dataNode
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
		IsStudio = function()
			return true
		end,
		Heartbeat = Signal.new(),
	}

	local stores = {}
	local function makeStore()
		local data = {}
		return {
			data = data,
			UpdateAsync = function(_, key, fn)
				local result = fn(data[key])
				if result ~= nil then
					data[key] = result
				end
				return result
			end,
			GetAsync = function(_, key)
				return data[key]
			end,
			SetAsync = function(_, key, value)
				data[key] = value
			end,
			GetSortedAsync = function()
				error("not mocked")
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
	-- ServerStorage: the word data folder is the real repo folder.
	local serverStorage = Mock.new("ServerStorage")
	serverStorage._props.WaitForChild = function(self, name)
		if name == "HingeData" then
			return Mock.dataNode
		end
		return realFind(self, name)
	end
	services.ServerStorage = serverStorage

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
	services.AssetService = {
		GetGamePlacesAsync = function()
			local page = {
				{ Name = "Station", PlaceId = 111 },
				{ Name = "Train", PlaceId = 222 },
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
	local workspaceAttrs = { MidnightPlace = "Station" }
	local workspace = {
		GetServerTimeNow = function()
			return now()
		end,
		GetAttribute = function(_, k)
			return workspaceAttrs[k]
		end,
		SetAttribute = function(_, k, v)
			workspaceAttrs[k] = v
		end,
	}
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
	table.insert(env.services.Players._props.list, p)
	return p
end

return Mock
