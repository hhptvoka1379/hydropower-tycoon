extends SceneTree
## The crew getting about, in the real game: round things, up to the second jam once its way is cut, and home unpaid.
## Run: godot --headless --path godot --fixed-fps 60 -s res://tests/crew.gd -- --bare        (add "only <part>" for one)

const Worker := preload("res://tests/worker.gd")
const Ways := preload("res://logic/ways.gd")
const Folk := preload("res://scripts/folk.gd")
const Tale := preload("res://logic/tale.gd")
const Days := preload("res://logic/days.gd")
const FAST := 4.0            # walks are long, and nothing here is about how they look

var bad := 0
var m: Node3D
var w: Node
var crew: Node3D
var land: Node3D
var place: Node3D
var deepest := 0.0           # the deepest water she has stood in
var steepest := 0.0          # and the steepest bank she has gone up or down
var inside := {}             # who has been inside something, and where
var was: Vector2
var slowest := 0

## Stands in for scripts/thicket.gd: as much of it in the way, and the same calls.
class Overgrown extends Node3D:
	var clumps := []
	var spots := []
	var drag := {}
	var bringing := false
	var land: Node3D

	func grow() -> void:
		for t: Array in land.thickets:
			var n := Node3D.new()
			n.transform = t[1]
			add_child(n)
			_block(n, t[2] * 0.725, 1.45)             # what nobody need cut
			_block(n, -t[2] * 3.1, 1.6)
			n.set_meta("cuts", 3)
			n.set_meta("way", _block(n, -t[2] * 0.725, 1.45))
			clumps.append(n)

	func _block(n: Node3D, x: float, wide: float) -> StaticBody3D:
		var b := StaticBody3D.new()
		var c := CollisionShape3D.new()
		c.shape = BoxShape3D.new()
		c.shape.size = Vector3(wide, 1.5, 1.3)
		c.position = Vector3(x, 0.75, 0)
		b.add_child(c)
		n.add_child(b)
		return b

	func open() -> bool:
		return clumps.is_empty()

	func route() -> PackedVector2Array:
		for l: Dictionary in land.layout.lines:
			if l.kind == "overgrown":
				return land.curve(l.points)
		return PackedVector2Array()

	func next(near: Vector3) -> Node3D:
		var best: Node3D = null
		for n: Node3D in clumps:
			if n.position.distance_to(near) < (best.position.distance_to(near) if best else 10.0):
				best = n
		return best

	func hack(n: Node3D) -> void:
		n.set_meta("cuts", n.get_meta("cuts") - 1)
		if n.get_meta("cuts") == 0:
			n.get_meta("way").queue_free()
			clumps.erase(n)

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var only := a[a.find("only") + 1] if "only" in a else ""
	if only in ["", "ways"]:
		_ways()
	for part: String in ["round", "valley", "far", "home", "hay", "called"]:
		if only in ["", part]:
			print("-- ", part)
			seed(7)
			Tale.now = Tale.new()
			m = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
			root.add_child(m)
			w = Worker.new()
			w.job = Callable(self, "_" + part)
			m.add_child(w)
			await w.done
			Engine.time_scale = 1.0
			m.queue_free()
			await process_frame
			await process_frame
	if only in ["", "hill"]:
		await _hill()
	print("failures ", bad)
	quit(1 if bad else 0)

# ---- the search by itself ----

func _ways() -> void:
	print("-- ways")
	var wall := func(p: Vector2) -> float: return INF if absf(p.x - 5.0) < 0.6 and absf(p.y - 6.0) > 1.0 else 1.0
	var s := Ways.new()
	s.cost = wall
	s.rise = func(_p: Vector2) -> float: return 0.0
	var path: PackedVector2Array = s.find(Vector2.ZERO, Vector2(10, 0))
	check("a wall with one gap is gone round by the gap %s" % path, path.size() > 1 and path[-1] == Vector2(10, 0))
	check("open ground is one straight line", s.find(Vector2.ZERO, Vector2(3, 3)).size() == 1)
	s = Ways.new()
	s.cost = func(p: Vector2) -> float: return INF if absf(p.x - 5.0) < 0.6 else 1.0
	s.rise = func(_p: Vector2) -> float: return 0.0
	path = s.find(Vector2.ZERO, Vector2(10, 0))
	check("and where there is none you end up against it %s" % path, path.size() > 0 and absf(path[-1].x - 4.0) < 0.6)
	s = Ways.new()
	s.cost = func(_p: Vector2) -> float: return 1.0
	s.rise = func(p: Vector2) -> float: return lerpf(3.0, 0.0, clampf(p.y / 8.0, 0.0, 1.0)) * smoothstep(4.0, 6.0, p.x)
	s.steep = 0.5
	path = s.find(Vector2.ZERO, Vector2(10, 0))
	check("a bank is climbed only where it can be %s" % path, path.size() > 1 and path[-1] == Vector2(10, 0))

