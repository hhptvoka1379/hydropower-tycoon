extends RefCounted
## How logs, brush and the packing in a jam look. No rules and no collision here: place.gd adds those.
##
## Each thing is one mesh in one shared material, so a whole jam is one draw for each log or clump.
## What every corner carries for bark.gdshader:
##   COLOR  r what it is (see the numbers below), g how far the bark is gone, b moss, a 1 on end grain
##   UV     turns round and metres along; metres from the pith on end grain; colour and height on leaves
##   UV2    the radius in metres; a seed (whole part) with mud (the rest)

const Shape := preload("res://scripts/shape.gd")
const WOODS := ["oak", "ash", "alder", "willow", "birch", "drift"]      # drift is any wood gone grey
const FORMS := ["root", "snapped", "cut", "fork", "hollow"]
const LEAF := 6
const SILT := 7
const IN := 0.8              # bark keeps between these, times r, of the line from a to b
const OUT := 1.25
# What floods bring down: mostly the trees that grow by water. One entry is one share.
const COMMON := [2, 2, 2, 3, 3, 3, 1, 1, 1, 0, 0, 4, 4, 5, 5]
const HOW := ["snapped", "snapped", "snapped", "snapped", "cut", "cut", "root", "root", "fork", "fork", "hollow"]
const LUMPY := [0.16, 0.09, 0.11, 0.17, 0.07, 0.15]

static var _mat: ShaderMaterial
static var _noise: FastNoiseLite

static func mat() -> ShaderMaterial:
	if not _mat:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://scripts/bark.gdshader")
	return _mat

## How high the water has stood, in world metres. All timber below it is drawn wet.
static func wet(y: float) -> void:
	mat().set_shader_parameter("wet_line", y)

## A mesh being put together. The first few settings go onto every corner until they are changed.
class Heap:
	var what := 0
	var r := 0.1
	var seed_ := 0
	var up := Vector3.UP
	var green := 0.0         # how mossy the upper side is
	var dirt := 0.0          # how muddy the under side is
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var w := PackedVector2Array()
	var ix := PackedInt32Array()
	var bumps := []          # what sticks out far enough to catch on things: [from, to, how thick]

	func corner(p: Vector3, out: Vector3, uv: Vector2, bare := 0.0, end := 0.0, mud := 0.0) -> void:
		var top := out.dot(up)
		v.append(p)
		n.append(out)
		c.append(Color(what * 16.0 / 255.0, bare, clampf(green * (top + 0.35), 0.0, 1.0) * float(bare < 1.0), end))
		u.append(uv)
		w.append(Vector2(r, seed_ + clampf(maxf(mud, dirt * (0.5 - top)), 0.0, 0.95)))

	## A flat three-cornered face looking `out`.
	func face(p: Array, uv: Array, out: Vector3, bare := 0.0, end := 0.0, mud := 0.0) -> void:
		var f: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
		var order := [0, 1, 2]
		if f.dot(out) < 0.0:
			f = -f
			order = [0, 2, 1]
		for k: int in order:
			ix.append(v.size())
			corner(p[k], f, uv[k], bare, end, mud)

	## A leaf or blade: seen from both sides.
	func blade(p: Array, uv: Array) -> void:
		var f: Vector3 = (p[2] - p[0]).cross(p[1] - p[0]).normalized()
		face(p, uv, f)
		face(p, uv, -f)

	## Joins the last `rows` + 1 rings of `sides` + 1 corners into a skin.
	func skin(from: int, rows: int, sides: int) -> void:
		for j in rows:
			for i in sides:
				var a := from + j * (sides + 1) + i
				var b := a + sides + 1
				ix.append_array([a, a + 1, b, a + 1, b + 1, b])

	## A bent, thinning length of wood along `path`, ending in a break, or in a point if r1 is 0.
	func limb(path: Array, r0: float, r1: float, sides: int, bare := 0.0, mud := 0.0, jag := 0.0) -> void:
		var from := v.size()
		var last := path.size() - 1
		var x := Vector3.ZERO
		var t := Vector3.ZERO
		var along := 0.0
		var keep := r
		r = r0
		for j in path.size():
			t = (path[mini(j + 1, last)] - path[maxi(j - 1, 0)]).normalized()
			x = (x - t * x.dot(t)).normalized() if j else t.cross(Vector3.FORWARD if absf(t.z) < 0.9 else Vector3.RIGHT).normalized()
			var z := x.cross(t)
			var wide := lerpf(r0, r1, float(j) / last)
			if j:
				along += path[j].distance_to(path[j - 1])
			for i in sides + 1:
				var turn := float(i) / sides
				var out := x * cos(turn * TAU) + z * sin(turn * TAU)
				var bite := t * jag * r1 * (float((i % sides) * 7 % 5) / 2.0 - 1.0) if j == last else Vector3.ZERO
				corner(path[j] + out * wide + bite, out, Vector2(turn, along), bare, 0.0, mud)
		skin(from, last, sides)
		if r1 > 0.004:
			var ring := v.size() - sides - 1
			var mid: Vector3 = path[last] - t * jag * r1 * 0.7
			for i in sides:
				face([v[ring + i], v[ring + i + 1], mid], [Vector2(float(i) / sides, 0), Vector2(float(i + 1) / sides, 0), Vector2(float(i) / sides, 0.1)], t, 1.0, 0.0, mud)
		r = keep

