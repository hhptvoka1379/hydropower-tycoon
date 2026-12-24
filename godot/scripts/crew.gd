extends Node3D
## Bram, Juno and the lads at work: who is paid, what is tied on, who is carrying what, and how each of them
## gets about without walking through things.
##
## Jams are counted from 0, as in `place.sites`. `lads` is the whole crew, each with a job of his own: `join` adds one.

const Shape := preload("res://scripts/shape.gd")
const Folk := preload("res://scripts/folk.gd")
const Haul := preload("res://logic/haul.gd")
const Ways := preload("res://logic/ways.gd")
const Days := preload("res://logic/days.gd")
const Name := preload("res://logic/name.gd")
const Juno := preload("res://logic/juno.gd")
const Talk := preload("res://logic/talk.gd")
const Words := preload("res://logic/words.gd")
const HORSE_COST := 8
const LAD_COST := 3
const TRACE := 3.2           # the shortest rope between her and the load
const PATH := 11.0           # she comes by the path from further down, this far from the stream on the pile's side
const PATIENCE := 210.0      # how long a lad stands about unpaid, in seconds. Trial number
const KNEE := 0.6            # the deepest water she will walk into
const BANK := 0.5            # and the steepest bank she will take, one in two
const WOOD := 1              # the jam that only Bram's old way leads to
const SETTLE := 8.0          # she sets off once you have been at another jam this long, in seconds. Trial number
const LOOK := 100            # how much ground anyone looks over in one frame, in cells
const FAR := 45.0            # sent further than this, anyone goes by the ways, not straight over
const CALL := 9.0            # how near Bram comes before he speaks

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
var bearing := false         # past the pile next, by the line the load comes in on
var hauled := 0
var yard := 0                # the jam she is working
var bound_for := -1          # the jam she is walking to
var settle := 0.0            # how long you have been somewhere she is not
var again := 0.0             # when Bram may next be sent somewhere by himself
var led_up := false          # the thicket's part had the two of them until just now
var grumbled := -1           # the jam Bram has said she cannot get to
var lads: Array[Dictionary] = []
var patience := PATIENCE
var trod := {}               # everyone's way: instance id -> {queue, path, fed, held, want, stuck, balks, look, at, was, thin, t}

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
	_recall.call_deferred()               # when far.gd has put everyone back where they stood

## Another pair of hands. Over the hill nobody is hired: whoever is there came to help.
func join(who: Node3D) -> void:
	lads.append({who = who, paid = land.beyond, asked = false, work = false, job = "", on = null, busy = 0.0, yard = 0, gone = false, away = false, wait = 0.0, out = -1, cannot = [], mowed = false})

## You are off over the hill: how things stand here, for when you come back. far.gd keeps the rest.
func _exit_tree() -> void:
	if m.tale.beyond != land.beyond:
		m.tale.kept.get_or_add("crew", {})[land.source] = {day = m.tale.day, here = place.here, yard = yard,
			lads = lads.map(func(c: Dictionary) -> Dictionary: return {gone = c.gone, away = c.away, wait = c.wait, yard = c.yard, out = c.out})}

func _recall() -> void:
	var k: Dictionary = m.tale.kept.get("crew", {}).get(land.source, {})
	if k.is_empty():
		return
	yard = k.yard
	if k.day != m.tale.day:
		rented = rented and land.beyond       # home on another day: she is to be asked for again
		_morning(k.here, m.tale.day)
		return
	for i in mini(lads.size(), k.lads.size()):
		lads[i].merge(k.lads[i], true)
		lads[i].who.visible = not lads[i].away

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	var led := _led()
	for f in land.get_children():
		if f.get_script() == Folk and not (led and f in [place.horse, place.bram]):
			_walk(f, dt)
			_way_of(f).was = f.position
	_horse(dt)
	_follow_you(dt)
	for i in lads.size():
		_waiting(i, dt)
		if lads[i].work:
			_labour(i, dt)

