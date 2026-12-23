extends Node3D
## Bram's overgrown way: what has grown and fallen across the old way to the second jam. A person can squeeze by;
## a horse cannot until you have cut it back with the billhook and got the fallen wood out of the line.
## For the others: open(), route(), bringing; and for paid lads next(near) and hack(n).

const Shape := preload("res://scripts/shape.gd")

const BEAT := 0.75          # the least time from one cut or heave to the next
const CUTS := 6             # to bring down a clump that stands in the horse's way
const WIDE := 0.6           # half what Juno needs
const NEARLY := 0.35        # fallen wood this far from the line looks out of the way, so it rolls the rest by itself
const WAY := 0.75           # the middle of the way, measured from the middle of a thicket towards the gap
const COLS := [[-1.45, 0.0], [0.0, 0.72], [0.72, 1.45]]      # the main mass, the same measure; only the last two are in the way
const SEEN := 90.0
## One thing apiece, in the order you meet them from the pack path.
const KINDS := ["bough", "robin", "brambles", "trunk", "wheel", "stone", "nest", "shoe"]
const LINE := "That’s a road again. She’ll not thank you for it. I do."

var m: Node3D
var spots := []             # {at, side, kind, root, clumps, bough, litter: [v, n, c, node]}
var clumps := {}            # node -> {key, i, pieces, cuts, done, lane, node, mesh, centre}
var way := PackedVector2Array()
var ready_at := 0.0
var drag := {}              # {i, end}: the fallen wood you have hold of
var walk := {}              # Bram and Juno on their way up to you
var bringing := false       # Bram is walking Juno along the way: leave the two of them to it
var told_at := -1.0
var bark: Material
var robin := {}
var t := 0.0

func _ready() -> void:
	var layout: Dictionary = m.land.layout
	if not layout.has("thickets"):
		return
	for l: Dictionary in layout.lines:
		if l.kind == "overgrown":
			way = m.land.curve(l.points)
	if way.is_empty():
		return
	bark = m.land._paint("tree")
	for i: int in layout.thickets.size():
		_thicket(i, Vector2(layout.thickets[i][0], layout.thickets[i][1]))
	_recall()

# ---- what others ask ----

## A horse can walk the whole way.
func open() -> bool:
	if spots.is_empty():
		return m.tale.has("helped", {who = "bram"})
	return range(spots.size()).all(passable)

func passable(i: int) -> bool:
	var s: Dictionary = spots[i]
	return not s.clumps.any(func(n: Node3D) -> bool: return clumps[n].lane) and _aside(i)

## The way for the horse, from the pack path inwards.
func route() -> PackedVector2Array:
	return way

## The nearest clump still to be cut within ten metres of `near`, what is in the horse's way first. For paid lads.
func next(near: Vector3) -> Node3D:
	var best: Node3D = null
	var least := INF
	for n: Node3D in clumps:
		var c: Dictionary = clumps[n]
		var d := n.global_position.distance_to(near)
		if d < 10.0 and (c.lane or c.tie) and d < least:
			least = d
			best = n
	return best

## One cut by somebody else's billhook.
func hack(n: Node3D) -> void:
	if clumps.has(n):
		_cut(n, n.global_position + Vector3(randf_range(-0.3, 0.3), randf_range(0.0, 0.5), randf_range(-0.3, 0.3)))

## Which way along the path a clump can be got at from: -1 or 1.
func s_side(n: Node3D) -> float:
	return -1.0 if n.position.z < 0.0 else 1.0

# ---- your hands ----

func tool(kind: String, thing: Node3D, with: String, at: Vector3) -> bool:
	if drag:
		_drop()
		return true
	match kind:
		"thicket":
			if with != "billhook":
				_sound("rustle", 1.0)
			elif m.played >= ready_at:
				ready_at = m.played + BEAT
				_cut(thing, at)
			return true
		"bough":
			var i: int = thing.get_meta("spot")
			if with == "billhook":
				_sound("knock", 1.5)          # too thick for this
			elif spots[i].clumps.any(func(n: Node3D) -> bool: return clumps[n].tie):
				_sound("knock", 0.45)         # it rocks, and what has grown round it holds
				_nudge(spots[i].bough)
			elif with == "lever":
				if m.played >= ready_at:
					ready_at = m.played + BEAT
					_heave(i)
			else:
				_take(i, at)
			return true
	return false

# ---- building one ----

