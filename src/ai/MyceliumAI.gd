extends Node

var map_data
var hex_map
var HexUtil: Script = null

var hubs: Array[Vector2i] = []
var links: Array[Dictionary] = [] # each: {"a": Vector2i, "b": Vector2i}
var spore_towers: Array[Vector2i] = []
var spore_field: Dictionary = {} # Dictionary hex->intensity

@export var step_size: int = 1
@export var branch_chance: float = 0.1
@export var tower_degree_threshold: int = 3
@export var spore_strength: float = 1.0
@export var spread_bias_moisture: float = 0.6

func setup(map_data_in, hex_map_in) -> void:
	map_data = map_data_in
	hex_map = hex_map_in
	HexUtil = load("res://src/core/Hex.gd")
	# Seed hubs at 2–3 moist lowland cells
	var candidates: Array[Vector2i] = []
	for r in range(map_data.rows):
		for q in range(map_data.columns):
			var idx: int = r * map_data.columns + q
			if map_data.moisture[idx] > 0.6 and map_data.height[idx] < 0.6:
				candidates.append(Vector2i(q, r))
	candidates.shuffle()
	var count: int = min(3, max(2, candidates.size()))
	for i in count:
		hubs.append(candidates[i])

func step(growth_rate: float) -> void:
	# Simple growth: from each hub, extend toward local highest moisture direction
	var new_hubs: Array[Vector2i] = []
	for h in hubs:
		var best_dir: Vector2i = h
		var best_score: float = -1e9
		for n in HexUtil.neighbors(h.x, h.y):
			if not _in_bounds(n):
				continue
			var idx: int = n.y * map_data.columns + n.x
			var score: float = (map_data.moisture[idx] * 1.0) - abs(map_data.height[idx] - 0.5) * 0.2
			if score > best_score and not _link_exists(h, n):
				best_score = score
				best_dir = n
		if best_dir != h and randf() < growth_rate:
			links.append({"a": h, "b": best_dir})
			new_hubs.append(best_dir)
			# occasional branch
			if randf() < branch_chance:
				var neighs: Array[Vector2i] = HexUtil.neighbors(best_dir.x, best_dir.y)
				neighs.shuffle()
				for nb in neighs:
					if _in_bounds(nb) and not _link_exists(best_dir, nb):
						links.append({"a": best_dir, "b": nb})
						new_hubs.append(nb)
						break
	
	# Update hubs and towers
	for nh in new_hubs:
		if not hubs.has(nh):
			hubs.append(nh)
	# Place towers on nodes with degree>=threshold
	var degree: Dictionary = {}
	for l in links:
		var la: Vector2i = l["a"]
		var lb: Vector2i = l["b"]
		degree[la] = int(degree.get(la, 0)) + 1
		degree[lb] = int(degree.get(lb, 0)) + 1
	for k in degree.keys():
		if degree[k] >= tower_degree_threshold and not spore_towers.has(k):
			spore_towers.append(k)
	
	# Rebuild spore field as radial falloff from towers
	spore_field.clear()
	for t in spore_towers:
		for p in HexUtil.hex_range(t, 3):
			if not _in_bounds(p):
				continue
			var d: int = max(1, _hex_distance(t, p))
			var val: float = spore_strength / float(d)
			var cur: float = float(spore_field.get(p, 0.0))
			spore_field[p] = cur + val

func get_spore_field() -> Dictionary:
	return spore_field

func _in_bounds(h: Vector2i) -> bool:
	return h.x >= 0 and h.x < map_data.columns and h.y >= 0 and h.y < map_data.rows

func _link_exists(a: Vector2i, b: Vector2i) -> bool:
	for l in links:
		if (l["a"] == a and l["b"] == b) or (l["a"] == b and l["b"] == a):
			return true
	return false

static func _hex_distance(a: Vector2i, b: Vector2i) -> int:
	var ax: int = a.x
	var az: int = a.y
	var ay: int = -ax - az
	var bx: int = b.x
	var bz: int = b.y
	var by: int = -bx - bz
	return int((abs(ax - bx) + abs(ay - by) + abs(az - bz)) / 2)
