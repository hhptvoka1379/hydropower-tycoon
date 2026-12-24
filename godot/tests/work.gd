extends "res://tests/guide.gd"
## Checks the work itself: one stroke at a time, what it is worth and that you see and hear it land; the lads who lend
## a hand; what the neighbours teach you.
## Run: bash godot/tests/run.sh work

const Jam := preload("res://logic/jam.gd")

func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	line = m.get_node("Line")
	guide = m.get_node("Guide")
	await wait(0.5)
	m.swap("")
	m.get_node("Manor").skip()
	m.hour = 9.0
	await _strokes()
	await _lads()
	print("failures ", bad)
	quit(bad)

func _tap() -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()

## Before a log you can get at, looking at it.
func _before(want: Callable) -> Dictionary:
	var jam: RefCounted = m.place.jam
	var may: Array = jam.logs.filter(want)
	may.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.a.y + p.b.y > q.a.y + q.b.y)
	for p: Dictionary in may:
		for t: float in [0.5, 0.3, 0.7]:
			var on: Vector3 = p.a.lerp(p.b, t)
			var x := clampf(on.x, jam.x0 - 6.0, jam.x0 + 6.0)
			m.pos = Vector3(x, m.land.height(x, 1.7) + 0.05, 1.7)
			await wait(0.15)
			var d: Vector3 = on - m.cam.global_position
			m.yaw = atan2(-d.x, -d.z)
			m.pitch = atan2(d.y, Vector2(d.x, d.z).length())
			await wait(0.15)
			if m.target_kind == "log" and m.target.get_meta("id") == p.id:
				return p
	return {}

func _strokes() -> void:
	guide.go("jam 1")
	for i in 2:
		m.crew.stand_clear(i)
	m.crew.set_process(false)
	var jam: RefCounted = m.place.jam
	var most := 0
	for p: Dictionary in jam.logs:
		if jam.effort(p) <= jam.hands * 2.0:
			most = maxi(most, ceili(jam.effort(p) / m.stroke.LEVER))
	check("no log that comes wants more than four strokes of the lever (%d)" % most, most <= 4)
	await _hold("lever")
	var p := await _before(func(q: Dictionary) -> bool: return not q.brush and jam.effort(q) > 8.0 and jam.effort(q) <= 28.0)
	check("a heavy one is within reach", not p.is_empty())
	var from: int = m.stroke.made
	var t0: float = m.played
	var bites := []
	var had: float = p.heaved
	for i in 40:                   # ten times a second for four seconds
		_tap()
		await wait(0.1)
		if p.heaved > had:
			bites.append(m.played - t0)
			had = p.heaved
	var many: int = m.stroke.made - from
	check("clicking ten times a second makes a stroke every two seconds (%d in four)" % many, many == 2 or many == 3)
	check("which bites a moment after the click (%.2f s), not at it" % (bites[0] if bites else -1.0), bites.size() == 2 and bites[0] > 0.7 and bites[0] < 1.2)
	while m.stroke.on():
		await process_frame
	from = m.stroke.made
	await wait(2.5)
	check("and no click is kept for later", m.stroke.made == from)
	p = await _before(func(q: Dictionary) -> bool: return not q.brush and jam.effort(q) <= 28.0)
	var n: int = 0
	var logs: int = jam.logs.size()
	while jam.logs.size() == logs and n < 6:
		await _click()
		n += 1
		await wait(0.2)
		if m.target_kind != "log" and jam.logs.size() == logs:
			await _before(func(q: Dictionary) -> bool: return q.id == p.id)
	check("a log is out in %d strokes" % n, n <= 4 and jam.logs.size() < logs)
	for b: RigidBody3D in m.drift.loose.duplicate():      # what just came out lies before the foot of it
		m.drift.drop(b)
	await _hold("rod")
	var foot := Vector3(jam.x0 + 0.6, -0.9, -1.0)
	m.pos = Vector3(jam.x0 + 0.6, m.land.height(jam.x0 + 0.6, 1.6) + 0.05, 1.6)
	var d: Vector3 = foot - m.pos - Vector3(0, 1.62, 0)
	m.yaw = atan2(-d.x, -d.z)
	m.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await wait(0.3)
	jam.leak = 0.0
	for i in 3:
		await _click()
	check("three strokes of the rod open all the leak there is (%.4f, on %s at %s)" % [jam.leak, m.target_kind, m.hit_at], is_equal_approx(jam.leak, jam.leak_most))
	# At a jam higher up the valley the bed lies higher too.
	guide.go("jam 3")
	m.crew.set_process(false)
	var s: Node3D = m.place.site
	var x: float = s.at.x + 0.6
	m.pos = Vector3(x, m.land.height(x, s.at.y + 3.6) + 0.05, s.at.y + 3.6)
	d = Vector3(x, s.up - 0.9, s.at.y + 1.0) - m.pos - Vector3(0, 1.62, 0)
	m.yaw = atan2(-d.x, -d.z)
	m.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await wait(0.4)
	s.jam.leak = 0.0
	await _click()
	check("the rod works at the jams further up as well (%s, %.4f)" % [m.target_kind, s.jam.leak], s.jam.leak > 0.0)
	guide.go("jam 1")
	await _hold("lever")
	p = await _before(func(q: Dictionary) -> bool: return not q.brush and jam.effort(q) <= 28.0)
	had = p.get("heaved", 0.0)
	_tap()
	await wait(0.3)
	m.swap("map")
	await wait(1.5)
	m.swap("")
	check("take out the map in the middle of it and nothing is struck", p.get("heaved", 0.0) == had and not m.stroke.on())
	m.crew.set_process(true)

