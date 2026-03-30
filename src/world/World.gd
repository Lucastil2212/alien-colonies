extends Node2D

signal colony_anchor_claimed(total: int, delta: int)
signal waggle_corridor_placed()
signal heatmap_used()
signal structure_placed(kind: String)

@export var world_seed: int = 12345

# Colony Score settings
@export var score_target: int = 400
@export var score_w_honey: float = 1.0
@export var score_w_brood: float = 1.0
@export var score_w_anchor: float = 100.0

# Runtime mutators (also driven by difficulty preset from HUD at run start)
@export var mut_score_target_scale: float = 1.0
@export var mut_spore_scale: float = 1.0

var map_data
@onready var hex_map: Node2D = $HexMap
@onready var flower_root: Node2D = $FlowerFields
@onready var resource_system: Node = $ResourceSystem
@onready var apis: Node2D = $ApisFaction
@onready var vector_field: Node = null
@onready var build_system: Node = $BuildSystem
@onready var comb_root: Node2D = $CombRoot
@onready var mycelium: Node = null

# Colony Score state
var claimed_anchors: Dictionary = {}
var _score_accum: float = 0.0
var _current_score: int = 0

var heatmap_mode: int = 0
var world_elapsed: float = 0.0
@export var survive_minutes: float = 10.0
@export var defeat_delay_s: float = 6.0
var defeat_timer: float = -1.0
var spore_accumulator: float = 0.0
var vector_accumulator: float = 0.0
var last_upkeep_time: float = 0.0
var build_mode: String = "none"
# Track history of placed items for undo: each entry is {"type": String, "hex": Vector2i}
var build_history: Array = []
var _prev_claimed_anchor_count: int = 0
var _mycelium_spore_base: float = 1.0

func _ready() -> void:
	_generate()
	_update_hexmap_visuals()
	_spawn_apis()
	_ensure_vector_field()
	_setup_build()
	_ensure_mycelium()
	_ensure_callouts()
	call_deferred("_connect_hud")

func _generate() -> void:
	var columns: int = hex_map.get("columns")
	var rows: int = hex_map.get("rows")
	var size: float = hex_map.get("hex_size")
	var mapgen_script: Resource = load("res://src/world/MapGen.gd")
	map_data = mapgen_script.call("generate", world_seed, columns, rows, size)

func _connect_hud() -> void:
	var hud: Node = get_node_or_null("../HUD")
	if hud:
		hud.call("set_seed_value", world_seed)
		if not hud.is_connected("new_seed_requested", Callable(self, "_on_new_seed")):
			hud.connect("new_seed_requested", Callable(self, "_on_new_seed"))
		if not hud.is_connected("restart_seed_requested", Callable(self, "_on_restart_seed")):
			hud.connect("restart_seed_requested", Callable(self, "_on_restart_seed"))
		if hex_map and hex_map.has_signal("hover_info_changed") and hud.has_method("on_hover_info_changed"):
			if not hex_map.is_connected("hover_info_changed", Callable(hud, "on_hover_info_changed")):
				hex_map.connect("hover_info_changed", Callable(hud, "on_hover_info_changed"))
		hud.call("on_world_ready", self)
	else:
		set_process(true)

func apply_difficulty_index(idx: int) -> void:
	match idx:
		0:
			mut_score_target_scale = 0.85
			mut_spore_scale = 0.85
		1:
			mut_score_target_scale = 1.0
			mut_spore_scale = 1.0
		2:
			mut_score_target_scale = 1.15
			mut_spore_scale = 1.25
		_:
			mut_score_target_scale = 1.0
			mut_spore_scale = 1.0

func get_effective_score_target() -> int:
	if score_target <= 0:
		return 0
	return maxi(1, int(round(float(score_target) * mut_score_target_scale)))

func refresh_mycelium_mutators() -> void:
	if mycelium == null:
		return
	mycelium.set("spore_strength", _mycelium_spore_base * mut_spore_scale)

func get_spore_threat_near_home() -> float:
	if hex_map == null:
		return 0.0
	var home_any = hex_map.get("__home_hex__")
	var home: Vector2i = home_any as Vector2i
	if home.x < -9000:
		return 0.0
	var field: Dictionary = {}
	if mycelium and mycelium.has_method("get_spore_field"):
		field = mycelium.call("get_spore_field") as Dictionary
	var peak: float = 0.0
	var cols: int = int(hex_map.get("columns"))
	var rows: int = int(hex_map.get("rows"))
	for r in range(rows):
		for q in range(cols):
			var h := Vector2i(q, r)
			if Hex._hex_distance(home, h) <= 2:
				if field.has(h):
					peak = max(peak, float(field[h]))
	return peak