## Bram is bringing her along the old way he has just been given back: that is the thicket's business.
func _led() -> bool:
	var t := _thicket()
	return t != null and "bringing" in t and t.bringing

## The sun is down: whoever was hired for the day goes home. By morning they are at the jam in hand, to be asked;
## the horse only where she can get to.
func day_over() -> void:
	if rented and not pulling and (not land.beyond or Juno.done(m.tale)):      # over the hill she stays until the river runs
		rented = false
		_untie()
		place.bram.say("That’s her day done." if Juno.done(m.tale) else "That’s her day done. %s again, if you want her tomorrow." % Talk.pence(Name.of(m.tale).price(Days.horse_cost(m.tale.day + 1), "bram")))
	var at: int = place.here
	var hers := at if _can_reach(at) else 0
	if not pulling and not _led() and not Juno.done(m.tale) and (yard != hers or bound_for >= 0):
		var h := _stand_at(hers)
		_put(place.horse, h)
		_put(place.bram, h + Vector2(_side(hers) * 1.3, 1.7))
		_arrived(hers)
	grumbled = -1
	_morning(at, m.tale.day + 1)

func _morning(at: int, day: int) -> void:
	var hay: bool = Days.hay(day) and not land.beyond              # they are wanted in the meadow by the first jam: cottage.gd sees to that
	for i in lads.size():
		var c := lads[i]
		c.paid = land.beyond
		c.asked = false
		_down_tools(i)
		c.gone = false
		c.away = false
		c.wait = 0.0
		c.yard = 0 if hay else at
		c.out = -1
		c.cannot = []
		var lad: Node3D = c.who
		lad.visible = true
		if hay:
			lad.wade = false
			if not _mowing(lad):
				_put(lad, _clear(0, i))
			continue
		lad.wade = not c.paid and not _running(at)
		_put(lad, _stream_spot(at, i) if lad.wade else _clear(at, i))

func _put(f: Node3D, p: Vector2) -> void:
	f.goal = Vector3.INF
	f.position = Vector3(p.x, land.height(p.x, p.y), p.y)

# ---- which jam ----

static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

func _site(i: int) -> Node3D:
	return place.sites[i]

func _at(i: int) -> Vector2:
	return _site(i).at

func _near_jam(p: Vector2) -> int:
	return place.site_near(Vector3(p.x, 0, p.y)).i

func _pile(i: int) -> Vector3:
	return _site(i).pile_at

## Which side of the stream its pile is on: 1 is east, as at the first.
func _side(i: int) -> float:
	var p := _pile(i)
	return -1.0 if p.x < land.cx(p.z) else 1.0

## She pulls straight up from the jam along this line, past the pile.
func _lane(i: int) -> float:
	return _pile(i).z - _site(i).pile.wide - 2.1

func _stand_at(i: int) -> Vector2:
	return land.spot("horse") if i == 0 else Vector2(_pile(i).x - _side(i) * 3.0, _pile(i).z - 4.1)

func _clear(i: int, lad: int) -> Vector2:
	return Vector2(_pile(i).x - _side(i) * (6.8 - (lad % 2) * 0.6), _pile(i).z + 6.6 + lad)

func _stream_spot(i: int, lad: int) -> Vector2:
	return _at(i) + [Vector2(-1.7, 3.5), Vector2(1.1, 4.0), Vector2(-3.2, 4.2), Vector2(2.8, 3.4)][lad % 4]

func _running(i: int) -> bool:
	return _site(i).opened or _site(i).jam.open()

func _part(name_: String) -> Node:
	for p: Node in m.parts:
		if p.name == name_:
			return p
	return null

func _thicket() -> Node:
	return _part("Thicket")

## Cottage.gd has him in the hay.
func _mowing(who: Node3D) -> bool:
	var c := _part("Cottage")
	return c != null and "mowing" in c and c.mowing.has(who)

## The neighbours have him at their gathering.
func _bram_called_away() -> bool:
	var p := _part("Manor")
	return p != null and "was_at" in p and p.was_at.has("bram")

