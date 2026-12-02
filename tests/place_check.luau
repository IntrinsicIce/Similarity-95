-- Opens the built place file and checks what Roblox will load: the word data
-- is only in ServerStorage, nothing of it replicates, and lighting uses Future.
--   rojo build default.project.json -o Hit95.rbxl && lune run tests/place_check Hit95.rbxl
local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local H = require("./harness")

local path = process.args[1] or "Hit95.rbxl"
local game = roblox.deserializePlace(fs.readFile(path))

H.test("the word data folder is in ServerStorage", function()
	H.truthy(game:GetService("ServerStorage"):FindFirstChild("WordData"), "no WordData in ServerStorage")
end)

H.test("no word data in any container a client can see", function()
	for _, service in { "ReplicatedStorage", "ReplicatedFirst", "StarterPlayer", "StarterGui", "Workspace" } do
		for _, d in game:GetService(service):GetDescendants() do
			H.truthy(d.Name ~= "WordData", "WordData found in " .. service)
		end
	end
end)

H.test("lighting uses Future", function()
	H.truthy(game:GetService("Lighting").Technology == roblox.Enum.Technology.Future, "lighting is not Future")
end)

if not H.summary() then
	require("@lune/process").exit(1)
end
