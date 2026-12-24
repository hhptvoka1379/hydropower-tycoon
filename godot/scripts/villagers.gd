extends Node3D
## The people of the village and the church, who have their own day to get through and are cheerful about it.
## What they say is in logic/words.gd (VILLAGE), and talker.gd answers the click and the three tones for them.
## Those too far off to be seen stand still, and cost nothing.

const Villager := preload("res://scripts/villager.gd")
const Shape := preload("res://scripts/shape.gd")
const Body := preload("res://scripts/body.gd")
const Buildings := preload("res://scripts/buildings.gd")
const Talk := preload("res://logic/talk.gd")

const AWAKE := 150.0         # from further off than this nobody bothers
const CHURCH_YAW := -1.2     # as buildings.gd lays it
const FLOOR := 0.09
const CLOTH := [Color(0.42, 0.2, 0.17), Color(0.24, 0.3, 0.38), Color(0.33, 0.36, 0.22), Color(0.5, 0.36, 0.2), Color(0.36, 0.26, 0.33), Color(0.28, 0.27, 0.26)]
const APRON := Color(0.66, 0.62, 0.53)
const COIF := Color(0.76, 0.73, 0.65)
const SONG := ["O the miller he had but the one blue shoe...", "...and he danced with it on till the moon fell through...", "...said the maid to the miller, now what will you do...",
	"...I’ll dance, says the miller, in water!", "...in WATER, says he, and the wheel went round two...", "Ha! And there’s a verse I can’t sing till you’re further off."]
const LAUGHS := {mercy = ["Ha! Come up, you old dog!", "Oh, my sides. No, go on, tell it again!"], sal = ["Hahaha! Giles! You never!", "I’ll have to sit down. Budge up, you two!"],
	prue = ["Look at her! She’s doing it to spite me! Ha!", "Duchess! Duchess, my love, that’s my hat!"]}
const LANE := [Vector2(76, 44), Vector2(92, 74), Vector2(112, 98), Vector2(142, 108), Vector2(158, 136), Vector2(160, 164), Vector2(178, 182), Vector2(193, 202), Vector2(196, 219)]

var m: Node3D
var land: Node3D
var folk := {}               # name -> figure
var hours := {}              # name -> [from, to, only on Sundays]
var near := false
var speak := 12.0
var sang := 0
var church: Transform3D
var glow: Array[OmniLight3D] = []
var cart: Node3D
var nag: Node3D
var leg := 0                 # which stretch of the lane the carter is on
var dir := 1
var rest := 0.0
var walks := {}              # name -> [places to go round, which is next, how long to stop]
var runs := {}               # child -> when to run again
var cow: Node3D
var spark := 0.0
var fire: OmniLight3D
var sheets: Array[Node3D] = []
var t := 0.0

func _ready() -> void:
	land = m.land
	if m.tale.beyond:
		set_process(false)
		return
	var c: Vector2 = land.spot("church")
	church = Transform3D(Basis(Vector3.UP, CHURCH_YAW), Vector3(c.x, land.height(c.x, c.y) - 0.05, c.y))
	_well()
	_washing()
	_bench()
	_cow()
	_forge()
	_carter()
	_children()
	_errands()
	_praying()
	_lights()
	_wake(false)
	m.tale.told.connect(func(what: String, _about: Dictionary) -> void:
		if what == "day":
			_keep_hours.call_deferred(true))

# ---- making them ----

func _put(name_: String, p: Vector2, face: Vector2, woman: bool, one: Color, two: Color, three: Color, tall: float, from := 6.4, to := 19.2) -> Node3D:
	var f: Node3D = Villager.make(land, self, p)
	f.woman = woman
	f.bare = not woman and name_.begins_with("church")
	f.straw = name_ in ["prue", "anyone1"]
	f.dress(name_, one, two, three, tall)
	f.turn_to(Vector3(face.x, 0, face.y))
	f.rotation.y = f.facing
	folk[name_] = f
	hours[name_] = [from, to, false]
	var b := StaticBody3D.new()
	b.collision_layer = 2
	b.set_meta("kind", name_)
	b.set_meta("thing", f)
	var s := CollisionShape3D.new()
	s.shape = CapsuleShape3D.new()
	s.shape.radius = 0.3
	s.shape.height = 1.75
	s.position.y = 0.9
	b.add_child(s)
	f.add_child(b)
	return f

func _wife(name_: String, p: Vector2, face: Vector2, cloth: int, tall := 1.62, from := 6.4, to := 19.2) -> Node3D:
	return _put(name_, p, face, true, CLOTH[cloth], APRON.darkened(0.05 * (cloth % 3)), COIF, tall, from, to)

