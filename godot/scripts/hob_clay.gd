extends RefCounted
## Hob's body, sculpted once: one closed skin of ceramic and cloth over loose bones. hob_body.gd moves it.
## Metres, his feet at the origin, facing -Z, arms held out a little. His left is 0 and on -X.

const Body := preload("res://scripts/body.gd")

enum { TRUNK, PELVIS, THIGH, SHIN = 4, UPPER = 6, FORE = 8, HEAD = 10, BEARD, TIP, TIP2, SKIRT, COUNT = 18 }     # SKIRT: front left, front right, back left, back right

const SKIN := Color(0.85, 0.65, 0.53)
const RED := Color(0.60, 0.13, 0.10)
const COAT := Color(0.36, 0.34, 0.21)
const HOSE := Color(0.62, 0.55, 0.41)
const BOOT := Color(0.33, 0.20, 0.115)
const HAIR := Color(0.88, 0.84, 0.75)
const BRASS := Color(0.75, 0.58, 0.25)
const SHIRT := Color(0.80, 0.76, 0.66)
const THREAD := Color(0.74, 0.68, 0.50)
const HIP := Vector3(0.036, 0.165, 0.004)
const KNEE := 0.062          # thigh, then shin with the boot
const ARM := Vector3(0.062, 0.286, 0.0)
const REACH := 0.066         # to the elbow
const OUT := 0.7             # how far from his sides the arms are modelled
const NECK := Vector3(0, 0.312, -0.004)
const EYE := Vector3(0.0185, 0.0665, -0.0395)

static func sculpt() -> Dictionary:
	var parts: Array[Callable] = [_hair, _face, _coat, _legs, _hand.bind(0), _hand.bind(1), _skirt, _belt, _cap]
	var done: Array[Body.Clay] = []
	for p in parts:
		done.append(Body.Clay.new())
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void: parts[i].call(done[i]), parts.size()))
	var clay := Body.Clay.new()
	for d in done:
		clay.join(d)
	return {body = clay.mesh(true, true, true), eye = _eye(), lid = _lid()}

# ---- helpers ----

static func side(i: int) -> Vector3:
	return Vector3(-1.0 if i == 0 else 1.0, 1, 1)

## The frame of an arm as modelled: hanging down from the shoulder, or from the elbow, and turned outwards.
static func arm(i: int, low := false) -> Transform3D:
	var b := Basis(Vector3.BACK, OUT * side(i).x)
	return Transform3D(b, ARM * side(i) + (b * Vector3(0, -REACH, 0) if low else Vector3.ZERO))

## Where the cap's end hangs from, and the end of that.
static func joint(which: int) -> Vector3:
	return NECK + _on_cap(Vector3(0.009, 0.079, 0.033)) + (Vector3(0, -0.013, 0.037) if which else Vector3.ZERO)

static func _on_cap(p: Vector3) -> Vector3:
	return Vector3(0, 0.087, 0.008) + Basis(Vector3.BACK, 0.10) * Basis(Vector3.RIGHT, 0.13) * p

## Give one point to up to four bones: [bone, share, bone, share ...]
static func _give(clay: Body.Clay, i: int, to: Array) -> void:
	for k in 4:
		clay.bone[i * 4 + k] = to[k * 2] if k * 2 < to.size() else 0
		clay.weight[i * 4 + k] = to[k * 2 + 1] if k * 2 < to.size() else 0.0

static func _weigh(clay: Body.Clay, from: int, fn: Callable) -> void:
	for i in range(from, clay.v.size()):
		_give(clay, i, fn.call(clay.v[i]))

static func _shift(clay: Body.Clay, from: int, t: Transform3D) -> void:
	for i in range(from, clay.v.size()):
		clay.v[i] = t * clay.v[i]
		clay.n[i] = t.basis * clay.n[i]

static func _net(l: Body.Lump, box: AABB, cell: float, clay: Body.Clay, colour: Callable, crisp := true) -> int:
	l.ready()
	var got: Array = l.net(box, cell)
	var from := clay.v.size()
	for p: Vector3 in got[0]:
		clay.point(p, colour.call(p), 0, 0, 0.0, l.lean(p) if crisp else Vector3.ZERO)
	for i: int in got[1]:
		clay.ix.append(from + i)
	return from

## A closed ring: fn(angle) gives [middle, half width outwards, half height, colour]. Angle nought is in front.
static func _loop(clay: Body.Clay, many: int, seg: int, fn: Callable) -> int:
	var from := clay.v.size()
	for i in many:
		var a := TAU * i / many
		var q: Array = fn.call(a)
		var d := Vector3(sin(a), 0, -cos(a))
		for k in seg:
			var b := TAU * k / seg
			clay.point(q[0] + d * cos(b) * q[1] + Vector3.UP * sin(b) * q[2], q[3])
			var i1 := (i + 1) % many * seg
			var k1 := (k + 1) % seg
			clay.quad(from + i * seg + k, from + i * seg + k1, from + i1 + k1, from + i1 + k)
	return from

static func _stitch(clay: Body.Clay, p: Vector3, way: Vector3, out: Vector3, long := 0.0042, c := THREAD) -> int:
	var b := Basis(way, out, way.cross(out)).orthonormalized()
	return clay.ball(p, Vector3(long * 0.5, 0.0007, 0.0008), c, 5, 4, 0, b)

# ---- coat ----

