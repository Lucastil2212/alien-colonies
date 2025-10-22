extends Node2D

@export var move_speed: float = 120.0
var home_pos: Vector2
var angle: float = 0.0

func _process(delta: float) -> void:
	angle += delta
	var radius := 24.0
	global_position = home_pos + Vector2(cos(angle), sin(angle)) * radius
