extends Node3D
## A person or a horse. Speaks in words above the head, and walks where it is told.

const Shape := preload("res://scripts/shape.gd")
const Body := preload("res://scripts/body.gd")
const SKIN := Color(0.62, 0.45, 0.355)
const LINEN := Color(0.62, 0.575, 0.48)
const LEATHER := Color(0.3, 0.215, 0.15)
const PAPER := Color(0.8, 0.74, 0.6)
const GREY := Color(0.56, 0.53, 0.49)
const HAIR := [Color(0.3, 0.215, 0.15), Color(0.42, 0.31, 0.19), Color(0.24, 0.185, 0.145), Color(0.45, 0.4, 0.35), Color(0.45, 0.27, 0.15)]

# Bones. Paired ones go left then right. Every bone is moved on its own by _stand().
enum { HIPS, CHEST, HEAD, THIGH, _R1, SHIN, _R2, FOOT, _R3, ARM, _R4, FORE, _R5, PALM, _R6, FIST, _R7, FLAP_FRONT, FLAP_BACK, COUNT }
const HIP := Vector3(0.095, 0.87, 0.0)
const KNEE := Vector3(0.1, 0.475, -0.012)
const ANKLE := Vector3(0.1, 0.085, 0.012)
const SHOULDER := Vector3(0.172, 1.372, 0.006)
const ELBOW := Vector3(0.232, 1.09, 0.02)
const WRIST := Vector3(0.258, 0.845, -0.012)
const KNUCKLE := Vector3(0.262, 0.762, -0.022)
const NECK := Vector3(0, 1.45, 0.012)
const ROD_A := Vector3(0.27, 1.3, 0.34)
const ROD_B := Vector3(-0.06, -0.05, -1.85)

var land: Node3D
var is_horse := false
var goal := Vector3.INF
var speed := 1.7
var facing := 0.0
var stride := 0.0
var rod: Node3D
var speech: Label3D
var talk := 0.0
var tall := 1.7
var wade := false
var beat := randf() * 10.0
var bones: Skeleton3D
var gait := 0.0            # 0 standing, 1 walking
var habit := 0             # how the arms are held when idle
var kind := ""             # "", "woman", "steward" or "old"
var stoop := 0.0           # how far the back is bent with years
var pace := 0.33           # how far a foot is flung forward, in metres
var look := 0.0            # which way the head is turned

static var _face := []     # the head everyone's is made from
static var _mat: ShaderMaterial

static func at(land_: Node3D, x: float, z: float) -> Node3D:
	var f: Node3D = load("res://scripts/folk.gd").new()
	f.land = land_
	land_.add_child(f)
	f.position = Vector3(x, land_.height(x, z), z)
	return f

# ---- people ----

## `how` may hold kind = "woman", "steward" or "old". For a woman `coat` is the waistcoat, `breeches` the
## petticoat and `hat` the felt hat over her coif (a hat of no alpha leaves it off); how.apron colours the apron.
func person(coat: Color, breeches: Color, hat: Color, tall_ := 1.7, how := {}) -> void:
	tall = tall_
	scale = Vector3.ONE * tall / 1.7
	kind = how.get("kind", "")
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(coat.to_html() + hat.to_html() + kind)
	var lad := tall < 1.6 and kind == ""
	var stout := 0.9 if lad else 1.14 if tall < 1.7 and kind == "" else rng.randf_range(0.97, 1.06)
	var coated := not lad and rng.randf() < 0.65      # a full coat, or a jerkin over shirt sleeves
	habit = [0, 2, 0, 1, 0][roundi(tall * 100.0) % 5]
	if kind == "woman":
		habit = 2
		stout = 0.94
		pace = 0.2
		coated = false
	elif kind == "steward":
		habit = 0
		coated = true
	elif kind == "old":
		habit = 0
		stoop = 0.24
		pace = 0.22
		speed = 1.25
	var clay := Body.Clay.new()
	_legs(clay, breeches, stout, lad)
	_arms(clay, coat if coated or kind == "woman" else LINEN, coat, stout, coated)
	if kind == "woman":
		_gown(clay, coat, breeches, how.get("apron", LINEN.lightened(0.08)))
	else:
		_trunk(clay, coat, stout, lad)
	var hair: Color = HAIR[rng.randi() % HAIR.size()]
	if kind == "old":
		hair = GREY
	_head(clay, hair, hat, lad, rng)
	if kind == "steward":
		_roll(clay)
	elif kind == "old":
		_stick(clay)
	bones = Body.skeleton(self, clay.mesh(true), COUNT)
	if _mat == null:
		_mat = ShaderMaterial.new()
		_mat.shader = load("res://scripts/folk.gdshader")
	bones.get_child(0).material_override = _mat
	_stand(0.0)

func _legs(clay: Body.Clay, breeches: Color, stout: float, lad: bool) -> void:
	var from := clay.v.size()
	var ix0 := clay.ix.size()
	var g := lerpf(1.0, stout, 0.5)
	var hose := LINEN.darkened(0.12) if not lad else Color(0.45, 0.42, 0.37)
	# Stockings: the calf sits high and to the back.
	var rows := []
	for q in [[0.49, 0.052, 0.056, 0.056, -0.008], [0.43, 0.051, 0.05, 0.062, -0.004], [0.36, 0.055, 0.046, 0.074, 0.0], [0.29, 0.05, 0.043, 0.064, 0.004], [0.2, 0.038, 0.038, 0.045, 0.008], [0.12, 0.033, 0.036, 0.04, 0.01], [0.07, 0.036, 0.042, 0.044, 0.01]]:
		rows.append([Vector3(0.1, q[0], q[4]), Vector3(q[1], q[2], q[3]) * g, hose, SHIN, FOOT, smoothstep(0.13, 0.08, q[0])])
	clay.tube(rows, 9, Vector3.FORWARD, 1, Callable(), 2.0, 0)
	# Breeches, full in the thigh and tied below the knee. Under a petticoat none are seen.
	rows = []
	for q in [[0.93, 0.08, 0.088, 0.1, 0.0, 0.085], [0.84, 0.084, 0.094, 0.104, 0.0, 0.09], [0.73, 0.084, 0.092, 0.094, 0.0, 0.098], [0.6, 0.08, 0.088, 0.084, -0.004, 0.103], [0.5, 0.075, 0.084, 0.078, -0.012, 0.102], [0.445, 0.07, 0.07, 0.074, -0.008, 0.1], [0.425, 0.054, 0.056, 0.063, -0.005, 0.1]]:
		rows.append([Vector3(q[5], q[0], q[4]), Vector3(q[1], q[2], q[3]) * g, breeches, THIGH, SHIN, smoothstep(0.53, 0.43, q[0])])
	var sag := func(a: float, t: float) -> float: return 1.0 + 0.045 * sin(a * 4.0 + t * 7.0) * t
	if kind != "woman":
		clay.tube(rows, 10, Vector3.FORWARD, 1, sag, 2.0, 0)
		clay.tube([[Vector3(0.1, 0.434, -0.006), Vector3(0.057, 0.061, 0.067) * g, breeches.darkened(0.3), SHIN], [Vector3(0.1, 0.412, -0.005), Vector3(0.0545, 0.056, 0.0655) * g, breeches.darkened(0.3), SHIN]], 9, Vector3.FORWARD, 1, Callable(), 2.0, 0)
	# Shoes, with a heel, a tongue and a buckle.
	rows = []
	for q in [[0.066, 0.05, 0.02, 0.028], [0.058, 0.052, 0.032, 0.042], [0.01, 0.052, 0.036, 0.05], [-0.05, 0.043, 0.045, 0.042], [-0.1, 0.034, 0.05, 0.033], [-0.15, 0.028, 0.043, 0.026], [-0.178, 0.022, 0.025, 0.018]]:
		rows.append([Vector3(0.1 + (0.066 - q[0]) * 0.07, q[1], q[0]), Vector3(q[2], q[3], q[1] - 0.012), LEATHER, FOOT])
	clay.tube(rows, 9, Vector3.UP, 1, Callable(), 2.6)
	clay.block(Vector3(0.1, 0.008, 0.04), Vector3(0.062, 0.02, 0.055), LEATHER.darkened(0.25), FOOT)
	clay.block(Vector3(0.107, 0.009, -0.09), Vector3(0.084, 0.012, 0.15), LEATHER.darkened(0.25), FOOT)
	clay.block(Vector3(0.105, 0.088, -0.06), Vector3(0.036, 0.007, 0.032), Color(0.56, 0.5, 0.36), FOOT, Basis(Vector3.RIGHT, -0.42))
	_pair(clay, from, ix0)

## Make the left one from the right. Both were given the left bones' numbers.
func _pair(clay: Body.Clay, from: int, ix0: int) -> void:
	var made := clay.v.size()
	clay.mirror(from, ix0)
	for i in range(from * 4, made * 4):             # the first made stands at +x, which is the right
		if clay.bone[i] >= THIGH and clay.weight[i] >= 0.0:
			clay.bone[i] += 1

