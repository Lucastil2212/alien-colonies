extends CanvasLayer

const HELP_BB := """[b]Goal[/b]
Reach the [b]Colony Score[/b] shown at the top of the sidebar (honey + brood points + big bonus per claimed anchor). Lose if the [b]Queen[/b] dies.

[b]Resources (quick)[/b]
• [b]Honey[/b] — currency; workers bring it back from flowers. Spend on comb, storage, resin, and waggle upkeep.
• [b]Brood[/b] — colony growth; contributes to score.
• [b]Cap[/b] — max honey you can hold; enclosed comb rings and storage raise it.
• [b]Waggle upkeep[/b] — honey per minute spent maintaining air corridors; delete corridors or earn more honey if this hurts.

[b]Controls[/b]
• Camera: WASD / arrows · Zoom: Q / E
• [b]H[/b] — cycle heatmaps (biome, waggle, moisture, spore)
• [b]R[/b] start waggle, then [b]right-click[/b] end to draw a speed corridor for workers
• [b]B + left-click[/b] — quick-place comb (same rules as palette)
• [b]Build[/b] — use buttons on the [b]right[/b] edge of the screen

[b]Loop[/b]
1) Workers auto-forage at flowers (red anchor markers).
2) Lay waggles to shorten trips (watch upkeep).
3) Build comb; close rings to improve storage cap.
4) Brown/red spore heat (heatmap [b]H[/b]) hurts — use resin or avoid.
5) Build [b]next to[/b] an unclaimed anchor to “claim” it (gold ring).

[b]Placement[/b]
• First comb must touch an anchor hex.
• Later comb must touch existing comb.

[b]Build palette[/b]
• [b]Storage[/b] — raises honey cap (stronger inside a closed enclosure).
• [b]Resin[/b] — slowly clears spores nearby.
"""

@onready var main_dock: PanelContainer = $MainDock
@onready var main_scroll: ScrollContainer = $MainDock/Scroll
@onready var honey_label: Label = $MainDock/Scroll/VBox/HoneyRow/Honey
@onready var honey_bar: ProgressBar = $MainDock/Scroll/VBox/HoneyBar
@onready var brood_label: Label = $MainDock/Scroll/VBox/BroodRow/Brood
@onready var gloss_honey_btn: Button = $MainDock/Scroll/VBox/HoneyRow/GlossHoney
@onready var gloss_brood_btn: Button = $MainDock/Scroll/VBox/BroodRow/GlossBrood
@onready var gloss_score_btn: Button = $MainDock/Scroll/VBox/ScoreRow/GlossScore
@onready var time_label: Label = $MainDock/Scroll/VBox/Time
@onready var heatmap_label: Label = $MainDock/Scroll/VBox/Heatmap
@onready var threat_label: Label = $MainDock/Scroll/VBox/Threat
@onready var score_label: Label = $MainDock/Scroll/VBox/ScoreRow/Score
@onready var score_bar: ProgressBar = $MainDock/Scroll/VBox/ScoreBar
var cap_label: Label
var upkeep_label: Label
@onready var seed_edit: LineEdit = $MainDock/Scroll/VBox/SeedHBox/SeedEdit
@onready var new_seed_btn: Button = $MainDock/Scroll/VBox/SeedHBox/NewSeed
@onready var restart_seed_btn: Button = $MainDock/Scroll/VBox/SeedHBox/RestartSeed
@onready var help_btn: Button = $MainDock/Scroll/VBox/BottomBtnRow/Help
@onready var settings_btn: Button = $MainDock/Scroll/VBox/BottomBtnRow/SettingsBtn
@onready var help_panel: PanelContainer = $HelpPanel
@onready var help_body: RichTextLabel = $HelpPanel/VBox/HelpScroll/Body
@onready var help_close_btn: Button = $HelpPanel/VBox/Buttons/Close

