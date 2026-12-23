extends Node3D
## Bram, Juno and the lads at work: who is paid, what is tied on, who is carrying what, and how each of them
## gets about without walking through things.
##
## Jams are counted from 0. What a jam's own side of the game is comes from `place.sites[i]` where there are
## several, and from `place` itself while there is only the first.

const Shape := preload("res://scripts/shape.gd")
const Folk := preload("res://scripts/folk.gd")
const Haul := preload("res://logic/haul.gd")
const Ways := preload("res://logic/ways.gd")
const HORSE_COST := 8
const LAD_COST := 3
const TRACE := 3.2           # the shortest rope between her and the load
const PATH := 11.0           # she comes by the path from further down, this far from the stream on the pile's side
const PATIENCE := 210.0      # how long a lad stands about unpaid, in seconds. Trial number
const KNEE := 0.6            # the deepest water she will walk into
const BANK := 0.5            # and the steepest bank she will take, one in two
const WOOD := 1              # the jam that only Bram's old way leads to

var m: Node3D
var place: Node3D
var drift: Node3D
var land: Node3D
var rope: MeshInstance3D
var rented := false
var tied := false
var in_jam := ""             # the log in the jam she is tied to, or
var cargo: RigidBody3D       # what she is tied to that is already loose
var grip := {}
var pulling := false
var reach := 0.0
var route: Array[Vector2] = []
var up_next := false         # still drawing it out of the stream, with the path to follow
var hauled := 0
var yard := 0                # the jam she is working
var bound_for := -1          # the jam she is walking to
var settle := 0.0            # how long you have been somewhere she is not
var grumbled := -1           # the jam Bram has said she cannot get to
var lads: Array[Dictionary] = []
var patience := PATIENCE
var trod := {}               # everyone's way: instance id -> {queue, path, fed, stuck, t}

func _ready() -> void:
	m = get_parent()
	place = m.place
	drift = m.drift
	land = m.land
	process_priority = 1                  # after everyone has taken their step
	m.parts.append(self)                  # to hear a shout that carries further than the lads' ears
	rope = Shape.put(self, Shape.tube(0.022, 0.022, 1.0, 5), Color(0.62, 0.51, 0.33))
	rope.visible = false
	for lad: Node3D in place.lads:
		join(lad)

## Another pair of hands.
func join(who: Node3D) -> void:
	lads.append({who = who, paid = false, asked = false, work = false, job = "", on = null, busy = 0.0, yard = 0, gone = false, away = false, wait = 0.0})

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	_horse(dt)
	_follow_you(dt)
	for i in lads.size():
		_waiting(i, dt)
		if lads[i].work:
			_labour(i, dt)
	for f in land.get_children():
		if f.get_script() == Folk:
			_walk(f, dt)

## The sun is down: whoever was hired for the day goes home, and by morning is back where they started.
func day_over() -> void:
	if rented and not pulling:
		rented = false
		_untie()
		place.bram.say("That’s her day done. Eightpence again, if you want her tomorrow.")
	if not pulling and (yard != 0 or bound_for >= 0):
		var h: Vector2 = land.spot("horse")
		_put(place.horse, h)
		_put(place.bram, h + Vector2(1.3, 1.7))
		_arrived(0)
	for i in lads.size():
		var c := lads[i]
		c.paid = false
		c.asked = false
		_down_tools(i)
		c.gone = false
		c.away = false
		c.wait = 0.0
		c.yard = 0
		var lad: Node3D = c.who
		lad.visible = true
		lad.wade = not _running(0)
		_put(lad, _stream_spot(0, i) if lad.wade else _clear(0, i))

func _put(f: Node3D, p: Vector2) -> void:
	f.goal = Vector3.INF
	f.position = Vector3(p.x, land.height(p.x, p.y), p.y)

# ---- which jam ----

static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

func _sites() -> Array:
	return place.sites if "sites" in place else []

func _site(i: int) -> Object:
	var s := _sites()
	return s[i] if i < s.size() else place