func _ground(p: Vector2) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y), p.y)

func _show(kit: RefCounted) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = kit.mesh()
	i.visibility_range_end = 220.0
	add_child(i)
	return i

func _solid(at: Vector3, size: Vector3, turn := 0.0) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = size
	b.add_child(c)
	b.position = at + Vector3(0, size.y * 0.5, 0)
	b.rotation.y = turn
	add_child(b)

## Mercy, winding up what there is.
func _well() -> void:
	var w: Vector2 = land.spot("well")
	var f := _wife("mercy", w + Vector2(1.55, 0.15), w, 0, 1.6, 6.2, 19.0)
	f.hands = func(b: float) -> Array:
		var a := b * 2.4
		return [Vector3(-0.1, 1.12 + 0.13 * sin(a), -0.36 + 0.12 * cos(a)), Vector3(0.1, 1.12 + 0.13 * sin(a), -0.38 + 0.12 * cos(a))]

## Hannah at her tub by the pond, with a line of linen, singing.
func _washing() -> void:
	var p := Vector2(185.6, 216.6)
	var f := _wife("hannah", p, p + Vector2(-1, 0), 1, 1.66, 6.6, 18.0)
	f.hands = func(b: float) -> Array:
		var a := sin(b * 5.0)
		return [Vector3(-0.09, 0.9 + 0.05 * a, -0.42 - 0.07 * a), Vector3(0.09, 0.9 - 0.05 * a, -0.42 + 0.07 * a)]
	var k := Buildings.Kit.new()
	var tub := _ground(p + Vector2(-0.72, 0))
	k.drum("wood", Buildings.GREY, tub + Vector3(0, 0.38, 0), tub + Vector3(0, 0.76, 0), 0.36, 0.42, 14)
	k.drum("lime", Color(0.62, 0.66, 0.68), tub + Vector3(0, 0.755, 0), tub + Vector3(0, 0.77, 0), 0.38, 0.38, 14)
	k.box("wood", Buildings.OAK, Vector3(0.9, 0.07, 0.4), tub + Vector3(0, 0.36, 0))
	for s in [-0.35, 0.35]:
		k.box("wood", Buildings.OAK, Vector3(0.08, 0.4, 0.36), tub + Vector3(s, 0.16, 0))
	var a := _ground(Vector2(187.0, 211.2))
	var b := _ground(Vector2(187.6, 206.2))
	for q: Vector3 in [a, b]:
		k.beam(Buildings.GREY, q - Vector3(0, 0.3, 0), q + Vector3(0, 1.9, 0), 0.08, 0.08)
	k.beam(Buildings.THATCH, a + Vector3(0, 1.82, 0), b + Vector3(0, 1.82, 0), 0.015, 0.015)
	_show(k)
	_solid(tub, Vector3(0.8, 0.8, 0.8))
	for i in 4:                # shirts and a sheet, blowing
		var s := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.orientation = PlaneMesh.FACE_Z
		q.size = Vector2([0.9, 0.7, 1.1, 0.6][i], [1.1, 0.8, 1.2, 0.75][i])
		q.center_offset = Vector3(0, -q.size.y * 0.5, 0)
		q.subdivide_depth = 6
		s.mesh = q
		var cloth := StandardMaterial3D.new()
		cloth.albedo_color = [Color(0.74, 0.71, 0.63), Color(0.66, 0.62, 0.54), Color(0.78, 0.76, 0.7), Color(0.4, 0.46, 0.54)][i]
		cloth.cull_mode = BaseMaterial3D.CULL_DISABLED
		cloth.roughness = 1.0
		s.material_override = cloth
		s.position = a.lerp(b, 0.16 + i * 0.225) + Vector3(0, 1.82, 0)
		s.rotation.y = PI * 0.5 - 0.12
		s.visibility_range_end = 160.0
		add_child(s)
		sheets.append(s)

