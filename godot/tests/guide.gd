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
	check("where", "jam" in said("\\where"))
	check("the first job is Edgar's", "Edgar" in said("\\jobs"))
	said("\\next")
	await wait(0.3)
	check("next puts you by it", Vector2(m.pos.x, m.pos.z).distance_to(m.land.spot("crossing")) < 7.0)
	m.get_node("Manor")._yes()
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
