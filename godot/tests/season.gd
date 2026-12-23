extends SceneTree
## Cold spring into hay time: how warm it is, that the valley follows it between days and never while you watch,
## and that every tuft and spray is marked for what it is. bash godot/tests/run.sh season

var bad := 0

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1

func _initialize() -> void:
	_go.call_deferred()

func _go() -> void:
	var m: Node3D = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.set_physics_process(false)
	var w: Node3D = m.weather
	var land: Node3D = m.land
	m.tale.day = 1
	w.show_hour(5.0)
	check("the first morning is 0 (%.2f)" % w.warmth(), w.warmth() == 0.0)
	var last := -1.0
	var up := true
	for day in range(1, 13):
		m.tale.day = day
		w.show_hour(12.0)
		up = up and w.warmth() >= last
		last = w.warmth()
		if day in [6, 7, 8, 9]:
			var least := 1.0
			var before: float = w.warmth()
			for h in range(5, 21):
				w.show_hour(h)
				least = minf(least, w.warmth())
			check("day %d is hay time: 1 at noon, %.2f at its coldest" % [day, least], before == 1.0 and least > 0.9)
	check("no day is colder than the one before", up)
	m.tale.day = 3
	w.show_hour(6.0)
	var was: float = land.season
	var steady := true
	var step := 0.0
	var now: float = w.warmth()
	for i in range(601, 2040):
		w.show_hour(i * 0.01)
		steady = steady and land.season == was
		step = maxf(step, absf(w.warmth() - now))
		now = w.warmth()
	check("nothing grows while you watch, and the warmth of a day moves smoothly (%.4f)" % step, steady and step < 0.01)
	var first := 0.0
	var hay := 0.0
	for day: int in [1, 7]:       # the mist, at nine in the morning
		m.tale.day = day
		w.show_hour(9.0)
		if day == 1: first = w.mist.get_shader_parameter("thick")
		else: hay = w.mist.get_shader_parameter("thick")
	check("at nine the first morning's mist still lies, and hay time's has all but gone (%.3f, %.3f)" % [first, hay], first > hay * 3.0 and first > 0.02)
	m.tale.day = 1
	w.show_hour(12.0)
	check("the first noon is clear and bright (mist %.4f, sun %.2f)" % [w.mist.get_shader_parameter("thick"), w.sun.light_energy], w.mist.get_shader_parameter("thick") < 0.001 and w.sun.light_energy > 1.5)
	var south := []
	for day in range(5, 11):
		south.append(land._mown(day))
	check("the scythes go south from day 6 and are through by day 8 %s" % [south], south[0] < -1000.0 and south[1] > 1.0 and south[2] > south[1] and south[3] > south[2] and south[5] > 1000.0)
	var sorts := {}
	for key: Vector2i in [Vector2i(-2, 1), Vector2i(-3, 13), Vector2i(11, 5), Vector2i(-3, -1), Vector2i(1, -5)]:
		var box := []
		land._sow(key, 0, box, 1.0, 1.0)
		for k in 6:
			for i in range(15, box[k].size(), 16):
				sorts.get_or_add(k, {})[snappedf(box[k][i], 0.1)] = true
	check("every tuft says what it is %s" % [sorts], sorts[0].has(1.0) and sorts[1].has(0.7) and sorts[3].keys() == [0.6] and sorts[2].keys() == [0.4] and sorts[4].keys().all(func(a: float) -> bool: return a < 0.33))
	for kind: String in ["oak", "thorn", "apple", "yew"]:
		var c: PackedColorArray = land._tree(kind, 3)[0][2]
		var n := [0, 0, 0]       # blossom, leaf, wood or evergreen
		for q in c:
			n[0 if q.a < 0.47 else (1 if q.a < 0.99 else 2)] += 1
		check("%s: %d corners of blossom, %d of leaf, %d of wood" % [kind, n[0], n[1], n[2]], n[2] > 0 and (n[1] > 0) == (kind != "yew") and (n[0] > 0) == (kind in ["thorn", "apple"]))
	var t := Time.get_ticks_usec()
	for i in 20:
		land.ripen(i / 20.0, 7)
	print("a new day costs %.2f ms" % ((Time.get_ticks_usec() - t) / 20000.0))
	print("failures ", bad)
	quit(bad)
