extends Node2D

var base_pos: Vector2
var t: float = 0.0
@export var max_hp: float = 80.0
@export var spore_slow_factor: float = 0.6
@export var spore_dot_per_sec: float = 1.0
var hp: float = 0.0
var world_node: Node
var mycelium: Node
var HexUtil: Script = null

func _ready() -> void:
	HexUtil = load("res://src/core/Hex.gd")
	hp = max_hp
	set_process(true)
	z_index = 210
	z_as_relative = false

func _process(delta: float) -> void:
	t += delta
	var speed_scale := 1.0
	if mycelium and world_node:
		var spore_field: Dictionary = mycelium.call("get_spore_field")
		var hm := world_node.get_node("HexMap")
		var af: Vector2 = HexUtil.pixel_to_axial_pointy(hm.to_local(global_position), hm.get("hex_size"))
		var h: Vector2i = HexUtil.axial_round(af.x, af.y)
		if spore_field.has(h):
			speed_scale *= spore_slow_factor
			apply_damage(spore_dot_per_sec * delta)
	global_position = base_pos + Vector2(0, sin(t * 2.0 * speed_scale) * 6.0)

func apply_damage(d: float) -> void:
	hp = max(0.0, hp - d)
	if hp <= 0.0:
		queue_free()

func get_hover_stats() -> String:
	return "Drone — HP %.0f" % [hp]
