extends Node2D

var HexUtil: Script = null
var MapGenClass: Script = null

@export var columns: int = 40
@export var rows: int = 30
@export var hex_size: float = 24.0
@export var grid_color: Color = Color(0.2, 0.25, 0.3, 0.6)
@export var hover_color: Color = Color(0.9, 0.8, 0.2, 0.6)
@export var waggle_color: Color = Color(1.0, 0.9, 0.2, 0.6)

var hover_hex: Vector2i = Vector2i(-9999, -9999)
var __biome_data__: PackedInt32Array
var __anchors__: Array[Vector2i] = []
var __waggle_segments__: Array = []
var placing_route: bool = false
var route_start: Vector2i = Vector2i(-9999, -9999)
var __spore_data__: Dictionary = {}
var heatmap_mode: int = 0 # 0=biome,1=waggle,2=moisture (stub),3=spore

func _ready() -> void:
	HexUtil = load("res://src/core/Hex.gd")
	MapGenClass = load("res://src/world/MapGen.gd")
	set_process_unhandled_input(true)
	queue_redraw()

func _draw() -> void:
	# Draw grid outlines
	for r in range(rows):
		for q in range(columns):
			var center: Vector2 = HexUtil.axial_to_pixel_pointy(float(q), float(r), hex_size)
			var corners: PackedVector2Array = HexUtil.hex_corners_pointy(center, hex_size)
			var idx: int = r * columns + q
			var cell_color: Color = grid_color
			match heatmap_mode:
				0:
					if __biome_data__ and idx < __biome_data__.size():
						cell_color = _biome_color(__biome_data__[idx])
				3:
					var v: float = 0.0
					var key: Vector2i = Vector2i(q, r)
					if __spore_data__.has(key):
						v = float(__spore_data__[key])
					var t: float = clamp(v / 2.5, 0.0, 1.0)
					cell_color = Color(0.4 + 0.6*t, 0.4, 0.4, 0.6 + 0.3*t)
				_:
					cell_color = grid_color
			draw_colored_polygon(corners, cell_color)
			draw_polyline(corners + PackedVector2Array([corners[0]]), Color.BLACK, 1.0)

	# Hover highlight
	if hover_hex.x > -9999:
		var c: Vector2 = HexUtil.axial_to_pixel_pointy(hover_hex.x, hover_hex.y, hex_size)
		var hc: PackedVector2Array = HexUtil.hex_corners_pointy(c, hex_size)
		draw_colored_polygon(hc, hover_color)

	# Anchors
	for a in __anchors__:
		var ac: Vector2 = HexUtil.axial_to_pixel_pointy(a.x, a.y, hex_size)
		draw_circle(ac, hex_size * 0.3, Color(1, 0.2, 0.2, 0.9))

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover_to(get_global_mouse_position())
		queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var h := _hex_at(get_global_mouse_position())
		if _in_bounds(h):
			# Placeholder: selection feedback; later will emit signal
			hover_hex = h
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and placing_route:
		var h2 := _hex_at(get_global_mouse_position())
		if _in_bounds(h2) and route_start.x > -9999:
			__waggle_segments__.append({"a": route_start, "b": h2})
			route_start = Vector2i(-9999, -9999)
			placing_route = false
			emit_signal("route_created")
			queue_redraw()


func _hover_to(pos: Vector2) -> void:
	var h := _hex_at(pos)
	if _in_bounds(h):
		hover_hex = h
	else:
		hover_hex = Vector2i(-9999, -9999)

func _hex_at(pos: Vector2) -> Vector2i:
	var local: Vector2 = to_local(pos)
	var axial: Vector2 = HexUtil.pixel_to_axial_pointy(local, hex_size)
	return HexUtil.axial_round(axial.x, axial.y)

func _in_bounds(h: Vector2i) -> bool:
	return h.x >= 0 and h.x < columns and h.y >= 0 and h.y < rows

func hex_to_world(h: Vector2i) -> Vector2:
	return HexUtil.axial_to_pixel_pointy(h.x, h.y, hex_size)

func _biome_color(b: int) -> Color:
	match b:
		MapGenClass.BIOME_MEADOW:
			return Color(0.45, 0.75, 0.35, 1.0)
		MapGenClass.BIOME_WETLAND:
			return Color(0.3, 0.55, 0.7, 1.0)
		MapGenClass.BIOME_ROCKY:
			return Color(0.55, 0.55, 0.6, 1.0)
		_:
			return Color(0.5, 0.65, 0.5, 1.0)

signal route_created

func start_route() -> void:
	placing_route = true
	route_start = hover_hex
	queue_redraw()

func get_and_clear_routes() -> Array:
	var out := __waggle_segments__.duplicate(true)
	__waggle_segments__.clear()
	return out
