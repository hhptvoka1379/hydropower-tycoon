extends Node3D
## Your two hands and whatever is in them. Child of the camera.

const Body := preload("res://scripts/body.gd")
const Tale := preload("res://logic/tale.gd")
const SKIN := Color(0.61, 0.45, 0.355)
const NAIL := Color(0.71, 0.56, 0.47)
const SHIRT := Color(0.6, 0.555, 0.47)
const WOOD := Color(0.45, 0.33, 0.21)
const IRON := Color(0.33, 0.335, 0.34)
const HEMP := Color(0.6, 0.5, 0.33)
const TOOLS := ["rod", "billhook", "lever", "rope"]
const LENT := ["spade"]      # only there once somebody has lent it
# The strokes. The spade: how far through, where its crutch is, which way the shaft runs, which way the blade
# looks. Right for eyes turned down to the ditch: up, in to the tread, lean back on it, out and over to your left.
const DIG := [[0.0, Vector3(0.36, -0.32, -0.52), Vector3(-0.8, 0.06, -0.6), Vector3(0.1, 1, 0.45)],
	[0.16, Vector3(0.3, -0.15, -0.56), Vector3(-0.42, -0.4, -0.8), Vector3(0, 1, 0.4)],
	[0.36, Vector3(0.28, -0.35, -0.7), Vector3(-0.36, -0.55, -0.76), Vector3(0, 1, 0.4)],
	[0.56, Vector3(0.31, -0.36, -0.57), Vector3(-0.42, -0.34, -0.84), Vector3(0, 1, 0.45)],
	[0.76, Vector3(0.24, -0.34, -0.52), Vector3(-0.82, -0.02, -0.58), Vector3(-0.15, 1, 0.5)],
	[0.88, Vector3(0.26, -0.32, -0.52), Vector3(-0.9, 0.0, -0.45), Vector3(-0.9, 0.6, 0.3)],
	[1.0, Vector3(0.36, -0.32, -0.52), Vector3(-0.8, 0.06, -0.6), Vector3(0.1, 1, 0.45)]]
# The lever: how far through, where your arms have got to, and how they are turned. In under, then your weight on it.
const PRY := [[0.0, Vector3.ZERO, Vector3.ZERO], [0.3, Vector3(-0.02, -0.02, -0.17), Vector3(-7, 0, 0)],
	[0.62, Vector3(0.0, -0.13, -0.1), Vector3(13, 0, 0)], [0.74, Vector3(0.0, -0.14, -0.1), Vector3(14, 0, 0)], [1.0, Vector3.ZERO, Vector3.ZERO]]
# One stroke with your weight in it, for each tool: how far through, where your arms have got to, how they are turned.
# Drawn back, set, thrown in (it bites at 0.46, as in stroke.gd), leaned on, and back.
const BLOW := {
	"lever": [[0.0, Vector3.ZERO, Vector3.ZERO], [0.2, Vector3(0.03, 0.1, 0.2), Vector3(9, -6, 0)], [0.32, Vector3(0.0, 0.03, 0.12), Vector3(-3, -3, 0)], [0.41, Vector3(-0.01, -0.03, -0.24), Vector3(-9, 0, 0)],
		[0.47, Vector3(0.0, -0.17, -0.2), Vector3(17, 0, 0)], [0.62, Vector3(0.0, -0.2, -0.17), Vector3(20, 0, 2)], [0.8, Vector3(0.01, -0.09, -0.03), Vector3(6, 0, 0)], [1.0, Vector3.ZERO, Vector3.ZERO]],
	"rod": [[0.0, Vector3.ZERO, Vector3.ZERO], [0.22, Vector3(0.05, 0.07, 0.3), Vector3(5, -4, 0)], [0.34, Vector3(0.04, 0.05, 0.34), Vector3(2, -3, 0)], [0.46, Vector3(-0.02, -0.07, -0.42), Vector3(-4, 1, 0)],
		[0.6, Vector3(-0.02, -0.1, -0.46), Vector3(-2, 3, 0)], [0.68, Vector3(0.0, -0.08, -0.4), Vector3(-3, -3, 0)], [1.0, Vector3.ZERO, Vector3.ZERO]],
	"billhook": [[0.0, Vector3.ZERO, Vector3.ZERO], [0.22, Vector3(0.06, 0.04, 0.08), Vector3(20, -10, -8)], [0.34, Vector3(0.07, 0.05, 0.1), Vector3(24, -12, -10)], [0.46, Vector3(-0.1, 0.06, -0.24), Vector3(-19, 12, 14)],
		[0.56, Vector3(-0.13, 0.04, -0.22), Vector3(-23, 16, 18)], [0.75, Vector3(-0.04, -0.02, -0.04), Vector3(-10, 5, 6)], [1.0, Vector3.ZERO, Vector3.ZERO]],
	"rope": [[0.0, Vector3.ZERO, Vector3.ZERO], [0.22, Vector3(0.1, 0.12, 0.16), Vector3(16, -24, 0)], [0.34, Vector3(0.12, 0.13, 0.18), Vector3(18, -28, 0)], [0.46, Vector3(-0.1, 0.02, -0.28), Vector3(-8, 12, 0)],
		[0.58, Vector3(-0.05, -0.03, -0.24), Vector3(-11, 4, 6)], [0.76, Vector3(0.04, -0.03, 0.12), Vector3(8, -6, 0)], [1.0, Vector3.ZERO, Vector3.ZERO]],
}
const ABOUT := {"lever": Vector3(0.13, -0.09, -0.82), "rod": Vector3(0.1, -0.1, -0.8), "billhook": Vector3(0.45, -0.45, 0.05), "rope": Vector3(0.3, -0.45, 0.0)}      # what they turn about
const PACE := {"spade": 1.05, "lever": 1.5}      # strokes in a second; the rest are quicker

