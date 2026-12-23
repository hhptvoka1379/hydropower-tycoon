extends Node3D
## A person or a horse. Speaks in words above the head, and walks where it is told.

const Shape := preload("res://scripts/shape.gd")
const SKIN := Color(0.66, 0.46, 0.35)
const LINEN := Color(0.66, 0.61, 0.5)

var land: Node3D
var is_horse := false
var goal := Vector3.INF
var speed := 1.7
var facing := 0.0
var stride := 0.0
var legs: Array[Node3D] = []
var arms: Array[Node3D] = []
var rod: Node3D
var speech: Label3D
var talk := 0.0
var tall := 1.7
var wade := false
var beat := randf() * 10.0

static func at(land_: Node3D, x: float, z: float) -> Node3D:
	var f: Node3D = load("res://scripts/folk.gd").new()
	f.land = land_
	land_.add_child(f)
	f.position = Vector3(x, land_.height(x, z), z)
	return f

func _limb(p: Vector3, parts: Array) -> Node3D:
	var n := Node3D.new()
	n.position = p
	add_child(n)
	for q in parts:
		Shape.rod(n, q[0], q[1], q[2], q[3], q[4], 6)
	return n

func person(coat: Color, breeches: Color, hat: Color, tall_ := 1.7) -> void:
	tall = tall_
	var k := tall / 1.7
	var hip := 0.84
	for s in [-1.0, 1.0]:
		legs.append(_limb(Vector3(s * 0.1, hip, 0), [[Vector3(0, 0.04, 0), Vector3(0, -0.4, 0), 0.105, 0.085, breeches],
			[Vector3(0, -0.4, 0), Vector3(0, -0.78, 0), 0.055, 0.045, LINEN], [Vector3(0, -0.8, 0.05), Vector3(0, -0.8, -0.17), 0.055, 0.045, Color(0.2, 0.15, 0.11)]]))
		arms.append(_limb(Vector3(s * 0.22, 1.36, 0), [[Vector3.ZERO, Vector3(s * 0.05, -0.27, 0), 0.07, 0.06, coat],
			[Vector3(s * 0.05, -0.27, 0), Vector3(s * 0.04, -0.52, -0.07), 0.058, 0.05, LINEN], [Vector3(s * 0.04, -0.52, -0.07), Vector3(s * 0.04, -0.61, -0.09), 0.04, 0.03, SKIN]]))
	Shape.rod(self, Vector3(0, 0.66, 0), Vector3(0, 1.0, 0), 0.25, 0.18, coat, 8).scale *= Vector3(1, 1, 0.8)
	Shape.rod(self, Vector3(0, 0.98, 0), Vector3(0, 1.43, 0), 0.175, 0.19, coat, 8).scale *= Vector3(1, 1, 0.72)
	Shape.rod(self, Vector3(0, 0.97, 0), Vector3(0, 1.02, 0), 0.19, 0.19, Color(0.24, 0.17, 0.11), 8)
	Shape.rod(self, Vector3(0, 1.4, 0), Vector3(0, 1.47, 0), 0.12, 0.08, LINEN)
	Shape.put(self, Shape.blob(0.05, 1), SKIN, Vector3(0, 1.6, -0.01), Vector3.ZERO, Vector3(0.2, 0.26, 0.22))
	Shape.rod(self, Vector3(0, 1.6, -0.1), Vector3(0, 1.575, -0.145), 0.022, 0.012, SKIN, 5)
	for s in [-1.0, 1.0]:
		Shape.box(self, Vector3(0.022, 0.014, 0.01), Color(0.12, 0.09, 0.07), Vector3(s * 0.04, 1.615, -0.108))
	Shape.put(self, Shape.blob(0.1, 2), hat.darkened(0.45), Vector3(0, 1.62, 0.035), Vector3.ZERO, Vector3(0.23, 0.26, 0.2))
	Shape.rod(self, Vector3(0, 1.67, 0), Vector3(0, 1.685, 0), 0.23, 0.21, hat, 9)
	Shape.rod(self, Vector3(0, 1.68, 0), Vector3(0, 1.81, 0.01), 0.12, 0.095, hat, 8)
	scale = Vector3.ONE * k

func give_rod() -> void:
	rod = Node3D.new()
	add_child(rod)
	Shape.rod(rod, Vector3(0.05, 1.35, 0.25), Vector3(0.0, -0.1, -1.75), 0.022, 0.017, Color(0.55, 0.42, 0.26), 6)
	for a in arms:
		a.rotation.x = 0.75

