extends "res://scripts/folk.gd"
## Somebody of the village: a woman in gown, apron and coif, a man or a child, who can also sit, kneel and work with the hands.
## A made body (models/<name>.glb) is worn instead if there is one, as for everybody.

var woman := false
var girl := false
var pose := ""               # "", "sit" or "kneel"
var floor_ := INF            # what they sit or kneel on, if not the ground
var hands := Callable()      # hands(beat) -> [left wrist, right wrist], in the body's own measure, while they work
var held: Node3D             # what goes with the right hand
var bare := false            # his hat is off, being in church
var straw := false           # a hat over the coif
var bow := 0.0               # how far the head is down

const DROP := {"sit": 0.305, "kneel": 0.425}      # how much lower the hips are than in standing

static func make(land_: Node3D, parent: Node3D, p: Vector2) -> Node3D:
	var f: Node3D = load("res://scripts/villager.gd").new()
	f.land = land_
	parent.add_child(f)
	f.position = Vector3(p.x, land_.height(p.x, p.y), p.y)
	return f

## Coat (or gown), breeches (or apron), hat (or coif), height.
func dress(name_: String, one: Color, two: Color, three: Color, tall_: float) -> void:
	who = name_
	if Figure.has(name_):
		be(name_)
		return
	person(one, two, three, tall_)

func person(coat_: Color, two: Color, hat: Color, tall_ := 1.7) -> void:
	if not woman:
		super.person(coat_, two, hat, tall_)
		return
	tall = tall_
	scale = Vector3.ONE * tall / 1.7
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(who + coat_.to_html())
	var stout := rng.randf_range(0.92, 1.2)
	habit = 1 if rng.randf() < 0.6 else 2
	var clay := Body.Clay.new()
	_legs(clay, LINEN.darkened(0.2), 0.8, false)
	_arms(clay, LINEN, coat_, 0.86, false)
	_gown(clay, coat_, two, stout)
	_head(clay, HAIR[rng.randi() % HAIR.size()], hat, true, rng)
	bones = Body.skeleton(self, clay.mesh(true, true), COUNT, Body.stuff(THREAD, SATIN))
	_stand(0.0)

