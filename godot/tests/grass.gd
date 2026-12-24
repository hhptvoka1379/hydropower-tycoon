extends SceneTree
## What grows where, and that the tiles of grass keep to their places. bash godot/tests/run.sh grass

const Grass := preload("res://scripts/grass.gd")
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
	var land: Node3D = m.land
	var t := Time.get_ticks_msec()
	var map: PackedByteArray = Grass.bake(land)
	print("working out what grows where took %d ms, once" % (Time.get_ticks_msec() - t))
	check("a word for every metre", map.size() == land.W * land.D * 2)
	var at := func(x: float, z: float) -> int: return map[land._cell(x, z) * 2]

	# most of each kind of land by the sheet grows what it should
	var most := {}
	for k in land.cover.size():
		var c: int = land.cover[k]
		most.get_or_add(c, {})
		most[c][map[k * 2]] = most[c].get(map[k * 2], 0) + 1
	var want := {land.PASTURE: Grass.PASTURE, land.MEADOW: Grass.MEADOW, land.DRY: Grass.DRY, land.BOG: Grass.BOG, land.BARLEY: Grass.BARLEY, land.WHEAT: Grass.WHEAT,
		land.FALLOW: Grass.FALLOW, land.WOOD: Grass.WOOD, land.YARD: Grass.TURF, land.WITHY: Grass.WITHY}
	for c: int in want:
		var all := 0
		for n: int in most[c].values():
			all += n
		check("land of kind %d grows its own on %d of %d metres" % [c, most[c].get(want[c], 0), all], most[c].get(want[c], 0) > all * 0.6)

	var wet := 0
	var dry := true
	for z in range(-500, 300):
		dry = dry and at.call(land.cx(z), z) == Grass.NONE
		for side: float in [-1.0, 1.0]:
			for d in range(6, 14):
				wet += int(at.call(land.cx(z) + side * d, z) in [Grass.REED, Grass.LOW_REED])
	check("nothing grows in the stream", dry)
	check("reeds stand along it (%d metres)" % wet, wet > 500)
	var by_jam := 0
	for z in range(-7, 23):
		for x in range(5, 25):
			by_jam += int(land._trodden(land.cx(z) + x, z) and at.call(land.cx(z) + x, z) in [Grass.REED, Grass.PASTURE])
	check("the growth stays low where you work by the first jam", by_jam == 0)

	# the shader folds away whatever stands on ground worn over 0.2745, which is 70 of 255
	var green: Vector2 = land.spot("crossing")
	var church: Transform3D = m.get_node_or_null("Villagers").church if m.has_node("Villagers") else m.villagers.church
	check("no grass where the manor gathers, nor in the church", land.way[land._cell(green.x, green.y)] > 70 and land.way[land._cell(church.origin.x, church.origin.z)] > 70)
	var code := FileAccess.get_file_as_string("res://scripts/sward.gdshader")
	var same := code.contains("> 0.2745")
	for name_: String in ["PASTURE", "MEADOW", "DRY", "BOG", "BARLEY", "WHEAT", "FALLOW", "WOOD", "REED", "LOW_REED", "WITHY"]:
		same = same and (code.contains(" %s = %d," % [name_, Grass[name_]]) or code.contains(" %s = %d;" % [name_, Grass[name_]]))
	check("the shader knows them by the same numbers", same)

	# the tiles
	var g: Node3D = Grass.new(land)
	g.lay()
	g.tend(Vector3(10, 0, 10))
	var before: Array = g._rings.map(func(r: Array) -> Array: return r[2].map(func(n: Node3D) -> Transform3D: return n.transform))
	var worst := 0
	var hole := false
	for step in 400:                # 60 m out at a run, never without grass round the eye
		var eye := Vector3(10 + step * 0.15, 0, 10 - step * 0.1)
		var t2 := Time.get_ticks_usec()
		g.tend(eye)
		worst = maxi(worst, Time.get_ticks_usec() - t2)
		for i in g._rings.size():
			var size: float = g._rings[i][0]
			var out: float = Grass.RINGS[i][5]
			var box := Rect2(g._rings[i][2][0].position.x, g._rings[i][2][0].position.z, 0, 0)
			for n: Node3D in g._rings[i][2]:
				box = box.expand(Vector2(n.position.x, n.position.z))
			hole = hole or not box.grow(size * 0.5).encloses(Rect2(eye.x - out, eye.z - out, out * 2.0, out * 2.0))
	check("every ring reaches as far as it should all the way", not hole)
	print("the dearest step was %.2f ms" % (worst / 1000.0))
	var t3 := Time.get_ticks_usec()
	g.tend(Vector3(-150, 0, 200))
	print("a jump across the valley costs %.2f ms" % ((Time.get_ticks_usec() - t3) / 1000.0))
	g.tend(Vector3(10, 0, 10))
	var again: Array = g._rings.map(func(r: Array) -> Array: return r[2].map(func(n: Node3D) -> Transform3D: return n.transform))
	check("come back and every tile lies as it lay", before == again)
	g.free()
	print("failures ", bad)
	quit(bad)
