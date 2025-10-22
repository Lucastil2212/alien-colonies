extends Node

func _ready() -> void:
    # Connect resource updates to HUD
    var hud := get_node("HUD")
    var world := get_node("World")
    if world and hud:
        var rs := world.get_node("ResourceSystem")
        if rs:
            rs.connect("resources_updated", Callable(hud, "set_resources"))
    var palette := get_node("BuildPalette")
    if world and palette:
        palette.call("set_world", world)