func _thicket(i: int, where: Vector2) -> void:
	var k := 0
	for j in way.size():
		if way[j].distance_squared_to(where) < way[k].distance_squared_to(where):
			k = j
	var dir := (way[mini(k + 1, way.size() - 1)] - way[maxi(k - 1, 0)]).normalized()
	var side := 1.0 if i % 2 else -1.0
	var p := way[k] + dir.orthogonal() * side * WAY
	var at := Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.y)), Vector3(p.x, m.land.height(p.x, p.y) - 0.1, p.y))
	var kind: String = KINDS[i % KINDS.size()]
	var root := Node3D.new()
	root.transform = at
	add_child(root)
	var s := {at = at, side = side, kind = kind, root = root, clumps = [], bough = {}, litter = [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), null]}
	spots.append(s)
	m.land.thickets.append([null, at, side])

	var r := RandomNumberGenerator.new()
	r.seed = 60 + i
	var lots := {}                       # which clump -> its pieces
	var stem := 0
	for b in (56 if kind == "brambles" else 40):      # arching bramble stems either side of the one gap
		var far := b >= 26 and b < 40
		var mid := -side * 3.1 if far else 0.0
		var half := 0.65 if far else 1.15
		var foot := Vector3(mid + r.randf_range(-half, half), 0, r.randf_range(-0.9, 0.9))
		var top := foot + Vector3(r.randf_range(-0.5, 0.5), r.randf_range(0.8, 1.5), r.randf_range(-0.5, 0.5))
		var tip := Vector3(clampf(top.x + r.randf_range(-0.9, 0.9), mid - half - 0.3, mid + half + 0.3), r.randf_range(0.2, 0.9), top.z + r.randf_range(-0.8, 0.8))
		var low := _piece(stem, false, foot, foot.lerp(top, 0.6))
		var high := _piece(stem, true, top, top.lerp(tip, 0.4))
		stem += 1
		m.land._limb(low.v, low.n, low.c, foot, top, 0.018, 0.013, 3, Color(0.42, 0.27, 0.22))
		m.land._limb(high.v, high.n, high.c, top, tip, 0.013, 0.006, 3, Color(0.42, 0.3, 0.2))
		for q in 11:
			var u := r.randf()
			var on: Dictionary = low if u < 0.5 else high
			m.land._leaf(on.v, on.n, on.c, (foot.lerp(top, u * 2.0) if u < 0.5 else top.lerp(tip, u * 2.0 - 1.0)) + Vector3(0, r.randf_range(-0.1, 0.1), 0), Vector3(r.randf_range(-1, 1), 1, r.randf_range(-1, 1)), r.randf_range(0.08, 0.15), r, Color(0.37, 0.5, 0.2).lerp(Color(0.52, 0.44, 0.2), r.randf() * r.randf()))
		if kind == "brambles" and b % 3 == 0:
			for q in 14:
				_berry(high, tip + Vector3(r.randf_range(-0.07, 0.07), r.randf_range(-0.05, 0.07), r.randf_range(-0.07, 0.07)), r)
		var key := "far"
		if not far:
			var u := -side * foot.x
			var col := 0 if u < 0.0 else (1 if u < COLS[1][1] else 2)
			key = "%d,%d" % [col, int(foot.z >= 0.0)]
		if not lots.has(key):
			lots[key] = []
		lots[key].append_array([low, high])

	for key: String in lots:
		if key == "far":
			_clump(i, key, lots[key], Vector3(-side * 3.1, 0.75, 0), Vector3(1.6, 1.5, 1.3), 0.0, 3, false)
		else:
			var col := int(key.get_slice(",", 0))
			var row := int(key.get_slice(",", 1))
			var lo: float = COLS[col][0]
			var hi: float = COLS[col][1]
			_clump(i, key, lots[key], Vector3(-side * (lo + hi) * 0.5, 0.75, -0.325 + row * 0.65), Vector3(hi - lo, 1.5, 0.65), 0.35 * (row * 2 - 1), CUTS if col else 3, col > 0)

	if kind != "brambles":
		_bough(i, kind == "trunk", r)
	if kind == "trunk":
		var u_at := [1.75, 2.15, -0.45]
		for k2 in u_at.size():
			_tie(i, k2, u_at[k2], r)
	_find(i)

func _piece(stem: int, upper: bool, base: Vector3, mid: Vector3) -> Dictionary:
	return {stem = stem, upper = upper, base = base, mid = mid, v = PackedVector3Array(), n = PackedVector3Array(), c = PackedColorArray()}

func _berry(on: Dictionary, p: Vector3, r: RandomNumberGenerator) -> void:
	var c := Color(0.16, 0.05, 0.09) if r.randf() < 0.7 else Color(0.5, 0.1, 0.1)      # some not ripe
	var ends := [Vector3.UP, Vector3.DOWN]
	var round_ := [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK]
	for e: Vector3 in ends:
		for k in 4:
			for q: Vector3 in [e, round_[k], round_[(k + 1) % 4]]:
				on.v.append(p + q * 0.02)
				on.n.append((q + Vector3.UP).normalized())
				on.c.append(c)

func _body(parent: Node3D, layer: int, kind: String, thing: Node3D, size: Vector3, at := Vector3.ZERO) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = layer
	if thing:
		b.set_meta("kind", kind)
		b.set_meta("thing", thing)
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = size
	c.position = at
	b.add_child(c)
	parent.add_child(b)
	return b

func _block(parent: Node3D, size: Vector3, at: Vector3) -> void:
	_body(parent, 1, "", null, size, at)

func _mesh(parent: Node3D) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.material_override = bark
	i.visibility_range_end = SEEN
	parent.add_child(i)
	return i

## One clump: its stems, a solid you cannot push through, and a little more that can be reached for.
func _clump(i: int, key: String, pieces: Array, centre: Vector3, size: Vector3, lean: float, cuts: int, lane: bool, tie := false) -> void:
	var s: Dictionary = spots[i]
	var node := Node3D.new()
	node.position = centre
	s.root.add_child(node)
	if not tie:
		_body(node, 1, "thicket", node, size)
	_body(node, 16, "thicket", node, size + Vector3(0, 0, absf(lean)), Vector3(0, 0, lean * 0.5))
	var c := {key = "%d:%s" % [i, key], i = i, pieces = pieces, cuts = cuts, done = 0, lane = lane, tie = tie, node = node, mesh = _mesh(node), centre = centre}
	clumps[node] = c
	s.clumps.append(node)
	_shape(c)

func _shape(c: Dictionary) -> void:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var col := PackedColorArray()
	for p: Dictionary in c.pieces:
		v.append_array(p.v)
		n.append_array(p.n)
		col.append_array(p.c)
	for k in v.size():
		v[k] -= c.centre
	c.mesh.mesh = null if v.is_empty() else Shape.surface(v, n, col)

