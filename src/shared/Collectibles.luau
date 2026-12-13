--!strict
-- Everything players collect between games (build prompt 15): 22 auras, 12
-- podium skins and 10 clue styles. Shared, so the server, the collection
-- screens, the crates and the tests agree.
--   * `rarity` is one of Collectibles.Tiers, or "Starter" for what everyone
--     owns from the start (the Classic skin and clue style).
--   * `crate` says which crates can give it: "aura", "style", "gem"; an
--     empty list keeps it out of every crate (starters, VIP).
--   * Auras: `look` (what you see) and `flare` (what plays on your big
--     moments: a 95% hit, a correct guess, a defence, and the lobby FLARE).
--     Auras have no game powers (build prompt 15).
--   * Podium skins: `look` for the lectern, lift and colour strip; top tiers
--     have a `signature` effect.
--   * Clue styles: how your clue word flies to the Core (`fly`) and how its
--     score bursts (`burst`).
local Collectibles = {}

Collectibles.Tiers =
	{ "Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythical", "Divine", "Celestial", "Sovereign" }
Collectibles.Categories = { "Aura", "Podium", "ClueStyle" }
Collectibles.TabNames = { Aura = "AURAS", Podium = "PODIUMS", ClueStyle = "CLUE STYLES" }

-- A duplicate pays coins back (about a tenth of a crate for a Common).
Collectibles.DupeRefund = {
	Common = 15,
	Uncommon = 30,
	Rare = 55,
	Epic = 100,
	Legendary = 200,
	Mythical = 400,
	Divine = 800,
	Celestial = 1600,
	Sovereign = 3200,
}

-- Each tier's colours (UI headings, badges, reveal gates).
Collectibles.TierColors = {
	Starter = Color3.fromRGB(200, 200, 215),
	Common = Color3.fromRGB(190, 196, 210),
	Uncommon = Color3.fromRGB(80, 220, 120),
	Rare = Color3.fromRGB(60, 160, 255),
	Epic = Color3.fromRGB(180, 90, 255),
	Legendary = Color3.fromRGB(255, 196, 40),
	Mythical = Color3.fromRGB(255, 80, 120),
	Divine = Color3.fromRGB(255, 250, 200),
	Celestial = Color3.fromRGB(110, 230, 255),
	Sovereign = Color3.fromRGB(255, 120, 30),
}

function Collectibles.rank(rarity: string?): number
	if rarity == "Starter" then
		return 0
	end
	return table.find(Collectibles.Tiers, rarity) or 0
end

local list = {}
local function add(item: any)
	table.insert(list, item)
end

local function aura(id, name, rarity, look, flare)
	add({
		id = id,
		name = name,
		category = "Aura",
		rarity = rarity,
		look = look,
		flare = flare,
		crate = { "aura", "gem" },
	})
end
local function podium(id, name, rarity, look, signature, crate)
	add({
		id = id,
		name = name,
		category = "Podium",
		rarity = rarity,
		look = look,
		signature = signature,
		crate = crate or { "style", "gem" },
	})
end
local function clue(id, name, rarity, fly, burst, crate)
	add({
		id = id,
		name = name,
		category = "ClueStyle",
		rarity = rarity,
		fly = fly,
		burst = burst,
		crate = crate or { "style", "gem" },
	})
end

