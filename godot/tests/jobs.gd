extends "res://tests/guide.gd"
## Checks the jobs from the first to the last: each can be read, has its number on the map, is reached by pressing it,
## has the pole standing by it, and is struck out when done.
## Run: bash godot/tests/run.sh jobs

const Talk := preload("res://logic/talk.gd")

func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	line = m.get_node("Line")
	guide = m.get_node("Guide")
	await wait(0.6)
	m.swap("")
	await _all()
	print("failures ", bad)
	quit(bad)

func _job(id: String) -> Dictionary:
	for j: Dictionary in guide.jobs():
		if j.id == id:
			return j
	return {}

## Read it, press its number with the map up, and see where that puts you.
func _reach(id: String) -> void:
	var j := _job(id)
	if j.is_empty():
		check(id + " is there to do", false)
		return
	check("%d  %s. %s" % [j.n, j.what, j.how], j.what.length() < 48 and j.how.length() > 12 and j.how.length() < 130 and j.n >= 1 and j.n <= 9)
	m.pos = Vector3(-60, m.land.height(-60, 100) + 0.05, 100)
	var was: float = m.hour
	m.swap("map")
	await wait(0.6)
	press(KEY_0 + j.n as Key, 48 + j.n)
	await wait(0.9)
	var off: float = guide.at(_job(id)).distance_to(Vector2(m.pos.x, m.pos.z))
	check("   its number puts you there, dry (%.0f m), and %.0f minutes go by" % [off, (m.hour - was) * 60.0], off < 16.0 and _dry() and m.mode == "" and m.hour - was > 0.05 and m.hour - was < 1.1)
	var foot: Vector3 = guide.pole.position
	check("   and the pole is there", guide.pole.visible and Vector2(foot.x, foot.z).distance_to(guide.at(_job(id))) < 2.0)

func _struck(id: String) -> void:
	check("   done, it is struck out", _job(id).get("done", false))

func _all() -> void:
	var tale: RefCounted = m.tale
	check("to begin with there is one", guide.jobs().size() == 1)
	await _reach("work")
	m.get_node("Manor")._yes()
	_struck("work")
	check("then the first jam", guide.chosen().id == "jam0")
	m.hour = 9.0
	await _reach("jam0")
	var far: Vector3 = m.pos + Vector3(0, 0, 130)
	m.pos = Vector3(60, m.land.height(60, 130) + 0.05, 130)
	await wait(4.0)
	check("from far off the pole stands higher (%.0f m) and its rag is larger" % guide.tall, guide.tall > 9.0 and guide.rag.scale.x > 3.0)
	guide.go("jam 1")
	guide.clear()
	# One left lying in the stream.
	var s: Node3D = m.place.sites[0]
	await wait(1.0)
	var left: RigidBody3D = await _leave_one(s)
	await wait(3.0)
	var j := _job("jam0")
	check("the job now is the loose timber: %s" % j.how, "One log left" in j.how and j.at.distance_to(Vector2(left.global_position.x, left.global_position.z)) < 0.5)
	check("not finished while one lies in the water", not tale.has("finished", {jam = 0}))
	await _reach("jam0")
	s.lay_up(left)
	await wait(5.0)
	check("and finished when it is out", tale.has("finished", {jam = 0}))
	_struck("jam0")
	m.hour = 9.0
	for id: String in ["way", "jam1", "roof"]:
		m.hour = 9.0
		await _reach(id)
	tale.tell("helped", {who = "bram"})
	_struck("way")
	for i in range(1, 4):
		m.hour = 9.0
		if i == 2:
			await _reach("grips")
			tale.tell("helped", {who = "thomas"})
			_struck("grips")
		if i > 1:
			await _reach("jam%d" % i)
		guide.go("jam %d" % (i + 1))
		guide.clear()
		await wait(6.0)
		_struck("jam%d" % i)
	m.hour = 18.0
	await _reach("wage")
	m.get_node("Cottage")._pay()
	check("   paid, it is gone", _job("wage").is_empty())
	Talk.of(tale).promised["edgar"] = tale.day + 1
	m.hour = 10.0
	await _reach("word edgar")
	Talk.of(tale).promised.clear()
	var d: RefCounted = tale.kept.days
	d.straw = 9
	check("straw on your shoulder comes first", guide.chosen().id == "roof")
	d.pegs = 9
	for h in 3:
		for k in 6:
			d.thatch(h)
	_struck("roof")
	m.hour = 19.2
	await _reach("bed")
	m.hour = 10.0
	tale.tell("given", {what = "news"})
	await _reach("hill")
	check("nine numbers at the most, no two alike", _alike())
	tale.day += 1
	tale.tell("day", {day = tale.day})
	check("next morning what was struck out is gone", guide.jobs().all(func(q: Dictionary) -> bool: return not q.done))
	await _cross("\\go great jam", true)
	check("over the hill there is the great jam", guide.chosen().id == "jam4")
	await _reach("jam4")
	guide.go("great jam")
	guide.clear()
	await wait(8.0)
	check("which can be finished", tale.has("finished", {jam = 4}))
	check("and then they are met at the crossing", guide.chosen().id == "meet")
	await _cross("\\next", false)
	check("next takes you home to them", Vector2(m.pos.x, m.pos.z).distance_to(m.land.spot("crossing")) < 7.0)
	m.get_node("Manor")._close()
	for i in 400:
		await wait(0.25)
		if m.tale.has("given", {what = "cottage"}):
			break
	check("and it is all done", m.tale.has("given", {what = "cottage"}))
	_struck("meet")

func _alike() -> bool:
	var n: Array = guide.jobs().map(func(q: Dictionary) -> int: return q.n)
	for i in n:
		if n.count(i) > 1 or i > 9 or i < 1:
			return false
	return true

## A log that was in this jam, put back loose into the stream.
func _leave_one(s: Node3D) -> RigidBody3D:
	var n: Node3D = null
	for c: Node3D in s.get_children():
		if c.has_meta("id") and not c.is_queued_for_deletion():
			n = c
			break
	var id: String = n.get_meta("id")
	var x: float = m.land.cx(s.at.y + 12.0)
	var b: RigidBody3D = m.drift.add([[id, n, Vector3(x - 1.0, s.up - 1.0, s.at.y + 11.0), Vector3(x + 1.0, s.up - 1.0, s.at.y + 13.0), 0.15]])
	await wait(0.1)
	return b
