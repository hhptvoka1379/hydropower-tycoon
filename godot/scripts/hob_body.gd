extends Node3D
## Hob, knee high, in a red cap. Made once, in parts that turn on their joints; hob.gd says what he does.
## Metres, his feet at the origin, facing -Z.

const Body := preload("res://scripts/body.gd")

const SKIN := Color(0.70, 0.47, 0.36)
const RED := Color(0.54, 0.12, 0.09)
const COAT := Color(0.31, 0.29, 0.19)
const HOSE := Color(0.52, 0.45, 0.33)
const BOOT := Color(0.27, 0.17, 0.10)
const BEARD := Color(0.83, 0.79, 0.70)
const BRASS := Color(0.75, 0.58, 0.25)
const HIP := Vector3(0.036, 0.165, 0.004)
const KNEE := 0.062          # thigh, then shin with the boot
const SHOULDER := Vector3(0.064, 0.288, 0.0)
const UPPER := 0.066
const NECK := Vector3(0, 0.302, -0.004)
const EYE := Vector3(0.0185, 0.0665, -0.0395)

static var _made := {}       # name -> mesh: slow enough to do on a thread, and only once

var trunk: Node3D
var head: Node3D
var beard: Node3D
var tip: Node3D              # the end of his cap, which has ideas of its own
var tip2: Node3D
var lids: Array[Node3D] = []
var eyes: Array[Node3D] = []
var legs: Array = []         # [hip, knee] left, right
var arms: Array = []         # [shoulder, elbow]
var work: int = -1
var ready_ := false

# How he is just now; hob.gd sets these, and `move` brings the joints to them.
var run := 0.0               # 0 standing, 1 running flat out
var stride := 0.0
var point := 0.0             # how far his arm is out
var aim := Vector3.FORWARD   # which way, in his own measure
var glance := Vector2.ZERO   # his head: round, up
var gab := 0.0               # talking
var crouch := 0.0
var t := 0.0
var flop := Vector2.ZERO     # the cap's end, trailing
var flop_v := Vector2.ZERO
var blink := 2.0
var was_at := Vector3.ZERO

func _ready() -> void:
	if _made.is_empty():
		work = WorkerThreadPool.add_task(_sculpt)
	set_process(true)

func _exit_tree() -> void:
	if work >= 0:
		WorkerThreadPool.wait_for_task_completion(work)
		work = -1

## Wait for him if you must have him now.
func hurry() -> void:
	if ready_:
		return
	if work >= 0:
		WorkerThreadPool.wait_for_task_completion(work)
		work = -1
	_put_together()

func _process(_dt: float) -> void:
	if not ready_ and (work < 0 or WorkerThreadPool.is_task_completed(work)):
		hurry()
		set_process(false)

# ---- clay ----

static func _sculpt() -> void:
	var made := {}
	made.trunk = _trunk()
	made.head = _head()
	made.beard = _beard()
	made.eye = _eye()
	made.lid = _lid()
	made.tip = _tip(0)
	made.tip2 = _tip(1)
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		made["thigh%d" % i] = _thigh()
		made["shin%d" % i] = _shin(s)
		made["upper%d" % i] = _upper()
		made["fore%d" % i] = _fore(s, i == 1)
	_made = made

static func _speck(p: Vector3, how: float) -> float:
	var h := sin(p.x * 911.0 + p.y * 377.0) * cos(p.z * 743.0 - p.y * 521.0)
	return 1.0 + h * how

static func _net(l: Body.Lump, box: AABB, cell: float, clay: Body.Clay, colour: Callable) -> void:
	l.ready()
	var got: Array = l.net(box, cell)
	var from := clay.v.size()
	for p: Vector3 in got[0]:
		clay.point(p, colour.call(p), 0, 0, 0.0, l.lean(p))
	for i: int in got[1]:
		clay.ix.append(from + i)