func _arms(clay: Body.Clay, sleeve: Color, coat: Color, stout: float, coated: bool) -> void:
	var from := clay.v.size()
	var ix0 := clay.ix.size()
	var g := lerpf(1.0, stout, 0.6)
	var rows := []
	var along := (ELBOW - SHOULDER).normalized()
	for q in [[-0.036, 0.012], [-0.028, 0.032], [-0.008, 0.049], [0.026, 0.056]]:      # the round of the shoulder
		rows.append([SHOULDER + along * q[0] + Vector3(-0.012, 0, 0), Vector3(q[1], q[1] * 1.1, q[1] * 1.16) * g, sleeve, CHEST, ARM, 0.75])
	rows.append([SHOULDER + along * 0.09, Vector3(0.056, 0.058, 0.062) * g, sleeve, ARM])
	rows.append([SHOULDER + along * 0.2, Vector3(0.049, 0.052, 0.053) * g, sleeve, ARM])
	rows.append([ELBOW - along * 0.035, Vector3(0.046, 0.047, 0.051) * g, sleeve, ARM, FORE, 0.25])
	rows.append([ELBOW + Vector3(0.002, -0.03, 0), Vector3(0.0465, 0.048, 0.049) * g, sleeve, ARM, FORE, 0.8])
	rows.append([ELBOW.lerp(WRIST, 0.42), Vector3(0.045, 0.047, 0.046) * g, sleeve, FORE])
	rows.append([ELBOW.lerp(WRIST, 0.74), Vector3(0.039 if coated else 0.043, 0.041, 0.041), sleeve, FORE])
	rows.append([ELBOW.lerp(WRIST, 0.93), Vector3(0.036 if coated else 0.03, 0.038 if coated else 0.031, 0.038 if coated else 0.03), sleeve, FORE])
	var crease := func(a: float, t: float) -> float: return 1.0 + 0.05 * sin(a * 3.0 + t * 24.0) * smoothstep(0.1, 0.45, t)
	clay.tube(rows, 10, Vector3.FORWARD, 1, crease, 2.0, 1)
	if coated:        # a deep turned-back cuff, with linen showing under it
		clay.tube([[ELBOW.lerp(WRIST, 0.94), Vector3(0.036, 0.038, 0.038), coat.darkened(0.12), FORE], [ELBOW.lerp(WRIST, 0.93), Vector3(0.05, 0.053, 0.053), coat.darkened(0.12), FORE], [ELBOW.lerp(WRIST, 0.56), Vector3(0.056, 0.059, 0.059), coat.darkened(0.08), FORE], [ELBOW.lerp(WRIST, 0.55), Vector3(0.045, 0.047, 0.047), coat.darkened(0.2), FORE]], 10, Vector3.FORWARD, 1, Callable(), 2.0, 0)
	clay.tube([[ELBOW.lerp(WRIST, 0.9), Vector3(0.029, 0.03, 0.03), LINEN, FORE], [ELBOW.lerp(WRIST, 0.95), Vector3(0.034, 0.036, 0.036), LINEN, FORE], [ELBOW.lerp(WRIST, 1.02), Vector3(0.028, 0.032, 0.032), LINEN.darkened(0.1), FORE], [ELBOW.lerp(WRIST, 1.0), Vector3(0.02, 0.022, 0.022), LINEN.darkened(0.3), FORE]], 8, Vector3.FORWARD, 1, Callable(), 2.0, 0)
	# The hand hangs edge-on: palm to the thigh, thumb to the front.
	var down := (KNUCKLE - WRIST).normalized()
	clay.tube([[WRIST - down * 0.02, Vector3(0.0165, 0.024, 0.024), SKIN, FORE], [WRIST + down * 0.012, Vector3(0.017, 0.025, 0.025), SKIN, FORE, PALM, 0.6], [WRIST + down * 0.045, Vector3(0.0165, 0.034, 0.036), SKIN, PALM], [KNUCKLE, Vector3(0.0145, 0.04, 0.037), SKIN, PALM, FIST, 0.3], [KNUCKLE + down * 0.012, Vector3(0.008, 0.032, 0.03), SKIN, PALM, FIST, 0.6]], 9, Vector3.FORWARD, 1, Callable(), 2.4, 2)
	for f in 4:
		var p := KNUCKLE + Vector3(0.001, 0.004 - absf(f - 1.2) * 0.003, -0.029 + f * 0.0195)
		var long: float = [0.074, 0.083, 0.077, 0.06][f]
		var r: float = [0.0092, 0.0095, 0.009, 0.008][f]
		clay.tube([[p, Vector3.ONE * r, SKIN, PALM, FIST, 0.5], [p + Vector3(-0.006, -long * 0.42, 0), Vector3.ONE * r * 0.96, SKIN, FIST], [p + Vector3(-0.02, -long * 0.74, 0), Vector3.ONE * r * 0.86, SKIN, FIST], [p + Vector3(-0.033, -long * 0.96, 0), Vector3.ONE * r * 0.5, SKIN.lightened(0.05), FIST]], 5, Vector3.FORWARD, 1, Callable(), 2.0, 2)
	clay.tube([[WRIST + Vector3(-0.004, -0.018, -0.012), Vector3.ONE * 0.0135, SKIN, PALM], [WRIST + Vector3(-0.01, -0.05, -0.037), Vector3.ONE * 0.0118, SKIN, PALM], [WRIST + Vector3(-0.015, -0.083, -0.047), Vector3.ONE * 0.0098, SKIN, PALM], [WRIST + Vector3(-0.02, -0.106, -0.047), Vector3.ONE * 0.005, SKIN.lightened(0.05), PALM]], 6, Vector3.RIGHT, 1, Callable(), 2.0, 2)
	_pair(clay, from, ix0)

func _trunk(clay: Body.Clay, coat: Color, stout: float, lad: bool) -> void:
	var from := clay.v.size()
	var hem := 0.7 if lad else 0.46 if kind == "steward" else 0.56
	var rows := []
	# [height, half width, front, back, middle]: skirts, hips, waist, chest, shoulders, neck
	for q in [[hem, 0.226, 0.178, 0.192, 0.0], [lerpf(hem, 0.92, 0.5), 0.213, 0.158, 0.174, 0.0], [0.92, 0.189, 0.13, 0.146, 0.0], [1.03, 0.15, 0.108, 0.106, 0.0], [1.13, 0.164, 0.122, 0.108, 0.0], [1.24, 0.178, 0.128, 0.116, 0.004], [1.33, 0.182, 0.11, 0.116, 0.008],
			[1.385, 0.168, 0.084, 0.098, 0.012], [1.425, 0.115, 0.064, 0.076, 0.014], [1.45, 0.064, 0.054, 0.058, 0.014]]:
		var y: float = q[0]
		var paunch := (stout - 1.0) * smoothstep(1.35, 1.1, y) * smoothstep(0.75, 1.0, y)
		var broad := lerpf(stout, 1.0, smoothstep(1.28, 1.44, y))
		rows.append([Vector3(0, y, q[4]), Vector3(q[1] * broad, q[2] * (broad + paunch * 1.6), q[3] * broad), coat, HIPS, CHEST, smoothstep(0.96, 1.2, y)])
	var skirt := func(a: float, t: float) -> float:
		var low := smoothstep(0.35, 0.0, t)
		return 1.0 + low * 0.055 * sin(a * 6.0 + 0.6) - 0.09 * low * exp(-pow(wrapf(a - PI * 0.5, -PI, PI) * 7.0, 2.0)) + 0.012 * sin(a * 5.0 + t * 19.0)
	clay.tube(rows, 22, Vector3.FORWARD, 1, skirt, 2.35, 0)
	# The lining, so the hem has an inside.
	clay.tube([[Vector3(0, hem, 0), Vector3(0.226, 0.178, 0.192) * stout * 0.985, coat.darkened(0.45), HIPS], [Vector3(0, hem + 0.12, 0), Vector3(0.13, 0.08, 0.1), coat.darkened(0.5), HIPS]], 22, Vector3.FORWARD, 1, Callable(), 2.35, 2)
	_hang(clay, from, hem)
	clay.paint(from, func(p: Vector3, c: Color) -> Color:
		return c.darkened(0.16 * smoothstep(0.75, 0.55, p.y) + 0.1 * clampf(sin(p.y * 41.0 + p.x * 23.0) * sin(p.x * 37.0 - p.y * 11.0), 0.0, 1.0)))
	# Front edge, buttons, belt and buckle.
	var front := func(y: float) -> float:
		var a: Array = rows[0]
		for r: Array in rows:
			if r[0].y <= y:
				a = r
		var b: Array = rows[mini(rows.find(a) + 1, rows.size() - 1)]
		var t := clampf((y - a[0].y) / maxf(b[0].y - a[0].y, 0.001), 0.0, 1.0)
		return -lerpf(a[1].y - a[0].z, b[1].y - b[0].z, t)
	var strip := PackedVector3Array()
	for i in 9:
		var y := lerpf(1.055, 1.4, i / 8.0)
		for x in [-0.012, 0.0, 0.016]:
			strip.append(Vector3(x, y, front.call(y) - (0.0095 if x < 0.01 else 0.002)))
	var placket := clay.sheet(strip, 3, coat.darkened(0.3), 0, true)
	var steward := kind == "steward"
	for i in (11 if steward else 6):
		var y := (0.74 + i * 0.053) if steward else (1.09 + i * 0.053)
		clay.ball(Vector3(0.0, y, front.call(y) - 0.0105), Vector3(0.0085, 0.0085, 0.006), Color(0.7, 0.6, 0.38) if steward else Color(0.52, 0.45, 0.32), 5, 3)
	_hang(clay, placket, hem)        # the lower buttons go with the skirts
	var w: Vector3 = rows[3][1]
	clay.tube([[Vector3(0, 1.008, 0), w * 1.045, LEATHER, HIPS, CHEST, 0.12], [Vector3(0, 1.012, 0), w * 1.07, LEATHER, HIPS, CHEST, 0.12], [Vector3(0, 1.046, 0), w * 1.065, LEATHER, HIPS, CHEST, 0.25], [Vector3(0, 1.05, 0), w * 1.03, LEATHER, HIPS, CHEST, 0.25]], 20, Vector3.FORWARD, 1, Callable(), 2.35, 0)
	clay.block(Vector3(0.0, 1.029, -w.y * 1.07 - 0.002), Vector3(0.04, 0.036, 0.008), Color(0.58, 0.5, 0.33), HIPS)
	# A falling collar of linen, open at the throat.
	var collar := PackedVector3Array()
	for i in 15:
		var a := lerpf(0.16, TAU - 0.16, i / 14.0)
		var d := Vector3(sin(a), 0, -cos(a))
		var point_ := exp(-pow((minf(a, TAU - a) - 0.4) * 2.6, 2.0))      # longer in front
		collar.append(Vector3(0, 1.482, 0.014) + d * Vector3(0.057, 0, 0.056))
		collar.append(Vector3(0, 1.462 - point_ * 0.012, 0.014) + d * Vector3(0.082, 0, 0.082))
		collar.append(Vector3(0, 1.418 - point_ * 0.042, 0.01) + d * Vector3(0.115, 0, 0.09 + point_ * 0.012))
	clay.sheet(collar, 3, LINEN.lightened(0.06), CHEST, true)
	if kind == "steward":       # a cravat: two falls of white linen from the knot at the throat
		var fall := PackedVector3Array()
		for q in [[1.445, 0.022], [1.4, 0.034], [1.34, 0.046], [1.28, 0.052]]:
			for x in [-1.0, -0.15, 0.15, 1.0]:
				fall.append(Vector3(x * q[1], q[0] - (0.014 if absf(x) < 0.5 else 0.0), front.call(q[0]) - 0.03 - 0.004 * absf(x)))
		clay.sheet(fall, 4, Color(0.82, 0.8, 0.74), CHEST, true)
		clay.ball(Vector3(0, 1.448, front.call(1.43) - 0.026), Vector3(0.022, 0.016, 0.014), Color(0.82, 0.8, 0.74), 7, 5, CHEST)

