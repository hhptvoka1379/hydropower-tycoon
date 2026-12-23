extends Node3D
## Bram, Juno and the lads at work: who is paid, what is tied on, and who is carrying what.

const Shape := preload("res://scripts/shape.gd")
const Haul := preload("res://logic/haul.gd")
const HORSE_COST := 8
const LAD_COST := 3
const TRACE := 3.2           # the shortest rope between her and the load
const LANE := -1.2           # she pulls straight up from the jam along this line, past the pile
const PATH := 11.0           # and comes by the path from further down, this far east of the stream
const CLEAR := [Vector2(9.2, 9.2), Vector2(9.8, 10.2)]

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
var lads := [{}, {}]         # paid, asked, work, job, on, busy

func _ready() -> void:
	m = get_parent()
	place = m.place
	drift = m.drift
	land = m.land
	rope = Shape.put(self, Shape.tube(0.022, 0.022, 1.0, 5), Color(0.62, 0.51, 0.33))
	rope.visible = false
	for c: Dictionary in lads:
		c.merge({paid = false, asked = false, work = false, job = "", on = null, busy = 0.0})

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	_horse(dt)
	for i in lads.size():
		if lads[i].work:
			_labour(i, dt)

## The sun is down: whoever was hired for the day goes home.
func day_over() -> void:
	if rented and not pulling:
		rented = false
		_untie()
		place.bram.say("That’s her day done. Eightpence again, if you want her tomorrow.")
	for i in lads.size():
		lads[i].paid = false
		lads[i].asked = false
		_down_tools(i)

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
	var log_: Dictionary = place.jam.find(id) if id else {}
	var kg: float = Haul.heft(log_.long, log_.r) if id else drift.kg(body)
	if not Haul.fit_for_horse(kg, 1 if id else body.get_meta("parts").size()):
		bram.say("Not that stick! Juno’s for the big ones, or a bunch bound together.")
	elif id and log_.brush:
		bram.say("It’s all fouled up. Cut the brush off it first or the rope will slip.")
	elif not rented:
		bram.say("And whose horse is pulling that? Eightpence the day.")
	else:
		tied = true
		in_jam = id
		cargo = body
		bram.say("That’s a good hitch. Now mind those lads.")
		var p := _load_at()
		var far := p.z > 12.0
		var to := Vector2(11.4, LANE)
		if far:
			var z := clampf(p.z if p.x < land.cx(p.z) + 7.0 else p.z - 6.0, 16.0, 30.0)
			to = Vector2(land.cx(z) + PATH, z)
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
		var p: Dictionary = place.jam.find(in_jam)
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
		var p: Dictionary = place.jam.find(in_jam)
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
	elif place.lads.any(func(l: Node3D) -> bool: return land.height(l.position.x, l.position.z) < -0.3):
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
	if tied and (not is_instance_valid(cargo) if in_jam == "" else place.jam.find(in_jam).is_empty()):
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
		if in_jam:
			if _knot().distance_to(back()) > reach + 0.5:
				var out: Dictionary = place.take(in_jam, true)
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
			if ashore and place.by_pile(cargo, 2.4):
				var was := cargo
				_untie()
				hauled += 1
				h.goal = Vector3.INF
				m.bring_in(was, "bunch" if was.get_meta("bound") else "horse")
				place.bram.say(["Good girl. That’s one less.", "There’s a girl. What’s next?", "Whoa, Juno. That’s it."][hauled % 3])
				return
	Shape.lay(rope, _knot(), back())

func _set_out() -> void:
	reach = maxf(TRACE, _knot().distance_to(back()))
	var p := _load_at()
	if p.z <= 12.0:
		route.assign([Vector2(32.0, LANE)])
	elif p.x < land.cx(p.z) + 7.0:
		up_next = true
		route.assign([Vector2(place.horse.position.x + 18.0, place.horse.position.z)])
	else:
		_up_the_path()

func _up_the_path() -> void:
	route.clear()
	var z: float = place.horse.position.z - 3.0
	while z > LANE + 2.0:
		route.append(Vector2(land.cx(z) + PATH, z))
		z -= 4.0
	route.append(Vector2(11.4, LANE))
	route.append(Vector2(32.0, LANE))

# ---- the lads ----