func _at(i: int) -> Vector2:
	var s := _sites()
	if i < s.size():
		return s[i].at
	var j: Array = land.layout.jams[mini(i, land.layout.jams.size() - 1)]
	return Vector2(land.cx(j[1]), j[1])

func _near_jam(p: Vector2) -> int:
	var best := 0
	for i in maxi(_sites().size(), land.layout.jams.size()):
		if p.distance_to(_at(i)) < p.distance_to(_at(best)):
			best = i
	return best

func _pile(i: int) -> Vector3:
	if i < _sites().size() or i == 0:
		return _site(i).pile_at
	var z := _at(i).y + 4.6
	return Vector3(land.cx(z) + 16.0, land.height(land.cx(z) + 16.0, z), z)

## Which side of the stream its pile is on: 1 is east, as at the first.
func _side(i: int) -> float:
	var p := _pile(i)
	return -1.0 if p.x < land.cx(p.z) else 1.0

## She pulls straight up from the jam along this line, past the pile.
func _lane(i: int) -> float:
	return _pile(i).z - 3.8

func _stand_at(i: int) -> Vector2:
	return land.spot("horse") if i == 0 else Vector2(_pile(i).x - _side(i) * 3.0, _pile(i).z - 4.1)

func _clear(i: int, lad: int) -> Vector2:
	return Vector2(_pile(i).x - _side(i) * (6.8 - (lad % 2) * 0.6), _pile(i).z + 6.6 + lad)

func _stream_spot(i: int, lad: int) -> Vector2:
	return _at(i) + [Vector2(-1.7, 3.5), Vector2(1.1, 4.0), Vector2(-3.2, 4.2), Vector2(2.8, 3.4)][lad % 4]

func _running(i: int) -> bool:
	return _site(i).jam.open() or (i == 0 and m.opened)

func _thicket() -> Node:
	for p: Node in m.parts:
		if p.name == "Thicket":
			return p
	return null

func _can_reach(i: int) -> bool:
	var t := _thicket()
	return i != WOOD or (t != null and t.has_method("open") and t.open())

# ---- getting about ----

## Whoever is told to go somewhere, by any part of the game, is given the way there a point at a time.
func _walk(f: Node3D, dt: float) -> void:
	var w := _way_of(f)
	if f.goal != w.fed:                   # sent somewhere new, or stopped
		w.queue.clear()
		w.path = PackedVector2Array()
		w.fed = f.goal
		if f.goal != Vector3.INF:
			w.queue.append(_flat(f.goal))
			_leg(f, w)
		return
	if f.goal == Vector3.INF:
		return
	var here := _flat(f.position)
	var next := _flat(f.goal)
	var more: bool = not w.path.is_empty() or not w.queue.is_empty()
	if more and here.distance_to(next) < 0.3:      # turn for the next before stopping at this one
		if w.path.is_empty():
			_leg(f, w)
		else:
			_feed(f, w)
		return
	w.t += dt
	if w.t > 0.8:                         # something may have got in the way since
		w.t = 0.0
		if not _ways(f).straight(here, here.move_toward(next, 1.5)):
			w.queue.push_front(w.path[-1] if not w.path.is_empty() else next)
			w.path = PackedVector2Array()
			_leg(f, w)

func _way_of(f: Node3D) -> Dictionary:
	var k := f.get_instance_id()
	if not trod.has(k):
		var none: Array[Vector2] = []
		trod[k] = {queue = none, path = PackedVector2Array(), fed = Vector3.INF, stuck = [], t = 0.0}
	return trod[k]

## Send someone by way of these places.
func _send(f: Node3D, by: Array[Vector2]) -> void:
	var w := _way_of(f)
	w.queue.assign(by)
	w.path = PackedVector2Array()
	w.stuck = []
	_leg(f, w)