## The bough lies across it all; the fallen trunk is the same, only worse.
func _bough(i: int, trunk: bool, r: RandomNumberGenerator) -> void:
	var s: Dictionary = spots[i]
	var a: Vector3 = s.at * Vector3(-s.side * 1.6 - 2.2, 0.16, -0.4)
	var b: Vector3 = s.at * Vector3(-s.side * 1.6 + 2.2, 0.26, 0.5)
	var long := a.distance_to(b)
	var fat := 0.3 if trunk else 0.17
	var node := Node3D.new()
	node.set_meta("spot", i)
	add_child(node)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var from := Vector3(-long * 0.5, 0, 0)
	var to := Vector3(long * 0.5, 0, 0)
	m.land._limb(v, n, c, from, to, fat, fat * 0.66, 9 if trunk else 7, Color(0.38, 0.33, 0.27))
	for e: Array in [[from, fat, Vector3.LEFT], [to, fat * 0.66, Vector3.RIGHT]]:      # broken ends, pale inside
		m.land._limb(v, n, c, e[0], e[0] + e[2] * 0.03, e[1], 0.0, 9 if trunk else 7, Color(0.56, 0.45, 0.3))
	for k in (7 if trunk else 4):      # stubs of what grew from it
		var u := r.randf_range(0.1, 0.9)
		var foot := from.lerp(to, u)
		var out := Vector3(r.randf_range(-0.3, 0.6), r.randf_range(0.2, 0.9), r.randf_range(-0.8, 0.8)).normalized()
		m.land._limb(v, n, c, foot, foot + out * r.randf_range(0.2, 0.55) * (1.3 if trunk else 1.0), fat * 0.25, 0.01, 4, Color(0.4, 0.35, 0.28))
	if trunk:      # moss along the top of it
		for k in 90:
			var u := r.randf()
			var round_ := r.randf_range(-0.9, 0.9)
			m.land._leaf(v, n, c, from.lerp(to, u) + Vector3(0, cos(round_), sin(round_)) * lerpf(fat, fat * 0.66, u), Vector3(0, cos(round_), sin(round_)), 0.07, r, Color(0.3, 0.42, 0.14).lerp(Color(0.45, 0.5, 0.18), r.randf()))
	_mesh(node).mesh = Shape.surface(v, n, c)
	var solid := _body(node, 1, "bough", node, Vector3(long, fat + 0.22, fat * 1.8))
	_body(node, 16, "bough", node, Vector3(long, fat + 0.4, fat * 2.4), Vector3(0, 0.08, 0))
	s.bough = {node = node, solid = solid, a = a, b = b, long = long, fat = fat, lift = [a.y - _ground(a), b.y - _ground(b)], heaves = 5 if trunk else 3, left = 5 if trunk else 3, moved = false}
	_lay(s.bough)

## A rope of old growth wound round the trunk.
func _tie(i: int, k: int, u: float, r: RandomNumberGenerator) -> void:
	var s: Dictionary = spots[i]
	var b: Dictionary = s.bough
	var fat: float = b.fat
	var x: float = -s.side * u
	var along: float = (x - (-s.side * 1.6 - 2.2)) / 4.4
	var mid := Vector3(x, lerpf(0.16, 0.26, along), lerpf(-0.4, 0.5, along))
	var run: Vector3 = s.at.basis.inverse() * ((b.b - b.a) as Vector3).normalized()
	var out := Vector3.UP.cross(run).normalized()
	var p := _piece(0, false, mid, mid + Vector3(0, fat, 0))
	var q := _piece(1, false, mid - out * fat, mid - out * fat * 1.5)
	for turn in 3:
		var last := Vector3.ZERO
		for j in 11:
			var a := -0.3 + j * (PI + 0.6) / 10.0
			var at := mid + run * (turn * 0.09 - 0.09 + j * 0.006) + (out * cos(a) + Vector3.UP * sin(a)) * (fat + 0.03 + turn * 0.008)
			var on: Dictionary = p if j > 5 else q
			if j:
				m.land._limb(on.v, on.n, on.c, last, at, 0.022, 0.022, 4, Color(0.3, 0.24, 0.14).lerp(Color(0.34, 0.33, 0.16), turn * 0.5))
			if j % 3 == 1:
				m.land._leaf(on.v, on.n, on.c, at + out * cos(a) * 0.03, at - mid, 0.09, r, Color(0.23, 0.38, 0.14))
			last = at
	_clump(i, "tie%d" % k, [p, q], mid + Vector3(0, fat * 0.7, 0), Vector3(0.4, 0.55, fat * 2.0 + 0.3), 0.0, 2, false, true)

# ---- small things to find ----

