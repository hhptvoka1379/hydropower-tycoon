extends SceneTree
## Over the hill and back with real keys: the gate, the lane, the second valley, and all that must outlast it.
## Run: godot --headless --path godot --fixed-fps 60 -s res://tests/far.gd -- --bare

const Land := preload("res://scripts/land.gd")
const Tale := preload("res://logic/tale.gd")
const HOME := "res://layout.json"
const FAR := "res://far.json"
var bad := 0
var m: Node3D                # whichever world there is just now
var empty := 0               # frames with no world at all
var last := {}               # where all the timber lay at the last moment before you crossed
var blind := 0               # frames in which the world changed and the map was not up

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	seed(7)
	_sheets()
	m = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(m)
	process_frame.connect(_watch)
	await wait(0.5)
	await _gate()
	var was: Dictionary = await _upset()
	await _over(true)
	was.timber = last             # what floats went on drifting while you walked
	_carried(was)
	await _valley()
	await _far_ways()
	await _river()
	m.pockets.pence += 5
	await _over(false)
	_as_it_was(was)
	check("no frame was drawn without a world (%d), and the map was up whenever it changed (%d)" % [empty, blind], empty == 0 and blind == 0)
	print("failures ", bad)
	quit(1 if bad else 0)

# ---- hands and feet ----

func _watch() -> void:
	var here: Array = root.get_children().filter(func(n: Node) -> bool: return "place" in n and "tale" in n and not n.is_queued_for_deletion())
	if here.is_empty():
		empty += 1
	elif here[-1] != m:
		m = here[-1]
		blind += 0 if m.mode == "map" and m.paper.chart.visible else 1
	elif m.has_node("Far") and m.get_node("Far").going:
		last = _timber()

func wait(s: float) -> void:
	for i in int(s * 60.0):
		await process_frame

func press(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)

func click() -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		Input.parse_input_event(e)
		await wait(0.05)

func here() -> Vector2:
	return Vector2(m.pos.x, m.pos.z)

func stand(x: float, z: float) -> void:
	m.pos = Vector3(x, m.land.height(x, z) + 0.05, z)
	await wait(0.2)

func face(p: Vector3) -> void:
	var d: Vector3 = p - (m.pos + Vector3(0, m.player.eye, 0))
	m.yaw = atan2(-d.x, -d.z)
	m.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await wait(0.25)

## Walk these points. False if stuck for three seconds. Stops when the world changes.
func walk(points: Array) -> bool:
	var world := m
	press(KEY_W, true)
	var ok := true
	for to: Vector2 in points:
		var best := INF
		var since := 0
		while ok and is_instance_valid(world) and m == world and here().distance_to(to) > 0.8:
			var d := to - here()
			m.yaw = atan2(-d.x, -d.y)
			await physics_frame
			if not is_instance_valid(world):      # over the hill between two steps
				break
			since += 1
			if d.length() < best - 0.1:
				best = d.length()
				since = 0
			ok = since < 180
	press(KEY_W, false)
	await process_frame
	return ok

func way(points: Array) -> Array:
	return points.map(func(p: Array) -> Vector2: return Vector2(p[0], p[1]))

# ---- what is checked ----

func _sheets() -> void:
	var a: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(HOME))
	var b: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FAR))
	var lost: Array = a.keys().filter(func(k: String) -> bool: return not b.has(k)) + a.stream.keys().filter(func(k: String) -> bool: return not b.stream.has(k))
	check("the far sheet has every entry the first has %s" % [lost], lost.is_empty())
	var land: Node3D = Land.new(FAR)
	var odd: Array = b.areas.filter(func(e: Dictionary) -> bool: return not Land.COVER.has(e.kind))
	odd += b.lines.filter(func(e: Dictionary) -> bool: return e.kind not in ["road", "lane", "path", "sunken", "ditch", "hedge"])
	check("and every kind in it is known %s" % [odd], odd.is_empty())
	check("the river there is half as wide again: %.0f m against %.0f" % [b.stream.bank_half * 2.0, a.stream.bank_half * 2.0], b.stream.bank_half >= a.stream.bank_half * 1.5)
	land.free()

func _gate() -> void:
	var far: Node3D = m.get_node("Far")
	var at: Vector2 = m.land.spot("gate")
	await stand(at.x - 9.0, at.y + 3.0)
	m.swap("")
	var before := here()
	check("the gate is tied, and it stops you", not far.opened and not await walk([at + Vector2(6, -1)]) and here().x < at.x + 0.3 and here() != before)
	check("someone says why", far.keeper.get_children().any(func(n: Node) -> bool: return n is Label3D and n.text != "") or far.turns.get("tied", 0) > 0)
	await stand(at.x - 2.6, at.y + 0.8)
	await face(far.gate.to_global(Vector3(1.9, 0.8, 0)))
	check("you can put a hand on it", m.target_kind == "gate")
	await click()
	await wait(0.3)
	check("and it stays shut", not far.opened)
	m.tale.tell("given", {what = "news"})
	await click()
	await wait(2.0)
	check("with word from over the hill it opens", far.opened and absf(far.gate.rotation.y) > 1.5)