## Giles and Wat on their bench, and Sal come out with the jug to laugh at them.
func _bench() -> void:
	var at := _ground(Vector2(191, 218))
	for i in 2:
		var who: String = ["giles", "wat"][i]
		var f := _put(who, Vector2(190.62 + i * 0.76, 218.0), Vector2(190.7 + i * 0.6, 228), false, [Color(0.35, 0.31, 0.26), Color(0.42, 0.38, 0.3)][i], Color(0.3, 0.27, 0.22), [Color(0.3, 0.25, 0.2), Color(0.5, 0.42, 0.28)][i], [1.66, 1.7][i], 8.0, 18.6)
		f.pose = "sit"
		f.floor_ = at.y
		var stick := i == 0
		f.hands = func(b: float) -> Array: return [Vector3(-0.05, 1.08, -0.42), Vector3(0.05, 1.12, -0.42)] if stick else [Vector3(-0.13, 0.93, -0.3), Vector3(0.14, 0.93 + 0.05 * maxf(0.0, sin(b * 0.7)), -0.3)]
		if stick:
			f.held = Node3D.new()
			f.add_child(f.held)
			Shape.rod(f.held, Vector3(-0.05, 0.03, -0.02), Vector3(-0.05, -0.8, -0.1), 0.014, 0.012, Color(0.36, 0.26, 0.17), 6)
	var s := _wife("sal", Vector2(192.6, 220.0), Vector2(190.9, 218.0), 3, 1.68, 9.0, 19.4)
	s.held = Node3D.new()
	s.add_child(s.held)
	var jug := Body.Clay.new()
	var brown := Color(0.42, 0.24, 0.14)
	jug.tube([[Vector3(0, -0.16, -0.03), Vector3.ONE * 0.05, brown], [Vector3(0, -0.09, -0.03), Vector3.ONE * 0.085, brown.lightened(0.05)], [Vector3(0, 0.0, -0.03), Vector3.ONE * 0.075, brown], [Vector3(0, 0.05, -0.03), Vector3.ONE * 0.045, brown], [Vector3(0, 0.08, -0.03), Vector3.ONE * 0.052, brown]], 14, Vector3.FORWARD, 3)
	jug.node(s.held)
	s.hands = func(b: float) -> Array: return [Vector3(-0.2, 1.0, -0.02), Vector3(0.16, 1.1 + 0.02 * sin(b * 2.0), -0.3)]