## Everything below the belt hangs from the hips and is swung out by whichever leg is forward or back,
## all of a piece round the hem, so that it never creases down the middle. The rest goes with the back.
func _hang(clay: Body.Clay, from: int, hem: float) -> void:
	for i in range(from, clay.v.size()):
		var p := clay.v[i]
		var w := [HIPS, CHEST, FLAP_FRONT, FLAP_BACK]
		var share := [0.0, 0.0, 0.0, 0.0]
		if p.y > 0.95:
			share[1] = smoothstep(0.96, 1.2, p.y)
			share[0] = 1.0 - share[1]
		else:
			var down := smoothstep(0.95, lerpf(0.93, hem, 0.45), p.y)
			var fore := smoothstep(0.11, -0.09, p.z)
			share[2] = down * fore
			share[3] = down * (1.0 - fore)
			share[0] = 1.0 - down
		for k in 4:
			clay.bone[i * 4 + k] = w[k]
			clay.weight[i * 4 + k] = share[k]

## A woman of the 1670s: petticoat to the ankle, short fitted waistcoat, big apron, neck cloth.
func _gown(clay: Body.Clay, bodice: Color, petticoat: Color, apron: Color) -> void:
	var from := clay.v.size()
	# [height, half width, front, back, middle]
	var rows := []
	for q in [[0.085, 0.27, 0.23, 0.25, 0.0], [0.25, 0.248, 0.205, 0.228, 0.0], [0.5, 0.222, 0.172, 0.2, 0.0], [0.75, 0.2, 0.142, 0.178, 0.0], [0.93, 0.17, 0.116, 0.15, 0.0], [1.04, 0.122, 0.09, 0.098, 0.0]]:
		rows.append([Vector3(0, q[0], q[4]), Vector3(q[1], q[2], q[3]), petticoat, HIPS])
	var folds := func(a: float, t: float) -> float: return 1.0 + 0.07 * smoothstep(1.0, 0.2, t) * sin(a * 11.0 + 0.6 * sin(a * 3.0))
	clay.tube(rows, 44, Vector3.FORWARD, 2, folds, 2.2, 0)
	clay.paint(from, func(p: Vector3, c: Color) -> Color: return c.darkened(0.14 * smoothstep(0.4, 0.1, p.y)))
	clay.tube([[Vector3(0, 0.09, 0), Vector3(0.265, 0.225, 0.245), petticoat.darkened(0.5), HIPS], [Vector3(0, 0.22, 0), Vector3(0.12, 0.08, 0.1), petticoat.darkened(0.55), HIPS]], 22, Vector3.FORWARD, 1, Callable(), 2.2, 2)
	# The apron lies over the front of it, gathered at the waist.
	var pts := PackedVector3Array()
	for i in 10:
		var y := lerpf(1.04, 0.24, i / 9.0)
		var at := _half(rows, y)
		for k in 13:
			var u := k / 6.0 - 1.0
			var a := PI * 0.5 + u * lerpf(0.85, 1.12, i / 9.0)
			var c := signf(cos(a)) * pow(absf(cos(a)), 2.0 / 2.2)
			var sn := pow(sin(a), 2.0 / 2.2)
			var pleat := 1.085 + 0.025 * sin(k * 2.4) * smoothstep(0.0, 0.5, i / 9.0)
			pts.append(Vector3(c * at.x * pleat, y, -sn * at.y * pleat - 0.006))
	var cloth := clay.sheet(pts, 13, apron, HIPS, true)
	clay.paint(cloth, func(p: Vector3, c: Color) -> Color: return c.darkened(0.07 * clampf(sin(p.x * 55.0 + sin(p.y * 9.0)), 0.0, 1.0) + 0.12 * smoothstep(0.45, 0.24, p.y)))
	_hang(clay, from, 0.09)
	# The waistcoat, with its short skirts over the hips.
	var up := clay.v.size()
	rows = []
	for q in [[0.93, 0.182, 0.128, 0.16, 0.0], [1.05, 0.13, 0.097, 0.104, 0.0], [1.14, 0.142, 0.11, 0.096, 0.0], [1.235, 0.162, 0.136, 0.104, 0.002], [1.32, 0.168, 0.112, 0.106, 0.006],
			[1.385, 0.155, 0.08, 0.09, 0.012], [1.43, 0.1, 0.06, 0.07, 0.014], [1.455, 0.056, 0.048, 0.052, 0.014]]:
		rows.append([Vector3(0, q[0], q[4]), Vector3(q[1], q[2], q[3]), bodice, HIPS])
	clay.tube(rows, 24, Vector3.FORWARD, 1, Callable(), 2.3, 0)
	clay.tube([[Vector3(0, 1.035, 0), Vector3(0.138, 0.105, 0.112), apron.darkened(0.12), HIPS], [Vector3(0, 1.065, 0), Vector3(0.136, 0.103, 0.11), apron.darkened(0.12), HIPS]], 20, Vector3.FORWARD, 1, Callable(), 2.3, 0)
	_hang(clay, up, 0.93)
	# A neck cloth folded to a point before and behind.
	var cloth_ := PackedVector3Array()
	for i in 33:
		var a := TAU * i / 32.0
		var d := Vector3(sin(a), 0, -cos(a))
		var peak := pow(maxf(0.0, cos(a)), 6.0) + 0.8 * pow(maxf(0.0, -cos(a)), 6.0)
		cloth_.append(Vector3(0, 1.488, 0.014) + d * Vector3(0.056, 0, 0.055))
		cloth_.append(Vector3(0, 1.448 - peak * 0.03, 0.012) + d * Vector3(0.112, 0, 0.098 + peak * 0.018))
		cloth_.append(Vector3(0, 1.385 - peak * 0.115, 0.01) + d * Vector3(0.176 - peak * 0.05, 0, 0.114 + peak * 0.036))
	clay.sheet(cloth_, 3, LINEN.lightened(0.14), CHEST, true)

## Half width and front of the petticoat at this height.
static func _half(rows: Array, y: float) -> Vector2:
	for i in rows.size() - 1:
		var lo: Array = rows[i]
		var hi: Array = rows[i + 1]
		if y <= hi[0].y:
			var t := clampf((y - lo[0].y) / (hi[0].y - lo[0].y), 0.0, 1.0)
			return Vector2(lerpf(lo[1].x, hi[1].x, t), lerpf(lo[1].y, hi[1].y, t))
	return Vector2(rows[-1][1].x, rows[-1][1].y)

## A linen coif: close over the crown, round the ears and tied under the chin, with a little hair at the brow.
func _coif(clay: Body.Clay, low: Vector3, hair: Color) -> void:
	var linen := Color(0.84, 0.81, 0.72)
	var pts := PackedVector3Array()
	var across := 21
	for i in 9:
		var t := i / 8.0
		for k in across:
			var u := 2.0 * k / (across - 1) - 1.0
			var open := lerpf(2.75, 2.3, sin(t * PI * 0.62))       # how far round towards the face it comes
			var a := PI + u * open
			var d := Vector3(sin(a), 0, -cos(a))
			var el := lerpf(PI * 0.49, -0.25, t)
			var y := 0.118 + sin(el) * (0.095 if el > 0.0 else 0.2)
			var r := maxf(cos(el), 0.02)
			var puff := 1.0 + 0.05 * exp(-pow((t - 0.45) * 4.0, 2.0)) * maxf(0.0, -d.z * -1.0)
			pts.append(low + Vector3(d.x * 0.085 * r * puff, y, 0.014 + d.z * 0.104 * r * puff))
	var from := clay.sheet(pts, across, linen, HEAD, true)
	for i in range(from, clay.v.size()):
		if (i - from) % across in [0, across - 1]:
			clay.c[i] = linen.darkened(0.18)
	for s in [-1.0, 1.0]:
		clay.tube([[low + Vector3(s * 0.052, 0.172, -0.066), Vector3(0.016, 0.008, 0.008), hair, HEAD], [low + Vector3(s * 0.069, 0.13, -0.052), Vector3(0.01, 0.01, 0.01), hair, HEAD], [low + Vector3(s * 0.072, 0.085, -0.03), Vector3(0.006, 0.006, 0.006), hair, HEAD]], 6, Vector3.FORWARD, 2)
		clay.tube([[low + Vector3(s * 0.072, 0.07, 0.004), Vector3(0.005, 0.004, 0.004), linen.darkened(0.1), HEAD], [low + Vector3(s * 0.04, 0.008, -0.03), Vector3(0.004, 0.004, 0.004), linen.darkened(0.1), HEAD], [low + Vector3(0, -0.01, -0.062), Vector3(0.006, 0.006, 0.006), linen, HEAD]], 5, Vector3.UP, 2)

