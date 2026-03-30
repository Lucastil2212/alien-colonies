extends Node2D

## Pulsing rings for queen, first unclaimed anchor, and home when spore pressure is high.

@export var enabled: bool = true
@export var threat_pulse_threshold: float = 12.0

var world_ref: Node2D


func _process(_delta: float) -> void:
	if enabled and world_ref:
		queue_redraw()


func _draw() -> void:
	if not enabled or world_ref == null:
		return
	var t: float = Time.get_ticks_msec() * 0.003
	var pulse: float = 0.55 + 0.45 * sin(t)

	var apis: Node2D = world_ref.get_node_or_null("ApisFaction") as Node2D
	if apis:
		var q: Node = apis.find_child("QueenBee", true, false)
		if q and q is Node2D:
			var qp: Vector2 = (q as Node2D).position
			draw_arc(qp, 16.0 + pulse * 12.0, 0.0, TAU, 48, Color(0.25, 0.95, 0.5, 0.88 * pulse), 2.5)

	if world_ref.has_method("has_unclaimed_anchor") and bool(world_ref.call("has_unclaimed_anchor")):
		if world_ref.has_method("get_first_unclaimed_anchor_world"):
			var ap: Vector2 = world_ref.call("get_first_unclaimed_anchor_world") as Vector2
			draw_arc(ap, 20.0 + pulse * 8.0, 0.0, TAU, 48, Color(1.0, 0.35, 0.35, 0.78 * pulse), 2.5)

	if world_ref.has_method("get_spore_threat_near_home"):
		var th: float = float(world_ref.call("get_spore_threat_near_home"))
		if th >= threat_pulse_threshold:
			var hex_map: Node2D = world_ref.get_node_or_null("HexMap") as Node2D
			if hex_map:
				var home_any = hex_map.get("__home_hex__")
				var home: Vector2i = home_any as Vector2i
				if home.x > -9000:
					var c: Vector2 = hex_map.call("hex_to_world", home) as Vector2
					draw_arc(c, 36.0 + pulse * 10.0, 0.0, TAU, 56, Color(0.95, 0.15, 0.12, 0.42 * pulse), 3.0)
