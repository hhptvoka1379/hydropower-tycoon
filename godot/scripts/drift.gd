extends Node3D
## Timber out of the jam: real bodies that float, roll, ground on the bed, can be dragged, and can hit you.
## A body is one log, or a bunch bound together.

const Shape := preload("res://scripts/shape.gd")
const Haul := preload("res://logic/haul.gd")
const Timber := preload("res://scripts/timber.gd")
const Folk := preload("res://scripts/folk.gd")
const ARM := 0.25            # you take a log this far from its end
const TORN := 2.6            # and lose it if it gets this far from your hands once you have it
const FIRM := 2              # the layer that jams, piles and people are on
const FASTEST := 7.0         # a little quicker than the worst rush of water; nothing is thrown harder than that
const WARN := ["Mind that log!", "Whoa! That’s loose!", "Oi! Hold on to your timber!"]

signal struck(push: Vector3)

var land: Node3D
var flow: Callable
var level: Callable
var player: CharacterBody3D
var loose: Array[RigidBody3D] = []
var grips: Array[Dictionary] = []      # body, at (on the body), to() -> where it is wanted, reach (slack in the rope)
var aside := {}              # who has stepped out of the way of a log: [seconds more, where they were or were going, where to]
var _touch := PhysicsShapeQueryParameters3D.new()
var _warned := 0

## `logs` is [[id, node, one end, the other, thickness], ...]
func add(logs: Array, bound := false) -> RigidBody3D:
	var body := RigidBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 1 | 4
	body.continuous_cd = true
	body.freeze_mode = RigidBody3D.FREEZE_MODE_STATIC
	var pm := PhysicsMaterial.new()
	pm.friction = 0.6
	body.physics_material_override = pm
	add_child(body)
	var way := Haul.line(logs.map(func(l: Array) -> Array: return l.slice(2)))
	var mid := Vector3.ZERO
	for l: Array in logs:
		mid += (l[2] + l[3]) * 0.5 / logs.size()
	Shape.lay(body, mid - way * 0.5, mid + way * 0.5)
	var parts := []
	var kg := 0.0
	var half := 0.0
	var r := 0.0
	for l: Array in logs:
		var long: float = l[2].distance_to(l[3])
		l[1].reparent(body)
		var c := CollisionShape3D.new()
		c.shape = CapsuleShape3D.new()
		c.shape.radius = l[4]
		c.shape.height = maxf(long, l[4] * 2.1)
		body.add_child(c)
		c.transform = Transform3D(l[1].transform.basis.orthonormalized(), l[1].transform.origin)
		var core := CapsuleShape3D.new()
		core.radius = l[4] * 0.7
		core.height = maxf(long - l[4], l[4] * 1.5)
		parts.append({id = l[0], look = l[1], long = long, r = l[4], solid = c, core = core})
		if bound:
			Timber.trim(l[1])
		for b: Array in l[1].get_meta("bumps", []):
			var k := CollisionShape3D.new()
			k.shape = CylinderShape3D.new()
			k.shape.radius = b[2]
			k.shape.height = b[0].distance_to(b[1])
			k.disabled = true
			k.set_meta("bump", [l[1], Transform3D(Basis(Quaternion(Vector3.UP, (b[1] - b[0]).normalized())), (b[0] + b[1]) * 0.5)])
			body.add_child(k)
		kg += Haul.heft(long, l[4])
		half = maxf(half, long * 0.5)
		r = maxf(r, l[4])
	body.mass = maxf(kg, 5.0)
	var facts := {parts = parts, kg = kg, half = half, r = r, bound = bound, afloat = 0.0, still = 0.0, mild = 0.0, kind = "loose", thing = body}
	for k: String in facts:
		body.set_meta(k, facts[k])
	loose.append(body)
	return body

## This body is no more. If its logs live on somewhere else, in a bunch or on the pile, they go there trimmed.
func drop(body: RigidBody3D) -> void:
	for p: Dictionary in body.get_meta("parts"):
		if p.look.get_parent() != body:
			Timber.trim(p.look)
	let_go(body)
	wake(body)
	loose.erase(body)
	body.queue_free()

## The logs in a body as [id, node, one end, the other, thickness].
func logs_in(body: RigidBody3D) -> Array:
	return body.get_meta("parts").map(func(p: Dictionary) -> Array:
		var y: Vector3 = p.look.global_basis.y.normalized() * p.long * 0.5
		return [p.id, p.look, p.look.global_position - y, p.look.global_position + y, p.r])

