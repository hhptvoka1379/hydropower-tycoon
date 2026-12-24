extends SceneTree
## Checks what tells you what to do: the line you type on, every place it can put you, the rope, the jobs, Hob.
## Run: bash godot/tests/run.sh guide

const Commands := preload("res://logic/commands.gd")
const Jobs := preload("res://logic/jobs.gd")
const Tale := preload("res://logic/tale.gd")
var bad := 0
var m: Node3D
var line: Node3D
var guide: Node3D

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1

func wait(s: float) -> void:
	await create_timer(s).timeout

func press(k: Key, ch := 0) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.unicode = ch if down else 0
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func type(words: String) -> void:
	for c in words:
		press(KEY_NONE if c in "\\/ " else OS.find_keycode_from_string(c.to_upper()), c.unicode_at(0))

## Types a line and gives the answer.
func said(words: String) -> String:
	line.reply.text = ""
	type(words)
	press(KEY_ENTER, 13)
	return line.reply.text

func _initialize() -> void:
	_words()
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	line = m.get_node("Line")
	guide = m.get_node("Guide")
	await wait(0.5)
	m.swap("")
	await _typing()
	await _going()
	await _binding()
	await _doing()
	await _over_the_hill()
	print("failures ", bad)
	quit(bad)

func _words() -> void:
	check("a word is finished", Commands.ends("\\ti", {}) == ["\\time"] or Commands.ends("\\ti", {})[0] == "\\time ")
	check("and a place", Commands.ends("\\go chu", {go = ["mill", "church", "village"]}) == ["\\go church"])
	check("part of a name is enough, the best first", Commands.matches("well", ["village well", "wellhead"]) == ["wellhead", "village well"])
	check("a slip of the finger is known", Commands.nearest("tmie", Commands.names()) == "time" and Commands.nearest("gp", Commands.names()) == "go" and Commands.nearest("jbos", Commands.names()) == "jobs")
	check("numbers are held to their range", Commands.number(Commands.find("time"), "14") == 14 and Commands.number(Commands.find("time"), "99") is String and Commands.number(Commands.find("time"), "noon") is String)
	check("everything how can explain is written", Commands.HOW.values().all(func(s: String) -> bool: return s.length() > 30 and s.length() < 260))

func _skipping() -> void:
	var manor := m.get_node("Manor")
	await wait(3.0)                   # they have begun
	check("the gathering is on, and the work not yours yet", manor.stage in ["gather", "offer", "seek"] and not m.tale.has("work"))
	var words := said("\\skip")
	await wait(0.5)
	check("skip ends it and the work is yours: " + words, manor.stage == "work" and m.tale.has("work") and manor.lines.is_empty() and manor.folk.values().all(func(f: Node3D) -> bool: return f.talk <= 0.0))
	check("they go home", manor.ways.has("edgar") or manor.folk.edgar.moving() or manor._at("edgar").distance_to(manor.home.edgar) < 1.0)
	check("next is the first jam", Jobs.next(m.tale, m.hour).id == "jam0" or "jam" in Jobs.next(m.tale, m.hour).id)
	check("skip again does no harm", said("\\skip") == "Nobody’s telling you anything.")

func _typing() -> void:
	var from: Vector3 = m.pos
	press(KEY_BACKSLASH, 92)
	check("the stroke opens the line", line.open and line.text == "\\")
	type("pwoiu")
	check("no other key does anything", m.mode == "" and line.text == "\\pwoiu")
	press(KEY_ESCAPE)
	check("Escape leaves it", not line.open and m.mode == "")
	press(KEY_7, 47)                  # where / is on a German keyboard
	check("so does / wherever the key is", line.open)
	type("he")
	check("what it may be stands behind it", line.ghost.text == "lp")
	type("x")
	press(KEY_BACKSPACE)
	press(KEY_TAB, 9)
	check("Tab finishes it", line.text == "\\help")
	press(KEY_ENTER, 13)
	check("help lists every one", Commands.names().all(func(n: String) -> bool: return n == "hob" or ("\\" + n) in line.reply.text))
	check("credits names all who must be named", _named(said("\\credits")))
	type("\\h")
	press(KEY_TAB, 9)
	press(KEY_TAB, 9)
	check("Tab again takes the next", line.text == "\\how ")
	press(KEY_ESCAPE)
	type("\\go jo")
	check("people too", line.ghost.text == "an")
	press(KEY_ESCAPE)
	type("\\g")
	press(KEY_TAB, 9)
	press(KEY_TAB, 9)
	check("and once the word is certain, on to the places", line.text.length() > 5)
	press(KEY_ESCAPE)
	check("a wrong word gets the nearest right one", "\\time" in said("\\tmie 14"))
	press(KEY_BACKSLASH, 92)
	press(KEY_UP)
	check("Up brings back the last", line.text == "\\tmie 14")
	press(KEY_ESCAPE)
	await wait(0.2)
	check("and you have not moved", m.pos.distance_to(from) < 0.1)

