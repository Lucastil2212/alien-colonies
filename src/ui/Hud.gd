extends CanvasLayer

@onready var honey_label: Label = $MainDock/VBox/Honey
@onready var honey_bar: ProgressBar = $MainDock/VBox/HoneyBar
@onready var brood_label: Label = $MainDock/VBox/Brood
@onready var time_label: Label = $MainDock/VBox/Time
@onready var heatmap_label: Label = $MainDock/VBox/Heatmap
@onready var threat_label: Label = $MainDock/VBox/Threat
@onready var score_label: Label = $MainDock/VBox/ScoreRow/Score
@onready var score_bar: ProgressBar = $MainDock/VBox/ScoreBar
var cap_label: Label
var upkeep_label: Label
@onready var seed_edit: LineEdit = $MainDock/VBox/SeedHBox/SeedEdit
@onready var new_seed_btn: Button = $MainDock/VBox/SeedHBox/NewSeed
@onready var restart_seed_btn: Button = $MainDock/VBox/SeedHBox/RestartSeed
@onready var help_btn: Button = $MainDock/VBox/Help
@onready var help_panel: PanelContainer = $HelpPanel
@onready var help_close_btn: Button = $HelpPanel/VBox/Buttons/Close

@onready var obj_waggle: Label = $MainDock/VBox/ObjWaggle
@onready var obj_anchor: Label = $MainDock/VBox/ObjAnchor
@onready var obj_score: Label = $MainDock/VBox/ObjScore
@onready var obj_heatmap: Label = $MainDock/VBox/ObjHeatmap

@onready var build_mode_line: Label = $InspectDock/InspectVBox/BuildModeLine
@onready var build_costs_line: Label = $InspectDock/InspectVBox/BuildCostsLine
@onready var hover_line: RichTextLabel = $InspectDock/InspectVBox/HoverLine

@onready var toast: Label = $Toast
@onready var toast_timer: Timer = $ToastTimer

@onready var run_start_panel: PanelContainer = $RunStartPanel
@onready var run_start_goal: Label = $RunStartPanel/RSVBox/RSGoal
@onready var run_diff_option: OptionButton = $RunStartPanel/RSVBox/RSDifficulty
@onready var run_start_btn: Button = $RunStartPanel/RSVBox/RSStart

@onready var end_panel: PanelContainer = $EndGamePanel
@onready var end_title: Label = $EndGamePanel/EndVBox/EndTitle
@onready var end_body: RichTextLabel = $EndGamePanel/EndVBox/EndBody
@onready var end_copy_btn: Button = $EndGamePanel/EndVBox/EndButtons/CopySeedBtn
@onready var end_restart_btn: Button = $EndGamePanel/EndVBox/EndButtons/RestartBtn
@onready var end_close_btn: Button = $EndGamePanel/EndVBox/EndButtons/CloseEndBtn

@onready var milestone_player: AudioStreamPlayer = $MilestonePlayer

var _world: Node = null
var _pending_seed: int = -1
var heatmap_mode: int = 0

var _last_score_for_milestone: int = -1
var _upkeep_warned: bool = false
var _run_summary: Dictionary = {}

var _obj_waggle_done: bool = false
var _obj_anchor_done: bool = false
var _obj_score_done: bool = false
var _obj_heatmap_done: bool = false


func _ready() -> void:
	set_process(true)
	cap_label = get_node_or_null("MainDock/VBox/Cap") as Label
	upkeep_label = get_node_or_null("MainDock/VBox/Upkeep") as Label
	if _pending_seed != -1 and seed_edit:
		seed_edit.text = str(_pending_seed)
		_pending_seed = -1

	new_seed_btn.pressed.connect(_on_new_seed)
	restart_seed_btn.pressed.connect(_on_restart_seed)
	help_btn.pressed.connect(_on_help)
	help_close_btn.pressed.connect(_on_help_close)
	toast_timer.timeout.connect(func(): toast.visible = false)

	run_diff_option.clear()
	run_diff_option.add_item("Story (easier)")
	run_diff_option.add_item("Normal")
	run_diff_option.add_item("Hard")
	run_diff_option.select(1)

	run_start_btn.pressed.connect(_on_run_start_pressed)
	end_copy_btn.pressed.connect(_on_end_copy_seed)
	end_restart_btn.pressed.connect(_on_end_restart)
	end_close_btn.pressed.connect(_on_end_close)

	end_panel.visible = false
	toast.visible = false


func on_world_ready(world: Node) -> void:
	_world = world
	_connect_world_signals(world)
	_refresh_build_costs()
	world.process_mode = Node.PROCESS_MODE_DISABLED
	run_start_panel.visible = true
	_update_run_start_goal()
	end_panel.visible = false
	_reset_objectives()
	_reset_milestones()