## Prue, and Duchess, who has stopped.
func _cow() -> void:
	var p := Vector2(181.5, 230.6)
	cow = Node3D.new()
	cow.position = _ground(p)
	cow.rotation.y = 2.3
	add_child(cow)
	var red := Color(0.43, 0.22, 0.13)
	var pale := Color(0.72, 0.66, 0.56)
	var k := Body.Clay.new()
	k.tube([[Vector3(0, 1.16, 0.82), Vector3(0.05, 0.08, 0.1), red], [Vector3(0, 1.1, 0.74), Vector3(0.24, 0.24, 0.3), red], [Vector3(0, 1.04, 0.42), Vector3(0.3, 0.29, 0.38), red], [Vector3(0, 0.98, 0.0), Vector3(0.36, 0.3, 0.42), red], [Vector3(0, 1.02, -0.42), Vector3(0.3, 0.27, 0.4), red], [Vector3(0, 1.1, -0.7), Vector3(0.21, 0.2, 0.32), red], [Vector3(0, 1.2, -0.86), Vector3(0.1, 0.12, 0.17), red]], 18, Vector3.UP, 4)
	k.paint(0, func(q: Vector3, c: Color) -> Color:
		return pale if sin(q.x * 6.0 + 1.0) + sin(q.z * 4.3 + 0.6) + sin(q.y * 7.0) > 1.15 else c.darkened(0.12 * smoothstep(0.8, 0.6, q.y)))
	k.ball(Vector3(0, 0.62, 0.42), Vector3(0.14, 0.11, 0.16), Color(0.66, 0.47, 0.4), 12, 7)
	for x: float in [-1.0, 1.0]:
		for z: float in [-0.56, 0.6]:
			var hind := z > 0.0
			k.tube([[Vector3(x * 0.16, 0.95, z), Vector3(0.1, 0.12, 0.15), red], [Vector3(x * 0.17, 0.66, z + (0.05 if hind else 0.0)), Vector3(0.062, 0.07, 0.085), red], [Vector3(x * 0.17, 0.46, z + (0.09 if hind else -0.01)), Vector3(0.048, 0.055, 0.055), red.darkened(0.1)], [Vector3(x * 0.17, 0.16, z + (0.02 if hind else -0.01)), Vector3(0.034, 0.036, 0.036), pale.darkened(0.1)], [Vector3(x * 0.17, 0.07, z), Vector3(0.05, 0.055, 0.05), Color(0.14, 0.11, 0.09)], [Vector3(x * 0.17, 0.0, z - 0.01), Vector3(0.056, 0.065, 0.055), Color(0.12, 0.1, 0.08)]], 10, Vector3.FORWARD, 3)
	k.node(cow)
	var head := Node3D.new()
	head.name = "Head"
	head.position = Vector3(0, 1.24, -0.72)
	cow.add_child(head)
	k = Body.Clay.new()
	k.tube([[Vector3(0, -0.02, 0.12), Vector3(0.13, 0.19, 0.2), red], [Vector3(0, 0.04, -0.18), Vector3(0.1, 0.13, 0.15), red], [Vector3(0, 0.1, -0.38), Vector3(0.115, 0.12, 0.12), red], [Vector3(0, 0.02, -0.54), Vector3(0.09, 0.09, 0.09), red.lightened(0.04)], [Vector3(0, -0.09, -0.7), Vector3(0.068, 0.065, 0.065), pale], [Vector3(0, -0.13, -0.77), Vector3(0.062, 0.05, 0.05), Color(0.5, 0.36, 0.32)], [Vector3(0, -0.15, -0.8), Vector3(0.02, 0.02, 0.02), Color(0.4, 0.28, 0.25)]], 14, Vector3.UP, 4)
	for x: float in [-1.0, 1.0]:
		k.tube([[Vector3(x * 0.07, 0.19, -0.36), Vector3.ONE * 0.026, Color(0.7, 0.64, 0.5)], [Vector3(x * 0.2, 0.25, -0.38), Vector3.ONE * 0.021, Color(0.72, 0.67, 0.55)], [Vector3(x * 0.27, 0.35, -0.45), Vector3.ONE * 0.012, Color(0.6, 0.54, 0.42)], [Vector3(x * 0.255, 0.42, -0.5), Vector3.ONE * 0.003, Color(0.2, 0.17, 0.14)]], 8, Vector3.UP, 4)
		k.ball(Vector3(x * 0.2, 0.13, -0.32), Vector3(0.1, 0.035, 0.05), red.darkened(0.1), 10, 6, 0, Basis(Vector3.BACK, x * -0.25))
		k.ball(Vector3(x * 0.088, 0.08, -0.5), Vector3(0.017, 0.021, 0.021), Color(0.05, 0.035, 0.03), 8, 6)
	k.node(head)
	var tail := Node3D.new()
	tail.name = "Tail"
	tail.position = Vector3(0, 1.3, 0.84)
	cow.add_child(tail)
	k = Body.Clay.new()
	k.tube([[Vector3(0, 0.02, -0.04), Vector3.ONE * 0.035, red], [Vector3(0, -0.12, 0.06), Vector3.ONE * 0.022, red], [Vector3(0, -0.62, 0.05), Vector3.ONE * 0.014, red], [Vector3(0, -0.72, 0.05), Vector3.ONE * 0.034, red.darkened(0.4)], [Vector3(0, -0.9, 0.05), Vector3.ONE * 0.004, red.darkened(0.4)]], 8, Vector3.FORWARD, 3)
	k.node(tail)
	_solid(cow.position, Vector3(0.8, 1.5, 1.9), cow.rotation.y)
	var nose := cow.to_global(Vector3(0.5, 0, -1.75))
	var f := _wife("prue", Vector2(nose.x, nose.z), p, 2, 1.58, 6.2, 18.8)
	f.hands = func(b: float) -> Array:
		var tug := maxf(0.0, sin(b * 0.8)) * 0.1
		return [Vector3(-0.06, 1.02, -0.4 + tug), Vector3(0.08, 1.06, -0.34 + tug)]

