extends RefCounted
## How logs and brush look. No rules and no collision here: place.gd adds those.

const Shape := preload("res://scripts/shape.gd")
const BARK := Color(0.25, 0.2, 0.15)
const CUTEND := Color(0.55, 0.42, 0.26)

## A log from a (thick end) to b. The node sits at its middle with y along it; Shape.lay moves it later.
static func log_between(a: Vector3, b: Vector3, r: float, seed_: int) -> Node3D:
	var n := Node3D.new()
	Shape.lay(n, a, b)
	n.scale = Vector3.ONE
	var l := a.distance_to(b)
	var c := BARK.lightened((seed_ * 37 % 10) * 0.012)
	Shape.put(n, Shape.tube(r, r * 0.84, l, 9), c)
	for s in [-1.0, 1.0]:
		var e: float = r if s < 0.0 else r * 0.84
		Shape.put(n, Shape.tube(e * 0.86, e * 0.86, 0.02, 9), CUTEND, Vector3(0, s * l * 0.5, 0))
		Shape.put(n, Shape.tube(e * 0.4, e * 0.4, 0.025, 7), CUTEND.darkened(0.25), Vector3(0, s * l * 0.5, 0))
	for k in 2 + seed_ % 3:
		var y := (float((seed_ * 53 + k * 31) % 100) / 100.0 - 0.5) * l * 0.8
		var ang := float((seed_ * 17 + k * 71) % 100) / 100.0 * TAU
		var o := Vector3(cos(ang), 0.35, sin(ang)).normalized()
		Shape.rod(n, Vector3(0, y, 0), Vector3(0, y, 0) + o * r * (1.6 + k * 0.5), r * 0.26, r * 0.14, c.darkened(0.1), 5)
	return n

## A clump of brush and leaves about `size` metres across.
static func brush(size: float, r: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	for i in 4:
		Shape.put(n, Shape.blob(0.3, i), Color(0.3, 0.29, 0.15).lerp(Color(0.42, 0.33, 0.17), r.randf()),
			Vector3(r.randf_range(-0.4, 0.4), r.randf_range(-0.12, 0.12), r.randf_range(-0.3, 0.3)) * size, Vector3(0, r.randf() * 360.0, 0), Vector3(0.7, 0.36, 0.6) * size)
	for i in 16:
		var d := Vector3(r.randf_range(-1, 1), r.randf_range(-0.2, 0.75), r.randf_range(-1, 1)).normalized() * r.randf_range(0.45, 0.85) * size
		Shape.rod(n, d * 0.2, d, 0.016, 0.005, BARK.darkened(0.15), 4)
		if i % 2:
			Shape.put(n, Shape.blob(0.2, 1), Color(0.44, 0.47, 0.2).lerp(Color(0.62, 0.43, 0.19), r.randf()), d, Vector3(r.randf() * 90.0, r.randf() * 360.0, 0), Vector3(0.16, 0.035, 0.1) * size)
	return n
