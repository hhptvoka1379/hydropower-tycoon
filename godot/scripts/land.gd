extends Node3D
## The ground, the stream and everything growing. `height` is the only source of ground height.

const Shape := preload("res://scripts/shape.gd")
const HALF := 120.0
const CELL := 1.5

var layout: Dictionary
var noise := FastNoiseLite.new()
var pool: MeshInstance3D
var low: MeshInstance3D
var pool_y := -0.2
var low_y := -1.12

func _init() -> void:
	layout = JSON.parse_string(FileAccess.get_file_as_string("res://layout.json"))
	pool_y = layout.stream.pool
	low_y = layout.stream.trickle
	noise.seed = 5
	noise.frequency = 0.045

func spot(name_: String) -> Vector2:
	return Vector2(layout[name_][0], layout[name_][1])

func cx(z: float) -> float:
	var s: Dictionary = layout.stream
	return s.amp * (sin(z * s.freq + s.phase) - sin(-2.0 * s.freq + s.phase))

func height(x: float, z: float) -> float:
	var d := absf(x - cx(z))
	var n := noise.get_noise_2d(x, z) * 0.5 + 0.5
	var y := lerpf(layout.stream.bed + n * 0.14, 0.0, smoothstep(layout.stream.bed_half, layout.stream.bank_half, d))
	y += pow(maxf(d - 13.0, 0.0) / 50.0, 2.0) * 1.7 + n * 0.5 * smoothstep(8.0, 16.0, d)
	return y

func on_path(x: float, z: float) -> bool:
	return absf(x - cx(z) - 11.5) < 1.0

func in_field(x: float, z: float) -> bool:
	return x < -16.0 and x > -53.0 and z > -27.0 and z < 27.0

func water_depth(x: float, z: float) -> float:
	return maxf(0.0, (pool_y if z < layout.jam[1] else low_y) - height(x, z))

func _ready() -> void:
	_ground()
	_water()
	_growth()

func _tint(x: float, z: float, y: float) -> Color:
	var n := noise.get_noise_2d(x * 2.3 + 90.0, z * 2.3) * 0.5 + 0.5
	var d := absf(x - cx(z))
	if d < layout.stream.bank_half and y < -0.12:
		return Color(0.17, 0.13, 0.09).lerp(Color(0.25, 0.2, 0.13), n)
	if on_path(x, z):
		return Color(0.43, 0.35, 0.24).lerp(Color(0.35, 0.28, 0.19), n)
	if in_field(x, z):
		return [Color(0.46, 0.38, 0.19), Color(0.26, 0.2, 0.14), Color(0.34, 0.36, 0.17)][int(floor((z + 27.0) / 9.0)) % 3].darkened(n * 0.2)
	var wet := 1.0 - smoothstep(8.0, 17.0, d)
	return Color(0.34, 0.42, 0.17).lerp(Color(0.46, 0.44, 0.21), n).lerp(Color(0.36, 0.27, 0.14), wet * 0.5)

func _up(x: float, z: float) -> Vector3:
	return Vector3(height(x - 0.5, z) - height(x + 0.5, z), 1.0, height(x, z - 0.5) - height(x, z + 0.5)).normalized()

func _ground() -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var count := int(HALF * 2.0 / CELL)
	for i in count:
		for j in count:
			var x := -HALF + i * CELL
			var z := -HALF + j * CELL
			var p := [Vector3(x, height(x, z), z), Vector3(x + CELL, height(x + CELL, z), z),
				Vector3(x + CELL, height(x + CELL, z + CELL), z + CELL), Vector3(x, height(x, z + CELL), z + CELL)]
			for t in ([[0, 1, 2], [0, 2, 3]] if (i + j) % 2 else [[0, 1, 3], [1, 2, 3]]):
				var a: Vector3 = p[t[0]]
				var b: Vector3 = p[t[1]]
				var e: Vector3 = p[t[2]]
				var f := (e - a).cross(b - a).normalized()
				var m := (a + b + e) / 3.0
				var col := _tint(m.x, m.z, m.y)
				for q: Vector3 in [a, b, e]:
					v.append(q)
					n.append(f.lerp(_up(q.x, q.z), 0.85).normalized())
					c.append(col.lerp(_tint(q.x, q.z, q.y), 0.7))
	var mi := MeshInstance3D.new()
	mi.mesh = Shape.surface(v, n, c)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mi.material_override = mat
	add_child(mi)

func _sheet(z0: float, z1: float, speed: float) -> MeshInstance3D:
	var plane := PlaneMesh.new()
	plane.size = Vector2(21.0, z1 - z0)
	plane.subdivide_width = 14
	plane.subdivide_depth = int(z1 - z0)
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/water.gdshader")
	m.set_shader_parameter("speed", speed)
	var i := MeshInstance3D.new()
	i.mesh = plane
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.position.z = (z0 + z1) * 0.5
	add_child(i)
	return i