func has_unclaimed_anchor() -> bool:
	if map_data == null:
		return false
	for a in map_data.anchors:
		if not bool(claimed_anchors.get(a, false)):
			return true
	return false

func get_first_unclaimed_anchor_world() -> Vector2:
	if map_data == null or hex_map == null:
		return Vector2.ZERO
	for a in map_data.anchors:
		if not bool(claimed_anchors.get(a, false)):
			return hex_map.call("hex_to_world", a) as Vector2
	return Vector2.ZERO

func _ensure_callouts() -> void:
	var existing: Node = get_node_or_null("CalloutLayer")
	if existing:
		existing.set("world_ref", self)
		return
	var cl := Node2D.new()
	cl.name = "CalloutLayer"
	cl.set_script(load("res://src/world/CalloutLayer.gd"))
	add_child(cl)
	cl.set("world_ref", self)
	cl.z_index = 80

func _update_hexmap_visuals() -> void:
	if not hex_map:
		return
	if not map_data:
		return
	# Extend HexMap drawing by setting colors via exported arrays on the node itself
	hex_map.set("__biome_data__", map_data.biome)
	# Provide moisture array for moisture heatmap mode
	hex_map.set("__moisture_data__", map_data.moisture)
	hex_map.set("__anchors__", map_data.anchors)
	hex_map.call_deferred("queue_redraw")

	# Position flower fields at anchor hexes
	for child in flower_root.get_children():
		child.queue_free()
	for h in map_data.anchors:
		var f: Node2D = Node2D.new()
		f.set_script(load("res://src/world/FlowerField.gd"))
		f.position = hex_map.call("hex_to_world", h)
		flower_root.add_child(f)

func _clear_world_nodes() -> void:
	for child in flower_root.get_children():
		child.queue_free()
	for child in comb_root.get_children():
		child.queue_free()
	for child in apis.get_children():
		child.queue_free()
	if vector_field:
		vector_field.call("clear_all")

func _ensure_vector_field() -> void:
	if not vector_field:
		vector_field = Node.new()
		vector_field.set_script(load("res://src/world/VectorField.gd"))
		vector_field.name = "VectorField"
		add_child(vector_field)
	# Expose vector field to HexMap for waggle overlay sampling
	if hex_map:
		hex_map.set("__vector_field__", vector_field)

func _process(_delta: float) -> void:
	world_elapsed += _delta
	# Throttle vector field decay to ~5 Hz
	vector_accumulator += _delta
	if vector_field and vector_accumulator >= 0.2:
		vector_accumulator = 0.0
		vector_field.call("decay_step")
		# Waggle upkeep exactly once per second
		if world_elapsed - last_upkeep_time >= 1.0:
			last_upkeep_time = world_elapsed
			var upkeep: float = float(vector_field.get("upkeep_honey_per_min")) / 60.0
			if resource_system.call("spend_honey", upkeep):
				vector_field.call("refresh_from_upkeep")
	# Throttle spore field updates to ~5 Hz
	spore_accumulator += _delta
	if spore_accumulator >= 0.25:
		spore_accumulator = 0.0
		_update_spore_field()
	# Throttled spore field updates handled above; now update Colony Score at ~1 Hz
	_score_accum += _delta
	if _score_accum >= 1.0:
		_score_accum = 0.0
		_recompute_claimed_anchors()
		_current_score = compute_colony_score()
		var hud: Node = get_node_or_null("../HUD")
		if hud:
			hud.call("set_score", _current_score, get_effective_score_target())

	_check_win_lose()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("place_route"):
		hex_map.call("start_route")
		# Ensure user sees waggle overlay while placing
		heatmap_mode = 1
		hex_map.set("heatmap_mode", heatmap_mode)
		var hud: Node = get_node("../HUD")
		if hud:
			hud.call("set_heatmap_mode", heatmap_mode)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT:
		# Finish route and imprint into vector field
		var routes: Array = hex_map.call("get_and_clear_routes")
		if routes.size() > 0:
			emit_signal("waggle_corridor_placed")
		for r in routes:
			var a: Vector2i = r["a"]
			var b: Vector2i = r["b"]
			vector_field.call("imprint_segment", a, b, 1, 0.5)
	elif event.is_action_pressed("toggle_heatmap"):
		heatmap_mode = (heatmap_mode + 1) % 4
		hex_map.set("heatmap_mode", heatmap_mode)
		var hud: Node = get_node("../HUD")
		if hud:
			hud.call("set_heatmap_mode", heatmap_mode)
		emit_signal("heatmap_used")
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var h: Vector2i = hex_map.call("_hex_at", get_global_mouse_position())
		if not hex_map.call("_in_bounds", h):
			return
		# Quick comb build with B held
		if Input.is_key_pressed(Key.KEY_B):
			if build_system.call("place_comb", h):
				build_history.append({"type": "comb", "hex": h})
				emit_signal("structure_placed", "comb")
				return
		# Palette-driven builds
		match build_mode:
			"comb":
				if build_system.call("place_comb", h):
					build_history.append({"type": "comb", "hex": h})
					emit_signal("structure_placed", "comb")
			"storage":
				if build_system.call("place_storage", h):
					build_history.append({"type": "storage", "hex": h})
					emit_signal("structure_placed", "storage")
			"resin":
				if build_system.call("place_resin", h):
					build_history.append({"type": "resin", "hex": h})
					emit_signal("structure_placed", "resin")