# ---- in the valley ----

func begin() -> void:
	crew = m.crew
	land = m.land
	place = m.place
	inside = {}
	await w.click()
	await w.wait(0.5)
	for b: Node in m.solid.get_children():
		for c in b.get_children():
			if c is CollisionShape3D and c.shape is BoxShape3D and is_equal_approx(c.shape.size.z, 1.3):
				c.free()                      # the stand-in has its own
	for p: Node in m.parts.duplicate():
		if p.name == "Thicket":
			m.parts.erase(p)
			p.free()
	var t := Overgrown.new()
	t.land = land
	m.add_child(t)
	t.name = "Thicket"
	t.grow()
	m.parts.append(t)
	was = flat(place.horse.position)
	await w.wait(0.2)

func flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

## Let time go by until something is so, watching everybody's feet. False if it never came.
func until(so: Callable, limit: float) -> bool:
	Engine.time_scale = FAST
	var t := 0.0
	var before := Time.get_ticks_msec()
	while t < limit and not so.call():
		await physics_frame
		m.hour = 9.0                          # it is always morning: nobody goes home in the middle of this
		t += 1.0 / Engine.physics_ticks_per_second
		slowest = maxi(slowest, Time.get_ticks_msec() - before)
		before = Time.get_ticks_msec()
		_watch()
	Engine.time_scale = 1.0
	return so.call()

func _watch() -> void:
	var h: Node3D = place.horse
	var at := flat(h.position)
	deepest = maxf(deepest, land.water_depth(at.x, at.y))
	if at.distance_to(was) > 1.0:
		if at.distance_to(was) < 1.6:         # not when she was put somewhere
			steepest = maxf(steepest, absf(land.height(at.x, at.y) - land.height(was.x, was.y)) / at.distance_to(was))
		was = at
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = SphereShape3D.new()
	q.collision_mask = 1
	for f in land.get_children():
		if f.get_script() == Folk and f.visible and f.moving():
			q.shape.radius = 0.42 if f.is_horse else 0.14      # elbows may brush the leaves
			q.transform.origin = f.position + Vector3(0, 0.9, 0)
			for hit: Dictionary in m.get_world_3d().direct_space_state.intersect_shape(q, 4):
				var b: StaticBody3D = hit.collider
				if b.shape_owner_get_owner(b.shape_find_owner(hit.shape)) != m.solid.ground:
					inside[f.name] = [f.position.snappedf(0.1), "horse" if f.is_horse else "lad" if f in place.lads else "one of the others"]

func dry_and_clear() -> void:
	check("she never crossed deep water (%.2f m)" % deepest, deepest <= crew.KNEE + 0.05)
	check("nor a bank steeper than one in two (%.2f)" % steepest, steepest <= crew.BANK + 0.05)
	check("nobody walked through anything %s" % inside, inside.is_empty())
	print("     slowest step %d ms" % slowest)

func put(f: Node3D, x: float, z: float) -> void:
	crew._put(f, Vector2(x, z))

func with_bram(x: float, z: float) -> void:
	put(place.horse, x, z)
	put(place.bram, x + 1.5, z + 1.0)

