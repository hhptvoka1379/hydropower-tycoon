extends Node3D
## The jam, the buildings, Pike's stall and everyone standing about.

const Shape := preload("res://scripts/shape.gd")
const Folk := preload("res://scripts/folk.gd")
const BARK := Color(0.25, 0.2, 0.15)
const CUTEND := Color(0.55, 0.42, 0.26)
const STONE := Color(0.46, 0.43, 0.37)
const THATCH := Color(0.42, 0.34, 0.21)
const LIME := Color(0.68, 0.62, 0.5)
const OAK := Color(0.29, 0.22, 0.16)

var land: Node3D
var great: Node3D          # the big log the horse can shift
var fouling: Array[Node3D] = []
var satchel: Node3D
var mill_wheel: Node3D
var lads: Array[Node3D] = []
var bram: Node3D
var horse: Node3D
var pike: Node3D
var tomas: Node3D
var spill: Array[CPUParticles3D] = []

func _ready() -> void:
	land = get_parent().get_node("Land")
	_jam()
	_mill()
	_house(land.spot("cottage"), -0.5, true)
	_church(land.spot("church"))
	_stall(land.spot("stall"))
	_people()

func _body(parent: Node3D, kind: String, shape: Shape3D, xf := Transform3D()) -> void:
	var b := StaticBody3D.new()
	b.set_meta("kind", kind)
	b.set_meta("thing", parent)
	var c := CollisionShape3D.new()
	c.shape = shape
	c.transform = xf
	b.add_child(c)
	parent.add_child(b)

func _log(a: Vector3, b: Vector3, r: float, kind: String, seed_: int) -> Node3D:
	var n := Node3D.new()
	add_child(n)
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
	var cap := CapsuleShape3D.new()
	cap.radius = r * 1.1
	cap.height = l
	_body(n, kind, cap)
	return n

func _brush(p: Vector3, size: float, kind: String, r: RandomNumberGenerator) -> Node3D:
	var n := Node3D.new()
	n.position = p
	add_child(n)
	for i in 4:
		Shape.put(n, Shape.blob(0.3, i), Color(0.3, 0.29, 0.15).lerp(Color(0.42, 0.33, 0.17), r.randf()),
			Vector3(r.randf_range(-0.4, 0.4), r.randf_range(-0.12, 0.12), r.randf_range(-0.3, 0.3)) * size, Vector3(0, r.randf() * 360.0, 0), Vector3(0.7, 0.36, 0.6) * size)
	for i in 16:
		var d := Vector3(r.randf_range(-1, 1), r.randf_range(-0.2, 0.75), r.randf_range(-1, 1)).normalized() * r.randf_range(0.45, 0.85) * size
		Shape.rod(n, d * 0.2, d, 0.016, 0.005, BARK.darkened(0.15), 4)
		if i % 2:
			Shape.put(n, Shape.blob(0.2, 1), Color(0.44, 0.47, 0.2).lerp(Color(0.62, 0.43, 0.19), r.randf()), d, Vector3(r.randf() * 90.0, r.randf() * 360.0, 0), Vector3(0.16, 0.035, 0.1) * size)
	var s := SphereShape3D.new()
	s.radius = 0.5 * size
	_body(n, kind, s)
	return n

func _jam() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 21
	var z: float = land.layout.jam[1]
	var x: float = land.cx(z)
	for i in 21:
		var t := i / 20.0
		var y := -1.45 + t * 1.5
		var half := lerpf(2.6, 4.6, t) * r.randf_range(0.75, 1.05)
		var zz := z + r.randf_range(-0.9, 0.9) * (1.15 - t * 0.5)
		var tilt := r.randf_range(-0.3, 0.3)
		var skew := r.randf_range(-1.5, 1.5)
		_log(Vector3(x - half, y - tilt, zz - skew), Vector3(x + half, y + tilt, zz + skew), r.randf_range(0.13, 0.27), "log", i)
	for i in 9:   # timber that came down end first
		var px := x + r.randf_range(-3.2, 3.2)
		var py := r.randf_range(-1.0, 0.1)
		_log(Vector3(px, py - 0.4, z + r.randf_range(0.7, 1.9)), Vector3(px + r.randf_range(-0.8, 0.8), py + r.randf_range(0.2, 0.7), z - r.randf_range(1.2, 2.6)), r.randf_range(0.1, 0.19), "log", i + 40)
	great = _log(Vector3(x - 2.4, -0.35, z + 0.25), Vector3(x + 5.9, 0.75, z + 0.95), 0.37, "great", 4)
	for i in 13:
		_brush(Vector3(x + r.randf_range(-3.9, 3.9), r.randf_range(-0.5, 0.25), z + r.randf_range(-1.6, 1.3)), r.randf_range(0.8, 1.35), "brush", r)
	for t in [0.56, 0.71, 0.86]:      # all within arm’s reach of the near bank
		fouling.append(_brush(Vector3(x - 2.4, -0.35, z + 0.25).lerp(Vector3(x + 5.9, 0.75, z + 0.95), t) + Vector3(0, 0.3, 0.1), 1.0, "fouling", r))
	for i in 5:
		spill.append(_spray(Vector3(x - 2.6 + i * 1.3, -0.62, z + 1.15), 26, 0.55))

