extends Node3D
## What you carry, in a drawstring pouch with its front cut away, or in a satchel once you own one.
## It is a show piece: bigger, nearer and better lit than it has any right to be.

const Shape := preload("res://scripts/shape.gd")
const Body := preload("res://scripts/body.gd")
const COPPER := Color(0.62, 0.37, 0.2)
const COUNT := ["no pence", "one penny", "two pence", "three pence", "four pence", "five pence", "six pence", "seven pence", "eight pence", "nine pence", "ten pence",
	"eleven pence", "twelve pence", "thirteen pence", "fourteen pence", "fifteen pence", "sixteen pence"]

var open := false
var pence := 15
var satchel := false
var rise := 0.0
var aim := Vector2(0, -0.12)
var pouch: Node3D
var bag: Node3D
var things: Array = []     # [node, name, home in the pouch, lift, home in the satchel, lean in each]
var coins: Array[Node3D] = []
var label: Label3D
var mat: ShaderMaterial

const HIDE := Color(0.45, 0.305, 0.195)
const SUEDE := Color(0.55, 0.415, 0.29)
const CUT := Color(0.74, 0.6, 0.43)
const THREAD := Color(0.78, 0.69, 0.51)
const BRASS := Color(0.66, 0.54, 0.31, 0.3)
const THICK := 0.0075

func _ready() -> void:
	mat = ShaderMaterial.new()
	mat.shader = load("res://scripts/prop.gdshader")
	pouch = _show(_pouch(), self)
	bag = _show(_bag(), self)
	_things()
	label = Shape.words(self, "", 0.038, Color(0.98, 0.94, 0.82), Vector3(0, 0.12, 0), true)
	label.outline_modulate = Color(0.1, 0.08, 0.06, 0.92)
	label.outline_size = 22
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 5
	label.outline_render_priority = 4
	visible = false

func _show(clay: Body.Clay, parent: Node3D) -> MeshInstance3D:
	var mi := clay.node(parent)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

# ---- the two bags ----

## Where the side of a bag is: `a` round it (a quarter turn is the front), `t` from the bottom to the lip.
static func pouch_at(a: float, t: float) -> Vector3:
	var q := _along(POUCH, t)
	var pleat := smoothstep(0.02, 0.125, q.y)
	var r := q.x * (1.0 + 0.15 * pleat * (0.68 * sin(a * 11.0) + 0.32 * sin(a * 17.0 + 1.0)) + 0.022 * sin(a * 3.0 + q.y * 16.0) * (1.0 - pleat))
	return Vector3(cos(a) * r, q.y + 0.007 * sin(a * 5.0 + 1.0) * smoothstep(0.16, 0.21, q.y), sin(a) * r * 0.72)

static func bag_at(a: float, t: float) -> Vector3:
	var q := _along(BAG, t)
	var c := cos(a)
	var s := sin(a)
	var sag := smoothstep(0.0, 0.11, q.y)
	var x := signf(c) * pow(absf(c), 0.42) * q.x * 0.245
	return Vector3(x, q.y - 0.016 * sag * (1.0 - x * x / 0.06) - 0.004 * sag * sin(x * 31.0), signf(s) * pow(absf(s), 0.42) * q.z * 0.078 * (1.0 + 0.05 * sin(x * 24.0 + q.y * 30.0)))

const POUCH := [Vector3(0.001, -0.168, 0), Vector3(0.07, -0.167, 0), Vector3(0.13, -0.148, 0), Vector3(0.168, -0.1, 0), Vector3(0.178, -0.042, 0), Vector3(0.164, 0.02, 0), Vector3(0.126, 0.076, 0),
	Vector3(0.076, 0.116, 0), Vector3(0.04, 0.138, 0), Vector3(0.036, 0.149, 0), Vector3(0.055, 0.17, 0), Vector3(0.085, 0.196, 0), Vector3(0.102, 0.21, 0)]
const BAG := [Vector3(0.001, -0.2, 0.001), Vector3(0.6, -0.202, 0.55), Vector3(0.9, -0.198, 0.86), Vector3(1.0, -0.172, 1.0), Vector3(1.02, -0.12, 1.06), Vector3(1.0, -0.05, 1.02), Vector3(0.985, 0.03, 0.93), Vector3(0.975, 0.105, 0.88)]

static func _along(line: Array, t: float) -> Vector3:
	var u := clampf(t, 0.0, 1.0) * (line.size() - 1)
	var i := mini(int(u), line.size() - 2)
	return (line[i] as Vector3).cubic_interpolate(line[i + 1], line[maxi(i - 1, 0)], line[mini(i + 2, line.size() - 1)], u - i)

static func _out(side: Callable, a: float, t: float) -> Vector3:
	var t0 := clampf(t, 0.02, 0.98)
	var u: Vector3 = side.call(a + 0.02, t0) - side.call(a - 0.02, t0)
	var v: Vector3 = side.call(a, t0 + 0.012) - side.call(a, t0 - 0.012)
	return v.cross(u).normalized()

