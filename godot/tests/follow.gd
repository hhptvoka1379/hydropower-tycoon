extends SceneTree
## Somebody who knows nothing, does what Hob says and nothing else, and presses the numbers on the map.
## She must get the first jam done, with a bunch bound and drawn out by Juno.
## Run: bash godot/tests/run.sh follow          (add "--talk" to hear it all)

const Worker := preload("res://tests/worker.gd")
var bad := 0
var m: Node3D
var hob: Node3D
var w: Node
var heard := {}              # what he said -> how often she acted on it
var row := 0                 # where the next log is laid on the bank

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	seed(11)
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	w = Worker.new()
	w.job = _play
	m.add_child(w)
	await w.done
	check("she got the work by following him", m.tale.has("work"))
	check("a bunch was bound (%d) and Juno drew it out (%d logs)" % [m.tale.kept.get("bunches", 0), m.how.values().count("bunch")], m.tale.kept.get("bunches", 0) >= 1 and m.how.values().count("bunch") >= 3)
	check("the first jam is done, every last log, in %.0f minutes" % (m.played / 60.0), m.tale.has("finished", {jam = 0}))
	check("he came %d times, %.1f a minute" % [hob.visits, hob.visits / (m.played / 60.0)], true)
	print("heard ", heard)
	print("failures ", bad)
	quit(bad)

func _tell(what: String) -> void:
	w.tell(what)

func _play(_w: Node) -> void:
	hob = m.get_node("Hob")
	await w.wait(3.0)
	await w.click()                         # the sheet, unread
	while m.played < 5400.0 and not m.tale.has("finished", {jam = 0}):
		var said := await _listen()
		if said == "":
			continue
		heard[said] = heard.get(said, 0) + 1
		_tell("he said %s: %s" % [said, hob.words])
		var on: RigidBody3D = hob.log_ if is_instance_valid(hob.log_) else null
		if on == null and said in ["loose", "three", "tie", "heavy", "hands", "pry", "tow", "great", "far", "few", "swims", "wet"]:      # he only points at it
			for b: RigidBody3D in m.drift.loose:
				if on == null or b.global_position.distance_to(hob.see) < on.global_position.distance_to(hob.see):
					on = b
		await _do(said, on, hob.see)
		if hob.state != "":
			await w.wait(3.0)

## Waits for him; calls him after a while. Gives what he said.
func _listen() -> String:
	var from: float = m.played
	while hob.state == "":
		await w.wait(0.25)
		if m.played - from > 12.0 and not hob.asked:
			hob.call_him()
		if m.played - from > 60.0:
			return ""
	await w.wait(1.2)
	for k: String in hob.Hints.SAY:
		var t: Array = hob.hints.kept.told.get(k, [0, -1.0])
		if t[1] == hob.hints.kept.spoke:
			return k
	return ""

func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