func _find(i: int) -> void:
	var s: Dictionary = spots[i]
	var root: Node3D = s.root
	var u := func(across: float, y: float, z: float) -> Vector3:
		return Vector3(-s.side * across, _ground(s.at * Vector3(-s.side * across, 0, z)) - s.at.origin.y + y, z)
	match s.kind:
		"stone":      # an old waymark, worn round, with a ring and a stroke cut in each face
			var stone := Node3D.new()
			stone.position = u.call(-0.4, 0.0, 0.2)
			stone.rotation = Vector3(0.05, 0.25, -s.side * 0.09)
			root.add_child(stone)
			var grey := Color(0.53, 0.52, 0.47)
			Shape.box(stone, Vector3(0.3, 0.62, 0.17), grey, Vector3(0, 0.27, 0))
			Shape.put(stone, Shape.tube(0.15, 0.15, 0.17, 12), grey, Vector3(0, 0.58, 0), Vector3(90, 0, 0))
			for face: float in [-1.0, 1.0]:
				var ring := TorusMesh.new()
				ring.inner_radius = 0.055
				ring.outer_radius = 0.078
				Shape.put(stone, ring, Color(0.2, 0.2, 0.18), Vector3(0, 0.53, face * 0.083), Vector3(90, 0, 0), Vector3(1, 0.4, 1))
				Shape.box(stone, Vector3(0.024, 0.2, 0.008), Color(0.2, 0.2, 0.18), Vector3(0, 0.34, face * 0.086))
			Shape.put(stone, Shape.blob(0.3, 2), Color(0.32, 0.42, 0.16), Vector3(0.04, 0.71, 0), Vector3.ZERO, Vector3(0.22, 0.07, 0.17))
			Shape.put(stone, Shape.blob(0.3, 1), Color(0.3, 0.38, 0.15), Vector3(-0.1, 0.05, 0.08), Vector3.ZERO, Vector3(0.24, 0.14, 0.2))
			_block(root, Vector3(0.3, 0.8, 0.2), stone.position + Vector3(0, 0.4, 0))
		"wheel":      # a cart wheel, gone into the ground where it broke
			var wheel := Node3D.new()
			wheel.position = u.call(-0.55, 0.28, -0.1)
			wheel.rotation = Vector3(0.0, 0.2, s.side * 0.22)
			root.add_child(wheel)
			var wood := Color(0.4, 0.33, 0.24)
			Shape.rod(wheel, Vector3(-0.11, 0, 0), Vector3(0.11, 0, 0), 0.09, 0.08, wood.darkened(0.2))
			for k in 12:
				var a := TAU * k / 12.0
				var out := Vector3(0, sin(a), cos(a))
				var next_ := Vector3(0, sin(a + TAU / 12.0), cos(a + TAU / 12.0))
				if k != 2 and k != 3:
					Shape.rod(wheel, out * 0.56, next_ * 0.56, 0.04, 0.04, wood)
				if k != 3:
					Shape.rod(wheel, out * 0.08, out * (0.34 if k == 2 else 0.54), 0.026, 0.022, wood.lightened(0.08))
			_block(root, Vector3(0.14, 0.9, 0.9), wheel.position)
		"nest":       # low in a fork: last year's, with what never hatched
			var at: Vector3 = u.call(-0.25, 0.0, 0.3)
			var wood := Color(0.36, 0.3, 0.23)
			Shape.rod(root, at, at + Vector3(0, 0.4, 0), 0.04, 0.03, wood)
			for x: float in [-0.14, 0.15]:
				Shape.rod(root, at + Vector3(0, 0.38, 0), at + Vector3(x, 0.66, x * 0.4), 0.028, 0.012, wood)
			var cup := at + Vector3(0, 0.49, 0)
			var r := RandomNumberGenerator.new()
			r.seed = 6
			for k in 70:
				var a := r.randf() * TAU
				var rad := r.randf_range(0.065, 0.11)
				var p := cup + Vector3(cos(a) * rad, r.randf_range(-0.035, 0.035), sin(a) * rad)
				Shape.rod(root, p, p + Vector3(-sin(a), r.randf_range(-0.3, 0.3), cos(a)) * 0.09, 0.006, 0.004, Color(0.52, 0.43, 0.26).darkened(r.randf() * 0.3), 4)
			Shape.put(root, Shape.blob(0.2, 2), Color(0.33, 0.36, 0.18), cup + Vector3(0, -0.04, 0), Vector3.ZERO, Vector3(0.17, 0.05, 0.17))
			for k in 3:
				Shape.put(root, Shape.blob(0.0), Color(0.33, 0.66, 0.72), cup + Vector3(cos(k * 2.1) * 0.028, 0.0, sin(k * 2.1) * 0.028), Vector3(0, k * 60.0, 25), Vector3(0.032, 0.033, 0.044))
		"shoe":       # nailed to an old post, for luck or for whoever lost it
			var at: Vector3 = u.call(-0.35, 0.0, -0.3)
			Shape.rod(root, at + Vector3(0, -0.2, 0), at + Vector3(0.02, 0.95, 0), 0.085, 0.07, Color(0.44, 0.39, 0.31))
			for face: float in [-1.0, 1.0]:
				for k in 8:
					var a := -0.75 + k * (PI + 1.5) / 8.0
					var b := -0.75 + (k + 1) * (PI + 1.5) / 8.0
					var c := at + Vector3(0.02, 0.72, face * 0.082)
					Shape.rod(root, c + Vector3(cos(a), sin(a), 0) * 0.065, c + Vector3(cos(b), sin(b), 0) * 0.065, 0.012, 0.012, Color(0.34, 0.2, 0.13), 5)
			_block(root, Vector3(0.16, 1.0, 0.16), at + Vector3(0, 0.5, 0))
		"robin":
			var stick: Vector3 = u.call(1.9, 0.0, -1.45)      # an old stake by the way, its favourite
			Shape.rod(root, stick + Vector3(0, -0.2, 0), stick + Vector3(0.03, 0.85, 0.0), 0.045, 0.035, Color(0.42, 0.36, 0.28))
			_robin(i, [stick + Vector3(0.03, 0.85, 0), u.call(3.0, 1.32, 0.1), u.call(1.9, 0.02, 0.9), u.call(0.6, 0.02, 0.2)])

# ---- cutting ----

