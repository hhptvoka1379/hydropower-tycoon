extends Node3D
## The jam and everyone standing about.

const Shape := preload("res://scripts/shape.gd")
const Folk := preload("res://scripts/folk.gd")
const Jam := preload("res://logic/jam.gd")
const Haul := preload("res://logic/haul.gd")
const Timber := preload("res://scripts/timber.gd")
const Buildings := preload("res://scripts/buildings.gd")

const BEARER := 1.1         # the two poles under the pile lie this far either side of its middle

var land: Node3D
var jam: RefCounted        # the rules; everything below only shows what they say
var timber := {}           # log id -> its node
var brush := {}            # log id -> the clumps caught on it
var great: Node3D          # the big log the horse can shift
var pile := Haul.new()     # how the timber on the bank lies
var pile_at: Vector3
var packing: Node3D        # the silt and sticks that stop the gaps
var buildings: Node3D
var drift: Node3D          # set by main.gd before anything can move
var satchel: Node3D
var mill_wheel: Node3D
var lads: Array[Node3D] = []
var bram: Node3D
var horse: Node3D
var pike: Node3D
var tomas: Node3D
var drops: QuadMesh
var spill: Array[CPUParticles3D] = []

func _ready() -> void:
	land = get_parent().get_node("Land")
	_jam()
	_bearers()
	var b := Buildings.new()
	b.land = land
	add_child(b)
	buildings = b
	satchel = b.satchel
	mill_wheel = b.mill_wheel
	_people()

func _body(parent: Node3D, kind: String, shape: Shape3D, xf := Transform3D()) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 16 if kind in ["brush", "satchel"] else 2      # 16 can be touched but not bumped into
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
	var lie := func(px: float, pz: float) -> float: return maxf(land.height(px, pz), lerpf(-1.3, -0.5, smoothstep(z + 1.1, z - 0.7, pz)))
	packing = Timber.debris(Rect2(x - 6.2, z - 1.3, 12.4, 2.9), r, lie)
	add_child(packing)
	Timber.wet(land.layout.stream.pool)

## The silt goes out from under with the water.
func sink(level: float, dt: float) -> void:
	packing.position.y = lerpf(packing.position.y, remap(clampf(level, Jam.EMPTY, Jam.FULL), Jam.FULL, Jam.EMPTY, 0.0, -0.9), 1.0 - exp(-dt * 0.8))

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

## Every clump off a log at once.
func cut_all(id: String) -> void:
	for c: Node3D in brush.get(id, []).duplicate():
		cut(c)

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

## One movement at a time: a new one takes over from the last.
func _move(n: Node3D) -> Tween:
	if n.has_meta("move") and n.get_meta("move").is_valid():
		n.get_meta("move").kill()
	var tw := n.create_tween()
	n.set_meta("move", tw)
	return tw

