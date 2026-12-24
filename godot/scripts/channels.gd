extends Node3D
## Thomas’s father’s grips, silted up, west of the third jam. The rules are in logic/channels.gd; this shows them,
## lends you the spade off the gate, and digs alongside you as Thomas.

const Rules := preload("res://logic/channels.gd")
const Shape := preload("res://scripts/shape.gd")
const Talk := preload("res://logic/talk.gd")

const GATE := Vector2(-2.5, -301.0)
const JAM := 2                  # which of layout.jams this belongs to
const OWN := {ditches = 0.27, leak_to = -0.35}     # this jam's water: prodding hardly draws it, and the ditches carry little
const COMES := 75.0             # how near you come before Thomas is there
const YOUR_PACE := 1.1          # seconds a spadeful takes you, at the least
const HIS_PACE := TAU / 1.3     # and him: two of the thrusts a man with a rod makes in folk.gd
const WIDE := 1.9               # how far either side of the middle the ground is cut
const EARTH := Color(0.3, 0.22, 0.14)

const TALK := [
	"Father cut these with one bad arm. Never said which.",
	"Blue clay. He called it the devil’s butter.",
	"A spit at a time. No sense hurrying a hole.",
	"Throw it well back, or it only walks in again.",
	"I was no taller than the spade when he cut this.",
	"Mind your back. You’re only lent the one.",
	"Rushes love a choked grip. So do frogs.",
	"Thirty year since I saw water in this.",
	"The frogs won’t thank us.",
	"My wife says I dig like a man expecting treasure. Found a spoon once.",
]

var m: Node3D
var land: Node3D
var rules := Rules.new()
var here := false               # this is our valley, and there is something to show
var nodes: Array[Node3D] = []   # one per length
var heaps: Array[MeshInstance3D] = []
var thrown: Array[float] = []   # how much spoil lies on each, 0 to 1. Washing silt back takes none of it away.
var lined: Array[MeshInstance3D] = []
var beds: Array[MeshInstance3D] = []
var water: Array[MeshInstance3D] = []
var rushes: Array = []          # of Array[Node3D]
var damp: Array = []
var shown: Array[float] = []    # fill as last drawn
var shown_y: Array[float] = []
var orig: PackedFloat32Array
var cells := {}                 # cell -> [[length, how far along, how much it cuts], ...]
var mine: Array = []            # per length, the cells it touches
var tiles: Array = []           # the land’s ground meshes we have to bend
var gate_spade: Node3D
var tuft: ArrayMesh

var have := false               # the spade is lent to you
var spade: Node3D               # our own, for while hands.gd has none
var rest := 0.0                 # until you can throw another spadeful
var mine_now := -1              # the length you last dug
var since := 99.0
var tomas: Node3D
var his_spade: Node3D           # takes the place of a rod in folk.gd, so that his hands hold it
var his := "away"               # away, waiting, digging, done, gone, mowing
var at_length := -1
var stroke := 0.0               # how far through a spadeful he is
var chat := 25.0
var waited := 0.0
var greeted := false
var days: GDScript              # logic/days.gd, if there is one
var lines_said := 0
var through := {}
var base := 0.0                 # the third jam’s own ditches
var site: Node3D                # that jam
var told_tool := 0.0

func _ready() -> void:
	land = m.land
	var jams: Array = land.layout.jams
	here = jams.size() > JAM and absf(float(jams[JAM][1]) + 330.0) < 1.0
	if not here:
		return
	if m.tale.kept.has("channels"):
		rules.unpack(m.tale.kept["channels"])
	site = m.place.sites[JAM]
	for k: String in OWN:        # unless site.gd has come to say so itself
		if not site.how.get("rules", {}).has(k):
			site.jam.set(k, OWN[k])
	base = site.jam.ditches
	tomas = m.folk("tomas")
	m.tale.told.connect(_heard)
	orig = land.high.duplicate()
	_survey()
	_take_tiles()
	tuft = _tuft()
	for i in rules.lengths.size():
		_length(i)
	_carve(range(rules.lengths.size()))
	for i in rules.lengths.size():
		_dress(i)
	_gate()
	for g: String in Rules.GRIPS:
		through[g] = rules.through(g)
	if "lent" in m.hands and "spade" in m.hands.lent:
		have = true
		_show_spade(false)

# ---- where things lie ----

func _line(i: int, t: float) -> Vector2:
	return rules.lengths[i].a.lerp(rules.lengths[i].b, t)

## The side the spoil goes: away from the stream.
func _side(i: int) -> Vector2:
	var n: Vector2 = (rules.lengths[i].b - rules.lengths[i].a).normalized().orthogonal()
	return -n if n.x > 0.0 else n

## Straight across at `t`, turning at the ends to meet the lengths above and below.
func _across(i: int, t: float) -> Vector2:
	var p: Dictionary = rules.lengths[i]
	var side := _side(i)
	var next: int = p.down if t > 0.5 else (p.ups[0] if not p.ups.is_empty() else -1)
	if next < 0 or rules.lengths[next].grip != p.grip:
		return side
	var other := _side(next)
	var both := (side + other * signf(side.dot(other))).normalized()
	return side.lerp(both, absf(t - 0.5) * 2.0)

