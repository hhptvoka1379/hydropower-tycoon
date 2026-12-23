extends SceneTree
## Checks Bram's overgrown way: shut to a horse at first, open once every clump in the line is cut and the fallen
## wood is out of it, in any order, and told once. One thicket is done by hand with real clicks, at a person's pace.
## Run: bash godot/tests/run.sh thicket

const Worker := preload("res://tests/worker.gd")
var bad := 0
var g: Node3D
var th: Node3D
var horse := CapsuleShape3D.new()

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1

func _init() -> void:
	_run.call_deferred()

## What stands in a horse's way along the route, from sample `from` to `to`.
func _stopped(from: int, to: int) -> Array:
	var way: PackedVector2Array = th.route()
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = horse
	q.collision_mask = 1
	var out := []
	for k in range(maxi(from, 0), mini(to, way.size() - 1)):
		for u: float in [0.0, 0.5]:
			var p := way[k].lerp(way[k + 1], u)
			# Held above the ground, which is solid too and can be steep under her feet.
			q.transform = Transform3D(Basis(), Vector3(p.x, g.land.height(p.x, p.y) + 1.1, p.y))
			if not g.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				out.append(p.round())
	return out

func _by(i: int) -> Array:
	var way: PackedVector2Array = th.route()
	var at: Vector3 = th.spots[i].at.origin
	var best := 0
	for k in way.size():
		if way[k].distance_to(Vector2(at.x, at.z)) < way[best].distance_to(Vector2(at.x, at.z)):
			best = k
	return _stopped(best - 4, best + 4)

func _run() -> void:
	horse.radius = 0.6
	horse.height = 1.7
	seed(3)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	var w := Worker.new()
	w.job = Callable(self, "_play")
	g.add_child(w)
	await w.done
	print("failures ", bad)
	quit(1 if bad else 0)

func _aim(w: Node, p: Vector3) -> void:
	await w.face(p)

## Where to stand, `u` towards the gap and `z` along the way from the middle of a thicket.
func _stand(w: Node, i: int, u: float, z: float) -> void:
	var s: Dictionary = th.spots[i]
	var p: Vector3 = s.at * Vector3(-s.side * u, 0, z)
	await w.stand(p.x, p.z)

## Cut what is in the way at one thicket with real clicks, then lever the wood off. Seconds it took.
func _by_hand(w: Node, i: int) -> float:
	var s: Dictionary = th.spots[i]
	var from: float = g.played
	await w.have("billhook")
	for side: float in [-1.0, 1.0]:
		await _stand(w, i, 0.75, side * 2.3)
		for k in 40:
			var may: Array = s.clumps.filter(func(n: Variant) -> bool: return is_instance_valid(n) and th.clumps.has(n) and (th.clumps[n].lane or th.clumps[n].tie) and th.s_side(n) == side)
			if may.is_empty():
				break
			await _aim(w, may[0].global_position + Vector3(0, 0.1, 0))
			await w.wait(0.45)
			await w.click()
			await w.wait(0.45)
	if not s.bough.is_empty():
		await w.have("lever")
		await _stand(w, i, 1.9, -1.8)
		for k in 14:
			if th._aside(i):
				break
			await _aim(w, s.bough.node.global_position.lerp(s.bough.b if s.side < 0 else s.bough.a, 0.1))
			await w.wait(0.5)
			await w.click()
			await w.wait(0.8)
	return g.played - from

