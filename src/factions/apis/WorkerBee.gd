extends Node2D

var HexUtil: Script = null

@export var move_speed: float = 140.0
@export var carry_cap_nectar: float = 12.0
@export var carry_cap_pollen: float = 8.0
@export var max_hp: float = 40.0

var carried_nectar: float = 0.0
var carried_pollen: float = 0.0

var home_pos: Vector2
var resource_system: Node
var world_node: Node
var vector_field: Node
var mycelium: Node
@export var spore_slow_factor: float = 0.6
@export var spore_dot_per_sec: float = 1.0
var hp: float = 0.0

enum State { IDLE, TO_FLOWER, HARVEST, RETURN }
var state: int = State.IDLE
var target_flower: Node2D

func _ready() -> void:
	HexUtil = load("res://src/core/Hex.gd")
	hp = max_hp
	set_process(true)

func _process(delta: float) -> void:
	match state:
		State.IDLE:
			_select_flower()
			if target_flower and is_instance_valid(target_flower):
				state = State.TO_FLOWER
		State.TO_FLOWER:
			if not target_flower or not is_instance_valid(target_flower):
				state = State.IDLE
			else:
				_move_towards(target_flower.global_position, delta)
				if global_position.distance_to(target_flower.global_position) < 8.0:
					state = State.HARVEST
		State.HARVEST:
			if not target_flower or not is_instance_valid(target_flower):
				state = State.RETURN
			else:
				var req_n: float = max(0.0, carry_cap_nectar - carried_nectar)
				var req_p: float = max(0.0, carry_cap_pollen - carried_pollen)
				var taken: Dictionary = target_flower.call("harvest", req_n, req_p)
				carried_nectar += float(taken.get("nectar", 0.0))
				carried_pollen += float(taken.get("pollen", 0.0))
			if carried_nectar >= carry_cap_nectar or carried_pollen >= carry_cap_pollen:
				state = State.RETURN
			else:
				# small linger
				if randf() < 0.02:
					state = State.RETURN
		State.RETURN:
			_move_towards(home_pos, delta)
			if global_position.distance_to(home_pos) < 10.0:
				if resource_system:
					resource_system.call("deposit_nectar", carried_nectar)
					resource_system.call("deposit_pollen", carried_pollen)
				carried_nectar = 0.0
				carried_pollen = 0.0
				state = State.IDLE

func _move_towards(goal: Vector2, delta: float) -> void:
	var dir := (goal - global_position).normalized()
	# Apply waggle vector field if available
	if vector_field and world_node:
		var hex_map := world_node.get_node("HexMap")
		var axial_f: Vector2 = HexUtil.pixel_to_axial_pointy(hex_map.to_local(global_position), hex_map.get("hex_size"))
		var hex: Vector2i = HexUtil.axial_round(axial_f.x, axial_f.y)
		var v: Vector2 = vector_field.call("get_vector", hex)
		if v.length() > 0.01:
			var v_dir := Vector2(v.x, v.y)
			dir = (dir + v_dir).normalized()
	var speed := move_speed
	if mycelium and world_node:
		var spore_field: Dictionary = mycelium.call("get_spore_field")
		var hm := world_node.get_node("HexMap")
		var af: Vector2 = HexUtil.pixel_to_axial_pointy(hm.to_local(global_position), hm.get("hex_size"))
		var h: Vector2i = HexUtil.axial_round(af.x, af.y)
		if spore_field.has(h):
			speed *= spore_slow_factor
			apply_damage(spore_dot_per_sec * delta)
	global_position += dir * speed * delta
	queue_redraw()

func _draw() -> void:
	# Visualize intent: draw arrow to flower or home when moving
	var col := Color(1.0, 0.9, 0.2, 0.8)
	match state:
		State.TO_FLOWER:
			if target_flower and is_instance_valid(target_flower):
				var to := to_local(target_flower.global_position)
				draw_line(Vector2.ZERO, to, col, 2.0)
				var dir := (to - Vector2.ZERO).normalized()
				var head := to
				draw_polygon(PackedVector2Array([head, head + dir.rotated(-0.8) * 6.0, head + dir.rotated(0.8) * 6.0]), [col])
		State.RETURN:
			if home_pos:
				var to2 := to_local(home_pos)
				draw_line(Vector2.ZERO, to2, Color(0.7, 1.0, 0.7, 0.8), 2.0)
				var dir2 := (to2 - Vector2.ZERO).normalized()
				var head2 := to2
				draw_polygon(PackedVector2Array([head2, head2 + dir2.rotated(-0.8) * 6.0, head2 + dir2.rotated(0.8) * 6.0]), [Color(0.7, 1.0, 0.7, 0.8)])

func _state_name() -> String:
	match state:
		State.IDLE: return "Idle"
		State.TO_FLOWER: return "To Flower"
		State.HARVEST: return "Harvest"
		State.RETURN: return "Return"
	return "?"

func get_hover_stats() -> String:
	return "Worker — HP %.0f | Carry N %.0f/%.0f, P %.0f/%.0f | %s" % [
		hp, carried_nectar, carry_cap_nectar, carried_pollen, carry_cap_pollen, _state_name()
	]

func _select_flower() -> void:
	if not world_node:
		return
	var flowers := world_node.get_node("FlowerFields").get_children()
	var best: Node2D = null
	var best_d := 1e9
	for f in flowers:
		var d := global_position.distance_to(f.global_position)
		if d < best_d:
			best_d = d
			best = f
	target_flower = best

func apply_damage(d: float) -> void:
	hp = max(0.0, hp - d)
	if hp <= 0.0:
		queue_free()
