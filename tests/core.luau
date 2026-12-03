-- The Core suite (build prompt 20, "Words"): loads the real word data the
-- way the game does and checks the engine against the pipeline's reference.
--   lune run tests/core
local fs = require("@lune/fs")
local serde = require("@lune/serde")
local process = require("@lune/process")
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
})

local WordData = H.load("src/server/Core/WordData")
local Engine = H.load("src/server/Core/Engine")
local Config = H.shared("Config")

local DATA = "src/serverdata/WordData/"
local function loader(name)
	local src = fs.readFile(DATA .. name .. ".luau")
	local luau = require("@lune/luau")
	return luau.load(src, { debugName = name })()
end

local t0 = os.clock()
WordData.init(loader)
local loadTime = os.clock() - t0

H.test("the word data loads within the start-up budget (5 s)", function()
	H.truthy(loadTime < 5, string.format("took %.2f s", loadTime))
	print(string.format("       load %.2f s, %d words", loadTime, WordData.count()))
end)

H.test("every data module is under 190,000 characters and marked --!nocheck", function()
	local n = 0
	for _, f in fs.readDir(DATA) do
		local s = fs.readFile(DATA .. f)
		n += 1
		H.truthy(#s < 190000, f .. " is " .. #s .. " characters")
		H.truthy(string.sub(s, 1, 10) == "--!nocheck", f .. " is not --!nocheck")
	end
	H.truthy(n > 10, "too few modules")
end)

H.test("word data stays within 45 MB", function()
	local total = 0
	for _, f in fs.readDir(DATA) do
		total += #fs.readFile(DATA .. f)
	end
	print(string.format("       %.1f MB", total / 1e6))
	H.truthy(total < 45e6, "word data is " .. total)
end)

H.test("scores match the pipeline's reference exactly", function()
	local cases = serde.decode("json", fs.readFile("tests/data/core_reference.json"))
	local worst = 0
	for _, c in cases do
		local s = WordData.secret(c.secret)
		H.truthy(s, "secret missing: " .. c.secret)
		local id = WordData.id(c.clue)
		H.truthy(id, "clue missing: " .. c.clue)
		local sim = Engine.similarity((s :: any).id, id :: number)
		worst = math.max(worst, math.abs(sim - c.sim))
		H.eq(Engine.scoreClue(s :: any, id :: number), c.shown, c.secret .. "/" .. c.clue)
	end
	H.truthy(worst < 1e-9, "similarity drift " .. worst)
end)

H.test("rare words near a secret score exactly; far ones stay below the near floor", function()
	local floor = WordData.meta().nearMin
	H.truthy(floor and floor > 0, "no near floor in Meta")
	local withNear = 0
	for _, s in WordData.envelope() do
		local near = WordData.near(s)
		for id, shown in near do
			H.truthy(id >= WordData.everyday(), "near list holds an everyday word")
			H.truthy(shown >= floor, "near entry under the floor")
			H.eq(Engine.scoreClue(s, id), shown)
			withNear += 1
		end
	end
	H.truthy(withNear > 0, "no near entries at all")
	-- a rare word missing from a secret's near list never shows the floor or more
	local s = WordData.secret("dog") :: any
	local near = WordData.near(s)
	for k = 0, 400 do
		local id = WordData.everyday() + (k * 389) % (WordData.count() - WordData.everyday())
		if not near[id] then
			H.truthy(Engine.scoreClue(s, id) < floor, "far rare word at or over the floor")
		end
	end
end)

H.test("every word in every secret word's 95% list scores 95.0% or more", function()
	for _, list in { WordData.envelope(), WordData.practice() } do
		for _, s in list do
			H.eq(#s.top, Config.Scale.K95, s.word .. " has a short 95% list")
			for _, id in s.top do
				local shown = Engine.scoreClue(s, id)
				H.truthy(Engine.passes(shown), string.format("%s/%s scores %.1f", s.word, WordData.word(id), shown))
			end
		end
	end
end)

H.test("input tidying", function()
	H.eq(Engine.tidy("  Dog  "), "dog")
	H.eq(Engine.tidy("\u{201C}Puppy\u{201D}"), "puppy")
	H.eq(Engine.tidy("dog's"), "dog")
	H.eq(Engine.tidy("dog!"), "dog")
	H.eq(Engine.tidy("TESLA"), "tesla")
	local _, r = Engine.tidy("hot dog")
	H.eq(r, "one_word")
	_, r = Engine.tidy("dog1")
	H.eq(r, "letters_only")
	_, r = Engine.tidy(string.rep("a", 25))
	H.eq(r, "too_long")
	_, r = Engine.tidy("   ")
	H.eq(r, "empty")
end)

H.test("proper nouns work as clues (TESLA) and blocked words are refused", function()
	H.truthy(Engine.lookup("tesla"), "tesla not accepted")
	H.truthy(Engine.lookup("minecraft"), "minecraft not accepted")
	for _, w in { "you", "hello", "seven", "discord", "password", "emma" } do
		local id, why = Engine.lookup(w)
		H.truthy(id == nil, w .. " was accepted")
		H.eq(why, "cant_use", w)
	end
	local id, why = Engine.lookup("zxqvbn")
	H.truthy(id == nil and why == "not_a_word", "junk accepted")
end)

H.test("banned forms and accepted answers", function()
	local sun = WordData.secret("sun")
	if sun then
		for _, w in { "sun", "suns", "sunlight", "sunflower" } do
			local id = WordData.id(w)
			if id then
				H.eq(Engine.checkClue(sun, id, {}), "gives_away", w)
			end
		end
		H.eq(Engine.checkClue(sun, WordData.id("moon") :: number, {}), nil, "moon")
	end
	local mouse = WordData.secret("mouse")
	if mouse then
		H.truthy(Engine.isCorrect(mouse, WordData.id("mice") :: number), "mice should be right for mouse")
	end
	local dog = WordData.secret("dog") :: any
	H.truthy(Engine.isCorrect(dog, WordData.id("dogs") :: number), "dogs should be right for dog")
	H.truthy(not Engine.isCorrect(dog, WordData.id("cat") :: number), "cat is not dog")
end)

H.test("a repeated clue (any form) is ALREADY USED", function()
	local dog = WordData.secret("dog") :: any
	local used = { [WordData.family(WordData.id("puppy") :: number)] = true }
	H.eq(Engine.checkClue(dog, WordData.id("puppies") :: number, used), "already_used")
end)

H.test("the Core's pick is one of the 15, never used or banned", function()
	for _, s in WordData.envelope() do
		local used = {}
		used[WordData.family(s.top[1])] = true
		local pick = Engine.corePick(s, used, function(n)
			return n
		end)
		H.truthy(pick, s.word .. ": no pick")
		H.truthy(table.find(s.top, pick :: number), "pick not in the 95% list")
		H.truthy(not used[WordData.family(pick :: number)], "pick reused a clue")
		H.truthy(not s.banned[pick :: number], "pick is banned")
	end
end)

H.test("a clue is scored within 2 ms", function()
	local s = WordData.secret("dog") :: any
	local ids = {}
	for i = 1, 400 do
		ids[i] = (i * 397) % WordData.count()
	end
	for _, id in ids do -- warm the chunks and PQ table
		Engine.similarity(s.id, id)
	end
	local t = os.clock()
	for _, id in ids do
		Engine.scoreClue(s, id)
	end
	local per = (os.clock() - t) / #ids * 1000
	print(string.format("       %.3f ms per clue", per))
	H.truthy(per < 2, "too slow")
end)

if not H.summary() then
	process.exit(1)
end