## The ground as it was before anyone touched it.
func _was(p: Vector2) -> float:
	var u: float = p.x - land.X0
	var v: float = p.y - land.Z0
	var i := int(u)
	var k: int = int(v) * land.W + i
	u -= i
	v -= int(v)
	return lerpf(lerpf(orig[k], orig[k + 1], u), lerpf(orig[k + land.W], orig[k + land.W + 1], u), v)

## Every metre of ground near a length, and how much that length has to say about it.
func _survey() -> void:
	for i in rules.lengths.size():
		var p: Dictionary = rules.lengths[i]
		var a: Vector2 = p.a
		var b: Vector2 = p.b
		var box := Rect2(a, Vector2.ZERO).expand(b).grow(WIDE)
		var touched: Array[int] = []
		for z in range(floori(box.position.y), ceili(box.end.y) + 1):
			for x in range(floori(box.position.x), ceili(box.end.x) + 1):
				var at := Vector2(x, z)
				var on := Geometry2D.get_closest_point_to_segment(at, a, b)
				var d := at.distance_to(on)
				if d >= WIDE:
					continue
				var k: int = (z - land.Z0) * land.W + x - land.X0
				if not cells.has(k):
					cells[k] = []
				cells[k].append([i, clampf(on.distance_to(a) / a.distance_to(b), 0.0, 1.0), smoothstep(0.6, WIDE, d)])
				touched.append(k)
				if d < 1.3:          # no grass is sown in a ditch
					land.way[k] = maxi(land.way[k], 90)
		mine.append(touched)

## The bottom of a length at `t` along it: a shallow silted hollow until dug.
func _floor(i: int, t: float) -> float:
	var p: Dictionary = rules.lengths[i]
	var at := _line(i, t)
	var bed: float = land.fall(at.y) + lerpf(p.bed_a, p.bed_b, t)
	var top := _was(at)
	var y := lerpf(maxf(top - 0.2, bed), bed, rules.dug(i))
	# North of the jam the pool’s own sheet of water would show in any hole, so nothing goes below it until let in.
	if p.fill <= 0.0 and at.y < float(land.layout.jams[JAM][1]):
		y = maxf(y, _pool_y() + 0.03)
	return minf(y, top)

func _pool_y() -> float:
	return site.shown

func _carve(which: Array) -> void:
	var high: PackedFloat32Array = land.high          # shared, not copied: this writes to the land itself
	var changed := {}
	for i: int in which:
		for k: int in mine[i]:
			if changed.has(k):
				continue
			var y := orig[k]
			for c: Array in cells[k]:
				y = minf(y, lerpf(_floor(c[0], c[1]), orig[k], c[2]))
			changed[k] = absf(y - high[k]) > 0.001
			high[k] = y
	_bend(changed)
	if land.grass:
		land.grass.changed()

## The ground meshes were made before we dug. Keep hold of the ones we can reach.
func _take_tiles() -> void:
	var reach := Rect2(GATE, Vector2.ZERO)
	for p: Dictionary in rules.lengths:
		reach = reach.expand(p.a).expand(p.b)
	reach = reach.grow(WIDE + 1.0)
	for c in land.get_children():
		if not (c is MeshInstance3D and c.material_override is ShaderMaterial and c.material_override.shader.resource_path.ends_with("ground.gdshader")):
			continue
		var box: AABB = c.get_aabb()
		if box.size.x > 100.0 or not reach.intersects(Rect2(c.position.x + box.position.x, c.position.z + box.position.z, box.size.x, box.size.z)):
			continue
		var a: Array = c.mesh.surface_get_arrays(0)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var on := []                 # [vertex, cell, height over the cell]
		for n in v.size():
			var x := roundi(c.position.x + v[n].x)
			var z := roundi(c.position.z + v[n].z)
			var k: int = (z - land.Z0) * land.W + x - land.X0
			if cells.has(k):
				on.append([n, k, v[n].y - orig[k], x, z])
		if not on.is_empty():
			tiles.append({mesh = c.mesh, arrays = a, on = on})

func _bend(changed: Dictionary) -> void:
	var high: PackedFloat32Array = land.high
	for t: Dictionary in tiles:
		if not t.on.any(func(o: Array) -> bool: return changed.get(o[1], false)):
			continue
		var v: PackedVector3Array = t.arrays[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = t.arrays[Mesh.ARRAY_NORMAL]
		for o: Array in t.on:
			v[o[0]].y = high[o[1]] + o[2]
			n[o[0]] = land._up(o[3], o[4])
		t.arrays[Mesh.ARRAY_VERTEX] = v
		t.arrays[Mesh.ARRAY_NORMAL] = n
		t.mesh.clear_surfaces()
		t.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t.arrays)

