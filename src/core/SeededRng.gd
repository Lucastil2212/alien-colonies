class_name SeededRng

var rng: RandomNumberGenerator

func _init(seed: int) -> void:
	rng = RandomNumberGenerator.new()
	rng.seed = seed

func randf() -> float:
	return rng.randf()

func randi() -> int:
	return rng.randi()

func randf_range(min_value: float, max_value: float) -> float:
	return rng.randf_range(min_value, max_value)

func randi_range(min_value: int, max_value: int) -> int:
	return rng.randi_range(min_value, max_value)

func shuffle_array(arr: Array) -> void:
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