-- Auras (22): 4 Common, 3 Uncommon, 3 Rare, 3 Epic, 2 Legendary,
-- 2 Mythical, 1 Divine, 2 Celestial, 2 Sovereign.
aura(
	"spotlight",
	"Spotlight",
	"Common",
	"a warm stage light pours down on you",
	"the light snaps bright and sweeps round"
)
aura(
	"confetti_drift",
	"Confetti Drift",
	"Common",
	"a slow swirl of confetti round your feet",
	"a confetti cannon blast"
)
aura(
	"neon_outline",
	"Neon Outline",
	"Common",
	"a buzzing neon line traces your shape",
	"the line flickers into a bright double outline"
)
aura("bubble_pop", "Bubble Pop", "Common", "candy bubbles float up and pop", "a ring of bubbles bursts all at once")
aura(
	"marquee",
	"Marquee",
	"Uncommon",
	"a ring of marquee bulbs orbits you, chasing",
	"the bulbs race round and flash gold"
)
aura("ticker_tape", "Ticker Tape", "Uncommon", "streamers spiral up round you", "a storm of ticker tape bursts upward")
aura(
	"alphabet_orbit",
	"Alphabet Orbit",
	"Uncommon",
	"glowing letters orbit you, spelling and unspelling",
	"the letters snap into a word above your head"
)
aura(
	"soundwave",
	"Soundwave",
	"Rare",
	"rings of sound pulse out from you to a beat",
	"a bass drop sends a shockwave across the floor"
)
aura(
	"crystal_facets",
	"Crystal Facets",
	"Rare",
	"faceted crystals turn round you, catching light",
	"the crystals shatter into sparkles and re-form"
)
aura(
	"firework_fountain",
	"Firework Fountain",
	"Rare",
	"a fountain of sparks rises behind you",
	"three fireworks launch and burst overhead"
)
aura(
	"starburst",
	"Starburst",
	"Epic",
	"a turning star of light blazes behind you",
	"the star bursts into rays that sweep the room"
)
aura(
	"storm_cell",
	"Storm Cell",
	"Epic",
	"a small thundercloud with lightning over your head",
	"a lightning strike lands at your feet"
)
aura(
	"hologram",
	"Hologram",
	"Epic",
	"a scanning hologram grid wraps round you",
	"you glitch into three copies, then snap back"
)
aura(
	"jackpot",
	"Jackpot",
	"Legendary",
	"slot reels spin round you and gold coins trickle down",
	"the reels hit 9-5-9-5 and coins pour out"
)
aura(
	"phoenix_script",
	"Phoenix Script",
	"Legendary",
	"wings of fiery handwriting spread from your back",
	"the wings beat and write your name in fire"
)
aura(
	"nebula_crown",
	"Nebula Crown",
	"Mythical",
	"a crown of swirling nebula and stars floats above you",
	"the nebula spreads into a galaxy round you"
)
aura(
	"clockwork_halo",
	"Clockwork Halo",
	"Mythical",
	"a brass halo of turning gears and clock hands",
	"time stops: the gears freeze and ring out"
)
aura(
	"core_crown",
	"Core Crown",
	"Divine",
	"a golden Core floats over your head in spinning rings of light",
	"the rings close in and the Core fires a beam into the sky"
)
aura(
	"supernova",
	"Supernova",
	"Celestial",
	"a white star burns behind you, ringed by plasma",
	"the star collapses, then explodes in a ring of light"
)
aura(
	"eternal_eye",
	"Eternal Eye",
	"Celestial",
	"a spinning crimson pinwheel eye over a spectral violet ribcage and eternal black flames",
	"a blood moon rises as a colossal spectral warrior cleaves the air"
)
aura(
	"the_95",
	"The 95",
	"Sovereign",
	"a shaft of light falls on you; rings of colour climb it under a filling halo",
	"the halo fills, the light floods wide and every ring blasts out"
)
aura(
	"limitless",
	"Limitless",
	"Sovereign",
	"an infinity barrier and blazing sapphire eyes; blue and red collide into an erasure beam",
	"an infinite cosmic void opens across the whole room"
)

-- Podium skins (12).
podium("classic_podium", "Classic", "Starter", "white with your colour", nil, {})
podium("bubblegum", "Bubblegum", "Common", "pink and glossy, with bubble dots", nil)
podium("candy_stripe", "Candy Stripe", "Common", "red and white candy stripes", nil)
podium("ocean", "Ocean", "Common", "deep blue with rolling waves", nil)
podium("retro_arcade", "Retro Arcade", "Uncommon", "an arcade cabinet with pixel art", nil)
podium("neon_grid", "Neon Grid", "Uncommon", "black with a glowing neon grid", nil)
podium("frost", "Frost", "Uncommon", "frosted ice with snowflakes", nil)
podium("lava", "Lava", "Rare", "black rock with glowing lava cracks", "embers rise from the lift")
podium("galaxy", "Galaxy", "Rare", "a swirling galaxy with stars", "stars drift up the colour strip")
podium("gold_rush", "Gold Rush", "Epic", "polished gold with gems", "coins spill off the lift when you score")
podium("royal", "Royal", "Legendary", "velvet and gold with a crest", "a crown hovers over the lectern")
podium("vip_podium", "VIP", "Mythical", "black glass and gold with a VIP crest", "spotlights sweep from the lift", {})

-- Clue styles (10).
clue("classic_clue", "Classic", "Starter", "the word arcs to the Core", "the score slams in", {})
clue("paper_plane", "Paper Plane", "Common", "the word folds into a paper plane", "the plane unfolds into the score")
clue("bubble", "Bubble", "Common", "the word floats in a bubble", "the bubble pops into the score")
clue("rocket", "Rocket", "Uncommon", "the word rides a little rocket", "the rocket bursts like a firework")
clue("lightning", "Lightning", "Uncommon", "the word zaps across as a bolt", "a thunderclap shakes the score in")
clue("butterfly", "Butterfly", "Rare", "the word flutters on butterfly wings", "wings scatter into the score")
clue("comet", "Comet", "Rare", "the word streaks in as a comet", "the comet hits with a crater of light")
clue("neon_sign", "Neon Sign", "Epic", "the word buzzes in as a neon sign", "the sign flickers on with the score")
clue("gold_coin", "Gold Coin", "Legendary", "the word spins in on a gold coin", "coins jingle into the score")
clue("firework", "Firework", "Mythical", "the word launches as a firework shell", "the shell bursts into the score")

Collectibles.List = list
Collectibles.ById = {} :: { [string]: any }
for _, item in list do
	Collectibles.ById[item.id] = item
end

function Collectibles.get(id: string?): any?
	return if id then Collectibles.ById[id] else nil
end

-- What everyone owns from the start, and wears by default.
Collectibles.Starters = { Aura = nil, Podium = "classic_podium", ClueStyle = "classic_clue" }

-- A category's items, rarest last.
function Collectibles.byCategory(category: string): { any }
	local out = {}
	for _, item in list do
		if item.category == category then
			table.insert(out, item)
		end
	end
	table.sort(out, function(a, b)
		local ra, rb = Collectibles.rank(a.rarity), Collectibles.rank(b.rarity)
		if ra ~= rb then
			return ra < rb
		end
		return a.name < b.name
	end)
	return out
end

return Collectibles