static func _head() -> ArrayMesh:
	var clay := Body.Clay.new()
	var l := Body.Lump.new()
	l.egg(Vector3(0, 0.066, 0.007), Vector3(0.046, 0.05, 0.05), 0.0)
	l.egg(Vector3(0, 0.03, -0.012), Vector3(0.037, 0.026, 0.036), 0.022)
	l.rod(Vector3(0, 0.02, 0.008), Vector3(0, -0.02, 0.006), 0.024, 0.026, 0.012)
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
	var colour := func(p: Vector3) -> Color:
		var c := SKIN
		var red := exp(-p.distance_squared_to(Vector3(0, 0.0525, -0.074)) / 0.00022) * 0.75
		red = maxf(red, exp(-Vector3(absf(p.x), p.y, p.z).distance_squared_to(Vector3(0.028, 0.046, -0.044)) / 0.00016) * 0.6)
		red = maxf(red, exp(-Vector3(absf(p.x), p.y, p.z).distance_squared_to(Vector3(0.062, 0.085, 0.01)) / 0.0003) * 0.6)
		c = c.lerp(Color(0.70, 0.27, 0.19), red)
		var deep := exp(-Vector3(absf(p.x), p.y, p.z).distance_squared_to(Vector3(0.0185, 0.0625, -0.044)) / 0.0001)
		c = c.lerp(Color(0.45, 0.25, 0.2), deep * 0.6)
		if absf(p.y - 0.0315) < 0.0032 and absf(p.x) < 0.015 and p.z < -0.034 and p.z > -0.0465:
			c = Color(0.24, 0.08, 0.06)
		return c * _speck(p, 0.05)
	_net(l, AABB(Vector3(-0.076, -0.03, -0.086), Vector3(0.152, 0.152, 0.15)), 0.0031, clay, colour)
	# Eyebrows like two caterpillars that do not agree.
	for s: float in [-1.0, 1.0]:
		var up := 0.004 if s > 0.0 else 0.0
		for k in 7:
			var u := k / 6.0
			var p := Vector3(s * lerpf(0.0055, 0.036, u), 0.0815 + sin(u * PI) * 0.005 + up * u, lerpf(-0.0505, -0.034, u * u))
			var way := Vector3(s * 0.011, 0.004 - u * 0.006 + 0.0015 * sin(k * 2.3), -0.0035)
			var c := BEARD.darkened(0.06 * (k % 3))
			clay.tube([[p - way * 0.3, Vector3.ONE * 0.0028, c], [p + way * 0.4, Vector3.ONE * 0.0033, c], [p + way * 1.15, Vector3.ONE * 0.0007, c]], 5, Vector3.UP, 2)
	# Hair from under the cap, over the ears and down behind.
	for k in 15:
		var a := lerpf(-0.42, PI + 0.42, k / 14.0)
		var out := Vector3(cos(a), 0, sin(a))
		var p := Vector3(0, 0.082, 0.007) + out * Vector3(0.0465, 0, 0.049)
		var long := 0.04 + 0.018 * sin(k * 1.9) + 0.022 * sin(a)
		var c := BEARD.darkened(0.05 + 0.07 * (k % 3))
		var curl := out.cross(Vector3.UP) * 0.006 * sin(k * 2.7)
		clay.tube([[p, Vector3(0.0085, 0.004, 0.004), c], [p + out * 0.006 + Vector3(0, -long * 0.5, 0) + curl, Vector3(0.0088, 0.005, 0.005), c.lightened(0.05)], [p + out * 0.009 + Vector3(0, -long, 0) - curl, Vector3(0.001, 0.001, 0.001), c.darkened(0.1)]], 6, out, 3)
	_cap(clay)
	return clay.mesh()