@onready var obj_waggle: Label = $MainDock/Scroll/VBox/ObjWaggle
@onready var obj_anchor: Label = $MainDock/Scroll/VBox/ObjAnchor
@onready var obj_score: Label = $MainDock/Scroll/VBox/ObjScore
@onready var obj_heatmap: Label = $MainDock/Scroll/VBox/ObjHeatmap

@onready var build_mode_line: RichTextLabel = $MainDock/Scroll/VBox/BuildModeLine
@onready var build_costs_line: Label = $MainDock/Scroll/VBox/BuildCostsLine
@onready var hover_line: RichTextLabel = $MainDock/Scroll/VBox/HoverLine
@onready var tip_line: RichTextLabel = $MainDock/Scroll/VBox/TipLine

@onready var toast: Label = $Toast
@onready var toast_timer: Timer = $ToastTimer

@onready var run_start_panel: PanelContainer = $RunStartPanel
@onready var run_start_intro: RichTextLabel = $RunStartPanel/RSVBox/RSIntro
@onready var run_start_goal: RichTextLabel = $RunStartPanel/RSVBox/RSGoal
@onready var run_diff_option: OptionButton = $RunStartPanel/RSVBox/RSDifficulty
@onready var run_start_btn: Button = $RunStartPanel/RSVBox/RSStart

@onready var end_panel: PanelContainer = $EndGamePanel
@onready var end_title: Label = $EndGamePanel/EndVBox/EndTitle
@onready var end_body: RichTextLabel = $EndGamePanel/EndVBox/EndBody
@onready var end_copy_btn: Button = $EndGamePanel/EndVBox/EndButtons/CopySeedBtn
@onready var end_restart_btn: Button = $EndGamePanel/EndVBox/EndButtons/RestartBtn
@onready var end_close_btn: Button = $EndGamePanel/EndVBox/EndButtons/CloseEndBtn

@onready var milestone_player: AudioStreamPlayer = $MilestonePlayer
@onready var ui_tick_player: AudioStreamPlayer = $UiTickPlayer

@onready var coach_panel: PanelContainer = $CoachPanel
@onready var coach_body: RichTextLabel = $CoachPanel/CoachVBox/CoachBody
@onready var coach_skip_btn: Button = $CoachPanel/CoachVBox/CoachBtns/CoachSkip
@onready var coach_next_btn: Button = $CoachPanel/CoachVBox/CoachBtns/CoachNext

@onready var glossary_dialog: AcceptDialog = $GlossaryDialog
@onready var remap_panel: PanelContainer = $RemapPanel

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

var _tip_elapsed: float = 0.0
var _tip_index: int = 0

var _coach_step: int = 0
var _coach_finished: bool = false
var _audio_ui_enabled: bool = true


func _ready() -> void:
	set_process(true)
	cap_label = get_node_or_null("MainDock/Scroll/VBox/Cap") as Label
	upkeep_label = get_node_or_null("MainDock/Scroll/VBox/Upkeep") as Label
	_reload_help_from_strings()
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

	_apply_term_tooltips()
	gloss_honey_btn.pressed.connect(_show_glossary.bind("glossary_honey"))
	gloss_brood_btn.pressed.connect(_show_glossary.bind("glossary_brood"))
	gloss_score_btn.pressed.connect(_show_glossary.bind("glossary_score"))
	settings_btn.pressed.connect(_open_settings)
	if remap_panel:
		remap_panel.panel_closed.connect(_on_remap_closed)
	coach_skip_btn.pressed.connect(_coach_skip)
	coach_next_btn.pressed.connect(_coach_next)
	coach_panel.visible = false
	glossary_dialog.confirmed.connect(_play_ui_tick)
	get_viewport().size_changed.connect(_update_responsive_layout)
	call_deferred("_update_responsive_layout")
	_ensure_sfx_streams()


