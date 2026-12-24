extends Node3D
## The valley over the hill: the gate, the lane there and back, what you keep on the way, and what stands
## over there. The valley itself is far.json, read by land.gd like the first one.
##
## Crossing builds the world afresh from the other sheet. The ground, which is the slow part, is worked out on
## a thread while you are in the lane, and the map is up in your hands when the rest is put together.
## Everything that must outlast that is kept in `m.tale.kept.far`.

const Land := preload("res://scripts/land.gd")
const Shape := preload("res://scripts/shape.gd")
const Folk := preload("res://scripts/folk.gd")
const Buildings := preload("res://scripts/buildings.gd")
const Timber := preload("res://scripts/timber.gd")
const Jam := preload("res://logic/jam.gd")
const Site := preload("res://scripts/site.gd")
const Hands := preload("res://scripts/hands.gd")
const Talk := preload("res://logic/talk.gd")
const HOME := "res://layout.json"
const FAR := "res://far.json"
## The far end of the lane in each valley. `through` is how far along z you go out of this one, `held` where
## the map comes up, `into` where you come out and `yaw` which way you then face.
const LANE := {
	false: {out = -1.0, through = 69.0, held = 82.0, x = 286.0, into = Vector2(296.0, 76.0), yaw = PI},
	true: {out = 1.0, through = 98.0, held = 87.0, x = -286.0, into = Vector2(-296.3, 83.0), yaw = 0.0},
}
const RISE := 0.4            # seconds the map is up before the world changes behind it
const KEPT := ["turning", "how", "when"]      # main's own, one set a valley
const WATER := ["opened", "done", "shown", "below", "surge", "rush", "quiet", "warned"]      # and each jam's

## Trial lines, to be rewritten freely.
const LINES := {
	tied = [
		"Tied fast. Nobody goes over without word to send them, and there’s no word.",
		"Cattle got through last year. Took the parish a week to argue them back.",
		"I’m minding the gate. It doesn’t take much minding.",
	],
	sent = ["Word’s come, has it. Lift the twine yourself, I’m leaning."],
	through = ["Mind the lane. It’s all roots, and it goes on longer than you’d like."],
	ferryman = [
		"She’s on the mud till the water comes back. Wade it. I’ll not charge you much.",
		"Thirty year I’ve rowed folk over. Now I stand and watch them walk it.",
		"That heap took a whole wood down with it, and never asked who owned the wood.",
	],
	foreman = [
		"Half my winter’s timber is sat in the river. The other half’s still lying where it fell.",
		"Whoever shifts it gets the thanks. I get the oak.",
		"Bring a horse. Bring two. Bring folk that don’t grumble, if you can find any.",
	],
	ferryman_after = ["She floats. I’ve forgotten how to row her, but she floats."],
	foreman_after = ["There goes my oak, past the yard. I’ll fish it out when it’s dried its temper."],
}

static var _shapes := {}      # trunks and brush for over there, each used many times: made on the thread, as they are slow

var m: Node3D
var land: Node3D
var far := false             # which side of the hill this world is
var gate: Node3D             # the leaf, turning on its post
var twine: Node3D
var keeper: Node3D
var ferryman: Node3D
var foreman: Node3D
var scenery: Node3D
var opened := false
var going := false
var held := 0.0
var raised := false
var bake: Thread
var turns := {}
var greeted := false

func _ready() -> void:
	land = m.land
	far = land.beyond
	var k := _kept()
	scenery = Node3D.new()
	add_child(scenery)
	opened = far or k.get("open", false)
	_gate()
	if far:
		_clear_first_jam()
		_wrack()
		_windfall()
		_ferry()
		_yard()
		_shapes = {}
		_people()
		_ink()
	else:
		keeper = _person(Vector2(280.1, 126.9), "hayward", Color(0.36, 0.34, 0.24), Color(0.3, 0.26, 0.2), Color(0.28, 0.22, 0.16), 1.7)
		keeper.facing = PI * 0.3
		_walls()
	if k.has("pence"):
		_recall(k)

func _kept() -> Dictionary:
	if not m.tale.kept.has("far"):
		m.tale.kept.far = {}
	return m.tale.kept.far

func _exit_tree() -> void:
	if bake and bake.is_started():
		bake.wait_to_finish()

# ---- the gate and the lane ----

func _way() -> Vector2:
	var w: Array = land.layout.get("gate_way", [23, -6])
	return Vector2(w[0], w[1]).normalized()