func kg(body: RigidBody3D) -> float:
	return body.get_meta("kg")

func afloat(body: RigidBody3D) -> float:
	return body.get_meta("afloat")

## Where the stream runs, or would. The tail of a log may trail in the edge of it.
func in_stream(body: RigidBody3D, deep: float) -> bool:
	for t: float in [-0.5, 0.0, 0.5]:
		var p: Vector3 = body.position + body.basis.y * float(body.get_meta("half")) * t
		if land.height(p.x, p.z) - land.fall(p.z) < deep:      # the whole valley steps up from jam to jam
			return true
	return false

# ---- moving it ----

## Take hold near whichever end is closer to `by`. The end follows `to` until you let go.
func hold(body: RigidBody3D, by: Vector3, to: Callable, reach := 0.0) -> Dictionary:
	var end: float = body.get_meta("half") - ARM
	var at := Vector3(0, end if body.to_local(by).y > 0.0 else -end, 0)
	var g := {body = body, at = at, to = to, reach = reach, near = false}
	grips.append(g)
	wake(body)
	return g

func let_go(body: RigidBody3D) -> void:
	for g in grips:
		if g.body == body:
			body.set_meta("led", 0.9 * signf(g.at.y))      # the end it was brought by
	grips = grips.filter(func(g: Dictionary) -> bool: return g.body != body)

func gripped(body: RigidBody3D) -> bool:
	return grips.any(func(g: Dictionary) -> bool: return g.body == body)

## How far the held end is from where it is wanted.
func strain(g: Dictionary) -> float:
	return g.body.to_global(g.at).distance_to(g.to.call())

## Pulled out of your hands. A log you reached for from further off has to come to you first.
func torn(g: Dictionary) -> bool:
	var far := strain(g)
	g.near = g.near or far < 1.2
	return far > (TORN if g.near else 6.0)

## Slide it along the ground: a heave of the lever, or a log rolling out of the face of the jam.
func shove(body: RigidBody3D, by: Vector3, pace_ := 1.0) -> void:
	wake(body)
	if body.get_meta("wrench", 0.0) > 0.0 or body.global_position.distance_to(body.get_meta("shoved", Vector3.INF)) < 0.1:
		body.set_meta("wrench", 6.0)      # the last heave did nothing: from here on it is wrenched out from under whatever holds it
	body.set_meta("shoved", body.global_position)
	body.set_meta("shove", [Vector3(by.x, 0, by.z).normalized() * pace_, Vector2(by.x, by.z).length() / pace_])

## Whatever lies near this must find its own rest again.
func wake(body: RigidBody3D) -> void:
	for b in loose:
		if b == body or b.global_position.distance_to(body.global_position) < b.get_meta("half") + float(body.get_meta("half")):
			b.freeze = false
			b.sleeping = false
			b.set_meta("still", 0.0)

func _physics_process(dt: float) -> void:
	_people(dt)
	for body: RigidBody3D in loose:
		_firm(body, dt)
		_clear_of_you(body)
		var half: float = body.get_meta("half")
		var r: float = body.get_meta("r")
		var y := body.global_basis.y
		var wet := 0.0
		for t: float in [-0.7, 0.0, 0.7]:
			var arm := y * half * t
			var p := body.global_position + arm
			var under := clampf((float(level.call(p)) - (p.y - r)) / (2.0 * r), 0.0, 1.0)
			wet += under / 3.0
			if under > 0.0 and not body.freeze:
				var v := body.linear_velocity + body.angular_velocity.cross(arm)
				var run: Vector3 = flow.call(p)
				var side := p.x - float(land.cx(p.z))
				if run.z > 0.3 and absf(side) > 3.5 and absf(p.z - float(land.layout.mill[1])) > 14.0 and not gripped(body):
					run.x -= signf(side) * minf(absf(side) - 3.5, 1.2) * 0.5      # the stream draws it off the shallows by the bank
				var f := Vector3(0, 9.8 * under * 1000.0 / Haul.TIMBER, 0) + (run - v) * Vector3(1.6, 2.5, 1.6) * under
				body.apply_force(f * body.mass / 3.0, arm)
			var floor_ := float(land.height(p.x, p.z))
			if p.y < floor_ - 0.5:          # beyond the solid ground
				body.global_position.y += floor_ - p.y
				body.linear_velocity.y = maxf(body.linear_velocity.y, 0.0)
		body.set_meta("afloat", lerpf(body.get_meta("afloat"), wet, 1.0 - exp(-dt * 4.0)))
		var held := gripped(body)
		var dry := 1.0 - smoothstep(0.35, 0.6, wet)
		body.angular_damp = lerpf(0.6, 5.0 if held else 30.0, dry)     # stubs and bark do not roll
		_rest(body, wet, held, dt)
		_shoved(body, dt)
		body.set_meta("mild", maxf(0.0, body.get_meta("mild") - dt))
		if player and body.get_meta("mild") <= 0.0 and not held:
			var chest := player.global_position + Vector3(0, 0.6, 0)
			var on := Geometry3D.get_closest_point_to_segment(chest, body.global_position - y * half, body.global_position + y * half)
			if on.distance_to(chest) < r + 0.5 and body.linear_velocity.length() > 1.4 and (body.linear_velocity - player.velocity).length() > 1.6:
				struck.emit(body.linear_velocity * 0.7)
		if body.linear_velocity.length() > FASTEST:
			body.linear_velocity = body.linear_velocity.limit_length(FASTEST)
	for g in grips:
		_drag(g)