func _levels() -> Array:
	return m.place.sites.map(func(s: Node3D) -> Array: return [s.jam.level, s.shown, s.opened, s.done, s.jam.floods])

## Every log and clump in the valley, and where it is.
func _timber() -> Dictionary:
	var out := {}
	for s: Node3D in m.place.sites:
		for id: String in s.timber:
			out[id] = s.timber[id].global_position
		for id: String in s.brush:
			for i in s.brush[id].size():
				out["%s brush %d" % [id, i]] = s.brush[id][i].global_position
		for n: Node3D in m.get_node("Far")._stacked(s):
			out["%s piled" % n.get_meta("id")] = n.global_position
	for b: RigidBody3D in m.drift.loose:
		for p: Dictionary in b.get_meta("parts"):
			out["%s loose" % p.id] = p.look.global_position
	return out

## Leave the first valley in a state worth keeping: two jams begun, timber loose, bound and piled.
func _upset() -> Dictionary:
	for i in 2:
		m.crew.stand_clear(i)
	for i in [0, 1]:
		var s: Node3D = m.place.sites[i]
		await stand(s.at.x + 12.0, s.at.y + 6.0)
		for k in 6:
			var top: Array = s.jam.logs.duplicate()
			top.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.a.y + p.b.y > q.a.y + q.b.y)
			s.cut_all(top[0].id)
			m._follow(m.place.take(top[0].id))
			await wait(0.4)
		await wait(3.0)
	var all: Array = m.drift.loose
	m.place.sites[0].lay_up(all[0])
	m.place.sites[0].lay_up(all[0])          # the list has moved up
	m.drift.bind([all[-1], all[-2], all[-3]])
	m.pockets.pence = 17
	m.pockets.satchel = true
	m.crew.rented = true
	m.hour = 11.25
	m.how = {hand = 2}
	m.took = 3
	await stand(270.0, 128.0)
	await wait(14.0)                         # everything has come to rest
	return {timber = _timber(), levels = _levels(), pence = 17, hour = m.hour, tool = m.hands.current(), seen = m.paper.drawn(), loose = m.drift.loose.size()}

## Through the gate and along the lane until the other world is there.
func _over(out: bool) -> void:
	var from := m
	var lane: Array = m.land.layout.lines.filter(func(l: Dictionary) -> bool: return l.kind == "sunken")
	var points := way(lane[0].points)
	if out:
		await stand(276.0, 126.0)
		points.push_front(Vector2(281, 124))
	else:
		points.reverse()
		await stand(-270.0, 38.5)
	m.swap("")
	var t := Time.get_ticks_msec()
	var began: float = m.hour
	var ok := await walk(points)
	for i in 1200:
		if m != from:
			break
		await process_frame
	print("     the lane took %.0f s of the day, %.1f s of the machine" % [(m.hour - began) * 60.0, (Time.get_ticks_msec() - t) / 1000.0])
	check("the lane %s takes you across on your own feet" % ("out" if out else "back"), ok and m != from and m.tale.beyond == out)
	await wait(1.0)
	var lane_: Array = points
	check("you come out in the lane there, on the ground, at %s" % here().round(), absf(m.pos.y - m.land.height(m.pos.x, m.pos.z)) < 0.3 and m.land.on_path(m.pos.x, m.pos.z) and lane_.size() > 0)

func _carried(was: Dictionary) -> void:
	check("purse, satchel, horse, tool and the times you were swept came along", m.pockets.pence == was.pence and m.pockets.satchel and m.crew.rented and m.hands.current() == was.tool and m.took == 3)
	check("and the day went on (%.2f, then %.2f)" % [was.hour, m.hour], m.hour > was.hour and m.hour < was.hour + 1.5)

func _valley() -> void:
	var land: Node3D = m.land
	check("this is the other valley", land.source == FAR and land.beyond and Tale.now.beyond)
	check("there is one jam, the great one", m.place.sites.size() == 1 and m.tale.jam == 4)
	check("and it is a whole one (%d logs)" % m.place.jam.logs.size(), m.place.jam.logs.size() > 50 and not m.place.site.opened)
	for i in 2:
		check("lad %d has come over to help" % (i + 1), m.place.lads[i].position.length() < 60.0 and m.crew.lads[i].paid and not m.place.lads[i].wade)
	await wait(8.0)
	var j: Vector2 = land.spot("jam")
	check("the pool stands behind it: %.2f m deep above and %.2f below" % [land.water_depth(land.cx(j.y - 12.0), j.y - 12.0), land.water_depth(land.cx(j.y + 12.0), j.y + 12.0)],
		land.water_depth(land.cx(j.y - 12.0), j.y - 12.0) > 0.8 and land.water_depth(land.cx(j.y + 12.0), j.y + 12.0) < 0.35)
	for side in [-1.0, 1.0]:          # a pile, a horse and eight people: 12 m by 14, level and dry
		var lo := INF
		var hi := -INF
		var wet := 0.0
		for x in range(15, 28):
			for z in range(-2, 13):
				var h: float = land.height(land.cx(z) + side * x, z)
				lo = minf(lo, h)
				hi = maxf(hi, h)
				wet = maxf(wet, land.water_depth(land.cx(z) + side * x, z))
		check("there is room beside the jam on the %s bank (%.1f m from low to high)" % ["left" if side < 0.0 else "right", hi - lo], hi - lo < 1.2 and wet < 0.02)
	var far: Node3D = m.get_node("Far")
	for who: Array in [[far.ferryman, "ferryman"], [far.foreman, "foreman"]]:
		var p: Vector3 = who[0].position
		await stand(p.x + 1.6, p.z + 1.2)
		m.swap("")
		await face(p + Vector3(0, 1.1, 0))
		var kind: String = m.target_kind
		await click()
		check("the %s has something to say" % who[1], kind == who[1] and far.turns.get(who[1], 0) == 1 and m.tale.has("met", {who = who[1]}))

