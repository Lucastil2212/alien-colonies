extends Node2D

@export var cap_bonus_inside: int = 50
@export var cap_bonus_outside: int = 25

func _draw() -> void:
    # simple hex-alike glyph
    draw_circle(Vector2.ZERO, 7.0, Color(0.85, 0.95, 0.4, 0.9))
    draw_circle(Vector2.ZERO, 4.0, Color(0.7, 0.8, 0.3, 0.9))

func _ready() -> void:
    set_process(false)
    queue_redraw()
    z_index = 0
    z_as_relative = false

func get_hover_stats() -> String:
    return "Storage Cell — +Cap inside %d / outside %d" % [cap_bonus_inside, cap_bonus_outside]