func _can_reach(i: int) -> bool:
	var t := _thicket()
	return i != WOOD or m.tale.beyond or (t != null and t.has_method("open") and t.open())

# ---- getting about ----

## Whoever is told to go somewhere, by any part of the game, is given the way there a point at a time.
func _walk(f: Node3D, dt: float) -> void:
	var w := _way_of(f)
	var more: bool = not w.path.is_empty() or not w.queue.is_empty()
	if f.goal != Vector3.INF and f.goal != w.fed and w.fed != Vector3.INF and _flat(f.goal).distance_to(w.want) < 0.5 \
			and (more or w.look or _flat(f.position).distance_to(_flat(w.fed)) > 0.15):
		f.goal = w.fed                    # told again to go where he is going already
	if more and not w.look and w.fed != Vector3.INF and f.goal in [w.fed, Vector3.INF] and _flat(f.position).distance_to(_flat(w.fed)) < 0.15:
		if w.path.is_empty():             # there: on to the next without stopping
			_leg(f, w)
		else:
			_feed(f, w)
		return
	if f.goal != w.fed:                   # sent somewhere new, or stopped
		w.look = null
		if f.goal == Vector3.INF:             # stopped, but he may be told to go on
			if not w.path.is_empty():
				w.queue.push_front(w.path[-1])
			w.path = PackedVector2Array()
			w.held = w.fed
			w.fed = Vector3.INF
			return
		w.path = PackedVector2Array()
		w.fed = f.goal
		if f.goal == w.held:
			w.queue.push_front(_flat(f.goal))
			w.balks = 0
			_leg(f, w)
		else:
			w.queue.clear()
			w.want = _flat(f.goal)
			if f.position.distance_to(w.was) < 0.3:
				f.position = w.was            # the step he took before he had looked
			if _flat(f.position).distance_to(_flat(f.goal)) > FAR:
				w.queue.assign(journey(_flat(f.position), _flat(f.goal), f.is_horse))
			else:
				w.queue.append(_flat(f.goal))
			w.balks = 0
			_leg(f, w)
		return
	if f.goal == Vector3.INF:
		return
	if w.look:
		_looking(f, w)
		return
	var here := _flat(f.position)
	var next := _flat(f.goal)
	w.t += dt
	if w.t > 0.8:                         # something may have got in the way since
		w.t = 0.0
		if not _ways(f, w.thin).straight(here, here.move_toward(next, 1.5)):
			w.queue.push_front(w.path[-1] if not w.path.is_empty() else next)
			w.path = PackedVector2Array()
			_leg(f, w)

func _way_of(f: Node3D) -> Dictionary:
	var k := f.get_instance_id()
	if not trod.has(k):
		var none: Array[Vector2] = []
		trod[k] = {queue = none, path = PackedVector2Array(), fed = Vector3.INF, held = Vector3.INF, want = Vector2.INF, stuck = [], balks = 0, look = null, at = Vector3.ZERO, was = f.position, thin = false, t = 0.0}
	return trod[k]

## Send someone by way of these places.
func _send(f: Node3D, by: Array[Vector2]) -> void:
	var w := _way_of(f)
	w.queue.assign(by)
	w.want = by[-1]
	w.path = PackedVector2Array()
	w.stuck = []
	w.balks = 0
	_leg(f, w)

## Look for the way to the next place there is to go by: a little of it now, the rest in the moments that follow.
func _leg(f: Node3D, w: Dictionary) -> void:
	w.look = null
	var here := _flat(f.position)
	while not w.queue.is_empty():
		var to: Vector2 = w.queue.pop_front()
		if here.distance_to(to) < 0.15 or (w.stuck and w.stuck[0].distance_to(to) < 0.5 and w.stuck[1].distance_to(here) < 0.2 and m.played - w.stuck[2] < 2.0):
			continue                      # there, or asked a moment ago: no need to look again
		w.thin = false
		_look(f, w, to)
		return
	f.goal = Vector3.INF
	w.fed = Vector3.INF