static func _made(h: Heap, node := MeshInstance3D.new()) -> MeshInstance3D:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = h.v
	a[Mesh.ARRAY_NORMAL] = h.n
	a[Mesh.ARRAY_COLOR] = h.c
	a[Mesh.ARRAY_TEX_UV] = h.u
	a[Mesh.ARRAY_TEX_UV2] = h.w
	a[Mesh.ARRAY_INDEX] = h.ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	m.surface_set_material(0, mat())
	node.mesh = m
	return node

# ---- logs ----

## A log from a (thick end) to b. The node sits at its middle with y along it; Shape.lay moves it later.
## `kind` asks for a wood, a form or both, as in "oak root"; what it leaves out follows from the seed.
static func log_between(a: Vector3, b: Vector3, r: float, seed_: int, kind := "") -> Node3D:
	var node := MeshInstance3D.new()
	Shape.lay(node, a, b)
	node.scale = Vector3.ONE
	var g := RandomNumberGenerator.new()
	g.seed = hash(seed_ * 7919 + 13)
	var wood: int = COMMON[g.randi() % COMMON.size()]
	var form: String = HOW[g.randi() % HOW.size()]
	if r > 0.33:               # the great trunks came down whole
		wood = 0
		form = "root"
	elif r < 0.13 and form in ["root", "hollow"]:
		form = "snapped"
	for w in kind.split(" ", false):
		if w in WOODS:
			wood = WOODS.find(w)
		if w in FORMS:
			form = w
	var h := Heap.new()
	h.what = wood
	h.r = r
	h.seed_ = absi(seed_) % 97
	h.up = node.basis.inverse() * Vector3.UP
	h.green = 0.0 if g.randf() < 0.3 else g.randf_range(0.35, 1.0) * [1.0, 0.9, 0.9, 1.0, 0.6, 0.45][wood]
	h.dirt = g.randf_range(0.1, 0.75)
	var long := a.distance_to(b)
	node.set_meta("grown", [h.what, h.r, h.seed_, h.up, h.green, h.dirt, long, form, g.state])
	_trunk(h, long, form, g)
	node.set_meta("bumps", h.bumps)
	return _made(h, node)

## The same log with its roots sawn off and its stubs lopped, as it goes into a bunch or on to the pile.
static func trim(node: Node3D) -> void:
	if not node.has_meta("grown"):
		return
	var was: Array = node.get_meta("grown")
	node.remove_meta("grown")
	node.remove_meta("bumps")
	var g := RandomNumberGenerator.new()
	g.state = was[8]
	var h := Heap.new()
	h.what = was[0]
	h.r = was[1]
	h.seed_ = was[2]
	h.up = was[3]
	h.green = was[4]
	h.dirt = was[5]
	_trunk(h, was[6], was[7], g, true)
	_made(h, node)

## How far short of the log's end each side of the trunk stops.
static func _short(how: String, sides: int, r: float, g: RandomNumberGenerator) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var lean := g.randf() * TAU
	var steep := g.randf_range(0.35, 0.75)
	var one_side := g.randf() < 0.4
	for i in sides:
		var x := cos(float(i) / sides * TAU - lean)
		match how:
			"cut": out.append(r * ((0.5 + 0.5 * x) * steep * 1.5 if one_side else absf(x) * steep) + r * 0.05 * g.randf())
			"worn": out.append(r * (0.3 + 0.12 * g.randf()))
			"hollow": out.append(r * (0.35 + 0.35 * x + 0.35 * g.randf()))
			"root": out.append(0.0)
			_: out.append(r * (0.55 + 0.45 * x + (g.randf_range(0.35, 0.95) if i % 2 else 0.3 * g.randf())))      # long teeth
	return out