func _cut(n: Node3D, at: Vector3) -> void:
	var c: Dictionary = clumps.get(n, {})
	if c.is_empty():
		return
	var s: Dictionary = spots[c.i]
	c.done += 1
	var gone := _take_pieces(c, s.root.to_local(at))
	for p: Dictionary in gone:
		_fall(s, p)
	_sound("knock", randf_range(1.55, 1.85))
	_sound("rustle", randf_range(0.85, 1.25))
	_shreds(at, 26 if c.done >= c.cuts else 12)
	if c.done >= c.cuts:
		if m.target == n:
			m._drop_sight()
		_down(n)
		_sound("knock", 0.7)
	else:
		_shape(c)
		var tw := n.create_tween()
		tw.tween_property(n, "rotation:x", randf_range(0.03, 0.06), 0.06)
		tw.tween_property(n, "rotation:x", 0.0, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	_keep(c)
	if robin and robin.spot == c.i:
		robin.cuts += 1
		robin.stir = true
	_check()

func _down(n: Node3D) -> void:
	spots[clumps[n].i].clumps.erase(n)
	clumps.erase(n)
	n.queue_free()

## What this cut takes off: an even share of what is left, nearest where the hook fell.
## Cut a stem low and the top comes away with it.
func _take_pieces(c: Dictionary, at: Vector3) -> Array:
	var quota := ceili(c.pieces.size() / float(maxi(1, c.cuts - c.done + 1)))
	var gone := []
	while gone.size() < quota and not c.pieces.is_empty():
		var best: Dictionary = c.pieces[0]
		for p: Dictionary in c.pieces:
			if at.distance_squared_to(p.mid) < at.distance_squared_to(best.mid):
				best = p
		for p: Dictionary in c.pieces.duplicate():
			if is_same(p, best) or (not best.upper and p.stem == best.stem):
				c.pieces.erase(p)
				gone.append(p)
	return gone

## A cut stem drops, lies flat and is kicked aside, off the line of the way.
func _fall(s: Dictionary, p: Dictionary) -> void:
	var v: PackedVector3Array = p.v.duplicate()
	for k in v.size():
		v[k] -= p.base
	var i := _mesh(s.root)
	i.mesh = Shape.surface(v, p.n, p.c)
	i.position = p.base
	var run: Vector3 = (p.mid - p.base).normalized()
	var flat := Vector3(run.x, 0, run.z)
	flat = flat.normalized() if flat.length() > 0.05 else Vector3.RIGHT
	var across: float = clampf(-s.side * p.base.x - randf_range(0.9, 1.6), -2.1, -0.5) if absf(p.base.x) < 1.8 else -s.side * p.base.x
	var to := Vector3(-s.side * across, 0, p.base.z + randf_range(-0.35, 0.35))
	to.y = _ground(s.at * to) - s.at.origin.y + randf_range(0.03, 0.12)
	var turn := Quaternion(run, flat) if run.distance_to(flat) > 0.01 else Quaternion()
	var tw := i.create_tween()
	tw.tween_property(i, "quaternion", turn, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(i, "position", Vector3(p.base.x, to.y + 0.1, p.base.z), 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_interval(0.25)
	tw.tween_property(i, "position", to, 0.35).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		_litter(s, i)
		i.queue_free())

## All that has fallen at one thicket is one mesh, trodden flat.
func _litter(s: Dictionary, i: MeshInstance3D) -> void:
	var l: Array = s.litter
	var a: Array = i.mesh.surface_get_arrays(0)
	for q: Vector3 in a[Mesh.ARRAY_VERTEX]:
		var p := i.transform * q
		p.y = i.position.y + (p.y - i.position.y) * 0.4
		l[0].append(p)
	l[1].append_array(a[Mesh.ARRAY_NORMAL])
	l[2].append_array(a[Mesh.ARRAY_COLOR])
	if l[3] == null:
		l[3] = _mesh(s.root)
	l[3].mesh = Shape.surface(l[0], l[1], l[2])

func _shreds(at: Vector3, many: int) -> void:
	var p := CPUParticles3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.05, 0.035)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 0.52, 0.2)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	q.material = mat
	p.mesh = q
	p.amount = many
	p.one_shot = true
	p.explosiveness = 0.95
	p.lifetime = 0.9
	p.direction = Vector3.UP
	p.spread = 80.0
	p.initial_velocity_min = 0.6
	p.initial_velocity_max = 2.2
	p.gravity = Vector3(0, -5.0, 0)
	p.angle_min = -180.0
	p.angle_max = 180.0
	p.angular_velocity_min = -400.0
	p.angular_velocity_max = 400.0
	p.position = at
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.3).timeout.connect(p.queue_free)

func _sound(what: String, pitch: float) -> void:
	var a: AudioStreamPlayer = m.sound[what]
	a.pitch_scale = pitch
	a.play()

# ---- the fallen wood ----

func _ground(p: Vector3) -> float:
	return m.land.height(p.x, p.z)

func _lay(b: Dictionary) -> void:
	var x: Vector3 = ((b.b - b.a) as Vector3).normalized()
	var z := x.cross(Vector3.UP).normalized()
	b.node.transform = Transform3D(Basis(x, z.cross(x), z), (b.a + b.b) * 0.5)

## Out of the line of the horse.
func _aside(i: int) -> bool:
	var b: Dictionary = spots[i].bough
	return b.is_empty() or _off(i, b.a, b.b) > WIDE + float(b.fat)

## How far a pole lying from `a` to `b` is from the middle of the way near thicket `i`.
func _off(i: int, a: Vector3, b: Vector3) -> float:
	var at: Vector3 = spots[i].at.origin
	var k := _nearest(Vector2(at.x, at.z))
	var least := INF
	for j in range(maxi(k - 8, 0), mini(k + 8, way.size() - 1)):
		var pts := Geometry2D.get_closest_points_between_segments(Vector2(a.x, a.z), Vector2(b.x, b.z), way[j], way[j + 1])
		least = minf(least, pts[0].distance_to(pts[1]))
	return least

## Where it can lie out of the way: lengthways beside it, as near as is clear.
func _home(i: int) -> Array:
	var s: Dictionary = spots[i]
	var half: Vector3 = s.at.basis.z * float(s.bough.long) * 0.5
	var mid: Vector3 = s.at.origin
	for u: float in [2.1, 2.5, 2.9, 3.3, 3.8, 4.4]:
		mid = s.at * Vector3(s.side * u, 0.2, 0.3)
		if _off(i, mid - half, mid + half) > WIDE + float(s.bough.fat) + 0.15:
			break
	return [mid, atan2(half.z, half.x)]