## A skin of leather with a true thickness. Each row is [height, half-width of the opening cut in front].
static func _shell(clay: Body.Clay, side: Callable, rows: Array, seg: int, outer: Callable, inner: Callable) -> void:
	for face in 2:
		var from := clay.v.size()
		for i in rows.size():
			var t: float = rows[i][0]
			for k in seg + 1:
				var a: float = PI * 0.5 + rows[i][1] + (TAU - 2.0 * rows[i][1]) * k / seg
				var n := _out(side, a, t)
				var p: Vector3 = side.call(a, t)
				if t < 0.02:
					n = Vector3.DOWN
				clay.point(p - n * (THICK if face else 0.0), (inner if face else outer).call(p, a), 0, 0, 0.0, -n if face else n)
				if i > 0 and k > 0:
					var b := clay.v.size() - 1
					if face == 1:
						clay.quad(b - seg - 2, b - 1, b, b - seg - 1)
					else:
						clay.quad(b - seg - 2, b - seg - 1, b, b - 1)
		if face == 1:          # the cut edge, pale where the knife went through
			var gap := from - (rows.size() * (seg + 1))
			for i in rows.size() - 1:
				if rows[i][1] <= 0.0 and rows[i + 1][1] <= 0.0:
					continue
				for e: int in [0, seg]:
					var ids := [gap + i * (seg + 1) + e, from + i * (seg + 1) + e, from + (i + 1) * (seg + 1) + e, gap + (i + 1) * (seg + 1) + e]
					_edge(clay, ids, e == 0)
			var top := (rows.size() - 1) * (seg + 1)
			for k in seg:
				_edge(clay, [gap + top + k, from + top + k, from + top + k + 1, gap + top + k + 1], false)

static func _edge(clay: Body.Clay, ids: Array, turn_: bool) -> void:
	var o := clay.v.size()
	for i: int in ids:
		clay.point(clay.v[i], CUT)
	if turn_:
		clay.quad(o, o + 3, o + 2, o + 1)
	else:
		clay.quad(o, o + 1, o + 2, o + 3)

## The soft shade where a thing rests.
static func _under(p: Vector3, spots: Array) -> float:
	var d := 1.0
	for q: Vector3 in spots:
		d = minf(d, p.distance_to(q))
	return 0.42 * smoothstep(0.065, 0.015, d)

static func _mottle(p: Vector3) -> float:
	return clampf(sin(p.x * 60.0 + p.y * 31.0) * sin(p.y * 74.0 - p.x * 23.0) + 0.4 * sin(p.x * 170.0) * sin(p.y * 150.0), -1.0, 1.0)

## A square of soft leather gathered on a cord, with a window cut in its belly.
static func _pouch() -> Body.Clay:
	var clay := Body.Clay.new()
	var rows := []
	for t in [0.0, 0.05, 0.1, 0.14]:
		rows.append([t, 0.0])
	for i in 17:
		var f := lerpf(-PI * 0.5, PI * 0.5, i / 16.0)
		rows.append([lerpf(0.165, 0.545, 0.5 + 0.5 * sin(f)), maxf(0.0, cos(f)) * 1.12])
	for t in [0.57, 0.6, 0.64, 0.67, 0.7, 0.73, 0.76, 0.8, 0.85, 0.9, 0.95, 1.0]:
		rows.append([t, 0.0])
	var outer := func(p: Vector3, a: float) -> Color:
		var pleat := smoothstep(-0.03, 0.1, p.y)
		return HIDE.darkened(0.12 * pleat * (0.5 - 0.5 * sin(a * 11.0)) + 0.06 * _mottle(p)).lightened(0.04 * _mottle(p * 0.7))
	var inner := func(p: Vector3, a: float) -> Color:
		return SUEDE.darkened(_under(p, [Vector3(-0.022, -0.15, 0.034), Vector3(0.082, -0.128, -0.02), Vector3(-0.094, -0.135, -0.015), Vector3(-0.03, -0.095, -0.085), Vector3(0.026, -0.02, -0.085)])).darkened(0.3 * smoothstep(-0.03, -0.17, p.y) + 0.12 * smoothstep(0.04, 0.13, p.y) + 0.05 * sin(a * 11.0) * smoothstep(-0.02, 0.1, p.y) + 0.05 * _mottle(p))
	_shell(clay, pouch_at, rows, 72, outer, inner)
	# The cord goes twice round the neck, is knotted in front, and runs out to either hand.
	var cord := Color(0.7, 0.605, 0.43)
	var wound := []
	for i in 37:
		var a := PI * 0.5 + TAU * i / 18.0
		wound.append([Vector3(cos(a) * 0.043, 0.139 + 0.009 * i / 36.0, sin(a) * 0.033), Vector3.ONE * 0.0047, cord.darkened(0.12 * (i % 2))])
	clay.tube(wound, 6, Vector3.UP)
	clay.ball(Vector3(0, 0.143, 0.037), Vector3(0.0115, 0.0095, 0.0085), cord, 8, 6)
	for s in [-1.0, 1.0]:
		var run := []
		for q in CORD:
			run.append([Vector3(s * q.x, q.y, q.z), Vector3.ONE * 0.0042, cord])
		clay.tube(run, 6, Vector3.UP, 3)
		var tip: Vector3 = CORD[-1]
		clay.ball(Vector3(s * tip.x, tip.y, tip.z), Vector3(0.0075, 0.009, 0.0075), cord.darkened(0.1), 7, 5)
		clay.tube([[Vector3(s * tip.x, tip.y - 0.004, tip.z), Vector3.ONE * 0.005, cord.darkened(0.1)], [Vector3(s * tip.x, tip.y - 0.028, tip.z), Vector3.ONE * 0.008, cord.darkened(0.25)]], 6, Vector3.BACK)
	return clay