static func _coat(clay: Body.Clay) -> void:
	clay.kind = Body.TWILL
	var l := Body.Lump.new()
	l.egg(Vector3(0, 0.210, -0.004), Vector3(0.068, 0.056, 0.067), 0.0)
	l.egg(Vector3(0, 0.250, 0.0), Vector3(0.060, 0.052, 0.053), 0.03)
	l.egg(Vector3(0, 0.170, -0.003), Vector3(0.061, 0.026, 0.062), 0.012)
	for i in 2:
		var s := side(i)
		l.rod(Vector3(0, 0.297, 0.001), ARM * s, 0.026, 0.0225, 0.022)
		var a := arm(i)
		var b := arm(i, true)
		l.rod(a.origin, b.origin, 0.0225, 0.0200, 0.012)
		l.rod(b.origin, b * Vector3(0, -0.026, 0), 0.0200, 0.0205, 0.006)
	l.rod(Vector3(0, 0.29, 0.001), Vector3(0, 0.300, -0.001), 0.029, 0.0255, 0.014)
	var from := _net(l, AABB(Vector3(-0.168, 0.135, -0.082), Vector3(0.336, 0.208, 0.158)), 0.0043, clay, func(_p: Vector3) -> Color: return COAT)
	for i in range(from, clay.v.size()):
		var p := clay.v[i]
		var hand := 0 if p.x < 0.0 else 1
		var q := arm(hand).affine_inverse() * p
		var along := -q.y
		var w := smoothstep(-0.010, 0.018, along + minf(q.x * side(hand).x + 0.012, 0.0) * 2.5)
		var f := smoothstep(-0.015, 0.015, along - REACH)
		var round_ := atan2(q.x, q.z)
		var fold := 0.0021 * sin(along * 330.0 + 1.6 * sin(round_ + hand)) * exp(-pow((along - REACH) / 0.024, 2.0)) * w          # creases in the crook of the arm
		fold += 0.0015 * sin(along * 260.0 + 2.2 * sin(round_ * 2.0)) * exp(-pow((along - 0.018) / 0.02, 2.0)) * w
		var a := atan2(p.x, -p.z)
		fold += (0.0017 * sin(a * 11.0 + 0.6 * sin(p.y * 70.0)) * smoothstep(0.235, 0.19, p.y)) * (1.0 - w) * smoothstep(0.25, 0.5, absf(a))          # gathered by the belt
		clay.v[i] = p + clay.n[i] * fold
		clay.n[i] = Vector3.ZERO
		var hip := smoothstep(0.205, 0.17, p.y)
		_give(clay, i, [TRUNK, (1.0 - w) * (1.0 - hip), PELVIS, (1.0 - w) * hip, UPPER + hand, w * (1.0 - f), FORE + hand, w * f])
		clay.c[i] = COAT.darkened(0.05 * sin(p.x * 90.0) * sin(p.y * 70.0)).lerp(Color(0.52, 0.48, 0.33), 0.4 * exp(-pow((along - REACH) / 0.012, 2.0)) * w * smoothstep(-0.2, 0.9, q.z / 0.02))       # worn at the elbow
	# Where it buttons over, a strip of its own with a row of stitches down each edge.
	from = clay.v.size()
	var pts := PackedVector3Array()
	var rows := 15
	for i in rows:
		var y := lerpf(0.176, 0.303, i / (rows - 1.0))
		for k in 5:
			var p := l.meet(Vector3(lerpf(-0.006, 0.016, k / 4.0), y, -0.2), Vector3.BACK)
			pts.append(p + Vector3(0, 0, 0.0008 if k % 4 == 0 else -0.0024))
	clay.sheet(pts, 5, COAT.lightened(0.05))
	if (clay.v[from + 5] - clay.v[from]).cross(clay.v[from + 1] - clay.v[from]).z > 0.0:
		clay.flip(clay.ix.size() - (rows - 1) * 4 * 6)
	clay.kind = Body.LINEN
	for i in 26:
		var y := lerpf(0.181, 0.299, i / 25.0)
		for x: float in [-0.0028, 0.0128]:
			var p := l.meet(Vector3(x, y, -0.2), Vector3.BACK)
			_stitch(clay, p + Vector3(0, 0, -0.0026), Vector3.UP, Vector3.FORWARD, 0.0028)
	clay.kind = Body.GLAZE
	for i in 5:
		var p := l.meet(Vector3(0.005, 0.198 + i * 0.0215, -0.2), Vector3.BACK)
		var tilt := Basis(Vector3.RIGHT, -0.25 * (i - 1))
		clay.ball(p + Vector3(0, 0, -0.0036), Vector3(0.0054, 0.0054, 0.003), BRASS, 14, 8, 0, tilt)
		clay.ball(p + Vector3(0, 0, -0.0062), Vector3(0.0024, 0.0024, 0.0012), BRASS.darkened(0.35), 8, 6, 0, tilt)
	_weigh(clay, from, func(p: Vector3) -> Array:
		var hip := smoothstep(0.205, 0.17, p.y)
		return [TRUNK, 1.0 - hip, PELVIS, hip])
	# A kerchief about his neck, wound twice.
	clay.kind = Body.LINEN
	var ochre := Color(0.78, 0.56, 0.20)
	from = _loop(clay, 40, 10, func(a: float) -> Array: return [Vector3(sin(a) * 0.0335, 0.3185 + 0.003 * sin(a * 2.0 + 0.5), -cos(a) * 0.033 - 0.001), 0.0090 + 0.0010 * sin(a * 7.0), 0.0075 + 0.0010 * sin(a * 5.0), ochre])
	_loop(clay, 40, 10, func(a: float) -> Array: return [Vector3(sin(a) * 0.0290, 0.3290 + 0.002 * sin(a * 3.0), -cos(a) * 0.0285 - 0.002), 0.0068 + 0.0008 * sin(a * 6.0 + 1.0), 0.006, ochre.darkened(0.08)])
	_weigh(clay, from, func(_p: Vector3) -> Array: return [TRUNK, 1.0])

