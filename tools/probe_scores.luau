-- Prints the score the game shows for clues against secret words, with the
-- real word data and engine:
--   lune run tools/probe_scores money cash salary , sponge rubber absorb
-- ("," starts the next secret word).
local fs = require("@lune/fs")
local process = require("@lune/process")
local H = require("../tests/harness")

H.alias("rs/Shared", "src/shared")
H.setGlobals({
	game = {
		GetService = function(_, name)
			if name == "ReplicatedStorage" then
				return H.node("rs")
			end
			error("no service " .. name)
		end,
	},
})
local WordData = H.load("src/server/Core/WordData")
local Engine = H.load("src/server/Core/Engine")
WordData.init(function(name)
	local luau = require("@lune/luau")
	return luau.load(fs.readFile("src/serverdata/WordData/" .. name .. ".luau"), { debugName = name })()
end)

local secret = nil
local line = {}
local function flush()
	if #line > 0 then
		print(table.concat(line, " | "))
	end
	line = {}
end
for _, a in process.args do
	if a == "," then
		flush()
		secret = nil
	elseif not secret then
		secret = WordData.secret(a)
		table.insert(line, string.upper(a) .. (if secret then ":" else " (not a secret word)"))
	elseif secret then
		local id, why = Engine.lookup(a)
		if id then
			table.insert(line, string.format("%s %.1f", a, Engine.scoreClue(secret :: any, id)))
		else
			table.insert(line, a .. " " .. tostring(why))
		end
	end
end
flush()