func _gown(clay: Body.Clay, cloth: Color, apron: Color, stout: float) -> void:
	var from := clay.v.size()
	var rows := []
	for q in [[0.1, 0.3, 0.275, 0.3, 0.0], [0.35, 0.272, 0.24, 0.268, 0.0], [0.65, 0.235, 0.195, 0.226, 0.002], [0.88, 0.2, 0.152, 0.182, 0.004], [0.98, 0.17, 0.124, 0.142, 0.004], [1.04, 0.14, 0.106, 0.106, 0.002]]:
		rows.append([Vector3(0, q[0], q[4]), Vector3(q[1] * lerpf(1.0, stout, 0.6), q[2] * lerpf(1.0, stout, 0.7), q[3] * lerpf(1.0, stout, 0.6)), cloth, HIPS])
	clay.kind = Body.TWILL
	var fold := func(a: float, t: float) -> float:
		var low := smoothstep(1.0, 0.1, t)
		return 1.0 + low * (0.05 * sin(a * 11.0 + 0.5) + 0.028 * sin(a * 7.0 + t * 3.0)) + 0.01 * sin(a * 23.0) * smoothstep(0.6, 1.0, t)
	clay.tube(rows, 44, Vector3.FORWARD, 2, fold, 2.1, 0)
	clay.tube([[Vector3(0, 0.1, 0), Vector3(0.294, 0.27, 0.294), cloth.darkened(0.45), HIPS], [Vector3(0, 0.4, 0), Vector3(0.18, 0.15, 0.18), cloth.darkened(0.6), HIPS]], 24, Vector3.FORWARD, 1, fold, 2.1, 2)
	var skirt := func(p: Vector3) -> Array: return [HIPS, THIGH + (1 if p.x > 0.0 else 0), smoothstep(0.92, 0.45, p.y) * 0.5 * smoothstep(0.0, 0.12, absf(p.x))]
	clay.paint(from, func(p: Vector3, c: Color) -> Color:
		return c.darkened(0.22 * smoothstep(0.32, 0.1, p.y) + 0.09 * clampf(sin(p.x * 31.0 + p.y * 9.0) * sin(p.z * 27.0), 0.0, 1.0)))
	# The apron, from the waist to the shin, a little to one side as it always is.
	var pts := PackedVector3Array()
	for i in 10:
		var y := lerpf(1.03, 0.3, i / 9.0)
		for k in 9:
			var u := k / 4.0 - 1.0
			var a := PI * 0.5 + u * lerpf(0.72, 0.62, i / 9.0) + 0.08
			var lo: Array = rows[0]
			var hi: Array = rows[1]
			for r in rows.size() - 1:
				if y >= rows[r][0].y and y <= rows[r + 1][0].y + 0.001:
					lo = rows[r]
					hi = rows[r + 1]
			var size: Vector3 = lo[1].lerp(hi[1], clampf((y - lo[0].y) / (hi[0].y - lo[0].y), 0.0, 1.0))
			var t := clampf((y - 0.1) / 0.94, 0.0, 1.0)
			var g: float = fold.call(a, t) + 0.045 + 0.015 * sin(a * 9.0)
			pts.append(Vector3(cos(a) * size.x, y, -sin(a) * size.y) * Vector3(g, 1, g))
	clay.kind = Body.LINEN
	clay.sheet(pts, 9, apron, 0, true)
	clay.bind(from, skirt)
	clay.kind = Body.TWILL
	# The bodice, laced in front, over a shift.
	from = clay.v.size()
	var b := lerpf(1.0, stout, 0.8)
	var body_ := []
	for q in [[1.0, 0.147, 0.112, 0.108, 0.002], [1.06, 0.138, 0.106, 0.1, 0.002], [1.14, 0.148, 0.122, 0.102, 0.002], [1.225, 0.158, 0.146, 0.108, 0.004], [1.29, 0.163, 0.138, 0.112, 0.006], [1.35, 0.163, 0.102, 0.108, 0.01], [1.395, 0.145, 0.075, 0.088, 0.013]]:
		body_.append([Vector3(0, q[0], q[4]), Vector3(q[1] * b, q[2] * b, q[3] * b), cloth.darkened(0.12), HIPS, CHEST, smoothstep(0.98, 1.15, q[0])])
	clay.tube(body_, 26, Vector3.FORWARD, 2, Callable(), 2.15, 0)
	clay.kind = Body.LINEN
	clay.tube([[Vector3(0, 1.385, 0.013), Vector3(0.148, 0.078, 0.09) * b, LINEN, CHEST], [Vector3(0, 1.42, 0.014), Vector3(0.108, 0.064, 0.076), LINEN, CHEST], [Vector3(0, 1.452, 0.014), Vector3(0.062, 0.054, 0.058), LINEN, CHEST]], 22, Vector3.FORWARD, 2, Callable(), 2.1, 0)
	for i in 6:
		var y := 1.05 + i * 0.045
		var out: float = lerpf(0.108, 0.142, smoothstep(1.04, 1.24, y)) * b + 0.002
		for s: float in [-1.0, 1.0]:
			clay.tube([[Vector3(-s * 0.016, y, -out), Vector3.ONE * 0.0028, LINEN, CHEST], [Vector3(s * 0.016, y + 0.03, -out - 0.002), Vector3.ONE * 0.0028, LINEN, CHEST]], 4, Vector3.FORWARD)
	# A kerchief about the shoulders, its ends tucked in.
	var scarf := PackedVector3Array()
	for i in 17:
		var a := lerpf(0.1, TAU - 0.1, i / 16.0)
		var d := Vector3(sin(a), 0, -cos(a))
		var fore := exp(-pow((minf(a, TAU - a) - 0.3) * 2.0, 2.0))
		scarf.append(Vector3(0, 1.472 - fore * 0.03, 0.014) + d * Vector3(0.062, 0, 0.06))
		scarf.append(Vector3(0, 1.436 - fore * 0.05, 0.014) + d * Vector3(0.118, 0, 0.09))
		scarf.append(Vector3(0, 1.36 - fore * 0.09 - 0.03 * absf(cos(a)), 0.012) + d * Vector3(0.186, 0, 0.128 + fore * 0.02) * b)
	clay.sheet(scarf, 3, LINEN.lightened(0.1), CHEST, true)

## Rolled back from the brow, and the rest up under the coif.
func _hair(clay: Body.Clay, low: Vector3, hair: Color, lad: bool, long: float, rng: RandomNumberGenerator) -> void:
	if not woman:
		super._hair(clay, low, hair, lad, long, rng)
		return
	var row := []
	for i in 11:
		var a := lerpf(-1.45, 1.45, i / 10.0)
		row.append([low + Vector3(sin(a) * 0.075, 0.176 - 0.052 * a * a * 0.48, 0.016 - cos(a) * 0.088), Vector3(0.016, 0.014, 0.014), hair.lightened(0.06 * (i % 2)), HEAD])
	clay.tube(row, 8, Vector3.UP, 2)