func horse(coat: Color) -> void:
	is_horse = true
	tall = 2.15
	speed = 1.1
	var dark := coat.darkened(0.55)
	Shape.put(self, Shape.blob(0.04, 1), coat, Vector3(0, 1.22, 0.02), Vector3.ZERO, Vector3(0.68, 0.76, 1.55))
	Shape.put(self, Shape.blob(0.04, 2), coat, Vector3(0, 1.28, 0.6), Vector3.ZERO, Vector3(0.66, 0.76, 0.76))
	Shape.put(self, Shape.blob(0.04, 2), coat, Vector3(0, 1.24, -0.52), Vector3.ZERO, Vector3(0.6, 0.78, 0.66))
	Shape.rod(self, Vector3(0, 1.38, -0.55), Vector3(0, 1.98, -1.05), 0.27, 0.15, coat, 8)
	Shape.rod(self, Vector3(0, 2.02, -0.97), Vector3(0, 1.72, -1.5), 0.15, 0.085, coat, 7)
	Shape.rod(self, Vector3(0, 1.75, -1.44), Vector3(0, 1.67, -1.55), 0.09, 0.08, dark, 7)
	Shape.box(self, Vector3(0.05, 0.02, 0.55), Color(0.9, 0.86, 0.77), Vector3(0, 1.94, -1.27), Vector3(-29, 0, 0))
	for s in [-1.0, 1.0]:
		Shape.rod(self, Vector3(s * 0.07, 2.08, -0.98), Vector3(s * 0.09, 2.24, -1.0), 0.045, 0.008, coat, 5)
		Shape.box(self, Vector3(0.012, 0.03, 0.035), Color(0.07, 0.05, 0.04), Vector3(s * 0.118, 1.94, -1.16))
		for z in [-0.52, 0.62]:
			legs.append(_limb(Vector3(s * 0.2, 1.05, z), [[Vector3(0, 0.1, 0), Vector3(0, -0.45, 0), 0.16, 0.08, coat],
				[Vector3(0, -0.45, 0), Vector3(0, -0.88, 0), 0.07, 0.06, dark], [Vector3(0, -0.8, 0), Vector3(0, -1.02, 0), 0.08, 0.13, Color(0.8, 0.74, 0.62)]]))
	for i in 7:
		var t := i / 6.0
		Shape.box(self, Vector3(0.06, 0.24, 0.13), dark, Vector3(0.03, lerpf(1.58, 2.1, t), lerpf(-0.42, -0.95, t)), Vector3(40, 0, 6))
	Shape.rod(self, Vector3(0, 1.42, 0.93), Vector3(0, 0.62, 1.14), 0.08, 0.05, dark, 6)
	var c := TorusMesh.new()
	c.inner_radius = 0.31
	c.outer_radius = 0.41
	c.rings = 12
	c.ring_segments = 6
	Shape.put(self, Shape.flat(c), Color(0.36, 0.22, 0.13), Vector3(0, 1.4, -0.66), Vector3(50, 0, 0), Vector3(1, 1, 1.22))
	for s in [-1.0, 1.0]:
		Shape.rod(self, Vector3(s * 0.35, 1.25, -0.6), Vector3(s * 0.3, 1.0, 1.05), 0.018, 0.018, Color(0.5, 0.4, 0.26), 5)
	Shape.rod(self, Vector3(-0.32, 1.0, 1.05), Vector3(0.32, 1.0, 1.05), 0.035, 0.035, Color(0.45, 0.33, 0.2), 6)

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
			stride += dt * speed * 4.2
	position.y = lerpf(position.y, land.height(position.x, position.z), minf(1.0, dt * 9.0))
	rotation.y = lerp_angle(rotation.y, facing, minf(1.0, dt * 6.0))
	var swing := 0.5 if moving() else 0.0
	for i in legs.size():
		var phase := PI if (i in [1, 2] if is_horse else i == 1) else 0.0
		legs[i].rotation.x = lerpf(legs[i].rotation.x, sin(stride + phase) * swing, minf(1.0, dt * 10.0))
	if rod:
		var working := not moving() and wade
		rod.position = Vector3(0, 0, -0.16 * maxf(0.0, sin(beat * 2.6))) if working else Vector3(0, 0.12, 0)
		for i in arms.size():
			arms[i].rotation.x = 0.75 + (0.16 * sin(beat * 2.6) if working else 0.0)
	else:
		for i in arms.size():
			arms[i].rotation.x = -legs[i].rotation.x * 0.8 if not is_horse else 0.0
