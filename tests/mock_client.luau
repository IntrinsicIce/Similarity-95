-- Client-side fake Roblox for UI smoke tests (from Word Hinge). Instances are real Lune
-- instances (so every property name and value type is checked against the
-- Roblox API) wrapped in a proxy that adds events, tweens and a few methods
-- Lune doesn't implement.
local roblox = require("@lune/roblox")
local task = require("@lune/task")

local MockClient = {}

MockClient.errors = {} :: { string }

local function record(err)
	local msg = tostring(err) .. "\n" .. debug.traceback()
	table.insert(MockClient.errors, msg)
	print("  !! " .. tostring(err))
end

-- task library whose spawned functions report errors to MockClient.errors.
local function guard(fn)
	if type(fn) ~= "function" then
		return fn
	end
	return function(...)
		local ok, err = xpcall(fn, function(e)
			return tostring(e) .. "\n" .. debug.traceback()
		end, ...)
		if not ok then
			record(err)
		end
	end
end
MockClient.task = {
	spawn = function(fn, ...)
		if type(fn) == "thread" then
			return task.spawn(fn, ...)
		end
		return task.spawn(guard(fn), ...)
	end,
	defer = function(fn, ...)
		return task.defer(guard(fn), ...)
	end,
	delay = function(t, fn, ...)
		return task.delay(t, guard(fn), ...)
	end,
	wait = task.wait,
	cancel = task.cancel,
}

---------------------------------------------------------------- signals
local Signal = {}
Signal.__index = Signal
function Signal.new()
	return setmetatable({ handlers = {}, waiting = {} }, Signal)
end
function Signal:Connect(fn)
	local entry = { fn = fn }
	table.insert(self.handlers, entry)
	return {
		Disconnect = function()
			local i = table.find(self.handlers, entry)
			if i then
				table.remove(self.handlers, i)
			end
		end,
	}
end
function Signal:Fire(...)
	for _, entry in table.clone(self.handlers) do
		MockClient.task.spawn(entry.fn, ...)
	end
	local waiting = self.waiting
	self.waiting = {}
	for _, thread in waiting do
		task.spawn(thread, ...)
	end
end
function Signal:Wait()
	table.insert(self.waiting, coroutine.running())
	return coroutine.yield()
end
MockClient.Signal = Signal

---------------------------------------------------------------- proxies
local EVENTS = {
	Activated = true,
	InputBegan = true,
	InputChanged = true,
	InputEnded = true,
	MouseEnter = true,
	MouseLeave = true,
	MouseButton1Down = true,
	MouseButton1Up = true,
	MouseButton1Click = true,
	Changed = true,
	AncestryChanged = true,
	CharacterAdded = true,
	FocusLost = true,
	Focused = true,
	Triggered = true,
	Destroying = true,
	ChildAdded = true,
	Died = true,
	PromptButtonHoldBegan = true,
	DescendantAdded = true,
	DescendantRemoving = true,
	ChildRemoved = true,
	Ended = true,
	Touched = true,
}

-- Seat occupancy (Lune has no physics, so Seat:Sit is emulated).
local seatOf = setmetatable({}, { __mode = "k" }) -- real humanoid -> real seat
-- Like Roblox, a character can't sit back in the seat it just left for
-- about 3 seconds (Seat docs): Sit() quietly does nothing until then.
MockClient.SeatCooldown = 3
MockClient.clock = os.clock
local leftSeat = setmetatable({}, { __mode = "k" }) -- real humanoid -> { seat, t }

local proxyOf = setmetatable({}, { __mode = "k" }) -- real -> proxy
local realOf = setmetatable({}, { __mode = "k" }) -- proxy -> real
local signalsOf = setmetatable({}, { __mode = "k" })
local tagSignals: { [string]: { added: any, removed: any } } = {}

local function tagSignal(tag)
	tagSignals[tag] = tagSignals[tag] or { added = Signal.new(), removed = Signal.new() }
	return tagSignals[tag]
end
MockClient.tagSignal = tagSignal

local wrap
local function M_unwrapReal(v)
	if type(v) == "table" and realOf[v] then
		return realOf[v]
	end
	return v
end
local function unwrap(v)
	if type(v) == "table" and realOf[v] then
		return realOf[v]
	end
	return v
