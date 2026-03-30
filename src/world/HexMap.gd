extends Node2D

signal hover_info_changed(bbcode: String)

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
var __moisture_data__: PackedFloat32Array
var __vector_field__: Node = null
var __build_mode__: String = "none"
var __claimed_anchors__: Dictionary = {}
var __hover_text__: String = ""
var __home_hex__: Vector2i = Vector2i(-9999, -9999)

func _ready() -> void:
	HexUtil = load("res://src/core/Hex.gd")
	MapGenClass = load("res://src/world/MapGen.gd")
	set_process_unhandled_input(true)
	# Ensure map renders beneath units/objects
	z_index = -200
	z_as_relative = false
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
				2:
					if __moisture_data__ and idx < __moisture_data__.size():
						var mv: float = clamp(__moisture_data__[idx], 0.0, 1.0)
						# blue-ish gradient for moisture
						cell_color = Color(0.3 * (1.0 - mv), 0.5 * (1.0 - mv), 0.8 * mv + 0.2, 0.9)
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
			draw_polyline(corners + PackedVector2Array([corners[0]]), Color(0, 0, 0, 0.9), 2.0)

	# Hover highlight
	if hover_hex.x > -9999:
		var c: Vector2 = HexUtil.axial_to_pixel_pointy(hover_hex.x, hover_hex.y, hex_size)
		var hc: PackedVector2Array = HexUtil.hex_corners_pointy(c, hex_size)
		draw_colored_polygon(hc, hover_color)
		match __build_mode__:
			"storage":
				_draw_ghost_circle(c, Color(0.5, 1.0, 0.5, 0.6))
			"resin":
				_draw_ghost_ring(c, Color(1.0, 0.6, 0.2, 0.7))

	# Waggle route placement preview
	if placing_route and route_start.x > -9999:
		var s: Vector2 = HexUtil.axial_to_pixel_pointy(route_start.x, route_start.y, hex_size)
		# Start marker
		draw_circle(s, hex_size * 0.25, Color(1.0, 0.95, 0.3, 0.9))
		if hover_hex.x > -9999:
			var e: Vector2 = HexUtil.axial_to_pixel_pointy(hover_hex.x, hover_hex.y, hex_size)
			var dir: Vector2 = (e - s).normalized()
			var col: Color = Color(waggle_color.r, waggle_color.g, waggle_color.b, 0.95)
			draw_line(s, e, col, 3.0)
			var head_base: Vector2 = e
			var left: Vector2 = head_base + dir.rotated(-0.9) * 8.0
			var right: Vector2 = head_base + dir.rotated(0.9) * 8.0
			draw_polygon(PackedVector2Array([head_base, left, right]), [col])

	# Anchors
	for a in __anchors__:
		var ac: Vector2 = HexUtil.axial_to_pixel_pointy(a.x, a.y, hex_size)
		draw_circle(ac, hex_size * 0.3, Color(1, 0.2, 0.2, 0.9))
		# If claimed, draw a subtle ring highlight
		if __claimed_anchors__.has(a) and bool(__claimed_anchors__[a]):
			var ring_col := Color(1.0, 0.9, 0.3, 0.7)
			draw_arc(ac, hex_size * 0.55, 0, TAU, 36, ring_col, 2.0)

	# Home marker (queen origin)
	if __home_hex__.x > -9999:
		var hc: Vector2 = HexUtil.axial_to_pixel_pointy(__home_hex__.x, __home_hex__.y, hex_size)
		draw_circle(hc, hex_size * 0.35, Color(0.2, 0.9, 0.3, 0.9))
		draw_circle(hc, hex_size * 0.18, Color(0.1, 0.5, 0.15, 0.9))

	# Waggle vectors overlay (mode 1): draw sampled arrows with heads
	if heatmap_mode == 1 and __vector_field__:
		for r in range(0, rows, 2):
			for q in range(0, columns, 2):
				var h: Vector2i = Vector2i(q, r)
				var v: Vector2 = __vector_field__.call("get_vector", h)
				var mag: float = v.length()
				if mag > 0.05:
					var c2: Vector2 = HexUtil.axial_to_pixel_pointy(q, r, hex_size)
					var dir: Vector2 = v.normalized()
					var len: float = clamp(mag * 12.0, 8.0, 18.0)
					var col: Color = Color(waggle_color.r, waggle_color.g, waggle_color.b, clamp(0.4 + mag * 0.6, 0.4, 1.0))
					draw_line(c2 - dir * len * 0.5, c2 + dir * len * 0.4, col, 3.0)
					var head_base: Vector2 = c2 + dir * len * 0.4
					var left: Vector2 = head_base + dir.rotated(-0.9) * 6.0
					var right: Vector2 = head_base + dir.rotated(0.9) * 6.0
					draw_polygon(PackedVector2Array([head_base, left, right]), [col])
		# Moving dots along stored segments to indicate flow
		var segs: Array = __vector_field__.get("segments") if __vector_field__.has_method("get") else []
		if segs and segs.size() > 0:
			var t: float = float(Time.get_ticks_msec()) / 1000.0
			for s in segs:
				if not (s.has("a") and s.has("b")):
					continue
				var a: Vector2i = s["a"]
				var b: Vector2i = s["b"]
				var a_px: Vector2 = HexUtil.axial_to_pixel_pointy(a.x, a.y, hex_size)
				var b_px: Vector2 = HexUtil.axial_to_pixel_pointy(b.x, b.y, hex_size)
				var dir2: Vector2 = (b_px - a_px)
				var seg_len: float = max(1.0, dir2.length())
				var dirn: Vector2 = dir2 / seg_len
				var dots: int = 6
				for i in dots:
					var phase: float = fmod(t * 40.0 + float(i) / float(dots), 1.0)
					var p: Vector2 = a_px + dirn * (phase * seg_len)
					draw_circle(p, 2.0, Color(waggle_color.r, waggle_color.g, waggle_color.b, 0.9))

