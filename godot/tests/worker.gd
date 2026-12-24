extends "res://tests/tour.gd"
## A pair of hands for the checks: walks, looks, clicks and shouts with real keys, at a person's speed.

const LANE := 0.2
const BEAT := 0.9            # between one heave and the next
const LOOK := 0.5            # to turn and find what you want

const Haul := preload("res://logic/haul.gd")

signal done
var job: Callable
var drift: Node3D
var place: Node3D
var balked := []
var note := {}               # where the time goes
var wide := 0.0              # how much further out the banks are than at the first jam

func _ready() -> void:
	m = get_parent()
	drift = m.drift
	place = m.place
	wide = m.land.extra
	_go.call_deferred()

func _go() -> void:
	await wait(0.5)
	var st: Vector2 = m.land.spot("start")      # by the first jam: it walks in straight lines, and the gathering is not on its way
	m.pos = Vector3(st.x, m.land.height(st.x, st.y), st.y)
	await job.call(self)
	done.emit()

func tell(what: String) -> void:
	if "--talk" in OS.get_cmdline_user_args() or OS.has_environment("TALK"):
		print("   %5.0f s  %s" % [m.played, what])

## What is said of the first jam, measured from the one you are at: its middle, and a line two metres below it.
func from_jam() -> Vector2:
	var s: Node3D = place.site
	return Vector2(s.at.x if s.i else 0.0, s.at.y + 2.0)

func press(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)

func flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

## Walk there on your own feet, going round whatever stops you. False if you gave up.
func go(x: float, z: float, near := 0.5, run := false) -> bool:
	var s: Node3D = place.site_near(m.player.position)
	var here := flat(m.player.position)
	if not s.opened and (here.y - s.at.y) * (z - s.at.y) < 0.0 and absf(z - s.at.y) > 2.0 and minf(absf(x - s.at.x), absf(here.x - s.at.x)) < 8.0 + wide:
		var bank: float = s.at.x + (9.2 + wide) * (1.0 if x > s.at.x else -1.0)      # the jam stands between: round its end by the bank, as anyone would
		await go(bank, here.y, 0.7)
		await go(bank, z, 0.7)
	var to := Vector2(x, z)
	var from := flat(m.player.position).distance_to(to)
	var limit := from * 1.4 + 12.0
	var t := 0.0
	var since := 0.0
	var best := INF
	press(KEY_W, true)
	if run:
		press(KEY_SHIFT, true)
	while t < limit and flat(m.player.position).distance_to(to) > near:
		var d := to - flat(m.player.position)
		m.yaw = lerp_angle(m.yaw, atan2(-d.x, -d.y), 0.25)
		m.pitch = lerpf(m.pitch, -0.25, 0.1)
		await get_tree().physics_frame
		t += 1.0 / 60.0
		if d.length() < best - 0.15:
			best = d.length()
			since = t
		elif t - since > 2.0:
			var side := KEY_A if randf() < 0.5 else KEY_D
			press(KEY_W, false)      # back out first: sideways alone does not get you out of a corner
			await key(KEY_S, 0.4)
			press(KEY_W, true)
			t += 0.4
			press(side, true)
			await wait(0.8)
			press(side, false)
			t += 0.8
			since = t
			best = INF
	press(KEY_W, false)
	press(KEY_SHIFT, false)
	return flat(m.player.position).distance_to(to) <= near + 0.3

func look(p: Vector3) -> void:
	await wait(LOOK - 0.25)
	await face(p)

func have(t: String) -> void:
	while m.hands.current() != t:
		await key(KEY_O)
		await wait(0.2)

func spend(what: String, from: float) -> void:
	note[what] = note.get(what, 0.0) + m.played - from

## Find some part of this body you can see and reach. False if there is none.
func sight(body: Node3D, half: float, ends_first := false) -> bool:
	for t: float in ([0.85, -0.85, 0.5, -0.5, 0.0] if ends_first else [0.0, 0.5, -0.5, 0.85, -0.85]):
		if not is_instance_valid(body):
			return false
		var p: Vector3 = body.global_position + body.global_basis.y.normalized() * half * t
		if p.distance_to(m.cam.global_position) < 4.4:
			await face(p)
			if m.target == body:
				return true
	return false

func loose_in_stream() -> Array:
	return drift.loose.filter(func(b: RigidBody3D) -> bool: return not drift.gripped(b) and drift.in_stream(b, m.RUNNING))