func _ensure_sfx_streams() -> void:
	var path := "res://assets/sfx/ui_tick.wav"
	if not ResourceLoader.exists(path):
		return
	var sfx: Resource = load(path)
	if sfx and milestone_player:
		milestone_player.stream = sfx as AudioStream
	if sfx and ui_tick_player:
		ui_tick_player.stream = sfx as AudioStream


func _reload_help_from_strings() -> void:
	if help_body == null:
		return
	var hb: String = TutorialStrings.help_bb_default()
	help_body.text = hb if hb.length() > 0 else HELP_BB


func _update_responsive_layout() -> void:
	var vp: Rect2 = get_viewport().get_visible_rect()
	var margin: float = 12.0
	var sidebar_w: float = clamp(vp.size.x * 0.34, 280.0, 440.0)
	if main_dock:
		main_dock.offset_left = margin
		main_dock.offset_top = margin
		main_dock.offset_right = margin + sidebar_w
		main_dock.offset_bottom = vp.size.y - margin
	if main_scroll:
		main_scroll.custom_minimum_size.y = maxf(200.0, vp.size.y - margin * 2.0)
	var hp := help_panel as Control
	if hp:
		hp.set_deferred("offset_left", vp.size.x * 0.06)
		hp.set_deferred("offset_top", vp.size.y * 0.05)
		hp.set_deferred("offset_right", vp.size.x * 0.94)
		hp.set_deferred("offset_bottom", vp.size.y * 0.92)


func _show_glossary(key: String) -> void:
	var txt: String = TutorialStrings.get_string(key, "")
	if txt.is_empty():
		return
	glossary_dialog.dialog_text = txt
	glossary_dialog.popup_centered()
	_play_ui_tick()


func _apply_term_tooltips() -> void:
	honey_label.tooltip_text = "Honey is your main currency. Workers collect it at flowers and spend it on building and waggle upkeep."
	brood_label.tooltip_text = "Brood represents colony population/health. It adds directly to your Colony score."
	time_label.tooltip_text = "Time since this run started (after you press Start)."
	heatmap_label.tooltip_text = "Press H to cycle overlays: biome, waggle flow, moisture, spores."
	threat_label.tooltip_text = "Peak spore strength near your hive (within a few hexes). Lower is safer — use resin or avoid standing in spores."
	score_label.tooltip_text = "Colony score = honey×weight + brood×weight + claimed anchors×large bonus. Reach the target to win."
	if cap_label:
		cap_label.tooltip_text = "Maximum honey you can store. Build storages and enclosed comb to raise the cap."
	if upkeep_label:
		upkeep_label.tooltip_text = "Honey consumed per minute to keep waggle corridors active. Remove corridors (undo/rebuild) if you're starved."
	help_btn.tooltip_text = "Opens the full guide. Hover labels and build buttons also explain terms."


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
	_tip_elapsed = 0.0
	_tip_index = 0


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
	_tip_elapsed = 0.0
	_coach_finish()


func _connect_world_signals(world: Node) -> void:
	if not world.colony_anchor_claimed.is_connected(_on_colony_anchor_claimed):
		world.colony_anchor_claimed.connect(_on_colony_anchor_claimed)
	if not world.waggle_corridor_placed.is_connected(_on_waggle_placed):
		world.waggle_corridor_placed.connect(_on_waggle_placed)
	if not world.heatmap_used.is_connected(_on_heatmap_used):
		world.heatmap_used.connect(_on_heatmap_used)
	if not world.structure_placed.is_connected(_on_structure_placed):
		world.structure_placed.connect(_on_structure_placed)


func _refresh_build_costs() -> void:
	if not _world or not _world.has_node("BuildSystem"):
		return
	var bs: Node = _world.get_node("BuildSystem")
	var c := float(bs.get("comb_cost_honey"))
	var s := float(bs.get("storage_cost_honey"))
	var r := float(bs.get("resin_cost_honey"))
	build_costs_line.text = "Comb %.0f · Storage %.0f · Resin %.0f honey" % [c, s, r]


