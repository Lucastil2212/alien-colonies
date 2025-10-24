extends Node

signal resources_updated(honey: float, brood: float)

@export var honey: float = 50.0
@export var brood: float = 0.0
@export var honey_cap_base: float = 200.0
var honey_cap_bonus: float = 0.0

func get_honey_cap() -> float:
	return honey_cap_base + honey_cap_bonus

func set_honey_cap_bonus(bonus: float) -> void:
	honey_cap_bonus = max(0.0, bonus)
	emit_signal("resources_updated", honey, brood)

func deposit_nectar(amount: float) -> void:
	if amount <= 0.0:
		return
	honey = min(get_honey_cap(), honey + amount)
	emit_signal("resources_updated", honey, brood)

func deposit_pollen(amount: float) -> void:
	if amount <= 0.0:
		return
	brood += amount
	emit_signal("resources_updated", honey, brood)

func spend_honey(cost: float) -> bool:
	if honey >= cost:
		honey -= cost
		emit_signal("resources_updated", honey, brood)
		return true
	return false

func reset() -> void:
	honey = 0.0
	brood = 0.0
	emit_signal("resources_updated", honey, brood)