## The skirts: open down the front, one edge over the other, full enough to run in.
static func _skirt(clay: Body.Clay) -> void:
	const ROWS := 12
	const WIDE := 84
	clay.kind = Body.TWILL
	var from := clay.v.size()
	var skin := func(k: float, t: float, deep: float) -> Vector3:
		var a := lerpf(-0.10, TAU + 0.10, k)
		var z := -cos(a)
		var full := pow(t, 0.8)
		var r := Vector2(lerpf(0.0640, 0.087, full), lerpf(0.0685, 0.087, full) if z < 0.0 else lerpf(0.0600, 0.091, full))
		var g := 1.0 + t * (0.050 * sin(a * 11.0 + 0.7) + 0.030 * sin(a * 5.0 + 0.4)) + 0.02 * sin(a * 22.0) * (1.0 - t) * t
		var over := deep - 0.0045 * smoothstep(0.93, 1.0, k)
		return Vector3(sin(a) * (r.x * g - over), lerpf(0.181, 0.096 + 0.002 * sin(a * 4.0), t), z * (r.y * g - over))
	for j in ROWS * 2:
		var inside := j >= ROWS
		var t := float(j if not inside else ROWS * 2 - 1 - j) / (ROWS - 1)
		for k in WIDE:
			var u := k / (WIDE - 1.0)
			var p: Vector3 = skin.call(u, t, 0.0032 if inside else 0.0)
			var c := COAT.darkened(0.28 if inside else 0.0)
			c = c.lerp(Color(0.27, 0.205, 0.125), smoothstep(0.72, 1.0, t + 0.10 * sin(u * 61.0) * sin(u * 23.0)) * 0.55)
			_give(clay, clay.point(p, c), _panel(p, u))
			if j > 0 and k > 0:
				var i := clay.v.size() - 1
				clay.quad(i - WIDE - 1, i - 1, i, i - WIDE)
	for j in ROWS - 1:                       # the thickness of its two front edges
		for k: int in [0, WIDE - 1]:
			var a := from + j * WIDE + k
			var b := from + (ROWS * 2 - 1 - j) * WIDE + k
			if k == 0:
				clay.quad(a, a + WIDE, b - WIDE, b)
			else:
				clay.quad(a, b, b - WIDE, a + WIDE)
	clay.kind = Body.LINEN
	for k in 74:                             # the hem, sewn by lamplight
		var u := (k + 0.5) / 74.0
		var p: Vector3 = skin.call(u, 0.925, -0.0004)
		var way: Vector3 = skin.call(u + 0.004, 0.925, -0.0004) - p
		var i := _stitch(clay, p, way.normalized(), Vector3(p.x, 0, p.z).normalized(), 0.0034, THREAD.darkened(0.12))
		for n in range(i, clay.v.size()):
			_give(clay, n, _panel(p, u))

static func _panel(p: Vector3, u: float) -> Array:
	var low := smoothstep(0.176, 0.135, p.y)
	var back := smoothstep(-0.034, 0.034, p.z)
	var right := lerpf(1.0 if u < 0.5 else 0.0, smoothstep(-0.03, 0.03, p.x), smoothstep(0.0, 0.03, p.z))
	var to := [PELVIS, 1.0 - low, SKIRT, low * (1.0 - back) * (1.0 - right), SKIRT + 1, low * (1.0 - back) * right, SKIRT + 2, low * back * (1.0 - right), SKIRT + 3, low * back * right]
	var out := []
	for k in 5:
		if to[k * 2 + 1] > 0.004 and out.size() < 8:
			out.append_array([to[k * 2], to[k * 2 + 1]])
	var sum := 0.0
	for k in range(1, out.size(), 2):
		sum += out[k]
	for k in range(1, out.size(), 2):
		out[k] /= sum
	return out

static func _belt(clay: Body.Clay) -> void:
	var from := clay.v.size()
	clay.kind = Body.LEATHER
	var ring := func(y: float, r: float, c: Color) -> Array: return [Vector3(0, y, -0.002), Vector3(0.0690 + r, 0.0735 + r, 0.0675 + r), c]
	var strap := BOOT.lightened(0.10)
	clay.tube([ring.call(0.1695, -0.004, strap), ring.call(0.1690, 0.0, strap.darkened(0.2)), ring.call(0.1710, 0.0022, strap), ring.call(0.1840, 0.0022, strap), ring.call(0.1860, 0.0, strap.darkened(0.2)), ring.call(0.1835, -0.014, strap.darkened(0.4))], 48, Vector3.FORWARD, 1, Callable(), 2.0, 0)
	clay.kind = Body.GLAZE
	for q: Array in [[Vector3(-0.0135, 0, 0), Vector3(-0.0135, 0, 0), 0.0115], [Vector3(0.0135, 0, 0), Vector3(0.0135, 0, 0), 0.0115]]:
		clay.tube([[q[0] + Vector3(0, 0.1775 - q[2], -0.0775), Vector3.ONE * 0.0024, BRASS], [q[0] + Vector3(0, 0.1775 + q[2], -0.0775), Vector3.ONE * 0.0024, BRASS]], 8, Vector3.FORWARD, 3)
	for y: float in [-0.0115, 0.0115]:
		clay.tube([[Vector3(-0.0135, 0.1775 + y, -0.0775), Vector3.ONE * 0.0024, BRASS], [Vector3(0.0135, 0.1775 + y, -0.0775), Vector3.ONE * 0.0024, BRASS]], 8, Vector3.FORWARD, 3)
	clay.tube([[Vector3(-0.0125, 0.1775, -0.0785), Vector3.ONE * 0.0016, BRASS], [Vector3(0.0135, 0.1775, -0.0790), Vector3.ONE * 0.0016, BRASS]], 8, Vector3.FORWARD, 2)
	_weigh(clay, from, func(_p: Vector3) -> Array: return [PELVIS, 1.0])
	# A pouch hung from it by two loops, with something of yours in it.
	from = clay.v.size()
	clay.kind = Body.LEATHER
	var hide := BOOT.lightened(0.22)
	var l := Body.Lump.new()
	l.egg(Vector3(0, -0.030, -0.002), Vector3(0.0185, 0.0165, 0.0115), 0.0)
	l.egg(Vector3(0, -0.018, 0.0), Vector3(0.0150, 0.0110, 0.0085), 0.010)
	l.group(0.0015)
	l.egg(Vector3(0, -0.0190, -0.0058), Vector3(0.0170, 0.0125, 0.0080), 0.0)
	_net(l, AABB(Vector3(-0.024, -0.052, -0.020), Vector3(0.048, 0.054, 0.034)), 0.0022, clay, func(p: Vector3) -> Color: return hide.lightened(0.08) if p.y > -0.0305 and p.z < -0.006 else hide)
	for x: float in [-0.009, 0.009]:
		clay.tube([[Vector3(x, -0.012, -0.004), Vector3(0.003, 0.0012, 0.0012), hide], [Vector3(x, 0.002, -0.0055), Vector3(0.003, 0.0012, 0.0012), hide], [Vector3(x, 0.011, -0.002), Vector3(0.003, 0.0012, 0.0012), hide]], 8, Vector3.FORWARD, 3)
	clay.kind = Body.GLAZE
	clay.ball(Vector3(0, -0.0275, -0.0136), Vector3(0.0030, 0.0030, 0.0020), BRASS, 10, 6)
	_shift(clay, from, Transform3D(Basis(Vector3.UP, 0.72) * Basis(Vector3.RIGHT, 0.12), Vector3(-0.0475, 0.1755, -0.0605)))
	_weigh(clay, from, func(_p: Vector3) -> Array: return [PELVIS, 0.3, SKIRT, 0.7])