func _open_settings() -> void:
	if remap_panel:
		if remap_panel.has_method("refresh_buttons"):
			remap_panel.call("refresh_buttons")
		remap_panel.show()
		_play_ui_tick()


func _on_remap_closed() -> void:
	_play_ui_tick()


func _play_ui_tick() -> void:
	if not _audio_ui_enabled or ui_tick_player == null:
		return
	ui_tick_player.play()


func _play_milestone_ping() -> void:
	if milestone_player and milestone_player.stream:
		milestone_player.play()
	elif ui_tick_player:
		_play_ui_tick()


func _coach_start() -> void:
	_coach_finished = false
	_coach_step = 0
	coach_panel.visible = true
	coach_skip_btn.text = TutorialStrings.get_string("coach_skip", "Skip tour")
	coach_next_btn.text = TutorialStrings.get_string("coach_next", "Next")
	_coach_refresh_body()
	_play_ui_tick()


func _coach_refresh_body() -> void:
	var key := "coach_%d" % _coach_step
	var txt := TutorialStrings.get_string(key, "")
	if txt.is_empty():
		_coach_finish()
		return
	coach_body.text = txt


func _coach_next() -> void:
	_coach_step += 1
	if _coach_step > 3:
		_coach_finish()
	else:
		_coach_refresh_body()
	_play_ui_tick()


func _coach_skip() -> void:
	_coach_finish()
	_play_ui_tick()


func _coach_finish() -> void:
	coach_panel.visible = false
	_coach_finished = true


func _on_structure_placed(kind: String) -> void:
	if _coach_finished or not coach_panel.visible:
		return
	if _coach_step == 1 and str(kind) == "comb":
		_coach_step = 2
		_coach_refresh_body()


func _coach_try_autoadvance() -> void:
	if _coach_finished or not coach_panel.visible or not _world:
		return
	var rs: Node = _world.get_node_or_null("ResourceSystem")
	if rs == null:
		return
	var honey: float = float(rs.get("honey"))
	if _coach_step == 0 and honey >= 4.0:
		_coach_step = 1
		_coach_refresh_body()


func _on_run_start_pressed() -> void:
	if not _world:
		return
	_world.call("apply_difficulty_index", run_diff_option.selected)
	_world.call("refresh_mycelium_mutators")
	run_start_panel.visible = false
	_world.process_mode = Node.PROCESS_MODE_INHERIT
	_update_run_start_goal()
	set_score(0, int(_world.call("get_effective_score_target")))
	show_toast("Use build buttons on the right. Hover stats here for glossary tooltips.")
	call_deferred("_coach_start")
	settings_btn.text = TutorialStrings.get_string("settings_open", "Keys…")


func _update_run_start_goal() -> void:
	if not _world:
		return
	var t: int = int(_world.call("get_effective_score_target"))
	run_start_goal.text = "Reach Colony Score [b]%d[/b]. Fungus spreads from moist areas — check the spore heatmap with [b]H[/b]. [b]Protect the Queen.[/b]" % t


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
	obj_waggle.text = ("%s Lay a waggle (R → aim → right-click)" % ("✓" if _obj_waggle_done else "○"))
	obj_anchor.text = ("%s Claim an anchor (build next to red flower)" % ("✓" if _obj_anchor_done else "○"))
	obj_score.text = ("%s Reach 50 Colony score" % ("✓" if _obj_score_done else "○"))
	obj_heatmap.text = ("%s Open heatmap (H) once" % ("✓" if _obj_heatmap_done else "○"))


func _on_colony_anchor_claimed(_n: int, _delta: int) -> void:
	if _obj_anchor_done:
		return
	_obj_anchor_done = true
	_refresh_objective_labels()
	show_toast("Anchor claimed — big score bonus per anchor!")
	_play_milestone_ping()


