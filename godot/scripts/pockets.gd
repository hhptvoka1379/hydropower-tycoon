extends Node3D
## What you carry, in a drawstring pouch cut open to the eye, or in a satchel once you own one.

const Shape := preload("res://scripts/shape.gd")
const Place := preload("res://scripts/place.gd")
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
var things: Array = []     # [node, name, home, lift]
var coins: Array[Node3D] = []
var label: Label3D

func _ready() -> void:
	pouch = Node3D.new()
	add_child(pouch)
	bag = Node3D.new()
	add_child(bag)
	_pouch()
	_bag()
	_things()
	var lamp := OmniLight3D.new()      # so the inside can always be made out
	lamp.omni_range = 0.55
	lamp.light_energy = 0.32
	lamp.position = Vector3(0, 0.05, 0.22)
	add_child(lamp)
	label = Shape.words(self, "", 0.036, Color(0.98, 0.94, 0.82), Vector3(0, 0.12, 0), true)
	label.outline_modulate = Color(0.1, 0.08, 0.06, 0.92)
	label.outline_size = 20
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 5
	label.outline_render_priority = 4
	visible = false

const HIDE := Color(0.4, 0.25, 0.14)

## A square of leather gathered on a cord. The near half is cut away so the inside shows.
func _pouch() -> void:
	var line := [Vector2(0.001, -0.135), Vector2(0.06, -0.133), Vector2(0.105, -0.112), Vector2(0.132, -0.07), Vector2(0.133, -0.02), Vector2(0.112, 0.025),
		Vector2(0.07, 0.056), Vector2(0.036, 0.072), Vector2(0.034, 0.082), Vector2(0.062, 0.108), Vector2(0.088, 0.13)]
	var at := func(i: int, a: float, grow: float) -> Vector3:
		var q: Vector2 = line[i]
		var fold := clampf((q.y - 0.0) / 0.075, 0.0, 1.0)     # pleats gather towards the cord
		var r := (q.x + grow) * (1.0 + 0.16 * fold * sin(a * 13.0)) 
		return Vector3(cos(a) * r, q.y - (grow if i < 3 else 0.0), -sin(a) * r * 0.62)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var tri := func(p: Array, col: Color) -> void:
		for t in [[0, 1, 2], [0, 2, 3]]:
			var f: Vector3 = (p[t[2]] - p[t[0]]).cross(p[t[1]] - p[t[0]]).normalized()
			if f.z < 0.0:
				f = -f
			for k in t:
				v.append(p[k])
				n.append(f)
				c.append(col)
	for i in line.size() - 1:
		for k in 48:
			var a := k * PI / 48.0
			var b := (k + 1) * PI / 48.0
			var inner := HIDE.darkened(0.42 if i < 7 else 0.12).lightened(0.05 * sin(a * 13.0))
			tri.call([at.call(i, a, 0.0), at.call(i, b, 0.0), at.call(i + 1, b, 0.0), at.call(i + 1, a, 0.0)], inner)
		for a in [0.0, PI]:       # the cut edge, pale where the knife went through
			tri.call([at.call(i, a, 0.0), at.call(i, a, 0.0075), at.call(i + 1, a, 0.0075), at.call(i + 1, a, 0.0)], Color(0.72, 0.55, 0.36))
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	var mi := MeshInstance3D.new()
	mi.mesh = Shape.surface(v, n, c)
	mi.material_override = m
	pouch.add_child(mi)
	var cord := Color(0.7, 0.6, 0.42)
	for s in [-1.0, 1.0]:
		var last := Vector3(0, 0.077, 0.012)
		for q: Vector3 in [Vector3(s * 0.04, 0.076, 0.006), Vector3(s * 0.085, 0.066, 0.02), Vector3(s * 0.14, 0.082, 0.03), Vector3(s * 0.2, 0.105, 0.03)]:
			Shape.rod(pouch, last, q, 0.0042, 0.0042, cord, 6)
			last = q
		Shape.put(pouch, Shape.blob(0.05), cord.darkened(0.15), Vector3(s * 0.024, 0.077, 0.012), Vector3.ZERO, Vector3.ONE * 0.015)

func _bag() -> void:
	Shape.box(bag, Vector3(0.46, 0.33, 0.01), HIDE.lightened(0.12), Vector3(0, 0.0, -0.07))
	Shape.box(bag, Vector3(0.46, 0.012, 0.15), HIDE.darkened(0.2), Vector3(0, -0.165, 0))
	Shape.box(bag, Vector3(0.012, 0.33, 0.15), HIDE.darkened(0.25), Vector3(-0.23, 0, 0))
	Shape.box(bag, Vector3(0.012, 0.33, 0.15), HIDE.darkened(0.25), Vector3(0.23, 0, 0))
	Shape.box(bag, Vector3(0.5, 0.012, 0.19), HIDE.lightened(0.05), Vector3(0, 0.2, -0.03), Vector3(-28, 0, 0))
	Shape.box(bag, Vector3(0.008, 0.2, 0.13), HIDE.darkened(0.1), Vector3(0.05, -0.06, 0))
	var pale := Color(0.72, 0.55, 0.36)
	Shape.box(bag, Vector3(0.476, 0.014, 0.006), pale, Vector3(0, -0.165, 0.076))
	for s in [-1.0, 1.0]:
		Shape.box(bag, Vector3(0.014, 0.33, 0.006), pale, Vector3(s * 0.23, 0, 0.076))
		Shape.rod(bag, Vector3(s * 0.23, 0.15, 0), Vector3(s * 0.32, 0.5, 0), 0.012, 0.012, HIDE, 6)
	Shape.box(bag, Vector3(0.01, 0.2, 0.006), pale, Vector3(0.05, -0.06, 0.067))

