-- Each sculpted piece's look (written by tools/mesh/write_looks.py from
-- tools/mesh/looks.json): { colour, material?, transparency?, anim? }. A name
-- ending in * matches by prefix, one starting with * by suffix.
return {
	Shapes = {
		["RoundBox"] = { Color3.fromRGB(255, 255, 255), nil, 0, nil },
		["SoftBox"] = { Color3.fromRGB(255, 255, 255), nil, 0, nil },
		["Torus"] = { Color3.fromRGB(255, 255, 255), nil, 0, nil },
		["TorusFat"] = { Color3.fromRGB(255, 255, 255), nil, 0, nil },
		["TorusThin"] = { Color3.fromRGB(255, 255, 255), nil, 0, nil },
	},
	Core = {
		["Gem"] = { Color3.fromRGB(255, 92, 176), Enum.Material.Glass, 0.25, nil },
		["Heart"] = { Color3.fromRGB(255, 150, 210), Enum.Material.Neon, 0, nil },
		["Ring*"] = { Color3.fromRGB(255, 196, 64), Enum.Material.SmoothPlastic, 0, nil },
	},
	Lectern = {
		["Body"] = { Color3.fromRGB(250, 247, 255), Enum.Material.SmoothPlastic, 0, nil },
		["Band"] = { Color3.fromRGB(255, 95, 174), Enum.Material.SmoothPlastic, 0, nil },
		["Top"] = { Color3.fromRGB(255, 95, 174), Enum.Material.SmoothPlastic, 0, nil },
		["Frame"] = { Color3.fromRGB(42, 24, 84), Enum.Material.SmoothPlastic, 0, nil },
	},
	Chamber = {
		["Dome"] = { Color3.fromRGB(52, 22, 128), Enum.Material.SmoothPlastic, 0, nil },
		["Arcs"] = { Color3.fromRGB(255, 226, 140), Enum.Material.Neon, 0, nil },
		["UpperWall"] = { Color3.fromRGB(96, 52, 206), Enum.Material.SmoothPlastic, 0, nil },
		["Deck"] = { Color3.fromRGB(150, 112, 255), Enum.Material.SmoothPlastic, 0, nil },
		["Soffit"] = { Color3.fromRGB(72, 36, 160), Enum.Material.SmoothPlastic, 0, nil },
		["Fascia"] = { Color3.fromRGB(40, 18, 96), Enum.Material.SmoothPlastic, 0, nil },
	},
}