## Jams, piles and people stop a loose log, unless it lies in them already: one just drawn out of the face, or that
## the jam has settled on, slides clear first. So nothing is wedged for good, and nothing is thrown. What the horse
## or a lad draws is their business. Roots and stubs catch on things only on dry ground, or no log would float far.
## Nor does a standing jam keep what you have hold of: pull for a moment and it comes out from under, and stays clear until you let go.
func _firm(body: RigidBody3D, dt: float) -> void:
	if body.freeze:
		return
	var wrench: float = maxf(0.0, body.get_meta("wrench", 0.0) - dt)
	var clear: bool = not (body.has_meta("shove") and body.get_meta("mild") > 0.0)      # just freed, it rolls right out of the face
	for g in grips:
		if g.body == body:
			clear = clear and g.to.get_object() == get_parent()
			var off: Vector3 = g.to.call() - body.to_global(g.at)
			g.stuck = g.get("stuck", 0.0) + dt if clear and Vector2(off.x, off.z).length() > 0.5 and body.linear_velocity.length() < 0.25 else 0.0
			g.out = g.get("out", false) or g.stuck > 0.8
			clear = clear and not g.out
	body.set_meta("wrench", wrench)
	clear = clear and wrench == 0.0
	if clear:
		_touch.collision_mask = FIRM
		for p: Dictionary in body.get_meta("parts"):
			_touch.shape = p.core
			_touch.transform = p.solid.global_transform
			if clear and get_world_3d().direct_space_state.intersect_shape(_touch, 1):
				clear = false
	body.collision_mask = 1 | 4 | (FIRM if clear else 0)
	var wet := afloat(body)
	var smooth := not clear or gripped(body) or wet > 0.5
	if smooth or wet < 0.3:
		for c in body.get_children():
			if c.has_meta("bump") and c.disabled != smooth:
				c.transform = c.get_meta("bump")[0].transform.orthonormalized() * c.get_meta("bump")[1]
				c.disabled = smooth

## A log you are standing in, because you have just let go of it and turned back, lets you out before it is solid again.
func _clear_of_you(body: RigidBody3D) -> void:
	if not player or (gripped(body) and not body.has_meta("astride")):
		return
	var foot := player.global_position + Vector3(0, 0.28, 0)
	var y: Vector3 = body.global_basis.y * float(body.get_meta("half"))
	var c := Geometry3D.get_closest_points_between_segments(foot, foot + Vector3(0, 1.14, 0), body.global_position - y, body.global_position + y)
	var gap := c[0].distance_to(c[1]) - float(body.get_meta("r")) - 0.28
	if gap < -0.06:
		body.set_meta("astride", true)
		player.add_collision_exception_with(body)
	elif gap > 0.02 and body.has_meta("astride"):
		body.remove_meta("astride")
		if not gripped(body):
			player.remove_collision_exception_with(body)