func on_world_restarted(world: Node) -> void:
	_world = world
	_connect_world_signals(world)
	_refresh_build_costs()
	run_start_panel.visible = false
	world.process_mode = Node.PROCESS_MODE_INHERIT
	end_panel.visible = false
	_reset_objectives()
	_reset_milestones()
	if seed_edit and world:
		seed_edit.text = str(world.get("world_seed"))


func _connect_world_signals(world: Node) -> void:
	if not world.colony_anchor_claimed.is_connected(_on_colony_anchor_claimed):
		world.colony_anchor_claimed.connect(_on_colony_anchor_claimed)
	if not world.waggle_corridor_placed.is_connected(_on_waggle_placed):
		world.waggle_corridor_placed.connect(_on_waggle_placed)
	if not world.heatmap_used.is_connected(_on_heatmap_used):
		world.heatmap_used.connect(_on_heatmap_used)


func _refresh_build_costs() -> void:
	if not _world or not _world.has_node("BuildSystem"):
		return
	var bs: Node = _world.get_node("BuildSystem")
	var c := float(bs.get("comb_cost_honey"))
	var s := float(bs.get("storage_cost_honey"))
	var r := float(bs.get("resin_cost_honey"))
	build_costs_line.text = "Comb %.0f · Storage %.0f · Resin %.0f honey" % [c, s, r]


func _on_run_start_pressed() -> void:
	if not _world:
		return
	_world.call("apply_difficulty_index", run_diff_option.selected)
	_world.call("refresh_mycelium_mutators")
	run_start_panel.visible = false
	_world.process_mode = Node.PROCESS_MODE_INHERIT
	_update_run_start_goal()
	set_score(0, int(_world.call("get_effective_score_target")))


func _update_run_start_goal() -> void:
	if not _world:
		return
	var t: int = int(_world.call("get_effective_score_target"))
	run_start_goal.text = "Reach Colony Score [b]%d[/b] before the hive is overrun. Keep the Queen alive." % t


func _reset_milestones() -> void:
	_last_score_for_milestone = -1
	_upkeep_warned = false


func _reset_objectives() -> void:
	_obj_waggle_done = false
	_obj_anchor_done = false
	_obj_score_done = false
	_obj_heatmap_done = false
	_refresh_objective_labels()


func _refresh_objective_labels() -> void:
	obj_waggle.text = ("%s Lay a waggle corridor (R → right-click)" % ("✓" if _obj_waggle_done else "○"))
	obj_anchor.text = ("%s Claim an anchor (build adjacent)" % ("✓" if _obj_anchor_done else "○"))
	obj_score.text = ("%s Reach 50 Colony Score" % ("✓" if _obj_score_done else "○"))
	obj_heatmap.text = ("%s View a heatmap (H)" % ("✓" if _obj_heatmap_done else "○"))


func _on_colony_anchor_claimed(_n: int, _delta: int) -> void:
	if _obj_anchor_done:
		return
	_obj_anchor_done = true
	_refresh_objective_labels()
	show_toast("Anchor claimed — territory secured!")
	_play_milestone_ping()


func _on_waggle_placed() -> void:
	if _obj_waggle_done:
		return
	_obj_waggle_done = true
	_refresh_objective_labels()
	show_toast("Waggle corridor placed — guides foragers.")
	_play_milestone_ping()


func _on_heatmap_used() -> void:
	if _obj_heatmap_done:
		return
	_obj_heatmap_done = true
	_refresh_objective_labels()


func _process(_delta: float) -> void:
	if not _world:
		return
	time_label.text = "Time: %.1fs" % float(_world.get("world_elapsed"))
	if _world.has_method("get_spore_threat_near_home"):
		var th: float = float(_world.call("get_spore_threat_near_home"))
		threat_label.text = "Spore near hive: %.2f" % th
	var bm: String = String(_world.get("build_mode"))
	build_mode_line.text = "Build mode: [b]%s[/b]" % _build_mode_pretty(bm)


func _build_mode_pretty(m: String) -> String:
	match m:
		"comb": return "Comb tile"
		"storage": return "Storage"
		"resin": return "Resin burner"
		_: return "(none) — use palette"