func _look(f: Node3D, w: Dictionary, to: Vector2) -> void:
	w.look = _ways(f, w.thin)
	w.look.begin(_flat(f.position), to)
	w.at = f.position
	f.go(to.x, to.y)
	w.fed = f.goal
	_looking(f, w)

func _looking(f: Node3D, w: Dictionary) -> void:
	f.position = w.at                     # he stands while he thinks
	if not w.look.look(LOOK):
		return
	var path: PackedVector2Array = w.look.path
	var here: Vector2 = w.look.a
	var to: Vector2 = w.look.b
	w.look = null
	if not w.thin and (path.is_empty() or (here.distance_to(to) < 12.0 and path[-1].distance_to(to) > 1.0)):
		w.thin = true                     # pick a way through where it is close, then
		_look(f, w, to)
	elif path.is_empty() or (path.size() == 1 and path[0].distance_to(here) < 0.15):
		w.stuck = [to, here, m.played]
		w.balks += 1
		if w.balks > 2:
			w.queue.clear()
		_leg(f, w)
	else:
		w.balks = 0
		if path[-1].distance_to(to) > 1.0 and path[-1].distance_to(to) < here.distance_to(to) - 2.0:
			w.queue.push_front(to)        # some of the way: look again from there
		w.path = path
		_feed(f, w)

func _feed(f: Node3D, w: Dictionary) -> void:
	var p: Vector2 = w.path[0]
	w.path.remove_at(0)
	f.go(p.x, p.y)
	w.fed = f.goal

## How `f` sees the ground just now. `thin` is somebody picking a way through where it is close.
func _ways(f: Node3D, thin := false) -> RefCounted:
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
	w.cell = (0.4 if thin else 0.75) if f.is_horse else (0.25 if thin else 0.5)
	var wet: bool = f.wade or land.water_depth(f.position.x, f.position.z) > 0.05      # his feet are wet already: straight out
	w.cost = cost.bind(f, wet, q, others)
	w.rise = func(p: Vector2) -> float: return land.height(p.x, p.y)
	w.steep = BANK if f.is_horse else 1.3
	return w

## 1 is open ground, more is worth going round, INF cannot be walked.
func cost(p: Vector2, f: Node3D, wet: bool, q: PhysicsShapeQueryParameters3D, others: Array) -> float:
	var deep: float = land.water_depth(p.x, p.y)
	var hard := 1.0
	if f.is_horse:
		if deep > KNEE:
			return INF
	elif wet:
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

## A way as it is trodden, a point every few metres.
func _line(kind: String) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for l: Dictionary in land.layout.lines:
		if l.kind == kind:
			var all: PackedVector2Array = land.curve(l.points)
			for p in all:
				if out.is_empty() or p.distance_to(out[-1]) > 5.0:
					out.append(p)
			out.append(all[-1])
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
	if from.distance_to(to) > 25.0 and not land.beyond:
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
		return
	if rented:
		bram.say("Tie on something worth her while, get those lads out, then shout for her to pull.")
		return
	var stand: int = Name.of(m.tale).to("bram")
	var price: int = Name.of(m.tale).price(HORSE_COST, "bram")
	if m.pockets.buy(price):
		rented = true
		bram.say(Words.HORSE.hire[stand + 1] % Talk.pence(price))
	else:
		bram.say(Words.HORSE.dear[stand + 1] % Talk.pence(price))