# ---- legs ----

static func _legs(clay: Body.Clay) -> void:
	clay.kind = Body.TWILL
	var l := Body.Lump.new()
	l.egg(Vector3(0, 0.170, 0.0), Vector3(0.056, 0.030, 0.050), 0.0)
	for i in 2:
		var s := side(i)
		l.rod(HIP * s, Vector3(0.036 * s.x, 0.103, 0.002), 0.0285, 0.0245, 0.008)
		l.rod(Vector3(0.036 * s.x, 0.103, 0.002), Vector3(0.036 * s.x, 0.094, 0.001), 0.0245, 0.0205, 0.006)
	var dark := COAT.darkened(0.28)
	var from := _net(l, AABB(Vector3(-0.072, 0.066, -0.058), Vector3(0.144, 0.142, 0.116)), 0.0045, clay, func(_p: Vector3) -> Color: return dark)
	for i in range(from, clay.v.size()):
		var p := clay.v[i]
		var leg := 0 if p.x < 0.0 else 1
		var a := atan2(absf(p.x) - 0.036, p.z)
		var fold := 0.0014 * sin(a * 7.0) * smoothstep(0.135, 0.098, p.y) + 0.0010 * sin(p.y * 330.0 + sin(a) * 1.5) * exp(-pow((p.y - 0.108) / 0.016, 2.0))
		clay.v[i] = p + clay.n[i] * fold
		clay.n[i] = Vector3.ZERO
		var w := smoothstep(0.178, 0.142, p.y) * smoothstep(0.0, 0.016, absf(p.x))
		var f := smoothstep(0.116, 0.090, p.y)
		_give(clay, i, [PELVIS, 1.0 - w, THIGH + leg, w * (1.0 - f), SHIN + leg, w * f])
	# The left shin with its hose and boot; the right one is its mirror.
	from = clay.v.size()
	var ix0 := clay.ix.size()
	var mid := Vector3(-HIP.x, 0, 0.003)
	clay.kind = Body.LINEN
	_loop(clay, 24, 8, func(a: float) -> Array: return [mid + Vector3(sin(a) * 0.0190, 0.0835, -cos(a) * 0.0190), 0.0036, 0.0048, dark.darkened(0.25)])
	clay.kind = Body.KNIT
	var hose := clay.v.size()
	clay.tube([[mid + Vector3(0, 0.092, 0), Vector3(0.0175, 0.0175, 0.0175), HOSE], [mid + Vector3(0, 0.078, 0.001), Vector3(0.0180, 0.0170, 0.0200), HOSE], [mid + Vector3(0, 0.062, 0.001), Vector3(0.0172, 0.0168, 0.0190), HOSE], [mid + Vector3(0, 0.044, 0), Vector3(0.0155, 0.0155, 0.0165), HOSE]], 20, Vector3.FORWARD, 9)
	clay.paint(hose, func(p: Vector3, _c: Color) -> Color: return Color(0.55, 0.13, 0.10).lerp(HOSE, smoothstep(0.0052, 0.0064, fposmod(p.y, 0.0125)) * smoothstep(0.0125, 0.0115, fposmod(p.y, 0.0125))))
	clay.kind = Body.GLAZE
	var b := Body.Lump.new()
	b.rod(Vector3(0, 0.054, 0), Vector3(0, 0.026, 0.002), 0.0200, 0.0205, 0.0)
	b.egg(Vector3(0, 0.0165, 0.005), Vector3(0.0205, 0.0175, 0.0230), 0.010)
	b.rod(Vector3(0, 0.026, -0.004), Vector3(-0.003, 0.0185, -0.040), 0.0195, 0.0185, 0.012)
	b.rod(Vector3(-0.003, 0.0185, -0.040), Vector3(-0.005, 0.0220, -0.062), 0.0185, 0.0135, 0.008)
	b.rod(Vector3(-0.005, 0.0220, -0.062), Vector3(-0.006, 0.0350, -0.079), 0.0135, 0.0068, 0.006)
	b.rod(Vector3(-0.006, 0.0350, -0.079), Vector3(-0.006, 0.0480, -0.0790), 0.0068, 0.0042, 0.004)
	b.rod(Vector3(-0.006, 0.0480, -0.0790), Vector3(-0.006, 0.0525, -0.0695), 0.0042, 0.0030, 0.003)
	var boot := _net(b, AABB(Vector3(-0.030, -0.008, -0.094), Vector3(0.060, 0.090, 0.130)), 0.0036, clay, func(p: Vector3) -> Color:
		var worn := exp(-p.distance_squared_to(Vector3(-0.005, 0.034, -0.058)) / 0.00022) * 0.45
		return BOOT.lerp(Color(0.62, 0.42, 0.26), worn).lerp(Color(0.16, 0.10, 0.07), smoothstep(0.0085, 0.0065, p.y)))
	for i in range(boot, clay.v.size()):
		var p := clay.v[i]
		if p.y < 0.0075:                     # a sole that stands out a little all round
			p += Vector3(clay.n[i].x, 0, clay.n[i].z) * 0.0016
			p.y = maxf(p.y, 0.0012)
			clay.n[i] = Vector3.ZERO
		p += clay.n[i] * 0.0011 * sin(p.y * 300.0 + p.z * 60.0) * exp(-Vector2(p.y - 0.034, p.z + 0.018).length_squared() / 0.00018)      # where it bends
		clay.v[i] = p + Vector3(mid.x, 0, 0)
	var top := BOOT.lightened(0.16)
	clay.tube([[mid + Vector3(0, 0.054, 0), Vector3.ONE * 0.0175, top.darkened(0.3)], [mid + Vector3(0, 0.0655, 0), Vector3.ONE * 0.0205, top], [mid + Vector3(0, 0.0670, 0), Vector3.ONE * 0.0225, top], [mid + Vector3(0, 0.0640, 0), Vector3.ONE * 0.0250, top], [mid + Vector3(0, 0.0530, 0), Vector3.ONE * 0.0270, top], [mid + Vector3(0, 0.0515, 0), Vector3.ONE * 0.0258, top.darkened(0.2)], [mid + Vector3(0, 0.0535, 0), Vector3.ONE * 0.0200, top.darkened(0.4)]], 28, Vector3.FORWARD, 2, func(a: float, u: float) -> float: return 1.0 + 0.04 * sin(a * 3.0 + 1.0) * u, 2.0, 0)
	_weigh(clay, from, func(_p: Vector3) -> Array: return [SHIN, 1.0, SHIN, 0.0, SHIN, 0.0, SHIN, 0.0])
	clay.mirror(from, ix0, THIGH)

