-- Hit 95!'s music: licensed tracks from Roblox's APM library (free to use in
-- any experience), picked by mood from the pool tools/audio/pool.py builds
-- (build prompt 14). `loudness` is each track's measured mean volume in dB
-- (ffmpeg volumedetect), so the player can even them out.
local MusicTracks = {}

MusicTracks.TargetLoudness = -14 -- every track is played as if it were this loud
MusicTracks.Volume = 0.3 -- the music's base volume (under the effects)

MusicTracks.List = {
	-- the Atrium: an upbeat entertainment bed
	lobby = { id = 1842174239, title = "Game Show", loudness = -13.0 },
	-- the intro, lots and practice: a cautious marimba quiz bed
	practice = { id = 9042797938, title = "TV Quiz Countdown", loudness = -13.3 },
	-- clue phases: a focused quiz bed with strings and xylophone (swells as
	-- the timer runs low)
	clue = { id = 9042796310, title = "Cutting It Close", loudness = -16.0 },
	-- guess phases: a steady ticking pizzicato bed
	guess = { id = 9042797237, title = "Puzzle Solver", loudness = -18.8 },
	-- the results: a triumphant fanfare into a sports theme
	results = { id = 9043234964, title = "Champion Fanfare", loudness = -13.2 },
}

-- The volume to play a track at, so every track sounds equally loud
-- (`calm` asks for the track's calm stem).
function MusicTracks.volumeFor(key: string, calm: boolean?): number
	local t = MusicTracks.List[key]
	if t and calm then
		t = t.calm
	end
	if not t then
		return 0
	end
	local gain = 10 ^ ((MusicTracks.TargetLoudness - t.loudness) / 20)
	return math.clamp(MusicTracks.Volume * gain, 0, 1)
end

-- What plays in each phase of a game.
MusicTracks.ForPhase = {
	intro = "practice",
	lots = "practice",
	practice = "practice",
	turnIntro = "clue",
	pick = "clue",
	clue = "clue",
	guess = "guess",
	reveal = "guess",
	stage = "clue",
	turnEnd = "guess",
	results = "results",
}

return MusicTracks