func _leg(f: Node3D, w: Dictionary) -> void:
	var here := _flat(f.position)
	while not w.queue.is_empty():
		var to: Vector2 = w.queue.pop_front()
		if here.distance_to(to) < 0.15:
			continue
		if w.stuck and w.stuck[0].distance_to(to) < 0.5 and w.stuck[1].distance_to(here) < 0.2 and m.played - w.stuck[2] < 2.0:
			continue                      # asked a moment ago: no need to look again
		var path := _ways(f).find(here, to)
		if path.is_empty() or (path.size() == 1 and path[0].distance_to(here) < 0.15):
			w.stuck = [to, here, m.played]
			continue
		w.path = path
		_feed(f, w)
		return
	f.goal = Vector3.INF
	w.fed = Vector3.INF

func _feed(f: Node3D, w: Dictionary) -> void:
	var p: Vector2 = w.path[0]
	w.path.remove_at(0)
	f.go(p.x, p.y)
	w.fed = f.goal

## How `f` sees the ground just now.
func _ways(f: Node3D) -> RefCounted:
	var wide := 0.6 if f.is_horse else 0.28
	var q := PhysicsShapeQueryParameters3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = wide
	shape.height = 1.25
	q.shape = shape
	q.collision_mask = 1 | 2 | 4
	var own: Array[RID] = []
	for c in f.get_children():
		if c is CollisionObject3D:
			own.append(c.get_rid())
	q.exclude = own
	var others := [[_flat(m.pos), wide + 0.35]]
	for o in land.get_children():
		if o != f and o.get_script() == Folk and o.visible:
			others.append([_flat(o.position), wide + (0.6 if o.is_horse else 0.3)])
	var w := Ways.new()
	w.cell = 0.75 if f.is_horse else 0.5
	w.cost = cost.bind(f, q, others)
	w.climb = _climb.bind(BANK if f.is_horse else 1.3)
	return w

## 1 is open ground, more is worth going round, INF cannot be walked.
func cost(p: Vector2, f: Node3D, q: PhysicsShapeQueryParameters3D, others: Array) -> float:
	var deep: float = land.water_depth(p.x, p.y)
	var hard := 1.0
	if f.is_horse:
		if deep > KNEE:
			return INF
	elif f.wade:
		if deep > 1.25:
			return INF
	elif deep > 0.5:
		return INF
	elif deep > 0.1:
		hard = 8.0                        # dry feet, unless there is no other way
	q.transform = Transform3D(Basis(), Vector3(p.x, land.height(p.x, p.y) + 0.9, p.y))
	var ground: CollisionShape3D = m.solid.ground
	for hit: Dictionary in get_world_3d().direct_space_state.intersect_shape(q, 8):
		var b: Object = hit.collider
		if b is RigidBody3D:              # loose timber: go round it, or over it if you must
			if b != cargo and not drift.gripped(b):
				hard = maxf(hard, 6.0)
			continue
		if b == ground.get_parent() and ground.get_parent().shape_owner_get_owner(ground.get_parent().shape_find_owner(hit.shape)) == ground:
			continue
		if b.collision_layer == 4 or (b.has_meta("thing") and is_instance_valid(b.get_meta("thing")) and b.get_meta("thing").get_script() == Folk):
			continue                      # the bed under timber, and people, who are seen to below
		return INF
	for o: Array in others:
		if p.distance_to(o[0]) < o[1]:
			hard = maxf(hard, 8.0)
	return hard

func _climb(a: Vector2, b: Vector2, steep: float) -> bool:
	return absf(land.height(b.x, b.y) - land.height(a.x, a.y)) <= steep * a.distance_to(b) + 0.03

func _line(kind: String) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for l: Dictionary in land.layout.lines:
		if l.kind == kind:
			for p: Array in l.points:
				out.append(Vector2(p[0], p[1]))
			break
	return out

static func _nearest(line: Array[Vector2], p: Vector2) -> int:
	var best := 0
	for i in line.size():
		if p.distance_to(line[i]) < p.distance_to(line[best]):
			best = i
	return best

## How far off a way someone is.
static func _off(line: Array[Vector2], p: Vector2) -> float:
	var far := INF
	for i in line.size() - 1:
		far = minf(far, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])))
	return far

