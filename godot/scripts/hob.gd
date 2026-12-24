extends Node3D
## Hob. He comes up out of the grass, or on to the very log he means, says one thing with the key in it, and is gone.
## What he says and how often is in logic/hints.gd; here is what he sees, where he stands, and how he goes.

const Figure := preload("res://scripts/hob_body.gd")
const Hints := preload("res://logic/hints.gd")
const Jobs := preload("res://logic/jobs.gd")
const Days := preload("res://logic/days.gd")
const Haul := preload("res://logic/haul.gd")
const Shape := preload("res://scripts/shape.gd")

const INK := Color(0.99, 0.95, 0.84)
const KEY := Color(1.0, 0.74, 0.22)
const LINE := 1050.0         # how wide his words may run, in the points of the letter
const LETTER := 96
const LARGE := 1.42          # a key, beside the rest
const POP := 0.38
const RUN := 4.6             # metres a second, on those legs
const OFF := 2.3             # seconds of running before he is gone

var m: Node3D
var land: Node3D
var tale: RefCounted
var hints: RefCounted
var body: Node3D
var state := ""              # "", rise, talk, run, sink
var t := 0.0
var words := ""
var long := 0.0              # how long he stays to say it
var see := Vector3.INF       # what he points at
var log_: RigidBody3D        # the log he stands on
var perch := 0.0             # where along it
var away := Vector2.ZERO     # which way he will run
var lines: Array[Label3D] = []
var voice: Node3D
var asked := false           # you have called him
var look := 0.0              # until he next looks how you are getting on
var sum := 0                 # of everything that work changes
var walked := 0.0
var last := Vector2.INF
var near_job := INF
var opened_at := 0.0         # when the sheet was put away
var beside := {}             # what -> how long it has been so
var visits := 0
var tufts: CPUParticles3D

func _ready() -> void:
	land = m.land
	tale = m.tale
	hints = Hints.new(tale.kept.get_or_add("hob", {}))
	hints.kept.dull = 0.0            # the clock starts again on the far side of the hill
	hints.kept.spoke = -30.0
	for k: String in hints.kept.told:
		hints.kept.told[k][1] = 0.0
	body = Figure.new()
	body.visible = false
	add_child(body)
	voice = Node3D.new()
	add_child(voice)
	tufts = _tufts()
	tale.told.connect(func(_what: String, _about: Dictionary) -> void: hints.stirred(m.played))

# ---- what he hears of ----

## You spoke to somebody by the keys, so that need not be told.
func tone(_how: String, _kind: String, thing: Node3D) -> bool:
	if thing:
		hints.done("talk")
	return false

func call_him() -> void:
	asked = true
	look = 0.0

## The rope would not hold: why, and the log to see to.
func about_a_log(why: String, body_: RigidBody3D, many: int) -> void:
	if state != "" and log_ == body_:
		if t < long - 1.0:
			return
	_say(why, body_, Vector3.INF, ["None", "One", "Two"][clampi(many, 0, 2)])

# ---- how you are getting on ----

## Everything your work alters, in one number: while it stays the same you are getting nowhere.
func _sum() -> int:
	var all := [m.pockets.pence, m.pockets.satchel, m.crew.rented, m.crew.tied, m.crew.pulling, m.how.size(), m.drift.loose.size(), _have_spade(), tale.events.size()]
	for s: Node3D in m.place.sites:
		all.append_array([s.jam.logs.size(), snappedf(s.jam.leak, 0.0001), s.jam.logs.reduce(func(a: float, p: Dictionary) -> float: return a + p.heaved, 0.0)])
		all.append(s.brush.values().reduce(func(a: int, c: Array) -> int: return a + c.size(), 0))
	for b: RigidBody3D in m.drift.loose:
		all.append(b.get_meta("bound"))
	if m.held:
		all.append(Vector3i(m.pos / 4.0))
	var d: RefCounted = tale.kept.get("days")
	if d:
		all.append_array([d.straw, d.pegs, d.done, d.laid])
	var c := m.get_node_or_null("Channels")
	if c and c.here:
		all.append(c.rules.lengths.reduce(func(a: float, p: Dictionary) -> float: return a + p.done, 0.0))
	var w := m.get_node_or_null("Thicket")
	if w:
		all.append(w.clumps.size())
		all.append(not w.drag.is_empty())
	return hash(all)