## Take one log out of the jam. Returns its body, or null.
func work_free(p: Dictionary) -> RigidBody3D:
	var from: float = m.played
	var id: String = p.id
	var mid: Vector3 = (p.a + p.b) * 0.5
	var got: RigidBody3D = null
	for side: float in [0.0, 0.3, -0.3, 0.45, -0.45]:
		var at: Vector3 = p.a.lerp(p.b, 0.5 + side)
		await go(clampf(at.x, place.jam.x0 - place.jam.half - 0.5, place.jam.x0 + place.jam.half + 0.5), from_jam().y + 1.0)
		await wait(LOOK)
		var n: Node3D = place.timber.get(id)
		while n and place.jam.find(id).brush and not place.brush[id].is_empty():
			await have("billhook")
			await face(place.brush[id][-1].global_position)
			if m.target_kind != "brush":
				break
			await click()
			await wait(BEAT)
		if not n or place.jam.find(id).is_empty() or not await sight(n, p.long * 0.5):
			continue
		await have("lever")
		for i in 40:
			var count: int = drift.loose.size()
			await click()
			if not place.timber.has(id):
				got = drift.loose.filter(func(b: RigidBody3D) -> bool: return b.get_meta("parts")[0].id == id)[0]
				break
			if place.jam.effort(p) > 28.0:
				break
			await wait(BEAT)
			if m.target != n and not await sight(n, p.long * 0.5):
				break
		if got or not place.timber.has(id):
			break
	spend("freeing", from)
	if not got:
		tell("%s at %s would not come in %.0f s, me %s, sees %s" % [id, mid.snappedf(0.1), m.played - from, m.pos.snappedf(0.1), m.target_kind])
	if got:
		await wait(1.5)         # watch what it does
	return got

## Take hold of the end nearer the bank and bring it to `to`, by way of `via`.
func drag(body: RigidBody3D, to: Vector2, via: Array[Vector2] = []) -> bool:
	var from: float = m.played
	for i in 5:                   # something may lie in the way: try it from other sides, then the other end
		if not is_instance_valid(body):
			return false
		var y: Vector3 = body.global_basis.y * float(body.get_meta("half"))
		var ends := [body.global_position - y, body.global_position + y]
		var end: Vector3 = ends[0] if (flat(ends[0]).distance_to(to) < flat(ends[1]).distance_to(to)) == (i < 3) else ends[1]
		var off := (to - flat(end)).normalized().rotated([0.0, 1.6, -1.6, 0.0, 3.1][i]) * 1.2
		await go(end.x + off.x, end.z + off.y, 0.7)
		await wait(LOOK)
		await have("rod")
		if is_instance_valid(body) and await sight(body, body.get_meta("half"), true):
			await click()
		tell("drag %.0f kg, held %s, at %s, me %s, target %s" % [drift.kg(body), not m.held.is_empty(), body.global_position.snappedf(0.1), m.pos.snappedf(0.1), m.target_kind])
		if m.held and m.held.body == body:
			for v in via:
				await go(v.x, v.y, 0.7)
			var o := from_jam()
			if to.x > o.x + 10.0 and m.pos.z < o.y + 8.0 and not via:
				await go(o.x + 8.6 + wide, o.y + LANE, 0.7)          # up the bank by the way the horse goes
			await go(to.x, to.y, 0.3 if via else 0.7)
			var ok: bool = m.held and m.held.body == body
			tell("brought to %s, still held %s" % [body.global_position.snappedf(0.1) if is_instance_valid(body) else Vector3.ZERO, ok])
			if m.held:
				await click()
			if ok:
				spend("dragging", from)
				return true
	spend("dragging", from)
	return false

## Lever a log too heavy to drag until it is clear of the stream.
func pry(body: RigidBody3D) -> bool:
	var from: float = m.played
	var heaves := 0
	var missed := 0
	var over := 0                # a few more once it is clear, so that the next does not knock it back
	while is_instance_valid(body) and drift.in_stream(body, m.RUNNING) and heaves < 150:
		var p := body.global_position
		var side := 1.0 if p.x > m.land.cx(p.z) - 1.0 else -1.0
		var reach: float = absf(body.global_basis.y.x) * float(body.get_meta("half")) + 0.9      # behind its far end
		await go(p.x - side * reach, p.z, 0.3)
		m.yaw = -side * PI * 0.5
		await have("lever")
		var last := heaves
		for i in 14:
			if not is_instance_valid(body):
				break
			if not drift.in_stream(body, m.RUNNING):
				over += 1
				if over > 4:
					break
			if m.target != body and not await sight(body, body.get_meta("half")):
				break
			if Haul.pace(drift.kg(body), drift.afloat(body)) > 0.0:
				return false
			await click()
			heaves += 1
			await wait(BEAT)
			if not is_instance_valid(body) or absf(body.global_position.x - m.player.position.x) > reach + 1.2:
				break
		if heaves == last:
			await go(p.x - side * 1.0, p.z + randf_range(-1.5, 1.5), 0.5)
			heaves += 3
			missed += 1
			if missed > 5:       # out of sight or out of reach: leave it for now
				break
	spend("levering", from)
	return is_instance_valid(body) and not drift.in_stream(body, m.RUNNING)