const CORD := [Vector3(0.004, 0.143, 0.042), Vector3(0.05, 0.138, 0.05), Vector3(0.1, 0.143, 0.045), Vector3(0.15, 0.16, 0.03), Vector3(0.178, 0.158, 0.022), Vector3(0.192, 0.13, 0.022), Vector3(0.194, 0.085, 0.024)]

## A saddler's satchel, lid thrown up and the front panel cut out down to a low lip.
static func _bag() -> Body.Clay:
	var clay := Body.Clay.new()
	var rows := []
	for t in [0.0, 0.14, 0.24, 0.32, 0.38, 0.43]:
		rows.append([t, 0.0])
	for i in 18:
		var s := pow(i / 17.0, 1.6)
		rows.append([lerpf(0.46, 1.0, s), 0.9 * pow(1.0 - pow(1.0 - minf(1.0, s * 2.2), 3.0), 0.36)])
	var outer := func(p: Vector3, _a: float) -> Color: return HIDE.darkened(0.07 * _mottle(p) + 0.06).lightened(0.05 * smoothstep(-0.1, -0.19, p.y))
	var inner := func(p: Vector3, _a: float) -> Color: return SUEDE.darkened(_under(p, [Vector3(-0.128, -0.19, 0.026), Vector3(-0.012, -0.19, 0.0), Vector3(-0.175, -0.19, -0.03)])).darkened(0.26 * smoothstep(-0.05, -0.2, p.y) + 0.1 * smoothstep(0.17, 0.24, absf(p.x)) + 0.05 * _mottle(p))
	_shell(clay, bag_at, rows, 60, outer, inner)
	# Saddle stitching round the opening, a finger's breadth in.
	for i in range(8, rows.size()):
		for e in [-1.0, 1.0]:
			for half in 2:
				var j := i - 0.5 * half
				var r0: Array = rows[int(j)]
				var r1: Array = rows[mini(int(j) + 1, rows.size() - 1)]
				var t := lerpf(r0[0], r1[0], j - int(j))
				var w := lerpf(r0[1], r1[1], j - int(j)) + 0.09
				_stitch(clay, bag_at, PI * 0.5 + e * w, t, clay.v.size() % 2 == 0)
	for i in 15:
		var x := lerpf(-0.62, 0.62, i / 14.0)
		if absf(x) > 0.12:
			_stitch(clay, bag_at, PI * 0.5 + x, 0.405, true)
	# The lid, leaning back, its soft side to you, with the strap that ties it down.
	var lid := [Vector3(1.0, 0.062, -0.068), Vector3(1.0, 0.112, -0.079), Vector3(1.0, 0.16, -0.088), Vector3(1.0, 0.202, -0.082), Vector3(0.985, 0.236, -0.064), Vector3(0.94, 0.258, -0.04), Vector3(0.84, 0.268, -0.02)]
	for face in 2:
		var pts := PackedVector3Array()
		for q: Vector3 in lid:
			for k in 17:
				var x := lerpf(-1.0, 1.0, k / 16.0)
				pts.append(Vector3(x * 0.236 * q.x, q.y + 0.006 * sin(x * 5.0 + 1.0) - 0.012 * x * x * (q.y - 0.062) * 7.0, q.z + (0.0 if face else -THICK) + 0.004 * sin(x * 8.0)))
		var from := clay.sheet(pts, 17, SUEDE if face == 0 else HIDE)
		if face == 0:
			clay.flip(clay.ix.size() - 16 * 6 * 6)
		clay.paint(from, func(p: Vector3, c: Color) -> Color: return c.darkened(0.06 * _mottle(p) + 0.16 * smoothstep(0.14, 0.08, p.y)))
	var brim := []
	for i in 25:           # the lid's cut edge
		var u := i / 24.0
		var x := lerpf(-1.0, 1.0, clampf((u - 0.25) * 2.0, 0.0, 1.0))
		var up := minf(1.0, minf(u, 1.0 - u) * 4.0)
		var q := _along(lid, up)
		brim.append([Vector3(x * 0.236 * q.x, q.y + 0.006 * sin(x * 5.0 + 1.0) - 0.012 * x * x * (q.y - 0.062) * 7.0, q.z - THICK * 0.5 + 0.004 * sin(x * 8.0)), Vector3.ONE * 0.0052, CUT])
	clay.tube(brim, 6, Vector3.BACK)
	for i in 27:
		var x := lerpf(-0.2, 0.2, i / 26.0)
		clay.block(Vector3(x, 0.2475 + 0.006 * sin(x * 21.0 + 1.0) - x * x * 0.28, -0.0485 + 0.004 * sin(x * 34.0)), Vector3(0.0085, 0.0022, 0.0022), THREAD, 0, Basis(Vector3.BACK, 0.25))
	_ribbon(clay, [Vector3(0, 0.215, -0.068), Vector3(0, 0.25, -0.036), Vector3(0, 0.262, 0.0), Vector3(0.002, 0.24, 0.02), Vector3(0.004, 0.205, 0.022)], 0.0155, HIDE.darkened(0.1), Vector3.RIGHT)
	for i in 3:
		clay.ball(Vector3(0.004, 0.209 + i * 0.013, 0.0265 - i * 0.0004), Vector3(0.0022, 0.0022, 0.001), Color(0.2, 0.15, 0.11), 6, 3)
	# A brass buckle on the lip, waiting for it.
	var lip := bag_at(PI * 0.5, 0.42)
	_ribbon(clay, [lip + Vector3(0, -0.022, 0.0), lip + Vector3(0, -0.008, 0.005), lip + Vector3(0, 0.006, 0.005)], 0.0145, HIDE.darkened(0.12), Vector3.RIGHT)
	var frame := []
	for q in [Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(1, -1), Vector2(0, -1), Vector2(-1, -1), Vector2(-1, 0)]:
		frame.append([lip + Vector3(q.x * 0.0215, 0.004 + q.y * 0.0165, 0.0095), Vector3.ONE * 0.0031, BRASS])
	clay.tube(frame, 6, Vector3.BACK)
	clay.tube([[lip + Vector3(0, -0.012, 0.0095), Vector3.ONE * 0.0022, BRASS], [lip + Vector3(0, 0.022, 0.0135), Vector3.ONE * 0.0016, BRASS]], 5, Vector3.BACK)
	# The shoulder strap, and the rings it hangs from.
	for s in [-1.0, 1.0]:
		_ribbon(clay, [Vector3(s * 0.243, 0.03, -0.01), Vector3(s * 0.249, 0.085, -0.01), Vector3(s * 0.262, 0.15, -0.015), Vector3(s * 0.29, 0.27, -0.03), Vector3(s * 0.3, 0.42, -0.05), Vector3(s * 0.28, 0.7, -0.1)], 0.019, HIDE.lightened(0.03), Vector3.BACK)
		var ring := []
		for i in 11:
			var a := TAU * i / 10.0
			ring.append([Vector3(s * 0.253, 0.098, -0.01) + Vector3(s * 0.004 * sin(a), 0.013 * sin(a), 0.023 * cos(a)), Vector3.ONE * 0.0028, BRASS])
		clay.tube(ring, 5, Vector3.RIGHT)
	# A pocket sewn to the back wall, for the long things.
	var patch := PackedVector3Array()
	for i in 5:
		for k in 11:
			var u := k / 10.0
			var bulge := sin(u * PI) * (0.4 + 0.6 * i / 4.0)
			patch.append(Vector3(lerpf(0.062, 0.202, u), lerpf(-0.178, -0.055, i / 4.0) - 0.007 * sin(u * PI) * (i / 4.0), -0.062 + 0.031 * bulge))
	var from := clay.sheet(patch, 11, SUEDE.lightened(0.04), 0, true)
	clay.paint(from, func(p: Vector3, c: Color) -> Color: return c.darkened(0.2 * smoothstep(-0.12, -0.19, p.y) + 0.05 * _mottle(p)))
	var mouth := []
	for k in 11:
		mouth.append([patch[44 + k], Vector3.ONE * 0.0034, CUT])
	clay.tube(mouth, 5, Vector3.BACK)
	for i in 9:
		for x in [0.066, 0.198]:
			clay.block(Vector3(x, -0.168 + i * 0.0125, -0.0555), Vector3(0.0022, 0.0075, 0.002), THREAD)
	return clay

