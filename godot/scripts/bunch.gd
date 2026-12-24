extends Node3D
## Logs into a bunch: with the rope in your hands, click one that has two others by it. What lies roughly is laid
## straight first, so what you tie always holds. When it cannot be done, says why and which log to see to.

const Haul := preload("res://logic/haul.gd")
const LOOSE := 0.2           # each log is reckoned this much thicker, so they may lie a good step apart
const GREAT := 650.0         # more than this goes to the horse by itself
const NEAR := 1.3            # a log let go this close to one that lies there is laid along it
const ROUND := 14.0          # how far about to look for one that might do

var m: Node3D
var laying := {}             # bodies being laid just now
var made := 0

func tool(kind: String, thing: Node3D, with: String, _at: Vector3) -> bool:
	if kind != "loose" or with != "rope" or thing.get_meta("bound") or m.crew.tied:
		return false
	if laying.has(thing):
		return true
	var got := with_it(thing)
	if got.size() >= Haul.FEW:
		_tie_up(got)
		return true
	if m.drift.kg(thing) > Haul.MOST:       # one for Juno as it is
		return false
	explain(thing)
	return true

## It lies on the ground, on the bank or in the shallows, and nobody has it.
func lies(b: RigidBody3D) -> bool:
	if b.get_meta("bound") or m.drift.gripped(b) or laying.has(b) or b.is_queued_for_deletion():
		return false
	return not m.drift.in_stream(b, m.RUNNING) or b.freeze or (m.drift.afloat(b) < 0.5 and b.linear_velocity.length() < 0.4)

## This log and those near enough to go into one bunch with it. Empty if it does not lie still.
func with_it(body: RigidBody3D) -> Array:
	if not lies(body) or m.drift.kg(body) > GREAT:
		return []
	var may: Array = m.drift.loose.filter(func(b: RigidBody3D) -> bool: return lies(b) and m.drift.kg(b) <= GREAT and _apart(b, body) < ROUND)
	return Haul.beside(may.map(func(b: RigidBody3D) -> Array:
		var l: Array = m.drift.logs_in(b)[0]
		return [l[2], l[3], l[4] + LOOSE]), may.find(body)).map(func(i: int) -> RigidBody3D: return may[i])

func _apart(a: Node3D, b: Node3D) -> float:
	return a.global_position.distance_to(b.global_position)

## Any that could be bound where they lie: for whoever wants to tell you so.
func ready_near(p: Vector3, far: float) -> Array:
	for b: RigidBody3D in m.drift.loose:
		if b.global_position.distance_to(p) < far and lies(b):
			var got := with_it(b)
			if got.size() >= Haul.FEW:
				return got
	return []

# ---- why not ----

## Why this one will not go into a bunch: [why, the log to see to next].
func why(body: RigidBody3D) -> Array:
	if m.drift.kg(body) > GREAT:
		return ["great", body]
	if not lies(body):
		return ["wet", body]
	var got := with_it(body)
	var best: RigidBody3D = null
	for b: RigidBody3D in m.drift.loose:
		if b in got or b.get_meta("bound") or m.drift.gripped(b) or m.drift.kg(b) > Haul.MOST:
			continue
		if best == null or _apart(b, body) < _apart(best, body):
			best = b
	if best == null:
		return ["none", body]
	if _apart(best, body) < ROUND:
		return ["far" if lies(best) else "swims", best]
	return ["few", best]

func explain(body: RigidBody3D) -> void:
	m.sounds.hand("rope")
	var w := why(body)
	var hob := m.get_node_or_null("Hob")
	if hob:
		hob.about_a_log(w[0], w[1], with_it(body).size())
	elif m.line:
		m.line.answer(WHY[w[0]])

const WHY := {
	great = "Too big for a bunch. Rope it to Juno by itself.",
	wet = "It’s still swimming. Drag it up till it lies.",
	few = "Three make a bunch. Fetch another.",
	far = "That one’s too far off. Drag it up beside.",
	swims = "That one by it is still swimming. Drag it up alongside.",
	none = "Three make a bunch. Lever another out of the jam.",
}

# ---- laying ----

## Where `b` would lie straight along `by`, `off` metres to its side, ends even.
func _place(b: RigidBody3D, by: Vector3, way: Vector3, off: float) -> Transform3D:
	var side := way.cross(Vector3.UP).normalized()
	var half: float = b.get_meta("half")
	var r: float = b.get_meta("r")
	var y := b.global_basis.y.normalized()
	var along := way if y.dot(way) >= 0.0 else -way
	var mid := by + side * off
	var on := []
	for t: float in [-1.0, 0.0, 1.0]:
		var p := mid + along * half * t
		on.append(float(m.land.height(p.x, p.z)) + r + 0.03)
	var lift := maxf(0.0, on[1] - (on[0] + on[2]) * 0.5)      # over a hump
	var a := Vector3(mid.x, on[0] + lift, mid.z) - along * half
	var c := Vector3(mid.x, on[2] + lift, mid.z) + along * half
	a.y = on[0] + lift
	c.y = on[2] + lift
	var to := (c - a).normalized()
	return Transform3D(Basis(Quaternion(y, to)) * b.global_basis, (a + c) * 0.5)