# ---- what is seen ----

static func _paint() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 1.0
	mat.metallic_specular = 0.1
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat

## Earth, crumbling away into the grass at its edges. Not blended: the water must see it lying there.
static func _soil() -> StandardMaterial3D:
	var mat := _paint()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_HASH
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	return mat

## A strip of `across` by `down` points facing up, whichever way round its rows run.
func _strip(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, across: int, down: int) -> ArrayMesh:
	var index: PackedInt32Array = land._weave(across, down)
	if (v[1] - v[0]).cross(v[across] - v[0]).y > 0.0:
		index.reverse()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = index
	if not n.is_empty():
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return mesh

## Rushes: a sheaf of narrow blades, rusty at the tips.
func _tuft() -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	for k in 22:
		var foot := Vector3(r.randf_range(-0.14, 0.14), 0, r.randf_range(-0.14, 0.14))
		var lean := Vector3(foot.x * 1.6 + r.randf_range(-0.12, 0.12), r.randf_range(0.55, 1.0), foot.z * 1.6 + r.randf_range(-0.12, 0.12))
		var side := Vector3(-lean.z, 0, lean.x).normalized() * 0.014
		if side == Vector3.ZERO:
			side = Vector3(0.014, 0, 0)
		var tip := foot + lean
		var green := Color(0.3, 0.42, 0.16).lerp(Color(0.44, 0.5, 0.2), r.randf())
		for q: Array in [[foot - side, green.darkened(0.3)], [foot + side, green.darkened(0.3)], [tip, green.lerp(Color(0.62, 0.45, 0.2), r.randf())]]:
			v.append(q[0])
			c.append(q[1])
			n.append(Vector3.UP)
	return Shape.surface(v, n, c)

func _length(i: int) -> void:
	var p: Dictionary = rules.lengths[i]
	var node := Node3D.new()
	add_child(node)
	nodes.append(node)
	var r := RandomNumberGenerator.new()
	r.seed = 300 + i
	var a: Vector2 = p.a
	var b: Vector2 = p.b
	var mid := (a + b) * 0.5
	# What you click: a long box lying in the cut.
	var top := maxf(_was(a), _was(b))
	var low := minf(_floor(i, 0.0), land.fall(mid.y) + float(p.bed_b)) - 0.1
	var body := StaticBody3D.new()
	body.collision_layer = 16
	body.set_meta("kind", "grip")
	body.set_meta("thing", node)
	node.set_meta("i", i)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.7, top + 0.2 - low, a.distance_to(b) - 0.1)
	shape.shape = box
	shape.position = Vector3(mid.x, (top + 0.2 + low) * 0.5, mid.y)
	shape.rotation.y = atan2(b.x - a.x, b.y - a.y)
	body.add_child(shape)
	node.add_child(body)
	var lining := MeshInstance3D.new()
	lining.material_override = _soil()
	add_child(lining)
	lined.append(lining)
	var bed := MeshInstance3D.new()      # what lights up when you look at it
	bed.material_override = _paint()
	node.add_child(bed)
	beds.append(bed)
	var flow := MeshInstance3D.new()
	flow.material_override = land._ponds
	flow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.add_child(flow)
	water.append(flow)
	shown.append(-1.0)
	shown_y.append(0.0)

	var grow: Array[Node3D] = []
	for k in 11:
		var t := r.randf()
		var off := _side(i) * (r.randf_range(-0.75, 0.75) if k < 8 else r.randf_range(1.0, 1.5) * (-1.0 if r.randf() < 0.7 else 1.0))
		var at := _line(i, t) + off
		var u := MeshInstance3D.new()
		u.mesh = tuft
		u.material_override = land._grass if land._grass else _paint()
		u.position = Vector3(at.x, 0, at.y)
		u.rotation.y = r.randf() * TAU
		u.scale = Vector3(1.0, r.randf_range(0.7, 1.25), 1.0) * r.randf_range(0.8, 1.15)
		u.visibility_range_end = 70.0
		u.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(u)
		grow.append(u)
	rushes.append(grow)

	var wet := []
	for k in 2:
		var at := _line(i, r.randf_range(0.1, 0.9)) + _side(i) * r.randf_range(-0.35, 0.35)
		var puddle := MeshInstance3D.new()
		var v := PackedVector3Array()
		var ix := PackedInt32Array()
		v.append(Vector3.ZERO)
		for q in 9:
			var turn := q * TAU / 9.0
			v.append(Vector3(cos(turn), 0, sin(turn)) * r.randf_range(0.18, 0.45))
			ix.append_array([0, 1 + q, 1 + (q + 1) % 9])
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = v
		arrays[Mesh.ARRAY_INDEX] = ix
		puddle.mesh = ArrayMesh.new()
		puddle.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.13, 0.14, 0.1)
		mat.roughness = 0.08
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		puddle.material_override = mat
		puddle.position = Vector3(at.x, 0, at.y)
		node.add_child(puddle)
		wet.append(puddle)
	damp.append(wet)

	var heap := MeshInstance3D.new()
	var by := mid + _side(i) * 2.5
	heap.position = Vector3(by.x, land.height(by.x, by.y), by.y)
	heap.material_override = _soil()
	add_child(heap)
	heaps.append(heap)
	thrown.append(0.0)