## A roll of paper in the right hand, tied with tape.
func _roll(clay: Body.Clay) -> void:
	var mid := KNUCKLE + Vector3(-0.012, -0.012, -0.012)
	for q in [[-0.14, 0.15, 0.022, PAPER], [-0.012, 0.012, 0.0235, Color(0.5, 0.12, 0.1)]]:
		clay.tube([[mid + Vector3(0, 0, q[0]), Vector3.ONE * q[2], q[3], PALM + 1], [mid + Vector3(0, 0, q[1]), Vector3.ONE * q[2], q[3], PALM + 1]], 10, Vector3.UP, 1, Callable(), 2.0, 3)
	clay.ball(mid + Vector3(0, 0, -0.141), Vector3(0.012, 0.012, 0.004), PAPER.darkened(0.45), 8, 4, PALM + 1)

## A thumb stick, from the right hand to the ground.
func _stick(clay: Body.Clay) -> void:
	var top := KNUCKLE + Vector3(-0.006, 0.09, -0.02)
	var wood := Color(0.43, 0.31, 0.19)
	clay.tube([[top, Vector3.ONE * 0.016, wood.lightened(0.2), PALM + 1], [top + Vector3(0.004, -0.2, -0.01), Vector3.ONE * 0.015, wood, PALM + 1], [top + Vector3(0.012, -0.5, -0.05), Vector3.ONE * 0.014, wood.darkened(0.1), PALM + 1],
		[top + Vector3(0.016, -0.83, -0.08), Vector3.ONE * 0.012, wood.darkened(0.2), PALM + 1]], 7, Vector3.FORWARD, 2)
	for s in [-1.0, 1.0]:
		clay.tube([[top, Vector3.ONE * 0.012, wood, PALM + 1], [top + Vector3(0, 0.05, s * 0.03), Vector3.ONE * 0.009, wood.lightened(0.15), PALM + 1]], 6, Vector3.RIGHT)

## One head, wrapped over lumps for skull, brow, cheeks, nose, lips and jaw. Chin at nought, facing -z.
static func _skull() -> Body.Lump:
	var l := Body.Lump.new()
	l.egg(Vector3(0, 0.147, 0.018), Vector3(0.074, 0.08, 0.094), 0.0)
	l.egg(Vector3(0, 0.09, -0.026), Vector3(0.058, 0.076, 0.059), 0.03)
	for s in [-1.0, 1.0]:
		l.rod(Vector3(s * 0.051, 0.05, 0.004), Vector3(s * 0.013, 0.013, -0.064), 0.012, 0.013, 0.03)
		l.egg(Vector3(s * 0.043, 0.09, -0.053), Vector3(0.017, 0.013, 0.018), 0.014)
		l.egg(Vector3(s * 0.029, 0.06, -0.052), Vector3(0.022, 0.028, 0.023), 0.02)
		l.rod(Vector3(s * 0.012, 0.1255, -0.0775), Vector3(s * 0.041, 0.1265, -0.0655), 0.0085, 0.0075, 0.012)
		l.egg(Vector3(s * 0.0315, 0.1075, -0.0905), Vector3(0.016, 0.0085, 0.013), -0.009)
		l.egg(Vector3(s * 0.0305, 0.108, -0.0675), Vector3(0.0145, 0.0125, 0.0125), 0.004)
	l.egg(Vector3(0, 0.046, -0.064), Vector3(0.028, 0.026, 0.02), 0.014)
	l.egg(Vector3(0, 0.0135, -0.071), Vector3(0.017, 0.014, 0.0135), 0.012)
	l.rod(Vector3(0, 0.118, -0.08), Vector3(0, 0.081, -0.1035), 0.0068, 0.0088, 0.009)
	for s in [-1.0, 1.0]:
		l.egg(Vector3(s * 0.0105, 0.0765, -0.0935), Vector3(0.0068, 0.0062, 0.0085), 0.005)
	l.rod(Vector3(-0.0155, 0.052, -0.0815), Vector3(0.0155, 0.052, -0.0815), 0.0042, 0.0042, 0.006)
	l.rod(Vector3(-0.013, 0.0405, -0.081), Vector3(0.013, 0.0405, -0.081), 0.005, 0.005, 0.006)
	l.rod(Vector3(-0.021, 0.0465, -0.0885), Vector3(0.021, 0.0465, -0.0885), 0.0022, 0.0022, -0.003)
	l.ready()
	return l

const AROUND := 26
const UP := [0.0, 0.006, 0.016, 0.026, 0.034, 0.0405, 0.0465, 0.052, 0.06, 0.068, 0.0755, 0.083, 0.092, 0.101, 0.108, 0.115, 0.123, 0.131, 0.142, 0.158, 0.18, 0.205]

static func _heads() -> Array:
	if _face.is_empty():
		var l := _skull()
		for y: float in UP:
			for k in AROUND:
				var u := 2.0 * k / AROUND - 1.0            # finer in front
				var a := PI * (0.42 * u + 0.58 * u * u * u)
				var d := Vector3(sin(a), 0, -cos(a))
				var from := Vector3(0, y, -0.012)
				_face.append(l.meet(from + d * 0.16, -d, 0.158))
	return _face

func _head(clay: Body.Clay, hair: Color, hat: Color, lad: bool, rng: RandomNumberGenerator) -> void:
	var from := clay.v.size()
	var low := Vector3(0, 1.487, 0.0)           # the chin
	var she := kind == "woman"
	var jaw := rng.randf_range(0.93, 1.1) * (0.92 if lad else 0.86 if she else 1.0)
	var nose := rng.randf_range(0.7, 1.35) * (0.65 if lad else 0.7 if she else 1.0)
	var long := rng.randf_range(0.97, 1.04) * (0.95 if lad else 1.0)
	var brow := 0.35 if lad or she else 1.0
	var fit := func(p: Vector3) -> Vector3:
		p.x *= lerpf(jaw, 1.0, smoothstep(0.03, 0.1, p.y))
		var bridge := smoothstep(0.02, 0.006, absf(p.x)) * smoothstep(0.068, 0.078, p.y) * smoothstep(0.122, 0.09, p.y) * smoothstep(-0.075, -0.09, p.z)
		p.z -= bridge * (nose - 1.0) * 0.013
		p.z += smoothstep(0.012, 0.0, absf(p.y - 0.127)) * smoothstep(-0.05, -0.08, p.z) * (1.0 - brow) * 0.004
		return low + Vector3(p.x, p.y * long, p.z)
	var pts := _heads()
	var cheek := Color(0.64, 0.4, 0.32)
	for i in pts.size():
		var p: Vector3 = pts[i]
		var c := SKIN
		var x := absf(p.x)
		c = c.lerp(cheek, 0.45 * smoothstep(0.026, 0.008, Vector2(x - 0.042, p.y - 0.083).length()) + 0.5 * smoothstep(0.016, 0.004, Vector3(x, p.y - 0.079, p.z + 0.108).length()))
		if p.z < -0.06:
			c = c.lerp(Color(0.38, 0.24, 0.19), 0.75 * smoothstep(0.0045, 0.0, absf(p.y - 0.0465)) * smoothstep(0.027, 0.02, x))
			c = c.lerp(Color(0.6, 0.35, 0.29), 0.6 * smoothstep(0.012, 0.004, absf(p.y - 0.0455)) * smoothstep(0.026, 0.014, x))
			c = c.lerp(Color(0.43, 0.29, 0.23), 0.5 * smoothstep(0.022, 0.01, Vector2(x - 0.031, (p.y - 0.111) * 1.6).length()))
			c = c.lerp(hair.darkened(0.15), 0.8 * smoothstep(0.0062, 0.002, absf(p.y - 0.1285 + (x - 0.02) * 0.05)) * smoothstep(0.006, 0.013, x) * smoothstep(0.05, 0.042, x))
		if she:
			c = c.lerp(Color(0.63, 0.33, 0.29), 0.3 * smoothstep(0.012, 0.004, absf(p.y - 0.046)) * smoothstep(0.024, 0.012, x) * float(p.z < -0.06))
		if not lad and not she and p.y < 0.07 and p.z < 0.03:      # a day or two of beard; an old man lets it be
			c = c.lerp(hair.lerp(SKIN, 0.35), (0.8 if kind == "old" else 0.42) * smoothstep(0.072, 0.05, p.y) * (0.5 if x < 0.012 and p.y > 0.055 else 1.0))
		clay.point(fit.call(p), c, HEAD)
		var k := i % AROUND
		if i >= AROUND:
			var n := 1 if k < AROUND - 1 else 1 - AROUND
			clay.quad(from + i - AROUND, from + i - AROUND + n, from + i + n, from + i)
	var under := clay.point(low + Vector3(0, 0.004, -0.02), SKIN.darkened(0.3), HEAD)
	for k in AROUND:
		clay.tri(under, from + (k + 1) % AROUND, from + k)
	# Neck: the two cords running down to the collarbone, and the apple.
	clay.tube([[Vector3(0, 1.43, 0.014), Vector3(0.06, 0.05, 0.052), SKIN.darkened(0.12), CHEST, HEAD, 0.0], [Vector3(0, 1.47, 0.008), Vector3(0.05, 0.05, 0.052), SKIN.darkened(0.08), CHEST, HEAD, 0.4], [Vector3(0, 1.51, 0.004), Vector3(0.05, 0.048, 0.054), SKIN.darkened(0.1), HEAD], [Vector3(0, 1.545, 0.004), Vector3(0.05, 0.045, 0.06), SKIN.darkened(0.15), HEAD]], 10, Vector3.FORWARD, 1, Callable(), 2.0, 0)
	for s in [-1.0, 1.0]:
		var e: Vector3 = fit.call(Vector3(s * 0.0305, 0.108, -0.0796))
		_eye(clay, e, s, hair)
		clay.ball(low + Vector3(s * 0.0745 * lerpf(jaw, 1.0, 0.8), 0.098, 0.008), Vector3(0.0085, 0.03, 0.017), SKIN.lerp(cheek, 0.4), 7, 5, HEAD, Basis(Vector3.UP, s * 0.35) * Basis(Vector3.RIGHT, 0.2))
	for i in range(from, clay.v.size()):        # skin, for the light it keeps
		clay.c[i].a = 0.0
	if she:
		_coif(clay, low, hair)
		if hat.a > 0.0:
			_hat(clay, low + Vector3(0, 0.168 * long, 0.012), hat, false, rng)
	else:
		_hair(clay, low, hair, lad, long, rng)
		_hat(clay, low + Vector3(0, 0.152 * long, 0.004), hat, lad, rng)
	if kind == "old":      # a short grey beard round the jaw
		clay.tube([[low + Vector3(-0.058 * jaw, 0.048, -0.022), Vector3.ONE * 0.006, hair, HEAD], [low + Vector3(-0.04 * jaw, 0.016, -0.058), Vector3(0.014, 0.016, 0.014), hair, HEAD], [low + Vector3(0, -0.002, -0.07), Vector3(0.022, 0.022, 0.016), hair.lightened(0.06), HEAD], [low + Vector3(0.04 * jaw, 0.016, -0.058), Vector3(0.014, 0.016, 0.014), hair, HEAD], [low + Vector3(0.058 * jaw, 0.048, -0.022), Vector3.ONE * 0.006, hair, HEAD]], 8, Vector3.FORWARD, 3)
	var big := 1.09 if lad else 1.0
	for i in range(from, clay.v.size()):
		clay.v[i] = low + (clay.v[i] - low) * big