## Abel at his fire.
func _forge() -> void:
	var p := Vector2(205.6, 208.6)
	var g := _ground(p)
	var k := Buildings.Kit.new()
	k.at = Transform3D(Basis(), _ground(p + Vector2(1.9, 0.1)))
	k.box("stone", Buildings.STONE, Vector3(1.3, 0.95, 1.5), Vector3(0, 0.42, 0))
	k.box("stone", Buildings.STONE.darkened(0.1), Vector3(0.4, 1.5, 1.5), Vector3(0.55, 1.2, 0))
	k.box("lime", Color(0.08, 0.07, 0.07), Vector3(0.8, 0.06, 0.9), Vector3(-0.15, 0.92, 0))
	for z in [-1.3, 1.5]:
		k.beam(Buildings.OAK, Vector3(-2.9, -0.3, z), Vector3(-2.9, 2.5, z), 0.15, 0.15)
		k.beam(Buildings.OAK, Vector3(0.95, -0.3, z), Vector3(0.95, 2.7, z), 0.15, 0.15)
	k.box("thatch", Buildings.THATCH.darkened(0.2), Vector3(4.6, 0.2, 3.7), Vector3(-0.98, 2.72, 0.1), Vector3(0, 0, 3.0))
	k.at = Transform3D(Basis(), _ground(p + Vector2(0.72, 0)))
	k.drum("wood", Buildings.OAK, Vector3(0, -0.1, 0), Vector3(0, 0.55, 0), 0.24, 0.22, 10)
	k.box("stone", Color(0.2, 0.2, 0.21), Vector3(0.2, 0.2, 0.44), Vector3(0, 0.66, 0))
	k.box("stone", Color(0.3, 0.3, 0.31), Vector3(0.18, 0.07, 0.6), Vector3(0, 0.78, 0))
	_show(k)
	_solid(_ground(p + Vector2(1.9, 0.1)), Vector3(1.4, 2.0, 1.6))
	_solid(_ground(p + Vector2(0.72, 0)), Vector3(0.45, 0.82, 0.6))
	fire = OmniLight3D.new()
	fire.position = _ground(p + Vector2(1.6, 0.1)) + Vector3(0, 1.15, 0)
	fire.light_color = Color(1.0, 0.5, 0.18)
	fire.omni_range = 4.5
	add_child(fire)
	var f := _put("abel", p, p + Vector2(1, 0), false, Color(0.28, 0.2, 0.15), Color(0.25, 0.22, 0.2), Color(0.2, 0.17, 0.15), 1.82, 7.0, 18.0)
	f.held = Node3D.new()
	f.add_child(f.held)
	Shape.rod(f.held, Vector3(0, -0.02, 0.08), Vector3(-0.03, 0.05, -0.32), 0.014, 0.014, Color(0.45, 0.34, 0.22), 6)
	Shape.box(f.held, Vector3(0.07, 0.12, 0.07), Color(0.24, 0.24, 0.26), Vector3(-0.03, 0.03, -0.33))
	f.hands = func(b: float) -> Array:
		var u := fposmod(b * 1.05, 1.0)
		var up := smoothstep(0.0, 0.6, u) * (1.0 - smoothstep(0.66, 0.82, u))
		return [Vector3(-0.12, 0.98, -0.42), Vector3(0.14, 0.98 + up * 0.62, -0.36 + up * 0.2)]

## Noll, his cart and a grey nag, up and down the lane all day.
func _carter() -> void:
	nag = Villager.make(land, self, LANE[2])
	nag.horse(Color(0.46, 0.45, 0.43))
	nag.speed = 1.25
	cart = Node3D.new()
	cart.position = _ground(LANE[2] - (LANE[3] - LANE[2]).normalized() * 3.5)
	add_child(cart)
	var b := Buildings.new()
	var k: RefCounted = b._kit(31)
	b._cart(k, Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO))
	b.free()
	for i in 14:              # turnips
		k.drum("lime", Color(0.62, 0.5, 0.56).lightened(0.05 * (i % 4)), Vector3(-0.5 + 0.25 * (i % 5), 0.92 + 0.12 * (i / 10), -0.8 + 0.6 * (i / 5)), Vector3(-0.5 + 0.25 * (i % 5), 1.12 + 0.12 * (i / 10), -0.78 + 0.6 * (i / 5)), 0.06, 0.12, 7)
	var i := MeshInstance3D.new()
	i.mesh = k.mesh()
	i.visibility_range_end = 220.0
	cart.add_child(i)
	var solid := AnimatableBody3D.new()
	solid.collision_layer = 2
	solid.sync_to_physics = false
	solid.set_meta("kind", "noll")
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = Vector3(1.7, 1.2, 2.5)
	c.position.y = 0.75
	solid.add_child(c)
	cart.add_child(solid)
	var f := _put("noll", LANE[2] + Vector2(1.2, 0), LANE[3], false, Color(0.4, 0.34, 0.22), Color(0.3, 0.27, 0.22), Color(0.56, 0.47, 0.28), 1.72, 7.0, 19.0)
	f.speed = 1.35
	solid.set_meta("thing", f)
	leg = 3

func _children() -> void:
	var at := Vector2(200, 233)
	for i in 3:
		var girl := i != 1
		var f := _put("child%d" % (i + 1), at + Vector2.from_angle(i * 2.1) * 2.0, at, girl, [CLOTH[3], Color(0.4, 0.36, 0.28), CLOTH[1]][i].lightened(0.06), APRON if girl else Color(0.34, 0.3, 0.24), COIF if girl else Color(0.42, 0.33, 0.21), [1.12, 1.24, 1.02][i], 8.0, 18.2)
		f.speed = 3.2 + 0.25 * i
		runs[f.who] = 0.0