## Everything about one length that changes as it is dug.
func _dress(i: int) -> void:
	_line_with_earth(i)
	var d := rules.dug(i)
	for c in nodes[i].get_children():
		if c is StaticBody3D:          # nothing left to do here, so it does not light up
			c.collision_layer = 0 if rules.open(i) else 16
	var grow: Array = rushes[i]
	for k in grow.size():
		var u: Node3D = grow[k]
		u.visible = k >= 8 or k >= roundi(d * 8.5)
		u.position.y = land.height(u.position.x, u.position.z) - 0.04
	for w: Node3D in damp[i]:
		w.visible = d < 0.15
		w.position.y = land.height(w.position.x, w.position.z) + 0.05
	if d > thrown[i]:
		thrown[i] = d
		heaps[i].mesh = _mound(i)
	_flow(i)

## The bank of spoil beside a length, higher and longer with each spadeful.
func _mound(i: int) -> ArrayMesh:
	var full := thrown[i]
	var along: Vector2 = (rules.lengths[i].b - rules.lengths[i].a).normalized()
	var out := _side(i)
	var r := RandomNumberGenerator.new()
	r.seed = 900 + i
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var n := PackedVector3Array()
	const ACROSS := 9
	const ROWS := 17
	var foot := heaps[i].position
	for j in ROWS:
		for k in ACROSS:
			var t := j / (ROWS - 1.0) * 2.0 - 1.0
			var w := k / (ACROSS - 1.0) * 2.0 - 1.0
			var body := clampf(1.0 - w * w - pow(absf(t), 3.0) * 0.9, 0.0, 1.0)
			var at := Vector2(foot.x, foot.z) + along * t * lerpf(0.5, 1.55, full) + out * w * lerpf(0.35, 0.62, full)
			at += Vector2(r.randf_range(-0.05, 0.05), r.randf_range(-0.05, 0.05))
			var lump := r.randf_range(0.65, 1.2)
			v.append(Vector3(at.x, land.height(at.x, at.y) - 0.03 + body * lump * lerpf(0.12, 0.42, full), at.y) - foot)
			var col := EARTH.lerp(Color(0.4, 0.32, 0.21), r.randf() * 0.8)
			col.a = smoothstep(0.0, 0.22, body)
			c.append(col)
	for j in ROWS:
		for k in ACROSS:
			var over: Vector3 = v[j * ACROSS + mini(k + 1, ACROSS - 1)] - v[j * ACROSS + maxi(k - 1, 0)]
			var on: Vector3 = v[mini(j + 1, ROWS - 1) * ACROSS + k] - v[maxi(j - 1, 0) * ACROSS + k]
			var up := on.cross(over).normalized()
			n.append(up if up.y > 0.0 else -up)
	return _strip(v, n, c, ACROSS, ROWS)

## A skin of turned earth laid on the ground of the cut, going to nothing in the grass at its edges.
func _line_with_earth(i: int) -> void:
	const ACROSS := [-1.55, -1.25, -0.95, -0.6, -0.3, 0.0, 0.3, 0.6, 0.95, 1.25, 1.55]
	const ROWS := 13
	var d := rules.dug(i)
	var r := RandomNumberGenerator.new()
	r.seed = 500 + i
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var n := PackedVector3Array()
	for j in ROWS:
		for w: float in ACROSS:
			var ends := j == 0 or j == ROWS - 1         # where the next length begins
			var at := _line(i, j / (ROWS - 1.0)) + _across(i, j / (ROWS - 1.0)) * w * (1.0 if ends else r.randf_range(0.92, 1.08))
			var out := absf(w)
			var col := Color(0.15, 0.17, 0.08).lerp(Color(0.24, 0.18, 0.125), d) if out < 0.5 else Color(0.2, 0.23, 0.1).lerp(EARTH, d)
			col = col.darkened(r.randf() * 0.2)
			col.a = 1.0 - smoothstep(lerpf(0.35, 0.8, d), lerpf(1.0, 1.5, d), out * r.randf_range(0.9, 1.1))
			v.append(Vector3(at.x, land.height(at.x, at.y) + 0.05, at.y))
			c.append(col)
			n.append(land._up(roundi(at.x), roundi(at.y)))
	lined[i].mesh = _strip(v, n, c, ACROSS.size(), ROWS)
	var bv := PackedVector3Array()
	var bc := PackedColorArray()
	var bn := PackedVector3Array()
	for k in v.size():
		if absf(ACROSS[k % ACROSS.size()]) < 0.5:      # the bottom of it alone
			bv.append(v[k] + Vector3(0, 0.006, 0))
			bc.append(Color(c[k], 1.0))
			bn.append(n[k])
	beds[i].mesh = _strip(bv, bn, bc, 3, ROWS)

