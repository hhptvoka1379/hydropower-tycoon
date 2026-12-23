extends Node3D
## The mill, the cottage, the church and Pike's stall, placed from layout.json.

const Shape := preload("res://scripts/shape.gd")
const STONE := Color(0.46, 0.43, 0.37)
const THATCH := Color(0.42, 0.34, 0.21)
const LIME := Color(0.68, 0.62, 0.5)
const OAK := Color(0.29, 0.22, 0.16)

var land: Node3D
var satchel: Node3D        # the one hanging on the stall
var mill_wheel: Node3D     # main.gd turns it once the stream runs

func _ready() -> void:
	_mill()
	_house(land.spot("cottage"), -0.5, true)
	_church(land.spot("church"))
	_stall(land.spot("stall"))

func _body(parent: Node3D, kind: String, shape: Shape3D, xf := Transform3D()) -> void:
	var b := StaticBody3D.new()
	b.set_meta("kind", kind)
	b.set_meta("thing", parent)
	var c := CollisionShape3D.new()
	c.shape = shape
	c.transform = xf
	b.add_child(c)
	parent.add_child(b)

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
	var x: float = land.cx(p.y) - 6.4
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