## One heave swings it further round, until it lies along the side of the way. `all` takes it there at once.
func _heave(i: int, all := false) -> void:
	var s: Dictionary = spots[i]
	var b: Dictionary = s.bough
	_sound("knock", 0.65 if s.kind == "trunk" else 0.8)
	if b.left <= 0:
		_nudge(b)
		return
	b.moved = true
	var goal := _home(i)
	var home: Vector3 = goal[0]
	var mid: Vector3 = (b.a + b.b) * 0.5
	var run: Vector3 = b.b - b.a
	var from := atan2(run.z, run.x)
	var want: float = goal[1]
	if absf(angle_difference(from, want)) > PI * 0.5:
		want += PI
	for share: float in [1.0 if all else 1.0 / b.left, 1.0]:
		var to := mid.lerp(home, share)
		var turn := lerp_angle(from, want, share)
		var half := Vector3(cos(turn), 0, sin(turn)) * float(b.long) * 0.5
		b.a = to - half
		b.b = to + half
		b.left = 0 if share == 1.0 else b.left - 1
		if _off(i, b.a, b.b) < NEARLY:
			break
	b.a.y = _ground(b.a) + b.lift[0]
	b.b.y = _ground(b.b) + b.lift[1]
	var was: Transform3D = b.node.transform
	_lay(b)
	var now: Transform3D = b.node.transform
	b.node.transform = was
	var tw: Tween = b.node.create_tween()
	tw.tween_method(func(k: float) -> void:
		var at: Transform3D = was.interpolate_with(now, k)
		at.origin.y += sin(k * PI) * 0.12
		b.node.transform = at, 0.0, 1.0, 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_keep_bough(i)
	_check()

func _nudge(b: Dictionary) -> void:
	var tw: Tween = b.node.create_tween()
	var home: float = (b.a.y + b.b.y) * 0.5
	tw.tween_property(b.node, "position:y", home + 0.04, 0.08)
	tw.tween_property(b.node, "position:y", home, 0.25).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)

## Or take hold of the nearer end and walk it off.
func _take(i: int, at: Vector3) -> void:
	var b: Dictionary = spots[i].bough
	drag = {i = i, end = "a" if at.distance_to(b.a) < at.distance_to(b.b) else "b"}
	m.player.add_collision_exception_with(b.solid)
	m._drop_sight()
	_sound("rustle", 0.7)

func _drag(dt: float) -> void:
	var i: int = drag.i
	var b: Dictionary = spots[i].bough
	var other := "b" if drag.end == "a" else "a"
	var hand: Vector3 = m.player.position + Basis(Vector3.UP, m.yaw) * Vector3(0.3, 0.0, -0.9)
	var end: Vector3 = b[drag.end]
	var gap := Vector2(hand.x - end.x, hand.z - end.z)
	if gap.length() > 5.0:
		_drop()
		return
	m.player.position.x = lerpf(m.last_pos.x, m.player.position.x, 0.55)      # it is heavy going
	m.player.position.z = lerpf(m.last_pos.z, m.player.position.z, 0.55)
	gap = gap.limit_length(dt * 1.7)
	end += Vector3(gap.x, 0, gap.y)
	end.y = move_toward(b[drag.end].y, _ground(end) + 1.0, dt * 1.5)
	var tail: Vector3 = b[other] - end
	tail.y = 0.0
	var far := Vector3(end.x, 0, end.z) + tail.normalized() * float(b.long)
	far.y = _ground(far) + float(b.fat)
	b[drag.end] = end
	b[other] = far
	b.moved = true
	b.left = b.heaves
	_lay(b)

## Your hands on the end of it. main.gd asks every frame that they hold nothing of its own.
func grasp() -> bool:
	if not drag:
		return false
	var b: Dictionary = spots[drag.i].bough
	var end: Vector3 = b[drag.end]
	var along: Vector3 = (b["b" if drag.end == "a" else "a"] - end).normalized()
	var at: Vector3 = m.cam.to_local(end + along * 0.1)
	at = at.limit_length(1.0) if at.z < -0.25 else Vector3(0.24, -0.5, -0.8)
	m.hands.carry(at, b.fat, b.heaves > 3, m.cam.global_basis.inverse() * along)
	return true

func _drop() -> void:
	var i: int = drag.i
	var b: Dictionary = spots[i].bough
	b.a.y = _ground(b.a) + b.lift[0]
	b.b.y = _ground(b.b) + b.lift[1]
	_lay(b)
	drag = {}
	_sound("knock", 0.55)
	if not _aside(i) and _off(i, b.a, b.b) >= NEARLY:
		_heave(i, true)
	get_tree().create_timer(0.8).timeout.connect(func() -> void: m.player.remove_collision_exception_with(b.solid))
	_keep_bough(i)
	_check()

# ---- what is remembered, and what comes of it ----

func _kept() -> Dictionary:
	return m.tale.kept.get_or_add("thicket", {cut = {}, bough = {}})

func _keep(c: Dictionary) -> void:
	_kept().cut[c.key] = c.done

func _keep_bough(i: int) -> void:
	var b: Dictionary = spots[i].bough
	_kept().bough[i] = [b.a, b.b, b.left]