## A white, a dark ring and the lid's shadow, as small flat pieces following the ball of the eye.
func _eye(clay: Body.Clay, e: Vector3, s: float, hair: Color) -> void:
	for part in 3:
		var r: Vector2 = [Vector2(0.0122, 0.0047), Vector2(0.0052, 0.0052), Vector2(0.0145, 0.0068)][part]
		var col: Color = [Color(0.6, 0.55, 0.49), Color(0.17, 0.13, 0.11), hair.darkened(0.45)][part]
		var out: float = [0.0024, 0.0033, 0.0014][part]
		var lift: float = [0.0, 0.0004, 0.0013][part]
		var mid := clay.point(e + Vector3(0, lift, -out - 0.0012), col, HEAD, HEAD, 0.0, Vector3.FORWARD)
		for k in 8:
			var a := TAU * k / 8.0
			var q := Vector2(cos(a) * r.x, sin(a) * r.y * (1.0 if part == 1 else 0.86 if sin(a) > 0.0 else 0.7))
			clay.point(e + Vector3(q.x, q.y + lift, -out + q.length_squared() * 26.0 + maxf(0.0, q.x * s) * 0.12), col, HEAD, HEAD, 0.0, Vector3(q.x * 30.0, 0, -1).normalized())
			clay.tri(mid, mid + 1 + k, mid + 1 + (k + 1) % 8)

## Hair to the collar, parted from the face and hanging in locks.
func _hair(clay: Body.Clay, low: Vector3, hair: Color, lad: bool, long: float, rng: RandomNumberGenerator) -> void:
	var hang := rng.randf_range(0.02, 0.055) if lad else rng.randf_range(-0.03, 0.02)
	var wave := rng.randf() * 6.0
	var pts := PackedVector3Array()
	var across := 25
	for i in 8:
		var t := i / 7.0
		var y := lerpf(0.152, hang, t)
		for k in across:
			var u := 2.0 * k / (across - 1) - 1.0
			var a := PI + u * lerpf(1.9, 1.72 - t * 0.12, t)         # from temple to temple, round the back
			var d := Vector3(sin(a), 0, -cos(a))
			var lock := sin(k * 1.9 + wave + t * 2.0) * 0.5 + sin(k * 3.7 + wave * 2.0) * 0.5
			var thick := (0.012 + 0.008 * t + lock * 0.0045 * (0.4 + t)) * smoothstep(1.0, 0.82, absf(u))
			var skull := Vector3(0.0745, 0, 0.094) * (1.0 - 0.16 * smoothstep(0.35, 1.0, t))
			var y1 := y + (lock * 0.012 - absf(u) * 0.01) * smoothstep(0.6, 1.0, t)
			pts.append(low + Vector3(d.x * (skull.x + thick), y1 * long, 0.016 + d.z * (skull.z + thick)))
	var from := clay.sheet(pts, across, hair, HEAD, true)
	for i in range(from, clay.v.size()):
		var k := (i - from) % across
		var under := i - from >= pts.size()
		clay.c[i] = hair.darkened(0.35 if under else 0.16 * (0.5 + 0.5 * sin(k * 1.9 + wave + PI))).lightened(0.0 if under else 0.05 * (0.5 + 0.5 * sin(k * 1.9 + wave)))

## A felt hat with a soft brim, or a lad's round cap.
func _hat(clay: Body.Clay, p: Vector3, hat: Color, lad: bool, rng: RandomNumberGenerator) -> void:
	var from := clay.v.size()
	var tip := rng.randf() * TAU
	if lad and rng.randf() < 0.5:
		clay.tube([[p + Vector3(0, -0.004, 0.014), Vector3(0.082, 0.1, 0.102), hat.darkened(0.12), HEAD], [p + Vector3(0, 0.012, 0.014), Vector3(0.0875, 0.106, 0.108), hat.darkened(0.12), HEAD], [p + Vector3(0, 0.028, 0.014), Vector3(0.084, 0.101, 0.104), hat.darkened(0.05), HEAD], [p + Vector3(0, 0.06, 0.018), Vector3(0.074, 0.084, 0.09), hat, HEAD], [p + Vector3(0.004, 0.085, 0.024), Vector3(0.04, 0.045, 0.05), hat, HEAD], [p + Vector3(0.004, 0.092, 0.026), Vector3(0.008, 0.008, 0.008), hat, HEAD]], 14, Vector3.FORWARD, 1,
			func(a: float, _t: float) -> float: return 1.0 + 0.012 * sin(a * 7.0))
		return
	var wide := 0.15 if lad else 0.178 if kind in ["steward", "old"] else 0.15 if kind == "woman" else 0.163
	var crown := [[0.0, 0.0, 0.0, 0.88], [0.0, 1.0, 1.0, 0.97], [0.006, 1.0, 1.0, 1.0], [0.007, 0.0, 0.0, 1.0], [0.045, 0.0, 0.0, 0.965], [0.085, 0.0, 0.0, 0.9], [0.105, 0.0, 0.0, 0.76], [0.1, 0.0, 0.0, 0.35], [0.099, 0.0, 0.0, 0.05]]
	var rows := []
	for q in crown:
		var r := Vector3(lerpf(0.083 * q[3], wide, q[1]), lerpf(0.102 * q[3], wide + 0.008, q[1]), lerpf(0.104 * q[3], wide + 0.012, q[1]))
		rows.append([p + Vector3(0, q[0], 0.012), r, hat, HEAD])
	clay.tube(rows, 22, Vector3.FORWARD, 1, Callable(), 2.0, 2)
	for i in range(from, clay.v.size()):        # the brim lifts and droops
		var q := clay.v[i] - p
		var far := smoothstep(0.1, wide, Vector2(q.x, q.z - 0.012).length())
		var a := atan2(q.x, q.z)
		clay.v[i].y += far * (0.022 * sin(a * 2.0 + tip) - 0.009 + 0.01 * sin(a * 3.0 + tip * 2.0)) - 0.13 * q.z * 0.35
		var f := sin(q.x * 90.0 + q.z * 40.0) * sin(q.z * 70.0 + q.y * 80.0)
		clay.c[i] = hat.darkened(clampf(f, 0.0, 1.0) * 0.12 + (0.22 if (i - from) / 22 < 2 else 0.0))
	var band := [p + Vector3(0, 0.012, 0.012), p + Vector3(0, 0.032, 0.012)]
	clay.tube([[band[0], Vector3(0.0845, 0.1035, 0.1055), hat.darkened(0.45), HEAD], [band[1], Vector3(0.083, 0.1015, 0.1035), hat.darkened(0.45), HEAD]], 18, Vector3.FORWARD, 1, Callable(), 2.0, 0)
	for i in range(clay.v.size() - 36, clay.v.size()):
		clay.v[i].y -= 0.0455 * (clay.v[i].z - p.z)

func give_rod() -> void:
	rod = Node3D.new()
	add_child(rod)
	var clay := Body.Clay.new()
	clay.tube([[ROD_A, Vector3.ONE * 0.019, Color(0.52, 0.41, 0.27)], [ROD_A.lerp(ROD_B, 0.4) + Vector3(0.008, 0, 0), Vector3.ONE * 0.018, Color(0.5, 0.39, 0.25)], [ROD_B, Vector3.ONE * 0.013, Color(0.44, 0.34, 0.22)], [ROD_B + (ROD_B - ROD_A).normalized() * 0.1, Vector3.ONE * 0.003, Color(0.35, 0.35, 0.35)]], 7, Vector3.UP)
	clay.node(rod)

