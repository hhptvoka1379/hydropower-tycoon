extends SceneTree
## Checks loose timber: the rules by themselves, then with real bodies and real keys, then two whole jams.
## Run: godot --headless --path godot --fixed-fps 60 -s res://tests/haul.gd -- --bare        (add "only <part>" for one, or several with commas, "seed <n>" for other timing)

const Haul := preload("res://logic/haul.gd")
const Worker := preload("res://tests/worker.gd")
const Tale := preload("res://logic/tale.gd")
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
	var rough: Array = lie.call([0.0, 0.25, -0.1], [0.0, 0.6, -0.5])
	for i in 3:
		for k in 2:
			rough[i][k].z += i * 0.6      # near a metre from one to the next, as you would leave them
	check("three laid down by hand, roughly side by side, will do", Haul.beside(rough, 0).size() == 3 and Haul.set_right(rough))
	check("two are not a bunch", not Haul.set_right(lie.call([0.0, 0.0], [0.0, 0.0])))
	check("the light ones come easily, the heavy slow you, the biggest will not move", Haul.pace(90.0) > 0.7 and Haul.pace(300.0) < 0.4 and Haul.pace(300.0) > 0.0 and Haul.pace(700.0) == 0.0)
	check("water carries the weight", Haul.pace(700.0, 1.0) > 0.0)
	check("what you got hold of afloat still comes when its end is up, unless it is far too heavy", Haul.pace(378.0, 0.2) > 0.0 and Haul.pace(378.0, 0.1) == 0.0 and Haul.comes(378.0, 0.1) and not Haul.comes(500.0, 0.1))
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
	var only := a[a.find("only") + 1].split(",") if "only" in a else PackedStringArray()
	if only.is_empty() or "rules" in only:
		_rules()
	for part: String in ["small", "bunch", "leave", "second", "people", "mill", "beside", "upper", "last1", "last2", "last3", "last4", "hand", "horse"]:
		if only.is_empty() or part in only:
			print("-- ", part)
			Tale.now = null       # every part starts on the first morning: by the last it was hay time, the horse dear and the lads mowing
			var g: Node3D = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
			root.add_child(g)
			var w := Worker.new()
			w.job = Callable(self, "_" + part)
			g.add_child(w)
			await w.done
			await _sound(g)
			bad += w.bad
			g.queue_free()
			await process_frame
			await process_frame
	print("failures ", bad)
	quit(1 if bad else 0)

## Nothing under the ground, and nothing that lies still only because it is held still: let go, it stays where it is,
## on the ground or on whatever is under it.
func _sound(g: Node3D) -> void:
	var worst := 0.0
	var was := {}
	for b: RigidBody3D in g.drift.loose:
		for l: Array in g.drift.logs_in(b):
			var mid: Vector3 = (l[2] + l[3]) * 0.5
			worst = minf(worst, mid.y - g.land.height(mid.x, mid.z))
		if b.freeze:
			was[b] = b.global_position.y
	for b: RigidBody3D in was:
		g.drift.wake(b)
	await create_timer(1.5).timeout
	var sank := 0.0
	for b: Variant in was:
		if is_instance_valid(b):
			sank = maxf(sank, was[b] - b.global_position.y)
	check("nothing under the ground (%.2f) or hanging in the air (the most any sinks when let go is %.2f)" % [worst, sank], worst > -0.1 and sank < 0.25)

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

## A long log left beside the pile stays there, however near its other end lies, until you lead it to the pile.
func _leave(w: Node) -> void:
	await w.click()
	await w.wait(0.8)
	var m: Node3D = w.m
	var p: Dictionary = m.place.jam.logs.filter(func(q: Dictionary) -> bool: return Haul.heft(q.long, q.r) < 320.0).reduce(func(q: Dictionary, o: Dictionary) -> Dictionary: return o if o.long > q.long else q)
	var b := _give(w, p)
	b.remove_meta("shove")
	b.linear_velocity = Vector3.ZERO
	b.global_transform = Transform3D(Basis(Vector3.FORWARD, Vector3.RIGHT, Vector3.UP), Vector3(m.place.pile_at.x - 3.0 - p.long * 0.5, 0.6, m.place.pile_at.z + 0.6))
	await w.wait(5.0)
	check("a long log left with its end by the pile stays where it is (%.1f m long)" % p.long, m.place.pile.pile.is_empty() and is_instance_valid(b))
	if is_instance_valid(b):
		await w.drag(b, Vector2(m.place.pile_at.x - 1.8, m.place.pile_at.z - 2.4))
		await w.wait(2.5)
	check("and goes on to it once you lead it there", m.place.pile.pile.size() == 1)