func _have_spade() -> bool:
	return "lent" in m.hands and "spade" in m.hands.lent

func _me() -> Vector2:
	return Vector2(m.pos.x, m.pos.z)

static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

## Somebody has the floor, or your hands and eyes are elsewhere.
func _hush() -> bool:
	if m.mode != "" or m.typing() or m.player.swept or m.crew.pulling or m.line.hang > 0.5:
		return true
	var talker := m.get_node_or_null("Talker")
	if talker and (talker.with != "" or talker.hang > 0.0 or not talker.queue.is_empty()):
		return true
	if m.get_node("Talker/Ending").stage not in ["", "over"]:      # the end is not for him to talk into
		return true
	var manor := m.get_node_or_null("Manor")
	if manor and (not manor.lines.is_empty() or manor.news == "telling" or manor.stage in ["meet", "close"]):
		return true
	var church := m.get_node_or_null("Villagers")
	if church and church.has_method("in_church") and church.in_church(m.pos):
		return true
	var guide: Node3D = m.get_node("Guide")
	var all: Dictionary = guide.people()
	for who: String in all:
		if all[who].talk > 0.2 and _flat(all[who].position).distance_to(_me()) < 14.0:
			return true
	return false

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if last != Vector2.INF:
		walked += minf(last.distance_to(_me()), 2.0)
	last = _me()
	if m.mode == "map":
		hints.done("map")
	if m.mode == "sheet":
		opened_at = m.played
	if state != "":
		_act(dt)
		return
	look -= dt
	if look > 0.0:
		return
	look = 0.5
	var now := _sum()
	if now != sum:
		sum = now
		hints.stirred(m.played)
	if tale.day == 1 and not tale.has("work"):          # their talk is getting somewhere, if you are not
		var manor := m.get_node_or_null("Manor")
		if manor and manor.stage == "gather":
			hints.stirred(m.played)
	if not asked and _hush():
		return
	if asked and (m.mode != "" or m.typing()):
		return
	var a := advice()
	if asked:
		asked = false
		_say(a[0], a[1], a[2], a[3])
	elif a[4] and hints.may(a[0], m.played):
		_say(a[0], a[1], a[2], a[3])
	elif not _aside() and hints.stuck(m.played):
		_say(a[0], a[1], a[2], a[3])

## True for as long as `is` has been so, in seconds.
func _since(what: String, is_: bool) -> float:
	if not is_:
		beside.erase(what)
		return 0.0
	return m.played - float(beside.get_or_add(what, m.played))

## Small things worth telling at the right moment, whatever the job in hand. True if he has.
func _aside() -> bool:
	var may := []
	if walked < 1.5 and m.played - opened_at > 9.0:
		may.append(["walk", null, Vector3.INF])
	if tale.has("work"):
		if not hints.kept.done.has("map") and m.played - opened_at > 20.0:
			may.append(["map", null, Vector3.INF])
		var talker := m.get_node_or_null("Talker")
		if talker and _since("somebody", talker._faced(m.target) != "") > 4.0:
			may.append(["talk", null, Vector3.INF])
		if walked > 420.0 and not tale.kept.get("said", []).any(func(s: String) -> bool: return s.begins_with("\\go")):
			may.append(["go", null, Vector3.INF])
		if not tale.beyond and tale.day > 1 and tale.kept.has("days") and not tale.kept.days.whole() and _me().distance_to(land.spot("cottage")) < 14.0:
			may.append(["thatch", null, Vector3.INF])
		var i := m.place.lads.find(m.place.lads.reduce(func(a: Node3D, b: Node3D) -> Node3D: return b if _flat(b.position).distance_to(_me()) < _flat(a.position).distance_to(_me()) else a)) as int
		var lad: Node3D = m.place.lads[i]
		if not tale.beyond and lad.visible and not m.crew.lads[i].paid and not m.crew.lads[i].gone and m.pockets.pence >= 6 and m.crew.rented and not Days.hay(tale.day) and _flat(lad.position).distance_to(_me()) < 9.0:
			may.append(["lads", null, lad.position + Vector3.UP])
	if m.crew.lads.any(func(c: Dictionary) -> bool: return c.paid):
		hints.done("lads")
	for q: Array in may:
		if hints.may(q[0], m.played):
			_say(q[0], q[1], q[2], null)
			return true
	return false