end
local function wrapResult(v)
	if typeof(v) == "Instance" then
		return wrap(v)
	elseif type(v) == "table" then
		local out = {}
		for k, x in v do
			out[k] = wrapResult(x)
		end
		return out
	end
	return v
end

local ProxyMeta = {}
local CUSTOM = {}
local destroyed = setmetatable({}, { __mode = "k" })

function CUSTOM.WaitForChild(self, name)
	return wrapResult(realOf[self]:FindFirstChild(name))
end
function CUSTOM.GetPropertyChangedSignal(self, prop)
	local sigs = signalsOf[self]
	local key = "prop:" .. prop
	sigs[key] = sigs[key] or Signal.new()
	return sigs[key]
end
function CUSTOM.GetAttributeChangedSignal(self, attr)
	local sigs = signalsOf[self]
	local key = "attr:" .. attr
	sigs[key] = sigs[key] or Signal.new()
	return sigs[key]
end
-- Text box focus. MockClient.focused mirrors UserInputService:GetFocusedTextBox().
function CUSTOM.CaptureFocus(self)
	local current = MockClient.focused
	if current == self then
		return
	end
	if current and signalsOf[current] then
		MockClient.focused = nil
		ProxyMeta.__index(current, "FocusLost"):Fire(false, nil)
	end
	MockClient.focused = self
	ProxyMeta.__index(self, "Focused"):Fire()
end
function CUSTOM.ReleaseFocus(self, enterPressed, input)
	if MockClient.focused ~= self then
		return
	end
	MockClient.focused = nil
	ProxyMeta.__index(self, "FocusLost"):Fire(enterPressed == true, input)
end
function CUSTOM.IsFocused(self)
	return MockClient.focused == self
end
MockClient.tagged = {} :: { [string]: { any } }
function CUSTOM.AddTag(self, tag)
	realOf[self]:AddTag(tag)
	MockClient.tagged[tag] = MockClient.tagged[tag] or {}
	table.insert(MockClient.tagged[tag], self)
	tagSignal(tag).added:Fire(self)
end
function CUSTOM.RemoveTag(self, tag)
	realOf[self]:RemoveTag(tag)
	tagSignal(tag).removed:Fire(self)
end
function CUSTOM.PlayLocalSound() end
-- Roblox fires a seat's Occupant changed signal when someone sits or gets up.
local function occupantChanged(realSeat)
	if not realSeat then
		return
	end
	local proxy = wrap(realSeat)
	local sig = signalsOf[proxy] and signalsOf[proxy]["prop:Occupant"]
	if sig then
		sig:Fire()
	end
end
function CUSTOM.Sit(self, humanoid)
	local h = realOf[humanoid] or humanoid
	local left = leftSeat[h]
	if left and left.seat == realOf[self] and MockClient.clock() - left.t < MockClient.SeatCooldown then
		return
	end
	seatOf[h] = realOf[self]
	occupantChanged(realOf[self])
end
function CUSTOM.Raycast()
	return nil
end
function CUSTOM.SetTeleportData() end
MockClient.seatOf = seatOf

-- Attribute changes fire GetAttributeChangedSignal, as in Roblox.
function CUSTOM.SetAttribute(self, name, value)
	local real = realOf[self]
	local old = real:GetAttribute(name)
	real:SetAttribute(name, unwrap(value))
	local sig = signalsOf[self]["attr:" .. name]
	if sig and old ~= real:GetAttribute(name) then
		sig:Fire()
	end
end

-- Sounds, particles and voices do nothing under Lune.
function CUSTOM.Play() end
function CUSTOM.Stop() end
function CUSTOM.Pause() end
function CUSTOM.Resume() end
function CUSTOM.Emit() end
function CUSTOM.LoadAsync()
	return roblox.Enum.AssetFetchStatus.Failure
end
function CUSTOM.ScaleTo() end

-- Model pivots (Lune has WorldPivot but not the methods).
local function pivotOf(real)
	if real:IsA("BasePart") then
		return real.CFrame
	end
	local pp = real.PrimaryPart
	if pp then
		return pp.CFrame
	end
	local ok, wp = pcall(function()
		return real.WorldPivot
	end)
	return if ok and wp then wp else roblox.CFrame.new()
