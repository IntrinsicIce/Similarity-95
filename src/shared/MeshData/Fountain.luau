-- Fountain's sculpted mesh pieces (written by tools/mesh/build_mesh.py from
-- tools/mesh/models/fountain.js): each piece's centre and size in the model's
-- own space. The MeshParts are in Shared/MeshPieces/Fountain.
return {
	AssetId = 90715212074931,
	Pieces = {
		Basin = { center = Vector3.new(0.000, 0.750, 0.000), size = Vector3.new(28.800, 1.500, 28.800) },
		Water = { center = Vector3.new(0.000, 1.120, 0.000), size = Vector3.new(26.600, 0.100, 26.600) },
		Plinth = { center = Vector3.new(0.000, 2.800, 0.000), size = Vector3.new(16.800, 3.800, 16.800) },
		Trim = { center = Vector3.new(0.000, 2.600, 0.000), size = Vector3.new(14.560, 0.533, 14.560) },
		Column = { center = Vector3.new(0.000, 7.600, 0.000), size = Vector3.new(2.400, 6.000, 2.400) },
	},
}
