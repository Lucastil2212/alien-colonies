extends Node2D

@export var worker_scene: PackedScene
@export var guard_scene: PackedScene
@export var drone_scene: PackedScene
@export var queen_scene: PackedScene

var home_pos: Vector2 = Vector2.ZERO
var world_node: Node
var resource_system: Node

func setup(world_node_in: Node, home_pos_in: Vector2, resource_system_in: Node) -> void:
	world_node = world_node_in
	home_pos = home_pos_in
	resource_system = resource_system_in

func spawn_initial() -> void:
	if queen_scene:
		var q = queen_scene.instantiate()
		q.position = home_pos
		add_child(q)
	for i in 4:
		if worker_scene:
			var w = worker_scene.instantiate()
			w.position = home_pos + Vector2(randf_range(-24, 24), randf_range(-24, 24))
			w.set("home_pos", home_pos)
			w.set("resource_system", resource_system)
			w.set("world_node", world_node)
			add_child(w)
	if guard_scene:
		var g = guard_scene.instantiate()
		g.position = home_pos + Vector2(32, 0)
		add_child(g)
	if drone_scene:
		var d = drone_scene.instantiate()
		d.position = home_pos + Vector2(-32, 0)
		add_child(d)

func randf_range(a: float, b: float) -> float:
	return randf() * (b - a) + a