end
function CUSTOM.GetPivot(self)
	return pivotOf(realOf[self])
end
function CUSTOM.PivotTo(self, cf)
	local real = realOf[self]
	cf = unwrap(cf)
	if real:IsA("BasePart") then
		real.CFrame = cf
		return
	end
	local delta = cf * pivotOf(real):Inverse()
	for _, d in real:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = delta * d.CFrame
		end
	end
	if not real.PrimaryPart then
		real.WorldPivot = cf
	end
end
-- Humanoid:MoveTo arrives at once in tests: the character's root ends on
-- the target and everything else moves with it.
MockClient.moveTargets = {} :: { any }
function CUSTOM.MoveTo(self, target)
	local real = realOf[self]
	target = unwrap(target)
	table.insert(MockClient.moveTargets, target)
	local model = real.Parent
	local root = model and model:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local delta = target - root.CFrame.Position
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			d.CFrame = d.CFrame + delta
		end
	end
end
function CUSTOM.GetBoundingBox(self)
	local real = realOf[self]
	local lo, hi = nil, nil
	for _, d in real:GetDescendants() do
		if d:IsA("BasePart") then
			local half = d.Size / 2
			local a, b = d.CFrame.Position - half, d.CFrame.Position + half
			lo = if lo then lo:Min(a) else a
			hi = if hi then hi:Max(b) else b
		end
	end
	if not lo then
		return pivotOf(real), roblox.Vector3.new(0, 0, 0)
	end
	return roblox.CFrame.new((lo + hi) / 2), hi - lo
end
-- Roblox drops destroyed instances from CollectionService and lets you call
-- Destroy twice; mirror both.
function CUSTOM.Destroy(self)
	local real = realOf[self]
	if destroyed[real] then
		return
	end
	local all = real:GetDescendants()
	table.insert(all, real)
	for _, d in all do
		destroyed[d] = true
		for _, tag in d:GetTags() do
			-- synchronous so the animator never touches a dead instance
			for _, entry in table.clone(tagSignal(tag).removed.handlers) do
				entry.fn(wrap(d))
			end
		end
	end
	real:Destroy()
end

ProxyMeta.__index = function(self, key)
	if EVENTS[key] then
		local sigs = signalsOf[self]
		sigs[key] = sigs[key] or Signal.new()
		return sigs[key]
	end
	if key == "AbsoluteSize" then
		return roblox.Vector2.new(1280, 720)
	end
	if key == "AbsolutePosition" then
		return roblox.Vector2.new(0, 0)
	end
	if CUSTOM[key] then
		return CUSTOM[key]
	end
	local real = realOf[self]
	-- Roblox keeps Position and CFrame in sync; Lune stores them apart.
	if key == "Position" and not destroyed[real] and real:IsA("BasePart") then
		return real.CFrame.Position
	end
	if key == "SeatPart" and real:IsA("Humanoid") then
		return wrap(seatOf[real])
	end
	if key == "Occupant" and real:IsA("Seat") then
		for h, seat in seatOf do
			if seat == real then
				return wrap(h)
			end
		end
		return nil
	end
	if destroyed[real] then
		-- Roblox still lets you read a destroyed instance; Lune doesn't.
		if key == "Parent" then
			return nil
		end
		return function() end
	end
	local v = real[key]
	if type(v) == "function" then
		return function(_, ...)
			local args = table.pack(...)
			for i = 1, args.n do
				args[i] = unwrap(args[i])
			end
			return wrapResult(v(real, table.unpack(args, 1, args.n)))
		end
	end
	return wrapResult(v)
end
-- Parenting fires ChildAdded on the new parent and DescendantAdded up the
-- tree, as Roblox does (only where something listens).
local function announceParented(real)
	local parent = real.Parent
	if not parent then
		return
	end
	local pp = proxyOf[parent]
	if pp and signalsOf[pp].ChildAdded then
		signalsOf[pp].ChildAdded:Fire(wrap(real))
	end
	local added = { real }
	for _, d in real:GetDescendants() do
		table.insert(added, d)
	end
	local node = parent
	while node do
		local np = proxyOf[node]
		local sig = np and signalsOf[np].DescendantAdded
		if sig then
			for _, d in added do
				sig:Fire(wrap(d))
			end
		end
		node = node.Parent
	end