## Whoever a log is coming at steps out of its way, says so, and goes back to what they were doing.
func _people(dt: float) -> void:
	var m := get_parent()
	for f: Node3D in aside.keys():
		var a: Array = aside[f]
		a[0] -= dt
		if a[0] > 0.0:
			continue
		if _bound_for(f).distance_to(a[2]) > 0.3:      # someone has sent them elsewhere since
			aside.erase(f)
		elif loose.any(func(b: RigidBody3D) -> bool: return not b.freeze and _off(b, Vector3(a[1].x, land.height(a[1].x, a[1].y), a[1].y)) < 1.2):
			a[0] = 1.0             # not until it has gone by
		else:
			aside.erase(f)
			f.go(a[1].x, a[1].y)
	var busy: Array = [m.place.bram, m.place.horse] if m.crew.tied or m.crew._led() else []
	for c: Dictionary in m.crew.lads:
		if c.job == "home":             # he is drawing one himself
			busy.append(c.who)
	var folk: Array = land.get_children().filter(func(f: Node) -> bool: return f.get_script() == Folk and f.visible and f not in busy)
	for body in loose:
		if body.freeze or afloat(body) < 0.4 and body.linear_velocity.length() + body.angular_velocity.length() < 0.6:
			continue
		var y: Vector3 = body.global_basis.y * float(body.get_meta("half"))
		for f: Node3D in folk:
			if f.position.distance_to(body.global_position) > float(body.get_meta("half")) + 6.0:
				continue
			var on := Geometry3D.get_closest_point_to_segment(f.position + Vector3(0, 0.4, 0), body.global_position - y, body.global_position + y)
			var off := (f.position - on) * Vector3(1, 0, 1)
			var by := (body.linear_velocity + body.angular_velocity.cross(on - body.global_position)).dot(off.normalized())
			var gap := off.length() - float(body.get_meta("r"))
			if absf(on.y - f.position.y) < 1.6 and (by > 0.5 and gap < 0.5 + by * 0.8 or gap < 0.4 and afloat(body) > 0.4):      # or it floats and leans on them
				_step_back(f, off.normalized(), by > 0.5)

## How far this place is from the side of a log, on the flat.
func _off(body: RigidBody3D, p: Vector3) -> float:
	var y: Vector3 = body.global_basis.y * float(body.get_meta("half"))
	var on := Geometry3D.get_closest_point_to_segment(p, body.global_position - y, body.global_position + y)
	return Vector2(p.x - on.x, p.z - on.z).length() - float(body.get_meta("r"))

## Where someone was last told to go. crew.gd leads them there by way of other places.
func _bound_for(f: Node3D) -> Vector2:
	var w: Dictionary = get_parent().crew._way_of(f)
	return w.want if w.want.is_finite() else Vector2(f.goal.x, f.goal.z)

func _step_back(f: Node3D, away: Vector3, startled: bool) -> void:
	if aside.has(f) and aside[f][0] > 2.0:      # already on the way
		return
	if not aside.has(f):
		aside[f] = [0.0, _bound_for(f) if f.moving() else Vector2(f.position.x, f.position.z), Vector2.INF]
		if startled and not f.is_horse and f.talk <= 0.0:
			_warned += 1
			f.say(WARN[_warned % WARN.size()])
	var side := f.position.x - float(land.cx(f.position.z))
	if absf(side) < 7.0:            # out of the stream by the nearer bank
		away = (away * 0.6 + Vector3(signf(side), 0, 0)).normalized()
	var to := f.position + away * 1.6
	aside[f][0] = 2.5
	aside[f][2] = Vector2(to.x, to.z)
	f.go(to.x, to.z)

## Timber that has come to rest on the ground stays there until something moves it.
func _rest(body: RigidBody3D, wet: float, held: bool, dt: float) -> void:
	if body.freeze:
		if wet > 0.55:
			wake(body)
		return
	var slow := body.linear_velocity.length() < 0.15 and body.angular_velocity.length() < 0.4
	var still: float = body.get_meta("still") + dt if slow and wet < 0.5 and not held and not body.has_meta("shove") else 0.0
	body.set_meta("still", still)
	if still > 0.6:
		body.freeze = true

func _shoved(body: RigidBody3D, dt: float) -> void:
	if not body.has_meta("shove"):
		return
	var s: Array = body.get_meta("shove")
	var p := body.global_position
	var up: float = (land.height(p.x + s[0].x * 0.3, p.z + s[0].z * 0.3) - land.height(p.x, p.z)) / 0.3
	var rise: float = maxf(up, 0.0) + 0.1 if up > 0.05 else body.linear_velocity.y
	if body.get_meta("wrench", 0.0) > 0.0:
		rise = maxf(rise, 1.1)         # up and over whatever log it met
	body.linear_velocity = Vector3(s[0].x, rise, s[0].z)
	s[1] -= dt
	if s[1] <= 0.0:
		body.remove_meta("shove")
		body.linear_velocity *= 0.3