## Red felt, a rolled brim pulled down over one ear, going up into a fold.
static func _cap(clay: Body.Clay) -> void:
	var tilt := Basis(Vector3.BACK, 0.10) * Basis(Vector3.RIGHT, 0.13)
	var at := func(x: float, y: float, z: float) -> Vector3: return Vector3(0, 0.087, 0.008) + tilt * Vector3(x, y, z)
	var rumple := func(a: float, u: float) -> float: return 1.0 + 0.035 * sin(a * 3.0 + u * 5.0) * u + 0.02 * sin(a * 7.0 + u * 11.0) * u
	var from := clay.v.size()
	clay.tube([[at.call(0, -0.004, 0), Vector3(0.0505, 0.0535, 0.0545), RED], [at.call(0, 0.014, 0.001), Vector3(0.0525, 0.055, 0.056), RED], [at.call(0.001, 0.034, 0.004), Vector3(0.047, 0.048, 0.051), RED], [at.call(0.003, 0.054, 0.011), Vector3(0.036, 0.035, 0.039), RED], [at.call(0.006, 0.07, 0.022), Vector3(0.0255, 0.024, 0.027), RED], [at.call(0.009, 0.079, 0.033), Vector3(0.019, 0.018, 0.02), RED]], 22, Vector3.FORWARD, 4, rumple, 2.0, 0)
	clay.paint(from, func(p: Vector3, c: Color) -> Color:
		var q := p - Vector3(0, 0.087, 0.008)
		var fade := 0.10 * smoothstep(0.02, 0.07, q.y) + 0.05 * sin(q.x * 260.0) * sin(q.y * 310.0)
		return (c.lerp(Color(0.72, 0.30, 0.2), clampf(fade, 0.0, 1.0))) * _speck(p, 0.09))
	# The rolled brim: a ring of its own.
	var ring := []
	for k in 25:
		var a := TAU * k / 24.0
		var fat := 0.0085 + 0.0012 * sin(a * 5.0)
		ring.append([at.call(cos(a) * 0.0515, -0.001 + 0.0018 * sin(a * 3.0), sin(a) * 0.0555), Vector3.ONE * fat, RED.darkened(0.25 + 0.05 * sin(a * 9.0))])
	clay.tube(ring, 9, Vector3.UP, 2, Callable(), 2.0, 0)
	# A patch, sewn on by somebody in a hurry, and a wren's feather.
	var p0: Vector3 = at.call(-0.034, 0.026, -0.036)
	var out := (p0 - at.call(0, 0.03, 0.0) as Vector3).normalized()
	var side := out.cross(Vector3.UP).normalized()
	var over := side.cross(out)
	var b := Basis(side, over, -out)
	clay.block(p0 + out * 0.003, Vector3(0.019, 0.017, 0.003), Color(0.33, 0.35, 0.42), 0, b * Basis(Vector3.BACK, 0.2))
	for k in 8:
		var a := k * TAU / 8.0
		clay.block(p0 + out * 0.0048 + side * cos(a) * 0.0098 + over * sin(a) * 0.0088, Vector3(0.0036, 0.0009, 0.0009), Color(0.86, 0.8, 0.62), 0, b * Basis(Vector3.BACK, a))
	var f0: Vector3 = at.call(0.047, 0.006, 0.014)
	var f1: Vector3 = at.call(0.068, 0.07, 0.045)
	clay.tube([[f0, Vector3(0.001, 0.001, 0.001), BEARD], [f0.lerp(f1, 0.3), Vector3(0.0065, 0.0008, 0.0008), Color(0.38, 0.24, 0.14)], [f0.lerp(f1, 0.7) + Vector3(0.002, 0, 0.004), Vector3(0.0078, 0.0008, 0.0008), Color(0.30, 0.19, 0.11)], [f1 + Vector3(0, 0, 0.01), Vector3(0.001, 0.0006, 0.0006), Color(0.55, 0.4, 0.26)]], 6, Vector3(1, 0, 0.3), 4)

## The end of the cap, in two lengths, hung one from the other.
static func _tip(which: int) -> ArrayMesh:
	var clay := Body.Clay.new()
	if which == 0:
		clay.tube([[Vector3(0, -0.006, -0.008), Vector3.ONE * 0.0195, RED], [Vector3(0, 0.004, 0.004), Vector3.ONE * 0.0192, RED], [Vector3(0, 0.003, 0.017), Vector3.ONE * 0.0165, RED.lightened(0.03)], [Vector3(0, -0.006, 0.03), Vector3.ONE * 0.0135, RED], [Vector3(0, -0.013, 0.037), Vector3.ONE * 0.0112, RED]], 14, Vector3.UP, 4)
	else:
		clay.tube([[Vector3(0, 0.005, -0.004), Vector3.ONE * 0.0115, RED], [Vector3(0, -0.004, 0.004), Vector3.ONE * 0.0112, RED], [Vector3(0, -0.018, 0.010), Vector3.ONE * 0.0083, RED.lightened(0.04)], [Vector3(0, -0.034, 0.012), Vector3.ONE * 0.0045, RED]], 12, Vector3.BACK, 4)
		clay.ball(Vector3(0, -0.041, 0.012), Vector3.ONE * 0.0088, BEARD.darkened(0.12), 10, 7)
		for k in 14:
			var a := k * 2.4
			var y := lerpf(-0.8, 0.8, k / 13.0)
			var d := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			var p := Vector3(0, -0.041, 0.012) + d * 0.0075
			clay.tube([[p, Vector3.ONE * 0.0022, BEARD.darkened(0.08)], [p + d * 0.0055, Vector3.ONE * 0.0006, BEARD.darkened(0.2)]], 4, Vector3(0.3, 0.9, 0.2))
	return clay.mesh()