## A field gate across the road, the one the walls either side run to. Tied with twine until there is word.
func _gate() -> void:
	var at: Vector2 = land.spot("gate")
	var out := _way()
	var over := Vector2(-out.y, out.x)
	var root := Node3D.new()
	root.transform = Transform3D(Basis(Vector3.UP, atan2(-over.y, over.x)), Vector3(at.x, land.height(at.x, at.y), at.y))
	add_child(root)
	var posts: RefCounted = Buildings.Kit.new()
	for x in [-2.05, 2.05]:
		posts.beam(Buildings.OAK, Vector3(x, -0.5, 0), Vector3(x, 1.65, 0), 0.24, 0.24)
	_mesh(root, posts.mesh())
	gate = Node3D.new()
	gate.position = Vector3(-1.93, 0, 0)
	root.add_child(gate)
	var leaf: RefCounted = Buildings.Kit.new()
	for y in [0.3, 0.55, 0.8, 1.05, 1.3]:
		leaf.beam(Buildings.GREY, Vector3(0, y, 0), Vector3(3.86, y, 0), 0.05, 0.11)
	leaf.beam(Buildings.GREY, Vector3(0.05, 0.3, 0.05), Vector3(3.83, 1.3, 0.05), 0.04, 0.1)
	for x in [0.05, 3.83]:
		leaf.beam(Buildings.GREY, Vector3(x, 0.22, 0), Vector3(x, 1.42, 0), 0.08, 0.1)
	_mesh(gate, leaf.mesh())
	_body(gate, "gate", Vector3(3.86, 1.3, 0.16), Vector3(1.93, 0.72, 0), 2)
	twine = Node3D.new()
	gate.add_child(twine)
	for i in 5:
		var y := 0.93 + i * 0.035
		Shape.rod(twine, Vector3(3.75, y, -0.09), Vector3(4.1, y + 0.03, 0.14), 0.012, 0.012, Color(0.68, 0.57, 0.38), 4)
		Shape.rod(twine, Vector3(3.75, y + 0.03, 0.09), Vector3(4.1, y, -0.14), 0.012, 0.012, Color(0.68, 0.57, 0.38), 4)
	if opened:
		twine.visible = false
		gate.rotation.y = 1.75