## Every title in audio/CREDITS.md that stands under a licence asking for the name. A file made of two has both in one line.
func _named(text: String) -> bool:
	var n := 0
	for l in FileAccess.get_file_as_string("res://audio/CREDITS.md").split("\n"):
		var c := l.split("|")
		if c.size() < 6 or not "CC BY" in c[5]:
			continue
		var who := c[3].split(" + ")
		var under := c[5].split(" + ")
		for i in who.size():
			if "CC BY" in under[mini(i, under.size() - 1)]:
				n += 1
				if not who[i].strip_edges().get_slice(" (", 0).trim_prefix("The ") in text:
					print("not named: ", who[i])
					return false
	return n > 10

func _dry() -> bool:
	return m.land.water_depth(m.pos.x, m.pos.z) < 0.02 and absf(m.pos.y - m.land.height(m.pos.x, m.pos.z)) < 0.45

func _faces(at: Vector2) -> bool:
	var d := (at - Vector2(m.pos.x, m.pos.z)).normalized()
	return d.dot(Vector2(-sin(m.yaw), -cos(m.yaw))) > 0.95

func _going() -> void:
	for n: String in guide.places():
		if n == "start":
			continue
		var words: String = guide.go(n)
		var here: Vector3 = m.pos
		var free: bool = guide.fit(Vector2(here.x, here.z), n == "bed")
		await wait(0.5)
		var far: float = guide.places()[n][0].distance_to(Vector2(m.pos.x, m.pos.z))
		check("%s: dry, clear, %.0f m off, looking at it (%s)" % [n, far, words], free and _dry() and m.pos.distance_to(here) < 0.6 and far < 22.0 and _faces(guide.places()[n][0]))
	for who: String in guide.people():
		var words := said("\\go " + who)
		var here: Vector3 = m.pos
		await wait(0.3)
		var f: Node3D = guide.people()[who]
		check("%s: beside them (%s)" % [who, words], _dry() and m.pos.distance_to(here) < 0.5 and f.position.distance_to(m.pos) < 6.0)
	check("no such place, and the nearest there is", "\\go mill" in said("\\go mll"))
	check("with your hand out of the way", said("/go jam 3") == "By the third jam." and m.place.here == 2 and m.place.timber.size() == m.place.jam.logs.size())

func _doing() -> void:
	said("\\time 14")
	check("it is two in the afternoon", absf(m.hour - 14.0) < 0.2)
	said("\\pence 20")
	check("twenty pence", m.pockets.pence == 20)
	said("\\day 4")
	check("the fourth day, and every morning between", m.tale.day == 4 and m.tale.times("day") == 3)
	said("\\fast")
	check("fast", m.brisk > 2.0)
	said("\\fast")
	check("and not", m.brisk == 1.0)
	check("how to bind", "rope" in said("\\how bind"))
	guide.go("jam 3")
	check("where", "jam" in said("\\where"))
	check("the first job is Edgar's", "Edgar" in said("\\jobs"))
	said("\\next")
	await wait(0.3)
	check("next puts you by it", Vector2(m.pos.x, m.pos.z).distance_to(m.land.spot("crossing")) < 7.0)
	await _skipping()
	for i in 4:
		said("\\go jam %d" % (i + 1))
		await wait(0.3)
		said("\\clear")
		for k in 60:
			await wait(0.25)
			if m.tale.has("finished", {jam = i}):
				break
		check("jam %d is cleared at a word: it runs, it is finished, nothing drowned" % (i + 1), m.tale.has("running", {jam = i}) and m.tale.has("finished", {jam = i}) and m.place.sites[i].jam.floods == 0 and m.place.sites[i].timber.is_empty())
	check("clear twice is nothing", "already" in said("\\clear"))

func _cross(words: String, beyond: bool) -> void:
	said(words)
	for i in 240:
		await wait(0.25)
		var now := root.get_node_or_null("Main")
		if now and now != m and now.is_node_ready():
			m = now
			break
	line = m.get_node("Line")
	guide = m.get_node("Guide")
	await wait(1.5)
	check("%s: over the hill and there" % words, m.tale.beyond == beyond and m.mode == "" and _dry())

func _over_the_hill() -> void:
	await _cross("\\go great jam", true)
	check("by the great jam", Vector2(m.pos.x, m.pos.z).distance_to(m.place.sites[0].at) < 25.0)
	for n: String in guide.places():
		guide.go(n)
		var here: Vector3 = m.pos
		await wait(0.4)
		check("over there, %s" % n, _dry() and m.pos.distance_to(here) < 0.6)
	await _cross("\\go mill", false)
	check("and home by the mill", Vector2(m.pos.x, m.pos.z).distance_to(m.land.spot("mill")) < 22.0)

