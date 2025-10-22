extends Node

@export var decay_lambda: float = 0.04
@export var upkeep_honey_per_min: float = 5.0
var field: Dictionary = {}
var segments: Array[Dictionary] = []

func imprint_segment(a_hex: Vector2i, b_hex: Vector2i, radius: int, alpha: float) -> void:
	var line := Hex.hex_line(a_hex, b_hex)
	var dir_vec := (Vector2(b_hex.x, b_hex.y) - Vector2(a_hex.x, a_hex.y)).normalized()
	for h in line:
		for p in Hex.hex_range(h, radius):
			var key := Vector2i(p.x, p.y)
			var v: Vector2 = field.get(key, Vector2.ZERO)
			field[key] = v.lerp(dir_vec, alpha)
	segments.append({"a": a_hex, "b": b_hex, "radius": radius})

func get_vector(h: Vector2i) -> Vector2:
	return field.get(h, Vector2.ZERO)

func decay_step() -> void:
	var keys := field.keys()
	for k in keys:
		field[k] = field[k] * (1.0 - decay_lambda)
		if field[k].length_squared() < 0.0001:
			field.erase(k)

func refresh_from_upkeep() -> void:
	# Re-imprint stored segments lightly to maintain lanes when upkeep paid
	for s in segments:
		var a: Vector2i = s["a"]
		var b: Vector2i = s["b"]
		var radius: int = int(s["radius"])
		var dir_vec := (Vector2(b.x, b.y) - Vector2(a.x, a.y)).normalized()
		var line := Hex.hex_line(a, b)
		for h in line:
			for p in Hex.hex_range(h, radius):
				var key := Vector2i(p.x, p.y)
				var v: Vector2 = field.get(key, Vector2.ZERO)
				field[key] = v.lerp(dir_vec, 0.1)

func clear_all() -> void:
	field.clear()
	segments.clear()
