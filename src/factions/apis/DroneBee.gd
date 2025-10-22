extends Node2D

var base_pos: Vector2
var t: float = 0.0

func _process(delta: float) -> void:
	t += delta
	global_position = base_pos + Vector2(0, sin(t * 2.0) * 6.0)