func _open() -> void:
	opened = true
	_kept().open = true
	twine.visible = false
	m.sound.rustle.play()
	m._drop_sight()
	create_tween().tween_property(gate, "rotation:y", 1.75, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## The world's edge stands further east than it used to, to make room for the lane. Everywhere but the lane
## it is shut where it always was.
func _walls() -> void:
	for w: Array in [[284.0, 284.5, -584.0, 115.0], [284.0, 284.5, 132.0, 334.0], [284.0, 300.0, 61.0, 61.5], [284.0, 300.0, 134.0, 134.5]]:
		_body(self, "", Vector3(w[1] - w[0], 60.0, w[3] - w[2]), Vector3((w[0] + w[1]) * 0.5, 20.0, (w[2] + w[3]) * 0.5), 1)

func _body(parent: Node3D, kind: String, size: Vector3, at: Vector3, layer: int) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	if kind != "":
		b.set_meta("kind", kind)
		b.set_meta("thing", parent)
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = size
	c.position = at
	b.add_child(c)
	parent.add_child(b)
	return b

func _mesh(parent: Node3D, mesh: Mesh) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	parent.add_child(i)
	return i

func _process(dt: float) -> void:
	var at := Vector2(m.pos.x, m.pos.z)
	var lane: Dictionary = LANE[far]
	var out: float = lane.out       # which way along z leads out of this valley
	var in_lane: bool = at.x * -out > lane.x * -out and absf(at.y - lane.held) < 36.0
	var facing: bool = -cos(m.yaw) * out > 0.3
	if keeper:
		var near := at.distance_to(Vector2(keeper.position.x, keeper.position.z)) < 5.0
		if near and not greeted and not opened:
			_say(keeper, "sent" if _news() else "tied")
		elif near and not greeted:
			_job(keeper, "hayward")
		greeted = near
	if not opened:
		return
	if in_lane and facing and bake == null and not going:
		bake = Thread.new()
		var sheet := HOME if far else FAR
		bake.start(_ahead.bind(sheet))
	if in_lane and facing and (at.y - lane.held) * out > 0.0:
		if not raised and m.mode != "map":
			m.swap("map")
		raised = true
	elif (at.y - lane.held) * out < -4.0:
		raised = false
	if in_lane and (at.y - lane.through) * out > 0.0:
		going = true
	if going:
		if m.mode != "map":
			m.swap("map")
		held += dt
		if held > RISE and not (bake and bake.is_alive()):
			going = false
			opened = false        # so this world does nothing more
			_cross()

static func _ahead(sheet: String) -> void:
	Land.bake_ahead(sheet)
	if sheet == FAR:
		for v in 2:
			for fat in range(1, 6):
				for long in range(2, 8):
					_shape("", long, fat, v)
					if long in [3, 4, 5, 6] and fat in [2, 3, 4]:
						_shape("root", long, fat, v)
					if long == 2 and fat in [2, 3, 4]:
						_shape("snapped", 1, fat, v)
		for v in 5:
			_shape("brush", 0, 0, v)
		var ready: Dictionary = Land.ahead      # a second look at the same ground, without using up what was made ready
		Land.ahead = {}
		var l: Node3D = Land.new(FAR)
		_shapes.heap = _heap(l)
		l.free()
		Land.ahead = ready

func _news() -> bool:
	return m.tale.has("given", {what = "news"})

func use(kind: String, _thing: Node3D) -> bool:
	match kind:
		"gate":
			if opened:
				if keeper:
					_say(keeper, "through")
				return keeper != null
			if _news():
				_open()
			else:
				_say(keeper, "tied")
		"hayward":
			if not _job(keeper, "hayward"):
				_say(keeper, "through" if opened else ("sent" if _news() else "tied"))
		"ferryman", "foreman":
			var who: Node3D = ferryman if kind == "ferryman" else foreman
			m.tale.tell("met", {who = kind})
			if not _job(who, kind):
				_say(who, kind + ("_after" if m.tale.has("finished", {jam = 4}) else ""))
		_:
			return false
	return true

## The first time, plainly what they want.
func _job(who: Node3D, name_: String) -> bool:
	var words: String = Talk.of(m.tale).job(name_, m.tale)
	if words != "":
		who.turn_to(m.pos)
		who.say(words)
	return words != ""

func _say(who: Node3D, what: String) -> void:
	var i: int = turns.get(what, 0)
	turns[what] = i + 1
	who.turn_to(m.pos)
	who.say(LINES[what][i % LINES[what].size()])

# ---- what you take with you, and what stays ----

## The timber lying on a pile. The poles under it are marked "stack" too, but have no log's name.
func _stacked(s: Node3D) -> Array:
	return s.get_children().filter(func(n: Node) -> bool:
		return n.has_meta("id") and n.get_children().any(func(c: Node) -> bool: return c is StaticBody3D and c.get_meta("kind", "") == "stack"))

## How this valley stands, to be put back as it was.
func _remember() -> Dictionary:
	var sites := []
	for s: Node3D in m.place.sites:
		if not s.timber.is_empty():
			s.dress()           # half made is made
		var brush := {}
		for id: String in s.brush:
			brush[id] = s.brush[id].map(func(c: Node3D) -> Vector3: return c.position)
		var water := {}
		for key: String in WATER:
			water[key] = s.get(key)
		sites.append({jam = s.jam, pile = s.pile, dressed = s.packing != null, water = water, brush = brush,
			piled = _stacked(s).map(func(n: Node3D) -> Array: return [n.get_meta("id"), n.transform])})
	var loose := []
	for b: RigidBody3D in m.drift.loose:
		var parts := []
		for p: Dictionary in b.get_meta("parts"):
			var l: Node3D = p.look
			var y: Vector3 = l.global_basis.y.normalized() * p.long * 0.5
			parts.append({id = p.id, r = p.r, a = l.global_position - y, b = l.global_position + y, local = l.transform})
		loose.append({parts = parts, xf = b.global_transform, frozen = b.freeze, bound = b.get_meta("bound"),
			right = b.get_meta("right", true), from = b.get_meta("from", b.global_position)})
	var folk := {}
	for who: Array in _folk():
		folk[who[0]] = [who[1].position, who[1].facing]
	var main := {}
	for key: String in KEPT:
		var v: Variant = m.get(key)
		main[key] = v.duplicate() if v is Dictionary else v
	return {sites = sites, loose = loose, folk = folk, main = main,
		lads = m.crew.lads.map(func(l: Dictionary) -> Array: return [l.paid, l.asked, l.work]),
		wade = m.place.lads.map(func(l: Node3D) -> bool: return l.wade)}

func _folk() -> Array:
	var out := [["horse", m.place.horse], ["bram", m.place.bram], ["tomas", m.place.tomas], ["pike", m.place.pike]]
	for i in m.place.lads.size():
		out.append(["lad%d" % i, m.place.lads[i]])
	return out

func _unhand(n: Node) -> void:
	for c in n.get_children():
		if c is StaticBody3D:
			c.free()

## Put a freshly built valley back the way it was left. The timber is the same timber, moved.
func _restore(v: Dictionary) -> void:
	var spare := {}            # id -> a log that is no longer in its jam
	var sizes := {}            # id -> [how long, how thick]
	var sites: Array = m.place.sites
	for i in sites.size():
		var s: Node3D = sites[i]
		var st: Dictionary = v.sites[i]
		for key: String in WATER:
			s.set(key, st.water[key])
		if st.dressed:
			s.dress()
		for p: Dictionary in s.jam.logs:
			sizes[p.id] = [p.a.distance_to(p.b), p.r]
		s.jam = st.jam            # the rules themselves come along; only the ground under them is new
		s.jam.ground = land.height
		s.pile = st.pile
		if not st.dressed:
			s._todo.assign(s.jam.logs)
			continue
		var stays: Array = s.jam.logs.map(func(p: Dictionary) -> String: return p.id)
		for id: String in s.timber.keys():
			if id in stays:
				var p: Dictionary = s.jam.find(id)
				s._seat(s.timber[id], p.a, p.b)
			else:
				spare[id] = s.timber[id]
				s.timber.erase(id)
		for id: String in s.brush:
			var at: Array = st.brush.get(id, [])
			while s.brush[id].size() > at.size():
				s.brush[id].pop_back().free()
			for k in s.brush[id].size():
				s.brush[id][k].position = at[k]
	for i in sites.size():         # any jam's timber may lie on any pile
		for e: Array in v.sites[i].piled:
			var n: Node3D = spare[e[0]]
			spare.erase(e[0])
			_unhand(n)
			n.reparent(sites[i], false)
			n.transform = e[1]
			var cap := CapsuleShape3D.new()
			cap.radius = sizes[e[0]][1]
			cap.height = sizes[e[0]][0]
			Site.body(n, "stack", cap)
	for e: Dictionary in v.loose:
		var logs := []
		for p: Dictionary in e.parts:
			var n: Node3D = spare[p.id]
			spare.erase(p.id)
			_unhand(n)
			Shape.lay(n, p.a, p.b)
			n.scale = Vector3.ONE
			logs.append([p.id, n, p.a, p.b, p.r])
		var b: RigidBody3D = m.drift.add(logs, e.bound)
		b.global_transform = e.xf
		var parts: Array = b.get_meta("parts")
		for k in parts.size():
			var local: Transform3D = e.parts[k].local
			parts[k].look.transform = local
			parts[k].solid.transform = Transform3D(local.basis.orthonormalized(), local.origin)
		if e.bound:
			b.set_meta("right", e.right)
			b.set_meta("from", e.from)
			m.drift._twine(b)
		b.freeze = e.frozen
	for n: Node3D in spare.values():
		n.free()
	for who: Array in _folk():
		if v.folk.has(who[0]):
			who[1].position = v.folk[who[0]][0]
			who[1].facing = v.folk[who[0]][1]
	for key: String in KEPT:
		m.set(key, v.main[key])
	for i in mini(v.lads.size(), m.crew.lads.size()):
		var l: Dictionary = m.crew.lads[i]
		l.paid = v.lads[i][0]
		l.asked = v.lads[i][1]
		l.work = v.lads[i][2]
		m.place.lads[i].wade = v.wade[i]

## Purse, satchel, hour and horse go with you; each valley's timber stays where you left it.
func _recall(k: Dictionary) -> void:
	m.pockets.pence = k.pence
	m.pockets.satchel = k.satchel
	m.hour = k.hour
	m.took = k.took
	m.crew.rented = k.horse
	m.crew.hauled = k.hauled
	for i in 8:
		if m.hands.current() == k.tool:
			break
		m.hands.next_tool()
	if k.has(land.source):
		_restore(k[land.source])
	if k.satchel and not far:
		m.place.satchel.visible = false
		m.place.satchel.position.y = -50.0
	if far and not k.horse:        # nobody has walked Juno over
		for n: Node3D in [m.place.horse, m.place.bram]:
			_put_away(n)
	if k.get("arrive", false):
		k.arrive = false
		var lane: Dictionary = LANE[far]
		var p: Vector2 = lane.into
		m.pos = Vector3(p.x, land.height(p.x, p.y), p.y)
		m.yaw = lane.yaw
		m.pitch = -0.06
		m.mode = "map"
		m.paper.up.map = 1.0
		raised = true

func _cross() -> void:
	m._let_go()
	m._stow()
	if m.crew.tied:
		m.crew._untie()
	var k := _kept()
	k[land.source] = _remember()
	k.merge({pence = m.pockets.pence, satchel = m.pockets.satchel, hour = m.hour, took = m.took,
		horse = m.crew.rented, hauled = m.crew.hauled, tool = m.hands.current(), arrive = true}, true)
	m.tale.beyond = not far
	Land.sheet = FAR if m.tale.beyond else HOME
	if bake:
		bake.wait_to_finish()
	bake = null
	_swap.call_deferred()

## Build the other world and take this one away in the same breath, so no empty frame is ever drawn.
func _swap() -> void:
	var tree := get_tree()
	var old := m
	var holder := old.get_parent()
	var was_current := tree.current_scene == old
	var fresh: Node = load("res://main.tscn").instantiate()
	var model: Array = Hands._made      # slow to make, and thrown away with the old pair
	holder.remove_child(old)
	Hands._made = model
	holder.add_child(fresh)
	if was_current:
		tree.current_scene = fresh
	for i in 5:               # the map is in your hands in the very first picture
		fresh._process(0.1)
	old.queue_free()

# ---- what stands over there ----

func _put_away(n: Node3D) -> void:
	_unhand(n)
	n.visible = false
	n.position = Vector3(4000, -60, 4000)      # out of earshot, which is measured on the flat

## place.gd still builds the first jam and its people wherever it is told the jam is. None of that is here:
## the rules stay, so the water stands, and everything you could see or touch goes.
func _clear_first_jam() -> void:
	for s: Node3D in m.place.sites:
		for n: Node3D in s.timber.values():
			n.free()
		s.timber.clear()
		for id: String in s.brush:
			for c: Node3D in s.brush[id]:
				c.free()
		s.brush.clear()
		for n: Node in s.get_children():
			if n is Node3D and n.get_children().any(func(c: Node) -> bool: return c is StaticBody3D and c.get_meta("kind", "") == "stack"):
				n.free()
		s.packing.free()
		s.packing = Node3D.new()      # there and empty, or site.gd would lay the silt again
		s.add_child(s.packing)
		for p: Node3D in s.spill:
			p.free()
		s.spill.clear()
		s._lumped = s.jam.logs.size()
	for who: Array in _folk():
		if who[0] not in ["horse", "bram"]:
			_put_away(who[1])
	for l: Node3D in m.place.lads:
		l.wade = false

func _person(at: Vector2, kind: String, coat: Color, breeches: Color, hat: Color, tall: float) -> Node3D:
	var f := Folk.at(land, at.x, at.y)
	f.person(coat, breeches, hat, tall)
	var b := StaticBody3D.new()
	b.collision_layer = 2
	b.set_meta("kind", kind)
	b.set_meta("thing", f)
	var c := CollisionShape3D.new()
	c.shape = CapsuleShape3D.new()
	c.shape.radius = 0.3
	c.shape.height = 1.75
	c.position.y = 0.9
	b.add_child(c)
	f.add_child(b)
	return f

func _people() -> void:
	ferryman = _person(Vector2(-17.5, 47.5), "ferryman", Color(0.27, 0.34, 0.4), Color(0.3, 0.28, 0.23), Color(0.2, 0.18, 0.15), 1.72)
	ferryman.facing = PI * 0.6
	foreman = _person(Vector2(-47.0, 33.0), "foreman", Color(0.42, 0.25, 0.18), Color(0.33, 0.29, 0.22), Color(0.3, 0.24, 0.17), 1.82)
	foreman.facing = PI

## One trunk to stand for all of about its size: `long` in lengths of a metre and a half, `fat` in tenths of a metre.
static func _shape(kind: String, long: int, fat: int, v: int) -> Mesh:
	var key := [kind, long, fat, v]
	if not _shapes.has(key):
		var r := RandomNumberGenerator.new()
		r.seed = 5 + v
		var half := Vector3(long * 0.75, 0, 0)
		var n: MeshInstance3D = Timber.brush(1.0, r) if kind == "brush" else Timber.log_between(-half, half, fat * 0.1, long * 31 + fat * 7 + v * 113, kind)
		_shapes[key] = n.mesh
		n.free()
	return _shapes[key]

func _timber(a: Vector3, b: Vector3, r: float, seed_: int, kind := "") -> void:
	var long := a.distance_to(b)
	var l := clampi(roundi(long / 1.5), 1, 7)
	var fat := clampi(roundi(r * 10.0), 1, 5)
	var y := (b - a) / long
	var x := Vector3.UP.slide(y).normalized() if absf(y.y) < 0.95 else Vector3.RIGHT.slide(y).normalized()      # the mossy side
	var lie := Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)
	var n := MeshInstance3D.new()
	n.mesh = _shape(kind, l, fat, seed_ % 2)
	n.transform = lie * Transform3D(Basis.from_scale(Vector3(r / (fat * 0.1), long / (l * 1.5), r / (fat * 0.1))), Vector3.ZERO)
	n.visibility_range_end = 260.0
	scenery.add_child(n)
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.transform = lie
	var c := CollisionShape3D.new()
	c.shape = CapsuleShape3D.new()
	c.shape.radius = r
	c.shape.height = maxf(long, r * 2.1)
	body.add_child(c)
	scenery.add_child(body)