# ---- the rope ----

func _press(k: Key) -> void:
	press(k)
	await wait(0.1)

func _click() -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
	await wait(0.1)
	while m.stroke.on():
		await process_frame

func _hold(t: String) -> void:
	while m.hands.current() != t:
		await _press(KEY_O)

func _look(b: Node3D) -> bool:
	for t: float in [0.0, 0.5, -0.5, 0.8, -0.8]:
		var p: Vector3 = b.global_position + b.global_basis.y.normalized() * float(b.get_meta("half")) * t
		var d: Vector3 = p - m.cam.global_position
		m.yaw = atan2(-d.x, -d.z)
		m.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await wait(0.12)
		if m.target == b:
			return true
	return false

## Three light logs out of the jam, lying at these places: [x, z, turn].
func _strew(at: Array) -> Array:
	var out := []
	for a: Array in at:
		var may: Array = m.place.jam.logs.filter(func(p: Dictionary) -> bool: return p.r < 0.2 and p.long < 5.0)
		var p: Dictionary = may.reduce(func(p: Dictionary, q: Dictionary) -> Dictionary: return q if q.a.y + q.b.y > p.a.y + p.b.y else p)
		m.place.cut_all(p.id)
		var b: RigidBody3D = m.place.take(p.id).body
		b.remove_meta("shove")
		b.linear_velocity = Vector3.ZERO
		var way := Vector3(cos(a[2]), 0, sin(a[2]))
		b.global_transform = Transform3D(Basis(way.cross(Vector3.UP), way, Vector3.UP), Vector3(a[0], m.land.height(a[0], a[1]) + 0.5, a[1]))
		out.append(b)
	await wait(2.5)
	return out

func _bunches() -> Array:
	return m.drift.loose.filter(func(b: RigidBody3D) -> bool: return b.get_meta("bound"))

func _binding() -> void:
	guide.go("jam 1")
	await _hold("rope")
	# As in their picture: two along the edge of the water, and a third lying across under them.
	var logs := await _strew([[7.2, 4.4, 1.35], [8.0, 4.6, 1.25], [7.4, 6.2, 0.2]])
	m.pos = Vector3(9.8, m.land.height(9.8, 5.2) + 0.05, 5.2)
	await wait(0.2)
	var bunch: Node3D = m.get_node("Bunch")
	check("three lying as roughly as in their picture are near enough (%d)" % bunch.with_it(logs[1]).size(), bunch.with_it(logs[1]).size() == 3)
	check("one of them can be clicked", await _look(logs[1]))
	await _click()
	await wait(1.6)
	check("the rope binds them, and set right", _bunches().size() == 1 and _bunches()[0].get_meta("right") and _bunches()[0].get_meta("parts").size() == 3)
	m.crew.rented = true
	for i in 2:
		m.crew.stand_clear(i)
	await wait(1.5)
	if _bunches():
		await _look(_bunches()[0])
		await _click()
	check("and the rope again ties it to Juno", m.crew.tied and m.crew.cargo == (_bunches()[0] if _bunches() else null))
	await wait(5.0)
	m.crew.pull()
	for i in 200:
		await wait(0.25)
		if not m.crew.pulling:
			break
	check("who draws it to the pile", m.how.values().count("bunch") == 3)
	# What is wrong, said each time.
	logs = await _strew([[9.6, 5.0, 0.0], [9.6, 5.6, 0.1], [10.0, 9.8, 0.0]])
	check("two and one too far off", bunch.why(logs[0]) == ["far", logs[2]])
	m.pos = Vector3(9.4, m.land.height(9.4, 7.4) + 0.05, 7.4)
	await _look(logs[1])
	await _click()
	check("and it says so", _bunches().is_empty() and _told_why())
	m._let_go()
	m.held = m.drift.hold(logs[2], logs[2].global_position, m._hand_at)
	m.drift.let_go(logs[2])
	m.held = {}
	logs[2].global_transform.origin = Vector3(9.8, m.land.height(9.8, 6.6) + 0.3, 6.6)
	logs[2].rotate_y(0.4)
	bunch.set_down(logs[2])
	await wait(2.0)
	var way: Vector3 = bunch._level(logs[2])
	check("a log let go beside another is laid along it", absf(way.dot(bunch._level(logs[1]))) > 0.97 and bunch.with_it(logs[2]).size() == 3)
	await _look(logs[2])
	await _click()
	await wait(1.6)
	check("and then the three are a bunch", _bunches().size() == 1 and _bunches()[0].get_meta("right"))

func _told_why() -> bool:
	return "This one" in m.get_node("Hob").words