## Hired, she comes after you to whichever jam you settle at.
func _follow_you(dt: float) -> void:
	var h: Node3D = place.horse
	if _led():
		led_up = true
		if bound_for >= 0:
			_arrived(-1)
		return
	if _bram_called_away():                   # she waits where she is
		if bound_for >= 0:
			h.goal = Vector3.INF
			_arrived(-1)
		return
	if led_up:                                # from where he left her, off the way and to her place
		led_up = false
		travel(_near_jam(_flat(h.position)))
	if bound_for >= 0 and not h.moving():
		if _flat(h.position).distance_to(_stand_at(bound_for)) < 6.0:
			_arrived(bound_for)
		else:                             # you stopped her on the way
			_arrived(-1)
			settle = -12.0
	var want: int = place.here
	if not rented or tied or pulling or want == (bound_for if bound_for >= 0 else yard):
		settle = minf(settle, 0.0)
		if not tied and bound_for < 0 and _flat(place.bram.position).distance_to(_flat(h.position)) > 12.0:
			_bram_to(_flat(h.position) + Vector2(1.4, -1.3))
		return
	settle += dt
	if settle < SETTLE:
		return
	if not _can_reach(want):
		if grumbled == want:
			_bram_to(_flat(h.position) + Vector2(1.4, -1.3))
		elif _flat(place.bram.position).distance_to(_flat(m.pos)) < CALL:
			grumbled = want
			again = m.played + 7.0
			place.bram.goal = Vector3.INF
			_no_way()
		else:                                 # he comes up by himself to tell you
			_bram_to(_flat(m.pos))
		return
	travel(want)

func _bram_to(p: Vector2) -> void:
	var bram: Node3D = place.bram
	if m.played > again and not bram.moving() and _flat(bram.position).distance_to(p) > 2.0:
		again = m.played + 5.0
		_send(bram, journey(_flat(bram.position), p))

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
	if Juno.done(m.tale) and not tied:         # she has pulled her last
		bram.say(Talk.of(m.tale).remark("bram", m.tale))
		return
	if tied:
		if id == in_jam and body == cargo:
			_untie()
		else:
			bram.say("One load at a time.")
		return
	var log_: Dictionary = place.site_of(id).jam.find(id) if id else {}
	var kg: float = Haul.heft(log_.long, log_.r) if id else drift.kg(body)
	if not Haul.fit_for_horse(kg, 1 if id else body.get_meta("parts").size()):
		bram.say("Not that stick! Juno’s for the big ones, or a bunch bound together.")
	elif id and log_.brush:
		bram.say("It’s all fouled up. Cut the brush off it first or the rope will slip.")
	elif not rented:
		bram.say("And whose horse is pulling that? %s the day." % Talk.pence(Name.of(m.tale).price(HORSE_COST, "bram")))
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
		m.sounds.at("rope", p)
		bram.say("That’s a good hitch. Now mind those lads.")
		var pile := _pile(yard)
		var side := _side(yard)
		var to := Vector2(pile.x - side * 4.6, _lane(yard))
		if p.z > pile.z + 9.4:
			var z := clampf(p.z if (p.x - land.cx(p.z)) * side < 7.0 + land.extra else p.z - 6.0, pile.z + 13.4, pile.z + 27.4)
			to = Vector2(land.cx(z) + side * (PATH + land.extra), z)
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
	bearing = false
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
	elif lads.any(func(c: Dictionary) -> bool: return not c.gone and _near_jam(_flat(c.who.position)) == yard and land.height(c.who.position.x, c.who.position.z) - land.fall(c.who.position.z) < -0.3):
		bram.say("Not with the lads down there! Call them clear.")
	else:
		pulling = true
		m.sounds.at("rope", _knot(), 0.85)
		bram.say("Walk on, Juno!")

func halt() -> void:
	if pulling:
		pulling = false
		bearing = false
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
		elif route.is_empty() and bearing:
			_bear_round()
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
		var site: Node3D = _site(yard)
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
				m.sounds.at("timber", was.global_position)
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
	if i == place.here:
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
		_past_the_pile()
	elif (p.x - land.cx(p.z)) * side < 7.0 + land.extra:
		up_next = true
		route.assign([Vector2(place.horse.position.x + side * 18.0, place.horse.position.z)])
	else:
		_up_the_path()

