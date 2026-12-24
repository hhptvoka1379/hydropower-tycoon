extends Node3D
## The lads lend a hand, for nothing: take hold of a loose log that is heavy or in the water and whoever of them hears
## you comes, takes the other end and pulls your way, two for a great one. Let go and they let go, and step clear.
##
## For the others: willing(body), would it come with their help; send(body), Hob has whistled. A lad at this has
## crew.gd's job "lend"; when crew.gd gives him another, or none, he has let go.

const Haul := preload("res://logic/haul.gd")
const Name := preload("res://logic/name.gd")
const Days := preload("res://logic/days.gd")
const SLOW := [7.0, 0.8, 0.4]        # seconds before he sets out: where you are badly spoken of, are nobody, are liked
const STAND_BY := 40.0               # and how long he waits by a log for you to take hold of it
const CLEAR := 6.0                   # after this he goes back to what he was at
const DEEP := 1.15                   # he will not stand in more water than this
const SWIFT := 1.3                   # nor where it runs faster, in metres a second
const GRIP := 0.6                    # how high he holds it

var m: Node3D
var busy: Array[Dictionary] = []     # i, on, sent, from, till, grip, side, yaw, wade, work: `on` is null once he has let go
var left := false                    # you have called them off this one
var spoke := -1000.0

## How many of them this log wants.
func wants(body: RigidBody3D) -> int:
	if body.get_meta("bound"):
		return 0
	var kg: float = m.drift.kg(body)
	return 2 if kg > Haul.MOST else 1 if kg > Haul.LIGHT or m.drift.in_stream(body, m.RUNNING) else 0

## Would it come with those who are about?
func willing(body: RigidBody3D) -> bool:
	var n := mini(wants(body), _free(body).size() + _at(body).size())
	return n > 0 and Haul.pace(m.drift.kg(body) / (1 + n), m.drift.afloat(body)) > 0.0

## Hob has whistled: they are on their way before you have touched it.
func send(body: RigidBody3D) -> bool:
	_call(body, true)
	return not _at(body).is_empty()

## Whatever you shout, they let go; and called off, they stay off until you take hold of something else.
func shout(words: String) -> bool:
	if words in ["Stand clear!", "Come here!", "Hold!", "To work!"]:
		left = not m.held.is_empty()
		for e in busy:
			_let_go(e)
		busy.clear()
	return false

func _at(body: RigidBody3D) -> Array:
	return busy.filter(func(e: Dictionary) -> bool: return is_same(e.on, body))

## Those who would come, the nearest first.
func _free(body: RigidBody3D) -> Array:
	var crew: Node3D = m.crew
	if Days.hay(m.tale.day) and not m.tale.beyond or (crew.pulling and crew._near_jam(_flat(body.global_position)) == crew.yard):
		return []
	var may := range(crew.lads.size()).filter(func(i: int) -> bool:
		var c: Dictionary = crew.lads[i]
		return c.who.visible and not c.gone and not c.away and c.job != "home" and not crew._mowing(c.who) and _far(i) < m.EARSHOT \
			and not busy.any(func(e: Dictionary) -> bool: return e.i == i and (e.grip or is_same(e.on, body))))
	may.sort_custom(func(a: int, b: int) -> bool: return _far(a) < _far(b))
	return may

func _far(i: int) -> float:
	return _flat(m.crew.lads[i].who.position).distance_to(_flat(m.pos))

static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

func _call(body: RigidBody3D, sent: bool) -> void:
	var short := wants(body) - _at(body).size()
	if short <= 0:
		return
	for i: int in _free(body).slice(0, short):
		var c: Dictionary = m.crew.lads[i]
		var lad: Node3D = c.who
		var e := {}
		for o in busy:
			if o.i == i:
				e = o
		if e.is_empty():
			e = {i = i, wade = lad.wade and c.job == "" and not c.work, work = c.work}
			busy.append(e)
		var stand: int = Name.of(m.tale).to(["will", "dick"][i % 2])
		e.merge({on = body, sent = sent, from = m.played + SLOW[stand + 1] + i * 0.3, till = m.played + STAND_BY, grip = {}, side = 0.0, yaw = lad.rotation.y, asked = 0.0}, true)
		m.crew._down_tools(i)
		c.job = "lend"
		c.wait = 0.0                      # he is not standing about
		lad.goal = Vector3.INF
		lad.wade = false
		lad.turn_to(m.pos)
		if m.played - spoke > 60.0:
			spoke = m.played
			lad.say(["Aye, in a bit.", "Who whistled?" if sent else "Hold on, I’ll take the other end!", "Who whistled?" if sent else "Coming! I’ll take the other end."][stand + 1])

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if m.held.is_empty():
		left = false
	elif is_instance_valid(m.held.body) and not left:
		_call(m.held.body, false)
	for e: Dictionary in busy.duplicate():
		if e.on == null:
			if m.played > e.till:
				busy.erase(e)
				_back(e)
		elif not _still(e):
			_let_go(e)
			_step_clear(e)
		elif m.played > e.from:
			_help(e, dt)