# The right hand, palm down, fingers away from you, wrist crease at nought. The left is its mirror.
# Each finger: knuckle, spread, the three bones, and how thick it is at each joint and the tip.
const FINGERS := [
	[Vector3(-0.032, 0.0015, -0.093), 7.0, [0.043, 0.026, 0.0185], [0.0104, 0.0092, 0.0082, 0.0073]],
	[Vector3(-0.0105, 0.004, -0.098), 1.5, [0.048, 0.030, 0.0195], [0.0104, 0.0094, 0.0084, 0.0075]],
	[Vector3(0.0115, 0.002, -0.093), -4.0, [0.044, 0.028, 0.0195], [0.0099, 0.0088, 0.0079, 0.0071]],
	[Vector3(0.0315, -0.003, -0.082), -10.0, [0.034, 0.021, 0.0175], [0.0089, 0.0077, 0.0069, 0.0062]],
]
const THUMB := [Vector3(-0.0195, -0.011, -0.012), 0.0, [0.044, 0.033, 0.0245], [0.0135, 0.0113, 0.0106, 0.0086]]
const ELBOW := Vector3(0.27, -0.52, 0.14)      # where the right arm comes from

# How the fingers lie as the curl goes from open to a fist. For each: the bend of the three joints of
# the fore, middle, ring and little fingers, how far they spread, then the thumb: the way it points,
# the way its nail faces, and the bend of its two joints.
const POSES := [
	[0.0, [4, 5, 3], [5, 6, 3], [6, 8, 4], [8, 9, 5], 1.0, Vector3(-0.82, -0.1, -0.56), Vector3(-0.35, 0.93, 0.1), 2, 0],
	[0.3, [14, 20, 10], [20, 26, 13], [26, 31, 15], [30, 32, 16], 0.8, Vector3(-0.68, -0.4, -0.62), Vector3(-0.62, 0.72, 0.1), 10, 12],
	[0.62, [16, 18, 10], [18, 20, 11], [22, 22, 12], [26, 24, 12], 0.2, Vector3(-0.58, -0.5, -0.64), Vector3(-0.76, -0.1, 0.6), 4, 16],
	[0.8, [48, 62, 34], [62, 78, 42], [72, 84, 46], [76, 84, 46], 0.1, Vector3(-0.3, -0.58, -0.76), Vector3(-0.8, -0.42, 0.3), 14, 30],
	[0.92, [58, 84, 46], [62, 86, 48], [66, 86, 48], [72, 84, 46], 0.0, Vector3(-0.24, -0.7, -0.67), Vector3(-0.86, -0.4, 0.3), 30, 36],
	[1.0, [70, 96, 58], [74, 98, 58], [78, 98, 58], [82, 96, 56], 0.0, Vector3(-0.2, -0.7, -0.68), Vector3(-0.86, -0.4, 0.3), 36, 46],
]
const REST := [0.5, [30, 40, 22], [32, 42, 22], [34, 43, 24], [36, 42, 24], 1.0, Vector3(-0.66, -0.42, -0.62), Vector3(-0.66, 0.68, 0.0), 10, 14]

static var _made: Array = []

var hand := {}
var want := {}
var curl := {}
var want_curl := {}
var bones := {}
var elbows := {"l": ELBOW, "r": ELBOW}
var tools := {}
var tool := 0
var swing := 0.0
var stroke := -1.0          # how far through a stroke, from stroke.gd; below nought there is none
var bob := 0.0
var drop := 1.0
var hidden_tool := false
var lent: Array = []
var clod: Node3D            # the spit of earth on the spade
var strain := false          # carrying more than is comfortable
var skin: StandardMaterial3D     # the hands' own, so they can be kept in front of the world

func _ready() -> void:
	if _made.is_empty():
		_made = _model()
	skin = Body.mat().duplicate()
	skin.use_z_clip_scale = true
	skin.emission_enabled = true
	skin.emission = Color(0.6, 0.47, 0.38)
	skin.emission_energy_multiplier = 0.0
	for s in ["l", "r"]:
		hand[s] = Node3D.new()
		add_child(hand[s])
		bones[s] = Body.skeleton(hand[s], _made[0 if s == "l" else 1], 18)
		bones[s].get_child(0).material_override = skin
		want[s] = Transform3D(Basis(), Vector3(0, -1, -0.4))
		hand[s].transform = want[s]
		curl[s] = 0.5
		want_curl[s] = 0.5
	if Tale.now:      # what was lent is still lent when the world is built again over the hill
		lent = Tale.now.kept.get("lent", []).duplicate()
	for t in TOOLS + LENT:
		tools[t] = Node3D.new()
		add_child(tools[t])
	_make_tools()
	hold()

func _exit_tree() -> void:
	_made = []

# ---- the hand itself ----

static func _joints(pose: Array) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	for f in 5:
		var it: Array = FINGERS[f] if f < 4 else THUMB
		var at: Transform3D
		var bend: Array
		if f < 4:
			bend = pose[f + 1]
			at = Transform3D(Basis(Vector3.UP, deg_to_rad(it[1] * pose[5])), it[0])
		else:
			bend = [0, pose[8], pose[9]]
			var y := (pose[7] as Vector3).slide((pose[6] as Vector3).normalized()).normalized()
			var z := -(pose[6] as Vector3).normalized()
			at = Transform3D(Basis(y.cross(z), y, z), it[0])
		for k in 3:
			at = at * Transform3D(Basis(Vector3.RIGHT, -deg_to_rad(bend[k])), Vector3.ZERO if k == 0 else Vector3(0, 0, -it[2][k - 1]))
			out.append(at)
	return out