## The stretch of a way between the point nearest `a` and the point nearest `b`, without doubling back.
static func _along(line: Array[Vector2], a: Vector2, b: Vector2) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if line.is_empty():
		return out
	var i := _nearest(line, a)
	var j := _nearest(line, b)
	for k in absi(j - i) + 1:
		out.append(line[i + k * signi(j - i)])
	if out.size() > 1 and a.distance_to(out[1]) < out[0].distance_to(out[1]):
		out.pop_front()
	if out.size() > 1 and b.distance_to(out[-2]) < out[-1].distance_to(out[-2]):
		out.pop_back()
	return out

## The old way through the wood, its first point at the end that leaves the pack path.
func _old_way(horse_: bool) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var t := _thicket()
	if horse_ and t != null and t.has_method("route"):
		out.assign(Array(t.route()))
	if out.is_empty():
		out = _line("overgrown")
	var pack := _line("pack")
	if _off(pack, out[-1]) < _off(pack, out[0]):
		out.reverse()
	return out

## The places to go by from one end of the valley to another: the pack path, and the old way into the wood.
func journey(from: Vector2, to: Vector2, horse_ := false) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if from.distance_to(to) > 25.0:
		var old := _old_way(horse_)
		var pack := _line("pack")
		var wood := _at(WOOD)
		var in_wood := func(p: Vector2) -> bool: return p.distance_to(wood) < 28.0 or (_off(old, p) < 6.0 and _off(pack, p) > 6.0)
		var a := from
		var b := to
		var last: Array[Vector2] = []
		if in_wood.call(from):
			if in_wood.call(to):
				out.append_array(_along(old, from, to))
				out.append(to)
				return out
			out.append_array(_along(old, from, old[0]))
			a = old[0]
		if in_wood.call(to):
			last = _along(old, old[0], to)
			b = old[0]
		if a.distance_to(b) > 25.0:
			out.append_array(_along(pack, a, b))
		out.append_array(last)
	out.append(to)
	return out

# ---- the horse ----

func ask_bram() -> void:
	var bram: Node3D = place.bram
	bram.turn_to(m.pos)
	if rented and hauled > 0:
		bram.say("She’s yours till sundown. Lay them side by side, ends even, and she’ll take a bunch.")
	elif rented:
		bram.say("Tie on something worth her while, get those lads out, then shout for her to pull.")
	elif m.pockets.buy(HORSE_COST):
		rented = true
		bram.say("Eightpence, and Juno’s yours for the day. Big logs or a bound bunch. She’ll not be bothered for sticks.")
	else:
		bram.say("Eightpence the day for the horse. She eats whether she works or no.")

## Hired, she comes after you to whichever jam you settle at.
func _follow_you(dt: float) -> void:
	var h: Node3D = place.horse
	if bound_for >= 0 and not h.moving():
		if _flat(h.position).distance_to(_stand_at(bound_for)) < 6.0:
			_arrived(bound_for)
		else:                             # you stopped her on the way
			_arrived(-1)
			settle = -12.0
	var want: int = m.tale.jam
	if not rented or tied or pulling or want == (bound_for if bound_for >= 0 else yard):
		settle = minf(settle, 0.0)
		return
	settle += dt
	if settle < SETTLE:
		return
	if not _can_reach(want):
		if grumbled != want and _flat(place.bram.position).distance_to(_flat(m.pos)) < m.EARSHOT:
			grumbled = want
			_no_way()
		return
	travel(want)

func _no_way() -> void:
	place.bram.turn_to(m.pos)
	place.bram.say("She’ll not get up there. The old way’s grown right over. Cut it and she’ll come.", 6.0)

## Walk her to a jam, and Bram beside her.
func travel(i: int) -> void:
	var bram: Node3D = place.bram
	var h: Node3D = place.horse
	bound_for = i
	h.speed = 2.0
	bram.speed = 2.0
	var to := _stand_at(i)
	_send(h, journey(_flat(h.position), to, true))
	_send(bram, journey(_flat(bram.position), to + Vector2(_side(i) * 1.4, -1.3)))