# ---- the horse ----

const LEGS := [      # shoulder or hip, knee or hock, fetlock: near fore, off fore, near hind, off hind
	[Vector3(0.19, 1.1, -0.5), Vector3(0.19, 0.62, -0.51), Vector3(0.19, 0.17, -0.5)],
	[Vector3(0.19, 1.15, 0.6), Vector3(0.19, 0.62, 0.74), Vector3(0.19, 0.18, 0.69)],
]

## A heavy work horse in its collar. Bones: trunk, neck, tail, then three to a leg.
func horse(coat: Color) -> void:
	is_horse = true
	tall = 2.15
	speed = 1.1
	var clay := Body.Clay.new()
	var dark := coat.darkened(0.42)
	var mane := Color(0.24, 0.175, 0.125)
	var white := Color(0.66, 0.61, 0.52)
	var rows := []
	for q in [[0.955, 1.27, 0.06, 0.08, 0.08], [0.93, 1.265, 0.165, 0.19, 0.18], [0.88, 1.26, 0.245, 0.27, 0.27], [0.78, 1.25, 0.3, 0.335, 0.34], [0.58, 1.25, 0.335, 0.385, 0.38], [0.3, 1.22, 0.325, 0.345, 0.39], [0.0, 1.2, 0.35, 0.325, 0.43], [-0.28, 1.2, 0.335, 0.35, 0.42], [-0.5, 1.22, 0.305, 0.4, 0.39], [-0.68, 1.24, 0.275, 0.34, 0.35], [-0.83, 1.25, 0.21, 0.24, 0.27], [-0.91, 1.25, 0.07, 0.08, 0.1]]:
		rows.append([Vector3(0, q[1], q[0]), Vector3(q[2], q[3], q[4]), coat])
	var muscle := func(a: float, t: float) -> float:      # a furrow down the rump, a hollow at the flank
		return 1.0 - 0.05 * smoothstep(0.4, 0.1, t) * exp(-pow(wrapf(a - PI * 0.5, -PI, PI) * 4.0, 2.0)) - 0.035 * exp(-pow((t - 0.42) * 12.0, 2.0)) * absf(cos(a))
	clay.tube(rows, 18, Vector3.UP, 2, muscle)
	var neck := clay.v.size()
	clay.tube([[Vector3(0, 1.28, -0.52), Vector3(0.23, 0.33, 0.3), coat, 0, 1, 0.0], [Vector3(0, 1.47, -0.75), Vector3(0.175, 0.265, 0.26), coat, 0, 1, 0.35], [Vector3(0, 1.68, -0.92), Vector3(0.135, 0.215, 0.195), coat, 0, 1, 0.8], [Vector3(0, 1.87, -1.045), Vector3(0.105, 0.165, 0.155), coat, 1], [Vector3(0, 2.0, -1.12), Vector3(0.088, 0.11, 0.13), coat, 1]], 14, Vector3.UP, 2, Callable(), 2.0, 0)
	clay.tube([[Vector3(0, 2.045, -1.03), Vector3(0.05, 0.04, 0.05), coat, 1], [Vector3(0, 2.01, -1.09), Vector3(0.09, 0.09, 0.13), coat, 1], [Vector3(0, 1.925, -1.185), Vector3(0.103, 0.088, 0.155), coat, 1], [Vector3(0, 1.82, -1.3), Vector3(0.08, 0.07, 0.115), coat, 1], [Vector3(0, 1.73, -1.4), Vector3(0.064, 0.058, 0.078), coat.darkened(0.15), 1], [Vector3(0, 1.665, -1.47), Vector3(0.07, 0.06, 0.072), dark, 1], [Vector3(0, 1.62, -1.52), Vector3(0.057, 0.046, 0.052), dark, 1], [Vector3(0, 1.605, -1.538), Vector3(0.018, 0.016, 0.018), dark, 1]], 12, Vector3.UP, 2, Callable(), 2.3)
	var blaze := PackedVector3Array()
	for q in [[2.02, -1.185, 0.012], [1.965, -1.262, 0.03], [1.87, -1.362, 0.022], [1.775, -1.455, 0.02], [1.715, -1.522, 0.028]]:
		for x in [-1.0, 0.0, 1.0]:
			blaze.append(Vector3(x * q[2], q[0] - absf(x) * 0.003, q[1] + 0.006 - (0.004 if x == 0.0 else 0.0)))
	clay.sheet(blaze, 3, white, 1, true)
	for s in [-1.0, 1.0]:
		clay.tube([[Vector3(s * 0.06, 2.055, -1.05), Vector3(0.034, 0.02, 0.02), coat, 1], [Vector3(s * 0.075, 2.12, -1.055), Vector3(0.036, 0.018, 0.016), coat, 1], [Vector3(s * 0.078, 2.21, -1.075), Vector3(0.006, 0.006, 0.006), dark, 1]], 6, Vector3.FORWARD, 2)
		clay.ball(Vector3(s * 0.094, 1.955, -1.2), Vector3(0.014, 0.021, 0.025), Color(0.13, 0.1, 0.085), 7, 5, 1)
		clay.ball(Vector3(s * 0.052, 1.675, -1.498), Vector3(0.012, 0.018, 0.015), Color(0.16, 0.115, 0.095), 6, 4, 1)
		clay.ball(Vector3(s * 0.085, 1.985, -1.19), Vector3(0.022, 0.012, 0.035), coat, 7, 4, 1, Basis(Vector3.RIGHT, 0.7))
	for i in 9:      # locks of mane, all to the off side, and a forelock
		var t := i / 8.0
		var top := Vector3(0.0, lerpf(1.62, 2.09, t), lerpf(-0.5, -1.03, t) + 0.05 * sin(PI * t) + 0.012)
		var out := lerpf(0.2, 0.105, t)
		var b := 1 if t > 0.45 else 0
		var long := lerpf(0.34, 0.24, t) * (1.0 + 0.16 * sin(i * 2.6))
		clay.tube([[top + Vector3(-0.012, -0.012, 0), Vector3(0.028, 0.05, 0.05), mane, b], [top + Vector3(out * 0.55, -long * 0.2, -0.01), Vector3(0.03, 0.056, 0.056), mane.lightened(0.05), b], [top + Vector3(out * 1.02, -long * 0.6, -0.035), Vector3(0.022, 0.05, 0.05), mane, b], [top + Vector3(out * 1.1, -long, -0.05), Vector3(0.004, 0.012, 0.012), mane, b]], 6, Vector3.FORWARD, 1)
	clay.tube([[Vector3(0, 2.09, -1.04), Vector3(0.03, 0.03, 0.03), mane, 1], [Vector3(0.0, 2.08, -1.13), Vector3(0.036, 0.022, 0.02), mane, 1], [Vector3(0.01, 1.99, -1.235), Vector3(0.026, 0.012, 0.012), mane, 1], [Vector3(0.015, 1.92, -1.29), Vector3(0.006, 0.006, 0.006), mane, 1]], 6, Vector3.UP, 1)
	var hairs := func(a: float, t: float) -> float: return 1.0 + 0.16 * sin(a * 4.0 + t * 5.0) * smoothstep(0.1, 0.5, t)
	clay.tube([[Vector3(0, 1.5, 0.8), Vector3(0.045, 0.045, 0.045), mane, 2], [Vector3(0, 1.45, 0.94), Vector3(0.055, 0.055, 0.055), mane, 2], [Vector3(0, 1.22, 1.04), Vector3(0.075, 0.065, 0.065), mane, 2], [Vector3(0, 0.9, 1.08), Vector3(0.1, 0.075, 0.075), mane.lightened(0.04), 2], [Vector3(0, 0.6, 1.06), Vector3(0.075, 0.05, 0.05), mane, 2], [Vector3(0, 0.42, 1.05), Vector3(0.015, 0.012, 0.012), mane, 2]], 10, Vector3.BACK, 2, hairs)
	for end in 2:
		var from := clay.v.size()
		var ix0 := clay.ix.size()
		var b := 3 + end * 6
		if end == 0:
			clay.tube([[Vector3(0.15, 1.36, -0.52), Vector3(0.1, 0.14, 0.17), coat, 0, b, 0.3], [Vector3(0.19, 1.14, -0.52), Vector3(0.125, 0.165, 0.17), coat, 0, b, 0.7], [Vector3(0.195, 0.92, -0.5), Vector3(0.095, 0.115, 0.12), coat, b], [Vector3(0.19, 0.72, -0.5), Vector3(0.066, 0.075, 0.08), coat.darkened(0.15), b], [Vector3(0.19, 0.62, -0.51), Vector3(0.067, 0.078, 0.066), dark, b, b + 2, 0.5], [Vector3(0.19, 0.53, -0.5), Vector3(0.052, 0.054, 0.06), dark, b + 2], [Vector3(0.19, 0.35, -0.5), Vector3(0.046, 0.05, 0.058), dark, b + 2]], 10, Vector3.FORWARD, 1, Callable(), 2.0, 0)
		else:
			clay.tube([[Vector3(0.14, 1.42, 0.58), Vector3(0.13, 0.22, 0.24), coat, 0, b, 0.2], [Vector3(0.185, 1.18, 0.57), Vector3(0.155, 0.255, 0.265), coat, 0, b, 0.6], [Vector3(0.2, 0.98, 0.59), Vector3(0.13, 0.2, 0.2), coat, b], [Vector3(0.195, 0.8, 0.67), Vector3(0.08, 0.105, 0.115), coat, b], [Vector3(0.19, 0.64, 0.74), Vector3(0.06, 0.075, 0.085), coat.darkened(0.25), b, b + 2, 0.5], [Vector3(0.19, 0.53, 0.73), Vector3(0.053, 0.056, 0.064), dark, b + 2], [Vector3(0.19, 0.35, 0.71), Vector3(0.047, 0.052, 0.06), dark, b + 2]], 10, Vector3.FORWARD, 1, Callable(), 2.0, 0)
		var foot: Vector3 = LEGS[end][2]
		var feather := func(a: float, t: float) -> float: return 1.0 + 0.1 * sin(a * 6.0 + end) * smoothstep(0.2, 0.8, t) * smoothstep(1.0, 0.85, t)
		clay.tube([[foot + Vector3(0, 0.23, 0.005), Vector3(0.049, 0.052, 0.062), white.darkened(0.3), b + 2], [foot + Vector3(0, 0.12, 0.005), Vector3(0.07, 0.068, 0.092), white.darkened(0.06), b + 2], [foot + Vector3(0, 0.0, 0.0), Vector3(0.088, 0.085, 0.12), white, b + 2, b + 4, 0.5], [foot + Vector3(0, -0.08, -0.015), Vector3(0.118, 0.115, 0.145), white, b + 4], [foot + Vector3(0, -0.108, -0.02), Vector3(0.112, 0.108, 0.13), white.darkened(0.18), b + 4], [foot + Vector3(0, -0.1, -0.02), Vector3(0.07, 0.07, 0.07), white.darkened(0.4), b + 4]], 12, Vector3.FORWARD, 1, feather, 2.0, 0)
		var sole := foot.y + 0.02
		clay.tube([[foot + Vector3(0, -0.07, -0.02), Vector3(0.076, 0.085, 0.07), Color(0.3, 0.26, 0.21), b + 4], [foot + Vector3(0, -sole, -0.035), Vector3(0.1, 0.115, 0.085), Color(0.27, 0.23, 0.19), b + 4]], 10, Vector3.FORWARD, 1, Callable(), 2.0, 2)
		_pair(clay, from, ix0)
	clay.paint(0, func(p: Vector3, c: Color) -> Color:
		return c.lightened(0.05 * clampf(sin(p.z * 17.0 + p.y * 5.0) * sin(p.y * 19.0 + p.x * 13.0), 0.0, 1.0)).darkened(0.14 * smoothstep(1.02, 0.8, p.y) * smoothstep(0.4, 0.5, p.y)))
	_harness(clay)
	bones = Body.skeleton(self, clay.mesh(true), 15)
	_amble(0.0)