func _spawn_apis() -> void:
	if not apis:
		return
	var home_hex: Vector2i = Vector2i(0, 0)
	if map_data.anchors.size() > 0:
		home_hex = map_data.anchors[0]
	var home_pos: Vector2 = hex_map.call("hex_to_world", home_hex)
	apis.set("worker_scene", load("res://scenes/apis/WorkerBee.tscn"))
	apis.set("guard_scene", load("res://scenes/apis/GuardBee.tscn"))
	apis.set("drone_scene", load("res://scenes/apis/DroneBee.tscn"))
	apis.set("queen_scene", load("res://scenes/apis/QueenBee.tscn"))
	apis.call("setup", self, home_pos, resource_system)
	apis.call_deferred("spawn_initial")
	# Mark home/queen visually on map for clarity
	if hex_map:
		hex_map.set("__home_hex__", home_hex)

	# Provide vector field reference to workers after spawn
	await get_tree().process_frame
	for child in apis.get_children():
		if child.has_method("set"):
			child.set("vector_field", vector_field)
			if mycelium:
				child.set("mycelium", mycelium)

func _setup_build() -> void:
	build_system.call("setup", hex_map, resource_system, comb_root, self)

func set_build_mode(mode: String) -> void:
	build_mode = mode
	if mode == "comb":
		# optional: show ghost via HexMap hover tint
		hex_map.set("hover_color", Color(0.9, 0.8, 0.4, 0.6))
	elif mode == "storage":
		hex_map.set("hover_color", Color(0.6, 0.9, 0.6, 0.6))
	elif mode == "resin":
		hex_map.set("hover_color", Color(0.9, 0.6, 0.2, 0.6))
	else:
		hex_map.set("hover_color", Color(0.9, 0.8, 0.2, 0.6))
	# Inform HexMap of current build mode for ghost preview
	hex_map.set("__build_mode__", build_mode)

func undo_last_build() -> void:
	if build_history.size() == 0:
		return
	var last = build_history.pop_back()
	var t: String = String(last.get("type", "comb"))
	var h: Vector2i = last.get("hex", Vector2i(0, 0))
	match t:
		"comb":
			build_system.call("remove_comb", h)
		"storage":
			build_system.call("remove_storage", h)
		"resin":
			build_system.call("remove_resin", h)

func _ensure_mycelium() -> void:
	if not mycelium:
		mycelium = Node.new()
		mycelium.name = "MyceliumAI"
		mycelium.set_script(load("res://src/ai/MyceliumAI.gd"))
		add_child(mycelium)
		mycelium.call("setup", map_data, hex_map)
	_mycelium_spore_base = float(mycelium.get("spore_strength"))
	refresh_mycelium_mutators()

func _recompute_claimed_anchors() -> void:
	claimed_anchors.clear()
	if not build_system:
		return
	var placed: Dictionary = build_system.get("placed")
	for a in map_data.anchors:
		claimed_anchors[a] = _is_anchor_claimed(a, placed)
	var claimed_n: int = 0
	for a in map_data.anchors:
		if bool(claimed_anchors.get(a, false)):
			claimed_n += 1
	if claimed_n > _prev_claimed_anchor_count:
		emit_signal("colony_anchor_claimed", claimed_n, claimed_n - _prev_claimed_anchor_count)
		_prev_claimed_anchor_count = claimed_n
	elif claimed_n < _prev_claimed_anchor_count:
		_prev_claimed_anchor_count = claimed_n
	# Push claimed anchors to HexMap for visual rings
	if hex_map:
		hex_map.set("__claimed_anchors__", claimed_anchors)
		hex_map.call_deferred("queue_redraw")

func _is_anchor_claimed(a: Vector2i, placed: Dictionary) -> bool:
	for h in placed.keys():
		if Hex._hex_distance(a, h) <= 1:
			return true
	return false

func compute_colony_score() -> int:
	var honey: float = float(resource_system.get("honey"))
	var brood: float = float(resource_system.get("brood"))
	var anchors_claimed: int = 0
	for a in map_data.anchors:
		if bool(claimed_anchors.get(a, false)):
			anchors_claimed += 1
	return int(honey * score_w_honey + brood * score_w_brood + float(anchors_claimed) * score_w_anchor)