## The water in a length, as far down it as it has crept.
func _flow(i: int) -> void:
	var p: Dictionary = rules.lengths[i]
	var fill: float = p.fill
	shown[i] = fill
	shown_y[i] = _pool_y()
	water[i].visible = fill > 0.01
	if fill <= 0.01:
		return
	var v := PackedVector3Array()
	var rows := 6
	for j in rows:
		var t := fill * j / (rows - 1.0)
		var y := minf(_pool_y(), _floor(i, t) + 0.22)
		for w: float in [-1.0, 0.0, 1.0]:
			var at := _line(i, t) + _across(i, t) * 0.95 * w
			v.append(Vector3(at.x, y, at.y))
	water[i].mesh = _strip(v, PackedVector3Array(), PackedColorArray(), 3, rows)

# ---- the gate and the spades ----

## A spade for ditching: a long narrow blade shod with iron, a cross handle. Lies along -z from the handle at nought.
static func _spade(parent: Node3D) -> Node3D:
	var s := Node3D.new()
	parent.add_child(s)
	var wood := Color(0.42, 0.3, 0.18)
	var iron := Color(0.2, 0.2, 0.21)
	Shape.rod(s, Vector3(0, 0, 0), Vector3(0, 0, -0.92), 0.019, 0.022, wood)
	Shape.rod(s, Vector3(-0.09, 0, 0.0), Vector3(0.09, 0, 0.0), 0.016, 0.016, wood.darkened(0.15))
	Shape.box(s, Vector3(0.14, 0.018, 0.24), wood.darkened(0.25), Vector3(0, 0, -1.01))
	Shape.box(s, Vector3(0.152, 0.024, 0.1), iron, Vector3(0, 0, -1.17))
	Shape.box(s, Vector3(0.11, 0.012, 0.06), iron.lightened(0.2), Vector3(0, 0, -1.245))
	return s

## A five-barred gate left standing by the old cut, with the spade leaning on it.
func _gate() -> void:
	gate_spade = Node3D.new()
	add_child(gate_spade)
	var foot := Vector3(GATE.x, land.height(GATE.x, GATE.y), GATE.y)
	var g := Node3D.new()
	g.position = foot
	g.rotation.y = 0.45
	add_child(g)
	var oak := Color(0.47, 0.42, 0.33)
	for x: float in [-1.45, 1.45]:
		Shape.rod(g, Vector3(x, -0.4, 0), Vector3(x, 1.3, 0), 0.09, 0.075, oak.darkened(0.2))
	for y: float in [0.28, 0.5, 0.72, 0.93, 1.13]:
		Shape.box(g, Vector3(2.8, 0.075, 0.035), oak, Vector3(0, y, 0))
	Shape.rod(g, Vector3(-1.35, 0.3, 0.03), Vector3(1.3, 1.1, 0.03), 0.03, 0.03, oak.darkened(0.08))
	var s := _spade(gate_spade)
	var handle := g.transform * Vector3(0.35, 1.2, 0.07)
	var toe := g.transform * Vector3(0.45, 0.0, 0.55)
	s.position = handle
	s.look_at_from_position(handle, toe, Vector3.FORWARD)
	var body := StaticBody3D.new()
	body.collision_layer = 16
	body.set_meta("kind", "gate_spade")
	body.set_meta("thing", gate_spade)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 1.4, 0.7)
	shape.shape = box
	shape.transform = g.transform * Transform3D(Basis(), Vector3(0.4, 0.7, 0.3))
	body.add_child(shape)
	gate_spade.add_child(body)

# ---- your hands ----

## The name of the tool that digs: hands.gd’s own spade when it has one, until then the lever wearing ours.
func _digger() -> String:
	return "spade" if m.hands.has_method("lend") else "lever"

func _take_up() -> void:
	for i in 8:
		if m.hands.current() == _digger():
			return
		m.hands.next_tool()

func _show_spade(on: bool) -> void:
	gate_spade.visible = on
	for c in gate_spade.get_children():
		if c is StaticBody3D:
			c.collision_layer = 16 if on else 0

func _lend() -> void:
	have = true
	_show_spade(false)
	if m.hands.has_method("lend"):
		m.hands.lend("spade")
	elif spade == null:          # held where the lever’s shaft is, so the hands fit it
		spade = Node3D.new()
		m.hands.add_child(spade)
		var along := Vector3(-0.36, 0.7, -1.65).normalized()
		var s := _spade(spade)
		s.position = Vector3(0.36, -0.52, 0.2) + along * 0.42
		s.basis = Basis.looking_at(along, Vector3.UP)
		s.visible = true
		spade.visible = false
	_take_up()
	m.sound.knock.pitch_scale = 1.2
	m.sound.knock.play()
	if his == "waiting" and tomas:
		_say("That’s his. Start down at the foot with me, by the stream.")
		his = "digging"