func _round(_w: Node) -> void:
	await begin()
	var lad: Node3D = place.lads[0]
	crew.lads[0].paid = true
	lad.wade = false
	var trunk: Vector3 = Vector3.INF
	for t: Array in land.trees:               # one with nothing much else by it
		var p: Vector3 = t[1]
		if land.KINDS[t[0]].girth * t[2] > 0.15 and p.x > 20.0 and p.distance_to(Vector3(30, p.y, 10)) < 60.0 and absf(land.height(p.x + 3, p.z) - land.height(p.x - 3, p.z)) < 1.5:
			trunk = p
			break
	check("there is a tree to try it on", trunk != Vector3.INF)
	put(lad, trunk.x - 3.0, trunk.z)
	lad.go(trunk.x + 3.0, trunk.z)
	await until(func() -> bool: return not lad.moving(), 20.0)
	check("a lad goes round a tree (%.1f m short)" % flat(lad.position).distance_to(Vector2(trunk.x + 3, trunk.z)), flat(lad.position).distance_to(Vector2(trunk.x + 3, trunk.z)) < 0.5)

	await w.stand(12.0, 8.0)
	put(lad, 9.0, 8.0)
	lad.go(15.0, 8.0)
	var near := [INF]
	await until(func() -> bool:
		near[0] = minf(near[0], flat(lad.position).distance_to(flat(m.pos)))
		return not lad.moving(), 20.0)
	check("round you, not through you (%.2f m)" % near[0], near[0] > 0.45 and flat(lad.position).distance_to(Vector2(15, 8)) < 0.5)

	await w.stand(9.6, 12.0)
	for from: Vector2 in [Vector2(30, 40), Vector2(16, 40), Vector2(40, -8), Vector2(20, -40), Vector2(30, -80), Vector2(26, 14)]:
		with_bram(from.x, from.y)
		await w.wait(0.1)
		crew.travel(0)
		await until(func() -> bool: return crew.bound_for < 0, 120.0)
		var left: float = flat(place.horse.position).distance_to(crew._stand_at(0))
		check("Juno gets to the first jam from %s (%.1f m off)" % [from, left], left < 1.0)
	dry_and_clear()
	for thin in [false, true]:                # the worst there is: no way there, and all the wood to look in
		for f: Node3D in [place.horse, lad]:
			var s: RefCounted = crew._ways(f, thin)
			var from := Time.get_ticks_usec()
			s.find(Vector2(12, -121), Vector2(-20, -135))
			print("     %s%s: %.0f ms, %d cells, %d spots" % ["she" if f.is_horse else "a lad", " with care" if thin else "", (Time.get_ticks_usec() - from) / 1000.0, s.known.size(), s.spots.size()])

func _valley(_w: Node) -> void:
	await begin()
	var t: Node3D = m.parts.back()
	crew.rented = true
	var up: Node3D = place.sites[1]
	up.dress()
	var brush := func() -> int: return up.brush.values().reduce(func(n: int, c: Array) -> int: return n + c.size(), 0)
	var clumps: int = brush.call()
	await w.stand(up.pile_at.x - 3.0, up.pile_at.z + 5.0)
	await until(func() -> bool: return crew.grumbled == 1, 200.0)
	check("Bram comes up to say she cannot", crew.grumbled == 1)
	check("and she has not stirred", flat(place.horse.position).distance_to(crew._stand_at(0)) < 2.0)
	for i in 2:
		crew.lads[i].paid = true
	crew.shout("Come here!")
	check("both lads come when called", await until(func() -> bool: return place.lads.all(func(l: Node3D) -> bool: return flat(l.position).distance_to(up.at) < 30.0), 200.0))
	var few: Array = t.clumps.slice(0, 3)
	for n: Node3D in t.clumps.duplicate():    # the rest is the same again
		while n not in few and n in t.clumps:
			t.hack(n)
	for n: Node3D in few:                     # you go from one thicket to the next, and they come along
		if n not in t.clumps:
			continue
		var by: Vector3 = n.to_global(Vector3(0, 0, 3.5))
		await w.stand(by.x, by.z)
		crew.shout("Come here!")
		for i in 2:
			place.lads[i].go(by.x + i - 0.5, by.z)
		await until(func() -> bool: return place.lads.all(func(l: Node3D) -> bool: return not l.moving() and flat(l.position).distance_to(flat(by)) < 4.0), 90.0)
		for i in 2:
			crew.to_work(i)
		await until(func() -> bool: return n not in t.clumps, 60.0)
		if n in t.clumps:
			print("     left %s, asked to %s, lads at %s doing %s" % [n.position.snappedf(0.1), by.snappedf(0.1), place.lads.map(func(l: Node3D) -> Vector3: return l.position.snappedf(0.1)), crew.lads.map(func(c: Dictionary) -> String: return c.job)])
	check("they cut the old way open (%d thickets left)" % t.clumps.size(), t.open())

	await w.stand(up.pile_at.x - 3.0, up.pile_at.z + 5.0)
	await until(func() -> bool: return crew.yard == 1 and crew.bound_for < 0, 300.0)
	check("now she comes by herself (%.1f m off)" % flat(place.horse.position).distance_to(crew._stand_at(1)), crew.yard == 1 and flat(place.horse.position).distance_to(crew._stand_at(1)) < 1.5)
	check("and Bram with her", await until(func() -> bool: return flat(place.bram.position).distance_to(flat(place.horse.position)) < 5.0, 40.0))

	for i in 2:
		crew.stand_clear(i)
	await until(func() -> bool: return place.lads.all(func(l: Node3D) -> bool: return not l.moving()), 60.0)
	var big: Dictionary = {}
	for p: Dictionary in up.jam.logs:
		if not p.brush and crew.Haul.fit_for_horse(crew.Haul.heft(p.long, p.r), 1) and (big.is_empty() or p.a.y > big.a.y):
			big = p
	var stacked: int = up.pile.pile.size()
	crew.tie(big.id, null)
	check("she is tied to a log in the second jam", crew.tied)
	await until(func() -> bool: return not place.horse.moving(), 60.0)
	crew.pull()
	check("and walks on, whoever is standing in some other stream", crew.pulling)
	await until(func() -> bool: return not crew.tied, 120.0)
	check("it goes on the second jam's pile (%d, then %d)" % [stacked, up.pile.pile.size()], up.pile.pile.size() > stacked and place.sites[0].pile.pile.is_empty())

	for i in 2:
		crew.to_work(i)
	await until(func() -> bool: return brush.call() < clumps, 60.0)
	check("the lads cut brush there (%d clumps, then %d)" % [clumps, brush.call()], brush.call() < clumps)
	for i in 2:
		put(place.lads[i], crew._stream_spot(1, i).x, crew._stream_spot(1, i).y)
	up.opened = true
	await until(func() -> bool: return false, 1.0)
	await until(func() -> bool: return place.lads.all(func(l: Node3D) -> bool: return not l.moving()), 30.0)
	check("and come out of the water when the stream runs %s" % [place.lads.map(func(l: Node3D) -> Vector3: return l.position.snappedf(0.1))], place.lads.all(func(l: Node3D) -> bool: return not l.wade and land.height(l.position.x, l.position.z) > up.up - 0.6))
	dry_and_clear()