static func _trunk(h: Heap, l: float, form: String, g: RandomNumberGenerator, lopped := false) -> void:
	if not _noise:
		_noise = FastNoiseLite.new()
		_noise.frequency = 1.0
		_noise.fractal_octaves = 2
	var r := h.r
	var old := h.what == 5
	var ends: Array[String] = ["snapped", "snapped"]      # the thick end, then the thin one
	match form:
		"cut": ends = ["cut", "cut" if g.randf() < 0.5 else "snapped"]
		"root": ends[0] = "root"
		"hollow": ends = ["hollow", "hollow" if g.randf() < 0.4 else "snapped"]
	for e in 2:
		if old and ends[e] == "snapped":
			ends[e] = "worn"
	var sides := 16 if r > 0.17 else 12
	var rows := clampi(int(l / 0.2), 8, 38)
	var low := _short(ends[0], sides, r, g)
	var high := _short(ends[1], sides, r, g)
	var spin: Array[Vector3] = []
	for i in sides:
		spin.append(Vector3(cos(float(i) / sides * TAU), 0, sin(float(i) / sides * TAU)))
	# where branches were: [height, side, how big]
	var knots := []
	for k in g.randi_range(2, 5) + int(l > 5.0):
		knots.append([g.randf_range(-0.42, 0.45) * l, spin[_side(h, spin, g)], g.randf_range(0.7, 1.5) * r])
	var lump: float = LUMPY[h.what]
	var bow := [g.randf_range(2.0, 7.0), g.randf() * TAU, g.randf_range(2.0, 7.0), g.randf() * TAU]
	var peel := [0.02, g.randf_range(0.0, 0.3), g.randf_range(0.1, 0.5)][g.randi() % 3] as float
	var pts := PackedVector3Array()
	for j in rows + 1:
		var t := float(j) / rows
		var mid := Vector3(sin(t * bow[0] + bow[1]), 0, sin(t * bow[2] + bow[3])) * r * 0.1
		var wide := lerpf(1.1, 0.9, t)
		if form == "root":
			wide += 0.25 * exp(-t * l / (r * 1.5))
		for i in sides:
			var y := lerpf(low[i] - l * 0.5, l * 0.5 - high[i], t)
			var d := spin[i]
			var by := wide + lump * _noise.get_noise_3d(d.x * 0.7 + h.seed_, y * 1.4, d.z * 0.7) * 1.6
			by += lump * 0.35 * _noise.get_noise_3d(d.x * 2.6, y * 3.5 + h.seed_, d.z * 2.6)
			for k: Array in knots:
				var off: float = absf(y - k[0]) / k[2]
				if off < 1.5:
					by += 0.24 * maxf(0.0, d.dot(k[1])) * maxf(0.0, 1.0 - off * off / 2.2)
			var p := mid + d * by * r
			pts.append(p.normalized() * clampf(p.length(), r * IN, r * OUT) + Vector3(0, y, 0))
	for j in rows + 1:
		for i in sides + 1:
			var k := i % sides
			var across := pts[j * sides + (k + 1) % sides] - pts[j * sides + (k + sides - 1) % sides]
			var along := pts[mini(j + 1, rows) * sides + k] - pts[maxi(j - 1, 0) * sides + k]
			var p := pts[j * sides + k]
			var bare := peel
			for e in 2:        # bark is knocked off near a break
				if ends[e] != "root":
					bare += 0.6 * exp(-absf(p.y - (e * 2 - 1) * l * 0.5) / (r * (1.6 if ends[e] == "snapped" else 0.6)))
			var mud := 0.6 * exp(-(p.y + l * 0.5) / (r * 1.5)) if form == "root" else 0.0
			h.corner(p, along.cross(across).normalized(), Vector2(float(i) / sides, p.y), minf(bare, 0.95), 0.0, mud)
	h.skin(0, rows, sides)
	_end(h, "cut" if lopped and form == "root" else ends[0], pts.slice(0, sides), -l * 0.5, g)
	_end(h, ends[1], pts.slice(rows * sides), l * 0.5, g)
	for k: Array in knots:
		_stub(h, k, r, g, lopped)
	if lopped:
		return
	if form == "root":
		_roots(h, l, g)
		h.bumps.append([Vector3(0, -l * 0.5, 0), Vector3(0, -l * 0.5 + r * 0.5, 0), r * 1.9])
	if form == "fork":
		_fork(h, l, spin[_side(h, spin, g)], g)