func _up_the_path() -> void:
	route.clear()
	var side := _side(yard)
	var z: float = place.horse.position.z - 3.0
	while z > _lane(yard) + 2.0:
		route.append(Vector2(land.cx(z) + side * (PATH + land.extra), z))
		z -= 4.0
	route.append(Vector2(_pile(yard).x - side * 4.6, _lane(yard)))
	_past_the_pile()

## On until the load is nearly at the pile, however long the rope.
func _past_the_pile() -> void:
	route.append(Vector2(_pile(yard).x + _side(yard) * maxf(5.0, reach - 9.0), _lane(yard)))
	bearing = true

## Then past it. A load that has come in askew she brings across, by bearing round behind the pile.
func _bear_round() -> void:
	bearing = false
	var over: float = _lane(yard) - _load_at().z
	route.append(Vector2(_pile(yard).x + _side(yard) * maxf(16.0, reach + 8.0), _pile(yard).z + minf(over * 1.5, 9.0) if over > 0.5 else _lane(yard)))

# ---- the lads ----

func ask_lad(i: int) -> void:
	var c := lads[i]
	var lad: Node3D = c.who
	lad.turn_to(m.pos)
	var who: String = ["will", "dick"][i % 2]
	var stand: int = Name.of(m.tale).to(who)
	var price: int = Name.of(m.tale).price(LAD_COST, who)
	if c.gone:
		lad.say("Not today. Ask us in the morning.")
	elif c.paid:
		lad.say(["Shout us to work and I’ll cut what brush I can reach.", "Shout us to work and I’ll fetch the light ones."][i % 2])
	elif not c.asked:
		c.asked = true
		c.wait = 0.0
		lad.say(Words.LADS.ask[stand + 1][i % 2] % Talk.pence(price))
	elif m.pockets.buy(price):
		c.paid = true
		lad.say(Words.LADS.hired[i % 2].replace("%s", Talk.pence(price)))
	else:
		lad.say(Words.LADS.short % Talk.pence(price, true))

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
	c.cannot = []
	c.who.wade = not c.paid and not _running(c.yard)
	if c.who.wade:
		_prod(i)

## A shout that the far-off lads are to hear too: those you have paid come on to where you are.
func shout(words: String) -> bool:
	for i in range(2, lads.size()):       # main.gd calls the two lads; whoever else has come hears it too
		var f: Node3D = lads[i].who
		if _flat(f.position).distance_to(_flat(m.pos)) >= m.EARSHOT:
			continue
		if words == "To work!" and not pulling:
			to_work(i)
		elif words in ["Stand clear!", "Come here!", "Hold!"]:
			stand_clear(i)
	if words == "Come here!":
		for i in lads.size():
			var c := lads[i]
			if not c.paid or c.gone:
				continue
			c.yard = place.here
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
	if _mowing(lad):
		if not c.mowed:
			_down_tools(i)
			c.merge({mowed = true, gone = false, away = false}, true)
			lad.visible = true
		return
	if c.mowed:                           # the hay is in: to the jam in hand, not to where he stood four days ago
		c.mowed = false
		lad.speed = 2.1
		lad.wade = not c.paid and not _running(c.yard)
		var to := _stream_spot(c.yard, i) if lad.wade else _clear(c.yard, i)
		_send(lad, journey(_flat(lad.position), to))
	if c.gone:
		_going_home(i)
		return
	if _running(c.yard) and c.out != c.yard:
		c.out = c.yard
		if lad.wade or (c.job != "home" and land.water_depth(lad.position.x, lad.position.z) > 0.3):
			stand_clear(i)
			lad.say(["She’s running! Out we come.", "That’s me out of it!"][i % 2])
	if c.paid or (m.parts.any(func(p: Node) -> bool: return p.name == "Manor") and not m.tale.has("work")):
		return                            # the manor is still talking: nobody has been asked yet
	c.wait += dt
	if c.wait > patience + i * 7.0:
		leave(i)