## Two with baskets, from door to door by way of the well.
func _errands() -> void:
	var rounds := [[Vector2(199.5, 214.5), Vector2(196.5, 226), Vector2(206, 243), Vector2(196.5, 226), Vector2(188, 197.5)], [Vector2(212, 246.5), Vector2(198, 229), Vector2(200.5, 217), Vector2(193.5, 205.5), Vector2(200.5, 217), Vector2(198, 229)]]
	for i in 2:
		var name_ := "anyone%d" % (i + 1)
		var f := _wife(name_, rounds[i][0], rounds[i][1], 4 - 4 * i + i, [1.64, 1.57][i], 6.8, 18.4)
		f.speed = 1.3
		walks[name_] = [rounds[i], 1, 2.0 * i]
		f.held = Node3D.new()
		f.add_child(f.held)
		var k := Buildings.Kit.new()
		k.drum("thatch", Buildings.THATCH, Vector3(0, -0.22, 0), Vector3(0, -0.04, 0), 0.13, 0.18, 12)
		k.beam(Buildings.THATCH.darkened(0.2), Vector3(-0.16, -0.05, 0), Vector3(0, 0.02, 0), 0.02, 0.02)
		k.beam(Buildings.THATCH.darkened(0.2), Vector3(0, 0.02, 0), Vector3(0.16, -0.05, 0), 0.02, 0.02)
		var basket := MeshInstance3D.new()
		basket.mesh = k.mesh()
		f.held.add_child(basket)
		f.held.position = Vector3(0.3, 0.83, -0.02)

# ---- the church ----

## [where in it, looking up the nave, how: kneel or sit, a woman, and whether only on a Sunday]
const PRAYING := [["widow", Vector2(1.6, -4.75), "kneel", true, false], ["church1", Vector2(-1.5, -3.4), "kneel", true, false], ["church2", Vector2(2.3, -1.7), "sit", true, false], ["church3", Vector2(-2.2, -2.1), "kneel", false, false], ["church4", Vector2(-1.3, -0.4), "sit", true, false],
	["church5", Vector2(1.4, -3.4), "kneel", true, true], ["church6", Vector2(2.4, -0.4), "sit", true, true], ["church7", Vector2(1.5, -0.4), "sit", false, true], ["church8", Vector2(-2.4, -0.4), "sit", true, true]]

func _praying() -> void:
	for x in range(-9, 10):             # no grass comes up between the stones
		for z in range(-15, 16):
			var p := Vector3(church.origin.x + x, 0, church.origin.z + z)
			var q := church.affine_inverse() * p
			if absf(q.x) < 4.0 and q.z > -13.5 and q.z < 7.5:
				var cell: int = land._cell(p.x, p.z)
				land.way[cell] = maxi(land.way[cell], 90)
	for i in PRAYING.size():
		var q: Array = PRAYING[i]
		var at := church * Vector3(q[1].x, FLOOR, q[1].y)
		var on := church * Vector3(q[1].x, 0, q[1].y - 4.0)
		var f: Node3D
		if q[3]:
			f = _put(q[0], Vector2(at.x, at.z), Vector2(on.x, on.z), true, Color(0.2, 0.19, 0.19) if q[0] == "widow" else CLOTH[(i * 2 + 1) % 6].darkened(0.12), APRON.darkened(0.2), COIF.darkened(0.08 * (i % 3)), 1.55 + 0.03 * (i % 4), 7.5, 18.0)
		else:
			f = _put(q[0], Vector2(at.x, at.z), Vector2(on.x, on.z), false, Color(0.33, 0.28, 0.22), Color(0.28, 0.25, 0.21), Color(0.3, 0.24, 0.17), 1.7, 7.5, 18.0)
		f.pose = q[2]
		f.floor_ = at.y
		f.bow = 0.42 if q[2] == "kneel" else 0.22
		f.hands = func(b: float) -> Array: return [Vector3(-0.028, 1.2 + 0.006 * sin(b), -0.25), Vector3(0.028, 1.2 + 0.006 * sin(b), -0.25)] if f.pose == "kneel" else [Vector3(-0.03, 0.98, -0.27), Vector3(0.03, 0.98, -0.27)]
		hours[q[0]][2] = q[4]

func in_church(p: Vector3) -> bool:
	if m.tale.beyond:
		return false
	var q := church.affine_inverse() * p
	return absf(q.x) < 3.3 and q.z < 6.8 and q.z > -12.8 and q.y > -1.0 and q.y < 6.0