# ---- what you ought to do now ----

## [what, the log he means or null, the place he points at or INF, a word to put in, whether it is a new kind of thing]
func advice() -> Array:
	var on := func(what: String, b: RigidBody3D = null, at := Vector3.INF, with: Variant = null, fresh := true) -> Array: return [what, b, at, with, fresh]
	if m.twine:
		return on.call("twine")
	if m.held:
		return on.call("held", null, Vector3.INF, null, _since("held", true) > 2.0)
	_since("held", false)
	var thicket := m.get_node_or_null("Thicket")
	if thicket and thicket.drag:
		return on.call("bough")
	var manor := m.get_node_or_null("Manor")
	if not tale.has("work") and not tale.beyond:
		var at: Vector3 = manor.folk.edgar.position + Vector3(0, 1.4, 0)
		if manor.stage in ["offer", "seek"]:
			return on.call("edgar", null, at, null, _since("offer", true) > 9.0)
		return on.call("listen", null, at, null, false)
	var job: Dictionary = m.get_node("Guide").chosen()
	if job.is_empty():
		return on.call("idle", null, Vector3.INF, null, false)
	var days: RefCounted = tale.kept.get("days")
	if Jobs.roofing(days) and not tale.beyond:
		return _roof(on, days)
	if m.hour >= 19.2 and not tale.beyond:
		return on.call("bed")
	var timber := _timber(on)
	if not timber.is_empty():
		return timber
	var c := m.get_node_or_null("Channels")
	if c and c.here and not tale.has("helped", {who = "thomas"}) and _me().distance_to(c.GATE) < 30.0:
		if _have_spade():
			var k: Array = c.rules.frontier()
			var at := Vector3.INF
			if k:
				var p: Vector2 = c._line(k[0], 0.5)
				at = Vector3(p.x, land.height(p.x, p.y), p.y)
			return on.call("dig", null, at)
		return on.call("spade", null, Vector3(c.GATE.x, land.height(c.GATE.x, c.GATE.y) + 0.8, c.GATE.y), null, _since("grips", true) > 14.0)
	_since("grips", false)
	if thicket and not thicket.spots.is_empty() and not tale.has("helped", {who = "bram"}):
		var clump: Node3D = thicket.next(m.pos)
		if clump:
			return on.call("way", null, clump.global_position)
	if days and job.id == "roof" and _me().distance_to(land.spot("cottage")) < 16.0:
		return _roof(on, days)
	if days and days.owing(tale.day, m.hour) > 0 and not tale.beyond:
		return on.call("wage", null, Vector3.INF, null, tale.times("paid", {why = "wage"}) == 0)
	if job.id == "hill":
		return on.call("gate")
	if job.id == "roof":
		return on.call("thatch")
	return on.call("next", null, Vector3.INF, null, false)