## Every jam: room for all of them to stand, she gets there by herself, and what she draws goes on that jam's pile.
func _far(_w: Node) -> void:
	await begin()
	var t: Node3D = m.parts.back()
	for n: Node3D in t.clumps.duplicate():
		while n in t.clumps:
			t.hack(n)
	crew.rented = true
	for i in 2:
		crew.stand_clear(i)
	await w.wait(0.1)
	for i in place.sites.size():
		var s: Node3D = place.sites[i]
		var ok := true
		for spot: Array in [[place.horse, crew._stand_at(i)], [place.bram, crew._stand_at(i) + Vector2(crew._side(i) * 1.4, -1.3)], [place.lads[0], crew._clear(i, 0)], [place.lads[1], crew._clear(i, 1)]]:
			if crew._ways(spot[0]).at(crew._ways(spot[0])._cell(spot[1])) > 1.0:
				ok = false
				print("     jam %d: no room at %s for %s" % [i + 1, spot[1].snappedf(0.1), "her" if spot[0].is_horse else "a man"])
		check("there is dry open ground to stand on at jam %d" % (i + 1), ok)
		if i < 2:                                 # seen to already
			continue
		await w.stand(s.pile_at.x - 3.0, s.pile_at.z + 5.0)
		await until(func() -> bool: return crew.yard == i and crew.bound_for < 0, 300.0)
		check("she comes to jam %d (%.1f m off)" % [i + 1, flat(place.horse.position).distance_to(crew._stand_at(i))], crew.yard == i and flat(place.horse.position).distance_to(crew._stand_at(i)) < 1.5)
		s.dress()
		var big: Dictionary = {}
		for p: Dictionary in s.jam.logs:
			if not p.brush and crew.Haul.fit_for_horse(crew.Haul.heft(p.long, p.r), 1) and (big.is_empty() or p.a.y > big.a.y):
				big = p
		if big.is_empty():
			print("     nothing in jam %d she could draw without cutting" % (i + 1))
			continue
		crew.tie(big.id, null)
		await until(func() -> bool: return not place.horse.moving(), 60.0)
		crew.pull()
		await until(func() -> bool: return not crew.tied, 120.0)
		check("and draws %s to its pile (%d there)" % [big.id, s.pile.pile.size()], s.pile.pile.size() > 0)
	dry_and_clear()