## Somewhere round the log a branch could still be, which is not the side it lies on.
static func _side(h: Heap, spin: Array[Vector3], g: RandomNumberGenerator) -> int:
	var i := g.randi() % spin.size()
	for tries in 6:
		if spin[i].dot(h.up) > -0.25:
			break
		i = g.randi() % spin.size()
	return i

static func _stub(h: Heap, k: Array, r: float, g: RandomNumberGenerator, lopped := false) -> void:
	var d: Vector3 = k[1]
	var way := (d + Vector3(0, g.randf_range(0.25, 0.9), 0)).normalized()
	var at := Vector3(0, k[0], 0) + d * r * 0.75
	var thick: float = k[2] * g.randf_range(0.2, 0.32)
	var far := g.randf_range(0.5, 1.1) * r if g.randf() < 0.5 else g.randf_range(1.5, 3.2) * r
	if lopped:
		far = r * 0.15
	elif far > r:
		h.bumps.append([at, at + way * far, thick])
	var bend := Vector3(g.randf_range(-1, 1), g.randf_range(0, 1), g.randf_range(-1, 1)) * far * 0.22
	h.limb([at, at + way * far * 0.55 + bend * 0.4, at + way * (far + r * 0.3) + bend], thick * 1.25, thick * 0.75, 7, 0.25, 0.0, 0.9)
	_splinters(h, at + way * (far + r * 0.3) + bend, way, thick * 0.7, thick * 2.4, 4, g)

## The second arm of a forked limb, broken off short.
static func _fork(h: Heap, l: float, d: Vector3, g: RandomNumberGenerator) -> void:
	var r := h.r
	var far := minf(minf(l * 0.3, r * 7.0), 1.3)
	var at := Vector3(0, l * 0.5 - far * g.randf_range(1.1, 1.5), 0)
	var tip := at + d * far * 0.62 + Vector3(0, far * 0.85, 0)
	h.limb([at, at + d * r * 0.9 + Vector3(0, r * 0.8, 0), at + d * far * 0.42 + Vector3(0, far * 0.5, 0), tip], r * 0.82, r * 0.5, 10, 0.15, 0.0, 0.9)
	h.bumps.append([at, tip, r * 0.6])
	_splinters(h, tip, (d * 0.6 + Vector3(0, 0.8, 0)).normalized(), r * 0.38, r * 1.1, 6, g)

## Long pale slivers standing up out of a break.
static func _splinters(h: Heap, at: Vector3, way: Vector3, wide: float, long: float, count: int, g: RandomNumberGenerator) -> void:
	var x := way.cross(Vector3.RIGHT if absf(way.x) < 0.8 else Vector3.UP).normalized()
	var z := x.cross(way)
	for i in count:
		var a := (i + g.randf()) / count * TAU
		var d := x * cos(a) + z * sin(a)
		var s := d.cross(way)
		var foot := at + d * wide * g.randf_range(0.15, 0.95) - way * long * 0.7
		var tip := foot + way * long * g.randf_range(0.55, 1.0) + d * wide * 0.12
		var w := wide * g.randf_range(0.1, 0.24)
		var turn := g.randf()
		var p := [foot + s * w, foot - s * w, foot + d * w * 0.7, foot - d * w * 0.7]
		for f: Array in [[p[0], p[2], s + d], [p[2], p[1], d - s], [p[1], p[3], -s - d], [p[3], p[0], s - d]]:
			h.face([f[0], f[1], tip], [Vector2(turn, 0), Vector2(turn + 0.08, 0), Vector2(turn + 0.04, long)], f[2], 1.0)

