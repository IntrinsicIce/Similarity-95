--!strict
-- Colours for the chosen look, C "Showtime" (owner's pick at Step 0), and the
-- Atrium lobby's daylight palette. One table so every builder and view agrees.
local rgb = Color3.fromRGB

local Palette = {}

Palette.Showtime = {
	floor = rgb(255, 214, 236),
	floorBase = rgb(122, 82, 242),
	daisTop = rgb(150, 110, 255),
	tunnel = rgb(26, 12, 52),
	tunnelEnd = rgb(10, 4, 24),
	displayFrame = rgb(255, 255, 255),
	plate = rgb(30, 14, 66),
	coreSegOff = rgb(255, 226, 150),
	wash = rgb(255, 214, 240),
	inlay = rgb(123, 77, 255),
	dais = rgb(123, 77, 255),
	trim = rgb(255, 210, 63),
	trimSolid = rgb(255, 255, 255),
	rings = { rgb(255, 59, 141), rgb(255, 210, 63), rgb(47, 224, 200), rgb(143, 99, 255) },
	panels = { rgb(255, 95, 174), rgb(255, 210, 63), rgb(47, 224, 200), rgb(143, 99, 255) },
	upper = rgb(91, 47, 196),
	seam = rgb(255, 255, 255),
	door = rgb(255, 240, 200),
	gallery = rgb(123, 77, 255),
	glass = rgb(255, 230, 246),
	rail = rgb(255, 95, 174),
	displayBg = rgb(29, 11, 70),
	bulbs = rgb(255, 241, 184),
	dome = rgb(61, 29, 147),
	oculus = rgb(255, 244, 194),
	sky = rgb(159, 216, 255),
	core = rgb(255, 143, 208),
	coreRing = rgb(255, 214, 92),
	coreLight = rgb(255, 194, 230),
	lift = rgb(255, 241, 250),
	lectern = rgb(255, 255, 255),
	lecternTop = rgb(255, 95, 174),
	lampOff = rgb(90, 80, 120),
	lampOn = rgb(61, 255, 122),
	players = {
		rgb(255, 59, 107),
		rgb(255, 154, 31),
		rgb(46, 230, 107),
		rgb(31, 184, 255),
		rgb(154, 92, 255),
		rgb(255, 225, 31),
	},
}

-- Score bands: colour, number and bar together (build prompt 12).
Palette.Bands = {
	cold = rgb(47, 155, 255),
	warm = rgb(255, 194, 26),
	hot = rgb(255, 106, 31),
	gold = rgb(255, 210, 63),
}

Palette.Atrium = {
	stone = rgb(243, 227, 200),
	stoneDark = rgb(226, 201, 162),
	grass = rgb(124, 200, 90),
	hall = rgb(247, 239, 226),
	dome = rgb(42, 58, 122),
	gold = rgb(255, 194, 61),
	teal = rgb(25, 198, 192),
	coral = rgb(255, 107, 90),
	violet = rgb(122, 92, 255),
	white = rgb(255, 255, 255),
	pads = {
		rgb(25, 198, 192),
		rgb(255, 107, 90),
		rgb(255, 194, 61),
		rgb(122, 92, 255),
		rgb(62, 224, 122),
		rgb(255, 107, 213),
	},
}

-- UI (Showtime): chunky, candy, thick dark outlines.
Palette.UI = {
	ink = rgb(42, 15, 92),
	panel = rgb(74, 31, 176),
	panelHi = rgb(143, 99, 255),
	card = rgb(51, 20, 120),
	text = rgb(255, 255, 255),
	muted = rgb(232, 217, 255),
	button = rgb(255, 194, 26),
	buttonHi = rgb(255, 240, 122),
	buttonShadow = rgb(194, 122, 0),
	blue = rgb(59, 140, 255),
	blueShadow = rgb(29, 79, 168),
	pink = rgb(255, 95, 174),
	green = rgb(61, 255, 122),
	disabled = rgb(139, 143, 163),
	gold = rgb(255, 210, 63),
}

return Palette