## Clear light, from the windows and off the whitewash.
func _lights() -> void:
	for q: Vector3 in [Vector3(0, 3.2, -3.5), Vector3(0, 3.0, 3.0), Vector3(0, 2.6, -10.5)]:
		var l := OmniLight3D.new()
		l.position = church * q
		l.omni_range = 7.5
		l.omni_attenuation = 0.7
		l.light_specular = 0.1
		l.distance_fade_enabled = true
		l.distance_fade_begin = 40.0
		l.distance_fade_length = 15.0
		add_child(l)
		glow.append(l)
	var glass := StandardMaterial3D.new()
	glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glass.albedo_color = Color(0.86, 0.92, 0.94, 0.3)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	for s: float in [-1.0, 1.0]:
		for z: float in ([-4.6, -1.0, 5.6] if s < 0.0 else [-4.6, -1.0, 2.4, 5.6]):
			var pane := MeshInstance3D.new()
			pane.mesh = QuadMesh.new()
			pane.mesh.size = Vector2(0.8, 2.3)
			pane.material_override = glass
			pane.transform = church * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(s * 3.5, 2.85, z))
			pane.visibility_range_end = 60.0
			add_child(pane)

# ---- the day ----

func _sunday() -> bool:
	return m.tale.day % 7 == 1

func _here(who: String) -> bool:
	var h: Array = hours[who]
	if who.begins_with("church") and h[2]:
		return _sunday() and m.hour > 8.5 and m.hour < 12.5
	return m.hour >= h[0] and m.hour < h[1]

func _wake(on: bool) -> void:
	near = on
	for who: String in folk:
		folk[who].process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED
	nag.process_mode = folk.noll.process_mode
	fire.visible = on

func _seen(p: Vector3) -> bool:
	return p.distance_to(m.cam.global_position) < 90.0 and m.cam.is_position_in_frustum(p + Vector3.UP)

## They come and go with the hour, and never while you look.
func _keep_hours(whoever_looks := false) -> void:
	for who: String in folk:
		var f: Node3D = folk[who]
		var here := _here(who)
		if f.visible != here and (whoever_looks or not _seen(f.global_position)):
			f.visible = here
			for c in f.get_children():
				if c is StaticBody3D:
					c.collision_layer = 2 if here else 0
			if who == "noll":
				nag.visible = here
				cart.visible = here

func _process(dt: float) -> void:
	t += dt
	var c: Vector2 = Vector2(200, 222)
	var far := c.distance_to(Vector2(m.pos.x, m.pos.z))
	if near != (far < AWAKE):
		_wake(far < AWAKE)
		_keep_hours()
	if not near:
		return
	if int(t * 2.0) != int((t - dt) * 2.0):
		_keep_hours()
		_errand_round()
		_chase()
	_drive(dt)
	_small(dt)
	_merry(dt)

func _errand_round() -> void:
	for who: String in walks:
		var f: Node3D = folk[who]
		var w: Array = walks[who]
		if f.moving() or f.talk > 0.0 or _busy(who):
			continue
		w[2] -= 0.5
		if w[2] <= 0.0:
			var to: Vector2 = w[0][w[1]]
			f.go(to.x, to.y)
			w[1] = (w[1] + 1) % w[0].size()
			w[2] = 5.0 + 7.0 * float(w[1] % 2)

## Whoever you are talking with stands and talks.
func _busy(who: String) -> bool:
	var talker := m.get_node_or_null("Talker")
	return talker != null and talker.with == who

## One runs and two run after.
func _chase() -> void:
	var at := Vector2(200, 233)
	for who: String in runs:
		var f: Node3D = folk[who]
		if f.talk > 0.0 or _busy(who):
			f.goal = Vector3.INF
			continue
		if f.moving() or t < runs[who]:
			continue
		var first: Node3D = folk.child1
		var to: Vector2
		if f == first:
			to = at + Vector2.from_angle(randf() * TAU) * randf_range(1.5, 5.5)
			runs[who] = t + randf_range(0.0, 2.5)
		else:
			to = Vector2(first.position.x, first.position.z) + Vector2.from_angle(randf() * TAU) * 0.9
		if to.distance_to(Vector2(m.pos.x, m.pos.z)) > 1.2:
			f.go(to.x, to.y)