## Closes one end. `rim` is the last ring of bark and `end` the height the log runs to.
static func _end(h: Heap, how: String, rim: PackedVector3Array, end: float, g: RandomNumberGenerator) -> void:
	var r := h.r
	var out := Vector3(0, signf(end), 0)
	var mid := Vector3.ZERO
	for p in rim:
		mid += Vector3(p.x, 0, p.z) / rim.size()
	var rings: Array = [Array(rim)]
	match how:
		"cut":
			for k: float in [0.72, 0.4, 0.0]:       # axe marks: every face at its own slight tilt
				rings.append(Array(rim).map(func(p: Vector3) -> Vector3:
					var short := (absf(end) - absf(p.y)) * k + (g.randf_range(0.0, 0.09) * r if k > 0.0 else 0.03 * r)
					return mid + Vector3(p.x - mid.x, 0, p.z - mid.z) * k + out * (absf(end) - short)))
			_close(h, rings, out, 0.0, 1.0, 0.0)
		"worn":
			for k: float in [0.8, 0.45, 0.0]:
				rings.append(Array(rim).map(func(p: Vector3) -> Vector3:
					return mid + Vector3(p.x - mid.x, 0, p.z - mid.z) * k + out * (absf(end) - r * (0.3 * k * k + 0.02))))
			_close(h, rings, out, 0.0, 1.0, 0.0)
		"root":
			for k: float in [0.7, 0.35, 0.0]:
				rings.append(Array(rim).map(func(p: Vector3) -> Vector3:
					return mid + Vector3(p.x - mid.x, 0, p.z - mid.z) * k + out * (absf(end) + r * (0.24 * (1.0 - k) + g.randf_range(-0.08, 0.08) * minf(k * 9.0, 1.0)))))
			var wood := h.what
			h.what = SILT              # the earth it tore up
			_close(h, rings, out, 0.0, 1.0, 0.0)
			h.what = wood
		"hollow":
			rings.append(Array(rim).map(func(p: Vector3) -> Vector3:
				return mid + Vector3(p.x - mid.x, 0, p.z - mid.z) * g.randf_range(0.7, 0.8) + Vector3(0, p.y, 0) - out * r * 0.12))
			_close(h, rings, out, 1.0, 0.0, 0.25)
			var hole: Array = [rings[1]]
			for k: Array in [[0.7, 1.3], [0.62, 3.0], [0.4, 5.0], [0.0, 5.6]]:
				hole.append(Array(rim).map(func(p: Vector3) -> Vector3:
					return mid + Vector3(p.x - mid.x, 0, p.z - mid.z) * k[0] * g.randf_range(0.9, 1.05) + out * (absf(end) - r * k[1])))
			_close(h, hole, Vector3.ZERO, 1.0, 0.0, 0.9)
		_:
			for k: float in [0.7, 0.36, 0.0]:
				var heart := 1.3
				rings.append(Array(rim).map(func(p: Vector3) -> Vector3:
					return mid + Vector3(p.x - mid.x, 0, p.z - mid.z) * k + out * (absf(end) - r * (g.randf_range(1.15, 1.45) if k > 0.0 else heart))))
			_close(h, rings.slice(0, 2), out, 1.0, 0.0, 0.0)
			_close(h, rings.slice(1), out, 0.0, 1.0, 0.3)          # the broken heart, down between the teeth
			_splinters(h, mid + out * (absf(end) - r * 1.1), out, r * 0.85, r * 1.8, 30, g)

## Flat faces from ring to ring. `out` of zero means the inside of a hole.
static func _close(h: Heap, rings: Array, out: Vector3, bare: float, end: float, mud: float) -> void:
	for j in rings.size() - 1:
		var a: Array = rings[j]
		var b: Array = rings[j + 1]
		var n := a.size()
		for i in n:
			var k := (i + 1) % n
			var way := out if out != Vector3.ZERO else -Vector3(a[i].x, 0, a[i].z)
			for q: Array in [[a[i], a[k], b[i], 0, 1, 0], [a[k], b[k], b[i], 1, 1, 0]]:
				if q[1].is_equal_approx(q[2]):
					continue
				var uv := []
				for m in 3:
					uv.append(Vector2(q[m].x, q[m].z) if end > 0.0 else Vector2(float(i + q[m + 3]) / n, q[m].y))
				h.face(q.slice(0, 3), uv, way, bare, end, mud)

## The plate a tree tears up with it: roots snapped short, with earth still in them.
static func _roots(h: Heap, l: float, g: RandomNumberGenerator) -> void:
	var r := h.r
	var foot := -l * 0.5
	var count := g.randi_range(8, 10)
	for i in count + 12:
		var main := i < count
		var a := (i + g.randf_range(-0.3, 0.3)) / count * TAU if main else g.randf() * TAU
		var d := Vector3(cos(a), 0, sin(a))
		var s := Vector3(-d.z, 0, d.x)
		var far := g.randf_range(1.9, 2.9) * r if main else g.randf_range(1.5, 2.3) * r
		var way := s * g.randf_range(-0.5, 0.5) * r
		var y := g.randf_range(0.0, 0.5) * r
		var at := Vector3(0, foot + r * (0.75 if main else 0.1), 0)
		var path := [at + d * r * 0.55, at + d * r * 1.15 + Vector3(0, -r * 0.45, 0), Vector3(0, foot + y * 0.4, 0) + d * far * 0.72 + way * 0.4, Vector3(0, foot + y, 0) + d * far + way]
		var thick := r * (g.randf_range(0.26, 0.4) if main else 0.07)
		h.limb(path, thick, thick * 0.35, 7 if main else 4, 0.3, 0.7 if main else 0.5, 0.8)
		if main:
			var from: Vector3 = path[2]
			h.limb([from, from + (d - s * signf(way.dot(s))) * r * 0.35, from + (d * 0.7 - s * signf(way.dot(s))) * r * 0.8 + Vector3(0, -r * 0.2, 0)], thick * 0.5, thick * 0.15, 5, 0.3, 0.6)