func _arrived(i: int) -> void:
	if i >= 0:
		yard = i
	bound_for = -1
	settle = 0.0
	place.horse.speed = 1.1
	place.bram.speed = 1.7

## Tie on a log still in the jam (by id) or a loose body. The same again unties it.
func tie(id: String, body: RigidBody3D) -> void:
	var bram: Node3D = place.bram
	if pulling:
		return
	if tied:
		if id == in_jam and body == cargo:
			_untie()
		else:
			bram.say("One load at a time.")
		return
	var site: Object = _site(m.tale.jam)
	var log_: Dictionary = site.jam.find(id) if id else {}
	var kg: float = Haul.heft(log_.long, log_.r) if id else drift.kg(body)
	if not Haul.fit_for_horse(kg, 1 if id else body.get_meta("parts").size()):
		bram.say("Not that stick! Juno’s for the big ones, or a bunch bound together.")
	elif id and log_.brush:
		bram.say("It’s all fouled up. Cut the brush off it first or the rope will slip.")
	elif not rented:
		bram.say("And whose horse is pulling that? Eightpence the day.")
	else:
		var p: Vector3 = (log_.a + log_.b) * 0.5 if id else body.global_position
		var there := _near_jam(_flat(p))
		if not _can_reach(there):
			_no_way()
			return
		if (there != yard or bound_for >= 0) and _flat(p).distance_to(_flat(place.horse.position)) > 40.0:
			bram.say("Hold hard, she’s not come up yet.")
			return
		_arrived(there)
		tied = true
		in_jam = id
		cargo = body
		bram.say("That’s a good hitch. Now mind those lads.")
		var pile := _pile(yard)
		var side := _side(yard)
		var to := Vector2(pile.x - side * 4.6, _lane(yard))
		if p.z > pile.z + 9.4:
			var z := clampf(p.z if (p.x - land.cx(p.z)) * side < 7.0 else p.z - 6.0, pile.z + 13.4, pile.z + 27.4)
			to = Vector2(land.cx(z) + side * PATH, z)
		place.horse.go(to.x, to.y)
		bram.go(to.x + 1.4, to.y - 1.3)

func _untie() -> void:
	if grip:
		drift.let_go(grip.body)
	grip = {}
	tied = false
	pulling = false
	in_jam = ""
	cargo = null
	reach = 0.0
	up_next = false
	route.clear()

func _load_at() -> Vector3:
	if in_jam:
		var p: Dictionary = _site(yard).jam.find(in_jam)
		return (p.a + p.b) * 0.5
	return cargo.global_position

## The swingletree behind her.
func back() -> Vector3:
	var h: Node3D = place.horse
	return h.position + Vector3(sin(h.rotation.y), 0, cos(h.rotation.y)) * 1.1 + Vector3(0, 0.95, 0)

## The end of the load the rope is on: whichever is nearer to her.
func _knot() -> Vector3:
	if grip:
		return grip.body.to_global(grip.at)
	var ends: Array
	if in_jam:
		var p: Dictionary = _site(yard).jam.find(in_jam)
		ends = [p.a, p.b]
	else:
		var y: Vector3 = cargo.global_basis.y * (float(cargo.get_meta("half")) - drift.ARM)
		ends = [cargo.global_position - y, cargo.global_position + y]
	return ends[0] if ends[0].distance_to(back()) < ends[1].distance_to(back()) else ends[1]

func pull() -> void:
	var bram: Node3D = place.bram
	if pulling:
		return
	if not tied:
		bram.say("Pull what? There’s nothing tied.")
	elif lads.any(func(c: Dictionary) -> bool: return not c.gone and land.height(c.who.position.x, c.who.position.z) - land.fall(c.who.position.z) < -0.3):
		bram.say("Not with the lads down there! Call them clear.")
	else:
		pulling = true
		bram.say("Walk on, Juno!")

func halt() -> void:
	if pulling:
		pulling = false
		route.clear()
		place.bram.say("Whoa, Juno.")