func _play(w: Node) -> void:
	await w.click()
	await w.wait(0.8)
	th = g.parts.filter(func(p: Node) -> bool: return p.name == "Thicket")[0]
	var n: int = th.spots.size()
	check("eight thickets, one for each place on the map", n == 8 and g.land.thickets.size() == 8)
	await w.stand(200.0, 0.0)          # out of everything's way
	await physics_frame
	var shut := range(n).filter(func(i: int) -> bool: return not _by(i).is_empty())
	check("no horse can get by any of them at first (%d of %d shut)" % [shut.size(), n], shut.size() == n and not th.open())
	var rest := _stopped(0, th.route().size())
	check("route() runs from the pack path in (%s to %s)" % [th.route()[0], th.route()[-1]], th.route().size() > 100)

	for i: int in [3, 0]:          # the trunk, which is the longest, and a plain one
		await _stand(w, i, 0.75, -2.3)
		if i == 3:
			await w.have("lever")
			await _stand(w, i, 1.9, -1.8)
			await _aim(w, th.spots[i].bough.node.global_position.lerp(th.spots[i].bough.b if th.spots[i].side < 0 else th.spots[i].bough.a, 0.1))
			await w.click()
			await w.wait(1.0)
			check("the fallen trunk will not be levered while it is bound", not th.spots[i].bough.moved)
		var took: float = await _by_hand(w, i)
		check("thicket %d cut by hand in %.0f s of a person's clicks" % [i + 1, took], th.passable(i) and took > 20.0 and took < 60.0)
		await physics_frame
		check("and a horse gets past it %s" % [_by(i).slice(0, 3)], _by(i).is_empty())

	# Drag, not lever: take an end with the rod and walk off with it.
	await w.have("rod")
	await _stand(w, 4, 1.9, -1.9)
	var b: Dictionary = th.spots[4].bough
	# (where it shows in the gap, between the two masses of bramble)
	var s4: Dictionary = th.spots[4]
	var gap: Vector3 = b.a.lerp(b.b, (-s4.side * 1.9 - (-s4.side * 1.6 - 2.2)) / 4.4)
	await _aim(w, gap)
	await w.click()
	var held: bool = not th.drag.is_empty()
	var home: Vector3 = b.node.global_position
	g.yaw += PI
	w.press(KEY_W, true)
	await w.wait(1.6)
	w.press(KEY_W, false)
	await w.wait(0.3)
	if th.drag:
		await w.click()
	await w.wait(1.0)
	check("a bough can be taken hold of and dragged (%.1f m), then let go" % b.node.global_position.distance_to(home), held and th.drag.is_empty() and b.node.global_position.distance_to(home) > 1.0)

	# The rest in any order, by the lads' own door.
	var order := range(n)
	order.shuffle()
	for i: int in order:
		if th.passable(i):
			continue
		check("not open while thicket %d stands" % (i + 1), not th.open() and not g.tale.has("helped", {who = "bram"}))
		var at: Vector3 = th.spots[i].at.origin
		for k in 80:
			var c: Node3D = th.next(at)
			if c == null or th.clumps[c].i != i:
				break
			th.hack(c)
		var tries := 0
		while not th.passable(i) and tries < 8 and th.spots[i].bough:
			th._heave(i)
			tries += 1
		await w.wait(0.7)
		check("thicket %d (%s) done, a horse gets by %s" % [i + 1, th.spots[i].kind, _by(i).slice(0, 3)], th.passable(i) and _by(i).is_empty())
	await physics_frame
	var left := _stopped(0, th.route().size())
	check("a horse can walk the whole way %s (before: %d stops)" % [left.slice(0, 6), rest.size()], th.open() and left.is_empty())
	check("Bram is told of once", g.tale.times("helped", {who = "bram"}) == 1)
	th._check()
	check("and only once", g.tale.times("helped", {who = "bram"}) == 1)

	await w.stand(th.route()[60].x, th.route()[60].y)
	await w.wait(3.0)
	var coming: bool = th.bringing
	var from: Vector3 = g.place.horse.position
	var said := false
	for k in 120:
		said = said or (g.place.bram.speech != null and g.place.bram.speech.text == th.LINE)
		if not th.bringing:
			break
		await w.wait(0.5)
	var near: float = g.place.bram.position.distance_to(g.pos)
	check("Bram brings Juno up the way and says his piece (%.0f m walked, %.1f m off)" % [g.place.horse.position.distance_to(from), near], coming and not th.bringing and near < 8.0 and said)

	# Go off while they are on their way, and he keeps his words until you come up to him.
	g.place.bram.say("")
	await w.wait(1.0)
	await w.stand(th.route()[60].x, th.route()[60].y)
	g.place.bram.position = Vector3(20, 0, 0)
	g.place.horse.position = Vector3(20, 0, 0)
	th.told_at = 0.0
	await w.wait(1.0)
	coming = th.bringing
	await w.stand(200.0, 0.0)
	said = false
	for k in 120:
		said = said or g.place.bram.speech.text == th.LINE
		if not th.bringing:
			break
		await w.wait(0.5)
	var kept: bool = coming and not th.bringing and not said
	var there: Vector3 = g.place.bram.position
	await w.stand(there.x + 2.0, there.z)
	await w.wait(0.5)
	check("if you go off he says nothing to the empty wood, and tells you when you come back", kept and g.place.bram.speech.text == th.LINE)

	# Not a check, for the pile is another's: site.gd says where it lies.
	var pile: Vector3 = g.place.sites[1].pile_at
	var least := INF
	for p: Vector2 in th.route():
		least = minf(least, p.distance_to(p.clamp(Vector2(pile.x - 3.5, pile.z - 1.7), Vector2(pile.x + 3.5, pile.z + 1.7))))
	print("note  the second jam's pile lies %.1f m from the horse's way" % least)

	# The world built again, as after the hill: what was cut stays cut.
	var again: Node3D = load("res://scripts/thicket.gd").new()
	again.m = g
	g.add_child(again)
	check("a world built again finds the way still open", again.open() and again.clumps.size() == th.clumps.size())