func _thing(name_: String, home: Vector3, in_bag: Vector3) -> Node3D:
	var n := Node3D.new()
	add_child(n)
	things.append([n, name_, home, 0.0, in_bag])
	return n

func _things() -> void:
	var purse := _thing("", Vector3(-0.002, -0.1, 0.004), Vector3(-0.13, -0.148, 0.02))
	var k := 0
	for row_ in [[7, 0.0], [5, 0.0], [4, 0.0]]:     # a slumped heap of pence
		for i in row_[0]:
			var y: float = 0.0125 * [7, 5, 4].find(row_[0])
			coins.append(Shape.put(purse, Shape.tube(0.0132, 0.0132, 0.003, 9), COPPER.lightened((k * 7 % 5) * 0.045), Vector3((i - (row_[0] - 1) * 0.5) * 0.0145 + (k * 13 % 7 - 3) * 0.0011, y + (k * 5 % 3) * 0.002, (k * 11 % 5 - 2) * 0.004),
				Vector3(58 + (k * 23 % 40), k * 31, (k * 17 % 36) - 18)))
			k += 1
	var knife := _thing("a clasp knife, good Sheffield iron", Vector3(-0.078, -0.035, 0.012), Vector3(0.14, -0.13, 0.02))
	knife.rotation.z = 1.05
	Shape.rod(knife, Vector3(-0.05, 0, 0), Vector3(0.015, 0, 0), 0.0095, 0.008, Color(0.27, 0.16, 0.1), 6)
	Shape.box(knife, Vector3(0.062, 0.015, 0.0025), Color(0.5, 0.51, 0.52), Vector3(0.045, 0, 0))
	var bread := _thing("the heel of this morning’s loaf", Vector3(0.045, -0.038, -0.005), Vector3(-0.02, -0.12, 0.0))
	Shape.put(bread, Shape.blob(0.06, 1), Color(0.5, 0.32, 0.15), Vector3.ZERO, Vector3(0, 0, 14), Vector3(0.115, 0.078, 0.07))
	Shape.put(bread, Shape.blob(0.05, 1), Color(0.75, 0.64, 0.44), Vector3(-0.036, -0.004, 0.012), Vector3(0, 0, 14), Vector3(0.045, 0.066, 0.062))
	var twine := _thing("twine, for binding small stuff into a bunch", Vector3(-0.024, -0.044, 0.018), Vector3(-0.09, -0.09, 0.02))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.011
	ring.outer_radius = 0.028
	ring.rings = 18
	ring.ring_segments = 8
	for i in 3:
		Shape.put(twine, ring, Color(0.62, 0.5, 0.31).darkened(i * 0.09), Vector3(0, 0, i * 0.007 - 0.006), Vector3(90 + i * 7, i * 50, 0))
	var stick := _thing("a tally stick, eleven days cut", Vector3(0.022, 0.016, -0.012), Vector3(0.16, -0.06, -0.02))
	stick.rotation.z = -0.95
	Shape.box(stick, Vector3(0.12, 0.013, 0.01), Color(0.62, 0.48, 0.3))
	for i in 11:
		Shape.box(stick, Vector3(0.0018, 0.013, 0.001), Color(0.2, 0.13, 0.08), Vector3(-0.045 + i * 0.0088, 0, 0.0053))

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
	position = Vector3(0, lerpf(-0.6, -0.045 if not satchel else -0.02, t), -0.5 if not satchel else -0.62)
	rotation.x = 0.1
	pouch.scale = Vector3(lerpf(0.8, 1.0, t), 1.0, 1.0)
	for i in coins.size():
		coins[i].visible = i < pence
	things[0][1] = COUNT[pence]
	var n := nearest()
	for i in things.size():
		var it: Array = things[i]
		it[3] = lerpf(it[3], 1.0 if i == n and rise > 0.9 else 0.0, 1.0 - exp(-dt * 12.0))
		it[0].position = home(i) + Vector3(0, 0.008, 0.06) * it[3]
		it[0].scale = Vector3.ONE * (1.0 + it[3] * 0.18)
	label.text = things[n][1]
	label.position = Vector3(0, -0.185 if not satchel else -0.215, 0.03)
	label.modulate.a = things[n][3]
	label.outline_modulate.a = things[n][3] * 0.92