func tool(kind: String, thing: Node3D, held_tool: String, _at: Vector3) -> bool:
	if not here:
		return false
	if kind == "gate_spade":
		_lend()
		return true
	if kind == "tomas" and his in ["waiting", "digging", "done"]:
		m.tale.tell("met", {who = "tomas"})
		tomas.turn_to(m.pos)
		if site.opened:
			_say("She runs. Father would have grumbled at how.")
		elif his == "done":
			_say("Pull your timber now. She can spill all she likes.")
		elif not have:
			_say("Spade’s on the gate. I’ve dug my half of worse.")
		else:
			_say("Foot first, then work up. Water’s patient. It’ll wait for us.")
		return true
	if kind != "grip":
		return false
	var i: int = thing.get_meta("i")
	if not have or held_tool != _digger():
		if told_tool <= 0.0 and not rules.open(i):
			told_tool = 4.0
			if his in ["waiting", "digging"]:
				_say("Spade’s on the gate." if not have else "Not with that. Use the spade.")
		return true
	if rest <= 0.0 and not rules.open(i):
		rest = YOUR_PACE
		mine_now = i
		since = 0.0
		_dig(i, m.pos + Vector3(-sin(m.yaw), 0.3, -cos(m.yaw)) * 0.9)
		m.sound.knock.pitch_scale = randf_range(0.5, 0.62)
		m.sound.knock.play()
		m.sound.step.play()
	return true

## One spadeful out, and over on to the heap.
func _dig(i: int, from: Vector3) -> void:
	if rules.spit(i) == "":
		return
	_carve([i])
	for j in [i, rules.lengths[i].down] + rules.lengths[i].ups:
		if j >= 0:
			_dress(j)
	var clod := Shape.put(self, Shape.blob(0.3, 1), EARTH, from, Vector3.ZERO, Vector3(0.22, 0.14, 0.2))
	var to: Vector3 = heaps[i].position + Vector3(0, 0.15, 0)
	var tw := clod.create_tween()
	tw.tween_method(func(t: float) -> void: clod.position = from.lerp(to, t) + Vector3(0, sin(t * PI) * 0.8, 0), 0.0, 1.0, 0.55)
	tw.tween_callback(clod.queue_free)
	_settle()
	m.tale.kept["channels"] = rules.pack()

## The ground under your feet is as it now is.
func _settle() -> void:
	if m.pos.distance_to(Vector3(GATE.x, m.pos.y, GATE.y)) < 80.0:
		m.solid.middle = Vector2(INF, INF)
		m.solid.follow(m.pos)
	# What loose timber lies on by the jam holds you up too, so it must sink with the rest.
	for b in m.solid.get_children():
		if b is StaticBody3D and b.collision_layer == 4:
			for c in b.get_children():
				if c is CollisionShape3D and c.shape is HeightMapShape3D:
					var w: int = c.shape.map_width
					var d: int = c.shape.map_depth
					var from := Vector2(c.position.x - (w - 1) * 0.5, c.position.z - (d - 1) * 0.5)
					if Rect2(from, Vector2(w, d)).has_point(site.at):
						c.shape.map_data = m.solid._patch(roundi(from.x), roundi(from.y), w, d)

# ---- Thomas ----

func _say(text: String, seconds := 0.0) -> void:
	tomas.say(text, seconds)

func _flat(a: Vector3, b: Vector2) -> float:
	return Vector2(a.x, a.z).distance_to(b)

func _place_him(p: Vector2, facing: float) -> void:
	tomas.position = Vector3(p.x, land.height(p.x, p.y), p.y)
	tomas.goal = Vector3.INF
	tomas.facing = facing
	tomas.rotation = Vector3(0, facing, 0)

## Where he goes next: beside you if it is safe, else the nearest length with nothing shut below it.
func _pick() -> int:
	var yours := mine_now if since < 6.0 else -1
	if yours >= 0:
		for u: int in rules.lengths[yours].ups:
			if u != yours and rules.sensible(u):
				return u
	var best := -1
	var near := INF
	for i: int in rules.frontier():
		if i == yours or not rules.sensible(i):
			continue
		var d := _flat(m.pos, _line(i, 0.5))
		if d < near:
			near = d
			best = i
	return best

