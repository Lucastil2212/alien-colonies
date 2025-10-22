extends Node2D

var HexUtil: Script = null

@export var move_speed: float = 140.0
@export var carry_cap_nectar: float = 10.0
@export var carry_cap_pollen: float = 6.0

var carried_nectar: float = 0.0
var carried_pollen: float = 0.0

var home_pos: Vector2
var resource_system: Node
var world_node: Node
var vector_field: Node
var mycelium: Node
@export var spore_slow_factor: float = 0.6
@export var spore_dot_per_sec: float = 1.0

enum State { IDLE, TO_FLOWER, HARVEST, RETURN }
var state: int = State.IDLE
var target_flower: Node2D

func _ready() -> void:
	HexUtil = load("res://src/core/Hex.gd")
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
			# Apply DoT by depositing negative nectar (interpreted as cost) or future health system
			# For MVP: drain honey as upkeep-like penalty to represent harm
			var rs := world_node.get_node("../ResourceSystem")
			if rs:
				rs.call("spend_honey", spore_dot_per_sec * delta)
	global_position += dir * speed * delta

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