## The same satchel shut, for hanging up: it takes the light of the world, not its own. `n` is the middle of the
## bag, and `hook` is what its strap hangs from, both in metres.
static func hang(n: Node3D, hook := Vector3(0, 0.66, -0.12), size := 0.76) -> void:
	var clay := Body.Clay.new()
	var rows := []
	for i in 15:
		rows.append([i / 14.0, 0.0])
	var skin := func(p: Vector3, _a: float) -> Color: return HIDE.darkened(0.07 * _mottle(p) + 0.1 + 0.12 * smoothstep(-0.12, -0.2, p.y))
	_shell(clay, bag_at, rows, 48, skin, skin)
	# The lid comes over from the back and down the front, and lies a little proud of it.
	var lid := [Vector3(0.95, 0.04, -0.077), Vector3(0.99, 0.09, -0.074), Vector3(1.03, 0.126, -0.05), Vector3(1.05, 0.137, 0.0), Vector3(1.05, 0.127, 0.055), Vector3(1.02, 0.08, 0.088),
		Vector3(1.02, 0.02, 0.097), Vector3(1.0, -0.035, 0.1), Vector3(0.95, -0.07, 0.1), Vector3(0.84, -0.093, 0.099)]
	var over := func(x: float, t: float) -> Vector3:
		var q := _along(lid, t)
		return Vector3(x * 0.243 * q.x, q.y - 0.007 * sin(x * 2.2 + 0.4) * smoothstep(0.05, 0.12, q.y) - 0.014 * (1.0 - x * x) * smoothstep(0.7, 1.0, t), q.z - 0.02 * pow(absf(x), 6.0) * smoothstep(0.0, 0.09, q.z))
	var pts := PackedVector3Array()
	for i in 19:
		for k in 17:
			pts.append(over.call(k / 8.0 - 1.0, i / 18.0))
	var from := clay.sheet(pts, 17, HIDE, 0, true)
	clay.paint(from, func(p: Vector3, c: Color) -> Color: return c.lightened(0.05 * _mottle(p * 0.8) + 0.07 * smoothstep(0.08, 0.13, p.y)))
	var brim := []
	for i in 41:
		var u := i / 40.0
		brim.append([over.call(clampf((u - 0.3) * 5.0 - 1.0, -1.0, 1.0), minf(1.0, minf(u, 1.0 - u) / 0.3)), Vector3.ONE * 0.0042, CUT.darkened(0.25)])
	clay.tube(brim, 6, Vector3.BACK)
	for i in 23:
		var x := lerpf(-0.86, 0.86, i / 22.0)
		var p: Vector3 = over.call(x, 0.945)
		if absf(x) > 0.1:
			clay.block(p + Vector3(0, 0, 0.002), Vector3(0.0085, 0.0026, 0.003), THREAD, 0, Basis(Vector3.BACK, 0.12 * x))
	# The strap that ties it down, through a brass buckle.
	_ribbon(clay, [Vector3(0, 0.01, 0.099), Vector3(0, -0.04, 0.104), Vector3(0, -0.09, 0.106), Vector3(0.001, -0.15, 0.1)], 0.0155, HIDE.darkened(0.28), Vector3.RIGHT)
	var frame := []
	for q in [Vector2(-1, -1), Vector2(-1, 0), Vector2(-1, 1), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(1, -1), Vector2(0, -1), Vector2(-1, -1), Vector2(-1, 0)]:
		frame.append([Vector3(q.x * 0.0225, -0.118 + q.y * 0.0175, 0.108), Vector3.ONE * 0.0034, Color(BRASS, 1.0)])
	clay.tube(frame, 6, Vector3.BACK)
	clay.tube([[Vector3(0, -0.135, 0.109), Vector3.ONE * 0.0024, Color(BRASS, 1.0)], [Vector3(0, -0.1, 0.11), Vector3.ONE * 0.0018, Color(BRASS, 1.0)]], 5, Vector3.BACK)
	# The shoulder strap, doubled over the hook.
	var top := hook / size
	for s in [-1.0, 1.0]:
		_ribbon(clay, [Vector3(s * 0.245, -0.04, -0.01), Vector3(s * 0.253, 0.05, -0.01), Vector3(s * 0.25, 0.12, -0.012), Vector3(s * 0.2, 0.3, lerpf(-0.012, top.z, 0.25)),
			Vector3(s * 0.085, top.y * 0.8, lerpf(-0.012, top.z, 0.75)), Vector3(s * 0.012, top.y - 0.012, top.z), Vector3(0, top.y, top.z)], 0.019, HIDE.darkened(0.12), Vector3.BACK)
		clay.ball(Vector3(s * 0.257, 0.02, -0.01), Vector3(0.004, 0.007, 0.007), Color(BRASS, 1.0), 7, 4)
	var mi := clay.node(n)
	mi.scale = Vector3.ONE * size