func _roof(on: Callable, days: RefCounted) -> Array:
	var c := m.get_node_or_null("Cottage")
	if c == null or c.house == null:
		return on.call("next", null, Vector3.INF, null, false)
	if _me().distance_to(land.spot("cottage")) > 16.0:
		return on.call("straw") if days.straw > 0 else on.call("thatch", null, Vector3.INF, null, false)
	if days.straw == 0 and days.wanted() > 0:
		return on.call("thatch")
	var need: int = Days.HOLES * Days.COURSES - (days.done as Array).reduce(func(a: int, b: int) -> int: return a + b, 0)
	if c.up and days.pegs == 0 and need > 0:
		return on.call("pegs", null, c.ladder.to_global(Vector3(1.0, 2.15, 0)))
	if not c.up and days.pegs < need:           # all three rods while you are at it
		return on.call("hazel", null, c.stool.global_position + Vector3(0, 0.9, 0))
	var h := range(Days.HOLES).filter(func(i: int) -> bool: return not days.patched(i))
	var at: Vector3 = c.house.to_global(c._mid(h[0])) if h else Vector3.INF
	if c.up and h and c.side != c.HOLE[h[0]][0]:
		return on.call("down", null, c.ladder.to_global(Vector3(1.0, 2.15, 0)))
	return on.call("hole" if c.up else "ladder", null, at)

## The jam you are at, step by step.
func _timber(on: Callable) -> Array:
	var s: Node3D = m.place.site
	var bunch: Node3D = m.get_node("Bunch")
	if m.crew.tied:
		if _me().distance_to(_flat(m.crew._load_at())) > 70.0:
			return []
		var low: bool = m.place.lads.any(func(l: Node3D) -> bool: return l.visible and s.at.distance_to(_flat(l.position)) < 30.0 and land.height(l.position.x, l.position.z) - land.fall(l.position.z) < -0.3)
		return on.call("clear" if low else "pull")
	if s.done or (s.at.distance_to(_me()) > 60.0 and _nearest(m.drift.loose, 20.0) == null):
		return []
	var tied_up: Array = m.drift.loose.filter(func(b: RigidBody3D) -> bool: return b.get_meta("bound"))
	if not tied_up.is_empty() and tied_up[0].global_position.distance_to(m.pos) < 60.0:
		if m.crew.rented:
			return on.call("tie", tied_up[0])
		if m.pockets.pence >= _price():
			return on.call("horse", null, m.place.bram.position + Vector3(0, 1.3, 0))
		if _owing() + m.pockets.pence >= _price():
			return on.call("wage")
		return on.call("poor")
	var three: Array = bunch.ready_near(m.pos, 14.0)
	if not three.is_empty():
		return on.call("three", three[0])
	var out: Array = m.drift.loose.filter(func(b: RigidBody3D) -> bool: return m.drift.in_stream(b, m.RUNNING) and not m.drift.gripped(b) and m.place.site_of(b.get_meta("parts")[0].id) == s)
	if s.opened and out.size() <= 4 and not out.is_empty() and _nearest(out, 25.0) == null:
		var far: RigidBody3D = _nearest(out, INF)
		return on.call("last", null, far.global_position, ["One", "Two", "Three", "Four"][out.size() - 1])
	var near := _nearest(out, 25.0)
	if near and (s.opened or out.size() >= 2 or not hints.kept.told.has("loose")):
		if m.drift.kg(near) <= Haul.MOST:
			return on.call("loose", near)
		if m.place.site_near(near.global_position).at.distance_to(_flat(near.global_position)) > 45.0:       # she will not come down there for it
			return on.call(_alone(near), near)
		if m.crew.rented:
			return on.call("heavy", near)
		if m.pockets.pence >= _price():
			return on.call("horse", null, m.place.bram.position + Vector3(0, 1.3, 0))
		if _owing() + m.pockets.pence >= _price():
			return on.call("wage")
		return on.call(_alone(near), near)
	if s.opened or s.jam.logs.is_empty() or s.at.distance_to(_me()) > 30.0:
		return []
	if s.jam.leak < s.jam.leak_most * 0.55 and s.jam.level > s.up + s.jam.leak_to + 0.1:
		return on.call("bleed", null, Vector3(s.at.x + 0.6, land.height(s.at.x + 0.6, s.at.y + 0.8) + 0.2, s.at.y + 0.8))
	var got := _next_log(s)
	return on.call(got[0], null, got[1]) if got else []