end

ProxyMeta.__newindex = function(self, key, value)
	if destroyed[realOf[self]] then
		return
	end
	local real = realOf[self]
	if key == "Parent" then
		real.Parent = unwrap(value)
		announceParented(real)
		local sig = signalsOf[self]["prop:Parent"]
		if sig then
			sig:Fire()
		end
		return
	end
	if key == "Position" and real:IsA("BasePart") then
		real.CFrame = roblox.CFrame.new(unwrap(value)) * (real.CFrame - real.CFrame.Position)
		return
	end
	if (key == "Jump" and value == true or key == "Sit" and value == false) and real:IsA("Humanoid") then
		local was = seatOf[real]
		seatOf[real] = nil
		if was then
			leftSeat[real] = { seat = was, t = MockClient.clock() }
		end
		occupantChanged(was)
	end
	local sig = signalsOf[self]["prop:" .. key]
	if not sig then
		real[key] = unwrap(value)
		return
	end
	-- Someone listens for changes: fire only if the value really changed.
	local ok, old = pcall(function()
		return real[key]
	end)
	real[key] = unwrap(value)
	if not ok or old ~= real[key] then
		sig:Fire()
	end
end
ProxyMeta.__tostring = function(self)
	return "Proxy(" .. tostring(realOf[self]) .. ")"
end

function wrap(real)
	if real == nil then
		return nil
	end
	local p = proxyOf[real]
	if p then
		return p
	end
	p = setmetatable({}, ProxyMeta)
	proxyOf[real] = p
	realOf[p] = real
	signalsOf[p] = {}
	return p
end
MockClient.wrap = wrap
MockClient.unwrap = unwrap
-- Lets a plain table stand in for a real instance when it is assigned to a
-- property (for example a fake ReplicatedStorage used as a Parent).
function MockClient.alias(tbl, real)
	realOf[tbl] = M_unwrapReal(real)
end

local function newInstance(className: string)
	if className == "BindableEvent" then
		local e = { Event = Signal.new() }
		function e:Fire(...)
			self.Event:Fire(...)
		end
		function e:Destroy() end
		return e
	end
	return wrap(roblox.Instance.new(className))
end