func _horse(dt: float) -> void:
	if tied and (not is_instance_valid(cargo) if in_jam == "" else _site(yard).jam.find(in_jam).is_empty()):
		_untie()                  # you had it away yourself
	rope.visible = tied
	if not tied:
		return
	var h: Node3D = place.horse
	if pulling and not h.moving():
		if route.is_empty() and reach == 0.0:
			_set_out()
		elif route.is_empty():
			place.bram.say("That’s as far as she can fetch it.")
			_untie()
			return
		var to: Vector2 = route.pop_front()
		h.go(to.x, to.y)
		place.bram.go(to.x + 1.4, to.y - 1.3)
	elif not pulling:
		reach = 0.0
	if reach > 0.0:
		var site: Object = _site(yard)
		if in_jam:
			if _knot().distance_to(back()) > reach + 0.5:
				var out: Dictionary = site.take(in_jam, true)
				in_jam = ""
				cargo = out.body
				grip = drift.hold(cargo, back(), back, reach)
				m._follow(out)
		else:
			if not grip:
				grip = drift.hold(cargo, back(), back, reach)
			var ashore: bool = not drift.in_stream(cargo, m.RUNNING)
			if ashore:
				reach = move_toward(reach, TRACE, dt * 0.7)
			grip.reach = reach
			if ashore and up_next:
				up_next = false
				h.goal = Vector3.INF
				_up_the_path()
			if drift.slips(cargo):
				var was := cargo
				_untie()
				drift.slip(was)
				m.sound.knock.play()
				h.goal = Vector3.INF
				place.bram.say("There it goes! All anyhow, that was. Lay them side by side, ends even.")
				return
			if ashore and site.by_pile(cargo, 2.4):
				var was := cargo
				_untie()
				hauled += 1
				h.goal = Vector3.INF
				_lay_up(was, "bunch" if was.get_meta("bound") else "horse", yard)
				place.bram.say(["Good girl. That’s one less.", "There’s a girl. What’s next?", "Whoa, Juno. That’s it."][hauled % 3])
				return
	Shape.lay(rope, _knot(), back())

## A load on to the pile of the jam it was worked at.
func _lay_up(body: RigidBody3D, by: String, i: int) -> void:
	if _site(i) == _site(m.tale.jam):
		m.bring_in(body, by)
	else:
		for p: Dictionary in body.get_meta("parts"):
			if not m.how.has(p.id):
				m.how[p.id] = by
		_site(i).lay_up(body)

func _set_out() -> void:
	reach = maxf(TRACE, _knot().distance_to(back()))
	var p := _load_at()
	var side := _side(yard)
	if p.z <= _pile(yard).z + 9.4:
		route.assign([Vector2(_pile(yard).x + side * 16.0, _lane(yard))])
	elif (p.x - land.cx(p.z)) * side < 7.0:
		up_next = true
		route.assign([Vector2(place.horse.position.x + side * 18.0, place.horse.position.z)])
	else:
		_up_the_path()

func _up_the_path() -> void:
	route.clear()
	var side := _side(yard)
	var z: float = place.horse.position.z - 3.0
	while z > _lane(yard) + 2.0:
		route.append(Vector2(land.cx(z) + side * PATH, z))
		z -= 4.0
	route.append(Vector2(_pile(yard).x - side * 4.6, _lane(yard)))
	route.append(Vector2(_pile(yard).x + side * 16.0, _lane(yard)))

# ---- the lads ----

func ask_lad(i: int) -> void:
	var c := lads[i]
	var lad: Node3D = c.who
	lad.turn_to(m.pos)
	if c.gone:
		lad.say("Not today. Ask us in the morning.")
	elif c.paid:
		lad.say(["Shout us to work and I’ll cut what brush I can reach.", "Shout us to work and I’ll fetch the light ones."][i % 2])
	elif not c.asked:
		c.asked = true
		c.wait = 0.0
		lad.say(["Threepence the day, and I’ll cut your brush and carry what’s light.", "Threepence, same as him. I’ll not lift the great ones, mind."][i % 2])
	elif m.pockets.buy(LAD_COST):
		c.paid = true
		lad.say(["Done! Shout when you want me.", "Threepence! Shout, and I’ll set to."][i % 2])
	else:
		lad.say("Not without the threepence.")