func _on_waggle_placed() -> void:
	if coach_panel.visible and not _coach_finished and _coach_step == 2:
		_coach_step = 3
		_coach_refresh_body()
	if _obj_waggle_done:
		return
	_obj_waggle_done = true
	_refresh_objective_labels()
	show_toast("Waggle placed — workers move faster along it. Watch honey upkeep!")
	_play_milestone_ping()


func _on_heatmap_used() -> void:
	if coach_panel.visible and not _coach_finished and _coach_step >= 3:
		_coach_finish()
	if _obj_heatmap_done:
		return
	_obj_heatmap_done = true
	_refresh_objective_labels()
	show_toast("Try the spore overlay to see fungus pressure.")


func _process(delta: float) -> void:
	if not _world:
		return
	time_label.text = "Time: %.1fs" % float(_world.get("world_elapsed"))
	if _world.has_method("get_spore_threat_near_home"):
		var th: float = float(_world.call("get_spore_threat_near_home"))
		threat_label.text = "Spore near hive: %.2f" % th
	var bm: String = String(_world.get("build_mode"))
	var pretty: String = _build_mode_pretty(bm)
	build_mode_line.text = "[b]Build mode:[/b] %s" % pretty
	_rotate_context_tip(delta)
	_coach_try_autoadvance()


func _build_mode_pretty(m: String) -> String:
	match m:
		"comb": return "Comb tile — click a valid hex (or B+click)"
		"storage": return "Storage — raises honey cap"
		"resin": return "Resin — shrinks spores nearby"
		_: return "(none) — pick Comb/Storage/Resin on the right"


func _rotate_context_tip(delta: float) -> void:
	if tip_line == null or run_start_panel.visible:
		return
	_tip_elapsed += delta
	if _tip_elapsed < 14.0:
		return
	_tip_elapsed = 0.0
	var tips: PackedStringArray = _build_tip_pool()
	if tips.is_empty():
		return
	_tip_index = (_tip_index + 1) % tips.size()
	tip_line.text = tips[_tip_index]


func _build_tip_pool() -> PackedStringArray:
	var arr: PackedStringArray = []
	arr.append("[b]Honey bar[/b] fills toward your [b]Cap[/b]. Need more room? Build storage or close a comb ring.")
	arr.append("[b]Colony score[/b] mixes honey, brood, and [b]claimed anchors[/b] — anchors matter most.")
	arr.append("Press [b]H[/b] until you see [b]spores[/b]; dark tiles hurt bees — place [b]resin[/b] or route around.")
	arr.append("[b]Waggle:[/b] [b]R[/b], move mouse, [b]right-click[/b]. Upkeep shows under Cap — don’t over-draw.")
	arr.append("[b]First comb[/b] must touch a [b]red anchor[/b] flower; later comb must touch old comb.")
	arr.append("Stuck? Read [b]How to play[/b] below — same text as this reference, anytime.")
	if not _obj_waggle_done:
		arr.append("Try your first [b]waggle[/b] now — it’s in the objectives list.")
	if _world and float(_world.call("get_spore_threat_near_home")) > 8.0:
		arr.append("[b]Spore[/b] is high near home — add [b]resin[/b] or expand away from brown tiles.")
	if _world:
		var rs: Node = _world.get_node_or_null("ResourceSystem")
		if rs and float(rs.get("honey")) < 15.0:
			arr.append("Honey is low — let workers return from flowers before big builds.")
	return arr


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
	show_toast("Milestone: %.0f%% of score target" % milestone)
	_play_milestone_ping()


func show_toast(msg: String) -> void:
	toast.text = msg
	toast.visible = true
	toast_timer.start()


func on_hover_info_changed(bbcode: String) -> void:
	if bbcode.length() > 0:
		hover_line.text = "[i]%s[/i]" % bbcode
	else:
		hover_line.text = "[i]Hover the map for tile and unit info…[/i]"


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