static func _stitch(clay: Body.Clay, side: Callable, a: float, t: float, level: bool) -> void:
	var p: Vector3 = side.call(a, t)
	var n := _out(side, a, t)
	var d: Vector3 = (side.call(a + 0.03, t) - p) if level else (side.call(a, minf(t + 0.02, 1.0)) - side.call(a, t - 0.02))
	clay.block(p + n * 0.0006, Vector3(0.0082, 0.0023, 0.0022), THREAD, 0, Basis(d.normalized(), n.cross(d.normalized()), n) if d.length() > 0.0001 else Basis())

## A strap: a flat band of leather through some points.
static func _ribbon(clay: Body.Clay, pts: Array, half: float, col: Color, across: Vector3) -> void:
	var rows := []
	for p: Vector3 in pts:
		rows.append([p, Vector3(0.0022, half, half), col])
	var from := clay.v.size()
	clay.tube(rows, 12, across, 3, Callable(), 5.0)
	clay.paint(from, func(p: Vector3, c: Color) -> Color: return c.darkened(0.06 * _mottle(p * 1.7)))

# ---- what is in them ----

func _thing(name_: String, clay: Body.Clay, in_pouch: Vector3, in_bag: Vector3, lean: Array) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	if clay:
		_show(clay, n)
	things.append([n, name_, in_pouch, 0.0, in_bag, lean])
	return n