## The second jam's pile can be reached by hand from the stream below the jam.
func _second(w: Node) -> void:
	await w.click()
	var m: Node3D = w.m
	var s: Node3D = m.place.sites[1]
	await w.stand(s.at.x + 3.0, s.at.y + 5.0)
	await w.wait(1.0)
	var b := _give(w, _jam_log(w, 100.0, 330.0))
	await w.wait(4.0)
	var t: float = m.played
	var by: Array[Vector2] = [Vector2(s.at.x + 9.0, s.at.y + 3.0), Vector2(s.at.x + 14.4, s.at.y - 3.0)]      # round the thicket
	var ok: bool = await w.drag(b, Vector2(s.pile_at.x - 1.8, s.pile_at.z + 0.5), by)
	await w.wait(2.5)
	check("a log is drawn by hand to the second jam's pile (%.0f s)" % (m.played - t), ok and s.pile.pile.size() == 1)
	if s.pile.pile.is_empty():
		_where(w)

## Let the stream run at this jam, taking the easiest low logs, and leave all of them loose. How many there are.
func _let_run(w: Node, s: Node3D) -> int:
	var m: Node3D = w.m
	var from: Vector2 = s.at + Vector2(9.6, 10.5)
	await w.stand(from.x, from.y)
	for i in 30:
		if s.opened:
			break
		var can: Array = s.jam.logs.filter(func(p: Dictionary) -> bool: return s.jam.effort(p) < 28.0)
		if can.is_empty():
			can = s.jam.logs
		var low: Dictionary = can.reduce(func(p: Dictionary, q: Dictionary) -> Dictionary: return q if q.a.y + q.b.y < p.a.y + p.b.y else p)
		m._follow(m.place.take(low.id))
		await w.wait(1.5)
	return w.drift.loose.size()

func _where(w: Node) -> void:
	for b: RigidBody3D in w.drift.loose:
		var p := b.global_position
		print("   %.0f kg at %s, %.1f from the middle, %.2f over the bed, v %.2f, wet %.1f, frozen %s" % [w.drift.kg(b), p.snappedf(0.1), p.x - w.m.land.cx(p.z), p.y - w.m.land.height(p.x, p.z), b.linear_velocity.length(), w.drift.afloat(b), b.freeze])

func _at_mill(w: Node) -> int:
	var z: float = w.m.land.layout.mill[1]
	return w.drift.loose.filter(func(b: RigidBody3D) -> bool: return absf(b.global_position.z - z) < 6.0).size()

func _mill(w: Node) -> void:
	await w.click()
	var m: Node3D = w.m
	var many: int = await _let_run(w, m.place.sites[0])
	await w.wait(360.0)
	var there := _at_mill(w)
	check("loose timber reaches the mill (%d of %d)" % [there, many], there == many)
	check("and lodges there, and the wheel stands", m.opened and m.turning == 0.0 and not m.when.has("finished"))
	if there < many:
		_where(w)

## The same with you walking down the bank beside it, on either side in turn.
func _beside(w: Node) -> void:
	await w.click()
	var m: Node3D = w.m
	var many: int = await _let_run(w, m.place.sites[0])
	for i in 420:
		var on: Array = w.drift.loose.filter(func(b: RigidBody3D) -> bool: return b.global_position.z < m.land.layout.mill[1] - 6.0)
		if on.is_empty():
			break
		var z: float = on.map(func(b: RigidBody3D) -> float: return b.global_position.z).min()
		if i % 40 < 20:        # and now and then with whatever is ahead, not with the last
			z = on.map(func(b: RigidBody3D) -> float: return b.global_position.z).max()
		m.pos = Vector3(m.land.cx(z) + 10.0, m.land.height(m.land.cx(z) + 10.0, z) + 0.05, z)
		await w.wait(1.0)
	var there := _at_mill(w)
	check("it does when you walk beside it too (%d of %d)" % [there, many], there == many)
	if there < many:
		_where(w)

## Timber let go at the jams further up gathers by the bank below its own jam, where it can be got at, and none goes on
## to the next.
func _upper(w: Node) -> void:
	await w.click()
	var m: Node3D = w.m
	for s: Node3D in m.place.sites.slice(1):
		for b: RigidBody3D in w.drift.loose.duplicate():
			w.drift.drop(b)
		var many: int = await _let_run(w, s)
		await w.wait(120.0)
		var z: float = s.at.y + s.how.catch
		var at: Array = w.drift.loose.map(func(b: RigidBody3D) -> float: return b.global_position.z)
		var there: int = at.filter(func(q: float) -> bool: return absf(q - z) < 9.0).size()
		var still: int = at.filter(func(q: float) -> bool: return absf(q - s.at.y) < 5.0).size()      # lodged against what is left of it
		check("timber from jam %d gathers below it (%d of %d, %d still at the jam)" % [s.i + 1, there, many, still], there + still == many and there > many * 0.8)
		if there + still < many:
			_where(w)

## Put a loose log down here, lying across the way it is to go, and push it.
func _send(w: Node, b: RigidBody3D, at: Vector3, by: Vector3) -> void:
	b.remove_meta("shove")
	b.freeze = false
	var way := by.normalized().cross(Vector3.UP)
	b.global_transform = Transform3D(Basis(way.cross(Vector3.UP), way, Vector3.UP), at)
	b.angular_velocity = Vector3.ZERO
	b.linear_velocity = by
	w.drift.shove(b, by * 2.0, by.length())