func _home(_w: Node) -> void:
	await begin()
	for p: Node in m.parts.duplicate():       # whose talk the lads would otherwise wait for
		if p.name == "Manor":
			m.parts.erase(p)
	await w.stand(9.6, 8.5)
	crew.lads[1].paid = true
	crew.patience = 5.0
	var lad: Node3D = place.lads[0]
	await until(func() -> bool: return crew.lads[0].gone, 10.0)
	check("a lad nobody pays gives it up", crew.lads[0].gone and not lad.wade)
	check("the one you paid does not", not crew.lads[1].gone)
	await until(func() -> bool: return flat(lad.position).distance_to(flat(m.pos)) > 30.0, 60.0)
	check("he walks off towards the village", flat(lad.position).distance_to(land.spot("village")) < Vector2(9.6, 8.5).distance_to(land.spot("village")) - 10.0)
	await until(func() -> bool: return crew.lads[0].away, 200.0)
	check("and is gone", crew.lads[0].away and not lad.visible)
	crew.shout("Come here!")
	crew.to_work(0)
	check("shouting does not fetch him", not lad.moving() and not lad.visible)
	crew.day_over()
	await w.wait(0.5)
	check("next morning he is back to be asked", lad.visible and not crew.lads[0].gone and flat(lad.position).distance_to(place.sites[0].at) < 12.0)
	dry_and_clear()

func _next_morning() -> void:
	m.hour = 20.399
	while m.hour > 12.0:
		await physics_frame
	await w.wait(0.1)

## Hay time finds the lads at the second jam. cottage.gd calls them to the meadow and lets them go again.
func _hay(_w: Node) -> void:
	await begin()
	var cottage: Node = crew._part("Cottage")
	if cottage == null:
		print("     no cottage here")
		return
	var up: Node3D = place.sites[1]
	await w.stand(up.pile_at.x - 3.0, up.pile_at.z + 5.0)
	for i in 2:
		crew.lads[i].paid = true
		put(place.lads[i], crew._clear(1, i).x, crew._clear(1, i).y)
		crew.lads[i].yard = 1
	m.tale.day = Days.HAY_FIRST               # called away in the middle of a day: the longest walk there is
	var ways: Array = [crew._line("pack"), crew._line("overgrown")]
	var astray := [0.0]
	var mows := func() -> bool: return place.lads.all(func(l: Node3D) -> bool: return cottage.mowing.has(l) and flat(l.position).distance_to(cottage.mowing[l].at) < 4.5)
	await until(func() -> bool:
		for l: Node3D in place.lads:
			if l.position.z < -40.0 and flat(l.position).distance_to(up.at) > 30.0:
				astray[0] = maxf(astray[0], minf(crew._off(ways[0], flat(l.position)), crew._off(ways[1], flat(l.position))))
		return mows.call(), 300.0)
	check("called from the second jam to the hay, they get there", mows.call())
	check("by the ways, not over them (%.1f m off at most)" % astray[0], astray[0] < 6.0)
	crew.patience = 5.0
	await until(func() -> bool: return false, 20.0)
	check("nobody goes home from the mowing", not crew.lads.any(func(c: Dictionary) -> bool: return c.gone or c.work) and mows.call())
	await w.stand(place.sites[2].pile_at.x - 3.0, place.sites[2].pile_at.z + 5.0)
	for day in range(Days.HAY_FIRST + 1, Days.HAY_LAST + 1):
		await _next_morning()
	check("in the morning they are still at it", mows.call())
	crew.patience = crew.PATIENCE
	await _next_morning()
	await until(func() -> bool: return false, 3.0)
	check("when the hay is in they are at the jam you are at, to be asked %s" % [place.lads.map(func(l: Node3D) -> Vector3: return l.position.snappedf(0.1))],
		m.tale.day == Days.HAY_LAST + 1 and crew.lads.all(func(c: Dictionary) -> bool: return c.yard == 2 and not c.paid and c.who.visible and c.who.wade and flat(c.who.position).distance_to(place.sites[2].at) < 12.0))
	m.tale.day = Days.HAY_FIRST
	await w.wait(0.2)
	m.tale.day = Days.HAY_LAST + 1            # and if it ends in the middle of a day, on foot
	await until(func() -> bool: return place.lads.all(func(l: Node3D) -> bool: return not l.moving()), 200.0)
	check("nor do they go and live anywhere else", place.lads.all(func(l: Node3D) -> bool: return flat(l.position).distance_to(place.sites[2].at) < 12.0))
	dry_and_clear()