---------------------------------------------------------------- environment
function MockClient.environment(sharedNode, server: (string, any) -> any)
	local services = {}
	local playerGui = newInstance("Folder")
	playerGui.Name = "PlayerGui"
	local playerAttrs = {}
	local playerAttrSignals = {}
	local localPlayer
	localPlayer = {
		Name = "Tester",
		DisplayName = "Tester",
		UserId = 101,
		Character = nil,
		Parent = true,
		CameraMode = roblox.Enum.CameraMode.LockFirstPerson,
		CameraMinZoomDistance = 0.5,
		CameraMaxZoomDistance = 0.5,
		CharacterAdded = Signal.new(),
		WaitForChild = function(_, name)
			if name == "PlayerGui" then
				return playerGui
			end
			return nil
		end,
		GetAttribute = function(_, k)
			return playerAttrs[k]
		end,
		SetAttribute = function(_, k, v)
			playerAttrs[k] = v
			if playerAttrSignals[k] then
				playerAttrSignals[k]:Fire()
			end
		end,
		GetAttributeChangedSignal = function(_, k)
			playerAttrSignals[k] = playerAttrSignals[k] or Signal.new()
			return playerAttrSignals[k]
		end,
	}
	MockClient.playerGui = playerGui
	MockClient.localPlayer = localPlayer
	MockClient.otherPlayers = {}

	services.Players = {
		LocalPlayer = localPlayer,
		PlayerAdded = Signal.new(),
		PlayerRemoving = Signal.new(),
		GetPlayers = function()
			local list = { localPlayer }
			for _, p in MockClient.otherPlayers do
				table.insert(list, p)
			end
			return list
		end,
		GetPlayerByUserId = function(_, id)
			for _, p in services.Players.GetPlayers() do
				if p.UserId == id then
					return p
				end
			end
			return nil
		end,
	}

	local push = { OnClientEvent = Signal.new() }
	local invoke = {
		InvokeServer = function(_, action, payload)
			task.wait()
			return server(action, payload)
		end,
	}
	-- Actions (reliable) and stream (unreliable) sent by the client are
	-- recorded for tests; the server's snapshots are fired with
	-- MockClient.snapshot.
	MockClient.acts = {}
	MockClient.streamed = {}
	local act = {
		FireServer = function(_, action, payload)
			table.insert(MockClient.acts, { action = action, payload = payload })
		end,
	}
	local stream = {
		OnClientEvent = Signal.new(),
		FireServer = function(_, data)
			table.insert(MockClient.streamed, data)
		end,
	}
	local remotes = {
		WaitForChild = function(_, name)
			if name == "Invoke" then
				return invoke
			elseif name == "Act" then
				return act
			elseif name == "Stream" then
				return stream
			end
			return push
		end,
	}
	MockClient.push = function(event, data)
		push.OnClientEvent:Fire(event, data)
	end
	MockClient.snapshot = function(data)
		stream.OnClientEvent:Fire(data)
	end
	local assets = newInstance("Folder")
	assets.Name = "DC_Assets"
	MockClient.assets = assets
	services.ReplicatedStorage = {
		WaitForChild = function(_, name)
			if name == "Shared" then
				return sharedNode
			elseif name == "Remotes" then
				return remotes
			end
			error("unexpected ReplicatedStorage child " .. name)
		end,
		FindFirstChild = function(_, name)
			if name == "DC_Assets" then
				return assets
			end
			return nil
		end,
	}

	local renderStepped, heartbeat = Signal.new(), Signal.new()
	services.RunService = {
		IsServer = function()
			return false
		end,
		IsStudio = function()
			return true
		end,
		RenderStepped = renderStepped,
		Heartbeat = heartbeat,
		BindToRenderStep = function(_, _name, _priority, fn)
			renderStepped:Connect(fn)
		end,
		UnbindFromRenderStep = function() end,
	}
	MockClient.step = function(dt)
		renderStepped:Fire(dt or 1 / 60)
		heartbeat:Fire(dt or 1 / 60)
	end

	services.TweenService = {
		Create = function(_, inst, _info, props)
			local tween = { Completed = Signal.new() }
			local cancelled = false
			function tween:Play()
				task.defer(function()
					if cancelled then
						return
					end
					for k, v in props do
						inst[k] = v
					end
					tween.Completed:Fire(roblox.Enum.PlaybackState.Completed)
				end)
			end
			function tween:Cancel()
				cancelled = true
			end
			return tween
		end,
	}

	services.CollectionService = {
		GetTagged = function(_, tag)
			local out = {}
			for _, inst in MockClient.tagged[tag] or {} do
				if inst.Parent then
					table.insert(out, inst)
				end
			end
			return out
		end,
		AddTag = function(_, inst, tag)
			inst:AddTag(tag)
		end,
		GetInstanceAddedSignal = function(_, tag)
			return tagSignal(tag).added
		end,
		GetInstanceRemovedSignal = function(_, tag)
			return tagSignal(tag).removed
		end,
	}
	local inputBegan = Signal.new()
	MockClient.focused = nil
	local inputEnded, inputChanged = Signal.new(), Signal.new()
	MockClient.inputEnded = inputEnded
	MockClient.inputChanged = inputChanged
	services.UserInputService = {
		TouchEnabled = false,
		KeyboardEnabled = true,
		GamepadEnabled = false,
		MouseBehavior = roblox.Enum.MouseBehavior.Default,
		InputBegan = inputBegan,
		InputEnded = inputEnded,
		InputChanged = inputChanged,
		GetFocusedTextBox = function()
			return MockClient.focused
		end,
		IsKeyDown = function()
			return false
		end,
		GetMouseLocation = function()
			return roblox.Vector2.new(640, 360) -- (the middle of the design screen)
		end,
	}
	-- A physical key press, delivered the way Roblox does it:
	-- - a focused text box gets the character (Enter makes it lose focus);
	-- - UserInputService sees the key, except I and O, which Roblox's default
	--   camera scripts swallow before any game script can see them.
	MockClient.pressKey = function(keyCode)
		local Enum = roblox.Enum
		local input = { KeyCode = keyCode, UserInputType = Enum.UserInputType.Keyboard }
		local box = MockClient.focused
		if box then
			if keyCode == Enum.KeyCode.Return then
				if signalsOf[box] then
					CUSTOM.ReleaseFocus(box, true, input)
				end
			else
				local ch = if #keyCode.Name == 1 then string.lower(keyCode.Name) else ({ Slash = "/" })[keyCode.Name]
				if ch then
					box.Text = (box.Text or "") .. ch
				end
			end
		end
		if keyCode ~= Enum.KeyCode.I and keyCode ~= Enum.KeyCode.O then
			inputBegan:Fire(input, box ~= nil)
		end
	end
	-- Focus some other text box, like the chat bar (a plain table is fine).
	MockClient.setFocusedTextBox = function(other)
		local current = MockClient.focused
		if current and signalsOf[current] then
			CUSTOM.ReleaseFocus(current, false, nil)
		end
		MockClient.focused = other
	end
	services.ProximityPromptService = {
		Enabled = true,
		PromptTriggered = Signal.new(),
		PromptButtonHoldBegan = Signal.new(),
	}
	services.StarterGui = {
		SetCoreGuiEnabled = function() end,
		SetCore = function() end,
	}
	local lighting = newInstance("Lighting")
	services.Lighting = lighting
	-- (src/first is ReplicatedFirst: the loading screen)
	services.ReplicatedFirst = sharedNode.Parent:WaitForChild("first")
	MockClient.teleportGui = nil
	services.TeleportService = {
		SetTeleportGui = function(_, gui)
			MockClient.teleportGui = gui
		end,
		GetLocalPlayerTeleportData = function()
			return nil
		end,
	}
	MockClient.promptService = services.ProximityPromptService
	services.GuiService = { MenuIsOpen = false }

	local bindings = {}
	MockClient.bindings = bindings
	services.ContextActionService = {
		BindActionAtPriority = function(_, name, fn)
			bindings[name] = fn
		end,
		UnbindAction = function(_, name)
			bindings[name] = nil
		end,
	}
	services.SoundService = newInstance("Folder")

	MockClient.prompts = {}
	services.MarketplaceService = {
		PromptGamePassPurchaseFinished = Signal.new(),
		PromptProductPurchase = function(_, _, id)
			table.insert(MockClient.prompts, id)
		end,
		PromptGamePassPurchase = function(_, _, id)
			table.insert(MockClient.prompts, id)
		end,
		GetProductInfo = function()
			return { PriceInRobux = 99 }
		end,
	}
	services.TextChatService = {
		FindFirstChild = function()
			return nil
		end,
		FindFirstChildOfClass = function()
			return nil
		end,
	}

	local camera = {
		ViewportSize = roblox.Vector2.new(1280, 720),
		CFrame = roblox.CFrame.new(0, 5, 10),
		FieldOfView = 70,
		CameraSubject = nil,
		GetPropertyChangedSignal = function()
			return Signal.new()
		end,
	}
	-- (a ray from the camera through a screen point; the mock aims every
	-- point straight down the camera's look direction)
	function camera.ViewportPointToRay(self, _x: number, _y: number)
		return roblox.Ray.new(self.CFrame.Position, self.CFrame.LookVector)
	end
	MockClient.camera = camera
	-- The Workspace: a real Folder underneath (so parts can be parented to
	-- it and found again), with the Workspace's own methods on top.
	local worldReal = newInstance("Folder")
	worldReal.Name = "Workspace"
	MockClient.world = worldReal
	local workspaceMock = setmetatable({
		CurrentCamera = camera,
		GetServerTimeNow = function()
			return os.clock() + 1000
		end,
		GetPropertyChangedSignal = function()
			return Signal.new()
		end,
		BulkMoveTo = function(_, parts, cframes)
			for i, part in parts do
				part.CFrame = cframes[i]
			end
		end,
		Raycast = function()
			return nil
		end,
	}, {
		__index = function(_, key)
			return worldReal[key]
		end,
	})
	MockClient.alias(workspaceMock, worldReal)

	local game = {
		GetService = function(_, name)
			return assert(services[name], "client service not mocked: " .. name)
		end,
	}

	local TweenInfo = {
		new = function(...)
			return { ... }
		end,
	}
	local RandomLib = {
		new = function()
			return {
				NextNumber = function(_, a, b)
					local x = math.random()
					return if a then a + (b - a) * x else x
				end,
				NextInteger = function(_, a, b)
					return math.random(a, b)
				end,
			}
		end,
	}

	return {
		game = game,
		workspace = workspaceMock,
		Instance = { new = newInstance },
		Enum = roblox.Enum,
		UDim2 = roblox.UDim2,
		UDim = roblox.UDim,
		Vector2 = roblox.Vector2,
		Vector3 = roblox.Vector3,
		CFrame = roblox.CFrame,
		Color3 = roblox.Color3,
		ColorSequence = roblox.ColorSequence,
		ColorSequenceKeypoint = roblox.ColorSequenceKeypoint,
		NumberSequence = roblox.NumberSequence,
		NumberSequenceKeypoint = roblox.NumberSequenceKeypoint,
		NumberRange = roblox.NumberRange,
		Font = roblox.Font,
		TweenInfo = TweenInfo,
		Random = RandomLib,
		task = MockClient.task,
		typeof = typeof,
	}
end

-- Finds GUI buttons under `root` whose label text contains `needle`.
function MockClient.findButtons(root, needle: string)
	local out = {}
	for _, d in realOf[root]:GetDescendants() do
		if d:IsA("TextButton") then
			for _, l in d:GetDescendants() do
				if l:IsA("TextLabel") and string.find(l.Text, needle, 1, true) then
					table.insert(out, wrap(d))
					break
				end
			end
		end
	end
	return out
end

-- Buttons that can't really be clicked because a full-screen button sits
-- on top of them. Roblox (ZIndexBehavior.Sibling) draws children above
-- their parent and orders siblings by ZIndex, so a full-screen button covers
-- every sibling with a lower or equal ZIndex, and everything inside those
-- siblings. Returns a description of each problem.
-- Where a GUI object sits on the design-size screen (1280 x 720), worked out
-- from Position, Size and AnchorPoint up through its parents (no layouts or
-- UIScale). Returns x, y, width, height.
function MockClient.rect(gui): (number, number, number, number)
	local g = MockClient.unwrap(gui)
	local chain = {}
	while g and g:IsA("GuiObject") do
		table.insert(chain, 1, g)
		g = g.Parent
	end
	local x, y, w, h = 0, 0, 1280, 720
	for _, o in chain do
		local size, pos, anchor = o.Size, o.Position, o.AnchorPoint
		local cw = size.X.Scale * w + size.X.Offset
		local ch = size.Y.Scale * h + size.Y.Offset
		x = x + pos.X.Scale * w + pos.X.Offset - anchor.X * cw
		y = y + pos.Y.Scale * h + pos.Y.Offset - anchor.Y * ch
		w, h = cw, ch
	end
	return x, y, w, h
end

function MockClient.coveredButtons(root): { string }
	local problems = {}
	local function fullScreen(g)
		local size = g.Size
		return size.X.Scale >= 1 and size.Y.Scale >= 1 and size.X.Offset >= 0 and size.Y.Offset >= 0
	end
	local function hasButtons(g)
		if g:IsA("GuiButton") then
			return true
		end
		for _, d in g:GetDescendants() do
			if d:IsA("GuiButton") and d.Visible then
				return true
			end
		end
		return false
	end
	for _, d in realOf[root]:GetDescendants() do
		if d:IsA("GuiButton") and d.Visible and fullScreen(d) and d.Parent then
			for _, sibling in d.Parent:GetChildren() do
				if
					sibling ~= d
					and sibling:IsA("GuiObject")
					and sibling.Visible
					and sibling.ZIndex <= d.ZIndex
					and hasButtons(sibling)
				then
					table.insert(
						problems,
						string.format(
							"%s (ZIndex %d) covers %s (ZIndex %d)",
							d:GetFullName(),
							d.ZIndex,
							sibling:GetFullName(),
							sibling.ZIndex
						)
					)
				end
			end
		end
	end
	return problems
end

function MockClient.click(button)
	button.Activated:Fire()
end

function MockClient.countText(root, needle: string): number
	local n = 0
	for _, d in realOf[root]:GetDescendants() do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and string.find(d.Text, needle, 1, true) then
			n += 1
		end
	end
	return n
end

return MockClient