func _rock(id: String, by: Vector3, wait: float) -> void:
	var n: Node3D = timber[id]
	var p: Dictionary = jam.find(id)
	var home: Vector3 = (p.a + p.b) * 0.5
	var tw := _move(n)
	tw.tween_interval(wait)
	tw.tween_property(n, "position", home + by, 0.1).set_ease(Tween.EASE_OUT)
	tw.tween_property(n, "position", home, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

## Take a log out and show what the rules say followed. It rolls out of the face of the jam and lies there,
## unless the horse has it. out.body is the log, loose.
func take(id: String, hauled := false) -> Dictionary:
	var was := {}
	for p: Dictionary in jam.logs:
		was[p.id] = [p.a, p.b, p.r]
	var out: Dictionary = jam.take(id)
	out.id = id
	out.body = _wash(id, was[id])
	out.body.set_meta("mild", 3.0)
	if not hauled:
		var ends: Array = was[id]
		var far: float = land.layout.jam[1] + 2.2 + absf(ends[1].z - ends[0].z) * 0.5 - (ends[0].z + ends[1].z) * 0.5
		drift.shove(out.body, Vector3(0.0, 0, maxf(far, 0.6)), 1.5)
	for p: Dictionary in jam.logs:
		if not p.a.is_equal_approx(was[p.id][0]) or not p.b.is_equal_approx(was[p.id][1]):
			_settle(timber[p.id], was[p.id], p)
	for gone: String in out.swept:
		var b := _wash(gone, was[gone])
		b.linear_velocity = Vector3(randf_range(-0.6, 0.6), 0.4, 1.5)
		b.angular_velocity = Vector3(randf_range(-0.5, 0.5), randf_range(-0.8, 0.8), 0)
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
	var tw := _move(n)
	tw.tween_method(func(t: float) -> void: _seat(n, was[0].lerp(a, t), was[1].lerp(b, t)), 0.0, 1.0, 0.35 + clampf(drop, 0.0, 1.5) * 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	for c: Node3D in mine:
		var t := clampf((c.position - was[0]).dot(was[1] - was[0]) / (was[1] - was[0]).length_squared(), 0.0, 1.0)
		create_tween().tween_property(c, "position", a.lerp(b, t) + Vector3(0, p.r * 0.8, 0.12), 0.4)

## Two poles on the bank show where the timber is to lie, and keep it off the wet. The logs point at the
## stream, so whatever is drawn straight up from the jam comes in alongside.
func _bearers() -> void:
	pile_at = Vector3(16.0, 0, 2.6)
	for x: float in [-BEARER, BEARER]:
		var ends := []
		for z: float in [-pile.wide, pile.wide]:
			ends.append(Vector3(pile_at.x + x, land.height(pile_at.x + x, pile_at.z + z) + 0.05, pile_at.z + z))
		_log(ends[0], ends[1], 0.1, "stack", 90 + int(x))

## Where a log comes to lie on the pile: across the two poles, on whatever is there already.
func _berth(long: float, r: float, nudge: float) -> Array:
	var at := pile.stack(r)
	var ends := []
	for x: float in [nudge - long * 0.5, nudge + long * 0.5]:
		var y := []
		for q: float in [-BEARER, BEARER]:
			y.append(lerpf(land.height(pile_at.x + q, pile_at.z - pile.wide), land.height(pile_at.x + q, pile_at.z + pile.wide), inverse_lerp(-pile.wide, pile.wide, at.x)) + 0.15)
		ends.append(Vector3(pile_at.x + x, lerpf(y[0], y[1], inverse_lerp(-BEARER, BEARER, x)) + at.y, pile_at.z + at.x))
	return ends

## Either end or the middle near enough to the pile to be rolled on to it.
func by_pile(body: RigidBody3D, slack := 1.6) -> bool:
	return [-0.9, 0.0, 0.9].any(func(t: float) -> bool:
		var p: Vector3 = body.position + body.basis.y * float(body.get_meta("half")) * t
		return absf(p.z - pile_at.z) < pile.wide + slack and absf(p.x - pile_at.x) < 3.6)

## Your timber is rolled on to the pile, one log at a time.
func lay_up(body: RigidBody3D) -> void:
	var wait := 0.0
	for l: Array in drift.logs_in(body):
		_stack(l[1], l.slice(2), wait)
		wait += 0.35
	drift.drop(body)

func _stack(n: Node3D, was: Array, wait: float) -> void:
	var long: float = was[0].distance_to(was[1])
	var to := _berth(long, was[2], randf_range(-0.25, 0.25))
	n.reparent(self)
	if was[1].x < was[0].x:
		to.reverse()
	var tw := n.create_tween()
	tw.tween_interval(wait)
	tw.tween_method(func(t: float) -> void:
		var up := Vector3(0, sin(t * PI) * 0.5, 0)
		_seat(n, was[0].lerp(to[0], t) + up, was[1].lerp(to[1], t) + up), 0.0, 1.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var cap := CapsuleShape3D.new()
	cap.radius = was[2]
	cap.height = long
	tw.tween_callback(_body.bind(n, "stack", cap))

## Loose: a real body from here on.
func _wash(id: String, was: Array) -> RigidBody3D:
	var n: Node3D = timber[id]
	timber.erase(id)
	_unhand(n)
	_move(n).kill()
	_seat(n, was[0], was[1])
	return drift.add([[id, n, was[0], was[1], was[2]]])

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
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(0.35, 0.05, 0.1)
	c.mesh = _drops()
	c.scale_amount_min = 0.5
	c.scale_amount_max = 1.5
	c.scale_amount_curve = Curve.new()
	c.scale_amount_curve.add_point(Vector2(0, 0.35))
	c.scale_amount_curve.add_point(Vector2(1, 1.0))
	c.color_ramp = Gradient.new()
	c.color_ramp.colors = [Color(0.8, 0.84, 0.82, 0.55), Color(0.72, 0.78, 0.77, 0.0)]
	add_child(c)
	return c

## Spray is a scatter of soft drops, thinning as it falls.
func _drops() -> Mesh:
	if not drops:
		var soft := GradientTexture2D.new()
		soft.gradient = Gradient.new()
		soft.gradient.colors = [Color.WHITE, Color(1, 1, 1, 0)]
		soft.fill = GradientTexture2D.FILL_RADIAL
		soft.fill_from = Vector2(0.5, 0.5)
		soft.fill_to = Vector2(0.5, 0.0)
		var m := StandardMaterial3D.new()
		m.albedo_texture = soft
		m.vertex_color_use_as_albedo = true
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
		m.roughness = 1.0
		drops = QuadMesh.new()
		drops.size = Vector2(0.16, 0.16)
		drops.material = m
	return drops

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
		c.radius = 0.42 if p[1] == "horse" else 0.3
		c.height = 2.6 if p[1] == "horse" else 1.75
		_body(p[0], p[1], c, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.1, 0)) if p[1] == "horse" else Transform3D(Basis(), Vector3(0, 0.9, 0)))