func leave(i: int, words := "") -> void:
	var c := lads[i]
	_down_tools(i)
	c.gone = true
	var lad: Node3D = c.who
	lad.wade = false
	lad.say(words if words != "" else ["I’ll not stand about wet for nothing. I’m off home.", "Mam’ll be wanting me. Ask us tomorrow."][i % 2], 5.0)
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
	var far := _flat(lad.position).distance_to(_flat(m.pos))
	if far > 120.0 or (far > 50.0 and not m.cam.is_position_in_frustum(lad.position + Vector3(0, 1, 0))) or _flat(lad.position).distance_to(village) < 4.0:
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

## The next clump to cut on the old way, by him or by you.
func _overgrown(lad: Node3D, cannot: Array) -> Node3D:
	var t := _thicket()
	if t == null or not t.has_method("next") or not t.has_method("hack"):
		return null
	for from: Vector3 in [lad.position, m.pos]:
		var n: Node3D = t.next(from)
		if n and n not in cannot and _flat(n.global_position).distance_to(_flat(lad.position)) < m.EARSHOT:
			return n
	return null

## Not where he can get at it: he sees to something else.
func _leave_it(c: Dictionary) -> void:
	c.cannot.append(c.on)
	c.on = null

## One lad sees to the brush first, the other to the light timber; a thicket at hand comes before either.
func _seek(i: int) -> void:
	var c := lads[i]
	var lad: Node3D = c.who
	c.on = null
	c.busy = 0.0
	lad.speed = 2.1
	var n := _overgrown(lad, c.cannot)
	if n:
		c.on = n
		c.job = "hack"
		var to := _flat(n.global_position)
		to += (to - _flat(lad.position)).normalized().orthogonal() * [-0.7, 0.7][i % 2]      # room for two to swing
		lad.go(to.x, to.y)
		return
	if _flat(lad.position).distance_to(_at(c.yard)) > 45.0:
		_down_tools(i)
		lad.say("That’s all I can see to.")
		return
	var site: Node3D = _site(c.yard)
	var face := _at(c.yard).y + 1.7
	for what: String in (["cut", "fetch"] if i % 2 == 0 else ["fetch", "cut"]):
		var may: Array = []
		if what == "cut":
			for clumps: Array in site.brush.values():
				may.append_array(clumps.filter(func(n: Node3D) -> bool: return not (_running(c.yard) and land.water_depth(n.global_position.x, face) > 0.1)))
		else:
			may = drift.loose.filter(_fetchable.bind(c.yard))
		may = may.filter(func(n: Node3D) -> bool: return n not in c.cannot and lads.all(func(o: Dictionary) -> bool: return not is_same(o.on, n)))
		var best := INF
		for o: Node3D in may:
			var d := o.global_position.distance_to(lad.position)
			if d < best:
				best = d
				c.on = o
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
	var site: Node3D = _site(c.yard)
	var off := _flat(lad.position).distance_to(_flat(c.on.global_position))
	match c.job:
		"cut":
			if lad.moving():
				c.busy = 0.0
			elif off > 3.5:
				_leave_it(c)
			else:
				lad.turn_to(c.on.global_position)
				if c.busy > 4.0:
					m.sounds.at("chop", c.on.global_position)
					site.cut(c.on)
					c.on = null
		"hack":
			if lad.moving() and off > 1.6:
				c.busy = 0.0
			elif off > 2.6:
				_leave_it(c)
			else:
				lad.goal = Vector3.INF
				lad.turn_to(c.on.global_position)
				if c.busy > 3.0:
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
				lad.go(pile.x - _side(c.yard) * 2.6, pile.z - site.pile.wide - 0.7)
			elif c.busy > 40.0 or (c.busy > 1.0 and not lad.moving()):
				_leave_it(c)
			elif fmod(c.busy, 0.7) < dt:      # it may still be on the move
				lad.go(end.x, end.z)
		"home":
			if site.by_pile(c.on, 2.4) or not lad.moving():
				var was: RigidBody3D = c.on
				drift.let_go(was)
				c.on = null
				if site.by_pile(was, 2.4):
					_lay_up(was, "hand", c.yard)
				else:
					c.cannot.append(was)
