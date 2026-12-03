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

H.test("every sculpted mesh is in the place, each piece at its size", function()
	local shared = game:GetService("ReplicatedStorage"):FindFirstChild("Shared")
	H.truthy(shared, "no Shared")
	local pieces = shared:FindFirstChild("MeshPieces")
	H.truthy(pieces, "no MeshPieces")
	local count = 0
	for _, f in fs.readDir("src/shared/MeshData") do
		local key = string.match(f, "^(.-)%.luau$")
		if key then
			local text = fs.readFile("src/shared/MeshData/" .. f)
			local model = pieces:FindFirstChild(key)
			H.truthy(model, "mesh model missing: " .. key)
			for name, x, y, z in
				string.gmatch(
					text,
					"\t\t(%w+) = { center = [^}]-, size = Vector3.new%(([%d%.%-]+), ([%d%.%-]+), ([%d%.%-]+)%) }"
				)
			do
				local mp = model:FindFirstChild(name, true)
				H.truthy(mp and mp:IsA("MeshPart"), key .. "/" .. name .. " is not a MeshPart")
				local want = roblox.Vector3.new(tonumber(x), tonumber(y), tonumber(z))
				H.truthy((mp.Size - want).Magnitude < 0.05, key .. "/" .. name .. " is the wrong size")
				count += 1
			end
		end
	end
	H.truthy(count >= 20, "only " .. count .. " mesh pieces checked")
end)

if not H.summary() then
	require("@lune/process").exit(1)
end