## A great log and no horse for it: the lads, or else what you can do by yourself.
func _alone(b: RigidBody3D) -> String:
	if m.get_node("Lend").willing(b):
		return "hands"
	return "tow" if Haul.pace(m.drift.kg(b), m.drift.afloat(b)) > 0.0 else "pry"

var pointed := {}            # log id -> how often he has sent you to it, until something comes out
var had := -1

## The highest log that will come and that you can get at from the bed below: [what to do, where to click].
func _next_log(s: Node3D) -> Array:
	if had != s.jam.logs.size():
		had = s.jam.logs.size()
		pointed.clear()
	var may: Array = s.jam.logs.filter(func(p: Dictionary) -> bool: return s.jam.effort(p) < s.jam.hands * 1.9 and s.timber.has(p.id))
	var rank := func(p: Dictionary) -> float: return (p.a.y + p.b.y) * 0.5 - s.jam.above(p.id).size() * 0.5 - float(pointed.get(p.id, 0)) * 1.5
	may.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return rank.call(p) > rank.call(q))
	for p: Dictionary in may:
		if p.brush and not s.brush.get(p.id, []).is_empty():
			return ["brush", s.brush[p.id][-1].global_position, p.id]
		for t: float in [0.5, 0.3, 0.7, 0.15, 0.85]:
			var on: Vector3 = p.a.lerp(p.b, t)
			if _reached(s, on, s.timber[p.id]):
				return ["lever", on, p.id]
	return []

## Could you click this from in front of it, standing on the bed or on the bank?
func _reached(s: Node3D, on: Vector3, thing: Node3D) -> bool:
	for off: float in [1.6, 2.6]:
		var x := clampf(on.x, s.at.x - 6.0, s.at.x + 6.0)
		var z: float = maxf(s.at.y + 1.0, on.z + off)
		var eye := Vector3(x, land.height(x, z) + 1.62, z)
		if eye.distance_to(on) > 4.3:
			continue
		var hit: Dictionary = m.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + (on - eye).normalized() * 4.6, 1 | 2 | 4 | 16))
		if hit and hit.collider.get_meta("thing", null) == thing:
			return true
	return false

func _owing() -> int:
	return tale.kept.days.owing(tale.day, m.hour) if tale.kept.has("days") and not tale.beyond else 0

func _price() -> int:
	return Days.horse_cost(tale.day)

func _nearest(of: Array, within: float) -> RigidBody3D:
	var best: RigidBody3D = null
	var least := within
	for b: RigidBody3D in of:
		var d := b.global_position.distance_to(m.pos)
		if d < least:
			least = d
			best = b
	return best

# ---- coming, talking, going ----

func _say(what: String, on: RigidBody3D, at: Vector3, with: Variant) -> void:
	log_ = null
	see = at
	var spot := Vector3.INF
	if on and is_instance_valid(on) and on.global_position.distance_to(m.pos) < 16.0 and on.linear_velocity.length() < 0.8:
		log_ = on
		perch = _seat(on)
		spot = _on_log()
		see = Vector3.INF
	else:
		if on and is_instance_valid(on):
			see = on.global_position
		spot = _where_to_stand()
	if spot == Vector3.INF:
		return                      # nowhere to be seen: another time
	body.hurry()
	if what in ["lever", "brush"]:
		var got := _next_log(m.place.site)
		if got:
			pointed[got[2]] = pointed.get(got[2], 0) + 1
	var called: bool = what in ["loose", "hands"] and on and is_instance_valid(on) and m.get_node("Lend").send(on)      # he whistles, and they come
	if called and what == "loose" and not hints.kept.told.has("whistle"):
		words = hints.say("whistle", m.played)
		hints.kept.told.loose = hints.kept.told.whistle.duplicate()      # it says that too
	else:
		words = hints.say(what, m.played, with)
	long = 1.4 + words.length() * 0.047
	_write(words)
	visits += 1
	state = "rise"
	t = 0.0
	body.position = spot
	body.visible = true
	body.run = 0.0
	body.stride = 0.0
	body.was_at = spot
	_face(m.pos)
	away = _way_off()
	tufts.position = spot
	tufts.restart()
	m.sounds.at("twigs", spot, 1.3)
	for part: String in ["Manor", "Talker"]:         # nobody talks over him
		var n := m.get_node_or_null(part)
		if n and part == "Manor":
			n.hail = maxf(n.hail, long + 3.0)
		elif n:
			n.quiet = maxf(n.quiet, long + 4.0)

