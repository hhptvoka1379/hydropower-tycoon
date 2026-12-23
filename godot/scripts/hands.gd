extends Node3D
## Your two hands and whatever is in them. Child of the camera.

const Shape := preload("res://scripts/shape.gd")
const SKIN := Color(0.66, 0.46, 0.35)
const NAIL := Color(0.72, 0.53, 0.43)
const SHIRT := Color(0.64, 0.58, 0.46)
const WOOD := Color(0.42, 0.3, 0.18)
const IRON := Color(0.23, 0.235, 0.24)
const HEMP := Color(0.62, 0.51, 0.33)
const TOOLS := ["rod", "billhook", "lever", "rope"]

var hand := {}
var want := {}
var curl := {}
var want_curl := {}
var tools := {}
var tool := 0
var swing := 0.0
var bob := 0.0
var drop := 1.0
var hidden_tool := false

func _ready() -> void:
	for s in ["l", "r"]:
		hand[s] = _hand(-1.0 if s == "l" else 1.0)
		want[s] = Transform3D(Basis(), Vector3(0, -1, -0.4))
		hand[s].transform = want[s]
		curl[s] = 0.5
		want_curl[s] = 0.5
	for t in TOOLS:
		tools[t] = Node3D.new()
		add_child(tools[t])
	_make_tools()
	hold()

func _hand(s: float) -> Node3D:
	var h := Node3D.new()
	add_child(h)
	Shape.put(h, Shape.blob(0.03, 1), SKIN, Vector3(0, 0, -0.052), Vector3.ZERO, Vector3(0.112, 0.052, 0.145))
	Shape.put(h, Shape.blob(0.03, 1), SKIN, Vector3(-s * 0.03, -0.012, -0.03), Vector3(0, s * 30, 0), Vector3(0.05, 0.045, 0.085))
	Shape.rod(h, Vector3(0, 0, 0.0), Vector3(0, -0.005, 0.2), 0.034, 0.042, SKIN, 8)
	Shape.rod(h, Vector3(0, -0.005, 0.14), Vector3(0, -0.012, 0.2), 0.056, 0.06, SHIRT.lightened(0.1), 9)
	Shape.rod(h, Vector3(0, -0.01, 0.19), Vector3(0, -0.03, 0.75), 0.052, 0.085, SHIRT, 9)
	var fingers := Node3D.new()
	fingers.name = "fingers"
	h.add_child(fingers)
	for f in 4:
		var length: float = [0.074, 0.084, 0.079, 0.061][f]
		var x := s * (-0.034 + f * 0.0225)
		_finger(fingers, Vector3(x, 0.002, -0.097 + absf(f - 1.4) * 0.005), length, 0.0142 if f < 3 else 0.0122, 0.0)
	_finger(fingers, Vector3(-s * 0.037, -0.006, -0.03), 0.078, 0.0165, s * 0.85)
	return h

func _finger(parent: Node3D, p: Vector3, length: float, r: float, yaw: float) -> void:
	var root := Node3D.new()
	root.position = p
	root.rotation.y = yaw
	parent.add_child(root)
	var at: Node3D = root
	for k in 3:
		var seg: float = length * [0.46, 0.31, 0.23][k]
		var j := Node3D.new()
		if k > 0:
			j.position.z = -length * [0.0, 0.46, 0.31][k]
		at.add_child(j)
		Shape.rod(j, Vector3(0, 0, r * 0.4), Vector3(0, 0, -seg), r * (1.0 - k * 0.07), r * (0.93 - k * 0.08), SKIN, 7)
		if k == 2:
			Shape.box(j, Vector3(r * 1.2, 0.002, r * 1.4), NAIL, Vector3(0, r * 0.75, -seg * 0.7))
		at = j

func _bend(h: Node3D, c: float) -> void:
	var fs := h.get_node("fingers").get_children()
	for f in 5:
		var at: Node3D = fs[f].get_child(0)
		var amount := c * (0.75 if f == 4 else 1.0 + f * 0.05)
		while at:
			at.rotation.x = -amount * 1.35
			var next: Node3D = null
			for ch in at.get_children():
				if not ch is MeshInstance3D:
					next = ch
			at = next

## Where a hand goes to grip a shaft at `p`. `along` runs towards the thumb, `reach` from elbow to knuckles.
func grip(s: String, p: Vector3, along: Vector3, reach: Vector3) -> void:
	var side := -1.0 if s == "l" else 1.0
	var x := -along.normalized() * side
	var z := -(reach - along.normalized() * reach.dot(along.normalized())).normalized()
	var b := Basis(x, z.cross(x), z)
	want[s] = Transform3D(b, p - b * Vector3(0, -0.032, -0.082))
	want_curl[s] = 0.92

func pose(s: String, p: Vector3, deg: Vector3, c: float) -> void:
	want[s] = Transform3D(Basis.from_euler(deg * PI / 180.0), p)
	want_curl[s] = c

