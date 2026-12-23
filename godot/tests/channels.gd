extends SceneTree
## Checks the old grips: the rules by themselves, the third jam with and without them, then your own hands in the
## real scene. Run: godot --headless --path godot --fixed-fps 60 -s res://tests/channels.gd -- --bare

const Rules := preload("res://logic/channels.gd")
const Jam := preload("res://logic/jam.gd")
const Part := preload("res://scripts/channels.gd")

var bad := 0
var m: Node3D

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1

func _run_water(r: RefCounted, secs: float, level := -0.2) -> Array:
	var out := []
	for i in int(secs * 10):
		out.append_array(r.step(0.1, level))
	return out

func _dig(r: RefCounted, i: int) -> int:
	var n := 0
	while not r.open(i):
		r.spit(i)
		n += 1
	return n

## Always the foot of what is left, as it should be. Returns spadefuls.
func _rightly(r: RefCounted) -> int:
	var n := 0
	while not r.safe():
		n += _dig(r, r.frontier()[0])
		_run_water(r, 4.0, r.stand())
	return n

func _rules() -> void:
	var r: RefCounted = Rules.new()
	var downhill := true
	for i in r.lengths.size():
		var p: Dictionary = r.lengths[i]
		downhill = downhill and p.bed_b < p.bed_a and (p.down < 0 or r.lengths[p.down].bed_a <= p.bed_b + 0.001)
	check("every length runs downhill into the next, %d of them" % r.lengths.size(), downhill)
	check("nothing runs, and the pool stands full", r.stand() == Rules.FULL and r.carry() == 0.0 and not r.safe())

	var spits := _rightly(r)
	check("from the foot up it comes clear with no washing back", r.safe() and r.washes == 0)
	_run_water(r, 60.0, r.stand())
	check("and then runs all the way from the pool to the stream", r.lengths.all(func(p: Dictionary) -> bool: return p.fill >= 1.0))
	check("open, the pool stands lower and the ditches carry more", r.stand() < -0.5 and r.carry() > 0.25)
	check("the pool never stands below the mouth of a grip that drains it", r.stand() > r.lengths[r.first.near].bed_a and r.stand() > r.lengths[r.first.bog].bed_a)

	r = Rules.new()
	var mouth: int = r.first.near
	_dig(r, mouth)
	check("the sod by the pool alone lets water on to you", r.step(1.2, -0.2).is_empty() and r.lengths[mouth].fill >= 1.0)
	var got := _run_water(r, 5.0)
	var next: int = r.lengths[mouth].down
	check("and it washes silt back: the mouth fills in and the next is deeper", got.size() == 1 and not r.open(mouth) and r.lengths[next].need > Rules.SPITS)
	check("then it stops coming", _run_water(r, 8.0).is_empty() and r.lengths[mouth].fill == 0.0)
	var wrong := int(r.lengths[mouth].need - r.lengths[mouth].done)
	var again := int(Rules.SPITS) + _rightly(r)
	check("the wrong end first costs more spadefuls: %d against %d" % [again, spits], again > spits and wrong > 0)

	r = Rules.new()
	for i in r.lengths.size():
		if r.lengths[i].grip == "near":
			_dig(r, i)
	_run_water(r, 30.0)
	check("a whole grip with its foot shut runs nowhere and silts up", r.washes >= 1 and not r.through("near"))

	r = Rules.new()
	for i in r.lengths.size():
		if r.lengths[i].grip != "bog":
			_dig(r, i)
	_run_water(r, 30.0)
	check("one grip through helps, but is not enough", r.through("near") and r.stand() < Rules.FULL and r.carry() > 0.0 and not r.safe())
	_run_water(r, 2.0, -0.95)
	check("with the stream running free the grips go dry", r.lengths[r.first.near].fill < 1.0)

	r = Rules.new()
	_rightly(r)
	var s: RefCounted = Rules.new()
	s.unpack(r.pack())
	check("what is dug is remembered", s.safe() and s.stand() == r.stand())
	r = Rules.new()
	var thomas_ok := true
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	var n := 0
	while not r.safe() and n < 3000:
		var may: Array = range(r.lengths.size()).filter(r.sensible)
		var i: int = may[rng.randi() % may.size()]
		r.spit(i)
		thomas_ok = thomas_ok and _run_water(r, 0.5, r.stand()).is_empty()
		n += 1
	check("whatever Thomas picks, he never washes it back", thomas_ok and r.safe())

## A steady digger beside Thomas, in seconds: one spadeful a swing and a few steps between lengths.
func _together(swing: float, walk: float) -> float:
	var r: RefCounted = Rules.new()
	var t := 0.0
	var you := {at = -1, wait = walk}
	var him := {at = -1, wait = walk}
	while not r.safe() and t < 2000.0:
		for who: Array in [[you, swing, him], [him, Part.HIS_PACE, you]]:
			var w: Dictionary = who[0]
			w.wait -= 0.1
			if w.at < 0 or r.open(w.at):
				var may: Array = r.lengths[who[2].at].ups.filter(r.sensible) if w == him and you.at >= 0 else []
				may += r.frontier().filter(func(i: int) -> bool: return i != who[2].at)
				w.at = may[0] if not may.is_empty() else -1
				w.wait = maxf(w.wait, walk)
			if w.at >= 0 and w.wait <= 0.0:
				r.spit(w.at)
				w.wait = who[1]
		r.step(0.1, r.stand())
		t += 0.1
	return t