func stand_clear(i: int) -> void:
	var c := lads[i]
	if c.gone:
		return
	_down_tools(i)
	c.who.wade = false
	var to := _clear(c.yard, i)
	c.who.go(to.x, to.y)

func to_work(i: int) -> void:
	var c := lads[i]
	if c.gone:
		return
	var here := _flat(c.who.position)
	if here.distance_to(_at(_near_jam(here))) < 40.0:
		c.yard = _near_jam(here)
	c.work = c.paid
	c.who.wade = not c.paid and not _running(c.yard)
	if c.who.wade:
		_prod(i)

## A shout that the far-off lads are to hear too: those you have paid come on to where you are.
func shout(words: String) -> bool:
	if words == "Come here!":
		for i in lads.size():
			var c := lads[i]
			if not c.paid or c.gone:
				continue
			c.yard = m.tale.jam
			var lad: Node3D = c.who
			if _flat(lad.position).distance_to(_flat(m.pos)) >= m.EARSHOT:
				_down_tools(i)
				lad.wade = false
				_send(lad, journey(_flat(lad.position), _clear(c.yard, i)))
	return false

func _prod(i: int) -> void:
	var lad: Node3D = lads[i].who
	lad.wade = true
	var to := _stream_spot(lads[i].yard, i)
	lad.go(to.x, to.y)

func _down_tools(i: int) -> void:
	var c := lads[i]
	if c.job == "home" and is_instance_valid(c.on):
		drift.let_go(c.on)
	c.merge({work = false, job = "", on = null, busy = 0.0}, true)
	c.who.speed = 2.1

## Out of the water once the stream runs; and unpaid, they will not stand about for ever.
func _waiting(i: int, dt: float) -> void:
	var c := lads[i]
	var lad: Node3D = c.who
	if c.gone:
		_going_home(i)
		return
	if lad.wade and _running(c.yard):
		lad.wade = false
		var to := _clear(c.yard, i)
		lad.go(to.x, to.y)
		lad.say(["She’s running! Out we come.", "That’s me out of it!"][i % 2])
	if c.paid or (m.parts.any(func(p: Node) -> bool: return p.name == "Manor") and not m.tale.has("work")):
		return                            # the manor is still talking: nobody has been asked yet
	c.wait += dt
	if c.wait > patience + i * 7.0:
		leave(i)

func leave(i: int) -> void:
	var c := lads[i]
	_down_tools(i)
	c.gone = true
	var lad: Node3D = c.who
	lad.wade = false
	lad.say(["I’ll not stand about wet for nothing. I’m off home.", "Mam’ll be wanting me. Ask us tomorrow."][i % 2], 5.0)
	_send(lad, _home_way(lad))

func _home_way(lad: Node3D) -> Array[Vector2]:
	var out := journey(_flat(lad.position), land.spot("crossing"))
	out.append_array(_along(_line("lane"), land.spot("crossing"), land.spot("village")))
	return out

## Once they are home, or far enough off not to be seen, that is the last of them till morning.
func _going_home(i: int) -> void:
	var c := lads[i]
	var lad: Node3D = c.who
	if c.away:
		return
	var village: Vector2 = land.spot("village")
	if _flat(lad.position).distance_to(_flat(m.pos)) > 70.0 or _flat(lad.position).distance_to(village) < 4.0:
		c.away = true
		lad.visible = false
		_put(lad, village + Vector2(i * 1.5, 0))
	elif not lad.moving():
		_send(lad, _home_way(lad))

## Is this log somewhere a lad can get at it for his jam?
func _fetchable(b: RigidBody3D, i: int) -> bool:
	var at := _at(i)
	return drift.kg(b) <= Haul.LIGHT and not b.get_meta("bound") and not drift.gripped(b) \
		and absf(b.global_position.z - at.y) < 24.0 and absf(b.global_position.x - at.x) < 30.0 \
		and not (_running(i) and land.water_depth(b.global_position.x, b.global_position.z) > 0.1)