## A beard in locks, long enough to tuck in his belt when he remembers.
static func _beard() -> ArrayMesh:
	var clay := Body.Clay.new()
	for row in 3:
		var many: int = [11, 9, 6][row]
		for k in many:
			var u := (k + 0.5) / many * 2.0 - 1.0
			var a: float = u * [1.5, 1.2, 0.8][row]
			var root := Vector3(sin(a) * 0.0385, [0.031, 0.021, 0.014][row] + absf(u) * [0.026, 0.016, 0.006][row], -0.008 - cos(a) * [0.033, 0.034, 0.035][row])
			var long: float = [0.062, 0.088, 0.112][row] * (1.0 - 0.45 * absf(u)) * (1.0 + 0.1 * sin(k * 3.1 + row))
			var end := Vector3(sin(a) * 0.034 * (1.0 - 0.3 * row) + 0.004 * sin(k * 2.0), root.y - long, root.z - 0.014 + 0.012 * absf(u) - 0.005 * row)
			var mid := root.lerp(end, 0.45) + Vector3(sin(a) * 0.008, 0.0, -cos(a) * 0.011 + 0.003 * sin(k * 1.7))
			var c := BEARD.darkened([0.13, 0.07, 0.0][row] + 0.05 * (k % 2))
			var fat: float = [0.0105, 0.0105, 0.0115][row]
			var strand := func(q: float, s: float) -> float: return 1.0 + 0.1 * sin(q * 4.0 + s * 9.0)
			clay.tube([[root, Vector3(fat * 0.9, 0.006, 0.006), c.darkened(0.08)], [mid, Vector3(fat, 0.0075, 0.007), c], [root.lerp(end, 0.8) + Vector3(0.003 * sin(k * 2.9), 0, -0.004), Vector3(fat * 0.62, 0.005, 0.005), c.lightened(0.04)], [end, Vector3.ONE * 0.0008, c]], 8, Vector3(sin(a), 0, -cos(a)), 4, strand)
	for s: float in [-1.0, 1.0]:       # moustaches, one up and one down
		var up := 0.007 if s > 0.0 else -0.003
		for k in 3:
			var c := BEARD.lightened(0.03 * k)
			var y := 0.0405 - k * 0.0028
			clay.tube([[Vector3(s * 0.0015, y, -0.0585), Vector3.ONE * 0.0042, c], [Vector3(s * 0.013, y - 0.004, -0.0585), Vector3.ONE * 0.0052, c], [Vector3(s * 0.027, y - 0.008 + up * 0.4, -0.048), Vector3.ONE * 0.0042, c], [Vector3(s * (0.040 - k * 0.003), y - 0.005 + up, -0.041), Vector3.ONE * 0.0008, c]], 7, Vector3.UP, 4)
	return clay.mesh()

static func _eye() -> ArrayMesh:
	var clay := Body.Clay.new()
	clay.ball(Vector3.ZERO, Vector3.ONE * 0.0094, Color.WHITE, 24, 24, 0, Basis(Vector3.RIGHT, -PI * 0.5))
	clay.paint(0, func(p: Vector3, _c: Color) -> Color:
		var a := acos(clampf(-p.normalized().z, -1.0, 1.0))
		if a < 0.24:
			return Color(0.03, 0.02, 0.02)
		if a < 0.56:
			return Color(0.36, 0.5, 0.42).lerp(Color(0.12, 0.2, 0.19), smoothstep(0.42, 0.56, a))
		return Color(0.88, 0.83, 0.76).lerp(Color(0.75, 0.5, 0.42), smoothstep(0.9, 1.6, a)))
	clay.ball(Vector3(0.0026, 0.0032, -0.0086), Vector3.ONE * 0.0011, Color(1, 1, 1), 6, 4)
	return clay.mesh()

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
	clay.sheet(pts, wide, SKIN.lerp(Color(0.6, 0.32, 0.25), 0.35), 0, true)
	for i in clay.v.size():
		clay.n[i] = clay.v[i].normalized()
	return clay.mesh()