func _brush(at: Vector3, size: float, r: RandomNumberGenerator) -> void:
	var n := MeshInstance3D.new()
	n.mesh = _shape("brush", 0, 0, r.randi() % 5)
	n.transform = Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3.ONE * size), at)
	n.visibility_range_end = 150.0
	scenery.add_child(n)

## How the trunks of the great jam lie: put on one another by the jam rules until there are enough.
static func _heap(ground: Node3D) -> Array[Dictionary]:
	var z: float = ground.layout.jam[1]
	var x: float = ground.cx(z)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	var heap: RefCounted = Jam.new()
	heap.setup(ground.height, x, z)
	for i in 900:
		if heap.logs.size() >= 120:
			break
		var p: Dictionary
		var at := x - 12.0 + (i * 7 % 17) * 1.5 + r.randf_range(-0.8, 0.8)      # every part of the width in turn
		if i % 6 == 5:
			p = heap.add("e%d" % i, at, z + r.randf_range(-3.4, 2.4), PI * 0.5 + r.randf_range(-0.6, 0.6), r.randf_range(3.0, 4.8), r.randf_range(0.13, 0.22))
		else:
			p = heap.add("w%d" % i, at, z + r.randf_range(-3.6, 2.2), r.randf_range(-0.35, 0.35), r.randf_range(4.5, 10.0), r.randf_range(0.2, 0.46))
		if absf(p.a.y - p.b.y) > p.long * 0.3 or maxf(p.a.y, p.b.y) + p.r > 2.3:      # the flood lays timber down, it does not stand it up
			heap.logs.erase(p)
	return heap.logs