func _harness(clay: Body.Clay) -> void:
	var hide := Color(0.33, 0.225, 0.15)
	var tilt := Basis(Vector3.RIGHT, 0.62)
	for part in 2:         # a stuffed collar, and the wooden hames strapped to it
		var ring := []
		for i in 17:
			var a := TAU * i / 16.0
			var out := Vector3(sin(a) * 0.29, cos(a) * (0.4 if cos(a) > 0.0 else 0.37), 0) * (1.0 if part == 0 else 1.13)
			var at_ := Vector3(0, 1.41, -0.67) + tilt * (out + Vector3(0, 0, 0.0 if part == 0 else -0.045))
			var fat := 0.078 - 0.024 * maxf(0.0, cos(a))
			ring.append([at_, Vector3(fat, fat, fat) if part == 0 else Vector3(0.017, 0.017, 0.017), hide if part == 0 else Color(0.45, 0.35, 0.23)])
		clay.tube(ring, 8 if part == 0 else 5, tilt * Vector3.BACK, 1, Callable(), 2.0, 0)
	for s in [-1.0, 1.0]:
		clay.tube([[Vector3(s * 0.35, 1.25, -0.6), Vector3.ONE * 0.016, Color(0.48, 0.39, 0.26)], [Vector3(s * 0.37, 1.13, 0.2), Vector3.ONE * 0.016, Color(0.48, 0.39, 0.26)], [Vector3(s * 0.32, 1.0, 1.12), Vector3.ONE * 0.016, Color(0.48, 0.39, 0.26)]], 5, Vector3.UP, 2)
	clay.tube([[Vector3(-0.36, 1.0, 1.12), Vector3.ONE * 0.02, Color(0.45, 0.35, 0.22)], [Vector3(0, 1.0, 1.14), Vector3.ONE * 0.034, Color(0.45, 0.35, 0.22)], [Vector3(0.36, 1.0, 1.12), Vector3.ONE * 0.02, Color(0.45, 0.35, 0.22)]], 6, Vector3.UP, 2)
	# Back strap and belly band, and a halter on the head.
	var band := []
	for i in 21:
		var a := TAU * i / 20.0
		band.append([Vector3(sin(a) * 0.357, 1.2 + cos(a) * (0.343 if cos(a) > 0.0 else 0.436), 0.02), Vector3(0.006, 0.03, 0.03), hide])
	clay.tube(band, 4, Vector3.BACK, 1, Callable(), 2.0, 0)
	for q in [[Vector3(0, 1.755, -1.375), 0.074, 0.066, 0.088], [Vector3(0, 1.985, -1.12), 0.099, 0.1, 0.148]]:
		var strap := []
		var along := Basis(Vector3.RIGHT, -0.72)
		for i in 13:
			var a := TAU * i / 12.0
			strap.append([(q[0] as Vector3) + along * Vector3(sin(a) * q[1], 0.0, 0.0) + Vector3(0, 0.74, -0.67) * (cos(a) * (q[2] if cos(a) > 0.0 else q[3])), Vector3(0.005, 0.012, 0.012), hide, 1])
		clay.tube(strap, 4, Vector3(0, 0.67, 0.74), 1, Callable(), 2.0, 0)

func say(text: String, seconds := 0.0) -> void:
	if speech == null:
		speech = Shape.words(self, "", 0.17, Color(0.98, 0.94, 0.82), Vector3(0, tall / scale.y + 0.32, 0), true)
		speech.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		speech.outline_modulate = Color(0.1, 0.08, 0.06, 0.92)
		speech.outline_size = 22
		speech.width = 1500
		speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		speech.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		speech.no_depth_test = true
		speech.render_priority = 5
		speech.outline_render_priority = 4
	speech.text = text
	talk = seconds if seconds > 0.0 else 2.0 + text.length() * 0.055

func go(x: float, z: float) -> void:
	goal = Vector3(x, 0, z)

func turn_to(p: Vector3) -> void:
	facing = atan2(position.x - p.x, position.z - p.z)

func moving() -> bool:
	return goal != Vector3.INF

func _process(dt: float) -> void:
	beat += dt
	if talk > 0.0:
		talk -= dt
		var cam := get_viewport().get_camera_3d()
		if cam:
			# Keep words readable at any distance without letting them shrink away.
			speech.pixel_size = clampf(cam.global_position.distance_to(global_position), 3.0, 40.0) * 0.00042 / scale.y
		speech.modulate.a = clampf(talk * 2.0, 0.0, 1.0)
		speech.outline_modulate.a = speech.modulate.a * 0.92
	elif speech and speech.text:
		speech.text = ""
	if moving():
		var d := Vector2(goal.x - position.x, goal.z - position.z)
		if d.length() < 0.12:
			goal = Vector3.INF
		else:
			var step := d.normalized() * minf(speed * dt, d.length())
			position.x += step.x
			position.z += step.y
			facing = atan2(-d.x, -d.y)
			stride += dt * speed * (3.6 if is_horse else 5.4 / scale.y)
	position.y = lerpf(position.y, land.height(position.x, position.z), minf(1.0, dt * 9.0))
	rotation.y = lerp_angle(rotation.y, facing, minf(1.0, dt * 6.0))
	gait = move_toward(gait, 1.0 if moving() else 0.0, dt * 3.5)
	if is_horse:
		_amble(dt)
	else:
		_stand(dt)

# ---- how they move ----

## Where a foot is in its step: [forward, lift, pitch]. It is planted for `hold` of the time.
static func _step(cycle: float, reach: float, lift: float, hold: float) -> Vector3:
	var c := fposmod(cycle, 1.0)
	var heel := 0.62 * smoothstep(hold - 0.22, hold, c)
	if c < hold:
		return Vector3(lerpf(-reach, reach, c / hold), 0.11 * sin(heel), 0.2 * smoothstep(0.08, 0.0, c) - heel)
	var u := (c - hold) / (1.0 - hold)
	return Vector3(lerpf(reach, -reach, smoothstep(0.0, 1.0, u)), lerpf(0.11 * sin(0.62), 0.0, u) + lift * sin(PI * u), lerpf(-0.62, 0.2, smoothstep(0.0, 0.8, u)))

func _limb(bone: int, a0: Vector3, b0: Vector3, a: Vector3, b: Vector3, h0: Vector3, h: Vector3) -> Transform3D:
	var t := Body.turn(b0 - a0, h0, b - a, h)
	var out := Transform3D(t, a - t * a0)
	bones.set_bone_pose(bone, out)
	return out