static func _trunk() -> ArrayMesh:
	var clay := Body.Clay.new()
	var from := clay.v.size()
	var folds := func(a: float, u: float) -> float:
		var low := smoothstep(0.45, 0.0, u)
		return 1.0 + low * (0.055 * sin(a * 9.0 + 0.7) + 0.03 * sin(a * 5.0)) + 0.012 * sin(a * 4.0 + u * 21.0)
	clay.tube([[Vector3(0, 0.104, 0.002), Vector3(0.079, 0.078, 0.08), COAT], [Vector3(0, 0.13, 0.0), Vector3(0.074, 0.074, 0.073), COAT], [Vector3(0, 0.166, -0.002), Vector3(0.066, 0.07, 0.061), COAT], [Vector3(0, 0.2, -0.003), Vector3(0.0665, 0.073, 0.058), COAT], [Vector3(0, 0.236, -0.002), Vector3(0.066, 0.066, 0.056), COAT], [Vector3(0, 0.27, 0.0), Vector3(0.063, 0.052, 0.051), COAT], [Vector3(0, 0.294, 0.001), Vector3(0.052, 0.04, 0.043), COAT], [Vector3(0, 0.309, 0.001), Vector3(0.032, 0.029, 0.031), COAT]], 30, Vector3.FORWARD, 5, folds, 2.2, 2)
	clay.paint(from, func(p: Vector3, c: Color) -> Color:
		var mud := smoothstep(0.14, 0.1, p.y) * 0.55
		var front := 1.0 - smoothstep(0.0, 0.0025, absf(p.x - 0.002)) if p.z < -0.03 else 0.0       # where it buttons over
		return c.lerp(Color(0.26, 0.2, 0.12), mud).darkened(front * 0.5) * _speck(p, 0.10))
	from = clay.v.size()      # the inside of the skirts, so that you never see daylight through him
	clay.tube([[Vector3(0, 0.106, 0.002), Vector3(0.076, 0.075, 0.077), COAT.darkened(0.5)], [Vector3(0, 0.15, 0), Vector3(0.05, 0.05, 0.05), COAT.darkened(0.7)]], 30, Vector3.FORWARD, 2, folds, 2.2, 2)
	clay.tube([[Vector3(0, 0.165, -0.002), Vector3(0.0695, 0.0735, 0.0645), BOOT], [Vector3(0, 0.18, -0.003), Vector3(0.0700, 0.075, 0.0635), BOOT.lightened(0.06)]], 30, Vector3.FORWARD, 1, func(a: float, _u: float) -> float: return 1.0 + 0.006 * sin(a * 4.0), 2.2, 0)
	for q: Array in [[0.0165, 0.0, 0.0035, 0.021], [-0.0165, 0.0, 0.0035, 0.021], [0.0, 0.0095, 0.036, 0.0035], [0.0, -0.0095, 0.036, 0.0035], [0.004, 0.0, 0.0025, 0.017]]:
		clay.block(Vector3(q[0], 0.1725 + q[1], -0.0795), Vector3(q[2], q[3], 0.004), BRASS)
	for k in 4:
		clay.ball(Vector3(0.0085, 0.2 + k * 0.021, -0.076 + 0.0032 * k * k * 0.75), Vector3(0.0046, 0.0046, 0.0028), BRASS.darkened(0.1), 10, 6)
	clay.tube([[Vector3(-0.044, 0.15, -0.05), Vector3(0.017, 0.011, 0.011), BOOT.lightened(0.12)], [Vector3(-0.046, 0.137, -0.057), Vector3(0.02, 0.014, 0.012), BOOT.lightened(0.16)], [Vector3(-0.047, 0.119, -0.055), Vector3(0.016, 0.011, 0.01), BOOT.lightened(0.1)]], 12, Vector3(-0.6, 0, -1), 3)      # a pouch, with something of yours in it
	var ruff := []
	for k in 21:               # a kerchief
		var a := TAU * k / 20.0
		ruff.append([Vector3(cos(a) * 0.036, 0.306 + 0.004 * sin(a * 3.0) + 0.004 * sin(a), sin(a) * 0.034 - 0.001), Vector3.ONE * (0.0085 + 0.0014 * sin(a * 7.0)), Color(0.66, 0.5, 0.2).darkened(0.08 * absf(sin(a * 5.0)))])
	clay.tube(ruff, 8, Vector3.UP, 2, Callable(), 2.0, 0)
	return clay.mesh()

static func _thigh() -> ArrayMesh:
	var clay := Body.Clay.new()
	clay.tube([[Vector3(0, 0.012, 0), Vector3(0.026, 0.028, 0.029), COAT.darkened(0.35)], [Vector3(0, -0.02, 0), Vector3(0.0265, 0.028, 0.028), COAT.darkened(0.35)], [Vector3(0, -0.05, 0), Vector3(0.0235, 0.025, 0.025), COAT.darkened(0.4)], [Vector3(0, -KNEE - 0.006, 0), Vector3(0.017, 0.018, 0.018), COAT.darkened(0.45)]], 14, Vector3.FORWARD, 3)
	return clay.mesh()

