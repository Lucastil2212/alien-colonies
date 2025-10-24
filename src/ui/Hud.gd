extends CanvasLayer

@onready var honey_label: Label = $Margin/VBox/Honey
@onready var brood_label: Label = $Margin/VBox/Brood
@onready var time_label: Label = $Margin/VBox/Time
@onready var heatmap_label: Label = $Margin/VBox/Heatmap
@onready var score_label: Label = $Margin/VBox/Score
var cap_label: Label = null
var upkeep_label: Label = null
@onready var seed_edit: LineEdit = $Margin/VBox/SeedHBox/SeedEdit
@onready var new_seed_btn: Button = $Margin/VBox/SeedHBox/NewSeed
@onready var restart_seed_btn: Button = $Margin/VBox/SeedHBox/RestartSeed
@onready var help_btn: Button = $Margin/VBox/Help
@onready var help_panel: Panel = $HelpPanel
@onready var help_close_btn: Button = $HelpPanel/VBox/Buttons/Close

var elapsed: float = 0.0
var heatmap_mode: int = 0
var end_label: Label = null
var _pending_seed: int = -1

func _ready() -> void:
	set_process(true)
	end_label = Label.new()
	end_label.text = ""
	end_label.visible = false
	end_label.scale = Vector2(1.5, 1.5)
	add_child(end_label)
	end_label.position = Vector2(400, 200)
	new_seed_btn.pressed.connect(_on_new_seed)
	restart_seed_btn.pressed.connect(_on_restart_seed)
	help_btn.pressed.connect(_on_help)
	help_close_btn.pressed.connect(_on_help_close)
	if _pending_seed != -1 and seed_edit:
		seed_edit.text = str(_pending_seed)
		_pending_seed = -1
	# Optional nodes: Cap/Upkeep may not exist in scene
	if has_node("Margin/VBox/Cap"):
		cap_label = get_node("Margin/VBox/Cap")
	if has_node("Margin/VBox/Upkeep"):
		upkeep_label = get_node("Margin/VBox/Upkeep")

func _process(delta: float) -> void:
	elapsed += delta
	time_label.text = "Time: %.1fs" % elapsed

func set_resources(honey: float, brood: float) -> void:
	honey_label.text = "Honey: %.0f" % honey
	brood_label.text = "Brood: %.0f" % brood
	# Optionally update cap if available via world reference
	var world := get_node("../World")
	if world:
		var rs := world.get_node("ResourceSystem")
		if rs and cap_label:
			var cap := float(rs.get("honey_cap_base")) + float(rs.get("honey_cap_bonus"))
			cap_label.text = "Cap: %.0f" % cap
		var vf := world.get_node("VectorField") if world.has_node("VectorField") else null
		if vf and upkeep_label:
			var upm := float(vf.get("upkeep_honey_per_min"))
			upkeep_label.text = "Waggle upkeep: %.1f/min" % upm

func set_heatmap_mode(m: int) -> void:
	heatmap_mode = m
	match m:
		0:
			heatmap_label.text = "Heatmap: Biome"
		1:
			heatmap_label.text = "Heatmap: Waggle"
		2:
			heatmap_label.text = "Heatmap: Moisture"
		3:
			heatmap_label.text = "Heatmap: Spore"

func set_score(score: int, target: int) -> void:
	if score_label:
		score_label.text = "Score: %d / %d" % [score, target]

func show_end(msg: String) -> void:
	end_label.text = msg
	end_label.visible = true

func _on_help() -> void:
	help_panel.visible = true
	# Ensure help panel is above overlays: raise this CanvasLayer and panel z-index
	if help_panel:
		help_panel.z_index = 100
	layer = 50

func _on_help_close() -> void:
	help_panel.visible = false
	# Restore default layer
	layer = 0

signal new_seed_requested(seed: int)
signal restart_seed_requested()

func _on_new_seed() -> void:
	var s := int(seed_edit.text)
	emit_signal("new_seed_requested", s)

func _on_restart_seed() -> void:
	emit_signal("restart_seed_requested")

func set_seed_value(s: int) -> void:
	if seed_edit:
		seed_edit.text = str(s)
	else:
		_pending_seed = s