## Hands and ropes pull hard enough to move whatever the rules let them move, and no harder.
func _drag(g: Dictionary) -> void:
	var body: RigidBody3D = g.body
	var arm: Vector3 = body.global_basis * g.at
	var d: Vector3 = g.to.call() - body.global_position - arm
	var v := body.linear_velocity + body.angular_velocity.cross(arm)
	var pull: Vector3
	if g.reach > 0.0:
		if d.length() <= g.reach:
			return
		var way := d.normalized()
		pull = way * maxf(0.0, minf((d.length() - g.reach) * 6.0, 2.0) - v.dot(way)) * 14.0
	else:
		if Haul.pace(kg(body), afloat(body)) <= 0.0:
			return
		pull = ((d * 6.0).limit_length(2.6) - v) * 10.0
	body.apply_force(pull.limit_length(18.0) * body.mass, arm)

# ---- bunches ----

## Bind these logs into one. Set right, they draw up snug; laid crooked, the twine only holds them as they lie.
func bind(bodies: Array) -> RigidBody3D:
	var logs := []
	for b: RigidBody3D in bodies:
		logs.append_array(logs_in(b))
	var ok := Haul.set_right(logs.map(func(l: Array) -> Array: return l.slice(2)))
	var one := add(logs, true)
	for b: RigidBody3D in bodies:
		drop(b)
	one.set_meta("right", ok)
	one.set_meta("from", one.global_position)
	one.freeze = true
	if ok:
		_snug(one)
	else:
		_twine(one)
	return one

func _snug(body: RigidBody3D) -> void:
	var parts: Array = body.get_meta("parts")
	var r := 0.0
	for p: Dictionary in parts:
		r = maxf(r, p.r)
	var heap := Haul.new()
	heap.wide = r * (2.0 if parts.size() == 3 else 3.0) + 0.01
	var up := (body.global_basis.inverse() * Vector3.UP * Vector3(1, 0, 1)).normalized()
	var side := Vector3.UP.cross(up)
	var order := parts.duplicate()
	order.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.r > q.r)
	var tw := body.create_tween().set_parallel()
	for p: Dictionary in order:
		var at := heap.stack(p.r)
		var to := side * at.x + up * (at.y - r) + Vector3(0, clampf(p.look.position.y, -0.15, 0.15), 0)
		var flat: Basis = p.look.basis
		var y: Vector3 = Vector3.UP * signf(flat.y.y)
		var turn := Quaternion(flat.y.normalized(), y)
		tw.tween_property(p.look, "position", to, 0.7).set_trans(Tween.TRANS_SINE)
		tw.tween_property(p.look, "quaternion", turn * flat.get_rotation_quaternion(), 0.7)
		p.solid.transform = Transform3D(Basis(), to)
	tw.chain().tween_callback(func() -> void:
		_twine(body)
		wake(body))

## Two turns of twine, each pulled round the outside of whatever it crosses.
func _twine(body: RigidBody3D) -> void:
	var half := INF
	for p: Dictionary in body.get_meta("parts"):
		half = minf(half, p.long * 0.5)
	for t: float in [-0.5, 0.5]:
		var ring := PackedVector2Array()
		for p: Dictionary in body.get_meta("parts"):
			var y: Vector3 = p.look.basis.y.normalized()
			var c: Vector3 = p.look.position + y * (t * half - p.look.position.y) / (y.y if absf(y.y) > 0.3 else 0.3 * signf(y.y))
			for k in 8:
				ring.append(Vector2(c.x, c.z) + Vector2.from_angle(k * TAU / 8.0) * (p.r * 1.12 + 0.012))
		ring = Geometry2D.convex_hull(ring)
		for k in ring.size() - 1:
			for turn: float in [-0.018, 0.018]:
				Shape.rod(body, Vector3(ring[k].x, t * half + turn, ring[k].y), Vector3(ring[k + 1].x, t * half + turn, ring[k + 1].y), 0.014, 0.014, Color(0.66, 0.55, 0.36), 4)

## Pulled crooked, it works loose and every log goes its own way.
func slip(body: RigidBody3D) -> Array:
	var parts := []
	var mid := body.global_position
	var was := body.linear_velocity
	for l: Array in logs_in(body):
		var b := add([l])
		b.linear_velocity = was + (b.global_position - mid).normalized() * 0.5 + Vector3(randf_range(-0.3, 0.3), 0.2, randf_range(-0.3, 0.3))
		parts.append(b)
	drop(body)
	return parts

## Has a crooked bunch been pulled far enough to come apart?
func slips(body: RigidBody3D) -> bool:
	return body.get_meta("bound") and not body.get_meta("right") and body.global_position.distance_to(body.get_meta("from")) > 0.8
