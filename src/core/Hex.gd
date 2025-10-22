class_name Hex

const SQRT3 := 1.7320508075688772

static func axial_to_pixel_pointy(q: float, r: float, size: float) -> Vector2:
	var x: float = size * (SQRT3 * (q + r * 0.5))
	var y: float = size * (1.5 * r)
	return Vector2(x, y)

static func pixel_to_axial_pointy(p: Vector2, size: float) -> Vector2:
	var q: float = (SQRT3/3.0 * p.x - 1.0/3.0 * p.y) / size
	var r: float = (2.0/3.0 * p.y) / size
	return Vector2(q, r)

static func axial_round(qf: float, rf: float) -> Vector2i:
	# Convert axial to cube, round, then back to axial
	var x: float = qf
	var z: float = rf
	var y: float = -x - z
	var rx: float = roundf(x)
	var ry: float = roundf(y)
	var rz: float = roundf(z)

	var x_diff: float = abs(rx - x)
	var y_diff: float = abs(ry - y)
	var z_diff: float = abs(rz - z)

	if x_diff > y_diff and x_diff > z_diff:
		rx = -ry - rz
	elif y_diff > z_diff:
		ry = -rx - rz
	else:
		rz = -rx - ry
	return Vector2i(int(rx), int(rz))

static func neighbors(q: int, r: int) -> Array[Vector2i]:
	return [
		Vector2i(q+1, r), Vector2i(q+1, r-1), Vector2i(q, r-1),
		Vector2i(q-1, r), Vector2i(q-1, r+1), Vector2i(q, r+1)
	]

static func hex_corners_pointy(center: Vector2, size: float) -> PackedVector2Array:
	var corners: PackedVector2Array = PackedVector2Array()
	for i in 6:
		var angle_deg: float = 60.0 * float(i) - 30.0
		var angle_rad: float = deg_to_rad(angle_deg)
		corners.append(center + Vector2(size * cos(angle_rad), size * sin(angle_rad)))
	return corners

static func hex_lerp(a: Vector2, b: Vector2, t: float) -> Vector2:
	return Vector2(
		lerpf(a.x, b.x, t),
		lerpf(a.y, b.y, t)
	)

static func hex_line(a_axial: Vector2i, b_axial: Vector2i) -> Array[Vector2i]:
	var a: Vector2 = Vector2(a_axial.x, a_axial.y)
	var b: Vector2 = Vector2(b_axial.x, b_axial.y)
	var N: int = max(1, _hex_distance(a_axial, b_axial))
	var results: Array[Vector2i] = []
	for i in N + 1:
		var t: float = float(i) / float(N)
		var p: Vector2 = hex_lerp(a, b, t)
		var pr: Vector2i = axial_round(p.x, p.y)
		if results.is_empty() or results[results.size()-1] != pr:
			results.append(pr)
	return results

static func hex_range(center: Vector2i, radius: int) -> Array[Vector2i]:
	var results: Array[Vector2i] = []
	for dq in range(-radius, radius + 1):
		for dr in range(max(-radius, -dq - radius), min(radius, -dq + radius) + 1):
			results.append(Vector2i(center.x + dq, center.y + dr))
	return results

static func _hex_distance(a: Vector2i, b: Vector2i) -> int:
	var ax: int = a.x
	var az: int = a.y
	var ay: int = -ax - az
	var bx: int = b.x
	var bz: int = b.y
	var by: int = -bx - bz
	return int((abs(ax - bx) + abs(ay - by) + abs(az - bz)) / 2)