## Striped hose, and a boot a size too large with its top turned down.
static func _shin(s: float) -> ArrayMesh:
	var clay := Body.Clay.new()
	var from := clay.v.size()
	clay.tube([[Vector3(0, 0.008, 0), Vector3(0.0175, 0.018, 0.019), HOSE], [Vector3(0, -0.02, 0.001), Vector3(0.018, 0.0175, 0.021), HOSE], [Vector3(0, -0.055, 0), Vector3(0.0155, 0.016, 0.017), HOSE]], 14, Vector3.FORWARD, 8)
	clay.paint(from, func(p: Vector3, c: Color) -> Color: return (Color(0.45, 0.13, 0.1) if fposmod(p.y, 0.013) < 0.0058 else c) * _speck(p, 0.08))
	from = clay.v.size()
	clay.tube([[Vector3(0, -0.039, 0), Vector3(0.0235, 0.0235, 0.026), BOOT.lightened(0.18)], [Vector3(0, -0.044, 0), Vector3(0.027, 0.027, 0.029), BOOT.lightened(0.14)], [Vector3(0, -0.055, 0), Vector3(0.0255, 0.0255, 0.0275), BOOT.lightened(0.08)], [Vector3(0, -0.056, 0), Vector3(0.0205, 0.0205, 0.0225), BOOT]], 16, Vector3.FORWARD, 2, func(a: float, _u: float) -> float: return 1.0 + 0.04 * sin(a * 3.0 + s), 2.0, 1)
	# From the ankle round and out along the foot to a toe that turns up.
	clay.tube([[Vector3(0, -0.05, 0.001), Vector3(0.0205, 0.021, 0.022), BOOT], [Vector3(0, -0.07, 0.001), Vector3(0.0205, 0.021, 0.0215), BOOT], [Vector3(s * 0.001, -0.0815, -0.008), Vector3(0.0225, 0.02, 0.02), BOOT], [Vector3(s * 0.003, -0.0855, -0.03), Vector3(0.024, 0.0165, 0.0165), BOOT], [Vector3(s * 0.005, -0.0855, -0.052), Vector3(0.0235, 0.0165, 0.0155), BOOT], [Vector3(s * 0.006, -0.079, -0.071), Vector3(0.0165, 0.012, 0.012), BOOT], [Vector3(s * 0.006, -0.066, -0.082), Vector3(0.007, 0.006, 0.006), BOOT], [Vector3(s * 0.006, -0.056, -0.081), Vector3(0.002, 0.002, 0.002), BOOT]], 14, Vector3(0, 0.6, -0.8), 3)
	clay.ball(Vector3(0, -0.083, 0.004), Vector3(0.0215, 0.0185, 0.0235), BOOT, 14, 8)
	clay.paint(from, func(p: Vector3, c: Color) -> Color:
		var worn := exp(-p.distance_squared_to(Vector3(s * 0.005, -0.071, -0.062)) / 0.0002) * 0.35
		return c.lerp(Color(0.5, 0.36, 0.24), worn).lerp(Color(0.24, 0.19, 0.13), smoothstep(-0.088, -0.1, p.y) * 0.8) * _speck(p, 0.08))
	return clay.mesh()

static func _upper() -> ArrayMesh:
	var clay := Body.Clay.new()
	clay.tube([[Vector3(0, 0.014, 0), Vector3(0.012, 0.014, 0.014), COAT], [Vector3(0, 0.004, 0), Vector3(0.022, 0.023, 0.023), COAT], [Vector3(0, -0.025, 0), Vector3(0.0215, 0.0225, 0.0225), COAT.lightened(0.02)], [Vector3(0, -UPPER - 0.004, 0), Vector3(0.018, 0.019, 0.019), COAT]], 14, Vector3.FORWARD, 3, func(a: float, u: float) -> float: return 1.0 + 0.04 * sin(a * 2.0 + u * 14.0))
	return clay.mesh()