func _spray(p: Vector3, count: int, power: float) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.position = p
	c.amount = count
	c.lifetime = 0.75
	c.direction = Vector3(0, 0.05, 1)
	c.spread = 16.0
	c.initial_velocity_min = power
	c.initial_velocity_max = power * 2.2
	c.gravity = Vector3(0, -5.5, 0)
	c.scale_amount_min = 0.5
	c.scale_amount_max = 1.4
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(0.35, 0.05, 0.1)
	c.mesh = Shape.blob(0.2, 0)
	c.mesh = c.mesh.duplicate()
	c.mesh.surface_set_material(0, Shape.mat(Color(0.62, 0.66, 0.62)))
	c.scale_amount_min = 0.05
	c.scale_amount_max = 0.13
	add_child(c)
	return c

func _gable(n: Node3D, w: float, d: float, y: float, rise: float, c: Color, over := 0.35) -> void:
	var slope := atan2(rise, w * 0.5 + over)
	var l := sqrt(pow(w * 0.5 + over, 2) + rise * rise)
	for s in [-1.0, 1.0]:
		Shape.box(n, Vector3(l, 0.24, d + over * 2.0), c.darkened(0.06 if s > 0 else 0.0), Vector3(s * (w * 0.25 + over * 0.5), y + rise * 0.5, 0), Vector3(0, 0, -s * rad_to_deg(slope)))
	var pr := PrismMesh.new()
	pr.size = Vector3(w, rise * w / (w + over * 2.0), d)
	Shape.put(n, Shape.flat(pr), LIME, Vector3(0, y + pr.size.y * 0.5, 0))

func _house(p: Vector2, yaw: float, ruin: bool, w := 5.2, d := 7.4, tall := 2.5) -> Node3D:
	var n := Node3D.new()
	n.position = Vector3(p.x, land.height(p.x, p.y) - 0.15, p.y)
	n.rotation.y = yaw
	add_child(n)
	Shape.box(n, Vector3(w + 0.2, 0.7, d + 0.2), STONE, Vector3(0, 0.2, 0))
	Shape.box(n, Vector3(w, tall, d), LIME.darkened(0.12 if ruin else 0.0), Vector3(0, tall * 0.5 + 0.3, 0))
	_gable(n, w, d, tall + 0.3, w * 0.52, THATCH.darkened(0.22 if ruin else 0.0))
	for sx in [-1.0, 1.0]:
		for i in 5:
			Shape.box(n, Vector3(0.16, tall, 0.17), OAK, Vector3(sx * w * 0.5, tall * 0.5 + 0.3, (i / 4.0 - 0.5) * d))
		Shape.box(n, Vector3(0.17, 0.16, d), OAK, Vector3(sx * w * 0.5, tall * 0.62 + 0.3, 0))
	for sz in [-1.0, 1.0]:
		for i in 4:
			Shape.box(n, Vector3(0.17, tall, 0.16), OAK, Vector3((i / 3.0 - 0.5) * w, tall * 0.5 + 0.3, sz * d * 0.5))
	Shape.box(n, Vector3(0.12, 1.75, 0.95), OAK.darkened(0.2), Vector3(-w * 0.5 - 0.04, 1.15, 0.6), Vector3(0, 24 if ruin else 0, 0))
	for z in [-2.2, 2.6]:
		Shape.box(n, Vector3(0.12, 0.6, 0.7), Color(0.11, 0.1, 0.09), Vector3(-w * 0.5 - 0.03, 1.7, z))
	if ruin:
		Shape.box(n, Vector3(1.6, 0.05, 1.5), Color(0.08, 0.07, 0.06), Vector3(-1.45, tall + 1.42, -1.6), Vector3(0, 0, 41))
		for i in 4:
			Shape.box(n, Vector3(2.0, 0.09, 0.09), OAK, Vector3(-1.45, tall + 1.47, -2.2 + i * 0.4), Vector3(0, 0, 41))
	else:
		Shape.box(n, Vector3(0.9, 2.6, 0.9), STONE, Vector3(0.4, tall + 2.6, d * 0.32))
	return n

