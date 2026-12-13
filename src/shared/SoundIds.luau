-- Our own sound ids (Audio on the owner's account), written by
-- tools/audio/upload.py from tools/audio/*.py. New audio plays once
-- Roblox's moderation review passes it.
local SoundIds = {
	click = 129964250699113,
	corepick = 100723310053408,
	correct = 107277642744247,
	drumroll = 106437845658731,
	envelope = 132226275364202,
	fanfare = 83021106557232,
	flip = 82778420532457,
	gacha_break = 99055713625354,
	gacha_charge = 91467347867303,
	gacha_mythic = 86292462557612,
	gacha_sovereign = 106687906823336,
	gacha_step = 84915411116112,
	jackpot = 87415567677325,
	key = 103640813836899,
	lift = 111631594139026,
	lockin = 71709225681344,
	lots = 74517236389248,
	pop = 139920757690487,
	round2 = 79414945251260,
	score = 101416443073064,
	soclose = 81821653723162,
	spinup = 77597760101772,
	stage = 109935901584989,
	whoosh = 138445288470553,
	wrong = 102755736511769,
}

-- The rbxassetid for a sound, or nil if it isn't uploaded.
function SoundIds.url(name: string): string?
	local id = (SoundIds :: any)[name]
	return if type(id) == "number" and id > 0 then "rbxassetid://" .. id else nil
end

return SoundIds