func _hat(clay: Body.Clay, at_: Vector3, hat: Color, lad: bool, rng: RandomNumberGenerator) -> void:
	if bare:
		return
	if not woman:
		super._hat(clay, at_, hat, lad, rng)
		return
	var low := at_ - Vector3(0, 0.152, 0.004)
	clay.kind = Body.LINEN
	var pleat := func(a: float, t: float) -> float: return 1.0 + 0.025 * sin(a * 16.0) * smoothstep(0.7, 0.0, t)
	clay.tube([[low + Vector3(0, 0.088, 0.052), Vector3(0.071, 0.02, 0.062), hat, HEAD], [low + Vector3(0, 0.12, 0.036), Vector3(0.0835, 0.044, 0.082), hat, HEAD], [low + Vector3(0, 0.165, 0.026), Vector3(0.0855, 0.082, 0.086), hat, HEAD], [low + Vector3(0, 0.205, 0.022), Vector3(0.071, 0.073, 0.074), hat, HEAD], [low + Vector3(0, 0.236, 0.022), Vector3(0.04, 0.042, 0.043), hat, HEAD], [low + Vector3(0, 0.244, 0.022), Vector3(0.004, 0.004, 0.004), hat, HEAD]], 24, Vector3.FORWARD, 2, pleat)
	clay.ball(low + Vector3(0, 0.125, 0.112), Vector3(0.042, 0.038, 0.03), hat.darkened(0.05), 12, 8, HEAD)
	if straw:
		var gold := Color(0.72, 0.58, 0.33)
		clay.tube([[low + Vector3(0, 0.196, 0.018), Vector3(0.2, 0.19, 0.19), gold.darkened(0.1), HEAD], [low + Vector3(0, 0.206, 0.018), Vector3(0.1, 0.1, 0.1), gold, HEAD], [low + Vector3(0, 0.258, 0.018), Vector3(0.086, 0.086, 0.086), gold, HEAD], [low + Vector3(0, 0.266, 0.018), Vector3(0.01, 0.01, 0.01), gold.lightened(0.05), HEAD]], 24, Vector3.FORWARD, 1, Callable(), 2.0, 2)

# ---- sitting, kneeling, working ----

func _process(dt: float) -> void:
	super._process(dt)
	if pose != "" or floor_ != INF:
		position.y = (floor_ if floor_ != INF else land.height(position.x, position.z)) - float(DROP.get(pose, 0.0)) * scale.y

func _stand(dt: float) -> void:
	super._stand(dt)
	if bones == null or moving():
		return
	var chest := bones.get_bone_pose(CHEST)
	if pose != "":
		var hips := bones.get_bone_pose(HIPS)
		for i in 2:
			var side := Vector3(-1.0 if i == 0 else 1.0, 1, 1)
			var hip := hips * (HIP * side)
			var knee: Vector3
			var ankle: Vector3
			if pose == "sit":
				knee = Vector3(side.x * 0.13, 0.78, hip.z - 0.385)
				ankle = Vector3(side.x * 0.12, 0.39, knee.z + 0.02 - 0.07 * i)
			else:
				knee = Vector3(side.x * 0.09, 0.478, hip.z - 0.04)
				ankle = Vector3(side.x * 0.07, 0.5, knee.z + 0.388)
			var pole := Vector3(0, 0.2, -1) if pose == "sit" else Vector3(0, -1, -0.1)
			_limb(THIGH + i, HIP * side, KNEE * side, hip, knee, Vector3.FORWARD, Vector3.UP if pose == "sit" else Vector3.FORWARD)
			_limb(SHIN + i, KNEE * side, ANKLE * side, knee, ankle, Vector3.FORWARD, pole)
			var tread := Basis() if pose == "sit" else Basis(Vector3.RIGHT, 1.35)
			bones.set_bone_pose(FOOT + i, Transform3D(tread, ankle - tread * (ANKLE * side)))
	if bow > 0.0:
		bones.set_bone_pose(HEAD, chest * Body.about(NECK, Basis(Vector3.RIGHT, -bow - 0.03 * sin(beat * 0.6))))
	if hands.is_valid():
		var both: Array = hands.call(beat)
		for i in 2:
			_reach(i, chest, both[i])
		if held:
			held.position = both[1]

## Bring a wrist to a place, the elbow out and down.
func _reach(i: int, chest: Transform3D, wrist: Vector3) -> void:
	var side := Vector3(-1.0 if i == 0 else 1.0, 1, 1)
	var shoulder := chest * (SHOULDER * side)
	var upper := SHOULDER.distance_to(ELBOW)
	var lower := ELBOW.distance_to(WRIST)
	var joint := Body.elbow(shoulder, wrist, upper, lower, Vector3(side.x * 0.7, -0.8, 0.25))
	wrist = joint + (wrist - joint).normalized() * lower
	_limb(ARM + i, SHOULDER * side, ELBOW * side, shoulder, joint, Vector3.FORWARD, Vector3(-side.x * 0.8, 0, -0.6))
	var fore := _limb(FORE + i, ELBOW * side, WRIST * side, joint, wrist, Vector3.FORWARD, Vector3(-side.x * 0.4, 0.5, -1))
	bones.set_bone_pose(PALM + i, fore)
	bones.set_bone_pose(FIST + i, fore * Body.about(KNUCKLE * side, Basis(Vector3.BACK, -side.x * 0.8)))