# ---- hands ----

## The right one points; the left is a fist, for his hip.
static func _hand(clay: Body.Clay, i: int) -> void:
	var s := side(i).x
	var from := clay.v.size()
	clay.kind = Body.TWILL
	var cuff := COAT.darkened(0.16)
	clay.tube([[Vector3(0, -0.0290, 0), Vector3.ONE * 0.0195, cuff], [Vector3(0, -0.0282, 0), Vector3.ONE * 0.0222, cuff], [Vector3(0, -0.0300, 0), Vector3.ONE * 0.0236, cuff], [Vector3(0, -0.0470, 0), Vector3.ONE * 0.0243, cuff], [Vector3(0, -0.0490, 0), Vector3.ONE * 0.0230, cuff], [Vector3(0, -0.0480, 0), Vector3.ONE * 0.0165, cuff.darkened(0.3)]], 26, Vector3.FORWARD, 1, func(a: float, _u: float) -> float: return 1.0 + 0.012 * sin(a * 3.0 + 1.0), 2.0, 0)
	clay.kind = Body.LINEN
	for k in 18:
		var a := TAU * k / 18.0
		var d := Vector3(cos(a), 0, sin(a))
		_stitch(clay, Vector3(0, -0.0325, 0) + d * 0.0243, d.cross(Vector3.UP), d, 0.0036)
	clay.tube([[Vector3(0, -0.044, 0), Vector3.ONE * 0.0170, SHIRT], [Vector3(0, -0.0550, 0), Vector3.ONE * 0.0172, SHIRT], [Vector3(0, -0.0570, 0), Vector3.ONE * 0.0160, SHIRT], [Vector3(0, -0.0560, 0), Vector3.ONE * 0.0100, SHIRT.darkened(0.25)]], 26, Vector3.FORWARD, 2, func(a: float, u: float) -> float: return 1.0 + 0.05 * u * sin(a * 9.0), 2.0, 2)
	clay.kind = Body.SKIN
	var l := Body.Lump.new()
	l.rod(Vector3(0, -0.050, 0), Vector3(0, -0.064, 0), 0.0108, 0.0112, 0.0)
	l.egg(Vector3(0, -0.0725, 0), Vector3(0.0092, 0.0140, 0.0150), 0.007)
	for f in 4:
		l.group(0.003)
		var root := Vector3(0, -0.0820 + absf(f - 1.2) * 0.0012, -0.0108 + f * 0.0072)
		if i == 1 and f == 0:
			l.rod(root, root + Vector3(0.0005, -0.0140, -0.0005), 0.0049, 0.0046, 0.002)
			l.rod(root + Vector3(0.0005, -0.0140, -0.0005), root + Vector3(-0.0003, -0.0275, -0.0008), 0.0046, 0.0038, 0.002)
		else:
			l.rod(root, root + Vector3(-s * 0.0035, -0.0098, 0), 0.0050, 0.0048, 0.002)
			l.rod(root + Vector3(-s * 0.0035, -0.0098, 0), root + Vector3(-s * 0.0125, -0.0088, 0), 0.0048, 0.0044, 0.002)
			l.rod(root + Vector3(-s * 0.0125, -0.0088, 0), root + Vector3(-s * 0.0118, 0.0012, 0.0005), 0.0044, 0.0039, 0.002)
	l.group(0.004)
	l.rod(Vector3(-s * 0.003, -0.0655, -0.0105), Vector3(-s * 0.0095, -0.0765, -0.0168), 0.0060, 0.0050, 0.002)
	l.rod(Vector3(-s * 0.0095, -0.0765, -0.0168), Vector3(-s * 0.0148, -0.0850, -0.0100), 0.0050, 0.0040, 0.002)
	_net(l, AABB(Vector3(-0.024, -0.120, -0.027), Vector3(0.048, 0.080, 0.054)), 0.0022, clay, func(p: Vector3) -> Color:
		return SKIN.lerp(Color(0.80, 0.40, 0.30), 0.45 * smoothstep(-0.079, -0.094, p.y)))
	_shift(clay, from, arm(i, true))
	_weigh(clay, from, func(_p: Vector3) -> Array: return [FORE + i, 1.0])

# ---- head ----

