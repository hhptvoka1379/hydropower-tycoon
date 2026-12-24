extends Node3D
## One jam and what belongs to it: its rules, its timber and brush, its water, its pile on the bank.
## place.gd keeps one of these for each jam in the layout. The rules are in logic/jam.gd; this shows what they say.

const Shape := preload("res://scripts/shape.gd")
const Jam := preload("res://logic/jam.gd")
const Haul := preload("res://logic/haul.gd")
const Timber := preload("res://scripts/timber.gd")

const BEARER := 1.1         # the two poles under the pile lie this far either side of its middle
const RUNNING := -0.8       # how high the stream stands once it runs free, from the top of the bank
const NEAR := 110.0         # from further off than this a jam is one lump, and its timber is not made until you come

## What makes each jam its own. `pile` is where the timber is stacked and `catch` how far down loose timber
## floats before it lodges, both in metres from the jam, `wide` half the width of the pile; the first jam's goes all the way to the mill.
## `rules` goes to jam.tune. A layout may bring its own list as `sites`.
const HOW := [
	{layout = Jam.FIRST, pile = [16.0, 4.6]},
	{layout = 136, pile = [24.0, 1.0], catch = 26.0},
	{layout = 108, pile = [20.0, 3.5], catch = 27.0},
	{layout = 59, pile = [19.0, 8.0], catch = 25.0},
]

var land: Node3D
var drift: Node3D
var i := 0                  # which jam, counting up the stream
var how := {}
var at: Vector2             # the middle of the jam
var up := 0.0               # how high the top of the bank is here
var jam: RefCounted
var timber := {}            # log id -> its node
var brush := {}             # log id -> the clumps caught on it
var great: Node3D           # the first jam's big log
var pile := Haul.new()      # how the timber on the bank lies
var pile_at: Vector3
var packing: Node3D         # the silt and sticks that stop the gaps
var spill: Array[CPUParticles3D] = []

var opened := false         # the stream runs here, and goes on running
var done := false           # and no timber of this jam's is left in it
var shown := 0.0            # the water as drawn, easing after what the rules say
var below := 0.0            # the same below the jam, before any rush
var surge := 0.0            # the rush below the jam, 0 to 1, dying away
var rush := 0.0
var quiet := 0.0            # how long it has run with nothing loose in it

var _todo: Array[Dictionary] = []      # logs that are not made yet
var _r := RandomNumberGenerator.new()
var _lump: MeshInstance3D
var _near := true
var _lumped := -1           # how many logs the lump shows
static var _drops_: QuadMesh

func setup(land_: Node3D, i_: int) -> void:
	land = land_
	i = i_
	how = land.layout.sites[i] if land.layout.has("sites") else HOW[mini(i, HOW.size() - 1)]
	var z: float = land.layout.jams[i][1] if land.layout.has("jams") else land.layout.jam[1]
	at = Vector2(land.cx(z), z)
	up = land.fall(z)
	jam = Jam.new()
	jam.tag = "%d-" % i if i else ""
	jam.tune(how.get("rules", {}))
	jam.setup(land.height, at.x, at.y, up)
	jam.build(int(how.layout))
	shown = jam.level
	below = up + land.layout.stream.trickle
	pile.wide = how.get("wide", pile.wide)
	pile_at = Vector3(at.x + how.pile[0], 0, at.y + how.pile[1])
	_r.seed = 21 + i
	_todo.assign(jam.logs)

func _ready() -> void:
	if i == 0 and not land.beyond:      # over the hill you come out a long way off
		dress()

## Make everything there is to see and touch. Far jams are made a log at a time as you come up to them.
func dress() -> void:
	while not _todo.is_empty():
		_make(_todo.pop_front())
	if not packing:
		_bed()

func _make(p: Dictionary) -> void:
	var n := _log(p.a, p.b, p.r, "log", i * 100 + jam.logs.find(p))
	n.set_meta("id", p.id)
	timber[p.id] = n
	if p.brush:
		var big: bool = jam.big(p)
		brush[p.id] = []
		for t: float in ([0.62, 0.76, 0.9] if big else [0.5]):
			var c := _brush(p.a.lerp(p.b, t) + Vector3(0, p.r * 0.8, 0.12), 1.0 if big else _r.randf_range(0.75, 1.0), "brush", _r)
			c.set_meta("id", p.id)
			brush[p.id].append(c)
	if p.id == "great":
		great = n

