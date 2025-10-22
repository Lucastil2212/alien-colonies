extends Node

@export var comb_cost_honey: float = 8.0

var placed: Dictionary = {} # Dictionary keyed by Vector2i -> Node2D
var hex_map: Node2D
var resource_system: Node
var comb_root: Node2D
var last_removed_refund: float = 0.0
var HexUtil: Script = null
var recompute_pending: bool = false
var debounce_accum: float = 0.0
var bbox_min_q: int = 999999
var bbox_max_q: int = -999999
var bbox_min_r: int = 999999
var bbox_max_r: int = -999999

func setup(hex_map_in: Node2D, resource_system_in: Node, comb_root_in: Node2D) -> void:
	hex_map = hex_map_in
	resource_system = resource_system_in
	comb_root = comb_root_in
	HexUtil = load("res://src/core/Hex.gd")
	set_process(true)

func can_place(hex: Vector2i) -> bool:
	if not hex_map:
		return false
	if placed.has(hex):
		return false
	# Bounds check via hex_map
	return hex_map.call("_in_bounds", hex)

func place_comb(hex: Vector2i) -> bool:
	if not can_place(hex):
		return false
	if not resource_system.call("spend_honey", comb_cost_honey):
		return false
	var tile := Node2D.new()
	tile.set_script(load("res://src/factions/apis/CombTile.gd"))
	tile.position = hex_map.call("hex_to_world", hex)
	comb_root.add_child(tile)
	placed[hex] = tile
	_expand_bbox_with(hex)
	_request_enclosure_recompute()
	return true

func remove_comb(hex: Vector2i) -> void:
	if not placed.has(hex):
		return
	var node: Node2D = placed[hex]
	placed.erase(hex)
	if is_instance_valid(node):
		node.queue_free()
	_recompute_bbox_from_placed()
	_request_enclosure_recompute()

func _process(delta: float) -> void:
	if not recompute_pending:
		return
	debounce_accum += delta
	if debounce_accum < 0.2:
		return
	debounce_accum = 0.0
	recompute_pending = false
	_apply_enclosure_bonuses()

func _apply_enclosure_bonuses() -> void:
	# Simplified: bonus = +honey cap based on number of cells fully surrounded by placed comb
	# Compute closed interiors via flood-fill from boundary; anything not reached is interior
	var cols: int = int(hex_map.get("columns"))
	var rows: int = int(hex_map.get("rows"))
	if placed.size() == 0:
		if resource_system.has_method("set_honey_cap_bonus"):
			resource_system.call("set_honey_cap_bonus", 0)
		return
	var min_q: int = max(0, bbox_min_q - 2)
	var max_q: int = min(cols - 1, bbox_max_q + 2)
	var min_r: int = max(0, bbox_min_r - 2)
	var max_r: int = min(rows - 1, bbox_max_r + 2)
	var visited: Dictionary = {}
	var queue: Array[Vector2i] = []
	# Seed from bbox boundary cells only
	for r in range(min_r, max_r + 1):
		for q in range(min_q, max_q + 1):
			if q == min_q or r == min_r or q == max_q or r == max_r:
				var h := Vector2i(q, r)
				queue.append(h)
				visited[h] = true
	# BFS through non-placed cells
	while queue.size() > 0:
		var cur: Vector2i = queue.pop_front()
		for nb in HexUtil.neighbors(cur.x, cur.y):
			if not hex_map.call("_in_bounds", nb):
				continue
			if placed.has(nb):
				continue
			if not visited.has(nb):
				visited[nb] = true
				queue.append(nb)
	# Count interior cells (not visited and not placed is interior)
	var interior_count: int = 0
	for r2 in range(min_r, max_r + 1):
		for q2 in range(min_q, max_q + 1):
			var h2 := Vector2i(q2, r2)
			if not visited.has(h2) and not placed.has(h2):
				interior_count += 1
	# Map to bonus levels
	var cap_bonus: int = 0
	if interior_count >= 15:
		cap_bonus = 150
	elif interior_count >= 9:
		cap_bonus = 100
	elif interior_count >= 6:
		cap_bonus = 50
	# Apply to resource system if it exposes a setter
	if resource_system.has_method("set_honey_cap_bonus"):
		resource_system.call("set_honey_cap_bonus", cap_bonus)

func _expand_bbox_with(h: Vector2i) -> void:
	bbox_min_q = min(bbox_min_q, h.x)
	bbox_max_q = max(bbox_max_q, h.x)
	bbox_min_r = min(bbox_min_r, h.y)
	bbox_max_r = max(bbox_max_r, h.y)

func _recompute_bbox_from_placed() -> void:
	bbox_min_q = 999999
	bbox_max_q = -999999
	bbox_min_r = 999999
	bbox_max_r = -999999
	for key in placed.keys():
		_expand_bbox_with(key)

func _request_enclosure_recompute() -> void:
	recompute_pending = true