## The great jam, only to look at. Whoever makes it workable leaves this out and may start from `_heap`.
func _wrack() -> void:
	var z: float = land.layout.jam[1]
	var x: float = land.cx(z)
	var r := RandomNumberGenerator.new()
	r.seed = 78
	var logs: Array[Dictionary] = _shapes.get("heap", [] as Array[Dictionary])
	if logs.is_empty():
		logs = _heap(land)
	for i in logs.size():
		var p := logs[i]
		_timber(p.a, p.b, p.r, i)
		if i % 4 == 0:
			_brush(p.a.lerp(p.b, r.randf()) + Vector3(0, p.r, 0.1), r.randf_range(1.0, 1.6), r)
	var lie := func(px: float, pz: float) -> float: return maxf(land.height(px, pz), lerpf(-1.3, -0.5, smoothstep(z + 1.1, z - 0.7, pz)))
	scenery.add_child(Timber.debris(Rect2(x - 12.5, z - 1.3, 25.0, 2.9), r, lie))

## The wood that came down in the storm: every trunk thrown the same way, its roots in the air behind it.
func _windfall() -> void:
	var w: Dictionary = land.layout.windfall
	var blow := Vector2(w.blow[0], w.blow[1]).normalized()
	var r := RandomNumberGenerator.new()
	r.seed = 88
	for ring: Array in w.rings:
		var poly := PackedVector2Array(ring.map(func(p: Array) -> Vector2: return Vector2(p[0], p[1])))
		var box := Rect2(poly[0], Vector2.ZERO)
		for p in poly:
			box = box.expand(p)
		var z := box.position.y + 4.0
		while z < box.end.y:
			var x := box.position.x + 4.0
			while x < box.end.x:
				var p := Vector2(x + r.randf_range(-3.0, 3.0), z + r.randf_range(-3.0, 3.0))
				x += 7.0
				if not Geometry2D.is_point_in_polygon(p, poly):
					continue
				var thick := r.randf_range(0.2, 0.42)
				if r.randf() < 0.22:           # snapped off: only the foot is left standing
					var g: float = land.height(p.x, p.y)
					_timber(Vector3(p.x, g - 0.3, p.y), Vector3(p.x + r.randf_range(-0.15, 0.15), g + r.randf_range(0.8, 2.2), p.y), thick, r.randi() % 500, "snapped")
					continue
				var dir := blow.rotated(r.randf_range(-0.25, 0.25))
				var long := r.randf_range(5.0, 9.0)
				var q := p + dir * long
				var a := Vector3(p.x, land.height(p.x, p.y) + thick + 0.35, p.y)
				var b := Vector3(q.x, land.height(q.x, q.y) + thick * 0.8, q.y)
				_timber(a, b, thick, r.randi() % 500, "root")
				_brush(b + Vector3(0, 0.3, 0), r.randf_range(1.6, 2.6), r)
			z += 7.0