static func _level(b: RigidBody3D) -> Vector3:
	var y := b.global_basis.y.slide(Vector3.UP)
	return y.normalized() if y.length() > 0.01 else Vector3.RIGHT

func _lay(b: RigidBody3D, to: Transform3D, then := Callable()) -> void:
	laying[b] = true
	var from := b.global_transform
	b.remove_meta("shove")
	b.linear_velocity = Vector3.ZERO
	b.angular_velocity = Vector3.ZERO
	b.freeze = true
	var tw := b.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_method(func(t: float) -> void:
		var x := from.interpolate_with(to, t)
		x.origin.y += sin(t * PI) * 0.12
		b.freeze = true
		b.global_transform = x, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func() -> void:
		laying.erase(b)
		if then.is_valid():
			then.call()
		else:
			m.drift.wake(b))

## Straight, side by side about the heaviest, which stays where it is. Then round goes the rope.
func _tie_up(got: Array) -> void:
	m.sounds.hand("rope")
	m.hands.use()
	m._drop_sight()
	var main: RigidBody3D = got.reduce(func(a: RigidBody3D, b: RigidBody3D) -> RigidBody3D: return b if m.drift.kg(b) > m.drift.kg(a) else a)
	var way := _level(main)
	var side := way.cross(Vector3.UP).normalized()
	var by := main.global_position
	var order := got.duplicate()
	order.sort_custom(func(a: RigidBody3D, b: RigidBody3D) -> bool: return (a.global_position - by).dot(side) < (b.global_position - by).dot(side))
	var k := order.find(main)
	var left := {n = got.size() - 1}
	var done := func() -> void:
		left.n -= 1
		if left.n <= 0:
			_round(got)
	for dir: int in [-1, 1]:
		var off := 0.0
		var last: RigidBody3D = main
		var i := k + dir
		while i >= 0 and i < order.size():
			var b: RigidBody3D = order[i]
			off += (float(last.get_meta("r")) + float(b.get_meta("r")) + 0.02) * dir
			_lay(b, _place(b, by, way, off), done)
			last = b
			i += dir

func _round(got: Array) -> void:
	got = got.filter(func(b: Variant) -> bool: return is_instance_valid(b) and not b.is_queued_for_deletion())
	if got.size() < Haul.FEW:
		return
	m.sounds.at("timber", got[0].global_position)
	m.sounds.at("rope", got[0].global_position)
	m._drop_sight()
	m.drift.bind(got)
	made += 1
	m.tale.kept.bunches = int(m.tale.kept.get("bunches", 0)) + 1

## You have let this go. Beside one that lies there, it is set down neatly along it.
func set_down(b: RigidBody3D) -> void:
	if b.get_meta("bound") or m.place.by_pile(b) or m.drift.afloat(b) > 0.5:
		return
	var mine: Array = m.drift.logs_in(b)[0]
	var best: RigidBody3D = null
	var least := NEAR
	for o: RigidBody3D in m.drift.loose:
		if o == b or not lies(o) or absf(_level(o).dot(_level(b))) < 0.5:      # more than about 60 degrees off is meant
			continue
		var its: Array = m.drift.logs_in(o)[0]
		var c := Geometry3D.get_closest_points_between_segments(mine[2], mine[3], its[2], its[3])
		var gap: float = c[0].distance_to(c[1]) - mine[4] - its[4]
		if gap < least and _apart(o, b) < 3.5:
			least = gap
			best = o
	if best == null:
		return
	var way := _level(best)
	var side := way.cross(Vector3.UP).normalized()
	var by := best.global_position
	var dir := 1.0 if (b.global_position - by).dot(side) >= 0.0 else -1.0
	var off: float = float(best.get_meta("r")) + float(b.get_meta("r")) + 0.05
	for tries in 6:                # somebody lies there already: the far side of him
		var to := _place(b, by, way, off * dir)
		var in_the_way: float = 0.0
		for o: RigidBody3D in m.drift.loose:
			if o == b or o == best or o.get_meta("bound"):
				continue
			var its: Array = m.drift.logs_in(o)[0]
			var y := to.basis.y.normalized() * float(b.get_meta("half"))
			var c := Geometry3D.get_closest_points_between_segments(to.origin - y, to.origin + y, its[2], its[3])
			if c[0].distance_to(c[1]) < float(mine[4]) + float(its[4]):
				in_the_way = maxf(in_the_way, float(its[4]) * 2.0 + 0.05)
		if in_the_way == 0.0:
			if to.origin.distance_to(b.global_position) < 3.5:
				_lay(b, to)
			return
		off += in_the_way