func ask_lad(i: int) -> void:
	var lad: Node3D = place.lads[i]
	var c: Dictionary = lads[i]
	lad.turn_to(m.pos)
	if c.paid:
		lad.say(["Shout us to work and I’ll cut what brush I can reach.", "Shout us to work and I’ll fetch the light ones."][i])
	elif not c.asked:
		c.asked = true
		lad.say(["Threepence the day, and I’ll cut your brush and carry what’s light.", "Threepence, same as him. I’ll not lift the great ones, mind."][i])
	elif m.pockets.buy(LAD_COST):
		c.paid = true
		lad.say(["Done! Shout when you want me.", "Threepence! Shout, and I’ll set to."][i])
	else:
		lad.say("Not without the threepence.")

func stand_clear(i: int) -> void:
	_down_tools(i)
	place.lads[i].wade = false
	place.lads[i].go(CLEAR[i].x, CLEAR[i].y)

func to_work(i: int) -> void:
	var lad: Node3D = place.lads[i]
	lads[i].work = lads[i].paid
	lad.wade = not lads[i].paid
	if lad.wade:
		_prod(i)

func _prod(i: int) -> void:
	place.lads[i].wade = true
	place.lads[i].go([-1.7, 1.1][i], [1.5, 2.0][i])

func _down_tools(i: int) -> void:
	var c: Dictionary = lads[i]
	if c.job == "home" and is_instance_valid(c.on):
		drift.let_go(c.on)
	c.merge({work = false, job = "", on = null, busy = 0.0}, true)
	place.lads[i].speed = 2.1

## One lad sees to the brush first, the other to the light timber.
func _seek(i: int) -> void:
	var c: Dictionary = lads[i]
	var lad: Node3D = place.lads[i]
	c.on = null
	lad.speed = 2.1
	for what: String in (["cut", "fetch"] if i == 0 else ["fetch", "cut"]):
		var may: Array = place.brush.values().reduce(func(a: Array, b: Array) -> Array: return a + b, []) if what == "cut" else drift.loose.filter(func(b: RigidBody3D) -> bool:
			return drift.kg(b) <= Haul.LIGHT and not b.get_meta("bound") and not drift.gripped(b) and b.global_position.z < 22.0)
		may = may.filter(func(n: Node3D) -> bool: return lads.all(func(o: Dictionary) -> bool: return not is_same(o.on, n)))
		var best := INF
		for n: Node3D in may:
			var d := n.global_position.distance_to(lad.position)
			if d < best:
				best = d
				c.on = n
		if c.on:
			c.job = what
			c.busy = 0.0
			if what == "cut":
				lad.go(c.on.global_position.x, land.layout.jam[1] + 1.7)
			return
	_down_tools(i)
	lad.say("That’s all I can see to.")
	if place.jam.open():
		lad.go(CLEAR[i].x, CLEAR[i].y)
	else:
		_prod(i)

func _labour(i: int, dt: float) -> void:
	var c: Dictionary = lads[i]
	var lad: Node3D = place.lads[i]
	if not is_instance_valid(c.on) or c.on.is_queued_for_deletion():
		_seek(i)
		return
	c.busy += dt
	match c.job:
		"cut":
			if lad.moving():
				c.busy = 0.0
			else:
				lad.turn_to(c.on.global_position)
				if c.busy > 4.0:
					m.sound.rustle.play()
					place.cut(c.on)
					c.on = null
		"fetch":
			var y: Vector3 = c.on.global_basis.y * float(c.on.get_meta("half"))
			var ends := [c.on.global_position - y, c.on.global_position + y]
			var end: Vector3 = ends[0] if ends[0].x > ends[1].x else ends[1]
			if drift.gripped(c.on):
				c.on = null
			elif Vector2(end.x - lad.position.x, end.z - lad.position.z).length() < 0.9:
				drift.hold(c.on, end, func() -> Vector3: return lad.position + Vector3(0, 0.75, 0) - Vector3(sin(lad.rotation.y), 0, cos(lad.rotation.y)) * 0.1 + Vector3(cos(lad.rotation.y), 0, -sin(lad.rotation.y)) * 0.35)
				c.job = "home"
				lad.speed = 1.4
				lad.go(place.pile_at.x - 2.6, place.pile_at.z - 2.4)
			elif c.busy > 0.7 or not lad.moving():
				c.busy = 0.0
				lad.go(end.x, end.z)
		"home":
			if place.by_pile(c.on, 2.4) or not lad.moving():
				var was: RigidBody3D = c.on
				drift.let_go(was)
				c.on = null
				if place.by_pile(was, 2.4):
					m.bring_in(was, "hand")