## The crossing: a flat boat left on the mud beside the wading place, its rope slack across the river.
func _ferry() -> void:
	var z := 50.0
	var x: float = land.cx(z)
	var k: RefCounted = Buildings.Kit.new()
	k.r.seed = 6
	var boat := Transform3D(Basis.from_euler(Vector3(0.07, 0.18, -0.06)), Vector3(x - 8.6, land.height(x - 8.6, z) + 0.2, z - 1.2))
	k.at = boat
	k.box("wood", Buildings.GREY.darkened(0.2), Vector3(4.6, 0.1, 2.0), Vector3.ZERO)
	for s in [-1.0, 1.0]:
		k.box("wood", Buildings.GREY, Vector3(4.6, 0.55, 0.09), Vector3(0, 0.3, s * 1.0), Vector3(-s * 12.0, 0, 0))
		k.box("wood", Buildings.GREY, Vector3(0.09, 0.5, 2.0), Vector3(s * 2.45, 0.28, 0), Vector3(0, 0, -s * 28.0))
	for i in [-1.2, 1.2]:
		k.box("wood", Buildings.OAK, Vector3(0.3, 0.07, 1.9), Vector3(i, 0.42, 0))
	k.beam(Buildings.OAK, Vector3(-1.8, 0.45, -0.6), Vector3(2.2, 0.62, 0.55), 0.07, 0.07)
	k.at = Transform3D.IDENTITY
	for s in [-1.0, 1.0]:          # a landing on each bank, and the post the rope is made fast to
		var bank: float = x + s * 14.0
		for i in 12:
			var px: float = x + s * (10.4 + i * 0.42)
			k.box("wood", Buildings.GREY.darkened(k.r.randf() * 0.15), Vector3(0.38, 0.07, 1.8), Vector3(px, 0.06, z + 0.6))
		for px: float in [10.5, 12.6]:
			for pz: float in [-0.2, 1.4]:
				k.beam(Buildings.OAK, Vector3(x + s * px, -1.7, z + pz), Vector3(x + s * px, 0.05, z + pz), 0.15, 0.15)
		k.beam(Buildings.OAK, Vector3(bank + s * 1.2, -0.4, z - 1.2), Vector3(bank + s * 1.2, 1.5, z - 1.2), 0.24, 0.24)
	for i in 16:
		var t := i / 16.0
		var u := (i + 1) / 16.0
		var a := Vector3(x - 15.2 + t * 30.4, 1.35 - sin(t * PI) * 1.9, z - 1.2)
		var b := Vector3(x - 15.2 + u * 30.4, 1.35 - sin(u * PI) * 1.9, z - 1.2)
		k.beam(Buildings.THATCH.darkened(0.3), a, b, 0.04, 0.04)
	_mesh(scenery, k.mesh())

