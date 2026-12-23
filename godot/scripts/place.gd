extends Node3D
## The jam and everyone standing about.

const Shape := preload("res://scripts/shape.gd")
const Folk := preload("res://scripts/folk.gd")
const Jam := preload("res://logic/jam.gd")
const Timber := preload("res://scripts/timber.gd")
const Buildings := preload("res://scripts/buildings.gd")

var land: Node3D
var jam: RefCounted        # the rules; everything below only shows what they say
var timber := {}           # log id -> its node
var brush := {}            # log id -> the clumps caught on it
var great: Node3D          # the big log the horse can shift
var stacked := 0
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
	var b := Buildings.new()
	b.land = land
	add_child(b)
	satchel = b.satchel
	mill_wheel = b.mill_wheel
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
	var n := Timber.log_between(a, b, r, seed_)
	add_child(n)
	var cap := CapsuleShape3D.new()
	cap.radius = r * 1.1
	cap.height = a.distance_to(b)
	_body(n, kind, cap)
	return n

func _brush(p: Vector3, size: float, kind: String, r: RandomNumberGenerator) -> Node3D:
	var n := Timber.brush(size, r)
	n.position = p
	add_child(n)
	var s := SphereShape3D.new()
	s.radius = 0.5 * size
	_body(n, kind, s)
	return n

func _jam() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 21
	var z: float = land.layout.jam[1]
	var x: float = land.cx(z)
	jam = Jam.new()
	jam.setup(land.height, x, z)
	jam.build(Jam.FIRST)
	for i in jam.logs.size():
		var p: Dictionary = jam.logs[i]
		var n := _log(p.a, p.b, p.r, "log", i)
		n.set_meta("id", p.id)
		timber[p.id] = n
		if p.brush:
			brush[p.id] = []
			for t in ([0.62, 0.76, 0.9] if p.id == "great" else [0.5]):
				var c := _brush(p.a.lerp(p.b, t) + Vector3(0, p.r * 0.8, 0.12), 1.0 if p.id == "great" else r.randf_range(0.75, 1.0), "brush", r)
				c.set_meta("id", p.id)
				brush[p.id].append(c)
	great = timber.great
	for i in 5:
		spill.append(_spray(Vector3(x - 4.0 + i * 2.0, -0.62, z + 1.15), 26, 0.55))

## Cut one clump away. The log is clear once its last clump is gone.
func cut(clump: Node3D) -> void:
	var id: String = clump.get_meta("id")
	brush[id].erase(clump)
	if brush[id].is_empty():
		jam.cut(id)
	var tw := create_tween()
	tw.tween_property(clump, "position", clump.position + Vector3(0, -0.9, 1.6), 0.5).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(clump, "scale", Vector3.ONE * 0.4, 0.5)
	tw.tween_callback(clump.queue_free)

func _seat(n: Node3D, a: Vector3, b: Vector3) -> void:
	Shape.lay(n, a, b)
	n.scale = Vector3.ONE

## You felt it give: the log shifts under your hands, and whatever lies on it stirs, less the further up.
func stir(id: String, far: float) -> void:
	var way := Vector3(0.25, 0.0, 1.0).normalized() * far
	_rock(id, way, 0.0)
	var seen := [id]
	var ring := [id]
	var size := 1.0
	while not ring.is_empty() and size > 0.2:
		var next := []
		for q: String in ring:
			for o: Dictionary in jam.above(q):
				if o.id not in seen:
					seen.append(o.id)
					next.append(o.id)
					_rock(o.id, Vector3(0.02, 0.075, 0.02) * size * clampf(far * 14.0, 0.35, 1.0), 0.05 * seen.size())
		ring = next
		size *= 0.55

func _rock(id: String, by: Vector3, wait: float) -> void:
	var n: Node3D = timber[id]
	var p: Dictionary = jam.find(id)
	var home: Vector3 = (p.a + p.b) * 0.5
	var tw := n.create_tween()
	tw.tween_interval(wait)
	tw.tween_property(n, "position", home + by, 0.1).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "position", home, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

## Take a log out and show what the rules say followed. A hauled log is left for the horse to drag.
func take(id: String, hauled := false) -> Dictionary:
	var was := {}
	for p: Dictionary in jam.logs:
		was[p.id] = [p.a, p.b, p.r]
	var out: Dictionary = jam.take(id)
	var n: Node3D = timber[id]
	timber.erase(id)
	if not hauled:
		_stack(n, was[id])
	for p: Dictionary in jam.logs:
		if not p.a.is_equal_approx(was[p.id][0]) or not p.b.is_equal_approx(was[p.id][1]):
			_settle(timber[p.id], was[p.id], p)
	for gone: String in out.swept:
		_wash(timber[gone], was[gone])
		timber.erase(gone)
	for k: String in brush:         # clumps go with their logs
		for c: Node3D in brush[k].duplicate():
			if not timber.has(k):
				brush[k].erase(c)
				c.queue_free()
	return out

func _settle(n: Node3D, was: Array, p: Dictionary) -> void:
	var a: Vector3 = p.a
	var b: Vector3 = p.b
	var drop: float = (was[0].y + was[1].y - a.y - b.y) * 0.5
	var mine: Array = brush.get(p.id, [])
	var tw := n.create_tween()
	tw.tween_method(func(t: float) -> void: _seat(n, was[0].lerp(a, t), was[1].lerp(b, t)), 0.0, 1.0, 0.35 + clampf(drop, 0.0, 1.5) * 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	for c: Node3D in mine:
		var t := clampf((c.position - was[0]).dot(was[1] - was[0]) / (was[1] - was[0]).length_squared(), 0.0, 1.0)
		create_tween().tween_property(c, "position", a.lerp(b, t) + Vector3(0, p.r * 0.8, 0.12), 0.4)

## Your timber goes in a stack on the bank.
func _stack(n: Node3D, was: Array) -> void:
	var row := stacked % 5
	var tier := stacked / 5
	stacked += 1
	var half: float = was[0].distance_to(was[1]) * 0.5
	var c := Vector3(land.cx(5.0) + 9.4 + row * 0.42 + (tier % 2) * 0.2, 0.0, 4.6)
	c.y = land.height(c.x, c.z) + 0.2 + tier * 0.36
	_unhand(n)
	var tw := n.create_tween()
	tw.tween_method(func(t: float) -> void:
		var up := Vector3(0, sin(t * PI) * 1.3, 0)
		_seat(n, was[0].lerp(c + Vector3(0, 0, half), t) + up, was[1].lerp(c - Vector3(0, 0, half), t) + up), 0.0, 1.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Loose in the current: down the stream and out of sight.
func _wash(n: Node3D, was: Array) -> void:
	_unhand(n)
	var from: Vector3 = (was[0] + was[1]) * 0.5
	var half: Vector3 = (was[1] - was[0]) * 0.5
	var tw := n.create_tween()
	tw.tween_method(func(t: float) -> void:
		var z := from.z + t * 44.0
		var mid := Vector3(lerpf(from.x, land.cx(z), minf(t * 4.0, 1.0)), lerpf(from.y, land.low_y - 0.05, minf(t * 6.0, 1.0)) + sin(t * 50.0) * 0.05, z)
		var h := half.rotated(Vector3.UP, minf(t * 5.0, 1.3))
		h.y *= 1.0 - minf(t * 6.0, 1.0)
		_seat(n, mid - h, mid + h), 0.0, 1.0, 11.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(n.queue_free)

func _unhand(n: Node) -> void:
	for c in n.get_children():
		if c is StaticBody3D:
			c.queue_free()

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