static func _face(clay: Body.Clay) -> void:
	clay.kind = Body.SKIN
	var l := Body.Lump.new()
	l.egg(Vector3(0, 0.066, 0.007), Vector3(0.046, 0.05, 0.05), 0.0)
	l.egg(Vector3(0, 0.03, -0.012), Vector3(0.037, 0.026, 0.036), 0.022)
	l.rod(Vector3(0, 0.02, 0.008), Vector3(0, -0.028, 0.004), 0.024, 0.025, 0.012)
	for s: float in [-1.0, 1.0]:
		l.egg(Vector3(s * 0.0255, 0.0465, -0.031), Vector3(0.0165, 0.014, 0.0155), 0.012)       # apple cheeks
		l.rod(Vector3(s * 0.031, 0.0795, -0.03), Vector3(s * 0.007, 0.0785, -0.0435), 0.0055, 0.0075, 0.009)   # brow
		l.egg(Vector3(s * 0.0185, 0.0665, -0.0465), Vector3(0.0115, 0.0082, 0.011), -0.005)       # where the eyes sit
		var ear := Basis(Vector3.UP, s * 0.55) * Basis(Vector3.BACK, -s * 0.28)
		l.egg(Vector3(s * 0.0505, 0.0585, 0.004), Vector3(0.0055, 0.019, 0.0135), 0.005, ear)
		l.rod(Vector3(s * 0.053, 0.071, 0.006), Vector3(s * 0.066, 0.0925, 0.013), 0.0068, 0.0016, 0.007)
		l.egg(Vector3(s * 0.0555, 0.0605, -0.002), Vector3(0.0042, 0.0125, 0.0075), -0.003, ear)
	l.rod(Vector3(0, 0.0745, -0.042), Vector3(0, 0.0575, -0.057), 0.0062, 0.0095, 0.007)
	l.egg(Vector3(0.0008, 0.0525, -0.0655), Vector3(0.0142, 0.0125, 0.0155), 0.006)
	for s: float in [-1.0, 1.0]:
		l.egg(Vector3(s * 0.0115, 0.0498, -0.0565), Vector3(0.0068, 0.0066, 0.0085), 0.004)
		l.egg(Vector3(s * 0.0058, 0.0425, -0.0635), Vector3(0.0028, 0.0032, 0.0045), -0.0018)
	l.egg(Vector3(0, 0.0315, -0.049), Vector3(0.0155, 0.0036, 0.011), -0.003)      # his mouth, never quite shut
	l.egg(Vector3(0, 0.0258, -0.0445), Vector3(0.0125, 0.0042, 0.0065), 0.004)
	var from := _net(l, AABB(Vector3(-0.076, -0.056, -0.086), Vector3(0.152, 0.180, 0.15)), 0.0034, clay, func(p: Vector3) -> Color:
		var q := Vector3(absf(p.x), p.y, p.z)
		var red := exp(-p.distance_squared_to(Vector3(0, 0.0525, -0.074)) / 0.00022) * 0.55
		red = maxf(red, exp(-q.distance_squared_to(Vector3(0.028, 0.046, -0.044)) / 0.00020) * 0.45)
		red = maxf(red, exp(-q.distance_squared_to(Vector3(0.062, 0.085, 0.01)) / 0.0003) * 0.4)
		red *= 1.0 + 0.10 * sin(p.x * 620.0 + p.y * 340.0)           # the brush that put it on
		var c := SKIN.lerp(Color(0.80, 0.30, 0.22), red)
		c = c.lerp(Color(0.55, 0.30, 0.23), 0.55 * exp(-q.distance_squared_to(Vector3(0.0185, 0.0625, -0.044)) / 0.0001))
		if absf(p.y - 0.0315) < 0.0034 and absf(p.x) < 0.015 and p.z < -0.034 and p.z > -0.0465:
			c = Color(0.28, 0.08, 0.07)
		return c)
	_shift(clay, from, Transform3D(Basis(), NECK))
	_weigh(clay, from, func(p: Vector3) -> Array:
		var w := smoothstep(-0.018, 0.004, p.y - NECK.y)
		return [TRUNK, 1.0 - w, HEAD, w])

## Hair, eyebrows, moustache and beard, carved out of one piece: each lock a lump that barely melts into the rest.
static func _hair(clay: Body.Clay) -> void:
	clay.kind = Body.GLAZE
	var l := Body.Lump.new()
	l.egg(Vector3(0, 0.061, 0.0165), Vector3(0.0490, 0.036, 0.0450), 0.0)
	l.egg(Vector3(0, 0.034, 0.0250), Vector3(0.0440, 0.034, 0.0330), 0.012)
	l.egg(Vector3(0, 0.009, -0.022), Vector3(0.0360, 0.022, 0.0275), 0.006)
	l.rod(Vector3(0, 0.002, -0.028), Vector3(0, -0.060, -0.042), 0.0255, 0.0100, 0.014)
	for s: float in [-1.0, 1.0]:
		l.rod(Vector3(s * 0.0435, 0.074, -0.0125), Vector3(s * 0.0355, 0.020, -0.0225), 0.0058, 0.0115, 0.010)
	for row in 3:                            # his beard, long enough to tuck in his belt when he remembers
		var many: int = [11, 9, 6][row]
		for k in many:
			var u := (k + 0.5) / many * 2.0 - 1.0
			var a: float = u * [1.5, 1.2, 0.8][row]
			var root := Vector3(sin(a) * 0.0385, [0.0245, 0.017, 0.012][row] + absf(u) * [0.030, 0.018, 0.006][row], -0.010 - cos(a) * [0.034, 0.0375, 0.0400][row])
			var long: float = [0.060, 0.086, 0.108][row] * (1.0 - 0.45 * absf(u)) * (1.0 + 0.1 * sin(k * 3.1 + row))
			var end := Vector3(sin(a) * 0.034 * (1.0 - 0.3 * row) + 0.003 * sin(k * 2.0), root.y - long, root.z - 0.014 + 0.012 * absf(u) - 0.005 * row)
			var mid := root.lerp(end, 0.42) + Vector3(sin(a) * 0.008, 0.0, -cos(a) * 0.010 + 0.002 * sin(k * 1.7))
			var low := root.lerp(end, 0.78) + Vector3(0.003 * sin(k * 2.9), 0, -0.004)
			l.group(0.0022)
			l.rod(root, mid, 0.0058, 0.0074, 0.0)
			l.rod(mid, low, 0.0074, 0.0050, 0.003)
			l.rod(low, end + Vector3(0.003 * sin(k * 1.3), 0, 0.003), 0.0050, 0.0014, 0.003)
	for k in 23:                             # from under the cap, over the ears and down behind
		var a := lerpf(-0.30, PI + 0.30, k / 22.0)
		var out := Vector3(cos(a), 0, sin(a))
		var root := Vector3(0, 0.084, 0.0095) + out * Vector3(0.0465, 0, 0.0490)
		if absf(out.x) > 0.75 and out.z < 0.5:       # the ear stands there
			root += Vector3(0, 0, 0.010)
		var long := 0.050 + 0.007 * sin(k * 1.9) + 0.030 * maxf(0.0, sin(a))
		var curl := out.cross(Vector3.UP) * 0.003 * sin(k * 2.7)
		var mid := root + out * 0.0045 + Vector3(0, -long * 0.5, 0) + curl
		l.group(0.0022)
		l.rod(root, mid, 0.0060, 0.0066, 0.0)
		l.rod(mid, root + out * 0.0065 + Vector3(0, -long, 0) - curl, 0.0066, 0.0024, 0.003)
	for s: float in [-1.0, 1.0]:
		var up := 0.007 if s > 0.0 else -0.003          # moustaches, one up and one down
		for k in 2:
			var o := Vector3(0, -0.0042 * k, 0.0012 * k)
			l.group(0.0018)
			l.rod(Vector3(s * 0.0010, 0.0415, -0.0555) + o, Vector3(s * 0.0140, 0.0385, -0.0560) + o, 0.0034, 0.0046, 0.0)
			l.rod(Vector3(s * 0.0140, 0.0385, -0.0560) + o, Vector3(s * 0.0280, 0.0325 + up * 0.4, -0.0480) + o, 0.0046, 0.0042, 0.003)
			l.rod(Vector3(s * 0.0280, 0.0325 + up * 0.4, -0.0480) + o, Vector3(s * (0.0430 - k * 0.005), 0.0350 + up, -0.0400) + o, 0.0042, 0.0012, 0.003)
		up = 0.004 if s > 0.0 else 0.0          # eyebrows like two caterpillars that do not agree
		for k in 5:
			var u := k / 4.0
			var p := Vector3(s * lerpf(0.0050, 0.0340, u), 0.0820 + sin(u * PI) * 0.005 + up * u, lerpf(-0.0500, -0.0345, u * u))
			var way := Vector3(s * 0.011, 0.0045 - u * 0.007, -0.0030)
			l.group(0.0012)
			l.rod(p - way * 0.35, p + way * 0.3, 0.0030, 0.0036, 0.0)
			l.rod(p + way * 0.3, p + way * 1.0, 0.0036, 0.0011, 0.002)
	var from := _net(l, AABB(Vector3(-0.072, -0.128, -0.084), Vector3(0.144, 0.226, 0.164)), 0.0030, clay, func(p: Vector3) -> Color:
		return HAIR.darkened(0.05 + 0.05 * sin(p.x * 310.0 + p.y * 40.0) * sin(p.z * 190.0)).lerp(Color(0.72, 0.62, 0.48), 0.45 * smoothstep(-0.05, -0.115, p.y)), false)
	for i in range(from, clay.v.size()):
		var p := clay.v[i]
		var w := smoothstep(0.024, 0.004, p.y) * smoothstep(0.006, -0.012, p.z)
		_give(clay, i, [HEAD, 1.0 - w, BEARD, w])
		clay.v[i] = p + NECK