## One lad sees to the brush first, the other to the light timber; a thicket at hand comes before either.
func _seek(i: int) -> void:
	var c := lads[i]
	var lad: Node3D = c.who
	c.on = null
	c.busy = 0.0
	lad.speed = 2.1
	var t := _thicket()
	if t != null and t.has_method("next"):
		var n: Node3D = t.next(lad.position)
		if n and _flat(n.global_position).distance_to(_flat(lad.position)) < 14.0:
			c.on = n
			c.job = "hack"
			lad.go(n.global_position.x, n.global_position.z)
			return
	var site: Object = _site(c.yard)
	var face := _at(c.yard).y + 1.7
	for what: String in (["cut", "fetch"] if i % 2 == 0 else ["fetch", "cut"]):
		var may: Array = []
		if what == "cut":
			for clumps: Array in site.brush.values():
				may.append_array(clumps.filter(func(n: Node3D) -> bool: return not (_running(c.yard) and land.water_depth(n.global_position.x, face) > 0.1)))
		else:
			may = drift.loose.filter(_fetchable.bind(c.yard))
		may = may.filter(func(n: Node3D) -> bool: return lads.all(func(o: Dictionary) -> bool: return not is_same(o.on, n)))
		var best := INF
		for n: Node3D in may:
			var d := n.global_position.distance_to(lad.position)
			if d < best:
				best = d
				c.on = n
		if c.on:
			c.job = what
			if what == "cut":
				lad.go(c.on.global_position.x, face)
			return
	_down_tools(i)
	lad.say("That’s all I can see to.")
	if _running(c.yard):
		var to := _clear(c.yard, i)
		lad.go(to.x, to.y)
	else:
		_prod(i)

func _labour(i: int, dt: float) -> void:
	var c := lads[i]
	var lad: Node3D = c.who
	if not is_instance_valid(c.on) or c.on.is_queued_for_deletion():
		_seek(i)
		return
	c.busy += dt
	var site: Object = _site(c.yard)
	match c.job:
		"cut":
			if lad.moving():
				c.busy = 0.0
			else:
				lad.turn_to(c.on.global_position)
				if c.busy > 4.0:
					m.sound.rustle.play()
					site.cut(c.on)
					c.on = null
		"hack":
			if lad.moving() and _flat(lad.position).distance_to(_flat(c.on.global_position)) > 1.6:
				c.busy = 0.0
			else:
				lad.goal = Vector3.INF
				lad.turn_to(c.on.global_position)
				if c.busy > 3.0:
					m.sound.rustle.play()
					c.busy = 0.0
					var t := _thicket()
					t.hack(c.on)
					if t.next(lad.position) != c.on:
						c.on = null
		"fetch":
			var y: Vector3 = c.on.global_basis.y * float(c.on.get_meta("half"))
			var ends := [c.on.global_position - y, c.on.global_position + y]
			var end: Vector3 = ends[0] if (ends[0].x - ends[1].x) * _side(c.yard) > 0.0 else ends[1]
			if drift.gripped(c.on):
				c.on = null
			elif Vector2(end.x - lad.position.x, end.z - lad.position.z).length() < 0.9:
				drift.hold(c.on, end, func() -> Vector3: return lad.position + Vector3(0, 0.75, 0) - Vector3(sin(lad.rotation.y), 0, cos(lad.rotation.y)) * 0.1 + Vector3(cos(lad.rotation.y), 0, -sin(lad.rotation.y)) * 0.35)
				c.job = "home"
				lad.speed = 1.4
				var pile := _pile(c.yard)
				lad.go(pile.x - _side(c.yard) * 2.6, pile.z - 2.4)
			elif c.busy > 0.7 or not lad.moving():
				c.busy = 0.0
				lad.go(end.x, end.z)
		"home":
			if site.by_pile(c.on, 2.4) or not lad.moving():
				var was: RigidBody3D = c.on
				drift.let_go(was)
				c.on = null
				if site.by_pile(was, 2.4):
					_lay_up(was, "hand", c.yard)