func shout_out(words: String) -> void:
	await say(words)
	await click()
	await wait(0.6)

## Take the ball of twine out of your pouch.
func twine() -> void:
	await key(KEY_I)
	await wait(0.8)
	var at: Vector3 = m.pockets.home(m.TWINE)
	m.pockets.point(Vector2(at.x, at.y) - m.pockets.aim)
	await wait(0.5)
	await click()
	await wait(0.6)

## Tie a loose log or a bunch to the horse, get everyone clear and have it drawn to the pile.
func by_horse(body: RigidBody3D) -> bool:
	var from: float = m.played
	for i in 3:
		if not is_instance_valid(body):
			break
		var y: Vector3 = body.global_basis.y * float(body.get_meta("half"))
		var ends := [body.global_position - y, body.global_position + y]
		var end: Vector3 = ends[0] if ends[0].x > ends[1].x else ends[1]
		await go(end.x + 1.2, end.z + 0.8, 0.7)
		await wait(LOOK)
		await have("rope")
		if not is_instance_valid(body):      # one of the lads has carried it off meanwhile
			break
		if await sight(body, body.get_meta("half"), true):
			await click()
		if m.crew.tied:
			break
	if not m.crew.tied:
		tell("could not tie %.0f kg" % (drift.kg(body) if is_instance_valid(body) else 0.0))
		return false
	await go(from_jam().x + 7.5 + wide, clampf(m.pos.z, from_jam().y + 4.0, from_jam().y + 12.0), 0.8)
	if place.lads.any(func(l: Node3D) -> bool: return m.land.height(l.position.x, l.position.z) - m.land.fall(l.position.z) < -0.3):
		await shout_out("Stand clear!")
		for i in 20:
			if place.lads.all(func(l: Node3D) -> bool: return m.land.height(l.position.x, l.position.z) - m.land.fall(l.position.z) > -0.3):
				break
			await wait(0.5)
	await shout_out("Pull!")
	var t := 0.0
	while m.crew.pulling and t < 90.0:
		await wait(0.5)
		t += 0.5
	tell("the horse took %.0f s, %s" % [t, "on the pile" if not is_instance_valid(body) else "left at %s" % body.global_position.snappedf(0.1)])
	spend("with the horse", from)
	return not is_instance_valid(body)

## Bring it straight up the nearer bank, but not the one the mill stands on.
func tow(body: RigidBody3D) -> bool:
	var p := body.global_position
	var c: float = m.land.cx(p.z)
	var side := -1.0 if p.x < c and absf(p.z - float(m.land.layout.mill[1])) > 25.0 else 1.0
	var z := minf(p.z, 29.0) if side < 0.0 and p.z > 0.0 and p.z < 60.0 else p.z
	var off: float = 7.5 + wide + 1.5 * float(body.get_meta("half"))      # far enough up that its tail is out as well
	while off < 18.0 + wide and m.land.height(m.land.cx(z) + off * side, z) - m.land.fall(z) < m.RUNNING + 0.3:
		off += 1.0               # not into a hollow or a ditch
	return await drag(body, Vector2(m.land.cx(z) + off * side, z), [Vector2(m.land.cx(z) + (7.0 + wide) * side, z)])

## Get whatever is loose in the stream out on to the bank, until this jam is done with.
func clear(s: Node3D, most: float) -> void:
	var from: float = m.played
	var turn := 0
	while m.played - from < most and not s.done:
		var out := loose_in_stream()
		if out.is_empty():
			await wait(1.0)
			continue
		out.sort_custom(func(b: RigidBody3D, c: RigidBody3D) -> bool: return b.global_position.distance_to(m.pos) < c.global_position.distance_to(m.pos))
		var b: RigidBody3D = out[turn % out.size()]
		if Haul.pace(drift.kg(b), drift.afloat(b)) > 0.0:
			await tow(b)
		else:
			await pry(b)
		turn = turn + 1 if is_instance_valid(b) and drift.in_stream(b, m.RUNNING) else 0      # leave it for now and see to another
		tell("%d still in the stream" % loose_in_stream().size())