func _on_new_seed(s: int) -> void:
	world_seed = s
	_restart_from_seed()

func _on_restart_seed() -> void:
	_restart_from_seed()

func _restart_from_seed() -> void:
	set_process(false)
	_clear_world_nodes()
	if mycelium:
		mycelium.queue_free()
		mycelium = null
	_generate()
	_update_hexmap_visuals()
	_spawn_apis()
	_ensure_vector_field()
	_ensure_mycelium()
	world_elapsed = 0.0
	defeat_timer = -1.0
	spore_accumulator = 0.0
	vector_accumulator = 0.0
	last_upkeep_time = 0.0
	_prev_claimed_anchor_count = 0
	_score_accum = 0.0
	_current_score = 0
	set_process(true)
	var hud: Node = get_node_or_null("../HUD")
	if hud:
		hud.call("set_seed_value", world_seed)
		hud.call("on_world_restarted", self)

func _update_spore_field() -> void:
	if not mycelium:
		return
	mycelium.call("step", 0.2) # low-frequency growth step
	var spore_field: Dictionary = mycelium.call("get_spore_field")
	hex_map.set("__spore_data__", spore_field)
	hex_map.call_deferred("queue_redraw")

func _check_win_lose() -> void:
	# Win: Colony Score target (primary if target > 0)
	if score_target > 0:
		if _current_score >= get_effective_score_target():
			_end_game(true, "score")
			return
	else:
		# Fallback: survive N minutes
		if survive_minutes > 0 and world_elapsed >= survive_minutes * 60.0:
			_end_game(true, "survive")
			return
	# Lose: queen dead triggers defeat timer
	var queen: Node = apis.find_child("QueenBee", true, false)
	if queen == null:
		if defeat_timer < 0.0:
			defeat_timer = defeat_delay_s
	if defeat_timer >= 0.0:
		defeat_timer -= get_process_delta_time()
		if defeat_timer <= 0.0:
			_end_game(false, "")

func get_run_summary(victory: bool, win_mode: String) -> Dictionary:
	var honey: float = float(resource_system.get("honey"))
	var brood: float = float(resource_system.get("brood"))
	var anchors_claimed: int = 0
	for a in map_data.anchors:
		if bool(claimed_anchors.get(a, false)):
			anchors_claimed += 1
	var honey_pts: int = int(honey * score_w_honey)
	var brood_pts: int = int(brood * score_w_brood)
	var anchor_pts: int = int(float(anchors_claimed) * score_w_anchor)
	return {
		"victory": victory,
		"win_mode": win_mode,
		"seed": world_seed,
		"time_s": world_elapsed,
		"score": _current_score,
		"score_target": get_effective_score_target() if score_target > 0 else 0,
		"honey": honey,
		"brood": brood,
		"anchors_claimed": anchors_claimed,
		"anchors_total": map_data.anchors.size(),
		"score_parts": {"honey_pts": honey_pts, "brood_pts": brood_pts, "anchor_pts": anchor_pts},
	}

func _end_game(victory: bool, win_mode: String) -> void:
	set_process(false)
	var hud: Node = get_node_or_null("../HUD")
	if hud and hud.has_method("show_end_screen"):
		hud.call("show_end_screen", get_run_summary(victory, win_mode))
	elif hud:
		var msg: String = "Victory" if victory else "Defeat: Queen lost"
		if hud.has_method("show_end"):
			hud.call("show_end", msg)

func get_hover_object_stats(hex: Vector2i) -> String:
	# Return a concise description for the nearest object/unit to the hex center
	if not hex_map:
		return ""
	var center_any = hex_map.call("hex_to_world", hex)
	var center: Vector2 = center_any as Vector2
	var best_node: Node2D = null
	var best_d: float = 1e9
	var radius_px: float = float(hex_map.get("hex_size")) * 0.8
	# Search in comb/buildings
	for n in comb_root.get_children():
		if n is Node2D and n.has_method("get_hover_stats"):
			var d: float = (n.global_position - center).length()
			if d < best_d and d <= radius_px:
				best_d = d
				best_node = n
	# Search flowers
	for n2 in flower_root.get_children():
		if n2 is Node2D and n2.has_method("get_hover_stats"):
			var d2: float = (n2.global_position - center).length()
			if d2 < best_d and d2 <= radius_px:
				best_d = d2
				best_node = n2
	# Search units
	for u in apis.get_children():
		if u is Node2D and u.has_method("get_hover_stats"):
			var du: float = (u.global_position - center).length()
			if du < best_d and du <= radius_px:
				best_d = du
				best_node = u
	if best_node:
		return String(best_node.call("get_hover_stats"))
	return ""