func _face(p: Vector3) -> void:
	var d := p - body.position
	body.rotation.y = atan2(-d.x, -d.z)

## Along the log, the place on it nearest to you that you can see him on.
func _seat(b: RigidBody3D) -> float:
	var half: float = b.get_meta("half")
	return clampf(b.to_local(m.pos).y, -half * 0.75, half * 0.75)

func _on_log() -> Vector3:
	var y := log_.global_basis.y.normalized()
	return log_.global_position + y * perch + Vector3(0, float(log_.get_meta("r")) * 1.0 + 0.0, 0)

## Close by, before your eyes, dry, and nothing between.
func _where_to_stand() -> Vector3:
	var eye: Vector3 = m.cam.global_position
	for far: float in [2.7, 3.2, 2.3, 4.0, 5.0, 6.5, 8.5, 11.0]:
		for turn: float in [0.16, 0.0, 0.32, -0.16, 0.5, -0.34]:
			var a: float = m.yaw + turn
			var p := _me() + Vector2(-sin(a), -cos(a)) * far
			var y: float = land.height(p.x, p.y)
			if land.water_level(p.x, p.y) > y - 0.01 or absf(y - m.pos.y) > 2.2:
				continue
			var at := Vector3(p.x, y, p.y)
			if not _open(eye, at):
				continue
			return at
	for far: float in [2.5, 4.0, 6.0, 9.0, 12.0]:       # behind you, then: he will be heard
		for k in 12:
			var p := _me() + Vector2.from_angle(k * TAU / 12.0) * far
			var y: float = land.height(p.x, p.y)
			if land.water_level(p.x, p.y) < y - 0.01 and _open(eye, Vector3(p.x, y, p.y)):
				return Vector3(p.x, y, p.y)
	return Vector3.INF

func _open(eye: Vector3, at: Vector3) -> bool:
	var space: PhysicsDirectSpaceState3D = m.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(eye, at + Vector3(0, 0.4, 0), 1 | 2 | 4)
	if not space.intersect_ray(q).is_empty():
		return false
	var s := SphereShape3D.new()
	s.radius = 0.14
	var o := PhysicsShapeQueryParameters3D.new()
	o.shape = s
	o.transform.origin = at + Vector3(0, 0.36, 0)
	o.collision_mask = 1 | 2 | 4
	return space.intersect_shape(o, 1).is_empty()

## Towards where you ought to be, if there is somewhere; else off to the side.
func _way_off() -> Vector2:
	var from := _flat(body.position)
	var d := (from - _me()).normalized().rotated(0.9)
	var to := Vector2.INF
	if see != Vector3.INF and _flat(see).distance_to(from) > 5.0:
		to = _flat(see)
	else:
		var guide: Node3D = m.get_node("Guide")
		var j: Dictionary = guide.chosen() if guide.has_method("chosen") else Jobs.next(tale, m.hour)
		if not j.is_empty() and j.beyond == tale.beyond and guide.places().has(j.place):
			var at: Vector2 = guide.at(j) if guide.has_method("at") else guide.places()[j.place][0]
			if at.distance_to(from) > 14.0:
				to = at
	if to != Vector2.INF:
		d = (to - from).normalized()
	for turn: float in [0.0, 0.5, -0.5, 1.0, -1.0, 1.6, -1.6, 2.4, -2.4, PI]:       # not into the water, nor through a wall, nor over you
		var w := d.rotated(turn)
		var ok := true
		for far: float in [1.5, 3.5, 6.0, 8.5]:
			var p := from + w * far
			if land.water_level(p.x, p.y) > land.height(p.x, p.y) - 0.01 or p.distance_to(_me()) < 1.0:
				ok = false
				break
		if ok and m.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(body.position + Vector3(0, 0.5, 0), _on_ground(from + w * 8.0) + Vector3(0, 0.6, 0), 1 | 2)).is_empty():
			return w
	return d

