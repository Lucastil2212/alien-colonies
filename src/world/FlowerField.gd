extends Node2D

@export var nectar_max: float = 50.0
@export var pollen_max: float = 20.0
@export var nectar: float = 50.0
@export var pollen: float = 20.0
@export var nectar_regen_per_min: float = 24.0
@export var pollen_regen_per_min: float = 6.0

var _accum: float = 0.0

func _process(delta: float) -> void:
	_accum += delta
	if _accum < 0.5:
		return
	_accum = 0.0
	var nectar_regen: float = (nectar_regen_per_min / 60.0) * 0.5
	var pollen_regen: float = (pollen_regen_per_min / 60.0) * 0.5
	nectar = clamp(nectar + nectar_regen, 0.0, nectar_max)
	pollen = clamp(pollen + pollen_regen, 0.0, pollen_max)
	queue_redraw()

func harvest(nectar_req: float, pollen_req: float) -> Dictionary:
	var taken_n: float = min(nectar_req, nectar)
	var taken_p: float = min(pollen_req, pollen)
	nectar -= taken_n
	pollen -= taken_p
	return {"nectar": taken_n, "pollen": taken_p}

func _draw() -> void:
	draw_circle(Vector2.ZERO, 8.0, Color(1.0, 0.8, 0.2))
	draw_circle(Vector2(0, 0), 5.5, Color(1.0, 0.55, 0.1, 0.8))

func get_hover_stats() -> String:
	return "Flower — N %.0f/%.0f, P %.0f/%.0f" % [nectar, nectar_max, pollen, pollen_max]

func _ready() -> void:
	set_process(true)
	queue_redraw()