func _drive(dt: float) -> void:
	var f: Node3D = folk.noll
	if not nag.visible:
		return
	rest -= dt
	var ahead := Vector2(-sin(nag.rotation.y), -cos(nag.rotation.y))
	var me := Vector2(m.pos.x, m.pos.z) - Vector2(nag.position.x, nag.position.z)
	var blocked: bool = (me.length() < 4.5 and me.dot(ahead) > 0.0) or f.talk > 0.0 or _busy("noll")
	if blocked:
		nag.goal = Vector3.INF
		f.goal = Vector3.INF
	elif not nag.moving() and rest <= 0.0:
		if Vector2(nag.position.x, nag.position.z).distance_to(LANE[leg]) < 0.5:
			leg += dir
			if leg < 0 or leg >= LANE.size():
				dir = -dir
				leg += dir * 2
				rest = 14.0
		nag.go(LANE[leg].x, LANE[leg].y)
	var back := Vector3(sin(nag.rotation.y), 0, cos(nag.rotation.y))
	var hitch := nag.position + back * 1.0
	var d := cart.position - hitch
	d.y = 0.0
	if d.length() < 0.1:
		d = back
	var at := hitch + d.normalized() * 2.5
	at.y = land.height(at.x, at.z)
	cart.position = at
	cart.rotation.y = atan2(d.x, d.z)
	var by := nag.position + Vector3(cos(nag.rotation.y), 0, -sin(nag.rotation.y)) * -1.0 - back * 0.3      # at her head, on the near side
	if not blocked and Vector2(f.position.x - by.x, f.position.z - by.z).length() > 0.45:
		f.go(by.x, by.z)

## The cow, the washing, the fire.
func _small(dt: float) -> void:
	(cow.get_node("Head") as Node3D).rotation = Vector3(-0.1 + 0.12 * sin(t * 0.4), 0.18 * sin(t * 0.27), 0)
	(cow.get_node("Tail") as Node3D).rotation.z = 0.12 * sin(t * 0.9) + 0.6 * pow(maxf(0.0, sin(t * 0.45)), 8.0) * sin(t * 6.0)
	for i in sheets.size():
		sheets[i].rotation.x = 0.16 + 0.13 * sin(t * 1.7 + i) + 0.05 * sin(t * 4.1 + i * 2.0)
	var day: float = clampf(sin((m.hour - 5.0) / 15.4 * PI) * 1.6, 0.05, 1.0)
	for l in glow:
		l.light_energy = 0.55 * day
		l.light_color = Color(0.9, 0.95, 1.0)
	var abel: Node3D = folk.abel
	fire.light_energy = (1.5 + 0.3 * sin(t * 13.0) + 0.2 * sin(t * 29.0)) if abel.visible else 0.0
	var u := fposmod(abel.beat * 1.05, 1.0)
	if abel.visible and spark <= 0.78 and u > 0.78 and not m.sound.knock.playing:
		var away: float = abel.position.distance_to(m.pos)
		if away < 26.0:
			m.sound.knock.pitch_scale = 2.4
			m.sound.knock.volume_db = -14.0 - away * 0.8
			m.sound.knock.play()
			_louder.call_deferred()
	spark = u

## The one sound for all knocks goes back to what it was once this one is over.
func _louder() -> void:
	await get_tree().create_timer(0.35).timeout
	m.sound.knock.volume_db = -9.0
	m.sound.knock.pitch_scale = 1.0

## Hannah sings; the others laugh; anybody may have a word for you as you go by. Never over somebody else.
func _merry(dt: float) -> void:
	speak -= dt
	if speak > 0.0 or m.mode != "" or in_church(m.pos):
		return
	speak = 2.0
	var talker := m.get_node_or_null("Talker")
	var hob := m.get_node_or_null("Hob")
	if (talker and (talker.with != "" or talker.hang > 0.0)) or (hob and hob.state != "") or m.line.hang > 0.5:
		return
	var may := []
	for who: String in folk:
		var f: Node3D = folk[who]
		if f.talk > 0.0:
			return
		if f.visible and not who.begins_with("church") and who != "widow" and f.position.distance_to(m.pos) < 13.0:
			may.append(who)
	if may.is_empty():
		return
	var who: String = may[randi() % may.size()]
	var f: Node3D = folk[who]
	if who == "hannah" and randf() < 0.7:
		f.say(SONG[sang % SONG.size()])
		sang += 1
		speak = 7.0
		return
	if LAUGHS.has(who) and randf() < 0.4:
		f.say(LAUGHS[who][randi() % LAUGHS[who].size()])
	else:
		f.say(Talk.of(m.tale).passing(who, m.tale))
	speak = 14.0