## A log stops at the jam and at people, who step back. Then the jam goes, and what lodged against it is free.
func _people(w: Node) -> void:
	await w.click()
	var m: Node3D = w.m
	var b := _give(w, _jam_log(w, 200.0, 400.0))
	await w.wait(1.0)
	_send(w, b, Vector3(m.land.cx(-7.0), 0.0, -7.0), Vector3(0, 0, 1.4))
	var most := -INF
	for i in 40:
		await w.wait(0.5)
		most = maxf(most, b.global_position.z)
	check("a log coming down the pool lodges against the jam (got to %.1f)" % most, most < m.place.jam.z0 + 0.5 and most > m.place.jam.z0 - 4.0)
	for who: Node3D in [m.place.bram, m.place.lads[0]]:
		var stood := who.position
		var side := Vector3(0, 0, 1)
		var c := _give(w, _jam_log(w, 200.0, 400.0))
		await w.wait(0.2)
		var from: Vector3 = who.position + side * 2.6
		from.y = m.land.height(from.x, from.z) + 0.4
		_send(w, c, from, side * -1.5)
		var far := 0.0
		var near := INF
		var said := ""
		for i in 60:
			await w.wait(0.05)
			if not is_instance_valid(c):      # it rolled on to the pile
				break
			far = maxf(far, who.position.distance_to(stood))
			said = who.speech.text if who.speech and who.speech.text else said
			var y: Vector3 = c.global_basis.y * float(c.get_meta("half"))
			var chest: Vector3 = who.position + Vector3(0, 0.4, 0)
			near = minf(near, Geometry3D.get_closest_point_to_segment(chest, c.global_position - y, c.global_position + y).distance_to(chest) - float(c.get_meta("r")))
		check("someone steps back from a log (%.1f m, it came within %.2f) and says so: %s" % [far, near, said], far > 0.7 and near > 0.1 and said in w.drift.WARN)
		await w.wait(5.0)
		check("and goes back to where they were (%.1f m off)" % who.position.distance_to(stood), who.position.distance_to(stood) < 0.6)
		if is_instance_valid(c):
			w.drift.drop(c)
	while not m.place.jam.logs.is_empty():
		m._follow(m.place.take(m.place.jam.logs[-1].id))
		for q: RigidBody3D in w.drift.loose.duplicate():
			if q != b:
				w.drift.drop(q)
		await w.wait(0.3)
	var fast := 0.0
	for i in 600:
		await w.wait(0.1)
		for q: RigidBody3D in w.drift.loose:
			fast = maxf(fast, q.linear_velocity.length())
	check("once the jam is gone it floats on (now at %.1f), and nothing was thrown (%.1f m a second)" % [b.global_position.z, fast], b.global_position.z > most + 5.0 and fast < 7.5)
	if b.global_position.z < most + 5.0:
		_where(w)

## A jam is finished only when every last log is out. So let it all run and gather, then draw each one out by hand.
func _last(w: Node, i: int) -> void:
	await w.click()
	var m: Node3D = w.m
	var s: Node3D = m.place.sites[i]
	var many: int = await _let_run(w, s)
	var z: float = s.at.y + s.how.catch if i else m.land.layout.mill[1]
	await w.stand(m.land.cx(z) + 9.5, z + 4.0)
	await w.wait(120.0 if i else 360.0)
	var from: float = m.played
	await w.clear(s, 2400.0)
	check("all %d logs of jam %d that ran down the stream can be got out by hand (%.0f minutes)" % [many, i + 1, (m.played - from) / 60.0], s.done)
	if not s.done:
		_where(w)

func _last1(w: Node) -> void:
	await _last(w, 0)

func _last2(w: Node) -> void:
	await _last(w, 1)

func _last3(w: Node) -> void:
	await _last(w, 2)

func _last4(w: Node) -> void:
	await _last(w, 3)

func _all(w: Node, hire: bool) -> void:
	await w.whole(hire)
	var m: Node3D = w.m
	check("every log is got out %s (%d on the pile, %d floods)" % ["with the horse and the lads" if hire else "with your own two hands", m.place.pile.pile.size(), m.place.jam.floods], m.when.has("finished") and w.loose_in_stream().is_empty())
	await w.wait(4.0)
	check("and the wheel turns", m.turning > 0.5)
	var mins: float = m.when.get("finished", INF) / 60.0
	print("pace: %.1f minutes at a person's speed, %d clicks: " % [mins, w.clicks], w.note)
	if hire:
		check("which takes ten to fifteen minutes", mins > 10.0 and mins < 15.0)
	else:
		check("slower than with the horse, but inside twenty-five minutes", mins > 12.0 and mins < 25.0)

func _hand(w: Node) -> void:
	await _all(w, false)

func _horse(w: Node) -> void:
	await _all(w, true)
