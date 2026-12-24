extends "res://tests/guide.gd"
## Checks Hob: when he comes, what he says, where he stands, that he goes, and that he keeps out of the way.
## Run: bash godot/tests/run.sh hob

const Hints := preload("res://logic/hints.gd")
var hob: Node3D

func _initialize() -> void:
	_rules()
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	line = m.get_node("Line")
	guide = m.get_node("Guide")
	hob = m.get_node("Hob")
	await _comes()
	await _on_time()
	await _knots()
	await _straw()
	print("failures ", bad)
	quit(bad)

func _rules() -> void:
	var h := Hints.new({})
	check("something new may be said", h.may("map", 100.0))
	h.say("map", 100.0)
	check("then not again, nor anything else for a minute", not h.may("map", 120.0) and not h.may("bed", 150.0) and h.may("bed", 161.0))
	check("once more when it is still not done", h.may("map", 320.0))
	h.say("map", 320.0)
	check("and never a third time", not h.may("map", 2000.0))
	h.done("loose")
	check("nor what you have found out yourself", not h.may("loose", 2000.0))
	h.stirred(3000.0)
	check("he leaves you a minute and a half", not h.stuck(3080.0) and h.stuck(3091.0))
	h.say("next", 3091.0)
	check("then twice as long", not h.stuck(3200.0) and h.stuck(3275.0))
	h.stirred(3300.0)
	check("until you get something done", h.stuck(3391.0))
	check("every line has a key or a thing to do in it", Hints.SAY.keys().all(func(k: String) -> bool: return k == "idle" or Hints.SAY[k].all(func(s: String) -> bool: return s.count("*") >= 2 and s.count("*") % 2 == 0)))
	for k: String in Hints.SAY:
		for s: String in Hints.SAY[k]:
			if s.length() > 125 or s.count("*") % 2 == 1:
				check("too long or badly starred: " + s, false)

## Wait till he comes with this; how long it took, or -1.
func _until(what: String, most: float) -> float:
	var from: float = m.played
	var had: Array = hob.hints.kept.told.get(what, [0, 0.0]).duplicate()
	while m.played - from < most:
		await wait(0.25)
		if hob.hints.kept.told.get(what, [0, 0.0])[0] > had[0]:
			return m.played - from
	return -1.0

func _gone(most := 14.0) -> bool:
	for i in int(most * 4.0):
		await wait(0.25)
		if hob.state == "":
			return true
	return false

func _in_view() -> bool:
	return m.cam.is_position_in_frustum(hob.body.global_position + Vector3(0, 0.3, 0)) and m.cam.is_position_in_frustum(hob.voice.global_position)

func _comes() -> void:
	await wait(3.0)
	check("not while you hold the sheet", hob.visits == 0)
	m.swap("")
	var took := await _until("walk", 150.0)
	check("you stand still: he tells you how to walk (%.0f s)" % took, took > 0.0)
	await wait(1.0)
	check("before your eyes, on the ground", hob.body.visible and _in_view() and absf(hob.body.global_position.y - m.land.height(hob.body.global_position.x, hob.body.global_position.z)) < 0.15)
	check("his keys stand out", hob.lines.any(func(l: Label3D) -> bool: return l.text == "W A S D" and l.modulate == hob.KEY and l.font_size > 120))
	var from: Vector3 = hob.body.position
	check("and he is gone in a few seconds", await _gone() and not hob.body.visible)
	check("running off", hob.body.position.distance_to(from) > 4.0)
	var n: int = hob.visits
	said("\\hob")
	await wait(1.0)
	check("he comes when called", hob.visits == n + 1 and hob.body.visible)
	await _gone()