## The right hand points; the left is a fist, for his hip.
static func _fore(s: float, pointing: bool) -> ArrayMesh:
	var clay := Body.Clay.new()
	clay.tube([[Vector3(0, 0.012, 0), Vector3(0.012, 0.012, 0.012), COAT], [Vector3(0, 0.0, 0), Vector3(0.0185, 0.0195, 0.0195), COAT], [Vector3(0, -0.03, 0), Vector3(0.0185, 0.019, 0.019), COAT.lightened(0.02)], [Vector3(0, -0.044, 0), Vector3(0.0195, 0.0195, 0.0195), COAT]], 14, Vector3.FORWARD, 3, func(a: float, u: float) -> float: return 1.0 + 0.04 * sin(a * 3.0 + u * 11.0))
	clay.tube([[Vector3(0, -0.034, 0), Vector3(0.0215, 0.0215, 0.0215), COAT.darkened(0.25)], [Vector3(0, -0.05, 0), Vector3(0.0235, 0.0235, 0.0235), COAT.darkened(0.2)], [Vector3(0, -0.051, 0), Vector3(0.0175, 0.0175, 0.0175), COAT.darkened(0.5)], [Vector3(0, -0.046, 0), Vector3(0.012, 0.012, 0.012), COAT.darkened(0.6)]], 14, Vector3.FORWARD, 1, Callable(), 2.0, 0)
	var l := Body.Lump.new()
	l.rod(Vector3(0, -0.044, 0), Vector3(0, -0.058, 0), 0.0098, 0.0105, 0.0)
	l.egg(Vector3(0, -0.068, 0), Vector3(0.0088, 0.0135, 0.0148), 0.006)
	for f in 4:
		l.group(0.003)
		var z := -0.0105 + f * 0.0071
		var root := Vector3(0, -0.0775 + absf(f - 1.2) * 0.0012, z)
		if pointing and f == 0:
			l.rod(root, root + Vector3(0.0005, -0.0135, -0.0005), 0.0047, 0.0043, 0.002)
			l.rod(root + Vector3(0.0005, -0.0135, -0.0005), root + Vector3(-0.0003, -0.0262, -0.0008), 0.0043, 0.0035, 0.002)
		else:
			l.rod(root, root + Vector3(-s * 0.0035, -0.0098, 0), 0.0048, 0.0046, 0.002)
			l.rod(root + Vector3(-s * 0.0035, -0.0098, 0), root + Vector3(-s * 0.0125, -0.0088, 0), 0.0046, 0.0042, 0.002)
			l.rod(root + Vector3(-s * 0.0125, -0.0088, 0), root + Vector3(-s * 0.0118, 0.0012, 0.0005), 0.0042, 0.0037, 0.002)
	l.group(0.004)
	l.rod(Vector3(-s * 0.003, -0.061, -0.0105), Vector3(-s * 0.0095, -0.072, -0.0165), 0.0058, 0.0048, 0.002)
	l.rod(Vector3(-s * 0.0095, -0.072, -0.0165), Vector3(-s * 0.0148, -0.0805, -0.0098), 0.0048, 0.0038, 0.002)
	_net(l, AABB(Vector3(-0.024, -0.112, -0.026), Vector3(0.048, 0.076, 0.052)), 0.0019, clay, func(p: Vector3) -> Color:
		var c := SKIN.lerp(Color(0.66, 0.33, 0.25), 0.45 * smoothstep(-0.074, -0.09, p.y))
		return c * _speck(p, 0.05))
	return clay.mesh()

# ---- putting him together ----

func _bit(parent: Node3D, name_: String, at := Vector3.ZERO) -> Node3D:
	var j := Node3D.new()
	j.position = at
	parent.add_child(j)
	var i := MeshInstance3D.new()
	i.mesh = _made[name_]
	i.material_override = Body.mat()
	j.add_child(i)
	return j

func _put_together() -> void:
	if ready_:
		return
	ready_ = true
	trunk = Node3D.new()
	add_child(trunk)
	_bit(trunk, "trunk")
	head = _bit(trunk, "head", NECK)
	beard = _bit(head, "beard")
	tip = _bit(head, "tip", Vector3(0.0, 0.087, 0.008) + Basis(Vector3.BACK, 0.10) * Basis(Vector3.RIGHT, 0.13) * Vector3(0.009, 0.079, 0.033))
	tip2 = _bit(tip, "tip2", Vector3(0, -0.013, 0.037))
	for s: float in [-1.0, 1.0]:
		var at := EYE * Vector3(s, 1, 1)
		eyes.append(_bit(head, "eye", at))
		lids.append(_bit(head, "lid", at))
	for i in 2:
		var side := Vector3(-1.0 if i == 0 else 1.0, 1, 1)
		var hip := _bit(self, "thigh%d" % i, HIP * side)
		legs.append([hip, _bit(hip, "shin%d" % i, Vector3(0, -KNEE, 0))])
		var shoulder := _bit(trunk, "upper%d" % i, SHOULDER * side)
		arms.append([shoulder, _bit(shoulder, "fore%d" % i, Vector3(0, -UPPER, 0))])
	move(0.0)

# ---- how he moves ----