func _mill() -> void:
	var p: Vector2 = land.spot("mill")
	_house(p, 0.0, false, 6.4, 9.0, 4.6)
	var x: float = land.cx(p.y) - 3.9
	mill_wheel = Node3D.new()
	mill_wheel.position = Vector3(x, 0.75, p.y)
	add_child(mill_wheel)
	Shape.rod(mill_wheel, Vector3(-3.4, 0, 0), Vector3(0.7, 0, 0), 0.16, 0.16, OAK, 8)
	for i in 14:
		var a := i * TAU / 14.0
		var b := (i + 1) * TAU / 14.0
		var u := Vector3(0, cos(a), sin(a))
		var v := Vector3(0, cos(b), sin(b))
		for s in [-0.5, 0.5]:
			Shape.rod(mill_wheel, Vector3(s, 0, 0) + u * 2.1, Vector3(s, 0, 0) + v * 2.1, 0.07, 0.07, OAK.lightened(0.1), 4)
			if i % 2 == 0:
				Shape.rod(mill_wheel, Vector3(s, 0, 0), Vector3(s, 0, 0) + u * 2.1, 0.06, 0.06, OAK.lightened(0.06), 4)
		var pad := Shape.box(mill_wheel, Vector3(1.05, 0.6, 0.06), OAK.lightened(0.2), u * 2.15)
		pad.rotation.x = a

func _church(p: Vector2) -> void:
	var n := Node3D.new()
	n.position = Vector3(p.x, land.height(p.x, p.y) - 0.3, p.y)
	n.rotation.y = 0.35
	add_child(n)
	Shape.box(n, Vector3(6, 4.6, 12), STONE, Vector3(0, 2.3, 0))
	_gable(n, 6, 12, 4.6, 2.6, Color(0.38, 0.35, 0.33), 0.3)
	Shape.box(n, Vector3(4.6, 11.5, 4.6), STONE.lightened(0.05), Vector3(0, 5.7, 7.6))
	Shape.put(n, Shape.tube(3.1, 0.05, 5.5, 4), Color(0.36, 0.33, 0.31), Vector3(0, 14.2, 7.6), Vector3(0, 45, 0))
	for y in [4.0, 8.8]:
		Shape.box(n, Vector3(4.7, 1.5, 0.8), Color(0.13, 0.12, 0.11), Vector3(0, y, 7.6))