# ---- the third jam, with them and without ----

## A copy of the real third jam, as the part leaves it with nothing dug or everything.
func _jam(with: bool) -> RefCounted:
	var site: Node3D = m.place.sites[2]
	var r: RefCounted = Rules.new()
	if with:
		_rightly(r)
	var j: RefCounted = site.jam.copy()
	j.ditches += r.carry()
	j.full = r.stand()
	return j

## Take the jam down: the highest log each time, or with `slowly` the gentlest, waiting on the ditches after each.
func _work(with: bool, slowly: bool) -> Dictionary:
	var j := _jam(with)
	var t := 0.0
	while j.level > j.up + j.full + 0.001:      # the grips are given time to draw it down
		j.pass_time(1.0)
	while not j.open() and t < 3000.0 and not j.logs.is_empty():
		var can: Array = j.logs.filter(func(p: Dictionary) -> bool: return j.heaves(p, 2.0) < 99)
		if can.is_empty():
			break
		var pick: Dictionary = can.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return b if b.a.y + b.b.y > a.a.y + a.b.y else a)
		if slowly:
			var best := INF
			for p: Dictionary in can:
				var out: Dictionary = j.copy().take(p.id)
				var score: float = out.drop + out.swept.size() * 0.035 - 0.0001 * j.heaves(p, 2.0)
				if score < best:
					best = score
					pick = p
		j.cut(pick.id)
		var wait := 10.0
		while wait > 0.0 or (slowly and j.load > 0.001):
			j.pass_time(1.0)
			wait -= 1.0
			t += 1.0
		j.take(pick.id)
	return {t = t, floods = j.floods, open = j.open()}

# ---- in the real scene ----

func _frames(n: int) -> void:
	for i in n:
		await process_frame

## Stand by a length and click it, as main.gd would.
func _click(part: Node3D, i: int, tool_name: String) -> bool:
	return part.tool("grip", part.nodes[i], tool_name, Vector3.ZERO)

func _scene() -> void:
	var part: Node3D = m.get_node_or_null("Channels")
	check("main has the part", part != null and part.here)
	if part == null:
		return
	var land: Node3D = m.land
	var r: RefCounted = part.rules
	var mid: Vector2 = part._line(3, 0.5)
	var before: float = land.height(mid.x, mid.y)
	m.mode = ""
	m.pos = Vector3(part.GATE.x + 1.0, land.height(part.GATE.x + 1.0, part.GATE.y + 2.0), part.GATE.y + 2.0)
	await _frames(30)
	check("while the neighbours talk he stays with them", part._flat(part.tomas.position, land.spot("crossing")) < 5.0)
	m.get_node("Manor")._yes()
	await _frames(60 * 12)
	check("Thomas is by the gate when you come", part._flat(part.tomas.position, part.GATE) < 3.0)
	check("the jam has its own water: ditches %.2f, prodding to %.2f" % [part.site.jam.ditches, part.site.jam.leak_to], part.site.jam.ditches < 0.3 and part.site.jam.leak_to > -0.5)
	var foot: int = r.frontier()[0]
	_click(part, foot, "billhook")
	await _frames(5)
	check("no digging without the spade", r.lengths[foot].done == 0.0)
	part.tool("gate_spade", part.gate_spade, m.hands.current(), Vector3.ZERO)
	await _frames(5)
	check("the gate lends it, into your hands", part.have and m.hands.current() == part._digger())
	_click(part, foot, "rod")
	check("the rod is no tool for it", r.lengths[foot].done == 0.0)
	var high: float = part._floor(foot, 0.5)
	_click(part, foot, part._digger())
	await _frames(2)
	_click(part, foot, part._digger())
	check("one spadeful a swing", r.lengths[foot].done == 1.0)
	for k in 10:
		await _frames(int(part.YOUR_PACE * 60) + 2)
		_click(part, foot, part._digger())
	var low: float = part._floor(foot, 0.5)
	check("the spadefuls clear it and the ground goes down (%.2f to %.2f)" % [high, low], r.open(foot) and low < high - 0.15)
	check("its spoil lies beside it", part.thrown[foot] >= 1.0 and part.heaps[foot].mesh != null)
	# The rest, with his help: you stand by and watch what you do not do yourself.
	var done_before: int = r.lengths.filter(func(p: Dictionary) -> bool: return p.done >= p.need).size()
	m.pos = Vector3(2.0, land.height(2.0, -303.0), -303.0)
	await _frames(60 * 40)
	check("Thomas digs on beside you", r.lengths.filter(func(p: Dictionary) -> bool: return p.done >= p.need).size() >= done_before + 1)
	check("and what he digs does not wash back", r.washes == 0)
	var tries := 0
	while not r.safe() and tries < 200:
		var i: int = r.frontier()[0]
		while not r.open(i):
			part.rest = 0.0
			_click(part, i, part._digger())
		tries += 1
		await process_frame
	await _frames(60 * 50)
	check("all dug, the water has run down to the stream", r.safe() and r.lengths.all(func(p: Dictionary) -> bool: return p.fill >= 1.0))
	check("the ground was cut: %.2f m at a middle length" % (before - land.height(mid.x, mid.y)), land.height(mid.x, mid.y) < before - 0.4)
	check("Thomas is helped, once", m.tale.times("helped", {who = "thomas"}) == 1)
	check("the pool has sunk to %.2f" % (part.site.jam.level - part.site.up), part.site.jam.level - part.site.up < -0.5)
	var on := part.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(mid.x, before + 3.0, mid.y), Vector3(mid.x, before - 3.0, mid.y), 1 | 4)) as Dictionary
	check("and what holds you up in a grip is its floor", on and absf(on.position.y - land.height(mid.x, mid.y)) < 0.1)
	m.pos = Vector3(9.6, land.height(9.6, 8.5), 8.5)
	await _frames(10)
	check("away from it you give the spade back and he goes home", not part.have and part._flat(part.tomas.position, land.spot("tomas")) < 1.0)