func _water() -> void:
	var z: float = layout.jam[1]
	pool = _sheet(-HALF, z, 0.03)
	low = _sheet(z, HALF, 0.55)
	set_levels(pool_y, low_y)

## The water shows the sky it lies under.
func sky(top: Color, horizon: Color, light: float) -> void:
	for w: MeshInstance3D in [pool, low]:
		w.material_override.set_shader_parameter("top", top)
		w.material_override.set_shader_parameter("horizon", horizon)
		w.material_override.set_shader_parameter("light", light)

func set_levels(p: float, l: float) -> void:
	pool_y = p
	low_y = l
	pool.position.y = p
	low.position.y = l

## ---- plants. Each kind is one mesh, scattered. ----

func _blade(v: PackedVector3Array, c: PackedColorArray, foot: Vector3, lean: Vector3, tall: float, wide: float, parts: int, tint: Color) -> void:
	var side := Vector3(-lean.z, 0, lean.x).normalized() * wide
	var last := foot
	var last_w := side
	for k in parts:
		var t := (k + 1.0) / parts
		var p := foot + Vector3(0, tall * (t - 0.22 * t * t * lean.length() * 2.0), 0) + lean * tall * t * t
		var w := side * (1.0 - t * 0.96)
		for q in ([last - last_w, last + last_w, p + w, last - last_w, p + w, p - w] if k < parts - 1 else [last - last_w, last + last_w, p]):
			v.append(q)
			c.append(tint * Color(1, 1, 1, 1) * lerpf(0.66, 1.0, clampf(q.y / tall, 0.0, 1.0)))
		last = p
		last_w = w

func _clump(blades: int, parts: int, wide: float, heads: int, seed_: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var v := PackedVector3Array()
	var c := PackedColorArray()
	for i in blades:
		var a := r.randf() * TAU
		var o := Vector3(cos(a), 0, sin(a))
		_blade(v, c, o * r.randf_range(0.0, 0.17), o * r.randf_range(0.08, 0.55), r.randf_range(0.5, 1.0), wide * r.randf_range(0.6, 1.2), parts, Color(1, 1, 1).darkened(r.randf() * 0.35))
	for i in heads:   # seed heads, nearly upright
		var a := r.randf() * TAU
		var o := Vector3(cos(a), 0, sin(a))
		var tall := r.randf_range(1.05, 1.35)
		_blade(v, c, o * 0.06, o * 0.1, tall, wide * 0.5, 2, Color(0.75, 0.68, 0.6))
		for k in 5:
			var p := o * 0.06 + o * 0.1 * tall + Vector3(0, tall * (0.86 + k * 0.035), 0)
			var out := Vector3(cos(k * 2.4), 1.2, sin(k * 2.4)) * 0.026
			for q in [p, p + out, p + out * 0.4 + Vector3(0, 0.022, 0)]:
				v.append(q)
				c.append(Color(0.5, 0.36, 0.3))
	var n := PackedVector3Array()
	n.resize(v.size())
	n.fill(Vector3.UP)
	return Shape.surface(v, n, c)

## Planted in patches, so whatever is behind you or far off need not be drawn.
func _scatter(mesh: Mesh, xf: Array[Transform3D], cols: Array[Color], shader: String, shade := false, reach := 0.0) -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/%s.gdshader" % shader)
	var patches := {}
	for i in xf.size():
		var key := Vector2i(floori(xf[i].origin.x / 16.0), floori(xf[i].origin.z / 16.0))
		if not patches.has(key):
			patches[key] = []
		patches[key].append(i)
	for key: Vector2i in patches:
		var mid := Vector3(key.x * 16.0 + 8.0, 0, key.y * 16.0 + 8.0)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = patches[key].size()
		for k in patches[key].size():
			var i: int = patches[key][k]
			mm.set_instance_transform(k, Transform3D(xf[i].basis, xf[i].origin - mid))
			mm.set_instance_color(k, cols[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = m
		mi.position = mid
		if reach > 0.0:
			mi.visibility_range_end = reach
		if not shade:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

const RUST := Color(0.66, 0.38, 0.17)
const STRAW := Color(0.8, 0.69, 0.42)
const OLIVE := Color(0.5, 0.54, 0.23)
const GREEN := Color(0.36, 0.54, 0.22)

func _hue(x: float, z: float, r: RandomNumberGenerator) -> Color:
	var n := noise.get_noise_2d(x * 1.7 - 40.0, z * 1.7) + r.randf_range(-0.22, 0.22)
	var c := OLIVE.lerp(RUST, smoothstep(-0.05, 0.35, n)) if n > -0.05 else OLIVE.lerp(GREEN, smoothstep(-0.05, -0.4, n))
	return c.lerp(STRAW, pow(r.randf(), 2.5) * 0.8)

## Where you need to see and work, the growth stays low.
func _trodden(x: float, z: float) -> bool:
	return x > cx(z) + 4.0 and x < cx(z) + 17.0 and z > -6.5 and z < 17.0

func _reeds(r: RandomNumberGenerator) -> void:
	for kind in 3:
		var xf: Array[Transform3D] = []
		var cols: Array[Color] = []
		for i in 2300:
			var z := r.randf_range(-48.0, 46.0)
			var side := -1.0 if r.randf() < 0.55 else 1.0
			var x := cx(z) + side * (6.4 + pow(r.randf(), 1.7) * 9.0)
			if _trodden(x, z) or on_path(x, z) or height(x, z) < -0.95 or Vector2(x, z).distance_to(spot("mill")) < 7.0 or (absf(z + 1.8) < 2.2 and absf(x - cx(z)) < 8.0):
				continue
			var clear := noise.get_noise_2d(x * 3.0, z * 3.0 + 200.0)
			var tall := r.randf_range(0.85, 1.7) * (0.55 if clear < -0.18 else 1.0)
			xf.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(tall * 0.85, tall, tall * 0.85)), Vector3(x, height(x, z) - 0.05, z)))
			cols.append(_hue(x, z, r))
		_scatter(_clump(11, 3, 0.012, 2, kind + 3), xf, cols, "grass")