func _stall(p: Vector2) -> void:
	var n := Node3D.new()
	n.position = Vector3(p.x, land.height(p.x, p.y), p.y)
	n.rotation.y = -PI * 0.5
	add_child(n)
	for x in [-1.25, 1.25]:
		for z in [-0.6, 0.6]:
			Shape.rod(n, Vector3(x, -0.2, z), Vector3(x, 2.15 + z * 0.3, z), 0.045, 0.04, OAK, 6)
	Shape.box(n, Vector3(2.9, 0.05, 1.7), Color(0.6, 0.42, 0.3), Vector3(0, 2.2, 0), Vector3(-17, 0, 0))
	Shape.box(n, Vector3(2.6, 0.07, 0.85), Color(0.5, 0.37, 0.23), Vector3(0, 0.88, 0.35))
	Shape.box(n, Vector3(2.55, 0.8, 0.05), Color(0.43, 0.31, 0.2), Vector3(0, 0.46, 0.74))
	Shape.box(n, Vector3(1.75, 0.42, 0.05), Color(0.27, 0.2, 0.14), Vector3(0, 1.98, 0.93))
	Shape.words(n, "Pike’s Wares", 0.27, Color(0.93, 0.86, 0.68), Vector3(0, 1.985, 0.965))
	for i in 5:
		Shape.put(n, Shape.tube(0.09, 0.12, 0.2, 8), [Color(0.55, 0.33, 0.2), Color(0.45, 0.42, 0.36), Color(0.6, 0.5, 0.3)][i % 3], Vector3(-1.05 + i * 0.27, 1.02, 0.25))
	Shape.put(n, Shape.blob(0.05), Color(0.66, 0.48, 0.27), Vector3(0.45, 0.99, 0.2), Vector3.ZERO, Vector3(0.3, 0.17, 0.2))
	satchel = Node3D.new()
	satchel.position = Vector3(0.85, 1.28, 0.62)
	n.add_child(satchel)
	make_satchel(satchel)
	Shape.rod(n, Vector3(0.85, 1.94, 0.5), Vector3(0.73, 1.4, 0.62), 0.012, 0.012, Color(0.35, 0.21, 0.12), 4)
	Shape.rod(n, Vector3(0.85, 1.94, 0.5), Vector3(0.97, 1.4, 0.62), 0.012, 0.012, Color(0.35, 0.21, 0.12), 4)
	var tag := Shape.box(n, Vector3(0.2, 0.13, 0.008), Color(0.88, 0.82, 0.68), Vector3(0.85, 1.05, 0.79), Vector3(0, 0, 4))
	tag.name = "tag"
	Shape.words(n, "vi d.", 0.11, Color(0.14, 0.1, 0.08), Vector3(0.85, 1.05, 0.797))
	var s := BoxShape3D.new()
	s.size = Vector3(0.6, 0.7, 0.5)
	_body(satchel, "satchel", s)
	var b := BoxShape3D.new()
	b.size = Vector3(2.7, 1.0, 1.1)
	_body(n, "stall", b, Transform3D(Basis(), Vector3(0, 0.5, 0.35)))

static func make_satchel(n: Node3D) -> void:
	var hide := Color(0.44, 0.27, 0.15)
	Shape.box(n, Vector3(0.34, 0.27, 0.1), hide)
	Shape.box(n, Vector3(0.355, 0.17, 0.03), hide.darkened(0.15), Vector3(0, 0.055, 0.06), Vector3(-4, 0, 0))
	Shape.box(n, Vector3(0.05, 0.05, 0.02), Color(0.67, 0.55, 0.3), Vector3(0, -0.04, 0.075))

func _people() -> void:
	var h: Vector2 = land.spot("horse")
	horse = Folk.at(land, h.x, h.y)
	horse.horse(Color(0.47, 0.31, 0.2))
	horse.facing = -PI * 0.5
	bram = Folk.at(land, h.x + 1.3, h.y + 1.7)
	bram.person(Color(0.43, 0.3, 0.2), Color(0.31, 0.29, 0.25), Color(0.23, 0.18, 0.14), 1.78)
	bram.facing = 0.35 * PI + PI * 0.5
	var s: Vector2 = land.spot("stall")
	pike = Folk.at(land, s.x + 0.75, s.y + 0.2)
	pike.person(Color(0.31, 0.36, 0.31), Color(0.35, 0.28, 0.2), Color(0.35, 0.26, 0.16), 1.66)
	pike.facing = PI * 0.5
	var t: Vector2 = land.spot("tomas")
	tomas = Folk.at(land, t.x, t.y)
	tomas.person(Color(0.55, 0.45, 0.31), Color(0.35, 0.33, 0.27), Color(0.66, 0.56, 0.35), 1.74)
	tomas.facing = -PI * 0.5
	for i in 2:
		var lad := Folk.at(land, [-1.7, 1.1][i], [1.5, 2.0][i])
		lad.person([Color(0.42, 0.44, 0.42), Color(0.5, 0.33, 0.23)][i], Color(0.4, 0.35, 0.27), Color(0.42, 0.34, 0.22), [1.52, 1.58][i])
		lad.give_rod()
		lad.wade = true
		lad.speed = 2.1
		lad.facing = [-0.15, 0.2][i]
		lads.append(lad)
	for p in [[bram, "bram"], [horse, "horse"], [pike, "pike"], [tomas, "tomas"], [lads[0], "lad"], [lads[1], "lad"]]:
		var c := CapsuleShape3D.new()
		c.radius = 0.75 if p[1] == "horse" else 0.32
		c.height = 2.1 if p[1] == "horse" else 1.75
		_body(p[0], p[1], c, Transform3D(Basis(), Vector3(0, 1.0, 0)))