func _on_ground(p: Vector2) -> Vector3:
	return Vector3(p.x, land.height(p.x, p.y), p.y)

func _act(dt: float) -> void:
	t += dt
	if body.position.distance_to(m.pos) > 20.0:        # you have gone off and left him talking
		state = ""
		body.visible = false
		voice.visible = false
		body.rotation = Vector3.ZERO
		log_ = null
		return
	voice.visible = state in ["rise", "talk"] or (state == "run" and t < 1.3)
	match state:
		"rise":
			var u := minf(t / POP, 1.0)
			var up := 1.0 - pow(1.0 - u, 3.0)
			var at := _on_log() if _has_log() else body.position
			body.position = Vector3(at.x, (at.y if _has_log() else land.height(at.x, at.z)) + lerpf(-0.52, 0.0, up) + sin(u * PI) * 0.22, at.z)
			body.scale = Vector3(lerpf(0.8, 1.0, up), lerpf(1.25, 1.0, up), lerpf(0.8, 1.0, up))
			if u >= 1.0:
				state = "talk"
				t = 0.0
		"talk":
			_face(m.pos)
			body.gab = 1.0 if t < long * 0.8 else 0.0
			var hop := 0.0
			if _has_log():             # on the very log, stamping
				body.position = _on_log()
				hop = absf(sin(t * 7.5)) * 0.10 * (1.0 if fmod(t, 2.2) < 0.85 else 0.0)
			body.position.y = (_on_log().y if _has_log() else land.height(body.position.x, body.position.z)) + hop
			var target := see if see != Vector3.INF else (_on_log() + Vector3(0, -0.6, 0) if _has_log() else Vector3.INF)
			body.point = move_toward(body.point, 1.0 if target != Vector3.INF and t > 0.35 else 0.0, dt * 5.0)
			if target != Vector3.INF:
				body.aim = body.global_basis.orthonormalized().inverse() * (target - body.global_position - Vector3(0, 0.29, 0))
			var up_to: Vector3 = body.to_local(m.cam.global_position) - Vector3(0, 0.37, 0)
			var round_ := 0.0
			if target != Vector3.INF and fmod(t, 3.0) > 2.2:      # a look that way, and back at you
				round_ = clampf(atan2(-body.aim.x, -body.aim.z), -0.9, 0.9)
			body.glance = body.glance.lerp(Vector2(round_, clampf(atan2(up_to.y, Vector2(up_to.x, up_to.z).length()), -0.3, 0.75) * (1.0 if round_ == 0.0 else 0.3)), 1.0 - exp(-dt * 9.0))
			if t > long:
				state = "run"
				t = 0.0
				body.gab = 0.0
		"run":
			body.run = move_toward(body.run, 1.0, dt * 6.0)
			body.point = move_toward(body.point, 0.0, dt * 6.0)
			var back := -0.9 if t > 0.7 and t < 1.15 else 0.0       # one look over his shoulder
			body.glance = body.glance.lerp(Vector2(back, 0.0), 1.0 - exp(-dt * 10.0))
			body.rotation.y = lerp_angle(body.rotation.y, atan2(-away.x, -away.y), 1.0 - exp(-dt * 12.0))
			var go: float = RUN * body.run * dt
			body.position += Vector3(away.x, 0, away.y) * go
			var y: float = land.height(body.position.x, body.position.z)
			body.position.y = maxf(y, body.position.y - 3.0 * dt) if body.position.y > y + 0.02 else y
			if int(body.stride / PI) != int((body.stride - dt * 21.0) / PI):
				m.sounds.at("grass", body.position, 1.6)
			if t > OFF:
				state = "sink"
				t = 0.0
				tufts.position = _on_ground(_flat(body.position) + away * 0.5)
				tufts.restart()
				m.sounds.at("twigs", body.position, 1.4)
		"sink":                         # head first into the grass
			var u := minf(t / 0.35, 1.0)
			body.position += Vector3(away.x, 0, away.y) * dt * 2.6
			body.position.y = land.height(body.position.x, body.position.z) + sin(u * PI) * 0.16 - u * u * 0.62
			body.rotation.x = -u * 1.5
			if u >= 1.0:
				state = ""
				body.visible = false
				body.rotation = Vector3.ZERO
				body.run = 0.0
				body.point = 0.0
				log_ = null
	if state != "":
		body.move(dt)
		_speak()

