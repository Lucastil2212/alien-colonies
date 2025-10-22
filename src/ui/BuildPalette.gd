extends CanvasLayer

@onready var comb_button: Button = $Margin/VBox/Comb
@onready var cancel_button: Button = $Margin/VBox/Cancel
@onready var undo_button: Button = $Margin/VBox/Undo

var world: Node = null

func _ready() -> void:
	comb_button.pressed.connect(_on_comb)
	cancel_button.pressed.connect(_on_cancel)
	undo_button.pressed.connect(_on_undo)

func set_world(w: Node) -> void:
	world = w

func _on_comb() -> void:
	if world:
		world.call("set_build_mode", "comb")

func _on_cancel() -> void:
	if world:
		world.call("set_build_mode", "none")

func _on_undo() -> void:
	if world:
		world.call("undo_last_build")
