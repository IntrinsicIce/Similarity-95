--!strict
-- Every tunable number in the game (build prompt section 0). These are
-- starting values for simulations and playtests to tune, not promises.
local Config = {}

-- The live experience (created by the owner 13 Dec 2026; published with Open
-- Cloud: README "Publishing").
Config.UniverseId = 10786777048
Config.PlaceId = 120015992370103

-- The aura preview stage (owner, 13 Dec: "i want a preview of the aura"):
-- built by LobbyBuilder far from everything; the client's AuraStage cuts the
-- camera there and a copy of your avatar wears the aura you tap.
Config.AuraStage = {
	X = 0,
	Y = 300,
	Z = -3000,
	FloorRadius = 20,
	BackdropRadius = 34,
	BackdropHeight = 46,
}

-- The Core's scale (build prompt 5.3, tuned in Phase 1; see CLAUDE.md).
Config.Scale = {
	-- The owner's rule (3 Dec): any number of words can score 95%+ if they meet
	-- the similarity requirements. A clue scores the higher of two curves:
	-- Absolute, the same for every secret word (cosine similarity -> score),
	-- and the secret's own rank curve (its closest ideas are always close).
	-- tools/words/scale.py holds the same numbers (the export checks them).
	Absolute = {
		{ sim = 0.0, score = 0.0 },
		{ sim = 0.15, score = 20.0 },
		{ sim = 0.30, score = 52.0 },
		{ sim = 0.40, score = 72.0 },
		{ sim = 0.50, score = 87.0 },
		{ sim = 0.56, score = 92.0 },
		{ sim = 0.62, score = 95.0 },
		{ sim = 0.75, score = 97.5 },
		{ sim = 0.90, score = 99.5 },
		{ sim = 1.0, score = 99.9 },
	},
	-- (family rank, shown %) anchors of the rank curve. Similarity 0 is 0%.
	Anchors = {
		{ rank = 1, score = 99.9 }, -- the closest word (owner, 3 Dec: "A")
		{ rank = 15, score = 95.0 }, -- every secret has at least 15 families at 95%+
		{ rank = 25, score = 92.0 },
		{ rank = 100, score = 82.0 },
		{ rank = 1000, score = 57.0 },
		{ rank = 5000, score = 27.0 },
		{ rank = 10000, score = 13.0 },
	},
	TopMin = 15, -- the fewest everyday word families at 95%+ for any secret
	TopMax = 60, -- the most kept in a secret's 95% list (the Core's pick, bots)
	Pass = 95.0, -- the shown score that locks a clue in
	TopCap = 99.9,
	Everyday = 50000, -- the most frequent displayable words
}

-- Score bands (build prompt 13): colour, number and bar together.
Config.Bands = {
	{ min = 95.0, key = "gold", label = "LOCKED IN!" },
	{ min = 90.0, key = "hot", label = "SO CLOSE" },
	{ min = 85.0, key = "hot", label = "HOT" },
	{ min = 50.0, key = "warm", label = "WARM" },
	{ min = 0.0, key = "cold", label = "COLD" },
}

-- Typing (build prompt 8.4 to 8.6).
Config.Typing = {
	MaxChars = 24,
	MinEntryGap = 0.7, -- seconds between entries before SLOW DOWN
	SpellMaxSlipsShort = 1, -- words of up to 4 letters
	SpellMaxSlipsLong = 2,
	SpellShortLength = 4,
	SpellChoices = 3,
}

-- Rules and pacing (build prompt 7 and 9).
Config.Rules = {
	MinPlayers = 2,
	MaxPlayers = 6,
	RoundsFull = 2,
	RoundsQuick = 1,
	Stages = 3,
	CluesPerStage = 8,
	EnvelopeSize = 5,
	GuessPoints = { 1, 2 }, -- per round
	DefencePoints = { { 1, 2, 3 }, { 2, 4, 6 } }, -- [round][stage]
	TokensPerRound = 1,
	TokenCoins = 15,
}

