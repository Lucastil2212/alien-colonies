extends Node2D

func _draw() -> void:
	var size := 24.0
	var corners := Hex.hex_corners_pointy(Vector2.ZERO, size * 0.9)
	draw_colored_polygon(corners, Color(1.0, 0.9, 0.6, 0.95))
	draw_polyline(corners + PackedVector2Array([corners[0]]), Color(0.6, 0.5, 0.2), 2.0)

func _ready() -> void:
	queue_redraw()
	# Slightly above map but below units
	z_index = -50
	z_as_relative = false

func get_hover_stats() -> String:
	return "Comb Tile"