func _thomas(dt: float) -> void:
	if _hay():                   # cottage.gd has him mowing: leave him where he is
		if his != "mowing":
			_home()              # a night has passed; cottage.gd takes where he stands for his home
			his = "mowing"
		return
	if his == "mowing":          # cottage.gd sends him home after this, so wait for the next frame
		his = "away"
		return
	var manor := m.get_node_or_null("Manor")
	if manor and manor.stage in ["gather", "meet", "close"]:      # he is talking with the neighbours
		return
	var away := _flat(m.pos, GATE)
	match his:
		"away", "gone":
			if rules.safe() or site.opened:
				his = "gone"
			elif away < COMES and _flat(tomas.position, Vector2(m.pos.x, m.pos.z)) > 25.0 and _unseen(away):
				_place_him(GATE + Vector2(1.3, -0.9), PI * 0.75)
				his = "digging" if have else "waiting"
				waited = 0.0
		"waiting":
			waited += dt if away < 20.0 else 0.0
			if away > COMES + 30.0:
				_home()
			elif not greeted and away < 14.0:
				greeted = true
				tomas.turn_to(m.pos)
				_say("My father cut grips from that pool round to the stream. Silted to the brim now.", 6.0)
				lines_said = 1
			elif lines_said == 1 and waited > 9.0:
				lines_said = 2
				Talk.of(m.tale).told.grips = true
				_say("Clear them and she’s somewhere to go besides my hay. Take the spade off the gate, and dig from the stream upwards.", 8.0)
			elif waited > 35.0:
				his = "digging"
				_say("Suit yourself. I’ll make a start.")
		"digging":
			if away > COMES + 30.0:
				_home()
			else:
				_work(dt)
		"done":
			if away > 60.0 and _flat(tomas.position, Vector2(m.pos.x, m.pos.z)) > 45.0:
				_home()

## Whether he and the lads are at the hay. The days are a part of their own, and may not be there.
func _hay() -> bool:
	if days == null and ResourceLoader.exists("res://logic/days.gd"):
		days = load("res://logic/days.gd")
	return days != null and days.hay(m.tale.day)

## He is not to spring up before your eyes, unless you are nearly upon the place.
func _unseen(away: float) -> bool:
	return away < 30.0 or not m.cam.is_position_in_frustum(Vector3(GATE.x, land.height(GATE.x, GATE.y) + 1.0, GATE.y))

func _home() -> void:
	his = "gone" if rules.safe() or site.opened else "away"
	_lay_down()
	_place_him(land.spot("tomas"), -PI * 0.5)

func _lay_down() -> void:
	at_length = -1
	tomas.wade = false
	tomas.rod = null
	if his_spade:
		his_spade.visible = false

func _take_spade() -> void:
	if his_spade == null:
		his_spade = Node3D.new()
		tomas.add_child(his_spade)
		var along: Vector3 = (tomas.ROD_B - tomas.ROD_A).normalized()
		var s := _spade(his_spade)
		s.position = tomas.ROD_A + along * 0.3
		s.basis = Basis.looking_at(along, Vector3.UP)
	his_spade.visible = true
	tomas.rod = his_spade

func _work(dt: float) -> void:
	_take_spade()
	tomas.wade = false
	if _flat(m.pos, Vector2(tomas.position.x, tomas.position.z)) > 40.0:
		return          # he will not do it all on his own
	if at_length < 0 or not rules.sensible(at_length) or (at_length == mine_now and since < 1.0):
		at_length = _pick()
		stroke = 0.0
		if at_length < 0:
			return
	var to := _line(at_length, 0.15)
	if _flat(tomas.position, to) > 0.6:
		if not tomas.moving():
			tomas.go(to.x, to.y)
		_hold(0.0)
		return
	if tomas.moving():
		return
	var ahead := _line(at_length, 0.9) - to
	tomas.facing = atan2(-ahead.x, -ahead.y)
	tomas.wade = true            # legs apart and leaning into it, in time with the blade
	if stroke == 0.0:
		tomas.beat = ceilf(tomas.beat * 1.3 / PI) * PI / 1.3 - 0.15 * HIS_PACE
	var was := stroke
	stroke += dt / HIS_PACE
	_hold(stroke)
	if was < 0.62 and stroke >= 0.62:
		_dig(at_length, tomas.position + Vector3(0, 0.8, 0) + Vector3(ahead.x, 0, ahead.y).normalized() * 0.8)
	if stroke >= 1.0:
		stroke = 0.0
	chat -= dt
	if chat <= 0.0 and tomas.talk <= 0.0 and _flat(m.pos, Vector2(tomas.position.x, tomas.position.z)) < 14.0:
		chat = randf_range(28.0, 45.0)
		_say(TALK[lines_said % TALK.size()])
		lines_said += 1

## His stroke, 0 to 1: the blade set upright, driven in, levered up and thrown to the side.
## Each: when, how upright, how high, how far round to the side, how far out before him.
const STROKE := [[0.0, 0.0, 0.0, 0.0, 0.0], [0.15, -30.0, 0.1, 0.0, -0.34], [0.4, -32.0, -0.16, 0.0, -0.38], [0.62, -8.0, 0.0, 0.0, -0.12], [0.78, 4.0, 0.08, 42.0, 0.0], [1.0, 0.0, 0.0, 0.0, 0.0]]