func _still(e: Dictionary) -> bool:
	var crew: Node3D = m.crew
	if not is_instance_valid(e.on) or e.on.is_queued_for_deletion() or crew.lads[e.i].job != "lend" or crew._mowing(crew.lads[e.i].who):
		return false
	if crew.pulling and crew._near_jam(_flat(e.on.global_position)) == crew.yard:
		return false
	return _yours(e) or (e.sent and not e.grip and m.played < e.till)

func _yours(e: Dictionary) -> bool:
	return not m.held.is_empty() and is_same(m.held.body, e.on)

func _help(e: Dictionary, dt: float) -> void:
	var lad: Node3D = m.crew.lads[e.i].who
	if not _yours(e):                    # by the log, on the dry side of it, till you take hold
		_walk(e, _by(e.on))
		lad.turn_to(e.on.global_position)
		return
	var to := _stand(e)
	var off := _flat(to).distance_to(_flat(lad.position))
	if not _safe(to, e.on):
		if e.grip and off < 1.5:
			_let_go(e)
			_step_clear(e)
		else:
			lad.goal = Vector3.INF
		return
	if e.grip.is_empty() and off > 1.8:
		_walk(e, to)
		return
	if e.grip.is_empty() and off < 0.5:
		var end := _end(e)
		e.grip = m.drift.hold(e.on, end, _pull.bind(e))
		e.grip.help = true
		e.grip.at = e.on.to_local(end)
		if lad.rod:
			lad.rod.visible = false
		lad.carry(e.on, e.grip.at, Vector3(0, signf(m.held.at.y), 0), e.on.get_meta("r"))
	elif e.grip and off > 2.6:           # it has got away from him
		_let_go(e)
		_step_clear(e)
		return
	lad.wade = false                     # he is not at his rod
	lad.lean = 0.35 + _way().length() if e.grip else 0.0
	_steer(lad, to, clampf(off * 4.0, 0.4, 3.2))
	var y: Vector3 = e.on.global_basis.y * signf(m.held.at.y)
	var look := (Vector3(y.x, 0, y.z).normalized() + (_end(e) - lad.position) * Vector3(1, 0, 1)).normalized()
	e.yaw = lerp_angle(e.yaw, atan2(-look.x, -look.z), minf(1.0, dt * 6.0))
	lad.facing = e.yaw
	lad.rotation.y = e.yaw

## The last few steps, and beside a log: straight there, without crew.gd looking for a way round.
func _steer(lad: Node3D, to: Vector3, speed: float) -> void:
	lad.speed = speed
	if _flat(to).distance_to(_flat(lad.position)) < 0.15:
		return
	lad.go(to.x, to.z)
	var w: Dictionary = m.crew._way_of(lad)
	w.queue.clear()
	w.merge({path = PackedVector2Array(), fed = lad.goal, want = _flat(to), look = null, t = 0.0}, true)

func _walk(e: Dictionary, to: Vector3) -> void:
	var lad: Node3D = m.crew.lads[e.i].who
	if m.played < e.asked or _flat(to).distance_to(_flat(lad.position)) < 0.6:
		return
	e.asked = m.played + 0.8
	lad.speed = 3.0
	lad.wade = _yours(e)
	lad.go(to.x, to.z)

## Where on the log he takes hold: the far end from yours, and the second of them a pace nearer.
func _end(e: Dictionary) -> Vector3:
	var k := _at(e.on).find(e)
	return e.on.global_position - e.on.global_basis.y * signf(m.held.at.y) * (float(e.on.get_meta("half")) - 0.3 - 0.9 * k)

