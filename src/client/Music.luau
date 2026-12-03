-- Plays the music (shared/MusicTracks) on this client: one track at a time,
-- crossfading when the moment changes, every track evened out to the same
-- loudness. Music.want(key) says what should play; `nil` fades out. A
-- one-shot plays once over a dip and lets the previous track come back.
--
-- Tension: Music.setIntensity(0..1). The clue phase's bed swells as its
-- timer runs low (build prompt 14): `Music.mix` follows the intensity, fast
-- up and slow down; a track sits back when it's calm (highs rolled off, a
-- little quieter) and opens up and swells as tension rises (a track with a
-- `calm` stem crossfades to its full mix instead).
-- From Delivery Chaos's Music (code only).
local SoundService = game:GetService("SoundService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MusicTracks = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("MusicTracks") :: any)

local Music = {}

Music.Fade = 1.6 -- seconds to crossfade
Music.enabled = true
Music.current = nil :: string?
Music.sounds = {} :: { [string]: Sound }
Music.lastError = nil :: string?
Music.playing = {} :: { [string]: boolean } -- what we started (not Sound.IsPlaying: tests can't read it)
Music.intensity = 1 -- what the moment asks for (1 = full)
Music.mix = 1 -- the danger mix now, following `intensity`
Music.Rise = 1.2 -- seconds to go from calm to full
Music.Fall = 7 -- seconds to settle back down (the tension lingers)
Music.CalmHigh = -9 -- dB on the highs when calm (tracks without a stem)
Music.CalmMid = -2.5
Music.CalmVolume = 0.8 -- volume when calm (tracks without a stem)
Music.SyncSlack = 0.12 -- seconds a stem may drift before it's put back in step
Music.eq = nil :: EqualizerSoundEffect?
local stingUntil = 0

local group: SoundGroup? = nil
local wanted: string? = nil

-- the track's Sound (or its calm stem's: Music.sounds[key .. "/calm"])
local function soundFor(key: string, calm: boolean?): Sound?
	local t = MusicTracks.List[key]
	if not t or (calm and not t.calm) then
		return nil
	end
	local name = if calm then key .. "/calm" else key
	local s = Music.sounds[name]
	if not s then
		if not group then
			local g = Instance.new("SoundGroup")
			g.Name = "Music"
			g.Volume = 1
			g.Parent = SoundService
			group = g
			local eq = Instance.new("EqualizerSoundEffect")
			eq.Name = "DangerMix"
			eq.LowGain = 0
			eq.MidGain = 0
			eq.HighGain = 0
			eq.Parent = g
			Music.eq = eq
		end
		s = Instance.new("Sound")
		s.Name = "Music_" .. name
		s.SoundId = "rbxassetid://" .. (if calm then t.calm.id else t.id)
		s.Looped = not t.once
		s.Volume = 0
		s.SoundGroup = group
		s.Parent = SoundService
		Music.sounds[name] = s
	end
	return s
end

-- How much danger music is wanted (0 = calm, 1 = full).
function Music.setIntensity(x: number)
	Music.intensity = math.clamp(x, 0, 1)
end

-- What should be playing now (a key of MusicTracks.List, or nil for quiet).
function Music.want(key: string?)
	if key == wanted then
		return
	end
	wanted = key
	if key and MusicTracks.List[key] and MusicTracks.List[key].once then
		-- a one-shot: play it over a dip, then go back
		local s = if Music.enabled then soundFor(key) else nil
		if s then
			s.Volume = MusicTracks.volumeFor(key)
			s.TimePosition = 0
			s:Play()
			stingUntil = os.clock() + (MusicTracks.List[key].length or 12)
		end
		return
	end
	if key and Music.enabled then
		local s = soundFor(key)
		if s and not Music.playing[key] then
			s.TimePosition = 0
			s:Play()
			Music.playing[key] = true
		end
		local c = soundFor(key, true)
		if c and not Music.playing[key .. "/calm"] then
			c.TimePosition = if s then s.TimePosition else 0
			c:Play()
			Music.playing[key .. "/calm"] = true
		end
	end
	Music.current = key
end

-- Moves every track toward its target volume (call every frame).
function Music.update(dt: number)
	local ok, err = pcall(function()
		-- the danger mix: quick to rise, slow to settle
		local towards = Music.intensity - Music.mix
		local rate = if towards > 0 then 1 / Music.Rise else 1 / Music.Fall
		Music.mix += math.clamp(towards, -rate * dt, rate * dt)
		local mix = Music.mix
		local current = Music.current
		local stem = current ~= nil and MusicTracks.List[current] ~= nil and MusicTracks.List[current].calm ~= nil
		local step = dt / Music.Fade
		local sting = os.clock() < stingUntil
		for name, s in Music.sounds do
			local key, calm = name, false
			local slash = string.find(name, "/", 1, true)
			if slash then
				key, calm = string.sub(name, 1, slash - 1), true
			end
			local t = MusicTracks.List[key]
			if not t.once then
				local full = MusicTracks.volumeFor(key, calm)
				local share = 1
				if key == current and t.calm then
					-- a stem pair: the calm stem fades out as the full mix comes in
					share = if calm then math.sqrt(1 - mix) else math.sqrt(mix)
				elseif key == current then
					share = Music.CalmVolume + (1 - Music.CalmVolume) * mix
				end
				local target = if key == current and Music.enabled
					then (if sting then full * 0.25 else full) * share
					else 0
				local v = s.Volume
				v += math.clamp(target - v, -full * step, full * step)
				s.Volume = v
				if target == 0 and key ~= current and v <= 0.001 and Music.playing[name] then
					s:Stop()
					Music.playing[name] = false
				end
			end
		end
		-- keep a stem in step with its full mix
		if stem and current then
			local main, calm = Music.sounds[current], Music.sounds[current .. "/calm"]
			if main and calm and Music.playing[current] and Music.playing[current .. "/calm"] then
				local a, b = main.TimePosition, calm.TimePosition
				if math.abs(a - b) > Music.SyncSlack then
					calm.TimePosition = a
				end
			end
		end
		-- the rest sit back when it's calm
		local eq = Music.eq
		if eq then
			local open = if stem then 1 else mix
			eq.HighGain = Music.CalmHigh * (1 - open)
			eq.MidGain = Music.CalmMid * (1 - open)
		end
	end)
	if not ok then
		Music.lastError = tostring(err)
	end
end

function Music.setEnabled(on: boolean)
	local was = Music.enabled
	Music.enabled = on
	if on and not was and wanted then
		-- start what should be playing (it was skipped while switched off)
		local key = wanted
		wanted = nil
		Music.want(key)
	end
end

return Music