# ---- cap ----

## Red felt, a rolled brim pulled down over one ear, going up into a fold and over to a bobble: one tube to the end.
static func _cap(clay: Body.Clay) -> void:
	clay.kind = Body.FELT
	var from := clay.v.size()
	var rows := []
	for q: Array in [[Vector3(0, -0.004, 0), Vector3(0.0545, 0.0510, 0.0510), 0.0], [Vector3(0, 0.014, 0.001), Vector3(0.0560, 0.0530, 0.0530), 0.0], [Vector3(0.001, 0.034, 0.004), Vector3(0.0500, 0.0475, 0.0475), 0.0], [Vector3(0.003, 0.054, 0.011), Vector3(0.0375, 0.0365, 0.0365), 0.0], [Vector3(0.006, 0.070, 0.021), Vector3(0.0275, 0.0265, 0.0265), 0.25]]:
		rows.append([_on_cap(q[0]) + NECK, q[1], RED, HEAD, TIP, q[2]])
	var one := joint(0)
	var two := joint(1)
	rows.append([one + Vector3(0, 0.003, 0.003), Vector3.ONE * 0.0205, RED, HEAD, TIP, 0.75])
	rows.append([one + Vector3(0, 0.003, 0.018), Vector3.ONE * 0.0168, RED, TIP, TIP2, 0.0])
	rows.append([one + Vector3(0, -0.005, 0.031), Vector3.ONE * 0.0138, RED, TIP, TIP2, 0.3])
	rows.append([two + Vector3(0, -0.006, 0.006), Vector3.ONE * 0.0112, RED, TIP, TIP2, 0.8])
	rows.append([two + Vector3(0, -0.020, 0.011), Vector3.ONE * 0.0082, RED, TIP2, TIP2, 0.0])
	rows.append([two + Vector3(0, -0.036, 0.012), Vector3.ONE * 0.0048, RED, TIP2, TIP2, 0.0])
	clay.tube(rows, 32, Vector3.RIGHT, 5, func(a: float, u: float) -> float:
		return 1.0 + (0.030 * sin(a * 3.0 + u * 9.0) + 0.018 * sin(a * 5.0 - u * 26.0)) * smoothstep(0.08, 0.35, u) + 0.030 * sin(u * 95.0 + sin(a * 2.0)) * smoothstep(0.42, 0.55, u), 2.0, 2)
	clay.paint(from, func(p: Vector3, c: Color) -> Color:
		return c.lerp(Color(0.74, 0.27, 0.19), 0.22 * smoothstep(NECK.y + 0.10, NECK.y + 0.17, p.y)).darkened(0.05 + 0.05 * sin(p.x * 120.0) * sin(p.y * 140.0 + p.z * 60.0)))
	from = clay.v.size()
	_loop(clay, 56, 12, func(a: float) -> Array:
		return [_on_cap(Vector3(sin(a) * 0.0510, 0.0010 + 0.0016 * sin(a * 3.0), -cos(a) * 0.0545)) + NECK, 0.0082 + 0.0008 * sin(a * 5.0), 0.0104 + 0.0010 * sin(a * 4.0 + 1.0), RED.darkened(0.17 + 0.03 * sin(a * 9.0))])
	_weigh(clay, from, func(_p: Vector3) -> Array: return [HEAD, 1.0])
	# A patch, sewn on by somebody in a hurry.
	from = clay.v.size()
	var on := func(x: float, y: float, out: float) -> Vector3:          # x round from the front, y up the cap
		var h := lerpf(0.012, 0.042, y)
		var r := lerpf(0.0560, 0.0445, smoothstep(0.0, 1.15, y))
		var a := -0.80 + (x - 0.5) * 0.52
		return _on_cap(Vector3(sin(a) * (r + 0.0025 + out), h, 0.002 + 0.006 * y - cos(a) * (r + 0.0045 + out))) + NECK
	clay.kind = Body.TWILL
	var blue := Color(0.36, 0.41, 0.52)
	for j in 9:
		for k in 9:
			var x := k / 8.0
			var y := j / 8.0
			var edge := j % 8 == 0 or k % 8 == 0
			clay.point(on.call(x + 0.03 * sin(j * 1.1), y + 0.04 * sin(k * 0.9), -0.0010 if edge else 0.0026), blue.darkened(0.15) if edge else blue)
			if j > 0 and k > 0:
				var i := clay.v.size() - 1
				clay.quad(i - 9, i, i - 1, i - 10)
	clay.kind = Body.LINEN
	for q in 4:
		for k in 5:
			var u := (k + 0.5) / 5.0
			var at: Vector2 = [Vector2(u, 0.06), Vector2(0.94, u), Vector2(1.0 - u, 0.94), Vector2(0.06, 1.0 - u)][q]
			var into: Vector2 = [Vector2(0.05, 0.13), Vector2(-0.13, 0.05), Vector2(-0.05, -0.13), Vector2(0.13, -0.05)][q]
			var a: Vector3 = on.call(at.x - into.x * 0.7, at.y - into.y * 0.7, 0.0022)
			var b: Vector3 = on.call(at.x + into.x, at.y + into.y, 0.0034)
			clay.tube([[a, Vector3.ONE * 0.0009, THREAD.lightened(0.25)], [b, Vector3.ONE * 0.0009, THREAD.lightened(0.25)]], 5, Vector3.UP, 2)
	# A wren's feather stuck in the brim.
	clay.kind = Body.FELT
	var spine := func(u: float) -> Vector3: return NECK + _on_cap(Vector3(0.0555 + 0.012 * u + 0.010 * u * u, 0.002 + 0.078 * u, 0.010 + 0.030 * u * u))
	var many := 23
	var o := clay.v.size()
	for face: float in [1.0, -1.0]:
		for j in many:
			var u := j / (many - 1.0)
			var p: Vector3 = spine.call(u)
			var wide := 0.0125 * pow(sin(PI * clampf(0.10 + u * 0.88, 0.0, 1.0)), 0.6) * (0.91 if j % 2 else 1.0)
			var bar := Color(0.50, 0.31, 0.17) if j % 4 < 2 else Color(0.27, 0.16, 0.09)
			for k in 3:
				var d := Vector3(0.25, 0, 1.0).normalized() * (k - 1)
				clay.point(p + d * wide + Vector3(0, absf(k - 1.0) * wide * 0.5, 0) + Vector3(face * (0.0010 if k == 1 else 0.0002), 0, 0), bar.lightened(0.25) if k == 1 else bar)
				if j > 0 and k > 0:
					var i := clay.v.size() - 1
					if face > 0.0:
						clay.quad(i - 4, i - 3, i, i - 1)
					else:
						clay.quad(i - 4, i - 1, i, i - 3)
	if (clay.v[o + 3] - clay.v[o]).cross(clay.v[o + 1] - clay.v[o]).x < 0.0:
		clay.flip(clay.ix.size() - (many - 1) * 2 * 6 * 2)
	_weigh(clay, from, func(_p: Vector3) -> Array: return [HEAD, 1.0])
	from = clay.v.size()
	var mid := two + Vector3(0, -0.044, 0.012)
	clay.ball(mid, Vector3.ONE, HAIR.darkened(0.05), 36, 24)
	for i in range(from, clay.v.size()):
		var d := (clay.v[i] - mid).normalized()
		var tuft := sin(d.x * 17.0 + d.y * 5.0) * sin(d.y * 19.0 + d.z * 4.0) * sin(d.z * 18.0 + d.x * 6.0)
		clay.v[i] = mid + d * (0.0112 + 0.0024 * tuft)
		clay.n[i] = Vector3.ZERO if absf(d.y) < 0.98 else clay.n[i]
		clay.c[i] = HAIR.darkened(0.10 - 0.16 * tuft)
	_weigh(clay, from, func(_p: Vector3) -> Array: return [TIP2, 1.0])