## The real jam, pulled apart from the top with nothing dug: the meadow drowns, and Thomas has something to say.
func _undug() -> void:
	load("res://logic/tale.gd").now = null
	m = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(m)
	await process_frame
	var part: Node3D = m.get_node("Channels")
	var s: Node3D = part.site
	m.mode = ""
	m.get_node("Manor")._yes()
	m.pos = Vector3(2.0, m.land.height(2.0, -303.0), -303.0)
	await _frames(60)
	await _hay_time(part)
	for i in 80:                 # as many good prods as you like
		s.jam.prod()
	await _frames(60 * 30)
	check("prodding hardly draws this pool down (%.2f)" % (s.jam.level - s.up), s.jam.level - s.up > -0.45)
	s.jam.leak = 0.0
	await _frames(60 * 90)
	for k in 40:
		if s.opened:
			break
		var can: Array = s.jam.logs.duplicate()
		can.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.a.y + a.b.y > b.a.y + b.b.y)
		m._follow(m.place.take(can[0].id))
		await _frames(60)
	check("opened with nothing dug, the real meadow floods", s.opened and m.tale.has("flood", {jam = 2}) and not m.tale.has("helped"))
	check("Thomas has said so and put his spade down", part.his == "done" and part.tomas.rod == null and part.tomas.talk > 0.0)

## In hay time Thomas is somebody else's. You may still dig alone.
func _hay_time(part: Node3D) -> void:
	if part.days == null:        # the days are a part of their own: stand in for them until they are here
		part.days = GDScript.new()
		part.days.source_code = "static func hay(day: int) -> bool:\n\treturn day >= 6 and day <= 9\n"
		part.days.reload()
	part._lend()
	await _frames(60 * 12)
	check("before the hay he is digging", part.his == "digging" and part.tomas.rod != null)
	m.tale.day = 6
	await _frames(3)
	check("in hay time he puts the spade down", part.his == "mowing" and part.tomas.rod == null and not part.tomas.wade)
	check("and starts from home, not from the bog", part._flat(part.tomas.position, m.land.spot("tomas")) < 2.0)
	part.tomas.position = Vector3(-17.0, m.land.height(-17.0, 9.0), 9.0)
	part.tomas.goal = Vector3.INF
	var dug: float = part.rules.lengths.reduce(func(a: float, p: Dictionary) -> float: return a + p.done, 0.0)
	await _frames(60 * 15)
	var now: float = part.rules.lengths.reduce(func(a: float, p: Dictionary) -> float: return a + p.done, 0.0)
	check("and stays at the hay with nothing dug by him", part.tomas.position.z > -20.0 and now == dug)
	var i: int = part.rules.frontier()[0]
	var done: float = part.rules.lengths[i].done
	_click(part, i, part._digger())
	check("you may still dig alone", part.rules.lengths[i].done == done + 1.0)
	m.tale.day = 10
	await _frames(60 * 2)
	check("when the hay is in he comes back to it", part.his == "digging" and part._flat(part.tomas.position, part.GATE) < 25.0)

func _init() -> void:
	_go.call_deferred()

func _go() -> void:
	_rules()
	var t := _together(1.5, 2.5)
	check("side by side it is about eight minutes: %.1f with the walking to it and the talk" % ((t + 90.0) / 60.0), t + 90.0 > 360.0 and t + 90.0 < 600.0)
	m = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(m)
	await process_frame
	var none := _work(false, false)
	check("with no grips the third jam floods the meadow (%d times)" % none.floods, none.floods > 0)
	var cut := _work(true, false)
	check("with them dug, worked the same way, it does not", cut.floods == 0 and cut.open)
	var slow := _work(false, true)
	check("without them it can still be done by going very slowly (%d s against %d)" % [slow.t, cut.t], slow.floods == 0 and slow.open and slow.t > cut.t * 1.2)
	await _scene()
	m.queue_free()
	await process_frame
	await _undug()
	quit(bad)