func _hold(u: float) -> void:
	var i := 0
	while i < STROKE.size() - 2 and u > STROKE[i + 1][0]:
		i += 1
	var t := smoothstep(STROKE[i][0], STROKE[i + 1][0], u)
	var q := [1, 2, 3, 4].map(func(k: int) -> float: return lerpf(STROKE[i][k], STROKE[i + 1][k], t))
	var left := Vector2(-cos(tomas.facing), sin(tomas.facing))
	var heap := signf(left.dot(_side(at_length))) if at_length >= 0 else 1.0       # to whichever hand the spoil lies
	var turn := Basis(Vector3.UP, deg_to_rad(q[2]) * heap) * Basis(Vector3.RIGHT, deg_to_rad(q[0]))
	var about: Vector3 = tomas.ROD_A
	his_spade.transform = Transform3D(turn, about - turn * about + Vector3(0, q[1], q[3]))

## What the tale tells of this jam. The first jam's Thomas is main.gd's.
func _heard(what: String, about: Dictionary) -> void:
	if about.get("jam", -1) != JAM or his not in ["waiting", "digging", "done"]:
		return
	if what == "flood":
		_say("There goes my hay, down to the mill! You’ll shore that bank with me, now!", 7.0)
	elif what == "running":
		if not m.tale.has("flood", {jam = JAM}):
			_say("She’s through, and my meadow’s dry! He’d have liked that." if rules.safe() else "She’s through. Without the grips! You’ve the patience of a heron.", 7.0)
		his = "done"
		_lay_down()

# ---- the jam and the pool ----

## What is dug takes the pool down and lets the ditches carry more.
func _pool() -> void:
	site.jam.full = rules.stand()
	site.jam.ditches = base + rules.carry()

# ---- every frame ----

func _process(dt: float) -> void:
	if not here:
		return
	rest -= dt
	since += dt
	told_tool -= dt
	_pool()
	var was := rules.lengths.map(func(p: Dictionary) -> float: return p.fill)
	for e: Dictionary in rules.step(dt, site.shown - site.up):
		_washed(e)
	for i in rules.lengths.size():
		var fill: float = rules.lengths[i].fill
		if (fill > 0.0) != (was[i] > 0.0):       # let in, or drained: the last of its depth is cut or hidden
			_carve([i])
			_dress(i)
		elif absf(fill - shown[i]) > 0.04 or (fill > 0.0 and (fill >= 1.0 and shown[i] < 1.0 or absf(_pool_y() - shown_y[i]) > 0.02)):
			_flow(i)
	_news()
	_thomas(dt)
	# Our own spade over the lever, near the grips.
	if spade:
		var near: bool = have and m.hands.current() == "lever" and m.hands.tools.lever.visible and _near()
		spade.visible = near
		if near:
			m.hands.tools.lever.visible = false
	if have and rules.safe() and _flat(m.pos, GATE) > 50.0:
		_give_back()

func _near() -> bool:
	var p := Vector2(m.pos.x, m.pos.z)
	return rules.lengths.any(func(l: Dictionary) -> bool: return p.distance_squared_to(l.a) < 100.0)

func _give_back() -> void:
	have = false
	_show_spade(true)
	if m.hands.has_method("take_back"):
		m.hands.take_back("spade")

func _washed(e: Dictionary) -> void:
	_carve(e.silted + [e.at])
	for i: int in e.silted + [e.at]:
		_dress(i)
	for k in 14:
		var i: int = e.silted[k % e.silted.size()] if not e.silted.is_empty() else e.at
		var at := _line(i, randf())
		var from := Vector3(at.x, land.height(at.x, at.y) + 0.1, at.y)
		var blob := Shape.put(self, Shape.blob(0.3, k % 3), Color(0.34, 0.27, 0.17), from, Vector3.ZERO, Vector3.ONE * randf_range(0.12, 0.3))
		var over := Vector3(randf_range(-0.7, 0.7), 0.0, randf_range(-0.7, 0.7))
		var tw := blob.create_tween()
		tw.tween_method(func(t: float) -> void: blob.position = from + over * t + Vector3(0, sin(t * PI) * 0.6, 0), 0.0, 1.0, randf_range(0.5, 0.9))
		tw.tween_callback(blob.queue_free)
	m.sound.knock.pitch_scale = 0.35
	m.sound.knock.play()
	m.sound.rustle.play()
	_settle()
	m.tale.kept["channels"] = rules.pack()
	if his in ["waiting", "digging"]:
		_say("Water’s in, and nowhere to go! It’s all silted back. Foot first, then up." if rules.washes == 1 else "Washed back again. Open below it before you let her in.", 6.0)

## A grip that has just come through, and all of them.
func _news() -> void:
	for g: String in Rules.GRIPS:
		var now := rules.through(g)
		if now and not through[g] and Rules.GRIPS[g].has("drop") and not rules.safe() and his in ["waiting", "digging"]:
			_say("She’s taking it! See the pool? Down a hand already.", 5.0)
		through[g] = now
	if rules.safe() and not m.tale.has("helped", {who = "thomas"}):
		m.tale.tell("helped", {who = "thomas"})
		if his in ["waiting", "digging"]:
			his = "done"
			_lay_down()
			var to := GATE + Vector2(1.3, -0.9)
			tomas.go(to.x, to.y)
			_say("That’ll do it. Pull your timber now, and she can spill all she likes.", 7.0)