func _things() -> void:
	# Fifteen pence in a slumped heap: the lowest lie nearly flat, the rest lean on them.
	var purse := _thing("", null, Vector3(-0.022, -0.146, 0.034), Vector3(-0.128, -0.182, 0.026), [Vector3.ZERO, Vector3.ZERO])
	for k in 16:
		var row := 0 if k < 7 else 1 if k < 12 else 2
		var i: int = k - [0, 7, 12][row]
		var many: int = [7, 5, 4][row]
		var a := TAU * i / many + row * 0.6
		var r: float = [0.031, 0.02, 0.009][row] * (1.0 if i or row else 0.15)
		var copper := COPPER.lightened((k * 7 % 5) * 0.05)
		var clay := Body.Clay.new()
		clay.tube([[Vector3(0, -0.0016, 0), Vector3.ONE * 0.0136, copper], [Vector3(0, -0.0011, 0), Vector3.ONE * 0.0148, copper], [Vector3(0, 0.0011, 0), Vector3.ONE * 0.0148, copper.lightened(0.1)], [Vector3(0, 0.0016, 0), Vector3.ONE * 0.0136, copper.lightened(0.12)], [Vector3(0, 0.0012, 0), Vector3.ONE * 0.011, copper]], 11, Vector3.BACK)
		for i2 in clay.c.size():
			clay.c[i2].a = 0.25
		var coin := _show(clay, purse)
		coin.position = Vector3(cos(a) * r * 1.35, row * 0.0088 + 0.003 + (k * 5 % 3) * 0.0016, sin(a) * r * 0.75)
		coin.rotation = Vector3(0.62 + sin(k * 2.1) * 0.25 + row * 0.12, k * 1.3, cos(k * 1.7) * 0.3)
		coins.append(coin)

	var knife := Body.Clay.new()       # a horn handle, brass ends, the blade half worn away
	var horn := Color(0.36, 0.26, 0.19, 0.7)
	knife.tube([[Vector3(-0.052, 0.002, 0), Vector3(0.0045, 0.006, 0.006), BRASS], [Vector3(-0.045, 0.0012, 0), Vector3(0.0068, 0.0095, 0.0095), BRASS], [Vector3(-0.044, 0.001, 0), Vector3(0.0068, 0.0095, 0.0095), horn], [Vector3(-0.02, -0.001, 0), Vector3(0.007, 0.0088, 0.0088), horn.lightened(0.08)], [Vector3(0.008, 0.0, 0), Vector3(0.0065, 0.0088, 0.0088), horn], [Vector3(0.009, 0.0, 0), Vector3(0.0067, 0.009, 0.009), BRASS], [Vector3(0.018, 0.0, 0), Vector3(0.0062, 0.0086, 0.0086), BRASS]], 10, Vector3.UP, 1, Callable(), 2.6)
	var steel := Color(0.6, 0.61, 0.61, 0.35)
	for s in [-1.0, 1.0]:
		var ix0 := knife.ix.size()
		knife.sheet(PackedVector3Array([Vector3(0.015, 0.0075, s * 0.0013), Vector3(0.015, -0.001, s * 0.0013), Vector3(0.015, -0.0075, 0), Vector3(0.045, 0.0078, s * 0.0012), Vector3(0.045, -0.001, s * 0.0012), Vector3(0.045, -0.0074, 0),
			Vector3(0.066, 0.006, s * 0.001), Vector3(0.066, -0.0005, s * 0.001), Vector3(0.066, -0.005, 0), Vector3(0.08, 0.0005, 0), Vector3(0.08, 0.0, 0), Vector3(0.08, -0.0005, 0)]), 3, steel)
		if s > 0.0:
			knife.flip(ix0)
	for x in [-0.03, -0.006]:
		knife.ball(Vector3(x, 0, 0.0068), Vector3(0.002, 0.002, 0.0009), BRASS, 6, 3)
	_thing("a clasp knife, good Sheffield iron", knife, Vector3(-0.036, -0.066, -0.066), Vector3(0.105, -0.06, -0.047), [Vector3(-0.2, 0.0, 1.98), Vector3(-0.06, 0, 1.45)])

	var bread := Body.Clay.new()       # the end of a round loaf: crust, and a torn white face
	var crust := Color(0.56, 0.38, 0.21)
	var dough := func(a: float, t: float) -> float: return 1.0 + 0.035 * sin(a * 3.0 + t * 5.0) + 0.02 * sin(a * 7.0 + t * 11.0)
	bread.tube([[Vector3(0.056, 0.002, 0), Vector3(0.008, 0.008, 0.006), crust.darkened(0.1)], [Vector3(0.052, 0.002, 0), Vector3(0.022, 0.022, 0.017), crust.darkened(0.1)], [Vector3(0.036, 0.002, 0), Vector3(0.036, 0.036, 0.028), crust], [Vector3(0.008, 0.002, 0), Vector3(0.043, 0.045, 0.033), crust.lightened(0.05)], [Vector3(-0.026, 0.001, 0), Vector3(0.0435, 0.046, 0.034), crust.lightened(0.09)], [Vector3(-0.03, 0.001, 0), Vector3(0.041, 0.0435, 0.032), crust.lightened(0.2)]], 18, Vector3.UP, 1, dough, 2.0, 1)
	var crumb := bread.v.size()
	bread.tube([[Vector3(-0.03, 0.001, 0), Vector3(0.041, 0.0435, 0.032), Color(0.72, 0.62, 0.45)], [Vector3(-0.034, 0.001, 0), Vector3(0.03, 0.032, 0.023), Color(0.76, 0.67, 0.5)], [Vector3(-0.03, 0.001, 0), Vector3(0.018, 0.018, 0.014), Color(0.73, 0.63, 0.46)], [Vector3(-0.035, 0.001, 0), Vector3(0.006, 0.006, 0.005), Color(0.77, 0.68, 0.5)]], 18, Vector3.UP, 1, dough, 2.0, 2)
	for i in range(crumb, bread.v.size()):
		if i % 5 == 2 or i % 7 == 3:
			bread.c[i] = bread.c[i].darkened(0.13)
	for i in 3:        # the baker's cuts
		bread.tube([[Vector3(-0.012 + i * 0.02, 0.0435 - i * i * 0.0025, -0.012), Vector3(0.0035, 0.0018, 0.0018), CUT], [Vector3(-0.008 + i * 0.02, 0.0475 - i * i * 0.0025, 0.004), Vector3(0.0045, 0.002, 0.002), CUT], [Vector3(-0.004 + i * 0.02, 0.0435 - i * i * 0.0025, 0.018), Vector3(0.0035, 0.0018, 0.0018), CUT]], 6, Vector3.UP, 2)
	_thing("the heel of this morning’s loaf", bread, Vector3(0.082, -0.098, -0.004), Vector3(-0.012, -0.148, 0.0), [Vector3(0.12, 0.5, 0.28), Vector3(0.1, 0.45, 0.06)])

	var twine := Body.Clay.new()       # a ball, wound every way
	var hemp := Color(0.64, 0.535, 0.36)
	twine.ball(Vector3.ZERO, Vector3.ONE * 0.0268, hemp.darkened(0.2), 12, 8)
	for w in 7:
		var tilt := Basis(Vector3.UP, w * 1.1) * Basis(Vector3.RIGHT, 0.5 + w * 0.67)
		var loops := []
		for i in 28:
			var a := TAU * i / 9.0
			loops.append([tilt * (Vector3(cos(a), 0, sin(a)) * 0.0272 + Vector3.UP * (i / 27.0 - 0.5) * 0.013), Vector3.ONE * 0.0023, hemp.darkened(0.06 * (w % 3))])
		twine.tube(loops, 4, tilt * Vector3.UP, 1, Callable(), 2.0, 0)
	twine.tube([[Vector3(0.022, -0.012, 0.014), Vector3.ONE * 0.0021, hemp], [Vector3(0.033, -0.024, 0.02), Vector3.ONE * 0.0021, hemp], [Vector3(0.046, -0.027, 0.022), Vector3.ONE * 0.0021, hemp], [Vector3(0.054, -0.024, 0.02), Vector3.ONE * 0.0018, hemp]], 5, Vector3.UP, 2)
	_thing("twine, for binding small stuff into a bunch", twine, Vector3(-0.094, -0.113, 0.0), Vector3(-0.175, -0.163, -0.026), [Vector3.ZERO, Vector3.ZERO])

	var stick := Body.Clay.new()       # split hazel, bark on the back, eleven notches
	var pale := Color(0.7, 0.58, 0.39)
	stick.tube([[Vector3(-0.072, 0, 0), Vector3(0.0062, 0.0074, 0.0074), pale.lightened(0.1)], [Vector3(-0.02, 0.0012, 0), Vector3(0.0064, 0.0078, 0.0078), pale], [Vector3(0.03, -0.0006, 0), Vector3(0.006, 0.0074, 0.0074), pale], [Vector3(0.072, 0.0006, 0), Vector3(0.0058, 0.0066, 0.0066), pale.lightened(0.05)]], 10, Vector3.UP, 1, Callable(), 3.4)
	stick.paint(0, func(p: Vector3, c: Color) -> Color: return Color(0.42, 0.32, 0.23) if p.z < -0.004 else c)
	for i in 11:
		stick.block(Vector3(-0.055 + i * 0.0105, 0.0042, 0.0052), Vector3(0.0024, 0.0082, 0.0032), Color(0.3, 0.215, 0.14), 0, Basis(Vector3.BACK, 0.12))
	_thing("a tally stick, eleven days cut", stick, Vector3(0.026, -0.022, -0.052), Vector3(0.16, -0.06, -0.045), [Vector3(-0.32, 0.0, -1.02 + PI), Vector3(-0.07, 0, 1.72)])

