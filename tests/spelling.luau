-- Spelling help (build prompt 8.6): accuracy on the typo set, speed, memory,
-- and the rules (real words never changed, only displayable words offered,
-- choices never depend on the secret word, buzzer fixes only one slip).
--   lune run tests/spelling
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
local luau = require("@lune/luau")
local task = require("@lune/task")
local H = require("./harness")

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
	task = task,
})
local WordData = H.load("src/server/Core/WordData")
local Spelling = H.load("src/server/Core/Spelling")
WordData.init(function(name)
	return luau.load(fs.readFile("src/serverdata/WordData/" .. name .. ".luau"), { debugName = name })()
end)

local t0 = os.clock()
Spelling.build(0)
local buildTime = os.clock() - t0
print(string.format("       deletion index built in %.2f s", buildTime))

H.test("accuracy on the typo set: top choice >= 80%, top three >= 92%", function()
	local cases = serde.decode("json", fs.readFile("tests/data/typos.json"))
	local top1, top3, byKind = 0, 0, {}
	local misses = {}
	local t = os.clock()
	for _, c in cases do
		local choices = Spelling.suggest(c.typo)
		local k = byKind[c.kind] or { n = 0, top1 = 0 }
		byKind[c.kind] = k
		k.n += 1
		if choices[1] and choices[1].word == c.want then
			top1 += 1
			k.top1 += 1
		elseif #misses < 25 then
			table.insert(misses, c.typo .. "->" .. (choices[1] and choices[1].word or "?") .. "(" .. c.want .. ")")
		end
		for _, ch in choices do
			if ch.word == c.want then
				top3 += 1
				break
			end
		end
	end
	local per = (os.clock() - t) / #cases * 1000
	local p1, p3 = 100 * top1 / #cases, 100 * top3 / #cases
	print(string.format("       %d cases: top %.1f%%, top three %.1f%%, %.2f ms each", #cases, p1, p3, per))
	for kind, k in byKind do
		print(string.format("         %s: %.1f%% (%d)", kind, 100 * k.top1 / k.n, k.n))
	end
	print("       misses: " .. table.concat(misses, " "))
	H.truthy(p1 >= 80, "top choice below 80%")
	H.truthy(p3 >= 92, "top three below 92%")
	H.truthy(per < 10, "slower than 10 ms")
end)

H.test("real words are never changed", function()
	for _, w in { "dog", "tesla", "phone", "elephant" } do
		H.eq(#Spelling.suggest(w), 0, w)
	end
end)

H.test("only displayable words are offered, and exclusions are honoured", function()
	for _, ch in Spelling.suggest("dgo") do
		H.truthy(WordData.id(ch.word) ~= nil, ch.word .. " is not displayable")
	end
	local dogId = WordData.id("dog")
	for _, ch in
		Spelling.suggest("dgo", function(id)
			return id == dogId
		end)
	do
		H.truthy(ch.word ~= "dog", "excluded word offered")
	end
end)

H.test("the buzzer only fixes one slip", function()
	H.eq(Spelling.buzzerFix("elephnat"), WordData.id("elephant"))
	local cases = serde.decode("json", fs.readFile("tests/data/typos.json"))
	local checked = 0
	for i = 1, 400 do
		local c = cases[i]
		local top = Spelling.suggest(c.typo)[1]
		if top and top.slips >= 2 then
			checked += 1
			H.eq(Spelling.buzzerFix(c.typo), nil, c.typo)
		end
	end
	H.truthy(checked > 0, "no two-slip cases checked")
end)

H.test("choices depend on spelling alone (same input, same choices)", function()
	local a = Spelling.suggest("giraf")
	local b = Spelling.suggest("giraf")
	H.eq(#a, #b)
	for i = 1, #a do
		H.eq(a[i].word, b[i].word)
	end
end)

if not H.summary() then
	process.exit(1)
end