## A log of this weight in the bed below the first jam, and you by the upper end of it with the rod in your hand.
func _lay(kg: float, x := 0.0, z := 9.0) -> RigidBody3D:
	for b: RigidBody3D in m.drift.loose.duplicate():
		m.drift.drop(b)
	var c: float = m.land.cx(z)
	var b: RigidBody3D = (await _strew([[c + x, z, 0.0]]))[0]
	b.set_meta("kg", kg)
	b.mass = kg
	await _stand_by(b)
	return b

func _stand_by(b: RigidBody3D) -> void:
	var end: Vector3 = b.global_position + b.global_basis.y * signf(b.global_basis.y.x) * float(b.get_meta("half"))
	m.pos = Vector3(end.x + 0.9, m.land.height(end.x + 0.9, end.z) + 0.05, end.z)
	await wait(0.2)
	await _look(b)

func _both(at: Vector2) -> void:
	for i in 2:
		var c: Dictionary = m.crew.lads[i]
		c.merge({gone = false, away = false, wait = 0.0}, true)
		c.who.visible = true
		c.who.wade = false
		c.who.position = Vector3(at.x, m.land.height(at.x, at.y + i), at.y + i)
		c.who.goal = Vector3.INF

func _until(what: Callable, most: float) -> float:
	var from: float = m.played
	while not what.call() and m.played - from < most:
		await process_frame
	return m.played - from

## Walk off with it for so long. How far it came.
func _draw(b: RigidBody3D, s: float) -> float:
	var from := b.global_position
	m.yaw = -PI * 0.5
	m.pitch = -0.2
	var e := InputEventKey.new()
	e.keycode = KEY_W
	e.physical_keycode = KEY_W
	for down in [true, false]:
		e = e.duplicate()
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		if down:
			await wait(s)
	return b.global_position.distance_to(from)