## As you left it, should the world be built again.
func _recall() -> void:
	var done: bool = m.tale.has("helped", {who = "bram"})
	var k := _kept()
	for n: Node3D in clumps.keys():
		var c: Dictionary = clumps[n]
		var cuts: int = c.cuts if done and (c.lane or c.tie) else k.cut.get(c.key, 0)
		while c.done < cuts:
			c.done += 1
			_take_pieces(c, c.centre + Vector3.UP)
		if c.done >= c.cuts:
			_down(n)
		elif c.done:
			_shape(c)
	for i in spots.size():
		var b: Dictionary = spots[i].bough
		if b.is_empty():
			continue
		if k.bough.has(i):
			b.a = k.bough[i][0]
			b.b = k.bough[i][1]
			b.left = k.bough[i][2]
			b.moved = true
			_lay(b)
		elif done:
			_heave(i, true)

func _check() -> void:
	if not drag and not m.tale.has("helped", {who = "bram"}) and open():
		m.tale.tell("helped", {who = "bram"})
		told_at = t

## Bram brings her up the way, the whole point of it, and says his piece. They set out where you cannot see them,
## and not before you are on the way yourself, nor while she has a load on.
func _fetch() -> void:
	var bram: Node3D = m.place.bram
	var horse: Node3D = m.place.horse
	var me := Vector2(m.pos.x, m.pos.z)
	var near := _nearest(me)
	if m.crew.tied or way[near].distance_to(me) > 12.0 or _seen(bram.position) or _seen(horse.position):
		return
	var from := -1
	for by: int in [-1, 1]:                   # up from the pack path if it can be
		var k := near
		while k + by >= 0 and k + by < way.size() and way[k].distance_to(me) < 22.0:
			k += by
		if way[k].distance_to(me) >= 12.0 and not _seen(Vector3(way[k].x, m.land.height(way[k].x, way[k].y), way[k].y)):
			from = k
			break
	if from < 0:
		return
	bringing = true
	told_at = -1.0
	var step := 1 if from < near else -1
	walk = {at = from, step = step, took = 0.0, said = 0.0, speed = bram.speed}
	for p: Array in [[bram, from + step * 3], [horse, from]]:
		var w := way[clampi(p[1], 0, way.size() - 1)]
		p[0].position = Vector3(w.x, m.land.height(w.x, w.y), w.y)
		p[0].goal = Vector3.INF
	bram.speed = horse.speed

func _seen(p: Vector3) -> bool:
	return p.distance_to(m.cam.global_position) < 60.0 and m.cam.is_position_in_frustum(p + Vector3.UP)

func _nearest(p: Vector2) -> int:
	var k := 0
	for j in way.size():
		if way[j].distance_squared_to(p) < way[k].distance_squared_to(p):
			k = j
	return k

func _speak() -> void:
	bringing = true
	walk.kept = false
	walk.said = 6.0
	m.place.bram.turn_to(m.pos)
	m.place.bram.say(LINE, 6.0)

func _walk_up(dt: float) -> void:
	var bram: Node3D = m.place.bram
	var horse: Node3D = m.place.horse
	if walk.said > 0.0:
		walk.said -= dt
		if walk.said <= 2.0:
			bringing = false
		return
	walk.took += dt
	var me := Vector2(m.pos.x, m.pos.z)
	var near := _nearest(me)
	var off := Vector2(bram.position.x, bram.position.z).distance_to(me)
	var there: bool = off < 3.2 or (near - walk.at) * walk.step <= 2
	if there or walk.took > 45.0:
		bram.goal = Vector3.INF
		horse.goal = Vector3.INF
		bram.speed = walk.speed
		if off < 8.0:
			_speak()
		else:                  # you have gone off: he keeps it until you next come up to him
			bringing = false
			walk.kept = true
		return
	if not horse.moving():
		walk.at = clampi(walk.at + walk.step, 0, way.size() - 1)
		horse.go(way[walk.at].x, way[walk.at].y)
		var w := way[clampi(walk.at + walk.step * 3, 0, way.size() - 1)]
		bram.go(w.x, w.y)

# ---- the robin ----

func _robin(i: int, perches: Array) -> void:
	var bird := Node3D.new()
	bird.visible = false
	spots[i].root.add_child(bird)
	var brown := Color(0.35, 0.27, 0.17)
	var red := Color(0.82, 0.33, 0.12)
	var body := Node3D.new()
	bird.add_child(body)
	Shape.put(body, Shape.blob(0.0), brown, Vector3(0, 0.075, 0.005), Vector3(22, 0, 0), Vector3(0.082, 0.08, 0.118))
	Shape.put(body, Shape.blob(0.0), red, Vector3(0, 0.082, -0.027), Vector3.ZERO, Vector3(0.068, 0.072, 0.064))
	Shape.put(body, Shape.blob(0.0), Color(0.68, 0.65, 0.57), Vector3(0, 0.05, 0.008), Vector3.ZERO, Vector3(0.06, 0.042, 0.075))
	var head := Node3D.new()
	head.position = Vector3(0, 0.122, -0.032)
	body.add_child(head)
	Shape.put(head, Shape.blob(0.0), brown, Vector3.ZERO, Vector3.ZERO, Vector3(0.058, 0.055, 0.06))
	Shape.put(head, Shape.blob(0.0), red, Vector3(0, -0.01, -0.012), Vector3.ZERO, Vector3(0.048, 0.038, 0.044))
	Shape.put(head, Shape.tube(0.007, 0.0, 0.026, 5), Color(0.14, 0.11, 0.08), Vector3(0, 0.0, -0.038), Vector3(-90, 0, 0))
	for x: float in [-0.024, 0.024]:
		Shape.put(head, Shape.blob(0.0), Color(0.03, 0.02, 0.02), Vector3(x, 0.006, -0.018), Vector3.ZERO, Vector3.ONE * 0.012)
	var tail := Shape.box(body, Vector3(0.03, 0.008, 0.07), brown.darkened(0.2), Vector3(0, 0.092, 0.082), Vector3(-28, 0, 0))
	var wings := []
	for x: float in [-1.0, 1.0]:
		var w := Node3D.new()
		w.position = Vector3(x * 0.032, 0.09, 0.0)
		body.add_child(w)
		Shape.put(w, Shape.blob(0.0), brown.darkened(0.15), Vector3(x * 0.008, -0.008, 0.025), Vector3(8, 0, 0), Vector3(0.022, 0.042, 0.096))
		wings.append(w)
		Shape.rod(body, Vector3(x * 0.016, 0.045, 0.0), Vector3(x * 0.02, 0.0, -0.006), 0.0035, 0.003, Color(0.22, 0.15, 0.1), 4)
	var song := AudioStreamPlayer3D.new()
	song.stream = _chirp()
	song.volume_db = -8.0
	song.unit_size = 4.0
	bird.add_child(song)
	robin = {spot = i, node = bird, body = body, head = head, tail = tail, wings = wings, song = song, perches = perches, on = -1,
		cuts = 0, stir = false, wait = 0.0, fly = {}, sang = 0.0}