## The timber yard: the foreman's house, a saw on its trestles, boards in stick and logs waiting.
func _yard() -> void:
	var c: Vector2 = land.spot("cottage")
	var root := Node3D.new()
	scenery.add_child(root)
	var b := Buildings.new()
	var k: RefCounted = b._kit(12)
	var ground := func(p: Vector2) -> Vector3: return Vector3(p.x, land.height(p.x, p.y), p.y)
	k.at = Transform3D(Basis(Vector3.UP, PI * 0.5), ground.call(c + Vector2(-12, -4)))
	b._house(k, 5.2, 8.4, 2.6, "timber", 0.6)
	k.at = Transform3D(Basis(), ground.call(c + Vector2(0, -6)))         # an open shed for seasoning
	for x in [-3.0, 0.0, 3.0]:
		for z in [-1.8, 1.8]:
			k.beam(Buildings.OAK, Vector3(x, -0.3, z), Vector3(x, 2.4, z), 0.18, 0.18)
		k.beam(Buildings.OAK, Vector3(x, 2.4, -1.8), Vector3(x, 2.4, 1.8), 0.14, 0.14)
	k.roof("thatch", Buildings.THATCH.darkened(0.2), 4.2, 6.8, 2.45, 1.4, 0.25, 0.4)
	for row in 7:
		for i in 4:
			k.box("wood", Buildings.LIME.darkened(0.3 + k.r.randf() * 0.15), Vector3(5.2, 0.05, 0.3), Vector3(k.r.randf_range(-0.1, 0.1), 0.25 + row * 0.13, -0.8 + i * 0.5))
	k.at = Transform3D(Basis(Vector3.UP, 0.2), ground.call(c + Vector2(8, 2)))      # the saw pit
	for x in [-1.6, 1.6]:
		for s in [-1.0, 1.0]:
			k.beam(Buildings.OAK, Vector3(x, -0.2, s * 0.7), Vector3(x, 1.25, -s * 0.1), 0.14, 0.14)
	k.drum("wood", Buildings.OAK, Vector3(-2.6, 1.3, 0.05), Vector3(2.6, 1.3, 0.05), 0.32, 0.28, 10)
	k.box("wood", Buildings.SLATE, Vector3(0.03, 1.7, 0.2), Vector3(0.6, 1.5, 0.05), Vector3(0, 0, 8))
	k.box("wood", Buildings.OAK, Vector3(0.1, 0.1, 0.5), Vector3(0.48, 2.36, 0.05))
	k.at = Transform3D.IDENTITY
	for i in 3:
		b._logs(k, ground.call(c + Vector2(-1 + i * 2.2, 6.0)), 3.4, 6 - i)
	b._barrel(k, ground.call(c + Vector2(-7, 2)))
	b._cart(k, Transform3D(Basis(Vector3.UP, -1.2), ground.call(c + Vector2(13, -5))))
	_mesh(root, k.mesh())
	b.free()
	m.solid.wall(scenery.get_child(scenery.get_child_count() - 1), [])
	for i in 9:           # whole trunks in from the wood, waiting on the saw
		var z := c.y - 12.0 - (i % 3) * 1.1
		var px := c.x + 6.0 + (i / 3) * 0.3
		var y: float = land.height(px, z) + 0.35 + (i / 3) * 0.55
		_timber(Vector3(px, y, z), Vector3(px + 7.0, y, z + 0.2), 0.32, 300 + i, "cut")