# ---- brush and packing ----

## A crooked stick with side shoots.
static func _stick(h: Heap, at: Vector3, way: Vector3, long: float, thick: float, shoots: int, g: RandomNumberGenerator) -> void:
	h.what = [2, 2, 3, 3, 1, 5][g.randi() % 6]
	h.seed_ = g.randi() % 97
	var path := [at]
	for k in 3:
		way = (way + Vector3(g.randf_range(-1, 1), g.randf_range(-1, 1), g.randf_range(-1, 1)) * 0.28).normalized()
		path.append(path[k] + way * long / 3.0)
	h.limb(path, thick, thick * 0.4, 4, 0.12, 0.0, 0.8)
	for k in shoots:
		var from: Vector3 = path[1 + k % 2].lerp(path[2 + k % 2], g.randf())
		var off := (way + Vector3(g.randf_range(-1, 1), g.randf_range(-0.6, 1), g.randf_range(-1, 1)) * 0.95).normalized()
		var reach := long * g.randf_range(0.2, 0.45)
		h.limb([from, from + off * reach * 0.5, from + (off + way * 0.35).normalized() * reach], thick * 0.42, 0.001, 3, 0.05)

## A dead leaf, a little folded, lying across `out`. The first number of `tint` is its colour.
static func _leaf(h: Heap, at: Vector3, out: Vector3, size: float, tint: float, g: RandomNumberGenerator) -> void:
	h.what = LEAF
	var x := out.cross(Vector3(g.randf_range(-1, 1), g.randf_range(-1, 1), g.randf_range(-1, 1))).normalized()
	var z := x.cross(out).normalized() * size * g.randf_range(0.25, 0.4)
	x *= size * 0.5
	var fold := out * size * g.randf_range(0.05, 0.25)
	var uv := [Vector2(tint, 0.2), Vector2(tint, 1.0), Vector2(tint, 0.7)]
	h.blade([at - x, at + x, at + z + fold], uv)
	h.blade([at - x, at + x, at - z + fold], uv)

## A reed or strip of flag leaf, bent over by the water and hanging.
static func _reed(h: Heap, at: Vector3, way: Vector3, long: float, sag: float, wide: float, tint: float) -> void:
	h.what = LEAF
	var side := way.cross(Vector3.UP).normalized() * wide
	for k in 3:
		var a := k / 3.0
		var b := (k + 1) / 3.0
		var p := at + way * long * a - Vector3(0, sag * a * a, 0)
		var q := at + way * long * b - Vector3(0, sag * b * b, 0)
		var pa := side * (1.0 - a * 0.7)
		var qa := side * (1.0 - b * 0.9)
		h.blade([p - pa, p + pa, q + qa], [Vector2(tint, a), Vector2(tint, a), Vector2(tint, b)])
		h.blade([p - pa, q + qa, q - qa], [Vector2(tint, a), Vector2(tint, b), Vector2(tint, b)])

