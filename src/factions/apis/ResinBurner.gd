extends Node2D

@export var radius: int = 2
@export var strength: float = 2.0

var _t: float = 0.0

func _process(delta: float) -> void:
    _t += delta
    if _t > 1000.0:
        _t = 0.0
    queue_redraw()

func _ready() -> void:
    set_process(true)
    z_index = 10
    z_as_relative = false

func _draw() -> void:
    var rpx := float(radius) * 20.0
    var a := 0.4 + 0.2 * sin(_t * 3.0)
    draw_circle(Vector2.ZERO, 6.0, Color(0.95, 0.6, 0.2, 0.9))
    draw_arc(Vector2.ZERO, rpx, 0, TAU, 30, Color(0.95, 0.6, 0.2, a), 2.0)

func get_hover_stats() -> String:
    return "Resin Burner — radius %d, strength %.1f" % [radius, strength]

