-- Plays Hit 95!'s own sound effects (shared/SoundIds; synthesized by
-- tools/audio/sfx.py, one sound per use) on this client, in an "SFX" sound
-- group above the music. Sfx.play("score", { pitch = 1.2 }) for a one-shot;
-- Sfx.loop("drumroll") returns a looping Sound to start and stop. Missing
-- ids (not uploaded, or still in Roblox's moderation review) are skipped.
-- From Delivery Chaos's Sfx (code only).
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SoundIds = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SoundIds") :: any)

local Sfx = {}

-- each sound's volume: they're all made at -1 dB peak, then evened out by
-- their measured loudness (ffmpeg volumedetect) toward about -16 dB
Sfx.Volumes = {
	key = 0.5,
	whoosh = 0.6,
	spinup = 0.55,
	score = 0.6,
	jackpot = 0.85,
	soclose = 0.5,
	corepick = 0.5,
	lockin = 0.7,
	drumroll = 0.75,
	flip = 0.6,
	correct = 0.75,
	wrong = 0.35,
	stage = 0.6,
	round2 = 0.65,
	fanfare = 0.7,
	envelope = 0.6,
	lots = 0.7,
	lift = 0.25,
	click = 0.45,
	pop = 0.5,
	gacha_charge = 0.72,
	gacha_step = 0.68,
	gacha_break = 0.85,
	gacha_mythic = 0.88,
	gacha_sovereign = 0.92,
}
Sfx.MinGap = 0.05 -- the same sound never plays twice within this (a burst of pews)
Sfx.enabled = true
Sfx.played = {} :: { [string]: number } -- (tests read when each last played)

local group: SoundGroup? = nil
local last: { [string]: number } = {}

local function soundGroup(): SoundGroup
	if not group then
		local g = Instance.new("SoundGroup")
		g.Name = "SFX"
		g.Volume = 1
		g.Parent = SoundService
		group = g
	end
	return group :: SoundGroup
end

local function make(name: string): Sound?
	local url = SoundIds.url(name)
	if not url then
		return nil
	end
	local s = Instance.new("Sound")
	s.Name = "Sfx_" .. name
	s.SoundId = url
	s.Volume = Sfx.Volumes[name] or 0.5
	s.SoundGroup = soundGroup()
	return s
end

-- Each sound has a small pool of Sounds made once and kept in SoundService,
-- loaded at start (Sfx.preload): a new Sound per play only starts once its
-- audio has loaded, so it would be heard late (handoff 9). Plays take the
-- next Sound in the pool round-robin.
Sfx.PoolSize = 6
Sfx.pools = {} :: { [string]: { sounds: { Sound }, next: number } }

local function pool(name: string)
	local p = Sfx.pools[name]
	if p then
		return p
	end
	if not SoundIds.url(name) then
		return nil
	end
	p = { sounds = {}, next = 1 }
	for i = 1, Sfx.PoolSize do
		local s = make(name)
		if s then
			s.Name = "Sfx_" .. name .. "_" .. i
			s.Parent = SoundService
			table.insert(p.sounds, s)
		end
	end
	Sfx.pools[name] = p
	return p
end

-- Makes every sound's pool and loads them all (call once at start; the
-- loading runs in the background).
function Sfx.preload()
	local list = {}
	for name, id in SoundIds do
		if type(id) == "number" then
			local p = pool(name)
			if p and p.sounds[1] then
				table.insert(list, p.sounds[1])
			end
		end
	end
	task.spawn(function()
		pcall(function()
			game:GetService("ContentProvider"):PreloadAsync(list)
		end)
	end)
	return #list
end

-- A one-shot. opts: volume (x), pitch (PlaybackSpeed).
function Sfx.play(name: string, opts: { volume: number?, pitch: number? }?)
	if not Sfx.enabled then
		return
	end
	local now = os.clock()
	if last[name] and now - last[name] < Sfx.MinGap then
		return
	end
	last[name] = now
	Sfx.played[name] = now
	local p = pool(name)
	if not p or #p.sounds == 0 then
		return
	end
	local s = p.sounds[p.next]
	p.next = p.next % #p.sounds + 1
	local o = opts or {}
	s.Volume = (Sfx.Volumes[name] or 0.5) * (o.volume or 1)
	s.PlaybackSpeed = o.pitch or 1
	s.TimePosition = 0
	s:Play()
end

-- A looping sound (engine, tyre squeal): the caller starts, stops and pitches it.
function Sfx.loop(name: string): Sound?
	local s = make(name)
	if not s then
		return nil
	end
	s.Looped = true
	s.Parent = SoundService
	return s
end

return Sfx