## A clump about `size` metres across: twigs, dead leaves and reeds that caught together and silted up.
static func brush(size: float, r: RandomNumberGenerator) -> Node3D:
	var g := RandomNumberGenerator.new()
	g.seed = r.randi()
	var h := Heap.new()
	h.what = SILT
	var from := h.v.size()
	var half := Vector3(0.4, 0.17, 0.27) * size
	for j in 7:                 # the silted heart of it, mostly hidden
		for i in 11:
			var a := i % 10 / 10.0 * TAU
			var b := j / 6.0 * PI
			var d := Vector3(cos(a) * sin(b), -cos(b), sin(a) * sin(b))
			h.corner(d * half * (0.62 + 0.3 * sin(a * 3.0 + j) * sin(b)), (d / half).normalized(), Vector2(a * 0.2, b * 0.2))
	h.skin(from, 6, 10)
	var twigs := []                # places along the sticks, for leaves to catch on
	for i in 40:                # they lie across one another, not out from the middle
		var at := Vector3(g.randf_range(-1, 1), g.randf_range(-1, 1), g.randf_range(-1, 1)).limit_length() * half
		var a := g.randfn(0.0, 0.75) + (PI if g.randf() < 0.5 else 0.0)
		var way := Vector3(cos(a), g.randf_range(-0.35, 0.5), sin(a)).normalized()
		var long := g.randf_range(0.4, 0.95) * size
		_stick(h, at - way * long * 0.5, way, long, g.randf_range(0.004, 0.017) if i > 3 else g.randf_range(0.018, 0.028), 2 + i % 2, g)
		for k in 3:
			twigs.append(at + way * long * g.randf_range(-0.4, 0.4))
	for i in 40:
		var a := g.randf() * TAU
		var way := Vector3(cos(a), g.randf_range(-0.1, 0.4), sin(a)).normalized()
		_reed(h, Vector3(g.randf_range(-0.8, 0.8), g.randf_range(-0.2, 1.0), g.randf_range(-0.8, 0.8)) * half, way, g.randf_range(0.25, 0.65) * size, g.randf_range(0.1, 0.5) * size, g.randf_range(0.004, 0.01), g.randf_range(0.35, 0.8))
	for i in 190:
		var out := Vector3(g.randfn(), absf(g.randfn()) * 0.8, g.randfn()).normalized()
		var at: Vector3 = twigs[g.randi() % twigs.size()] + Vector3(g.randfn(), g.randfn(), g.randfn()) * 0.02 if i % 5 < 3 else out * half * g.randf_range(0.6, 1.0)
		_leaf(h, at, (out + Vector3(0, 0.7, 0)).normalized(), g.randf_range(0.03, 0.07), g.randf() * g.randf_range(0.5, 1.0), g)
	return _made(h)

## Small stuff that packs the gaps in a jam, over `area` (x and z in metres) as one mesh. `lie` gives the
## height it settles at, lie(x, z) -> y, such as land.height; left out, it lies about y = 0.
static func debris(area: Rect2, r: RandomNumberGenerator, lie := Callable()) -> Node3D:
	var g := RandomNumberGenerator.new()
	g.seed = r.randi()
	var on := func(x: float, z: float) -> Vector3: return Vector3(x, lie.call(x, z) if lie.is_valid() else 0.0, z)
	var some := func() -> Vector3: return on.call(area.position.x + g.randf() * area.size.x, area.position.y + g.randf() * area.size.y)
	var h := Heap.new()
	h.what = SILT
	var nx := maxi(2, int(area.size.x / 0.3))
	var nz := maxi(2, int(area.size.y / 0.3))
	var pts := PackedVector3Array()
	for j in nz + 1:
		for i in nx + 1:
			var p: Vector3 = on.call(area.position.x + area.size.x * i / nx, area.position.y + area.size.y * j / nz)
			p += Vector3(g.randf_range(-0.07, 0.07), g.randf_range(-0.03, 0.12), g.randf_range(-0.07, 0.07))
			if i in [0, nx] or j in [0, nz]:
				p.y -= 0.35                  # the edges go under
			pts.append(p)
	var run := PackedFloat32Array()          # metres down each column, so nothing smears on a slope
	run.resize(nx + 1)
	for j in nz + 1:
		for i in nx + 1:
			var along := pts[j * (nx + 1) + mini(i + 1, nx)] - pts[j * (nx + 1) + maxi(i - 1, 0)]
			var down := pts[mini(j + 1, nz) * (nx + 1) + i] - pts[maxi(j - 1, 0) * (nx + 1) + i]
			var p := pts[j * (nx + 1) + i]
			if j:
				run[i] += p.distance_to(pts[(j - 1) * (nx + 1) + i])
			h.corner(p, down.cross(along).normalized(), Vector2(p.x, run[i]))
	h.skin(0, nz, nx)
	var big := area.get_area()
	for i in int(big * 14.0):
		var a := g.randf() * TAU
		var way := Vector3(cos(a), g.randf_range(-0.12, 0.45), sin(a) * 0.7).normalized()
		_stick(h, some.call() + Vector3(0, g.randf_range(0.0, 0.14), 0) - way * 0.2, way, g.randf_range(0.35, 1.2), g.randf_range(0.007, 0.028), g.randi() % 2, g)
	for i in int(big * 1.6):                 # leaves lie in mats, where the water dropped them
		var at: Vector3 = some.call()
		for k in 13:
			var p: Vector3 = on.call(at.x + g.randfn() * 0.16, at.z + g.randfn() * 0.12)
			_leaf(h, p + Vector3(0, g.randf_range(0.05, 0.14), 0), Vector3(g.randf_range(-0.5, 0.5), 1, g.randf_range(-0.5, 0.5)).normalized(), g.randf_range(0.045, 0.09), g.randf() * g.randf_range(0.5, 1.0), g)
	for i in int(big * 5.0):
		var a := g.randf() * TAU
		_reed(h, some.call() + Vector3(0, 0.12, 0), Vector3(cos(a), 0.12, sin(a)), g.randf_range(0.3, 0.9), g.randf_range(0.05, 0.25), g.randf_range(0.005, 0.012), g.randf_range(0.35, 0.8))
	if big > 3.0:
		var mid := area.get_center()
		var spot: Vector3 = on.call(mid.x - area.size.x * 0.2, mid.y + area.size.y * 0.32)
		_hurdle(h, Transform3D(Basis.from_euler(Vector3(-0.95, 0.35, 0.12)), spot + Vector3(0, 0.12, 0)), g)
		spot = on.call(mid.x + area.size.x * 0.16, mid.y + area.size.y * 0.38)
		_bucket(h, Transform3D(Basis.from_euler(Vector3(1.25, 0.5, 0.2)), spot + Vector3(0, 0.2, 0)))
	return _made(h)