func _bed() -> void:
	var spouts := roundi(jam.half / 6.0 * 5.0)
	for k in spouts:
		spill.append(spray(Vector3(at.x + (k - (spouts - 1) * 0.5) * 2.0, up - 0.62, at.y + 1.15), 26, 0.55))
	var lie := func(px: float, pz: float) -> float: return maxf(land.height(px, pz), up + lerpf(-1.3, -0.5, smoothstep(at.y + 1.1, at.y - 0.7, pz)))
	packing = Timber.debris(Rect2(at.x - jam.half - 0.2, at.y - 1.3, jam.half * 2.0 + 0.4, 2.9), _r, lie)
	add_child(packing)
	_bearers()

## How it looks from where you are: nothing, one lump, or the real thing.
func look(from: Vector3) -> void:
	var far := Vector2(from.x, from.z).distance_to(at)
	var near := far < NEAR
	if near and not packing:
		if _todo.is_empty():
			_bed()
		else:
			_make(_todo.pop_front())
	if near != _near:
		_near = near
		for n: Node3D in get_children():
			n.visible = near or n == _lump
	var lump := not near or not packing
	if lump and _lumped != jam.logs.size() and not "--bare" in OS.get_cmdline_user_args():
		draw_lump()
	if _lump:
		_lump.visible = lump

## The whole jam as one thing, for when it is far off. Nothing at all once its last log is out.
func draw_lump() -> void:
	if not _lump:
		_lump = MeshInstance3D.new()
		_lump.material_override = land.plain()
		_lump.visibility_range_end = 230.0
		add_child(_lump)
	_lump.mesh = land.heap(jam, i) if jam.logs else null
	_lumped = jam.logs.size()

# ---- things you can touch ----

static func body(parent: Node3D, kind: String, shape: Shape3D, xf := Transform3D()) -> void:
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
	body(n, kind, cap)
	return n

func _brush(p: Vector3, size: float, kind: String, r: RandomNumberGenerator) -> Node3D:
	var n := Timber.brush(size, r)
	n.position = p
	add_child(n)
	var s := SphereShape3D.new()
	s.radius = 0.5 * size
	body(n, kind, s)
	return n

# ---- working on it ----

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
	dress()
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
## unless the horse has it. out.body is the log, loose, and out.site this jam's number.
func take(id: String, hauled := false) -> Dictionary:
	dress()
	var was := {}
	for p: Dictionary in jam.logs:
		was[p.id] = [p.a, p.b, p.r]
	var out: Dictionary = jam.take(id)
	out.id = id
	out.site = i
	out.body = _wash(id, was[id])
	out.body.set_meta("mild", 3.0)
	if not hauled:
		var ends: Array = was[id]
		var far: float = at.y + 2.2 + absf(ends[1].z - ends[0].z) * 0.5 - (ends[0].z + ends[1].z) * 0.5
		drift.shove(out.body, Vector3(0.0, 0, maxf(far, 0.6)), 1.5)
	for p: Dictionary in jam.logs:
		if not p.a.is_equal_approx(was[p.id][0]) or not p.b.is_equal_approx(was[p.id][1]):
			_settle(timber[p.id], was[p.id], p)
	for gone: String in out.swept:
		var b := _wash(gone, was[gone])
		b.set_meta("wrench", 3.0)      # the water takes it right out of the face, whatever still stands there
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

## Loose: a real body from here on.
func _wash(id: String, was: Array) -> RigidBody3D:
	var n: Node3D = timber[id]
	timber.erase(id)
	for c in n.get_children():
		if c is StaticBody3D:
			c.queue_free()
	_move(n).kill()
	_seat(n, was[0], was[1])
	return drift.add([[id, n, was[0], was[1], was[2]]])

# ---- the pile ----

## Two poles on the bank show where the timber is to lie, and keep it off the wet. The logs point at the
## stream, so whatever is drawn straight up from the jam comes in alongside.
func _bearers() -> void:
	for x: float in [-BEARER, BEARER]:
		var ends := []
		for z: float in [-pile.wide, pile.wide]:
			ends.append(Vector3(pile_at.x + x, land.height(pile_at.x + x, pile_at.z + z) + 0.05, pile_at.z + z))
		_log(ends[0], ends[1], 0.1, "stack", 90 + int(x))

