-- Chamber's sculpted mesh pieces (written by tools/mesh/build_mesh.py from
-- tools/mesh/models/chamber.js): each piece's centre and size in the model's
-- own space. The MeshParts are in Shared/MeshPieces/Chamber.
return {
	AssetId = 120872464255412,
	Pieces = {
		Dome = { center = Vector3.new(0.000, 50.000, 0.000), size = Vector3.new(80.000, 12.000, 80.000) },
		Arcs = { center = Vector3.new(0.000, 49.663, 0.000), size = Vector3.new(76.315, 12.333, 76.315) },
		UpperWall = { center = Vector3.new(0.000, 31.000, 0.000), size = Vector3.new(80.000, 26.000, 80.000) },
		Deck = { center = Vector3.new(0.000, 18.150, 0.000), size = Vector3.new(80.400, 0.300, 80.400) },
		Soffit = { center = Vector3.new(0.000, 16.950, 0.000), size = Vector3.new(80.400, 0.300, 80.400) },
		Fascia = { center = Vector3.new(0.000, 17.400, 0.000), size = Vector3.new(64.000, 1.200, 64.000) },
	},
}