## Others have Bram, or him and Juno, for a while: nobody here gives them orders.
func _called(_w: Node) -> void:
	await begin()
	crew.rented = true
	var t: Node3D = m.parts.back()
	var still := func(f: Node3D, at: Vector3) -> bool: return flat(f.position).distance_to(flat(at)) < 0.2 and not f.moving()
	with_bram(20.0, -60.0)
	crew.settle = 100.0
	crew.yard = 2
	t.bringing = true
	var her: Vector3 = place.horse.position
	var him: Vector3 = place.bram.position
	await until(func() -> bool: return false, 15.0)
	check("while Bram brings Juno up his way they are let be", still.call(place.horse, her) and still.call(place.bram, him))
	t.bringing = false
	await until(func() -> bool: return crew.yard == 0 and crew.bound_for < 0, 120.0)
	check("and afterwards she comes to you (%.1f m off)" % flat(place.horse.position).distance_to(crew._stand_at(0)), flat(place.horse.position).distance_to(crew._stand_at(0)) < 1.5)
	var manor: Node = crew._part("Manor")
	if manor == null:
		return
	manor._meet()
	him = place.bram.position
	check("he is called to the crossing", flat(him).distance_to(land.spot("crossing")) < 5.0 and flat(him).distance_to(flat(place.horse.position)) > 12.0)
	await until(func() -> bool: return false, 20.0)
	check("and stays there though Juno is elsewhere", still.call(place.bram, him))

func _frames(n: int) -> void:
	for i in n:
		await process_frame

## Over the hill and back, by far.gd's own means but without the walk.
func _hill() -> void:
	print("-- hill")
	Tale.now = Tale.new()
	Tale.now.tell("work")
	m = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(m)
	await _frames(30)
	if m.crew._part("Far") == null:
		print("     no far valley here")
		m.queue_free()
		await _frames(2)
		return
	var up: Vector2 = m.place.sites[2].at
	m.pos = Vector3(up.x + 14.0, 3.0, up.y + 6.0)
	await _frames(10)
	m.crew.rented = true
	m.crew.yard = 2
	m.crew._put(m.place.horse, m.crew._stand_at(2))
	m.crew._put(m.place.bram, m.crew._stand_at(2) + Vector2(1.4, -1.3))
	m.crew.leave(0)
	m.crew.lads[0].away = true
	m.place.lads[0].visible = false
	m.crew.lads[1].paid = true
	m.crew.lads[1].yard = 2
	await _cross()
	check("she comes over the hill with you", m.land.beyond and m.crew.rented and m.place.horse.visible)
	m.crew.patience = 1.0
	m.shout("Come here!")
	await _frames(300)
	var here := func() -> bool: return m.place.lads.all(func(l: Node3D) -> bool: return l.visible and l.position.length() < 60.0)
	check("the lads have come over to help, for nothing", here.call() and m.crew.lads.all(func(c: Dictionary) -> bool: return c.paid and not c.gone))
	m.crew.day_over()
	await _frames(60)
	check("after a night there they still help, and she is still by you", m.crew.rented and here.call() and m.crew.lads.all(func(c: Dictionary) -> bool: return c.paid) and m.place.horse.position.length() < 100.0)
	await _cross()
	check("home the same day, the one who left is not back and the other still works where he did", not m.land.beyond and m.crew.lads[0].gone and not m.place.lads[0].visible and m.crew.lads[1].paid and m.crew.lads[1].yard == 2 and m.crew.yard == 2)
	await _cross()
	m.tale.day += 1
	await _cross()
	check("home a day later, both are back to be asked, and so is she", not m.crew.rented and m.crew.lads.all(func(c: Dictionary) -> bool: return not c.gone and not c.paid and c.who.visible and flat(c.who.position).distance_to(m.place.sites[c.yard].at) < 25.0))
	Tale.now = Tale.new()
	m.queue_free()
	await _frames(2)

func _cross() -> void:
	var from := m
	m.get_node("Far")._cross()
	for i in 600:
		await process_frame
		var all: Array = root.get_children().filter(func(n: Node) -> bool: return "place" in n and "tale" in n and not n.is_queued_for_deletion())
		if not all.is_empty() and all[-1] != from:
			m = all[-1]
			break
	await _frames(5)