Config.Timers = {
	Clue = 75,
	Guess = 30,
	Pick = 15,
	Practice = 45,
	Intro = 8,
	Lots = 6,
	Envelopes = 6,
	TurnIntro = 3,
	RevealBase = 3,
	RevealPerAnswer = 1,
	RevealMax = 10,
	TurnEnd = 6,
	RoundSummary = 6,
	PlayAgain = 15,
	LobbyCountdown = 15,
	RejoinGrace = 60,
}

Config.Chamber = {
	FloorRadius = 40,
	DaisRadius = 7,
	DaisHeight = 0.8,
	CoreHeight = 16,
	FloorRings = { 9, 12, 15, 18 },
	PodiumRadius = 25,
	LiftRadius = 3.5,
	LiftTop = 0.15, -- the lifts stand this far above the floor (clear of its art)
	LecternHeight = 3.5,
	SetterRise = 5,
	LiftSpeed = 4, -- studs a second
	PlaceRise = { 5, 3.6, 2.6, 1.8, 1.2, 0.8 }, -- lift heights at the results, by place
	WallHeight = 18,
	Panels = 24,
	DoorWidth = 10,
	DoorHeight = 16,
	GalleryHeight = 18,
	GalleryInner = 32,
	BalustradeHeight = 3.5,
	DisplayLow = 29,
	DisplayHigh = 37,
	DomeLow = 44,
	DomeHigh = 56,
	OculusRadius = 9,
	SlotSpacing = 400, -- studs between chamber slots in the one place
}

-- Feel (build prompt 13): the Core's spin-up before a score lands, shakes.
Config.Feel = {
	SpinUp = 0.6, -- seconds; the score lands on the Core, the billboard and the HUD together
	SoCloseShake = 0.35, -- camera shake for 90-94.9%
	JackpotShake = 0.6, -- 95% or more
	ConfettiJackpot = 90,
	ConfettiResults = 140,
}

-- Coins (build prompt 15). Targets, checked by tools/economy_sim: a 4-player
-- Full game pays an average player about one Aura Crate; a first roll is
-- possible in the first session (the welcome gift); games under 5 minutes and
-- players away for most of a game earn nothing.
Config.Economy = {
	AuraCrate = 250,
	StyleCrate = 200,
	MinGameSeconds = 300,
	MinActedShare = 0.5, -- took part in at least half the stages they could
	Finish = 60,
	Correct = 30, -- each correct guess
	Defended = 22, -- each stage nobody guessed
	Hit95 = 12, -- each own clue at 95%+
	FirstClue95 = 10, -- 95% with the first clue of a turn
	TokenLeft = 5, -- each unused Extra Guess token
	Place = { 60, 35, 20, 10, 5, 0 },
	Welcome = 300, -- once ever
	Daily = { 40, 50, 60, 70, 80, 100, 160 }, -- the 7-day streak
}

Config.Server = {
	Size = 24,
}

Config.Start = { coins = 0, gems = 0 }

-- Score reports (build prompt 18): per player per UTC day; the queue's cap.
Config.Reports = { PerDay = 5, MaxQueue = 300 }

-- Owners (admin): the experience's owner, this user id and anyone listed.
Config.OwnerUserId = 7677100027
Config.Admins = {} :: { number }

-- The tutorial (build prompt 16): a one-time reward for finishing it.
Config.Tutorial = {
	Reward = 500, -- two Aura Crates
	HostName = "TUTORIAL HOST",
}

-- Daily Word (build prompt 11.2).
Config.DailyWord = {
	Coins = 60, -- once a day, on finding it
	HintAfter = 25, -- guesses before the first HINT
	HintEvery = 10, -- then one per this many guesses
	HintAim = 90, -- a hint scores about this
	HintLow = 86,
	HintHigh = 93,
	HintScan = 30000, -- the most frequent words searched for hints
	MaxGuesses = 500,
}

-- The Daily Word starts on this UTC day (day 0 of the schedule).
Config.DailyEpoch = { year = 2027, month = 1, day = 1 }

return Config