func _make_tools() -> void:
	var n: Node3D = tools.rod
	Shape.rod(n, Vector3(0.3, -0.42, 0.35), Vector3(-0.1, 0.02, -2.9), 0.02, 0.014, WOOD.lightened(0.12), 7)
	Shape.rod(n, Vector3(-0.092, 0.012, -2.84), Vector3(-0.108, 0.03, -3.02), 0.02, 0.006, IRON, 6)
	n = tools.billhook
	Shape.rod(n, Vector3(0, -0.16, 0), Vector3(0, 0.13, 0), 0.019, 0.016, WOOD)
	Shape.rod(n, Vector3(0, 0.12, 0), Vector3(0, 0.15, 0), 0.021, 0.021, IRON)
	var blade := [Vector2(-0.018, 0.14), Vector2(-0.024, 0.41), Vector2(0.01, 0.45), Vector2(0.07, 0.452), Vector2(0.105, 0.42), Vector2(0.105, 0.375),
		Vector2(0.076, 0.40), Vector2(0.056, 0.375), Vector2(0.046, 0.3), Vector2(0.03, 0.14)]
	var csg := CSGPolygon3D.new()
	csg.polygon = PackedVector2Array(blade)
	csg.depth = 0.008
	csg.position.z = 0.004
	csg.material = Shape.mat(IRON.lightened(0.12))
	n.add_child(csg)
	n = tools.lever
	Shape.rod(n, Vector3(0.36, -0.52, 0.2), Vector3(0.0, 0.18, -1.45), 0.034, 0.028, WOOD.darkened(0.12), 7)
	Shape.rod(n, Vector3(0.012, 0.155, -1.4), Vector3(-0.012, 0.2, -1.52), 0.034, 0.012, IRON, 6)
	n = tools.rope
	var ring := TorusMesh.new()
	ring.rings = 14
	ring.ring_segments = 5
	ring.inner_radius = 0.088
	ring.outer_radius = 0.108
	var m := Shape.flat(ring)
	for i in 5:
		Shape.put(n, m, HEMP.darkened(0.07 * (i % 3)), Vector3(i * 0.013 - 0.026, -0.1 - (i % 2) * 0.008, 0), Vector3(90, 84 + i * 3, 0), Vector3(1, 1, 1.25))
	Shape.rod(n, Vector3(0.0, 0.03, 0), Vector3(-0.05, -0.34, 0.02), 0.01, 0.01, HEMP, 5)

## Take up the current tool.
func hold() -> void:
	hidden_tool = false
	match TOOLS[tool]:
		"rod":
			var d := Vector3(-0.4, 0.44, -3.25).normalized()
			var a := Vector3(0.3, -0.42, 0.35)
			grip("r", a + d * 0.86, d, Vector3(-0.75, 0.35, -0.5))
			grip("l", a + d * 1.28, d, Vector3(0.8, 0.45, -0.45))
		"billhook":
			tools.billhook.transform = Transform3D(Basis.from_euler(Vector3(-28, 14, 12) * PI / 180.0), Vector3(0.24, -0.2, -0.5))
			grip("r", Vector3(0.24, -0.2, -0.5), tools.billhook.basis.y, Vector3(-0.35, 0.3, -0.9))
			pose("l", Vector3(-0.32, -0.34, -0.42), Vector3(20, -20, 40), 0.35)
		"lever":
			var d := Vector3(-0.36, 0.7, -1.65).normalized()
			var a := Vector3(0.36, -0.52, 0.2)
			grip("r", a + d * 0.66, d, Vector3(-0.8, 0.3, -0.5))
			grip("l", a + d * 1.0, d, Vector3(0.8, 0.5, -0.4))
		"rope":
			tools.rope.position = Vector3(0.2, -0.16, -0.5)
			grip("r", Vector3(0.2, -0.17, -0.5), Vector3(-0.8, 0.25, -0.55), Vector3(-0.3, 0.45, -0.8))
			pose("l", Vector3(-0.3, -0.33, -0.42), Vector3(25, -25, 30), 0.55)

func next_tool() -> String:
	tool = (tool + 1) % TOOLS.size()
	drop = 0.0
	hold()
	return TOOLS[tool]

func current() -> String:
	return TOOLS[tool]

func empty(l: Array, r: Array) -> void:
	hidden_tool = true
	pose("l", l[0], l[1], l[2])
	pose("r", r[0], r[1], r[2])

func use() -> void:
	swing = 1.0

func step(dt: float, walk: float) -> void:
	bob += dt * walk * 7.5
	drop = minf(1.0, drop + dt * 3.2)
	swing = maxf(0.0, swing - dt * 2.4)
	for s in ["l", "r"]:
		hand[s].transform = hand[s].transform.interpolate_with(want[s], 1.0 - exp(-dt * 11.0))
		curl[s] = lerpf(curl[s], want_curl[s], 1.0 - exp(-dt * 11.0))
		_bend(hand[s], curl[s])
	for t in TOOLS:
		tools[t].visible = t == TOOLS[tool] and not hidden_tool
	var push := sin(swing * PI)
	position = Vector3(sin(bob * 0.5) * 0.008 * walk, -absf(sin(bob * 0.5)) * 0.012 * walk - (1.0 - drop) * 0.4, 0)
	rotation = Vector3.ZERO
	if not hidden_tool:
		match TOOLS[tool]:
			"billhook": rotation.x = -push * 0.75
			"lever": rotation.x = push * 0.22
			_: position.z -= push * 0.28