## A few quick falling and rising notes.
static func _chirp() -> AudioStreamWAV:
	var rate := 22050
	var data := PackedByteArray()
	var phase := 0.0
	for note: Array in [[4200.0, 5300.0, 0.07], [0.0, 0.0, 0.05], [5600.0, 3600.0, 0.1], [0.0, 0.0, 0.04], [3900.0, 4700.0, 0.05], [3900.0, 4700.0, 0.05]]:
		var n := int(rate * float(note[2]))
		for k in n:
			var u := k / float(n)
			phase += TAU * lerpf(note[0], note[1], u) / rate
			var v := sin(phase) * sin(PI * u) * (0.35 if note[0] > 0.0 else 0.0)
			data.resize(data.size() + 2)
			data.encode_s16(data.size() - 2, int(v * 32767.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = rate
	w.data = data
	return w

func _flit(to: int) -> void:
	var r := robin
	var from: Vector3 = r.node.position
	if r.on < 0:          # arriving out of the wood
		from = r.perches[0] + Vector3(-spots[r.spot].side * 4.0, 2.6, 5.0)
	r.on = to
	r.node.visible = true
	var goal: Vector3 = r.perches[to]
	r.fly = {from = from, to = goal, t = 0.0, long = maxf(0.3, from.distance_to(goal) / 4.5)}
	r.node.rotation.y = atan2(from.x - goal.x, from.z - goal.z)

## It comes once you have made a start, watches, and moves off if you crowd it.
func _watch(dt: float) -> void:
	var r := robin
	var root: Node3D = spots[r.spot].root
	var eye: Vector3 = root.to_local(m.cam.global_position)
	var far := eye.distance_to(r.perches[0])
	if not r.node.visible:
		if r.cuts >= 3 and far < 14.0:
			_flit(0)
		return
	if r.fly:
		var f: Dictionary = r.fly
		f.t = minf(1.0, f.t + dt / f.long)
		var k: float = smoothstep(0.0, 1.0, f.t)
		r.node.position = f.from.lerp(f.to, k) + Vector3(0, sin(PI * k) * 0.45 + absf(sin(k * 9.0)) * 0.05, 0)
		for i in 2:
			r.wings[i].rotation.z = (i * 2.0 - 1.0) * (0.9 + 0.9 * sin(t * 55.0))
		if f.t >= 1.0:
			r.fly = {}
			r.wait = 1.0
			for w: Node3D in r.wings:
				w.rotation.z = 0.0
			if far > 18.0:
				r.node.visible = false
				r.on = -1
				r.cuts = 3
		return
	r.wait -= dt
	r.sang -= dt
	var to: Vector3 = eye - r.node.position
	var face := atan2(-to.x, -to.z)
	r.node.rotation.y = lerp_angle(r.node.rotation.y, face + 0.9, dt * 3.0)        # side on, one eye on you
	r.head.rotation.y = lerp_angle(r.head.rotation.y, clampf(angle_difference(r.node.rotation.y, face), -1.2, 1.2), dt * 9.0)
	r.head.rotation.z = 0.35 * signf(sin(t * 0.7)) if sin(t * 1.9) > 0.6 else 0.0
	r.tail.rotation.x = -0.5 - 0.5 * maxf(0.0, sin(t * 2.3) * sin(t * 13.0))
	r.body.position.y = absf(sin(t * 16.0)) * 0.025 if r.stir and r.wait > 0.0 else 0.0
	if far > 18.0:
		_flit(0)
	elif Vector2(to.x, to.z).length() < 1.3:
		var best := 0
		for i in r.perches.size():
			if eye.distance_to(r.perches[i]) > eye.distance_to(r.perches[best]):
				best = i
		if best != r.on:
			_flit(best)
	elif r.stir and r.wait <= 0.0:
		r.stir = false
		if r.cuts % 5 == 0:
			# down to see what was turned up, if the ground there is clear
			var may: Array = range(3) if clumps.keys().any(func(n: Node3D) -> bool: return clumps[n].i == r.spot and clumps[n].lane) else range(4)
			var pick: int = may.pick_random()
			if pick != r.on:
				_flit(pick)
		else:
			r.wait = 0.5
	elif r.wait <= 0.0:
		r.wait = randf_range(1.5, 4.0)
		if r.sang <= 0.0 and randf() < 0.45:
			r.sang = 5.0
			r.song.play()

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	t += dt
	if drag:
		_drag(dt)
	if told_at >= 0.0 and t - told_at > 2.0:
		_fetch()
	if bringing:
		_walk_up(dt)
	elif walk.get("kept", false) and not m.crew.tied and m.place.bram.position.distance_to(m.pos) < 5.0:
		_speak()
	if robin:
		_watch(dt)
