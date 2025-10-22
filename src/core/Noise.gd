class_name NoiseHelper

var height_noise := FastNoiseLite.new()
var moisture_noise := FastNoiseLite.new()

func _init(seed: int) -> void:
	height_noise.seed = seed
	height_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	height_noise.frequency = 0.015

	moisture_noise.seed = seed + 1337
	moisture_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX
	moisture_noise.frequency = 0.02

func get_height(x: float, y: float) -> float:
	return 0.5 * (height_noise.get_noise_2d(x, y) + 1.0)

func get_moisture(x: float, y: float) -> float:
	return 0.5 * (moisture_noise.get_noise_2d(x, y) + 1.0)