func _has_log() -> bool:
	return log_ != null and is_instance_valid(log_) and not log_.is_queued_for_deletion() and state != "run"

func _tufts() -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.emitting = false
	c.one_shot = true
	c.explosiveness = 0.95
	c.amount = 26
	c.lifetime = 0.9
	c.direction = Vector3.UP
	c.spread = 48.0
	c.initial_velocity_min = 1.0
	c.initial_velocity_max = 2.4
	c.gravity = Vector3(0, -6.0, 0)
	c.angular_velocity_min = -400.0
	c.angular_velocity_max = 400.0
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = 0.1
	var blade := BoxMesh.new()
	blade.size = Vector3(0.006, 0.07, 0.002)
	c.mesh = blade
	c.color = Color(0.32, 0.4, 0.16)
	c.material_override = StandardMaterial3D.new()
	c.material_override.vertex_color_use_as_albedo = true
	add_child(c)
	return c

# ---- his words ----

## Set in lines about him, the keys larger and in another colour. Every piece is a label at the same place,
## pushed to its own on the page, so that they turn to you as one.
func _write(text: String) -> void:
	for l in lines:
		l.queue_free()
	lines.clear()
	var font: Font = load("res://fonts/fell.woff2")
	var slant: Font = load("res://fonts/fell-italic.woff2")
	var bits := []                    # [words, is it a key, how wide]
	var parts := text.split("*")
	for i in parts.size():
		var key := i % 2 == 1
		var all: PackedStringArray = [parts[i]] if key else parts[i].split(" ", true)
		for k in all.size():
			var w: String = all[k] + (" " if not key and k < all.size() - 1 else "")
			if w == "":
				continue
			var size := roundi(LETTER * (LARGE if key else 1.0))
			bits.append([w, key, (font if key else slant).get_string_size(w, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x])
	var rows := [[]]
	var wide := 0.0
	for i in bits.size():
		var b: Array = bits[i]
		var glued: bool = i > 0 and not (bits[i - 1][0] as String).ends_with(" ")      # a comma stays with its key
		if wide + b[2] > LINE and not glued:
			rows.append([])
			wide = 0.0
		rows[-1].append(b)
		wide += b[2]
	var tall := LETTER * 1.22
	for r in rows.size():
		var total: float = rows[r].reduce(func(a: float, b: Array) -> float: return a + b[2], 0.0)
		var x := -total * 0.5
		for b: Array in rows[r]:
			var l := Shape.words(voice, b[0], 0.1, KEY if b[1] else INK)
			l.font = font if b[1] else slant
			l.font_size = roundi(LETTER * (LARGE if b[1] else 1.0))
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.outline_modulate = Color(0.09, 0.06, 0.04, 0.95)
			l.outline_size = 34 if b[1] else 26
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
			l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l.offset = Vector2(x, (rows.size() - 1 - r) * tall)
			l.no_depth_test = true
			l.render_priority = 21
			l.outline_render_priority = 20
			lines.append(l)
			x += b[2]

func _speak() -> void:
	voice.position = body.position + Vector3(0, 0.72, 0)
	var far: float = m.cam.global_position.distance_to(voice.global_position)
	for l in lines:
		l.pixel_size = clampf(far, 1.5, 30.0) * 0.00062
