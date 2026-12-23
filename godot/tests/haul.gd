extends SceneTree
## Checks loose timber: the rules by themselves, then with real bodies and real keys, then two whole jams.
## Run: godot --headless --path godot --fixed-fps 60 -s res://tests/haul.gd -- --bare        (add "only <part>" for one, "seed <n>" for other timing)

const Haul := preload("res://logic/haul.gd")
const Worker := preload("res://tests/worker.gd")
var bad := 0

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1

func _rules() -> void:
	var lie := func(turns: Array, slide: Array) -> Array:
		var out := []
		for i in turns.size():
			var way := Vector3(cos(turns[i]), 0, sin(turns[i])) * 1.6
			var mid := Vector3(slide[i], 0, i * 0.35)
			out.append([mid - way, mid + way, 0.13])
		return out
	check("three side by side are set right", Haul.set_right(lie.call([0.0, 0.1, PI - 0.1], [0.0, 0.2, -0.2])))
	check("one lying across is not", not Haul.set_right(lie.call([0.0, 0.6, 0.0], [0.0, 0.0, 0.0])))
	check("nor with the ends uneven", not Haul.set_right(lie.call([0.0, 0.0, 0.0], [0.0, 1.8, 0.0])))
	check("two are not a bunch", not Haul.set_right(lie.call([0.0, 0.0], [0.0, 0.0])))
	check("the light ones come easily, the heavy slow you, the biggest will not move", Haul.pace(90.0) > 0.7 and Haul.pace(300.0) < 0.4 and Haul.pace(300.0) > 0.0 and Haul.pace(700.0) == 0.0)
	check("water carries the weight", Haul.pace(700.0, 1.0) > 0.0)
	check("the horse will not take one small log", not Haul.fit_for_horse(100.0, 1) and Haul.fit_for_horse(700.0, 1) and Haul.fit_for_horse(300.0, 3))
	var h := Haul.new()
	var held := true
	var apart := INF
	var r := RandomNumberGenerator.new()
	for i in 25:
		var a := r.randf_range(0.11, 0.3)
		var at := h.stack(a)
		var on := 0
		for q in h.pile.slice(0, -1):
			var gap: float = Vector2(q.x, q.y).distance_to(at) - q.z - a
			apart = minf(apart, gap)
			on += 1 if gap < 0.002 else 0
		held = held and (at.y < a + 0.01 or on >= 2)
	check("every log on the pile lies on the ground or on two others", held and apart > -0.002)

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	seed(int(a[a.find("seed") + 1]) if "seed" in a else 7)
	var only := a[a.find("only") + 1] if "only" in a else ""
	if only in ["", "rules"]:
		_rules()
	for part: String in ["small", "bunch", "mill", "hand", "horse"]:
		if only in ["", part]:
			print("-- ", part)
			var g: Node3D = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
			root.add_child(g)
			var w := Worker.new()
			w.job = Callable(self, "_" + part)
			g.add_child(w)
			await w.done
			_sound(g)
			bad += w.bad
			g.queue_free()
			await process_frame
			await process_frame
	print("failures ", bad)
	quit(1 if bad else 0)

## Nothing in the air, nothing under the ground.
func _sound(g: Node3D) -> void:
	var worst := 0.0
	var high := 0.0
	for b: RigidBody3D in g.drift.loose:
		for l: Array in g.drift.logs_in(b):
			var mid: Vector3 = (l[2] + l[3]) * 0.5
			worst = minf(worst, mid.y - g.land.height(mid.x, mid.z))
			if b.freeze:
				high = maxf(high, minf(l[2].y - g.land.height(l[2].x, l[2].z), l[3].y - g.land.height(l[3].x, l[3].z)) - l[4])
	check("nothing under the ground (%.2f) or hanging in the air (%.2f)" % [worst, high], worst > -0.1 and high < 1.0)

func _jam_log(w: Node, light: float, heavy: float) -> Dictionary:
	var may: Array = w.place.jam.logs.filter(func(p: Dictionary) -> bool:
		var kg := Haul.heft(p.long, p.r)
		return kg > light and kg < heavy)
	return may.reduce(func(p: Dictionary, q: Dictionary) -> Dictionary: return q if q.a.y + q.b.y > p.a.y + p.b.y else p)

## Out of the jam at once, without the work, and lying loose.
func _give(w: Node, p: Dictionary) -> RigidBody3D:
	w.place.cut_all(p.id)
	return w.place.take(p.id).body