## Where a log comes to lie on the pile: across the two poles, on whatever is there already.
func _berth(long: float, r: float, nudge: float) -> Array:
	var on := pile.stack(r)
	var ends := []
	for x: float in [nudge - long * 0.5, nudge + long * 0.5]:
		var y := []
		for q: float in [-BEARER, BEARER]:
			y.append(lerpf(land.height(pile_at.x + q, pile_at.z - pile.wide), land.height(pile_at.x + q, pile_at.z + pile.wide), inverse_lerp(-pile.wide, pile.wide, on.x)) + 0.15)
		ends.append(Vector3(pile_at.x + x, lerpf(y[0], y[1], inverse_lerp(-BEARER, BEARER, x)) + on.y, pile_at.z + on.x))
	return ends

## Near enough to the pile to be rolled on to it: the middle, or the end it was brought by. How near its other end
## lies says nothing, or a long log left beside the pile would go on it. Whoever asks with more slack knows it is meant.
func by_pile(b: RigidBody3D, slack := 1.6) -> bool:
	return ([-0.9, 0.0, 0.9] if slack > 1.6 else [0.0, b.get_meta("led", 0.0)]).any(func(t: float) -> bool:
		var p: Vector3 = b.position + b.basis.y * float(b.get_meta("half")) * t
		return absf(p.z - pile_at.z) < pile.wide + slack and absf(p.x - pile_at.x) < 3.6)

## Your timber is rolled on to the pile, one log at a time.
func lay_up(b: RigidBody3D) -> void:
	var wait := 0.0
	for l: Array in drift.logs_in(b):
		_stack(l[1], l.slice(2), wait)
		wait += 0.35
	drift.drop(b)

func _stack(n: Node3D, was: Array, wait: float) -> void:
	var long: float = was[0].distance_to(was[1])
	var to := _berth(long, was[2], randf_range(-0.25, 0.25))
	n.reparent(self)
	if was[1].x < was[0].x:
		to.reverse()
	var tw := n.create_tween()
	tw.tween_interval(wait)
	tw.tween_method(func(t: float) -> void:
		var hop := Vector3(0, sin(t * PI) * 0.5, 0)
		_seat(n, was[0].lerp(to[0], t) + hop, was[1].lerp(to[1], t) + hop), 0.0, 1.0, 1.1).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var cap := CapsuleShape3D.new()
	cap.radius = was[2]
	cap.height = long
	tw.tween_callback(body.bind(n, "stack", cap))

# ---- the water ----

## A moment of this jam's own water. True the first time the stream runs free.
func water(dt: float) -> bool:
	jam.pass_time(dt)
	var now: bool = not opened and jam.open()
	opened = opened or now
	var run := up + RUNNING
	shown = lerpf(shown, run if opened else jam.level, 1.0 - exp(-dt * 0.5))
	surge = maxf(0.0, surge - dt / 15.0)
	rush = lerpf(rush, clampf(maxf(surge, jam.load / jam.ditches * 0.35), 0.0, 1.0), 1.0 - exp(-dt * 2.5))
	below = lerpf(below, run if opened else up + float(land.layout.stream.trickle), 1.0 - exp(-dt * 0.3))
	if packing:       # the silt goes out from under with the water
		var level: float = jam.EMPTY if opened else shown - up
		packing.position.y = lerpf(packing.position.y, remap(clampf(level, jam.EMPTY, jam.FULL), jam.FULL, jam.EMPTY, 0.0, -0.9), 1.0 - exp(-dt * 0.8))
	land.set_levels(shown - up, below - up + rush * 0.6, i)
	for s in spill:
		s.position.y = minf(up - 0.62, shown - 0.15)
		s.emitting = not opened
	return now

func spray(p: Vector3, count: int, power: float) -> CPUParticles3D:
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
static func _drops() -> Mesh:
	if not _drops_:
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
		_drops_ = QuadMesh.new()
		_drops_.size = Vector2(0.16, 0.16)
		_drops_.material = m
	return _drops_