## A woven sheep hurdle with one corner torn away.
static func _hurdle(h: Heap, at: Transform3D, g: RandomNumberGenerator) -> void:
	h.what = 3
	for i in 6:
		var x := i * 0.23 - 0.57
		h.limb([at * Vector3(x, -0.12, 0), at * Vector3(x + 0.01, 0.35, 0), at * Vector3(x, (0.85 if i < 4 else 0.5) + g.randf() * 0.08, 0)], 0.017, 0.013, 5, 0.5, 0.0, 0.9)
	for j in 13:
		h.seed_ = j
		var path := []
		var y := j * 0.052 + 0.04
		var stop := 11 if j < 7 else 11 - (j - 6) + g.randi() % 2
		for k in stop + 1:
			var in_out := (1.0 if (k / 2 + j) % 2 else -1.0) * float(k % 2) * 0.024
			path.append(at * Vector3(k * 0.115 - 0.63, y + g.randf_range(-0.008, 0.008), in_out))
		h.limb(path, 0.012, 0.008, 4, 0.3, 0.0, 0.9)

## A staved pail, hooped with split hazel.
static func _bucket(h: Heap, at: Transform3D) -> void:
	const STAVES := 11
	for i in STAVES:
		h.what = 5 if i % 4 == 0 else 0
		h.seed_ = i * 5
		h.r = 0.13
		var out := Vector3(cos((i + 0.5) / STAVES * TAU), 0, sin((i + 0.5) / STAVES * TAU))
		if i == 4:                # one stave is gone
			continue
		var p := []
		for y in 2:
			for s in 2:
				var a := (i + 0.04 + s * 0.92) / STAVES * TAU
				p.append(Vector3(cos(a), 0, sin(a)) * (0.115 if y == 0 else 0.145) + Vector3(0, y * 0.27 - 0.13, 0))
		var u := i * 0.3
		for side: float in [1.0, 0.86]:
			var q := p.map(func(v: Vector3) -> Vector3: return at * (v * Vector3(side, 1, side)))
			var way := at.basis * out * (1.0 if side == 1.0 else -1.0)
			h.face([q[0], q[1], q[2]], [Vector2(u, 0), Vector2(u + 0.09, 0), Vector2(u, 0.27)], way, 1.0)
			h.face([q[1], q[3], q[2]], [Vector2(u + 0.09, 0), Vector2(u + 0.09, 0.27), Vector2(u, 0.27)], way, 1.0)
		h.face([at * p[0], at * p[1], at * Vector3(0, -0.12, 0)], [Vector2(u, 0), Vector2(u + 0.09, 0), Vector2(u, 0.1)], -at.basis.y, 1.0)
		h.face([at * p[0], at * p[1], at * Vector3(0, -0.11, 0)], [Vector2(u, 0), Vector2(u + 0.09, 0), Vector2(u, 0.1)], at.basis.y, 1.0)
	h.what = 3
	for y: float in [-0.07, 0.08]:
		var path := []
		for i in 13:
			path.append(at * (Vector3(cos(i / 12.0 * TAU), 0, sin(i / 12.0 * TAU)) * (0.131 + y * 0.11) + Vector3(0, y, 0)))
		h.limb(path, 0.008, 0.008, 4, 0.4)