func _small(w: Node) -> void:
	await w.click()
	await w.wait(0.8)
	var m: Node3D = w.m
	var heavy := _give(w, _jam_log(w, 400.0, 900.0))
	await w.wait(4.0)
	var was := heavy.global_position
	await w.drag(heavy, Vector2(8.0, 2.0))
	check("a log too heavy cannot be dragged (%.0f kg, moved %.2f m)" % [heavy.get_meta("kg"), heavy.global_position.distance_to(was)], heavy.global_position.distance_to(was) < 0.4)
	was = heavy.global_position
	var ok: bool = await w.pry(heavy)
	check("but the lever walks it out of the stream (%.1f m)" % heavy.global_position.distance_to(was), ok)
	var light := _give(w, _jam_log(w, 100.0, 330.0))
	await w.wait(4.0)
	var t: float = m.played
	var kg: float = light.get_meta("kg")
	ok = await w.drag(light, Vector2(m.place.pile_at.x - 1.8, m.place.pile_at.z - 2.4))
	await w.wait(2.5)
	check("one you can drag goes to the pile (%.0f kg in %.0f s)" % [kg, m.played - t], ok and m.place.pile.pile.size() == 1)

## Three light logs on the bank, laid as told, bound with twine from the pouch and given to the horse.
func _bound(w: Node, turns: Array) -> Array:
	var m: Node3D = w.m
	var logs := []
	for i in 3:
		var b := _give(w, _jam_log(w, 60.0, 250.0))
		b.remove_meta("shove")
		b.linear_velocity = Vector3.ZERO
		var way := Vector3(cos(turns[i]), 0, sin(turns[i]))
		var at := Vector3(9.6, 0.5, 4.6 + i * 0.5)
		b.global_transform = Transform3D(Basis(way.cross(Vector3.UP), way, Vector3.UP), at)
		logs.append(b)
	await w.wait(2.5)
	await w.go(9.6, 8.0)
	await w.twine()
	var out: bool = m.twine != null
	await w.sight(logs[1], 1.0)
	await w.click()
	await w.wait(1.2)
	var one: Array = w.drift.loose.filter(func(b: RigidBody3D) -> bool: return b.get_meta("bound"))
	return [out, one[0] if one else null]

func _bunch(w: Node) -> void:
	await w.click()
	await w.wait(0.8)
	var m: Node3D = w.m
	m.crew.rented = true
	var b: Array = await _bound(w, [0.0, 0.08, -0.08])
	check("twine comes out of the pouch and binds three", b[0] and b[1] != null)
	var ok: bool = await w.by_horse(b[1])
	check("a straight bunch holds, all the way to the pile", ok and m.place.pile.pile.size() == 3 and m.how.values() == ["bunch", "bunch", "bunch"])
	b = await _bound(w, [0.0, 0.7, -0.5])
	check("a crooked one can be bound too", b[1] != null and not b[1].get_meta("right"))
	await w.by_horse(b[1])
	check("but it slips apart when it is pulled", m.place.pile.pile.size() == 3 and not w.drift.loose.any(func(q: RigidBody3D) -> bool: return q.get_meta("bound")) and not m.crew.tied)

func _mill(w: Node) -> void:
	await w.click()
	var m: Node3D = w.m
	await w.stand(9.6, 8.5)
	for i in 30:
		if m.opened:
			break
		var can: Array = m.place.jam.logs.filter(func(p: Dictionary) -> bool: return m.place.jam.effort(p) < 28.0)
		var low: Dictionary = can.reduce(func(p: Dictionary, q: Dictionary) -> Dictionary: return q if q.a.y + q.b.y < p.a.y + p.b.y else p)
		m._follow(m.place.take(low.id))
		await w.wait(1.5)
	var many: int = w.drift.loose.size()
	await w.wait(360.0)
	var z: float = m.land.layout.mill[1]
	var there: int = w.drift.loose.filter(func(b: RigidBody3D) -> bool: return absf(b.global_position.z - z) < 6.0).size()
	check("loose timber reaches the mill (%d of %d)" % [there, many], there == many)
	check("and lodges there, and the wheel stands", m.opened and m.turning == 0.0 and not m.when.has("finished"))
	if there < many:
		print(w.drift.loose.map(func(b: RigidBody3D) -> String: return "%.0f kg %s v %.1f" % [w.drift.kg(b), b.global_position.snappedf(0.1), b.linear_velocity.length()]))

func _all(w: Node, hire: bool) -> void:
	await w.whole(hire)
	var m: Node3D = w.m
	check("every log is got out %s (%d on the pile, %d floods)" % ["with the horse and the lads" if hire else "with your own two hands", m.place.pile.pile.size(), m.place.jam.floods], m.when.has("finished") and w.loose_in_stream().is_empty())
	await w.wait(4.0)
	check("and the wheel turns", m.turning > 0.5)
	var mins: float = m.when.get("finished", INF) / 60.0
	print("pace: %.1f minutes at a person's speed: " % mins, w.note)
	if hire:
		check("which takes ten to fifteen minutes", mins > 10.0 and mins < 15.0)
	else:
		check("slower than with the horse, but inside twenty-five minutes", mins > 12.0 and mins < 25.0)

func _hand(w: Node) -> void:
	await _all(w, false)

func _horse(w: Node) -> void:
	await _all(w, true)
