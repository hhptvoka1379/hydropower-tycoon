extends Node3D
## Thomas’s father’s grips, silted up, west of the third jam. The rules are in logic/channels.gd; this shows them,
## lends you the spade off the gate, and digs alongside you as Thomas.

const Rules := preload("res://logic/channels.gd")
const Shape := preload("res://scripts/shape.gd")

const GATE := Vector2(-2.5, -301.0)
const JAM := 2                  # which of layout.jams this belongs to
const COMES := 45.0             # how near you come before Thomas is there
const YOUR_PACE := 1.1          # seconds a spadeful takes you, at the least
const HIS_PACE := 4.0           # and him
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
var heaps: Array[Node3D] = []
var lined: Array[MeshInstance3D] = []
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
var his_spade: Node3D
var his := "away"               # away, waiting, digging, done, gone
var at_length := -1
var spit_in := 0.0
var chat := 25.0
var waited := 0.0
var greeted := false
var lines_said := 0
var through := {}
var base := 0.0                 # the third jam’s own ditches
var held: RefCounted            # that jam
var drawn := Rules.FULL         # how high the pool may stand, easing down
var told_tool := 0.0

func _ready() -> void:
	land = m.land
	var jams: Array = land.layout.jams
	here = jams.size() > JAM and absf(float(jams[JAM][1]) + 330.0) < 1.0
	if not here:
		return
	if m.tale.kept.has("channels"):
		rules.unpack(m.tale.kept["channels"])
	tomas = m.folk("tomas")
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
	drawn = rules.stand()

# ---- where things lie ----

func _line(i: int, t: float) -> Vector2:
	return rules.lengths[i].a.lerp(rules.lengths[i].b, t)

## The side the spoil goes: away from the stream.
func _side(i: int) -> Vector2:
	var n: Vector2 = (rules.lengths[i].b - rules.lengths[i].a).normalized().orthogonal()
	return -n if n.x > 0.0 else n

## The ground as it was before anyone touched it.
func _was(p: Vector2) -> float:
	var u := p.x - land.X0
	var v := p.y - land.Z0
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
	var z: float = land.layout.jams[JAM][1]
	var s := _site()
	return land.fall(z - 1.0) + (float(s.jam.level) if s else float(land.layout.stream.pool))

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
	lining.material_override = _paint()
	node.add_child(lining)
	lined.append(lining)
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

	var heap := Node3D.new()
	var by := mid + _side(i) * 2.15
	heap.position = Vector3(by.x, land.height(by.x, by.y), by.y)
	heap.rotation.y = atan2(b.x - a.x, b.y - a.y)
	add_child(heap)
	heaps.append(heap)

## Everything about one length that changes as it is dug.
func _dress(i: int) -> void:
	_line_with_earth(i)
	var d := rules.dug(i)
	var grow: Array = rushes[i]
	for k in grow.size():
		var u: Node3D = grow[k]
		u.visible = k >= 8 or k >= roundi(d * 8.5)
		u.position.y = land.height(u.position.x, u.position.z) - 0.04
	for w: Node3D in damp[i]:
		w.visible = d < 0.15
		w.position.y = land.height(w.position.x, w.position.z) + 0.05
	# The spoil: one clod for each spadeful, landing on the last.
	var heap := heaps[i]
	var want := int(rules.lengths[i].done)
	while heap.get_child_count() > want:
		var last := heap.get_child(heap.get_child_count() - 1)
		heap.remove_child(last)
		last.queue_free()
	var r := RandomNumberGenerator.new()
	r.seed = 900 + i
	for k in want:
		var at := Vector3(r.randf_range(-0.3, 0.3), 0, r.randf_range(-1.2, 1.2))
		var size := r.randf_range(0.4, 0.62)
		var turn := r.randf() * TAU
		if k < heap.get_child_count():
			continue
		at.y = 0.02 + 0.05 * (k % 3)
		Shape.put(heap, Shape.blob(0.3, k % 3), EARTH.lerp(Color(0.38, 0.3, 0.2), (k % 4) / 4.0), at, Vector3(0, rad_to_deg(turn), 0), Vector3(size, size * 0.5, size * 1.2))
	_flow(i)

## A skin of turned earth laid on the ground of the cut, grassy at its edges.
func _line_with_earth(i: int) -> void:
	var across := [-1.6, -1.05, -0.55, 0.0, 0.55, 1.05, 1.6]
	var d := rules.dug(i)
	var side := _side(i)
	var r := RandomNumberGenerator.new()
	r.seed = 500 + i
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var n := PackedVector3Array()
	var rows := 9
	for j in rows:
		var t := j / (rows - 1.0)
		for w: float in across:
			var at := _line(i, t) + side * w * r.randf_range(0.9, 1.1)
			var k: int = (roundi(at.y) - land.Z0) * land.W + roundi(at.x) - land.X0
			var grass := Color(land.tint[k * 3] / 255.0, land.tint[k * 3 + 1] / 255.0, land.tint[k * 3 + 2] / 255.0)
			var out := absf(w)
			var col := grass
			if out < 0.3:
				col = Color(0.16, 0.19, 0.09).lerp(Color(0.23, 0.17, 0.12), d)
			elif out < 0.8:
				col = Color(0.22, 0.26, 0.11).lerp(EARTH, d)
			elif out < 1.3:
				col = grass.darkened(0.12).lerp(Color(0.37, 0.29, 0.18), d * 0.85)
			col = col.darkened(r.randf() * 0.16)
			v.append(Vector3(at.x, land.height(at.x, at.y) + (0.045 if out < 1.3 else -0.02), at.y))
			c.append(col)
			n.append(land._up(roundi(at.x), roundi(at.y)))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	a[Mesh.ARRAY_INDEX] = land._weave(across.size(), rows)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	lined[i].mesh = mesh