func _grass(r: RandomNumberGenerator) -> void:
	for kind in 2:
		var xf: Array[Transform3D] = []
		var cols: Array[Color] = []
		for i in 10500:
			var x := r.randf_range(-20.0, 34.0)
			var z := r.randf_range(-38.0, 42.0)
			var y := height(x, z)
			if in_field(x, z) or on_path(x, z) or y < -0.35 or r.randf() < Vector2(x - 6.0, z - 4.0).length() / 62.0:
				continue
			var tall := r.randf_range(0.14, 0.42)
			xf.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(0.75, tall, 0.75)), Vector3(x, y - 0.02, z)))
			cols.append(_hue(x, z, r).lerp(OLIVE, 0.35))
		_scatter(_clump(9, 2, 0.011, 0, kind + 9), xf, cols, "grass", false, 40.0)

func _barley(r: RandomNumberGenerator) -> void:
	var xf: Array[Transform3D] = []
	var cols: Array[Color] = []
	for i in 9000:
		var x := r.randf_range(-53.0, -13.0)
		var z := roundf(r.randf_range(-27.0, 26.9) * 2.0) / 2.0 + r.randf_range(-0.06, 0.06)
		if not in_field(x, z) or int(floor((z + 27.0) / 9.0)) % 3 == 1:
			continue
		xf.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(0.7, r.randf_range(0.5, 0.75), 0.7)), Vector3(x, height(x, z), z)))
		cols.append(Color(0.82, 0.68, 0.34).lerp(Color(0.66, 0.64, 0.3), r.randf()))
	_scatter(_clump(8, 2, 0.011, 2, 21), xf, cols, "grass")

func _limb(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, a: Vector3, b: Vector3, r0: float, r1: float, sides: int, tint: Color) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	for i in sides:
		var u := x * cos(i * TAU / sides) + z * sin(i * TAU / sides)
		var w := x * cos((i + 1) * TAU / sides) + z * sin((i + 1) * TAU / sides)
		var quad := [[a + u * r0, u], [b + u * r1, u], [b + w * r1, w], [a + u * r0, u], [b + w * r1, w], [a + w * r0, w]]
		for q in quad:
			v.append(q[0])
			n.append(q[1])
			c.append(tint)