func _on_time() -> void:
	m.get_node("Manor")._yes()
	m.get_node("Manor").lines = []
	m.get_node("Manor").after = Callable()
	m.get_node("Manor")._disperse()
	guide.go("jam 1")
	var heard := []
	for i in 2400:
		await wait(0.25)
		var busy: bool = hob._hush()
		if hob.state == "rise":
			heard.append([m.played, hob.words, busy])
			await _gone()
		if m.played > 420.0:
			break
	for h: Array in heard:
		print("   %4.0f s  %s" % [h[0], h[1]])
	var gaps := range(1, heard.size()).map(func(i: int) -> float: return heard[i][0] - heard[i - 1][0])
	check("left alone by the jam he comes a few times and no more (%d)" % heard.size(), heard.size() >= 3 and heard.size() <= 6)
	check("never twice in a minute", gaps.all(func(g: float) -> bool: return g > 58.0))
	check("and tells you of the map and of the jam", hob.hints.kept.told.has("map") and (hob.hints.kept.told.has("bleed") or hob.hints.kept.told.has("lever")))

func _knots() -> void:
	guide.go("jam 1")
	await _hold("rope")
	var logs := await _strew([[9.8, 5.0, 0.0], [9.8, 10.6, 0.0]])
	m.pos = Vector3(9.2, m.land.height(9.2, 7.4) + 0.05, 7.6)
	await _look(logs[0])
	await _click()
	await wait(1.2)
	check("a knot that cannot hold brings him at once, on to the very log to fetch (%s)" % hob.words, hob.log_ == logs[1] and hob.body.global_position.distance_to(logs[1].global_position) < 2.5 and "This one" in hob.words)
	await _gone()
	logs.append_array(await _strew([[9.8, 5.7, 0.1], [9.8, 6.5, -0.1]]))
	hob.hints.kept.spoke = -1000.0
	hob.hints.kept.done.map = true
	hob.hints.kept.done.go = true
	var took := await _until("three", 40.0)
	check("three lie together: he stands on one and says so (%.0f s)" % took, took > 0.0 and hob._has_log())
	await _gone()

func _straw() -> void:
	guide.go("straw")
	var c: Node3D = m.get_node("Cottage")
	m.hour = 10.0
	hob.hints.kept.spoke = -1000.0
	c._take_straw()
	var took := await _until("straw", 20.0)
	check("the straw is on your shoulder: he says what it is (%.0f s)" % took, took >= 0.0 and took < 15.0)
	await wait(1.0)
	var to: Vector2 = (m.land.spot("cottage") - Vector2(hob.body.position.x, hob.body.position.z)).normalized()
	check("and runs for the cottage", hob.away.dot(to) > 0.6)
	await _gone()
	# From here to a whole roof, doing only what he says, with real clicks.
	guide.go("cottage")
	var heard := {}
	for i in 90:
		if c.days.whole():
			break
		var a: Array = hob.advice()
		heard[a[0]] = heard.get(a[0], 0) + 1
		await _step(c, a)
	check("doing what he says at the house, the roof gets whole (%s)" % heard, c.days.whole() and m.tale.has("given", {what = "roof"}))
	check("by way of pegs, ladder, straw, and round the back", ["hazel", "ladder", "hole", "down"].all(func(k: String) -> bool: return heard.has(k)))

func _step(c: Node3D, a: Array) -> void:
	var at: Vector3 = a[2]
	if a[0] == "hazel":
		await _hold("billhook")
	if not c.up:                                   # near enough to the thing to click it
		var q: Vector3 = c.house.to_local(at)
		var p: Vector3 = c.house.to_global(Vector3(signf(q.x) * (absf(q.x) + 1.8 if a[0] == "hazel" else 5.3), 0, q.z))
		m.pos = Vector3(p.x, m.land.height(p.x, p.z) + 0.05, p.z)
		await wait(0.2)
	var d: Vector3 = at - m.cam.global_position
	m.yaw = atan2(-d.x, -d.z)
	m.pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.3, 1.2)
	await wait(0.2)
	await _click()
	await wait(2.6 if a[0] in ["ladder", "down", "pegs"] else 0.4)
