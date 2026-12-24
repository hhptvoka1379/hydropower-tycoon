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