static func _between(c: float) -> Array:
	var i := 0
	while i < POSES.size() - 2 and c > POSES[i + 1][0]:
		i += 1
	var a: Array = POSES[i]
	var b: Array = POSES[i + 1]
	var t := clampf((c - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	var out := []
	for k in a.size():
		if a[k] is Array:
			out.append([lerpf(a[k][0], b[k][0], t), lerpf(a[k][1], b[k][1], t), lerpf(a[k][2], b[k][2], t)])
		else:
			out.append(lerp(a[k], b[k], t))
	return out

## Bones, muscle and skin of a right hand and forearm as lumps melted together.
static func _flesh(j: Array[Transform3D]) -> Body.Lump:
	var l := Body.Lump.new()
	for f in 4:                # the long bones of the palm, fanning out from the wrist
		var k: Vector3 = FINGERS[f][0]
		l.rod(Vector3(-0.014 + f * 0.0095, -0.002, -0.008), k + Vector3(0, -0.0035, 0.004), 0.0125, 0.0112 if f < 3 else 0.0102, 0.007)
	l.egg(Vector3(0.0, -0.0115, -0.06), Vector3(0.036, 0.0105, 0.042), 0.012)
	l.egg(Vector3(0.0255, -0.0135, -0.038), Vector3(0.0125, 0.0135, 0.034), 0.012, Basis(Vector3.UP, -0.12))
	l.egg(Vector3(0, -0.0035, 0.0), Vector3(0.0285, 0.0185, 0.03), 0.012)
	var m := j[12]
	l.egg(m * Vector3(0.002, -0.004, -0.02), Vector3(0.0155, 0.0155, 0.03), 0.014, m.basis)
	for s in [-1.0, 1.0]:      # the two bones of the forearm, side by side
		l.rod(Vector3(s * 0.0125, -0.003, -0.004), Vector3(s * 0.0135, -0.004, 0.06), 0.0165, 0.0175, 0.014)
		l.rod(Vector3(s * 0.0135, -0.004, 0.06), Vector3(s * 0.0165, -0.004, 0.24), 0.0175, 0.031, 0.02)
	l.egg(Vector3(0.0185, 0.0075, 0.016), Vector3(0.008, 0.007, 0.0095), 0.008)       # the knob of the wrist
	l.egg(Vector3(-0.022, 0.0, 0.2), Vector3(0.023, 0.03, 0.09), 0.02)
	l.egg(Vector3(0.012, -0.012, 0.19), Vector3(0.027, 0.026, 0.09), 0.02)
	for f in 5:
		l.group(0.011 if f < 4 else 0.013)
		var it: Array = FINGERS[f] if f < 4 else THUMB
		var r: Array = it[3]
		for k in 3:
			var t := j[f * 3 + k]
			var long: float = it[2][k]
			var end := t * Vector3(0, 0, -long)
			var slim: float = 0.965 if k < 2 else 1.0
			if k == 2:         # flat towards the nail, full on the pad
				end = t * Vector3(0, -0.0004, -long + r[3])
				l.egg(t * Vector3(0, -r[3] * 0.32, -long * 0.6), Vector3(r[3] * 1.06, r[3] * 0.86, long * 0.46), 0.004, t.basis)
				l.rod(t.origin, end, r[2] * 0.97, r[3] * 0.92, 0.004)
			else:
				var mid := t * Vector3(0, -r[k] * 0.1, -long * 0.5)
				l.rod(t.origin, mid, r[k], (r[k] + r[k + 1]) * 0.5 * slim, 0.004)
				l.rod(mid, end, (r[k] + r[k + 1]) * 0.5 * slim, r[k + 1], 0.004)
				l.egg(end + t.basis.y * r[k + 1] * 0.2, Vector3(r[k + 1] * 0.98, r[k + 1] * 0.92, r[k + 1] * 1.1), 0.004, t.basis)
	l.ready()
	return l

static func _model() -> Array:
	var j := _joints(REST)
	var l := _flesh(j)
	var clay := Body.Clay.new()
	# A net over the hand, then rings for the forearm, where fewer will do.
	var made: Array = l.net(AABB(Vector3(-0.09, -0.115, -0.21), Vector3(0.15, 0.145, 0.236)), 0.0052)
	for p: Vector3 in made[0]:
		for i in 2:
			p -= l.lean(p) * l.away(p)
		clay.point(p, SKIN, 0, 0, 0.0, l.lean(p))
	clay.ix.append_array(made[1])
	for i in 9:
		var z := 0.022 + i * 0.024
		for k in 20:
			var d := Vector3(cos(TAU * k / 20), sin(TAU * k / 20), 0)
			var p := l.meet(Vector3(0, -0.004, z) + d * 0.09, -d)
			clay.point(p, SKIN, 0, 0, 0.0, l.lean(p))
			if i > 0:
				var b := clay.v.size() - 1
				var next := 1 if k < 19 else -19
				clay.quad(b - 20, b, b + next, b - 20 + next)
	_weigh(clay, l, j)
	_colour(clay, j)
	_nails(clay, l, j)
	_sleeve(clay)
	var left := Body.Clay.new()
	left.v = clay.v.duplicate()
	left.n = clay.n.duplicate()
	left.c = clay.c
	left.bone = clay.bone
	left.weight = clay.weight
	left.ix = clay.ix.duplicate()
	for i in left.v.size():
		left.v[i].x *= -1.0
		left.n[i].x *= -1.0
	left.flip(0)
	return [left.mesh(true), clay.mesh(true)]

## Which bones move which skin. A joint's pull fades over a finger's width.
static func _weigh(clay: Body.Clay, l: Body.Lump, j: Array[Transform3D]) -> void:
	for i in clay.v.size():
		var p := clay.v[i]
		var best := 0
		var near := 1000.0
		for f in 5:
			var d := l.part(f + 1, p)
			if d < near:
				near = d
				best = f
		var pull := [0.0, 0.0, 0.0]
		for k in 3:
			var t := j[best * 3 + k]
			var r: float = (FINGERS[best] if best < 4 else THUMB)[3][k]
			var way := -t.basis.z - (j[best * 3 + k - 1].basis.z if k > 0 else (Vector3.BACK if best < 4 else t.basis.z))
			pull[k] = smoothstep(-r * 0.95, r * 0.95, (p - t.origin).dot(way.normalized()))
		if best == 4:
			pull[0] = smoothstep(0.013, -0.005, near) * smoothstep(-0.012, 0.022, (p - j[12].origin).dot(-j[12].basis.z))
		else:
			pull[0] *= smoothstep(0.012, 0.001, near)
		pull[1] = minf(pull[1], pull[0]) if near < 0.004 else 0.0
		pull[2] = minf(pull[2], pull[1])
		var b := 3 + best * 3
		if p.z > -0.03 and pull[0] < 0.02:          # the wrist bends through a half-way bone
			var a := smoothstep(-0.022, 0.006, p.z)
			var e := smoothstep(0.004, 0.036, p.z)
			clay.bone[i * 4 + 1] = 1
			clay.bone[i * 4 + 2] = 2
			clay.weight[i * 4] = 1.0 - a
			clay.weight[i * 4 + 1] = a - e
			clay.weight[i * 4 + 2] = e
			continue
		for k in 3:
			clay.bone[i * 4 + k + 1] = b + k
			clay.weight[i * 4 + k + 1] = pull[k] - (pull[k + 1] if k < 2 else 0.0)
		clay.weight[i * 4] = 1.0 - pull[0]

## Weather and work: red knuckles, a paler palm, grime in the creases.
static func _colour(clay: Body.Clay, j: Array[Transform3D]) -> void:
	for i in clay.v.size():
		var p := clay.v[i]
		var up := clay.n[i].y
		var c := SKIN.lerp(Color(0.65, 0.46, 0.365), smoothstep(0.1, -0.6, up) * 0.6)
		for k in 15:
			var t := j[k]
			var q := t.affine_inverse() * p
			var r := q.length()
			if r > 0.02:
				continue
			var top := smoothstep(0.2, 0.7, clay.n[i].dot(t.basis.y))
			c = c.lerp(Color(0.66, 0.4, 0.31), smoothstep(0.02, 0.006, r) * top * 0.6)
			if k % 3 > 0:
				c = c.lerp(Color(0.44, 0.29, 0.22), smoothstep(0.0045, 0.0, absf(q.z)) * (0.32 if top > 0.3 else 0.5) * smoothstep(0.02, 0.012, r))
			if k % 3 == 2 and q.z < -0.006:
				c = c.lerp(Color(0.68, 0.43, 0.34), 0.5)
		var grime := sin(p.x * 95.0 + p.z * 40.0) * sin(p.z * 60.0 + p.y * 90.0 + 1.0)
		clay.c[i] = c.darkened(clampf(grime, 0.0, 1.0) * 0.07).lightened(clampf(-grime, 0.0, 1.0) * 0.05)

## Nails, laid on the finger ends and following their curve.
static func _nails(clay: Body.Clay, l: Body.Lump, j: Array[Transform3D]) -> void:
	for f in 5:
		var it: Array = FINGERS[f] if f < 4 else THUMB
		var t := j[f * 3 + 2]
		var r: float = it[3][3]
		var long: float = it[2][2]
		var from := clay.v.size()
		for a in 6:
			var u := a / 5.0
			var wide := r * (0.95 if f < 4 else 1.0) * sqrt(clampf(1.0 - pow(absf(u - 0.52) * 1.86, 4.0), 0.0, 1.0))
			for b in 5:
				var s := b / 2.0 - 1.0
				var p := l.meet(t * Vector3(s * wide, r * 2.2, -long * lerpf(0.3, 0.97, u) - (1.0 - s * s) * 0.0006), -t.basis.y, 0.03)
				p += t.basis.y * (0.0007 if absf(s) < 0.9 and a in [1, 2, 3, 4, 5] else -0.0004)
				var c := NAIL
				if a == 5:
					c = Color(0.65, 0.53, 0.43)
				elif a == 0 or absf(s) > 0.9:
					c = Color(0.5, 0.35, 0.28)
				elif a == 1:
					c = NAIL.lightened(0.08)
				var i := clay.point(p, c, 3 + f * 3 + 2)
				if a > 0 and b > 0:
					clay.quad(i, i - 5, i - 6, i - 1)
		if clay.v.size() > from:
			var ix := clay.ix.size() - 3
			var n := (clay.v[clay.ix[ix + 2]] - clay.v[clay.ix[ix]]).cross(clay.v[clay.ix[ix + 1]] - clay.v[clay.ix[ix]])
			if n.dot(t.basis.y) < 0.0:
				clay.flip(clay.ix.size() - 4 * 5 * 6)

## A linen sleeve rolled to below the elbow, and gathered in folds.
static func _sleeve(clay: Body.Clay) -> void:
	var rows := []
	for q in [[0.150, 0.034, 0.7], [0.143, 0.040, 0.8], [0.146, 0.0465, 1.0], [0.158, 0.0485, 1.04], [0.171, 0.0475, 1.0], [0.177, 0.0435, 0.72], [0.184, 0.0465, 0.9],
			[0.22, 0.054, 1.0], [0.29, 0.058, 0.97], [0.36, 0.063, 1.0], [0.46, 0.068, 1.0], [0.6, 0.073, 1.0], [0.85, 0.08, 1.0]]:
		rows.append([Vector3(-0.001, -0.005 - maxf(0.0, q[0] - 0.2) * 0.03, q[0]), Vector3(q[1] * 1.05, q[1] * 0.92, q[1] * 0.97), SHIRT.darkened(1.0 - q[2]) if q[2] < 1.0 else SHIRT, 2])
	var fold := func(a: float, t: float) -> float:
		var cuff := smoothstep(0.42, 0.5, t)
		return 1.0 + 0.018 * sin(a * 3.0 + t * 9.0) + cuff * (0.045 * sin(a * 4.0 + t * 26.0) * sin(t * 17.0 + a) + 0.03 * sin(a * 9.0 - t * 14.0) * smoothstep(0.8, 0.5, t)) \
			+ (1.0 - cuff) * 0.012 * sin(a * 11.0 + t * 40.0)
	clay.tube(rows, 22, Vector3.UP, 2, fold, 2.0, 0)

func _bend(s: String, c: float) -> void:
	var sk: Skeleton3D = bones[s]
	var j := _joints(_between(c))
	var rest := _rest()
	var flip := Transform3D(Basis.from_scale(Vector3(-1, 1, 1)), Vector3.ZERO)
	for k in 15:
		var t := j[k] * rest[k]
		sk.set_bone_pose(3 + k, flip * t * flip if s == "l" else t)
	# The forearm comes up from an elbow at your side, as far as the wrist will bend.
	var side := -1.0 if s == "l" else 1.0
	var h: Transform3D = hand[s].transform
	var d: Vector3 = h.basis.inverse() * (elbows[s] * Vector3(side, 1, 1) - h.origin).normalized()
	var turn := Quaternion(Vector3.BACK, d) if d.z > -0.95 else Quaternion()
	var angle := turn.get_angle()
	if angle > 0.95:
		turn = Quaternion().slerp(turn, 0.95 / angle)
	var pivot := Vector3(0, -0.003, 0.008)
	sk.set_bone_pose(1, Body.about(pivot, Basis(Quaternion().slerp(turn, 0.5))))
	sk.set_bone_pose(2, Body.about(pivot, Basis(turn)))

static var _undo: Array[Transform3D] = []

static func _rest() -> Array[Transform3D]:
	if _undo.is_empty():
		for t in _joints(REST):
			_undo.append(t.affine_inverse())
	return _undo

## Where a hand goes to grip a shaft at `p`. `along` runs towards the thumb, `reach` from elbow to knuckles.
func grip(s: String, p: Vector3, along: Vector3, reach: Vector3, c := 0.92) -> void:
	var side := -1.0 if s == "l" else 1.0
	var x := -along.normalized() * side
	var z := -(reach - along.normalized() * reach.dot(along.normalized())).normalized()
	var b := Basis(x, z.cross(x), z)
	want[s] = Transform3D(b, p - b * Vector3(0, -0.032, -0.084))
	want_curl[s] = c

func pose(s: String, p: Vector3, deg: Vector3, c: float) -> void:
	want[s] = Transform3D(Basis.from_euler(deg * PI / 180.0), p)
	want_curl[s] = c
# ---- the tools ----

static func _grain(col: Color, seed_: float) -> Callable:
	return func(p: Vector3, c: Color) -> Color:
		return c.darkened(clampf(sin(p.x * 310.0 + p.y * 220.0 + seed_) * sin(p.z * 3.0 + p.y * 9.0 + seed_), 0.0, 1.0) * 0.16)

## A pole that has not been turned true: `r` along it, a little crooked.
static func _pole(clay: Body.Clay, a: Vector3, b: Vector3, r0: float, r1: float, col: Color, wander := 0.006) -> void:
	var rows := []
	for i in 9:
		var t := i / 8.0
		var r := lerpf(r0, r1, t) * (1.0 + 0.05 * sin(i * 2.3))
		rows.append([a.lerp(b, t) + Vector3(sin(i * 1.7), cos(i * 2.1), 0) * wander * sin(PI * t), Vector3.ONE * r, col])
	var from := clay.v.size()
	clay.tube(rows, 10, Vector3.UP, 1, Callable(), 2.0, 0)
	clay.tube([rows[0], [a - (b - a).normalized() * 0.004, Vector3.ONE * r0 * 0.6, col.lightened(0.25)]], 10, Vector3.UP, 1, Callable(), 2.0, 2)
	clay.paint(from, _grain(col, r0 * 900.0))

func _make_tools() -> void:
	var clay := Body.Clay.new()
	var tip := Vector3(-0.1, 0.02, -2.9)
	_pole(clay, Vector3(0.3, -0.42, 0.35), tip, 0.0195, 0.0145, WOOD.lightened(0.14), 0.012)
	clay.tube([[tip + Vector3(0.009, -0.01, 0.1), Vector3.ONE * 0.0175, IRON], [tip, Vector3.ONE * 0.0165, IRON], [tip + Vector3(-0.004, 0.006, -0.05), Vector3.ONE * 0.01, IRON],
		[tip + Vector3(-0.012, 0.014, -0.15), Vector3.ONE * 0.002, IRON.lightened(0.25)]], 8, Vector3.UP)
	clay.tube([[tip + Vector3(-0.003, 0.004, -0.03), Vector3.ONE * 0.008, IRON], [tip + Vector3(-0.045, 0.0, -0.07), Vector3.ONE * 0.007, IRON], [tip + Vector3(-0.07, 0.0, -0.05), Vector3.ONE * 0.006, IRON],
		[tip + Vector3(-0.078, 0.0, 0.0), Vector3.ONE * 0.002, IRON.lightened(0.25)]], 7, Vector3.UP, 2)
	clay.node(tools.rod)

	clay = Body.Clay.new()
	var haft := []
	for q in [[-0.172, 0.6], [-0.168, 1.22], [-0.15, 1.36], [-0.125, 1.12], [-0.08, 0.98], [-0.02, 1.08], [0.05, 1.0], [0.125, 0.92]]:
		haft.append([Vector3(0.004 * sin(q[0] * 22.0), q[0], 0), Vector3(0.0155, 0.0185, 0.0185) * q[1], WOOD])
	clay.tube(haft, 12, Vector3.RIGHT, 2, Callable(), 2.3)
	clay.paint(0, func(p: Vector3, c: Color) -> Color: return c.darkened(clampf(sin(p.x * 700.0 + p.z * 500.0) * sin(p.y * 30.0 + p.z * 90.0), 0.0, 1.0) * 0.2))
	clay.tube([[Vector3(0, 0.106, 0), Vector3(0.0175, 0.0205, 0.0205), IRON], [Vector3(0, 0.138, 0), Vector3(0.0165, 0.0205, 0.0195), IRON]], 12, Vector3.RIGHT)
	_blade(clay)
	clay.node(tools.billhook)

	clay = Body.Clay.new()
	var toe := Vector3(0.0, 0.18, -1.45)
	_pole(clay, Vector3(0.36, -0.52, 0.2), toe, 0.0335, 0.029, WOOD.darkened(0.05), 0.012)
	clay.tube([[toe + Vector3(0.018, -0.035, 0.085), Vector3.ONE * 0.0335, IRON], [toe, Vector3.ONE * 0.0325, IRON], [toe + Vector3(-0.012, 0.022, -0.06), Vector3(0.033, 0.016, 0.02), IRON.lightened(0.08)],
		[toe + Vector3(-0.022, 0.03, -0.13), Vector3(0.03, 0.003, 0.004), IRON.lightened(0.25)]], 10, Vector3.UP, 1, Callable(), 2.6)
	clay.node(tools.lever)

	# The rope: one length wound five times, tight in the fist and loose below.
	clay = Body.Clay.new()
	var turns := []
	for i in 5 * 16 + 9:
		var a := TAU * i / 16.0
		var low := 0.5 - 0.5 * cos(a)
		var lane := i / 16.0 - 2.5
		var wide := 0.098 + 0.007 * sin(i * 0.41)
		turns.append([Vector3(sin(a) * wide, (cos(a) - 1.0) * (0.15 + 0.006 * sin(floorf(i / 16.0) * 2.4)) + lane * lane * 0.0018 * (1.0 - low), lane * lerpf(0.0105, 0.0165, low)), Vector3.ONE * 0.0086, HEMP])
	turns.append([Vector3(0.035, -0.37, 0.05), Vector3.ONE * 0.0086, HEMP])
	turns.append([Vector3(0.05, -0.45, 0.055), Vector3.ONE * 0.0115, HEMP.lightened(0.1)])
	clay.tube(turns, 6, Vector3.BACK)
	for i in clay.v.size():       # the lay of the strands
		var strand := posmod(i % 6 + i / 6, 3)
		clay.c[i] = HEMP.darkened([0.0, 0.1, 0.3][strand])
	clay.node(tools.rope)

	_spade()

## A ditching spade: ash shaft with a crutch to lean on, a long narrow blade of wood, shod with iron.
## Modelled with the shaft running down from the crutch at nought.
func _spade() -> void:
	var clay := Body.Clay.new()
	var ash := WOOD.lightened(0.16)
	var rows := []
	for i in 9:
		rows.append([Vector3(0.003 * sin(i * 1.7), 0.005 - i * 0.1, 0.003 * cos(i * 2.1) - 0.003), Vector3.ONE * (0.0155 + 0.0006 * sin(i * 2.3)), ash])
	clay.tube(rows, 10, Vector3.BACK, 1, Callable(), 2.0, 0)
	rows = []
	for q in [[-0.074, 0.009], [-0.07, 0.0145], [-0.035, 0.0155], [0.0, 0.0175], [0.035, 0.0155], [0.07, 0.0145], [0.074, 0.009]]:
		rows.append([Vector3(q[0], 0.012, 0), Vector3.ONE * q[1], ash.darkened(0.08)])
	clay.tube(rows, 10, Vector3.UP)
	clay.paint(0, _grain(ash, 14.0))
	var wood := clay.v.size()
	rows = []
	for q in [[-0.72, 0.018, 0.017], [-0.77, 0.034, 0.015], [-0.8, 0.07, 0.012], [-0.94, 0.069, 0.01], [-1.04, 0.066, 0.009]]:
		rows.append([Vector3(0, q[0], 0), Vector3(q[1], q[2], q[2]), WOOD.darkened(0.04)])
	clay.tube(rows, 14, Vector3.BACK, 1, Callable(), 4.0, 1)
	clay.paint(wood, _grain(WOOD, 3.0))
	rows = []
	for q in [[-1.0, 0.071, 0.012], [-1.07, 0.068, 0.009], [-1.13, 0.06, 0.006], [-1.155, 0.046, 0.0015]]:
		rows.append([Vector3(0, q[0], 0), Vector3(q[1], q[2], q[2]), IRON.lightened(0.22 if q[0] < -1.1 else 0.06)])
	clay.tube(rows, 14, Vector3.BACK, 1, Callable(), 4.0, 3)
	for side in [-1.0, 1.0]:      # the straps of the shoe, running up the sides
		clay.tube([[Vector3(side * 0.068, -1.01, 0), Vector3(0.006, 0.014, 0.014), IRON], [Vector3(side * 0.07, -0.88, 0), Vector3(0.005, 0.012, 0.012), IRON]], 8, Vector3.BACK)
	clay.node(tools.spade)
	clay = Body.Clay.new()        # what comes up on it
	clay.ball(Vector3.ZERO, Vector3(0.068, 0.125, 0.04), Color(0.21, 0.165, 0.115), 11, 8)
	for i in clay.v.size():
		clay.v[i] *= 1.0 + 0.16 * sin(i * 2.4) * sin(i * 0.9)
		clay.c[i] = clay.c[i].lightened(0.09 * absf(sin(i * 1.7)))
	clod = clay.node(tools.spade)
	clod.visible = false

## The billhook's iron: thick at the back, ground to an edge down the hooked side.
static func _blade(clay: Body.Clay) -> void:
	var back := [Vector2(-0.015, 0.13), Vector2(-0.02, 0.21), Vector2(-0.024, 0.31), Vector2(-0.022, 0.385), Vector2(-0.008, 0.432), Vector2(0.026, 0.456), Vector2(0.066, 0.455), Vector2(0.097, 0.434), Vector2(0.112, 0.39)]
	var edge := [Vector2(0.016, 0.13), Vector2(0.036, 0.21), Vector2(0.047, 0.3), Vector2(0.056, 0.358), Vector2(0.066, 0.388), Vector2(0.077, 0.401), Vector2(0.088, 0.402), Vector2(0.098, 0.392), Vector2(0.109, 0.366)]
	for s in [-1.0, 1.0]:
		for part in 2:
			var pts := PackedVector3Array()
			for i in back.size():
				var m: Vector2 = back[i].lerp(edge[i], 0.68)
				var a := Vector3(back[i].x, back[i].y, s * 0.0042)
				var b := Vector3(m.x, m.y, s * 0.0036)
				var d := Vector3(edge[i].x, edge[i].y, 0)
				pts.append_array([a, b] if part == 0 else [b, d])
			var ix0 := clay.ix.size()
			clay.sheet(pts, 2, IRON.lightened(0.1) if part == 0 else Color(0.55, 0.555, 0.55))
			if s < 0.0:
				clay.flip(ix0)
	var spine := PackedVector3Array()
	for q in back:
		spine.append_array([Vector3(q.x, q.y, -0.0042), Vector3(q.x, q.y, 0.0042)])
	clay.sheet(spine, 2, IRON.lightened(0.18))

## Take up the current tool.
func hold() -> void:
	hidden_tool = false
	skin.z_clip_scale = 1.0
	skin.emission_energy_multiplier = 0.0
	elbows.r = ELBOW
	elbows.l = ELBOW
	strain = false
	match current():
		"rod":
			var d := Vector3(-0.4, 0.44, -3.25).normalized()
			var a := Vector3(0.3, -0.42, 0.35)
			grip("r", a + d * 0.86, d, Vector3(-0.75, 0.35, -0.5))
			grip("l", a + d * 1.28, d, Vector3(0.8, 0.45, -0.45))
		"billhook":
			tools.billhook.transform = Transform3D(Basis.from_euler(Vector3(-28, 14, 12) * PI / 180.0), Vector3(0.24, -0.2, -0.5))
			grip("r", Vector3(0.24, -0.2, -0.5), tools.billhook.basis.y, Vector3(-0.2, 0.32, -0.75))
			elbows.r = Vector3(0.56, -0.4, 0.05)
			pose("l", Vector3(-0.32, -0.34, -0.42), Vector3(20, -20, 40), 0.35)
		"lever":
			var d := Vector3(-0.36, 0.7, -1.65).normalized()
			var a := Vector3(0.36, -0.52, 0.2)
			grip("r", a + d * 0.66, d, Vector3(-0.8, 0.3, -0.5), 0.86)
			grip("l", a + d * 1.0, d, Vector3(0.7, 0.5, -0.5), 0.86)
		"rope":
			var at := Vector3(0.2, -0.15, -0.5)
			var along := Vector3(-0.86, 0.12, -0.45).normalized()
			tools.rope.transform = Transform3D(Basis(along, Vector3.UP.slide(along).normalized(), along.cross(Vector3.UP).normalized()), at)
			grip("r", at, along, Vector3(-0.1, 0.5, -0.75), 0.88)
			pose("l", Vector3(-0.3, -0.33, -0.42), Vector3(25, -25, 30), 0.55)
		"spade":
			elbows.r = Vector3(0.45, -0.42, 0.12)
			_dig(1.0 - swing if swing > 0.0 else 0.0)

## What you can take up, in the order O goes through them.
func kit() -> Array:
	return TOOLS + lent

func next_tool() -> String:
	tool = (tool + 1) % kit().size()
	drop = 0.0
	hold()
	return current()

func current() -> String:
	return kit()[tool]

## Somebody lends you a tool, and it comes into your hands unless they are full.
func lend(what: String, take := true) -> void:
	if what not in LENT or what in lent:
		return
	lent.append(what)
	_remember()
	if take and not hidden_tool:
		tool = kit().find(what)
		drop = 0.0
		swing = 0.0
		hold()

func take_back(what: String) -> void:
	if what not in lent:
		return
	var had := current()
	lent.erase(what)
	_remember()
	tool = maxi(0, kit().find(had))
	if had == what:
		drop = 0.0
		swing = 0.0
		if not hidden_tool:
			hold()

func _remember() -> void:
	if Tale.now:
		Tale.now.kept["lent"] = lent.duplicate()

## The end of a log in your hands: `at` is the middle of it before you, `r` how thick, `along` the way the rest of it lies.
## A light one lies in the right hand with the left on top. A heavy one is clasped from both sides, low, and you shake.
func carry(at: Vector3, r: float, heavy: bool, along := Vector3.FORWARD) -> void:
	hidden_tool = true
	skin.z_clip_scale = 1.0
	skin.emission_energy_multiplier = 0.0
	strain = heavy
	r = clampf(r, 0.05, 0.24)
	var flat := along.normalized().slide(Vector3.UP)
	flat = flat.normalized() if flat.length() > 0.2 else Vector3.FORWARD
	var f := (flat + Vector3.UP * clampf(along.normalized().y, -0.5, 0.5)).normalized()
	var x := f.cross(Vector3.UP).normalized()
	if x.x < -0.3:          # it trails behind you: its right is still your right
		x = -x
	var y := x.cross(f) if x.cross(f).y > 0.0 else f.cross(x)
	if heavy:
		elbows.r = Vector3(0.4, -0.5, 0.1)
		elbows.l = elbows.r
		for s: String in ["l", "r"]:
			var side := -1.0 if s == "l" else 1.0
			_lay(s, at + f * 0.04, r, f, y * 0.22 - x * side * 0.97, Vector3(-0.1 * side, -0.45, -0.85), 0.4)
	else:
		elbows.r = ELBOW
		elbows.l = ELBOW
		var across := absf(x.z)                # the more it lies across you, the more it rests on your palm
		var over := clampf(f.x, 0.0, 1.0)      # lying to your right, the right hand is the one further along
		_lay("r", at + f * 0.13 * over, r, f, y * (0.4 + across) - x * 0.92 * (1.0 - across), Vector3(-0.3, -0.75, -0.7), 0.62)
		_lay("l", at + f * 0.13 * (1.0 - over), r, f, x * 0.5 - y * 0.86, Vector3(0.6, 0.35, -0.75), 0.5)

## A palm laid on a round log at `at`, lying `along`: the way it presses, and the way its fingers point.
func _lay(s: String, at: Vector3, r: float, along: Vector3, palm: Vector3, fingers: Vector3, c: float) -> void:
	# A wrist turns only so far: on the side near you the hand goes under, on the far side over the top.
	if palm.z > 0.0:
		palm = palm.lerp(Vector3.DOWN, palm.z * 0.8)
	elif palm.y > 0.0:
		palm = palm.lerp(Vector3.UP, -palm.z * 0.8)
	palm = palm.slide(along)
	var y := -palm.normalized()
	var z := -fingers.slide(y).normalized()
	var b := Basis(y.cross(z), y, z)
	want[s] = Transform3D(b, at + y * r - b * Vector3(0, -0.02, -0.07))
	want_curl[s] = c

## Free hands: each is [position, degrees, curl]. `front` keeps them before everything, as the bags are.
func empty(l: Array, r: Array, front := false) -> void:
	hidden_tool = true
	elbows.r = ELBOW
	elbows.l = ELBOW
	strain = false
	skin.z_clip_scale = 0.3 if front else 1.0
	# The bags carry their own light, so when the day is dim a little of it falls on the hands.
	var air := get_viewport().world_3d.environment if front and is_inside_tree() else null
	skin.emission_energy_multiplier = 0.3 * smoothstep(0.55, 0.3, air.ambient_light_energy) if air else 0.0
	pose("l", l[0], l[1], l[2])
	pose("r", r[0], r[1], r[2])

func use() -> void:
	if drop > 0.0:          # not with the click that put it in your hands
		swing = 1.0

func step(dt: float, walk: float) -> void:
	bob += dt * walk * 7.5
	drop = minf(1.0, drop + dt * 3.2)
	swing = maxf(0.0, swing - dt * PACE.get(current(), 2.4))
	var digging := current() == "spade" and swing > 0.0 and not hidden_tool
	if digging:
		_dig(1.0 - swing)
	else:
		clod.visible = false
	for s in ["l", "r"]:
		hand[s].transform = hand[s].transform.interpolate_with(want[s], 1.0 if digging else 1.0 - exp(-dt * 11.0))
		curl[s] = lerpf(curl[s], want_curl[s], 1.0 - exp(-dt * 11.0))
		_bend(s, curl[s])
	for t: String in tools:
		tools[t].visible = t == current() and not hidden_tool
	var push := sin(swing * PI)
	position = Vector3(sin(bob * 0.5) * 0.008 * walk, -absf(sin(bob * 0.5)) * 0.012 * walk - (1.0 - drop) * 0.4, 0)
	rotation = Vector3.ZERO
	if strain:
		position += Vector3(sin(bob * 2.3) * 0.003, -0.012 + sin(Time.get_ticks_msec() * 0.031) * 0.0022, 0)
	if not hidden_tool and stroke >= 0.0 and BLOW.has(current()):
		_throw(stroke)
	elif not hidden_tool:
		match current():
			"billhook": rotation.x = -push * 0.75
			"lever": _pry(1.0 - swing)
			"spade": pass
			_: position.z -= push * 0.28

## Which two of a stroke's moments `u` falls between, and how far.
static func _moment(line: Array, u: float) -> Array:
	var i := 0
	while i < line.size() - 2 and u > line[i + 1][0]:
		i += 1
	return [line[i], line[i + 1], smoothstep(line[i][0], line[i + 1][0], u)]

## Arms and tool as one through a stroke.
func _throw(u: float) -> void:
	var q := _moment(BLOW[current()], u)
	var turn := Basis.from_euler((q[0][2] as Vector3).lerp(q[1][2], q[2]) * PI / 180.0)
	var about: Vector3 = ABOUT[current()]
	transform = Transform3D(turn, about - turn * about + (q[0][1] as Vector3).lerp(q[1][1], q[2]) + position)

## Your arms and the lever moving as one, about the forward hand.
func _pry(u: float) -> void:
	var q := _moment(PRY, u)
	var turn := Basis.from_euler((q[0][2] as Vector3).lerp(q[1][2], q[2]) * PI / 180.0)
	var about := Vector3(0.13, -0.09, -0.82)
	transform = Transform3D(turn, about - turn * about + (q[0][1] as Vector3).lerp(q[1][1], q[2]) + position)

## The spade at one moment of its stroke, the right hand on the crutch and the left on the shaft.
func _dig(u: float) -> void:
	var q := _moment(DIG, u)
	var top: Vector3 = (q[0][1] as Vector3).lerp(q[1][1], q[2])
	var down := (q[0][2] as Vector3).lerp(q[1][2], q[2]).normalized()
	var across := down.cross((q[0][3] as Vector3).lerp(q[1][3], q[2])).normalized()
	tools.spade.transform = Transform3D(Basis(across, -down, across.cross(-down)), top)
	var low := top + down * 0.42
	grip("r", top, -across, top - elbows.r, 0.88)
	grip("l", low, down, low - elbows.l * Vector3(-1, 1, 1), 0.9)
	var off := smoothstep(0.78, 0.96, u)       # and away it goes
	clod.visible = u > 0.42 and off < 1.0
	clod.position = Vector3(0, -0.98 - off * 0.7, -0.035 + off * 0.25)
	clod.scale = Vector3.ONE * (1.0 - off * 0.6)
