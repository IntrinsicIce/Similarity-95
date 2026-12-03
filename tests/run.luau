-- Unit suite: the harness and mocks load; every sound the code plays was
-- uploaded and has a volume; every phase's music track exists.
--   lune run tests/run
local fs = require("@lune/fs")
local H = require("./harness")
local Mock = require("./mock_roblox")

H.test("the test harness and the Roblox mock load", function()
	H.truthy(type(H.test) == "function", "harness has no test()")
	H.truthy(Mock ~= nil, "mock_roblox did not load")
end)

-- Every sound name in a play call anywhere in the client.
local function soundNames(): { [string]: string }
	local found = {}
	for _, f in fs.readDir("src/client") do
		if string.match(f, "%.luau$") then
			local text = fs.readFile("src/client/" .. f)
			for line in string.gmatch(text, "[^\n]+") do
				if
					string.find(line, "Sfx%.play%(")
					or string.find(line, "Sfx%.loop%(")
					or string.find(line, "Kit%.sound%(")
					or string.find(line, "Payoffs%.sound%(")
				then
					for name in string.gmatch(line, '"([%w_]+)"') do
						found[name] = f
					end
				end
			end
		end
	end
	return found
end

H.test("every sound the code plays is uploaded and has a volume", function()
	local SoundIds = H.shared("SoundIds")
	local Volumes = string.match(fs.readFile("src/client/Sfx.luau"), "Sfx%.Volumes = (%b{})")
	local names = soundNames()
	local n = 0
	for name, file in names do
		n += 1
		H.truthy(type(SoundIds[name]) == "number", file .. " plays '" .. name .. "', which was never uploaded")
		H.truthy(string.find(Volumes, "\t" .. name .. " = ") ~= nil, "'" .. name .. "' has no volume in Sfx.Volumes")
	end
	H.truthy(n >= 15, "only " .. n .. " sounds found in play calls")
end)

H.test("a sound that was never uploaded is caught (planted)", function()
	local SoundIds = H.shared("SoundIds")
	H.truthy(SoundIds["kazoo"] == nil, "the planted name exists")
	local text = 'Sfx.play("kazoo")'
	local caught = false
	for name in string.gmatch(text, '"([%w_]+)"') do
		if type(SoundIds[name]) ~= "number" then
			caught = true
		end
	end
	H.truthy(caught, "missed a sound that was never uploaded")
end)

H.test("every phase's music is a track in the list", function()
	H.setGlobals({ math = math })
	local MusicTracks = H.shared("MusicTracks")
	for phase, key in MusicTracks.ForPhase do
		H.truthy(MusicTracks.List[key], phase .. " plays '" .. key .. "', which isn't a track")
	end
	H.truthy(MusicTracks.List.lobby, "no lobby track")
	for key, t in MusicTracks.List do
		H.truthy(type(t.id) == "number" and t.id > 0, key .. " has no id")
		H.truthy(type(t.loudness) == "number", key .. " has no measured loudness")
	end
end)

if not H.summary() then
	require("@lune/process").exit(1)
end
