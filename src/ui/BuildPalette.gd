extends CanvasLayer

@onready var comb_button: Button = $Margin/Panel/VBox/Comb
@onready var cancel_button: Button = $Margin/Panel/VBox/Cancel
@onready var undo_button: Button = $Margin/Panel/VBox/Undo
var storage_button: Button = null
var resin_button: Button = null

var world: Node = null

func _ready() -> void:
	get_viewport().size_changed.connect(_apply_right_anchor)
	call_deferred("_apply_right_anchor")
	comb_button.pressed.connect(_on_comb)
	cancel_button.pressed.connect(_on_cancel)
	undo_button.pressed.connect(_on_undo)
	# Optional buttons: only wire if present in scene
	var vb := "Margin/Panel/VBox/"
	if has_node(vb + "Storage"):
		storage_button = get_node(vb + "Storage")
		storage_button.pressed.connect(_on_storage)
	if has_node(vb + "Resin"):
		resin_button = get_node(vb + "Resin")
		resin_button.pressed.connect(_on_resin)


func _apply_right_anchor() -> void:
	var m := get_node_or_null("Margin") as Control
	if m == null:
		return
	var vw: float = get_viewport().get_visible_rect().size.x
	var panel_w: float = clampf(vw * 0.14, 176.0, 240.0)
	m.offset_left = -panel_w - 12.0
	m.offset_right = -12.0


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

func _on_storage() -> void:
	if world:
		world.call("set_build_mode", "storage")

func _on_resin() -> void:
	if world:
		world.call("set_build_mode", "resin")