func _grow(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, a: Vector3, dir: Vector3, length: float, r0: float, depth: int, leafy: float, r: RandomNumberGenerator) -> void:
	var bark := Color(0.19, 0.155, 0.125)
	var p := a
	var d := dir
	var parts := 4 if depth >= 3 else 2
	for k in parts:
		d = (d + Vector3(r.randf_range(-1, 1), r.randf_range(-0.3, 0.6), r.randf_range(-1, 1)) * (0.09 if depth >= 3 else 0.2)).normalized()
		var q := p + d * length / parts
		_limb(v, n, c, p, q, r0 * (1.0 - 0.72 * k / parts), r0 * (1.0 - 0.72 * (k + 1) / parts), 6 if depth >= 3 else 3, bark.lightened(0.05 * (3 - depth)))
		if depth > 0 and (depth < 3 or k > 0):
			for i in [3, 2, 2, 3][depth]:
				var turn := r.randf() * TAU
				var out := (d * r.randf_range(0.5, 0.95) + Vector3(cos(turn), r.randf_range(0.0, 0.5), sin(turn)) * 0.75).normalized()
				_grow(v, n, c, p.lerp(q, r.randf_range(0.3, 1.0)), out, length * [0.5, 0.55, 0.62, 0.5][depth] * r.randf_range(0.75, 1.15), r0 * [0.4, 0.5, 0.45, 0.42][depth], depth - 1, leafy, r)
		p = q
	if depth <= 1:
		for i in 3:
			if r.randf() < leafy:
				var at := a.lerp(p, r.randf_range(0.3, 1.1)) + Vector3(r.randf_range(-0.1, 0.1), r.randf_range(-0.1, 0.1), r.randf_range(-0.1, 0.1))
				var s := Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1)).normalized() * 0.11
				var t := s.cross(Vector3(r.randf(), 1, r.randf())).normalized() * 0.06
				var hue := [RUST, OLIVE, OLIVE, STRAW.darkened(0.15)][r.randi() % 4] as Color
				for q in [at, at + s * 0.5 + t, at + s, at, at + s, at + s * 0.5 - t]:
					v.append(q)
					n.append(Vector3.UP)
					c.append(hue)

func _wood(stems: int, tall: float, girth: float, leafy: float, seed_: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	for i in stems:
		var a := i * TAU / stems + r.randf()
		var lean := 0.05 if stems == 1 else 0.42
		_grow(v, n, c, Vector3(cos(a), 0, sin(a)) * 0.08 * (stems - 1), Vector3(cos(a) * lean, 1, sin(a) * lean).normalized(), tall * r.randf_range(0.8, 1.05), girth, 3 if stems == 1 else 2, leafy, r)
	return Shape.surface(v, n, c)

func _trees(r: RandomNumberGenerator) -> void:
	var near: Array = [[20, -34], [27, -37], [35, -28], [44, -14], [52, -8], [38, 2], [47, 10], [55, 22], [40, 27], [30, 34], [22, 38], [50, 37],
		[-22, -38], [-34, -36], [-46, -39], [-24, 39], [-38, 38], [-50, 35], [17, -24], [30, 14], [-8.5, -19], [-7.5, -11], [8.0, -13.5], [-8.0, 19], [13, -30], [-13, -31]]
	for i in 110:   # the belts that close the valley
		var a := r.randf() * TAU
		var p := Vector2(cos(a), sin(a)) * r.randf_range(64.0, 112.0)
		if absf(p.x - cx(p.y)) > 9.0:
			near.append([p.x, p.y])
	for kind in 4:
		var xf: Array[Transform3D] = []
		var cols: Array[Color] = []
		for i in range(kind, near.size(), 4):
			var p := Vector2(near[i][0], near[i][1])
			xf.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.85, 1.35)), Vector3(p.x, height(p.x, p.y) - 0.15, p.y)))
			cols.append(Color.WHITE.darkened(r.randf() * 0.2))
		_scatter(_wood(1, [7.5, 8.5, 6.0, 9.0][kind], [0.2, 0.23, 0.22, 0.19][kind], [0.9, 0.45, 1.0, 0.12][kind], kind + 31), xf, cols, "tree", true)
	for kind in 2:
		var xf: Array[Transform3D] = []
		var cols: Array[Color] = []
		for i in 22:
			var z := r.randf_range(-40.0, 40.0)
			var x := cx(z) + (r.randf_range(8.5, 16.0) * (-1.0 if r.randf() < 0.6 else 1.0))
			if _trodden(x, z) or on_path(x, z) or in_field(x, z) or Vector2(x, z).distance_to(spot("mill")) < 8.0:
				continue
			xf.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * r.randf_range(0.7, 1.2)), Vector3(x, height(x, z) - 0.05, z)))
			cols.append(Color.WHITE)
		_scatter(_wood(5, 1.9, 0.035, [0.25, 0.8][kind], kind + 51), xf, cols, "tree", true)

func _growth() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	if "--bare" in OS.get_cmdline_user_args():     # for tests that do not look at anything
		return
	_reeds(r)
	_grass(r)
	_barley(r)
	_trees(r)
	for i in 34:
		var z := r.randf_range(-20.0, 34.0)
		var x := cx(z) + r.randf_range(-7.0, 7.0)
		Shape.put(self, Shape.blob(0.2, i), Color(0.3, 0.29, 0.25).darkened(r.randf() * 0.35), Vector3(x, height(x, z) + 0.05, z),
			Vector3(0, r.randf() * 360.0, 0), Vector3(r.randf_range(0.3, 0.9), r.randf_range(0.2, 0.5), r.randf_range(0.3, 0.8)))