# ---- eyes ----

static func _eye() -> ArrayMesh:
	var clay := Body.Clay.new()
	clay.kind = Body.GLAZE
	clay.ball(Vector3.ZERO, Vector3.ONE * 0.0094, Color.WHITE, 24, 24, 0, Basis(Vector3.RIGHT, -PI * 0.5))
	clay.paint(0, func(p: Vector3, _c: Color) -> Color:
		var a := acos(clampf(-p.normalized().z, -1.0, 1.0))
		if a < 0.24:
			return Color(0.03, 0.02, 0.02)
		if a < 0.56:
			return Color(0.40, 0.56, 0.46).lerp(Color(0.12, 0.2, 0.19), smoothstep(0.42, 0.56, a))
		return Color(0.93, 0.89, 0.82).lerp(Color(0.75, 0.5, 0.42), smoothstep(0.9, 1.6, a)))
	clay.ball(Vector3(0.0026, 0.0032, -0.0086), Vector3.ONE * 0.0011, Color(1, 1, 1), 6, 4)
	return clay.mesh(false, true)

## The upper half of a ball a little bigger than the eye; turned down, it shuts.
static func _lid() -> ArrayMesh:
	var clay := Body.Clay.new()
	var wide := 15
	var pts := PackedVector3Array()
	for i in 9:
		var a := lerpf(0.0, PI * 0.56, i / 8.0)            # from behind, over the top, to the edge
		for k in wide:
			var b := lerpf(-PI * 0.5, PI * 0.5, k / (wide - 1.0))
			pts.append(Vector3(sin(b), cos(b) * sin(a), -cos(b) * -cos(a)) * 0.0104)
	clay.sheet(pts, wide, SKIN.lerp(Color(0.72, 0.38, 0.29), 0.35), 0, true)
	for i in clay.v.size():
		clay.n[i] = clay.v[i].normalized()
	return clay.mesh(false, true)