## See to one loose log the way a sensible person would.
func deal(body: RigidBody3D) -> void:
	if Haul.pace(drift.kg(body)) > 0.0 and m.land.beyond and body.global_position.x < place.jam.x0 - 1.0:
		await tow(body)          # too wide a river to bring everything over to the pile
	elif Haul.pace(drift.kg(body)) > 0.0:
		if not await drag(body, Vector2(place.pile_at.x - 1.8, place.pile_at.z - place.pile.wide - 0.7)):
			tell("lost hold of %.0f kg" % (drift.kg(body) if is_instance_valid(body) else 0.0))
	elif m.crew.rented:
		await by_horse(body)
	elif Haul.pace(drift.kg(body), drift.afloat(body)) > 0.0:      # tow it to the nearer bank while it floats
		await tow(body)
	else:
		await pry(body)
	tell("dealt with one: %d on the pile, %d in the jam, loose in the stream %s" % [place.pile.pile.size(), place.jam.logs.size(), loose_in_stream().map(func(b: RigidBody3D) -> String: return "%.0f kg %s afloat %.1f" % [drift.kg(b), b.global_position.snappedf(0.1), drift.afloat(b)])])

## The whole job: drain it first, then from the top down, clearing each log before the next.
func whole(hire: bool) -> void:
	await wait(12.0)             # the sheet
	await click()
	await wait(2.0)
	if hire:
		await go(12.6, 1.2)
		await look(place.bram.global_position + Vector3(0, 1.3, 0))
		await click()
		await wait(4.0)
		for i in 2:
			var lad: Node3D = place.lads[i]
			await go(lad.position.x + 1.3, lad.position.z + 1.0)
			await look(lad.position + Vector3(0, 1.1, 0))
			await click()
			await wait(4.0)
			await click()
			await wait(2.0)
		tell("purse %d, horse %s, lads %s" % [m.pockets.pence, m.crew.rented, m.crew.lads.map(func(c: Dictionary) -> bool: return c.paid)])
	await go(0.4, 1.4)
	await have("rod")
	for x: float in [0.6, 1.6, -0.6, 2.4]:
		await look(Vector3(place.jam.x0 + x, -0.7, -1.4))
		if m.target_kind == "log":
			break
	for i in 9:
		await click()
		await wait(BEAT)
	if hire:
		await go(3.0, 5.0)
		await shout_out("To work!")
	var t: float = m.played
	while place.jam.level > -0.52 and m.played - t < 120.0:
		await wait(1.0)
	tell("drained to %.2f, leak %.4f" % [place.jam.level, place.jam.leak])
	await out_with_it(2400.0)

## What to take next: the highest, and in the great jam a third of the river at a time, from the near side.
func _first(p: Dictionary) -> float:
	var j: RefCounted = place.jam
	return p.a.y + p.b.y + (0.0 if not m.land.beyond else 10.0 * floorf((p.x - j.x0 + j.half) / j.half * 1.5))

## Log after log, from the top, until this jam is finished or time is up.
func out_with_it(most: float) -> void:
	var called := -INF
	var skip := 0                # so many of those it could take would not come: go on to the next, as anyone would
	var s: Node3D = place.site
	while m.played < most and not s.done:
		if (m.land.beyond or s.i) and m.played - called > 25.0 and m.place.lads.all(func(l: Node3D) -> bool: return flat(l.position).distance_to(flat(m.pos)) < m.EARSHOT) \
				and m.crew.lads.any(func(c: Dictionary) -> bool: return c.paid and not c.work) and (s.i or m.get_node("Far").gang.rest <= 0.0):
			called = m.played
			await shout_out("To work!")
		var out := loose_in_stream()
		balked = balked.filter(func(b: Variant) -> bool: return is_instance_valid(b))
		out = out.filter(func(b: RigidBody3D) -> bool: return b not in balked)
		out.sort_custom(func(b: RigidBody3D, c: RigidBody3D) -> bool: return b.global_position.distance_to(m.pos) < c.global_position.distance_to(m.pos))
		if not out.is_empty():
			await deal(out[0])
			if is_instance_valid(out[0]) and drift.in_stream(out[0], m.RUNNING):
				balked.append(out[0])        # leave it for now and see to another
			continue
		if m.opened:
			balked.clear()
			await wait(1.0)
			continue
		var can: Array = place.jam.logs.filter(func(p: Dictionary) -> bool: return place.jam.effort(p) <= 28.0)
		can.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return _first(p) > _first(q))
		if place.jam.load > 0.12:
			await wait(4.0)      # let the ditches clear
			continue
		var got: RigidBody3D = null
		if skip >= can.size():
			skip = 0
		for p: Dictionary in can.slice(skip, skip + 4):
			got = await work_free(p)
			if got or m.opened:
				break
		skip = 0 if got else skip + 4
		balked.clear()           # what would not come may lie under the jam: with one more off it, try again
		tell("freed %s, water %.2f" % ["%.0f kg" % drift.kg(got) if is_instance_valid(got) else "nothing", place.jam.level])