## Beside that, on the side it is moving away from.
func _stand(e: Dictionary) -> Vector3:
	var out: Vector3 = e.on.global_basis.y.cross(Vector3.UP).normalized()
	if e.side == 0.0:
		e.side = -1.0 if out.dot(m._hand_at() - m.held.body.to_global(m.held.at)) > 0.0 else 1.0
		if not _safe(_beside(e, out), e.on):
			e.side = -e.side
	return _beside(e, out)

func _beside(e: Dictionary, out: Vector3) -> Vector3:
	var p: Vector3 = _end(e) + out * e.side * (float(e.on.get_meta("r")) + 0.38)
	return Vector3(p.x, m.land.height(p.x, p.z), p.z)

## The bank by it, out of its way.
func _by(body: RigidBody3D) -> Vector3:
	var p := body.global_position
	var side := p.x - float(m.land.cx(p.z))
	var x := p.x + signf(m.pos.x - p.x) * (float(body.get_meta("half")) + 1.2)
	if absf(side) < 7.6 + m.land.extra:
		x = m.land.cx(p.z) + signf(m.pos.x - m.land.cx(p.z)) * (7.6 + m.land.extra)
	return Vector3(x, 0, p.z + 0.9)

## No deep water, no rush, nobody's log coming, and not on your toes.
func _safe(p: Vector3, body: RigidBody3D) -> bool:
	if m.land.water_depth(p.x, p.z) > DEEP or _flat(p).distance_to(_flat(m.pos)) < 0.9:
		return false
	if m.land.water_depth(p.x, p.z) > 0.1 and m.flow(p).length() > SWIFT:
		return false
	return not m.drift.loose.any(func(b: RigidBody3D) -> bool: return b != body and not b.freeze and b.linear_velocity.length() > 0.6 and m.drift._off(b, p) < 1.2)

## Which way you are drawing it, and how hard.
func _way() -> Vector3:
	var d: Vector3 = m._hand_at() - m.held.body.to_global(m.held.at)
	return Vector3(d.x, 0, d.z).limit_length(0.45)

## He pulls along the log, and only as you do, so that it still swings round behind you.
func _pull(e: Dictionary) -> Vector3:
	var at: Vector3 = e.on.to_global(e.grip.at)
	if not _yours(e):
		return at
	var y: Vector3 = e.on.global_basis.y
	var along := Vector3(y.x, 0, y.z).normalized()
	var to := at + along * _way().dot(along)
	to.y = maxf(m.crew.lads[e.i].who.position.y + GRIP, m.water_at(at))
	return to

func _let_go(e: Dictionary) -> void:
	var c: Dictionary = m.crew.lads[e.i]
	if e.grip:
		m.drift.grips = m.drift.grips.filter(func(g: Dictionary) -> bool: return not is_same(g, e.grip))
	e.grip = {}
	e.was = e.on
	e.on = null
	c.who.let_go()
	c.who.lean = 0.0
	if c.who.rod:
		c.who.rod.visible = true
	if c.job == "lend":
		m.crew._down_tools(e.i)

func _step_clear(e: Dictionary) -> void:
	var c: Dictionary = m.crew.lads[e.i]
	var lad: Node3D = c.who
	e.till = m.played + CLEAR
	if c.gone or m.crew._mowing(lad) or c.job != "":
		busy.erase(e)
		return
	lad.speed = 2.1
	lad.wade = false
	var mid: float = m.land.cx(lad.position.z)
	var side := lad.position.x - mid
	var to := _flat(lad.position)
	if absf(side) < 7.0 + m.land.extra:
		to.x = mid + signf(side) * (7.8 + m.land.extra)
	var log_: Variant = e.was
	if is_instance_valid(log_) and m.drift._off(log_, Vector3(to.x, lad.position.y, to.y)) < 1.6:      # and not where it lies, or is going
		var out := _flat(log_.global_basis.y.cross(Vector3.UP)).normalized()
		to += out * (2.2 if out.dot(to - _flat(log_.global_position)) > 0.0 else -2.2)
	lad.go(to.x, to.y)

## To his rod by the jam, or to the work you pay him for.
func _back(e: Dictionary) -> void:
	var c: Dictionary = m.crew.lads[e.i]
	if c.gone or c.job != "" or c.work or m.crew._mowing(c.who):
		return
	if e.work and c.paid:
		c.work = true
	elif e.wade and not m.crew.tied and not m.crew._running(c.yard) and _flat(c.who.position).distance_to(m.crew._at(c.yard)) < 40.0:
		m.crew._prod(e.i)
