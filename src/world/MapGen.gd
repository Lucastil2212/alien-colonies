class_name MapGen

const BIOME_PLAINS := 0
const BIOME_MEADOW := 1
const BIOME_WETLAND := 2
const BIOME_ROCKY := 3

class MapData:
	var seed: int
	var columns: int
	var rows: int
	var hex_size: float
	var height: PackedFloat32Array
	var moisture: PackedFloat32Array
	var biome: PackedInt32Array
	var anchors: Array[Vector2i]

	func _init(seed: int, columns: int, rows: int, hex_size: float) -> void:
		self.seed = seed
		self.columns = columns
		self.rows = rows
		self.hex_size = hex_size
		height = PackedFloat32Array()
		moisture = PackedFloat32Array()
		biome = PackedInt32Array()
		anchors = []

static func generate(seed: int, columns: int, rows: int, hex_size: float) -> MapData:
	var data := MapData.new(seed, columns, rows, hex_size)
	var rng := SeededRng.new(seed)
	var noise := NoiseHelper.new(seed)

	# Sample fields
	for r in rows:
		for q in columns:
			var p := Hex.axial_to_pixel_pointy(q, r, hex_size)
			data.height.append(noise.get_height(p.x * 0.5, p.y * 0.5))
			data.moisture.append(noise.get_moisture(p.x * 0.5, p.y * 0.5))

	# Biome tagging
	var count := columns * rows
	data.biome.resize(count)
	for i in count:
		var h := data.height[i]
		var m := data.moisture[i]
		var b := BIOME_PLAINS
		if m > 0.6 and h < 0.55:
			b = BIOME_WETLAND
		elif m > 0.5 and h >= 0.55:
			b = BIOME_MEADOW
		elif h > 0.75:
			b = BIOME_ROCKY
		data.biome[i] = b

	# Anchors: choose 3–5 meadow/wetland cells, spaced out
	var candidates: Array[Vector2i] = []
	for r in rows:
		for q in columns:
			var idx := r * columns + q
			if data.biome[idx] == BIOME_MEADOW or data.biome[idx] == BIOME_WETLAND:
				candidates.append(Vector2i(q, r))
	rng.shuffle_array(candidates)
	var target := rng.randi_range(3, 5)
	var min_dist := 6
	for c in candidates:
		var ok := true
		for a in data.anchors:
			if _hex_distance(c, a) < min_dist:
				ok = false
				break
		if ok:
			data.anchors.append(c)
			if data.anchors.size() >= target:
				break

	return data

static func _hex_distance(a: Vector2i, b: Vector2i) -> int:
	# axial to cube and distance
	var ax := a.x
	var az := a.y
	var ay := -ax - az
	var bx := b.x
	var bz := b.y
	var by := -bx - bz
	return int((abs(ax - bx) + abs(ay - by) + abs(az - bz)) / 2)
