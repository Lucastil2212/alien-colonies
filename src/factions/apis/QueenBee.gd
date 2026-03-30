extends Node2D

@export var max_hp: float = 300.0
@export var spore_dot_per_sec: float = 1.0
var hp: float = 0.0
var world_node: Node
var mycelium: Node
var HexUtil: Script = null

func _ready() -> void:
    HexUtil = load("res://src/core/Hex.gd")
    hp = max_hp
    set_process(true)
    # Make queen stand out
    z_index = 250
    z_as_relative = false

func _process(delta: float) -> void:
    if mycelium and world_node:
        var spore_field: Dictionary = mycelium.call("get_spore_field")
        var hm := world_node.get_node("HexMap")
        var af: Vector2 = HexUtil.pixel_to_axial_pointy(hm.to_local(global_position), hm.get("hex_size"))
        var h: Vector2i = HexUtil.axial_round(af.x, af.y)
        if spore_field.has(h):
            apply_damage(spore_dot_per_sec * delta)

func _draw() -> void:
    # Crown marker
    draw_circle(Vector2.ZERO, 10.0, Color(1.0, 0.85, 0.2, 0.95))
    draw_circle(Vector2.ZERO, 6.0, Color(0.9, 0.6, 0.1, 0.95))

func apply_damage(d: float) -> void:
    hp = max(0.0, hp - d)
    if hp <= 0.0:
        queue_free()

func get_hover_stats() -> String:
    return "Queen — HP %.0f" % [hp]