func _far_ways() -> void:
	var land: Node3D = m.land
	m.set_process(false)
	m.set_physics_process(false)
	m.get_node("Far").set_process(false)      # or looking the lane over would take you home
	var body := CapsuleShape3D.new()
	body.radius = 0.28
	body.height = 1.25
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = body
	q.collision_mask = 1
	for l: Dictionary in land.layout.lines:
		if l.kind in ["hedge", "ditch"]:
			continue
		var line: PackedVector2Array = land.curve(l.points)
		var wrong := []
		var last := line[0]
		for p in line:
			if not land.edge.has_point(p):
				continue
			m.pos = Vector3(p.x, land.height(p.x, p.y), p.y)
			await physics_frame
			q.transform = Transform3D(Basis(), m.pos + Vector3(0, 1.12, 0))
			var river := absf(p.x - land.cx(p.y)) < 15.0
			if p.distance_to(land.spot("gate")) > 4.0 and not m.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				wrong.append("blocked at %s" % p.round())
			if land.water_depth(p.x, p.y) > 0.02 and not river:
				wrong.append("wet at %s" % p.round())
			if p != last and not river and absf(land.height(p.x, p.y) - land.height(last.x, last.y)) / p.distance_to(last) > 0.5:
				wrong.append("steep at %s" % p.round())
			last = p
		check("the %s from %s to %s is clear, dry and not steep %s" % [l.kind, l.points[0], l.points[-1], wrong.slice(0, 4)], wrong.is_empty())
	await stand(-60.0, 42.0)
	m.set_process(true)
	m.set_physics_process(true)
	m.get_node("Far").set_process(true)

func _river() -> void:
	var z: float = m.land.spot("ford").y
	var x: float = m.land.cx(z)
	for side in [-1.0, 1.0]:
		await stand(x + side * 17.0, z)
		var swept: int = m.took
		var ok := await walk([Vector2(x, z), Vector2(x - side * 17.0, z)])
		check("you can wade over from the %s bank" % ("near" if side < 0.0 else "far"), ok and m.took == swept)

func _as_it_was(was: Dictionary) -> void:
	check("home again", m.land.source == HOME and not m.land.beyond and m.place.sites.size() == 4)
	check("with what you earned over there", m.pockets.pence == was.pence + 5 and m.pockets.satchel and m.crew.rented)
	check("the gate still stands open", m.get_node("Far").opened)
	var now := _timber()
	var afloat := {}              # and it has drifted for a second since you came back
	for b: RigidBody3D in m.drift.loose:
		for p: Dictionary in b.get_meta("parts"):
			afloat["%s loose" % p.id] = not b.freeze
	print("     still afloat: ", afloat.keys().filter(func(k: String) -> bool: return afloat[k]))
	var moved := []
	for id: String in was.timber:
		if not now.has(id) or now[id].distance_to(was.timber[id]) > (0.3 if afloat.get(id, false) else 0.05):
			moved.append("%s by %.2f m" % [id, now[id].distance_to(was.timber[id])] if now.has(id) else id + " is gone")
	for id: String in now:
		if not was.timber.has(id):
			moved.append("new: " + id)
	check("all %d pieces of timber and brush lie where you left them %s" % [was.timber.size(), moved.slice(0, 6)], moved.is_empty())
	check("%d loose, one bunch among them still bound" % m.drift.loose.size(), m.drift.loose.size() == was.loose and m.drift.loose.filter(func(b: RigidBody3D) -> bool: return b.get_meta("bound")).size() == 1)
	var now_levels := _levels()
	var same := true
	for i in 4:
		same = same and absf(now_levels[i][0] - was.levels[i][0]) < 0.05 and absf(now_levels[i][1] - was.levels[i][1]) < 0.05 and now_levels[i].slice(2) == was.levels[i].slice(2)
	check("every jam holds its water as it did %s" % [now_levels], same)
	check("how the timber got out is remembered", m.how == {hand = 2})
	check("and the map has what you drew", m.paper.drawn() >= was.seen - 0.001)
	var s: Node3D = m.place.sites[0]
	var top: Dictionary = s.jam.logs[-1]
	s.cut_all(top.id)
	var out: Dictionary = m.place.take(top.id)
	check("and the first jam can still be worked", out.body != null and not s.timber.has(top.id))
