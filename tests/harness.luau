-- Loads src/shared modules under Lune by faking the bits of the Instance tree
-- they use (script.Parent.X, WaitForChild, require(instance)).
local fs = require("@lune/fs")
local luau = require("@lune/luau")

local Harness = {}

local cache: { [string]: any } = {}
local extraGlobals: { [string]: any } = {}

-- Extra globals (game, workspace, Instance...) for modules loaded afterwards.
function Harness.setGlobals(globals: { [string]: any })
	for k, v in globals do
		extraGlobals[k] = v
	end
end

-- Rojo names some folders differently from the repo (src/client/common is
-- "Common" in the game). Map those names back to the real paths.
local aliases: { [string]: string } = {
	["src/client/Common"] = "src/client/common",
}
function Harness.alias(from: string, to: string)
	aliases[from] = to
end

local function parentOf(path: string): string
	return string.match(path, "^(.*)/[^/]+$") or ""
end

local makeNode
local customRequire

function makeNode(path: string)
	return setmetatable({ __path = path }, {
		__index = function(_, key)
			if key == "Parent" then
				return makeNode(parentOf(path))
			elseif key == "WaitForChild" or key == "FindFirstChild" then
				return function(_, name)
					local child = path .. "/" .. name
					return makeNode(aliases[child] or child)
				end
			elseif key == "Name" then
				return string.match(path, "[^/]+$")
			end
			local child = path .. "/" .. key
			return makeNode(aliases[child] or child)
		end,
	})
end

local function resolve(path: string): string
	if fs.isFile(path .. ".luau") then
		return path .. ".luau"
	elseif fs.isFile(path .. "/init.luau") then
		return path .. "/init.luau"
	end
	error("cannot resolve module " .. path)
end

function customRequire(node: any)
	local path = rawget(node, "__path")
	if cache[path] ~= nil then
		return cache[path]
	end
	local file = resolve(path)
	local source = fs.readFile(file)
	local environment = {
		script = makeNode(path),
		require = customRequire,
	}
	for k, v in extraGlobals do
		environment[k] = v
	end
	local fn = luau.load(source, {
		debugName = file,
		environment = environment,
	})
	local result = fn()
	cache[path] = result
	return result
end

function Harness.shared(name: string): any
	return customRequire(makeNode("src/shared/" .. name))
end

function Harness.node(path: string): any
	return makeNode(path)
end

function Harness.load(path: string): any
	return customRequire(makeNode(path))
end

-- Tiny assertion helpers ------------------------------------------------------
local passed, failed = 0, 0

-- TEST_ONLY=<text> runs only the tests whose name contains it (to iterate
-- on one section of a long suite; the full run is still what counts).
local only = require("@lune/process").env.TEST_ONLY
function Harness.test(name: string, fn: () -> ())
	if only and only ~= "" and not string.find(name, only, 1, true) then
		return
	end
	local ok, err = pcall(fn)
	if ok then
		passed += 1
		print("  ok   " .. name)
	else
		failed += 1
		print("  FAIL " .. name .. "\n       " .. tostring(err))
	end
end

function Harness.eq(actual: any, expected: any, msg: string?)
	if actual ~= expected then
		error(
			string.format(
				"%sexpected %s, got %s",
				if msg then msg .. ": " else "",
				tostring(expected),
				tostring(actual)
			),
			2
		)
	end
end

function Harness.near(actual: number, expected: number, slack: number, msg: string?)
	if type(actual) ~= "number" or math.abs(actual - expected) > slack then
		error(
			string.format(
				"%sexpected %s (+-%s), got %s",
				if msg then msg .. ": " else "",
				tostring(expected),
				tostring(slack),
				tostring(actual)
			),
			2
		)
	end
end

function Harness.truthy(value: any, msg: string?)
	if not value then
		error(msg or "expected a truthy value", 2)
	end
end

function Harness.summary(): boolean
	print(string.format("\n%d passed, %d failed", passed, failed))
	return failed == 0
end

return Harness
