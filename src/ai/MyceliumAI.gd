extends Node

var map_data
var hex_map
var HexUtil: Script = null

var hubs: Array[Vector2i] = []
var links: Array[Dictionary] = [] # each: {"a": Vector2i, "b": Vector2i}
var spore_towers: Array[Vector2i] = []
var spore_field: Dictionary = {} # Dictionary hex->intensity
var degree: Dictionary = {} # node -> degree count (maintained incrementally)
var clearing_sources: Dictionary = {} # hex -> {"r": int, "s": float}

@export var step_size: int = 1
@export var branch_chance: float = 0.1
@export var tower_degree_threshold: int = 3
@export var spore_strength: float = 1.0
@export var spread_bias_moisture: float = 0.6
@export var max_links: int = 600
@export var max_towers: int = 120
@export var growth_budget_per_step: int = 8
@export var spore_rebuild_interval_s: float = 0.5

var _spore_rebuild_accum: float = 0.0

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
	var budget: int = growth_budget_per_step
	for h in hubs:
		if budget <= 0:
			break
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
		if best_dir != h and randf() < growth_rate and links.size() < max_links:
			_links_add(h, best_dir)
			budget -= 1
			new_hubs.append(best_dir)
			# occasional branch
			if budget > 0 and randf() < branch_chance:
				var neighs: Array[Vector2i] = HexUtil.neighbors(best_dir.x, best_dir.y)
				neighs.shuffle()
				for nb in neighs:
					if _in_bounds(nb) and not _link_exists(best_dir, nb) and links.size() < max_links:
						_links_add(best_dir, nb)
						budget -= 1
						new_hubs.append(nb)
						break
	
	# Update hubs and towers
	for nh in new_hubs:
		if not hubs.has(nh):
			hubs.append(nh)
	# Towers added incrementally in _links_add via degree checks
	
	# Rebuild spore field on interval only
	_spore_rebuild_accum += growth_rate
	if _spore_rebuild_accum >= spore_rebuild_interval_s:
		_spore_rebuild_accum = 0.0
		spore_field.clear()
		for t in spore_towers:
			for p in HexUtil.hex_range(t, 3):
				if not _in_bounds(p):
					continue
				var d: int = max(1, _hex_distance(t, p))
				var val: float = spore_strength / float(d)
				var cur: float = float(spore_field.get(p, 0.0))
				spore_field[p] = cur + val
		# Apply clearing sources (e.g., resin burners)
		for h in clearing_sources.keys():
			var r: int = int(clearing_sources[h]["r"])
			var s: float = float(clearing_sources[h]["s"])
			for p2 in HexUtil.hex_range(h, r):
				if not _in_bounds(p2):
					continue
				var d2: int = max(1, _hex_distance(h, p2))
				var cur2: float = float(spore_field.get(p2, 0.0))
				var reduced: float = max(0.0, cur2 - s / float(d2))
				if reduced <= 0.0001:
					spore_field.erase(p2)
				else:
					spore_field[p2] = reduced

func _links_add(a: Vector2i, b: Vector2i) -> void:
	links.append({"a": a, "b": b})
	degree[a] = int(degree.get(a, 0)) + 1
	degree[b] = int(degree.get(b, 0)) + 1
	if int(degree[a]) >= tower_degree_threshold and not spore_towers.has(a) and spore_towers.size() < max_towers:
		spore_towers.append(a)
	if int(degree[b]) >= tower_degree_threshold and not spore_towers.has(b) and spore_towers.size() < max_towers:
		spore_towers.append(b)

func get_spore_field() -> Dictionary:
	return spore_field

func register_resin_burner(h: Vector2i, radius: int, strength: float) -> void:
	clearing_sources[h] = {"r": radius, "s": strength}

func unregister_resin_burner(h: Vector2i) -> void:
	if clearing_sources.has(h):
		clearing_sources.erase(h)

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