## Until the paper agent's art for this valley is there, a plain one drawn from the sheet.
func _ink() -> void:
	if ResourceLoader.exists("res://art/far-map.png"):
		return
	var box: Dictionary = land.layout.map
	var size := Vector2i(int(box.w), int(box.h))
	var im := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	var ink := Color(0.02, 0.015, 0.01, 1.0)
	var dot := func(p: Vector2, r: float) -> void:
		var c := p - Vector2(box.x0, box.z0)
		im.fill_rect(Rect2i(Vector2i((c - Vector2(r, r)).round()), Vector2i.ONE * maxi(1, roundi(r * 2.0))), ink)
	var stroke := func(a: Vector2, b: Vector2, r: float) -> void:
		for i in int(a.distance_to(b)) + 1:
			dot.call(a.move_toward(b, i), r)
	var z := float(box.z0)
	while z < box.z0 + box.h:        # the two banks
		for s in [-1.0, 1.0]:
			stroke.call(Vector2(land.cx(z) + s * 13.0, z), Vector2(land.cx(z + 6.0) + s * 13.0, z + 6.0), 1.2)
		z += 6.0
	for l: Dictionary in land.layout.lines:
		var line := Land.curve(l.points)
		for i in line.size() - 1:
			if l.kind == "hedge" or i % 8 < 5:
				stroke.call(line[i], line[i + 1], 1.2 if l.kind in ["road", "lane", "sunken"] else 0.6)
	for h: Array in land.layout.houses + [[land.spot("cottage").x - 12.0, land.spot("cottage").y - 4.0]]:
		var p := Vector2(h[0], h[1])
		var corners := [Vector2(-4, -3), Vector2(0, -7), Vector2(4, -3), Vector2(4, 3), Vector2(-4, 3)]
		for k in 5:
			stroke.call(p + corners[k], p + corners[(k + 1) % 5], 0.9)
	var r := RandomNumberGenerator.new()
	r.seed = 3
	for t: Array in land.trees:
		if r.randf() < 0.35 and absf(t[1].x) < 250.0:
			var p := Vector2(t[1].x, t[1].z)
			dot.call(p + Vector2(0, -2), 1.8 if t[0] != "poplar" else 1.0)
			stroke.call(p, p + Vector2(0, 3), 0.5)
	var jz: float = land.layout.jam[1]
	for i in 14:          # the great jam, scored heavily
		var a := Vector2(land.cx(jz) - 16.0 + i * 2.4, jz - 7.0)
		stroke.call(a, a + Vector2(r.randf_range(-6, 6), 14.0), 1.6)
	m.paper.chart.material_override.set_shader_parameter("ink", ImageTexture.create_from_image(im))