func move(dt: float) -> void:
	if not ready_:
		return
	t += dt
	stride += dt * lerpf(0.0, 21.0, run)
	var fidget := 1.0 - run
	var hop := absf(sin(stride)) * 0.028 * run
	var tap := maxf(0.0, sin(t * 9.0)) * fidget * (1.0 - crouch) * smoothstep(0.2, 0.6, sin(t * 0.9))     # he taps his foot at you
	trunk.position = Vector3(0.004 * sin(t * 1.7) * fidget, hop - crouch * 0.075 + 0.0015 * sin(t * 2.6), 0)
	trunk.rotation = Vector3(-0.42 * run - 0.25 * crouch - 0.05 * gab * maxf(0.0, sin(t * 7.0)), 0.16 * run * sin(stride), 0.05 * sin(t * 1.7) * fidget)
	var waist := Vector3(0, 0.165, 0)           # he bends at the hips, not at the heels
	trunk.position += waist - trunk.basis * waist
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var a := sin(stride + i * PI)
		var lift := maxf(0.0, cos(stride + i * PI))
		var hip: Node3D = legs[i][0]
		var knee: Node3D = legs[i][1]
		hip.position = HIP * Vector3(s, 1, 1) + Vector3(0, hop - crouch * 0.062, 0)
		hip.rotation = Vector3(a * 0.95 * run + crouch * 1.05, -s * 0.28 * fidget, s * 0.05 * fidget)
		knee.rotation = Vector3(-(0.35 + lift * 1.35) * run - crouch * 1.75 + (0.2 * tap if i == 1 else 0.0), 0, 0)
	# Left fist on his hip, right arm out; running, both pump.
	var l: Array = arms[0]
	var r: Array = arms[1]
	var pump := sin(stride)
	(l[0] as Node3D).rotation = Vector3(-0.1, 0, -0.95).lerp(Vector3(-pump * 1.15, 0, -0.25), run)
	(l[1] as Node3D).rotation = Vector3(0.25, 0, 1.85).lerp(Vector3(1.35, 0, 0.2), run)
	var beat := sin(t * 8.0) * 0.12 * gab
	var out := aim.normalized()
	var rest := Basis.from_euler(Vector3(0.15 + beat, 0, 0.3)).get_rotation_quaternion()
	var to := Quaternion(Vector3.DOWN, (trunk.basis.inverse() * out).normalized()) if out.y < 0.999 else rest
	(r[0] as Node3D).quaternion = rest.slerp(to, point * (1.0 - run)).slerp(Basis.from_euler(Vector3(pump * 1.15, 0, 0.25)).get_rotation_quaternion(), run)
	(r[1] as Node3D).rotation = Vector3(lerpf(1.1 + beat * 2.0, 0.06 + absf(beat), point), 0, 0).lerp(Vector3(1.35, 0, -0.2), run)
	head.rotation = Vector3(glance.y + 0.3 * run + 0.05 * gab * sin(t * 11.0) + crouch * 0.2, glance.x + 0.05 * sin(t * 1.3) * fidget, 0.09 * sin(t * 2.1) * gab + 0.06 * fidget)
	beard.rotation.x = -0.09 * gab * absf(sin(t * 13.0)) - 0.25 * run + 0.02 * sin(t * 2.0)
	beard.position.y = -0.0045 * gab * absf(sin(t * 13.0))
	blink -= dt
	if blink < -0.14:
		blink = 1.2 + fmod(t * 7.31, 2.6)
	var shut := sin(clampf(-blink / 0.14, 0.0, 1.0) * PI) if blink < 0.0 else 0.0
	for i in 2:
		lids[i].rotation.x = lerpf(-0.80 if i == 0 else -0.62, -1.85, shut)
		eyes[i].rotation = Vector3(clampf(glance.y * 0.3, -0.2, 0.2) + 0.05, clampf(glance.x * 0.3, -0.3, 0.3), 0)
	# The cap's end is always a moment behind him.
	if dt > 0.0:
		var v := (global_position - was_at) / dt if is_inside_tree() else Vector3.ZERO
		was_at = global_position
		if v.length() > 12.0:
			v = Vector3.ZERO
		var push := global_basis.orthonormalized().inverse() * v if is_inside_tree() else Vector3.ZERO
		var want := Vector2(clampf(push.z * 0.12 + push.y * 0.35 - glance.y, -1.1, 1.0), clampf(-push.x * 0.12 + glance.x * 0.7, -0.8, 0.8))
		flop_v += ((want - flop) * 90.0 - flop_v * 7.0) * minf(dt, 0.04)
		flop += flop_v * minf(dt, 0.04)
	tip.rotation = Vector3(flop.x * 0.5, flop.y * 0.5, 0)
	tip2.rotation = Vector3(flop.x * 0.9 + 0.1, flop.y, 0)