func _do(said: String, on: RigidBody3D, see: Vector3) -> void:
	match said:
		"walk": await w.go(m.pos.x - 2.0, m.pos.z)
		"listen", "edgar":
			var e: Vector3 = m.get_node("Manor").folk.edgar.position
			await w.go(e.x + 0.4, e.z + 1.6, 0.7)
			await w.look(m.get_node("Manor").folk.edgar.position + Vector3(0, 1.3, 0))
			if said == "edgar":
				await w.click()
				await w.wait(6.0)
			else:
				await w.wait(8.0)
		"map", "next", "wage", "bed", "go", "thatch":
			await w.key(KEY_P)
			await w.wait(2.0)
			var j: Array = m.get_node("Guide").jobs().filter(func(q: Dictionary) -> bool: return q.mine)
			if said == "wage":
				j = m.get_node("Guide").jobs().filter(func(q: Dictionary) -> bool: return q.id == "wage")
			if j:
				await w.key(KEY_0 + j[0].n as Key)
			await w.wait(1.0)
			if m.mode == "map":
				await w.key(KEY_P)
			if said == "wage":
				await w.look(m.get_node("Cottage").sill.global_position + Vector3(0, 0.05, 0))
				await w.click()
				await w.wait(2.0)
			if said == "bed":
				await w.look(m.get_node("Cottage").house.to_global(Vector3(1.85, 0.4, 2.1)))
				await w.click()
				await w.wait(3.0)
		"bleed":
			await w.go(see.x, see.z + 1.8, 0.6)
			await w.have("rod")
			await w.look(see)
			for i in 8:
				await w.click()
				await w.wait(0.7)
			await w.go(m.pos.x + 9.0, 7.0, 1.0)       # and out of the way
			await w.wait(25.0)
		"lever", "brush":
			await _heave_at(see, said)
		"loose", "tow", "far", "few", "swims", "wet":
			if on and is_instance_valid(on):
				await _bring(on)
		"three", "tie", "heavy", "great":
			if on and is_instance_valid(on):
				await w.have("rope")
				var p := on.global_position
				var side := 1.0 if m.pos.x > p.x else -1.0
				await w.go(p.x + side * 1.6, p.z + 1.4, 0.8)
				if await w.sight(on, on.get_meta("half")):
					await w.click()
					await w.wait(1.5)
				elif said == "heavy":
					await w.pry(on)
		"hands":                      # with the lads' help it comes to the bank as any other does
			if on and is_instance_valid(on):
				await w.have("rod")
				await w.drag(on, Vector2(m.land.cx(on.global_position.z) + 9.8, on.global_position.z), [Vector2(m.land.cx(on.global_position.z) + 7.4, on.global_position.z)] as Array[Vector2])
		"pry":
			if on and is_instance_valid(on):
				await w.pry(on)
		"horse":
			var b: Vector3 = m.place.bram.position
			await w.go(b.x - 1.2, b.z + 1.2, 0.7)
			await w.look(m.place.bram.position + Vector3(0, 1.3, 0))
			await w.click()
			await w.wait(2.0)
		"clear":
			await w.go(8.5, 9.0, 1.0)
			await w.shout_out("Stand clear!")
			await w.wait(5.0)
		"pull":
			await w.go(8.0, 10.0, 1.0)
			await w.shout_out("Pull!")
			var t := 0.0
			while m.crew.pulling and t < 90.0:
				await w.wait(0.5)
				t += 0.5
		"last": await w.go(see.x + 3.0, see.z, 1.5)
		"held": await w.click()
		"talk":
			await w.key(KEY_1)
			await w.wait(4.0)
		"poor":
			await w.wait(1.0)
		_: await w.wait(3.0)

## Up beside the others on the bank, a little further along each time there are three.
func _bring(b: RigidBody3D) -> void:
	if m.drift.kg(b) > 330.0 and m.drift.afloat(b) < 0.12:
		await w.pry(b)
		return
	if b.global_position.z > 30.0:              # it has gone down the stream: the bank there will do, clear of the mill
		var z0: float = b.global_position.z - (14.0 if absf(b.global_position.z - m.land.layout.mill[1]) < 14.0 else 0.0)
		var c: float = m.land.cx(z0)
		await w.drag(b, Vector2(c + 9.8, z0), [Vector2(c + 7.6, z0)] as Array[Vector2])
		await w.wait(2.0)
		if is_instance_valid(b) and m.drift.in_stream(b, m.RUNNING):
			await w.pry(b)
		return
	var lying: Array = m.drift.loose.filter(func(o: RigidBody3D) -> bool: return o != b and not o.get_meta("bound") and not m.drift.in_stream(o, m.RUNNING) and o.global_position.x > m.land.cx(o.global_position.z) + 6.0)
	var z := 6.4
	if lying:
		z = lying[-1].global_position.z + 0.6
	z = clampf(z, 4.0, 16.0)
	if await w.drag(b, Vector2(m.land.cx(z) + 9.8 + float(b.get_meta("half")), z), [Vector2(m.land.cx(z) + 7.4, z)] as Array[Vector2]):
		await w.wait(1.5)

func _heave_at(see: Vector3, said: String) -> void:
	await w.go(clampf(see.x, m.place.jam.x0 - 6.0, m.place.jam.x0 + 6.0), 1.2)
	await w.have("lever" if said == "lever" else "billhook")
	await w.look(see)
	for i in 10:
		if said == "brush" and m.target_kind != "brush":
			var id: Array = m.place.brush.keys().filter(func(k: String) -> bool: return m.place.timber.has(k) and not m.place.brush[k].is_empty())
			id.sort_custom(func(a: String, b: String) -> bool: return m.place.brush[a][0].global_position.distance_to(see) < m.place.brush[b][0].global_position.distance_to(see))
			if id.is_empty():
				return
			await w.face(m.place.brush[id[0]][-1].global_position)
		if m.target_kind not in ["log", "brush"]:
			return
		var had: int = m.drift.loose.size()
		await w.click()
		await w.wait(0.9)
		if m.drift.loose.size() > had:
			await w.wait(1.5)
			return