func set_resources(honey: float, brood: float) -> void:
	honey_label.text = "Honey: %.0f" % honey
	brood_label.text = "Brood: %.0f" % brood
	if not _world:
		return
	var rs: Node = _world.get_node("ResourceSystem")
	var cap := 100.0
	if rs:
		cap = float(rs.get("honey_cap_base")) + float(rs.get("honey_cap_bonus"))
		if cap_label:
			cap_label.text = "Cap: %.0f" % cap
	var vf: Node = _world.get_node("VectorField") if _world.has_node("VectorField") else null
	if vf and upkeep_label:
		var upm := float(vf.get("upkeep_honey_per_min"))
		upkeep_label.text = "Waggle upkeep: %.1f/min" % upm
		if not _upkeep_warned and cap > 1.0 and honey < cap * 0.15 and upm > 0.5:
			_upkeep_warned = true
			show_toast("Low honey vs waggle upkeep — trim corridors or gather.")
	honey_bar.max_value = max(cap, 1.0)
	honey_bar.value = clamp(honey, 0.0, honey_bar.max_value)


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
	if score_bar:
		score_bar.max_value = max(float(target), 1.0)
		score_bar.value = clamp(float(score), 0.0, score_bar.max_value)
	_milestone_check(score, target)
	if not _obj_score_done and score >= 50:
		_obj_score_done = true
		_refresh_objective_labels()
		show_toast("Colony score 50+ — momentum!")


func _milestone_check(score: int, target: int) -> void:
	if target <= 0:
		return
	var pct: float = float(score) / float(target)
	var milestone: int = -1
	if pct >= 0.25 and _last_score_for_milestone < 25:
		milestone = 25
	if pct >= 0.5 and _last_score_for_milestone < 50:
		milestone = 50
	if pct >= 0.75 and _last_score_for_milestone < 75:
		milestone = 75
	if milestone < 0:
		return
	_last_score_for_milestone = milestone
	show_toast("Milestone: %.0f%% of score target" % (milestone))
	_play_milestone_ping()


func show_toast(msg: String) -> void:
	toast.text = msg
	toast.visible = true
	toast_timer.start()


func _play_milestone_ping() -> void:
	if milestone_player.stream:
		milestone_player.play()


func on_hover_info_changed(bbcode: String) -> void:
	hover_line.text = bbcode if bbcode.length() > 0 else "[i]Hover the map…[/i]"


func show_end_screen(summary: Dictionary) -> void:
	_run_summary = summary
	end_panel.visible = true
	if help_panel:
		help_panel.visible = false
	layer = 50
	var victory: bool = bool(summary.get("victory", false))
	var win_mode: String = String(summary.get("win_mode", ""))
	if victory:
		end_title.text = "Victory"
		if win_mode == "score":
			end_title.text = "Victory — Colony score"
		elif win_mode == "survive":
			end_title.text = "Victory — Survived"
	else:
		end_title.text = "Defeat"
	var lines: PackedStringArray = []
	lines.append("[b]%s[/b]" % _end_headline(victory, win_mode))
	lines.append("")
	lines.append("Seed: [code]%s[/code]   Time: [code]%.1fs[/code]" % [str(summary.get("seed", "")), float(summary.get("time_s", 0.0))])
	lines.append("Colony score: [code]%d[/code] / [code]%d[/code]" % [int(summary.get("score", 0)), int(summary.get("score_target", 0))])
	var parts: Dictionary = summary.get("score_parts", {}) as Dictionary
	if not parts.is_empty():
		lines.append("— Honey pts: %d · Brood pts: %d · Anchor pts: %d" % [
			int(parts.get("honey_pts", 0)),
			int(parts.get("brood_pts", 0)),
			int(parts.get("anchor_pts", 0)),
		])
	lines.append("Anchors claimed: %d / %d" % [int(summary.get("anchors_claimed", 0)), int(summary.get("anchors_total", 0))])
	lines.append("Honey: %.0f · Brood: %.0f" % [float(summary.get("honey", 0.0)), float(summary.get("brood", 0.0))])
	end_body.text = "\n".join(lines)


func _end_headline(victory: bool, win_mode: String) -> String:
	if not victory:
		return "The Queen was lost. Restart the seed and try a different layout."
	if win_mode == "score":
		return "You hit the colony score target — the hive thrives."
	if win_mode == "survive":
		return "You held long enough — survival secured."
	return "Mission complete."


func _on_end_copy_seed() -> void:
	var s: String = str(_run_summary.get("seed", seed_edit.text))
	DisplayServer.clipboard_set(s)
	show_toast("Seed copied: %s" % s)


func _on_end_restart() -> void:
	end_panel.visible = false
	layer = 10
	emit_signal("restart_seed_requested")


func _on_end_close() -> void:
	end_panel.visible = false
	layer = 10


func _on_help() -> void:
	help_panel.visible = true
	if help_panel:
		help_panel.z_index = 100
	layer = 50


func _on_help_close() -> void:
	help_panel.visible = false
	if not end_panel.visible:
		layer = 10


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