## How the purse is named: in pence while there are few, then in shillings.
static func spoken(n: int) -> String:
	if n < COUNT.size():
		return COUNT[n]
	if n < 24:
		return _number(n) + " pence"
	var s := n / 12
	var d := n % 12
	var out := _number(s) + " shillings"
	if d == 0:
		return out
	return out + " and " + COUNT[d]

static func _number(n: int) -> String:
	const UNITS := ["", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten", "eleven", "twelve", "thirteen", "fourteen", "fifteen", "sixteen", "seventeen", "eighteen", "nineteen"]
	const TENS := ["", "", "twenty", "thirty", "forty", "fifty", "sixty", "seventy", "eighty", "ninety"]
	if n < 20:
		return UNITS[n]
	if n < 100:
		return TENS[n / 10] + ("" if n % 10 == 0 else "-" + UNITS[n % 10])
	return str(n)

func buy(cost: int) -> bool:
	if pence < cost:
		return false
	pence -= cost
	return true

func point(by: Vector2) -> void:
	aim = (aim + by).clamp(Vector2(-0.22, -0.17), Vector2(0.22, 0.12))

func home(i: int) -> Vector3:
	return things[i][4] if satchel else things[i][2]

func nearest() -> int:
	var best := 0
	for i in things.size():
		var h := home(i)
		var b := home(best)
		if Vector2(h.x, h.y).distance_to(aim) < Vector2(b.x, b.y).distance_to(aim):
			best = i
	return best

func step(dt: float) -> void:
	rise = move_toward(rise, 1.0 if open else 0.0, dt * 4.0)
	visible = rise > 0.01
	if not visible:
		return
	pouch.visible = not satchel
	bag.visible = satchel
	var t := ease(rise, 0.4)
	# Near, large, and tipped so that you look down a little into it.
	position = Vector3(0, lerpf(-0.65, -0.05 if not satchel else -0.04, t), -0.53 if not satchel else -0.57)
	rotation.x = lerpf(0.9, 0.36 if not satchel else 0.34, t)
	scale = Vector3.ONE * (1.13 if not satchel else 1.12)
	# Its own light, eased down a little when the day is dim so that it does not glow.
	var air := get_viewport().world_3d.environment if is_inside_tree() else null
	mat.set_shader_parameter("day", lerpf(0.66, 1.0, smoothstep(0.2, 0.55, air.ambient_light_energy)) if air else 1.0)
	for i in coins.size():
		coins[i].visible = i < pence
	things[0][1] = spoken(pence)
	var n := nearest()
	for i in things.size():
		var it: Array = things[i]
		it[3] = lerpf(it[3], 1.0 if i == n and rise > 0.9 else 0.0, 1.0 - exp(-dt * 12.0))
		it[0].position = home(i) + Vector3(0, 0.038, 0.05) * it[3]
		it[0].rotation = it[5][1 if satchel else 0]
		it[0].scale = Vector3.ONE * (1.0 + it[3] * 0.2)
	label.text = things[n][1]
	label.position = transform.affine_inverse() * Vector3(0, -0.293, -0.5)      # always clear below the bag
	label.scale = Vector3.ONE / scale.x
	label.modulate.a = things[n][3]
	label.outline_modulate.a = things[n][3] * 0.92