func _stand(dt: float) -> void:
	if bones == null:
		return
	var g := smoothstep(0.0, 1.0, gait)
	var still := 1.0 - g
	var round_ := stride / TAU
	var working := 1.0 if rod and wade and not moving() else 0.0
	var thrust := maxf(0.0, sin(beat * 2.6)) * working
	# Weight goes slowly from one leg to the other, with a turn of the hips; walking, it rolls.
	var shift := clampf(sin(beat * 0.45) * 1.8, -1.0, 1.0) * 0.03 * still + 0.018 * g * sin(TAU * round_ + 0.6)
	var roll := -shift * 1.6
	var twist := 0.13 * g * cos(TAU * round_) + 0.05 * still * sin(beat * 0.31)
	var rise := -0.016 - 0.03 * g - 0.018 * g * cos(2.0 * TAU * (round_ - 0.05)) - 0.02 * working - 0.02 * thrust
	var hips := Body.about(Vector3(0, 0.93, 0), Basis(Vector3.UP, twist) * Basis(Vector3.BACK, roll))
	hips.origin += Vector3(shift, rise, -0.05 * thrust)
	bones.set_bone_pose(HIPS, hips)
	var breath := sin(beat * 1.5)
	var lean := 0.05 * g + 0.2 * working + 0.14 * thrust + 0.012 * breath + stoop
	var chest := hips * Body.about(Vector3(0, 1.0, 0.01), Basis(Vector3.UP, -twist * 1.9 - 0.32 * (1.0 if rod else 0.0)) * Basis(Vector3.BACK, -roll * 1.5) * Basis(Vector3.RIGHT, -lean))
	var swell := Vector3(1.0 + 0.008 * breath, 1.0 + 0.004 * breath, 1.0 + 0.016 * breath)
	bones.set_bone_pose(CHEST, chest * Transform3D(Basis.from_scale(swell), Vector3(0, 1.25, 0) * (Vector3.ONE - swell)))
	# Heads follow you when you come near, or wander.
	var want := 0.25 * sin(beat * 0.23) + 0.1 * sin(beat * 0.71)
	var nod := 0.04 * sin(beat * 0.37) + 0.22 * working
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam and working == 0.0:
		var to := to_local(cam.global_position)
		if to.length() * scale.y < 5.0 and to.z < 0.4:
			want = clampf(atan2(-to.x, -to.z), -1.0, 1.0)
			nod = clampf((1.58 - to.y) * 0.35, -0.2, 0.25)
	look = lerpf(look, want, 1.0 - exp(-dt * 3.0))
	bones.set_bone_pose(HEAD, chest * Body.about(NECK, Basis(Vector3.UP, look + 0.32 * (1.0 if rod else 0.0)) * Basis(Vector3.RIGHT, lean * 0.8 - nod)))
	var thigh := [0.0, 0.0]
	for i in 2:
		var side := Vector3(-1.0 if i == 0 else 1.0, 1, 1)
		# Leg: the foot is placed first and the knee follows.
		var hip := hips * (HIP * side)
		var foot := _step(round_ + i * 0.5, pace / scale.y, 0.07, 0.6) * g
		var ankle := ANKLE * side + Vector3(side.x * (0.03 + 0.03 * working) * still, foot.y, foot.x + (side.x * 0.035 - 0.2 * side.x * working) * still)
		var pole := Vector3(side.x * 0.22, 0, -1)
		var knee := Body.elbow(hip, ankle, HIP.distance_to(KNEE), KNEE.distance_to(ANKLE), pole)
		thigh[i] = atan2(hip.z - knee.z, hip.y - knee.y)
		_limb(THIGH + i, HIP * side, KNEE * side, hip, knee, Vector3.FORWARD, pole)
		_limb(SHIN + i, KNEE * side, ANKLE * side, knee, ankle, Vector3.FORWARD, pole)
		var tread := Basis(Vector3.UP, -side.x * 0.17) * Basis(Vector3.RIGHT, foot.z)
		bones.set_bone_pose(FOOT + i, Transform3D(tread, ankle - tread * (ANKLE * side)))
		# Arm: hanging, at the hip, in the belt, swinging, or on the rod.
		var shoulder := chest * (SHOULDER * side)
		var hang := shoulder + Vector3(side.x * 0.075, -0.522, -0.05 + 0.01 * sin(beat * 0.9 + i))
		var bend := Vector3(side.x * 0.35, 0, 1)
		if habit == 1 and i == 1:
			hang = hips * Vector3(0.196, 0.985, 0.03)
			bend = Vector3(1, 0, 0.45)
		elif habit == 2:
			hang = hips * Vector3(side.x * 0.115, 1.02, -0.135)
			bend = Vector3(side.x, 0, 0.7)
		var arm := cos(TAU * (round_ + i * 0.5))
		var swing := shoulder + Vector3(side.x * 0.07, -0.515 + 0.045 * absf(arm), 0.2 * arm - 0.06)
		var wrist := hang.lerp(swing, g)
		bend = bend.lerp(Vector3(side.x * 0.3, 0, 1), g)
		var held := Vector3.ZERO
		if rod:
			held = rod.transform * ROD_A.lerp(ROD_B, 0.29 if i == 0 else 0.145)
			wrist = held + Vector3(0.0, 0.06, 0.04)
			bend = Vector3(side.x, -0.5, 0.5)
		var upper := SHOULDER.distance_to(ELBOW)
		var lower := ELBOW.distance_to(WRIST)
		var joint := Body.elbow(shoulder, wrist, upper, lower, bend)
		if rod:       # bring the closed fist, not the wrist, to the pole
			var way := (ROD_B - ROD_A).normalized()
			var d := (wrist - joint).normalized().lerp((wrist - joint).slide(way).normalized(), 0.75)
			var palm := Body.turn(KNUCKLE * side - WRIST * side, Vector3.FORWARD, d, way)
			wrist = held - palm * (Vector3(-0.034, -0.094, 0.0) * side)
			joint = Body.elbow(shoulder, wrist, upper, lower, bend)
			wrist = joint + (wrist - joint).normalized() * lower
			bones.set_bone_pose(PALM + i, Transform3D(palm, wrist - palm * (WRIST * side)))
			bones.set_bone_pose(FIST + i, Transform3D(palm, wrist - palm * (WRIST * side)) * Body.about(KNUCKLE * side, Basis(Vector3.BACK, -side.x * 1.45)))
		# The front of the sleeve stays turned from the way the elbow bends.
		_limb(ARM + i, SHOULDER * side, ELBOW * side, shoulder, joint, Vector3.FORWARD, -bend.slide(Vector3.RIGHT) if absf(bend.x) < 0.9 else Vector3(-side.x * 0.8, 0, -0.6))
		var fore := _limb(FORE + i, ELBOW * side, WRIST * side, joint, wrist, Vector3.FORWARD, Vector3(-side.x * (0.9 if absf(bend.x) > 0.9 else 0.15), 0, -1))
		if not rod:
			bones.set_bone_pose(PALM + i, fore)
			bones.set_bone_pose(FIST + i, fore * Body.about(KNUCKLE * side, Basis(Vector3.BACK, -side.x * (0.25 if habit != 2 or g > 0.5 else 0.9))))
	# The skirts of a coat or petticoat: the front goes with the leg that is forward, the back with the other.
	var hinge := Vector3(0, 0.93, 0)
	bones.set_bone_pose(FLAP_FRONT, hips * Body.about(hinge, Basis(Vector3.RIGHT, maxf(maxf(thigh[0], thigh[1]), 0.0) * 0.9)))
	bones.set_bone_pose(FLAP_BACK, hips * Body.about(hinge, Basis(Vector3.RIGHT, minf(minf(thigh[0], thigh[1]), 0.0) * 0.75)))

func _amble(_dt: float) -> void:
	if bones == null:
		return
	var g := smoothstep(0.0, 1.0, gait)
	var round_ := stride / TAU
	var trunk := Transform3D(Basis(Vector3.BACK, 0.02 * g * sin(TAU * round_)), Vector3(0, -0.015 - 0.015 * g * cos(2.0 * TAU * round_) + 0.004 * sin(beat * 1.1), 0))
	bones.set_bone_pose(0, trunk)
	var nod := 0.07 * g * sin(2.0 * TAU * round_ + 0.8) - 0.1 * g + (1.0 - g) * (0.06 * sin(beat * 0.33) - 0.05)
	bones.set_bone_pose(1, trunk * Body.about(Vector3(0, 1.5, -0.68), Basis(Vector3.UP, (1.0 - g) * 0.12 * sin(beat * 0.21)) * Basis(Vector3.RIGHT, nod)))
	var flick := pow(maxf(0.0, sin(beat * 0.6)), 6.0)
	bones.set_bone_pose(2, trunk * Body.about(Vector3(0, 1.48, 0.93), Basis(Vector3.BACK, 0.06 * sin(beat * 0.8) + 0.4 * flick * sin(beat * 5.0)) * Basis(Vector3.RIGHT, 0.05 * g * sin(2.0 * TAU * round_))))
	for end in 2:
		for i in 2:
			var side := Vector3(-1.0 if i == 0 else 1.0, 1, 1)
			var b := 3 + end * 6 + i
			var top: Vector3 = LEGS[end][0] * side
			var mid: Vector3 = LEGS[end][1] * side
			var low: Vector3 = LEGS[end][2] * side
			var foot := _step(round_ + i * 0.5 + (0.0 if end == 1 else 0.25), 0.34, 0.1, 0.64) * g
			var rest := (1.0 - g) * smoothstep(0.2, 0.5, sin(beat * 0.17 + i * PI)) if end == 1 else 0.0       # a hind foot eased
			var hip := trunk * top
			var to := low + Vector3(0, foot.y * 0.8 + rest * 0.05, foot.x - rest * 0.1)
			var pole := Vector3(0, 0, -1 if end == 0 else 1)
			var knee := Body.elbow(hip, to, top.distance_to(mid), mid.distance_to(low), pole)
			_limb(b, top, mid, hip, knee, pole, pole)
			_limb(b + 2, mid, low, knee, to, pole, pole)
			var tread := Basis(Vector3.RIGHT, foot.z * 0.8 - rest * 0.45)
			bones.set_bone_pose(b + 4, Transform3D(tread, to - tread * low))