func _lads() -> void:
	var lend: Node3D = m.get_node("Lend")
	var hob: Node3D = m.get_node("Hob")
	var name_: RefCounted = lend.Name.of(m.tale)
	var gripping := func() -> int: return m.drift.grips.filter(func(g: Dictionary) -> bool: return g.has("help")).size()
	guide.go("jam 1")
	await _hold("rod")
	var b := await _lay(260.0)
	var c: float = m.land.cx(9.0)
	for l: Dictionary in m.crew.lads:
		l.gone = true
	await _click()
	var alone := await _draw(b, 3.0)
	check("nobody about, and nobody comes", lend.busy.is_empty() and not m.held.is_empty())
	if m.held:
		await _click()
	b = await _lay(260.0)
	_both(Vector2(c + 10.0, 14.0))
	await _click()
	var t := await _until(func() -> bool: return gripping.call() > 0, 20.0)
	check("take hold of a heavy one and a lad has the other end (%.1f s)" % t, gripping.call() == 1)
	var e: Dictionary = lend.busy[0] if lend.busy else {}
	if e.is_empty():
		return
	var lad: Node3D = m.crew.lads[e.i].who
	check("with both hands, leaning into it", lad._load.size() > 0 and lad.lean > 0.3 and not lad.rod.visible)
	var near := [INF, 0.0]
	var watch := func() -> void:
		near[0] = minf(near[0], lad.position.distance_to(m.pos))
		near[1] = maxf(near[1], m.land.water_depth(lad.position.x, lad.position.z))
	process_frame.connect(watch)
	var two := await _draw(b, 3.0)
	process_frame.disconnect(watch)
	check("it goes clearly faster: %.1f m where it was %.1f" % [two, alone], two > alone * 1.2)
	check("he keeps off your toes (%.1f m) and out of the deep (%.1f m)" % near, near[0] > 0.8 and near[1] < 1.25)
	check("and it comes your way", b.global_position.x > c + 1.0)
	if m.held:
		await _click()
	await wait(0.2)
	check("let go and so does he", gripping.call() == 0 and lad._load.is_empty() and lad.lean == 0.0 and lad.rod.visible)
	await wait(4.0)
	check("and steps clear (%.1f m)" % m.drift._off(b, lad.position), m.drift._off(b, lad.position) > 1.0 and not m.drift.in_stream(b, -99.0))
	await wait(4.0)
	check("then he is his own man again", lend.busy.is_empty() and m.crew.lads[e.i].job == "")

	b = await _lay(520.0)
	check("a great one is too heavy for you", m.Haul.pace(520.0, m.drift.afloat(b)) <= 0.0)
	_both(Vector2(c + 10.0, 14.0))
	await _click()
	await _until(func() -> bool: return gripping.call() == 2, 25.0)
	check("two come for it", gripping.call() == 2)
	var far := await _draw(b, 4.0)
	check("and then it moves (%.1f m)" % far, far > 0.8)
	m.shout("Stand clear!")
	await wait(0.3)
	check("Stand clear! and they let go, and stay off", gripping.call() == 0 and lend.busy.is_empty())
	if m.held:
		await _click()

	b = await _lay(260.0)
	_both(Vector2(c + 10.0, 14.0))
	name_.known.merge({will = -5.0, dick = -5.0}, true)
	await _click()
	var slow := await _until(func() -> bool: return gripping.call() > 0, 30.0)
	name_.known.clear()
	check("be rude to them and you wait longer: %.1f s, not %.1f" % [slow, t], gripping.call() == 1 and slow > t + 3.0)
	# Another log comes down on him.
	e = lend.busy[0] if lend.busy else e
	lad = m.crew.lads[e.i].who
	var other: RigidBody3D = (await _strew([[c + 5.0, 16.0, 0.0]]))[0]
	other.freeze = false
	other.global_position = lad.position + Vector3(0, 0.6, -1.0)
	other.linear_velocity = Vector3(0, 0, 1.5)
	await wait(0.2)
	check("a log comes at him and he is out of its way", not e.grip)
	if m.held:
		await _click()

	b = await _lay(260.0)
	var day: int = m.tale.day
	_both(Vector2(c + 10.0, 14.0))
	m.tale.day = lend.Days.HAY_FIRST
	await _click()
	await wait(6.0)
	check("in hay time nobody comes", gripping.call() == 0 and lend.busy.is_empty())
	m.tale.day = day
	if m.held:
		await _click()

	b = await _lay(260.0)
	_both(Vector2(c + 10.0, 14.0))
	hob.hints.kept.told.erase("whistle")
	hob._say("loose", b, b.global_position, null)
	check("Hob whistles for them, and says so", "whistl" in hob.words and lend.busy.size() == 1)
	await wait(5.0)
	check("and he waits on the bank", lend.busy.size() == 1 and gripping.call() == 0 and m.land.water_depth(m.crew.lads[lend.busy[0].i].who.position.x, m.crew.lads[lend.busy[0].i].who.position.z) < 0.3)
	hob._say("loose", b, b.global_position, null)
	check("the first time only", not "whistl" in hob.words)
