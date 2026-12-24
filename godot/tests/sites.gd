extends SceneTree
## Every jam at once, in the real game: each holds its pool, opens by itself and leaves the others alone.
## Run: godot --headless --path godot --fixed-fps 60 -s res://tests/sites.gd -- --bare

const Worker := preload("res://tests/worker.gd")
var bad := 0
var m: Node3D
var w: Node

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	seed(7)
	m = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(m)
	w = Worker.new()
	w.job = _play
	m.add_child(w)
	await w.done
	print("failures ", bad)
	quit(1 if bad else 0)

func levels() -> Array:
	return m.place.sites.map(func(s: Node3D) -> float: return snappedf(m.land.water_level(s.at.x, s.at.y - 10.0) - s.up, 0.01))

func _play(_w: Node) -> void:
	await w.click()
	for i in 2:                 # the lads would bleed the first jam meanwhile
		m.crew.stand_clear(i)
	var sites: Array = m.place.sites
	check("there is a site for each jam", sites.size() == m.land.layout.jams.size())
	await w.wait(1.0)
	check("you start at the first", m.tale.jam == 0 and m.place.jam == sites[0].jam)
	for s: Node3D in sites:
		check("jam %d holds its pool: lowest crest %.2f, water %.2f" % [s.i + 1, s.jam.brim() - s.up, levels()[s.i]], absf(levels()[s.i] - s.jam.FULL) < 0.02)
	var ids := {}
	for s: Node3D in sites:
		for p: Dictionary in s.jam.logs:
			ids[p.id] = true
	check("no two logs share a name", ids.size() == sites.reduce(func(n: int, s: Node3D) -> int: return n + s.jam.logs.size(), 0))
	for i in [1, 2, 3]:
		var s: Node3D = sites[i]
		var at := Vector2(s.pile_at.x - 5.0, s.at.y + 6.0)
		await w.stand(at.x, at.y)
		await w.wait(1.5)
		check("jam %d is the one you are at" % (i + 1), m.tale.jam == i and m.place.jam == s.jam and m.place.pile_at == s.pile_at)
		check("and is all there to touch (%d)" % s.timber.size(), s.timber.size() == s.jam.logs.size() and s.packing != null)
		var others := levels()
		var floods: Array = sites.map(func(o: Node3D) -> int: return o.jam.floods)
		for k in 40:
			if s.opened:
				break
			var can: Array = s.jam.logs.duplicate()
			can.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.a.y + p.b.y > q.a.y + q.b.y)
			m._follow(m.place.take(can[0].id))
			await w.wait(1.0)
		check("jam %d opens" % (i + 1), s.opened and m.tale.has("running", {jam = i}))
		await w.wait(12.0)
		var now := levels()
		check("its pool runs out and the stream below it rises (%.2f, %.2f)" % [now[i], s.below - s.up], now[i] < -0.75 and s.below - s.up > -0.85)
		others.remove_at(i)
		now.remove_at(i)
		check("the other jams keep their water %s %s" % [others, now], range(now.size()).all(func(k: int) -> bool: return absf(now[k] - others[k]) < 0.03))
		check("and nobody else's meadow floods", sites.all(func(o: Node3D) -> bool: return o == s or o.jam.floods == floods[o.i]))
		await w.wait(90.0)
		var mine: Array = m.drift.loose.filter(func(b: RigidBody3D) -> bool: return m.place.site_of(b.get_meta("parts")[0].id) == s)
		var far := mine.filter(func(b: RigidBody3D) -> bool: return b.global_position.z > s.at.y + s.how.catch + 8.0)
		check("its timber stays within reach (%d loose, %d gone further)" % [mine.size(), far.size()], not mine.is_empty() and far.is_empty())
		if far:
			print(far.map(func(b: RigidBody3D) -> Vector3: return b.global_position.snappedf(0.1)))
	await _hemmed_in()
	check("the first jam never noticed", not sites[0].opened and sites[0].jam.logs.size() == 25 and not m.tale.has("log_out", {jam = 0}))
	var last: Node3D = sites[3]
	last.draw_lump()
	var drawn: bool = last._lump.mesh != null
	while not last.jam.logs.is_empty():
		last.jam.take(last.jam.logs[-1].id)
	last.draw_lump()
	check("a jam with no logs left is drawn from far off as nothing", drawn and last._lump.mesh == null)

## Loose logs two high on all four sides, too high to climb: you must still get out, and logs must be solid again after.
func _hemmed_in() -> void:
	var at := Vector2(m.place.sites[3].pile_at.x - 5.0, m.place.sites[3].at.y + 14.0)
	await w.stand(at.x, at.y)
	var home: Vector3 = m.pos
	var logs: Array = m.drift.loose.slice(0, 8)
	for i in logs.size():
		var way := Vector3.RIGHT.rotated(Vector3.UP, PI * 0.5 * (i % 4))
		logs[i].freeze = true
		logs[i].global_transform = Transform3D(Basis(Quaternion(Vector3.UP, way.cross(Vector3.UP))), home + way * (0.35 + logs[i].get_meta("r")) + Vector3(0, 0.5 if i < 4 else 1.2, 0))
	w.press(KEY_W, true)
	await w.wait(2.0)
	var held: float = m.pos.distance_to(home)
	await w.wait(5.0)
	w.press(KEY_W, false)
	check("hemmed in by %d loose logs you are held (%.1f m), then worm out (%.1f m)" % [logs.size(), held, m.pos.distance_to(home)], logs.size() == 8 and held < 1.0 and m.pos.distance_to(home) > 1.5)
	check("and loose logs are solid to you again", m.player.collision_mask & 4 != 0)