func _draw_ghost_circle(center: Vector2, color: Color) -> void:
	draw_circle(center, hex_size * 0.45, color)
	draw_circle(center, hex_size * 0.25, Color(color.r * 0.9, color.g * 0.9, color.b * 0.9, min(1.0, color.a + 0.2)))

func _draw_ghost_ring(center: Vector2, color: Color) -> void:
	var inner: float = hex_size * 0.35
	var outer: float = hex_size * 0.55
	draw_arc(center, outer, 0, TAU, 30, color, 3.0)
	draw_arc(center, inner, 0, TAU, 30, color, 2.0)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_hover_to(get_global_mouse_position())
		_update_hover_text()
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
	__hover_text__ = ""

func _update_hover_text() -> void:
	if hover_hex.x < 0:
		__hover_text__ = ""
		emit_signal("hover_info_changed", "")
		return
	# Basic tile info
	var parts: Array[String] = []
	var idx: int = hover_hex.y * columns + hover_hex.x
	if __biome_data__ and idx < __biome_data__.size():
		parts.append("Tile: %s" % _biome_name(__biome_data__[idx]))
	if __moisture_data__ and idx < __moisture_data__.size():
		parts.append("Moisture: %.2f" % clamp(__moisture_data__[idx], 0.0, 1.0))
	# Spore
	var sp: float = 0.0
	if __spore_data__.has(hover_hex):
		sp = float(__spore_data__[hover_hex])
		parts.append("Spore: %.2f" % sp)
	# Object at tile (comb/storage/resin/units)
	var world := get_node("../World") if has_node("../World") else null
	if world and world.has_method("get_hover_object_stats"):
		var obj_txt := String(world.call("get_hover_object_stats", hover_hex))
		if obj_txt.length() > 0:
			parts.append(obj_txt)
	# Build mode hint
	if __build_mode__ == "comb":
		parts.append("Place Comb")
	elif __build_mode__ == "storage":
		parts.append("Place Storage")
	elif __build_mode__ == "resin":
		parts.append("Place Resin")
	__hover_text__ = ", ".join(parts)
	var payload: String = __hover_text__
	if payload.length() == 0 and hover_hex.x >= 0:
		payload = "Tile empty"
	emit_signal("hover_info_changed", payload)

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

func _biome_name(b: int) -> String:
	match b:
		MapGenClass.BIOME_MEADOW: return "Meadow"
		MapGenClass.BIOME_WETLAND: return "Wetland"
		MapGenClass.BIOME_ROCKY: return "Rocky"
		_: return "Plains"

signal route_created

func start_route() -> void:
	placing_route = true
	route_start = hover_hex
	queue_redraw()

func get_and_clear_routes() -> Array:
	var out := __waggle_segments__.duplicate(true)
	__waggle_segments__.clear()
	return out