## The water in a length, as far down it as it has crept.
func _flow(i: int) -> void:
	var p: Dictionary = rules.lengths[i]
	var fill: float = p.fill
	shown[i] = fill
	shown_y[i] = _pool_y()
	water[i].visible = fill > 0.01
	if fill <= 0.01:
		return
	var side := _side(i) * 0.95
	var v := PackedVector3Array()
	var rows := 6
	for j in rows:
		var t := fill * j / (rows - 1.0)
		var y := minf(_pool_y(), _floor(i, t) + 0.22)
		for w: float in [-1.0, 0.0, 1.0]:
			var at := _line(i, t) + side * w
			v.append(Vector3(at.x, y, at.y))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = land._weave(3, rows)
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	water[i].mesh = mesh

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

func _lend() -> void:
	have = true
	gate_spade.visible = false
	for c in gate_spade.get_children():
		if c is StaticBody3D:
			c.collision_layer = 0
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
		if his == "done":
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
	var away := _flat(m.pos, GATE)
	match his:
		"away", "gone":
			if rules.safe():
				his = "gone"
				return
			if away < COMES and _flat(tomas.position, Vector2(m.pos.x, m.pos.z)) > 25.0:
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
				_say("Clear them and she’s somewhere to go besides my hay. Spade’s on the gate.", 6.0)
			elif waited > 35.0:
				his = "digging"
				_say("Suit yourself. I’ll make a start.")
		"digging":
			if away > COMES + 30.0:
				_home()
				return
			_work(dt)
		"done":
			if away > 60.0 and _flat(tomas.position, Vector2(m.pos.x, m.pos.z)) > 45.0:
				_home()

func _home() -> void:
	his = "gone" if rules.safe() else "away"
	at_length = -1
	if his_spade:
		his_spade.visible = false
	var t: Vector2 = land.spot("tomas")
	_place_him(t, -PI * 0.5)

func _work(dt: float) -> void:
	if _flat(m.pos, Vector2(tomas.position.x, tomas.position.z)) > 40.0:
		return          # he will not do it all on his own
	if at_length < 0 or not rules.sensible(at_length) or (at_length == mine_now and since < 1.0):
		at_length = _pick()
		if at_length < 0:
			return
		var to := _line(at_length, 0.15)
		tomas.go(to.x, to.y)
		spit_in = HIS_PACE
	if tomas.moving():
		return
	var to := _line(at_length, 0.15)
	if _flat(tomas.position, to) > 0.6:
		tomas.go(to.x, to.y)
		return
	var ahead := _line(at_length, 0.9) - to
	tomas.facing = atan2(-ahead.x, -ahead.y)
	if his_spade == null:
		his_spade = Node3D.new()
		tomas.add_child(his_spade)
		var s := _spade(his_spade)
		s.position = Vector3(0.1, 1.12, -0.05)
		s.rotation = Vector3(-1.0, 0, 0)
	his_spade.visible = true
	spit_in -= dt
	if spit_in <= 0.0:
		spit_in = HIS_PACE * randf_range(0.9, 1.15)
		var i := at_length
		var tw := tomas.create_tween()           # he stoops, drives it in and lifts
		tw.tween_property(tomas, "rotation:x", -0.3, 0.45).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(his_spade, "position:y", -0.22, 0.45)
		tw.tween_property(tomas, "rotation:x", 0.0, 0.55).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(his_spade, "position:y", 0.0, 0.55)
		tw.tween_callback(func() -> void: _dig(i, tomas.position + Vector3(0, 0.8, 0)))
	chat -= dt
	if chat <= 0.0 and tomas.talk <= 0.0 and _flat(m.pos, Vector2(tomas.position.x, tomas.position.z)) < 14.0:
		chat = randf_range(28.0, 45.0)
		_say(TALK[lines_said % TALK.size()])
		lines_said += 1

# ---- the jam and the pool ----

func _site() -> Object:
	if m.place == null or not "sites" in m.place or m.place.sites.size() <= JAM:
		return null
	return m.place.sites[JAM]

## What is dug takes the pool down and lets the ditches carry more.
func _pool(dt: float) -> float:
	drawn = move_toward(drawn, rules.stand(), dt * 0.03)
	var s := _site()
	if s == null:
		return drawn
	var j: RefCounted = s.jam
	if j != held:
		held = j
		base = j.ditches
	j.ditches = base + rules.carry()
	if "stand" in j:
		j.stand = drawn
	elif drawn < Rules.FULL:
		j.level = minf(j.level, drawn)
	return j.level

# ---- every frame ----

func _process(dt: float) -> void:
	if not here:
		return
	rest -= dt
	since += dt
	told_tool -= dt
	var level := _pool(dt)
	var was := rules.lengths.map(func(p: Dictionary) -> float: return p.fill)
	for e: Dictionary in rules.step(dt, level):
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
	gate_spade.visible = true
	for c in gate_spade.get_children():
		if c is StaticBody3D:
			c.collision_layer = 16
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
		if now and not through[g] and Rules.GRIPS[g].has("drop") and not rules.safe() and his != "away":
			_say("She’s taking it! See the pool? Down a hand already.", 5.0)
		through[g] = now
	if rules.safe() and not m.tale.has("helped", {who = "thomas"}):
		m.tale.tell("helped", {who = "thomas"})
		if his in ["waiting", "digging"]:
			his = "done"
			if his_spade:
				his_spade.visible = false
			var to := GATE + Vector2(1.3, -0.9)
			tomas.go(to.x, to.y)
			_say("That’ll do it. Pull your timber now, and she can spill all she likes.", 7.0)
