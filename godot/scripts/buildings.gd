extends Node3D
## The mill, the church, the village, the cottage and what lies off the path, placed from layout.json.
##
## Everything in one place is built into one mesh with a surface for each stuff it is made of, so a whole
## village is a handful of draw calls. solid.gd makes the same meshes solid.

const Shape := preload("res://scripts/shape.gd")
const Timber := preload("res://scripts/timber.gd")
const Pockets := preload("res://scripts/pockets.gd")
const STONE := Color(0.62, 0.58, 0.49)
const THATCH := Color(0.62, 0.51, 0.33)
const LIME := Color(0.87, 0.82, 0.7)
const OAK := Color(0.4, 0.31, 0.23)
const GREY := Color(0.52, 0.47, 0.4)       # oak left out in the weather
const SLATE := Color(0.45, 0.43, 0.41)
const DARK := Color(0.07, 0.06, 0.055)

var land: Node3D
var satchel: Node3D        # the one hanging on the stall
var litter: Node3D         # what fell in at the cottage; cottage.gd clears it once the roof is whole
var mill_wheel: Node3D     # main.gd turns it once the stream runs

## Gathers faces by what they are made of, then hands back one mesh.
class Kit:
	const SCALE := {stone = 0.45, thatch = 0.5, wood = 0.8, lime = 0.3}
	static var stuffs := {}
	var parts := {}
	var at := Transform3D.IDENTITY
	var r := RandomNumberGenerator.new()

	## pts go round the face either way; `out` says which side is seen. `grain` runs up the picture.
	func face(stuff: String, c: Color, pts: Array, out: Vector3, grain := Vector3.UP) -> void:
		if not parts.has(stuff):
			parts[stuff] = [PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedColorArray()]
		var n: Vector3 = (pts[2] - pts[0]).cross(pts[1] - pts[0]).normalized()
		if n.dot(out) < 0.0:
			pts = pts.duplicate()
			pts.reverse()
			n = -n
		var up := grain - n * grain.dot(n)
		if up.length() < 0.2:
			up = Vector3.FORWARD - n * n.dot(Vector3.FORWARD)
		up = up.normalized()
		var across := n.cross(up)
		var p: Array = parts[stuff]
		for k: int in ([0, 1, 2, 0, 2, 3] if pts.size() == 4 else [0, 1, 2]):
			p[0].append(at * pts[k])
			p[1].append(at.basis * n)
			p[2].append(Vector2(pts[k].dot(across), pts[k].dot(up)) * SCALE[stuff])
			p[3].append(c)

	func block(stuff: String, c: Color, t: Transform3D, size: Vector3) -> void:
		var h := size * 0.5
		var long := Vector3.UP
		if stuff == "wood":
			long = [Vector3.RIGHT, Vector3.UP, Vector3.BACK][size.max_axis_index()]
		c = c.darkened(r.randf() * 0.1)
		for a in 3:
			var u := (a + 1) % 3
			var w := (a + 2) % 3
			for s in [-1.0, 1.0]:
				var pts := []
				for q: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
					var p := Vector3.ZERO
					p[a] = h[a] * s
					p[u] = h[u] * q.x
					p[w] = h[w] * q.y
					pts.append(t * p)
				var out := Vector3.ZERO
				out[a] = s
				face(stuff, c, pts, t.basis * out, t.basis * long)

	func box(stuff: String, c: Color, size: Vector3, pos: Vector3, deg := Vector3.ZERO) -> void:
		block(stuff, c, Transform3D(Basis.from_euler(deg * PI / 180.0), pos), size)

	func beam(c: Color, a: Vector3, b: Vector3, wide := 0.16, thick := 0.16, stuff := "wood") -> void:
		var y := (b - a).normalized()
		var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		block(stuff, c, Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5), Vector3(wide, a.distance_to(b), thick))

	func drum(stuff: String, c: Color, a: Vector3, b: Vector3, r0: float, r1: float, sides := 10) -> void:
		var y := (b - a).normalized()
		var x := y.cross(Vector3.BACK if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		var z := x.cross(y)
		for i in sides:
			var u := x * cos(i * TAU / sides) + z * sin(i * TAU / sides)
			var w := x * cos((i + 1) * TAU / sides) + z * sin((i + 1) * TAU / sides)
			if r1 > 0.0:
				face(stuff, c, [a + u * r0, a + w * r0, b + w * r1, b + u * r1], u + w, y)
				face(stuff, c.lightened(0.08), [b, b + u * r1, b + w * r1], y)
			else:
				face(stuff, c, [a + u * r0, a + w * r0, b], u + w + y * 0.2, y)
			face(stuff, c, [a, a + u * r0, a + w * r0], -y)

	## A wall from p to q with real holes in it: [from, to, bottom, top] in metres along it and up it.
	func wall(stuff: String, c: Color, p: Vector2, q: Vector2, y0: float, y1: float, thick: float, holes := []) -> void:
		var long := p.distance_to(q)
		var dir := (q - p) / long
		var t := Transform3D(Basis(Vector3(dir.x, 0, dir.y), Vector3.UP, Vector3(-dir.y, 0, dir.x)), Vector3(p.x, 0, p.y))
		var cuts := [0.0, long]
		for h: Array in holes:
			cuts.append_array([h[0], h[1]])
		cuts.sort()
		for i in cuts.size() - 1:
			var a: float = cuts[i]
			var b: float = cuts[i + 1]
			if b - a < 0.01:
				continue
			var y := y0
			var over := holes.filter(func(h: Array) -> bool: return h[0] < b - 0.005 and h[1] > a + 0.005)
			over.sort_custom(func(g: Array, h: Array) -> bool: return g[2] < h[2])
			for h: Array in over + [[0, 0, y1, y1]]:
				if h[2] - y > 0.01:
					block(stuff, c, t * Transform3D(Basis(), Vector3((a + b) * 0.5, (y + h[2]) * 0.5, 0)), Vector3(b - a, h[2] - y, thick))
				y = h[3]

	## The triangle under a roof.
	func gable(stuff: String, c: Color, w: float, y: float, rise: float, z: float, thick: float) -> void:
		var a := Vector3(-w * 0.5, y, 0)
		var b := Vector3(w * 0.5, y, 0)
		var top := Vector3(0, y + rise, 0)
		for s in [-1.0, 1.0]:
			var o := Vector3(0, 0, z + s * thick * 0.5)
			face(stuff, c, [a + o, b + o, top + o], Vector3(0, 0, s))

	## A thick roof, ridge along z. `gone` lists [side, piece] where it has fallen in.
	func roof(stuff: String, c: Color, w: float, d: float, y: float, rise: float, thick: float, over := 0.45, gone := [], sag := 0.14) -> void:
		var pieces := maxi(3, int(d / 1.4))
		var half := w * 0.5
		var lean := Vector2(half, rise).normalized()
		var at_ := func(s: float, k: int, i: int, top: bool) -> Vector3:
			var t := k / 4.0                    # 0 at the ridge, 1 at the eave
			var x := t * (half + over)
			var h := y + rise - x * rise / half
			if top:
				h += thick / lean.x * (1.0 - 0.25 * t * t)
				h += 0.02 * float(hash(Vector3i(k, i, int(s))) % 100) / 50.0
			h -= sag * sin(PI * i / pieces) * (1.0 - t * 0.6)
			return Vector3(s * x, h, (i / float(pieces) - 0.5) * (d + over * 2.0))
		for s in [-1.0, 1.0]:
			var out := Vector3(s * lean.y, lean.x, 0)
			var down := Vector3(-s * lean.x, lean.y, 0)
			for i in pieces:
				if [int(s), i] in gone:
					continue
				var tone := c.darkened(0.05 * ((i * 7) % 3))
				for k in 4:
					var up: Array = [at_.call(s, k, i, true), at_.call(s, k, i + 1, true), at_.call(s, k + 1, i + 1, true), at_.call(s, k + 1, i, true)]
					var low: Array = [at_.call(s, k, i, false), at_.call(s, k, i + 1, false), at_.call(s, k + 1, i + 1, false), at_.call(s, k + 1, i, false)]
					face(stuff, tone, up, out, down)
					face(stuff, c.darkened(0.4), low, -out, down)
					if i == 0 or [int(s), i - 1] in gone:
						face(stuff, c.darkened(0.16), [up[0], up[3], low[3], low[0]], Vector3.FORWARD, down)
					if i == pieces - 1 or [int(s), i + 1] in gone:
						face(stuff, c.darkened(0.16), [up[1], up[2], low[2], low[1]], Vector3.BACK, down)
					if k == 3:
						face(stuff, c.darkened(0.22), [up[2], up[3], low[3], low[2]], Vector3(s, -0.3, 0), Vector3(0, 1, 0))
		for i in pieces:        # the ridge roll
			if [-1, i] in gone or [1, i] in gone:
				continue
			for s in [-1.0, 1.0]:
				var a: Vector3 = at_.call(s, 0, i, true)
				var b: Vector3 = at_.call(s, 0, i + 1, true)
				var fall_ := Vector3(s * 0.42, -0.42 * rise / half + 0.03, 0)
				var lift := Vector3(0, 0.1, 0)
				face(stuff, c.darkened(0.12), [a + lift, b + lift, b + fall_ + lift * 0.7, a + fall_ + lift * 0.7], Vector3(s, 1, 0), -fall_)
				face(stuff, c.darkened(0.3), [a + fall_ + lift * 0.7, b + fall_ + lift * 0.7, b + fall_ - lift * 0.3, a + fall_ - lift * 0.3], Vector3(s, 0.1, 0))

	func mesh() -> ArrayMesh:
		var m := ArrayMesh.new()
		for stuff: String in parts:
			if not stuffs.has(stuff):
				var s := StandardMaterial3D.new()
				s.vertex_color_use_as_albedo = true
				s.vertex_color_is_srgb = true
				s.albedo_texture = load("res://textures/%s.png" % stuff)
				s.albedo_color = Color.WHITE * (1.12 if stuff in ["stone", "lime"] else 1.35)
				s.roughness = 1.0
				s.metallic_specular = 0.1
				stuffs[stuff] = s
			var p: Array = parts[stuff]
			var a := []
			a.resize(Mesh.ARRAY_MAX)
			a[Mesh.ARRAY_VERTEX] = p[0]
			a[Mesh.ARRAY_NORMAL] = p[1]
			a[Mesh.ARRAY_TEX_UV] = p[2]
			a[Mesh.ARRAY_COLOR] = p[3]
			m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
			m.surface_set_material(m.get_surface_count() - 1, stuffs[stuff])
		return m

func _ready() -> void:
	if land.beyond:       # over the hill there is no mill, cottage or stall: far.gd builds what stands there instead
		mill_wheel = Node3D.new()
		mill_wheel.position.y = -50.0
		add_child(mill_wheel)
		satchel = Node3D.new()
		add_child(satchel)
		_church(land.spot("church"))
		_village()
		_barn(land.spot("barn"))
		_fold(land.spot("sheepfold"))
		_small_things()
		return
	_mill()
	_cottage()
	_church(land.spot("church"))
	_village()
	_barn(land.spot("barn"))
	_fold(land.spot("sheepfold"))
	_small_things()
	_wayside()
	for f: Array in land.layout.get("fallen", []):
		_fallen(Vector2(f[0], f[1]), Vector2(f[2], f[3]))
	_stall(land.spot("stall"))

func _raise(k: Kit) -> void:
	var i := MeshInstance3D.new()
	i.mesh = k.mesh()
	add_child(i)

func _ground(x: float, z: float) -> Vector3:
	return Vector3(x, land.height(x, z), z)

func _stand(k: Kit, p: Vector2, yaw: float, sink := 0.0) -> void:
	k.at = Transform3D(Basis(Vector3.UP, yaw), _ground(p.x, p.y) - Vector3(0, sink, 0))

func _body(parent: Node3D, kind: String, shape: Shape3D, xf := Transform3D()) -> void:
	var b := StaticBody3D.new()
	b.set_meta("kind", kind)
	b.set_meta("thing", parent)
	var c := CollisionShape3D.new()
	c.shape = shape
	c.transform = xf
	b.add_child(c)
	parent.add_child(b)

# ---- parts of a house ----

## Frame, bars, and a shutter thrown back beside it. `t` puts x along the wall and z out of it.
func _window(k: Kit, t: Transform3D, w: float, h: float, shutter := true) -> void:
	for y in [-h * 0.5, h * 0.5]:
		k.block("wood", OAK, t * Transform3D(Basis(), Vector3(0, y, 0.02)), Vector3(w + 0.16, 0.09, 0.3))
	for x in [-w * 0.5, w * 0.5]:
		k.block("wood", OAK, t * Transform3D(Basis(), Vector3(x, 0, 0.02)), Vector3(0.09, h, 0.3))
	for i in 3:
		k.block("wood", OAK, t * Transform3D(Basis(Vector3.UP, PI * 0.25), Vector3((i - 1) * w * 0.25, 0, 0)), Vector3(0.045, h, 0.045))
	if shutter:
		k.block("wood", GREY, t * Transform3D(Basis(Vector3.UP, -0.25), Vector3(w * 0.5 + w * 0.5, 0, 0.24)), Vector3(w * 0.92, h, 0.04))

func _door(k: Kit, t: Transform3D, w: float, h: float, ajar: float) -> void:
	for x in [-w * 0.5, w * 0.5]:
		k.block("wood", OAK, t * Transform3D(Basis(), Vector3(x, h * 0.5, 0.02)), Vector3(0.13, h, 0.34))
	k.block("wood", OAK, t * Transform3D(Basis(), Vector3(0, h, 0.02)), Vector3(w + 0.3, 0.14, 0.34))
	k.block("stone", STONE, t * Transform3D(Basis(), Vector3(0, -0.04, 0.3)), Vector3(w + 0.3, 0.16, 0.7))
	var leaf := t * Transform3D(Basis(), Vector3(-w * 0.5 + 0.06, 0, 0)) * Transform3D(Basis(Vector3.UP, ajar), Vector3.ZERO)
	for i in 4:
		k.block("wood", GREY, leaf * Transform3D(Basis(), Vector3((i + 0.5) * (w - 0.12) / 4.0, h * 0.5, 0)), Vector3((w - 0.12) / 4.0 - 0.012, h - 0.08, 0.05))
	for y in [0.35, h - 0.4]:
		k.block("wood", OAK, leaf * Transform3D(Basis(), Vector3((w - 0.12) * 0.5, y, 0.045)), Vector3(w - 0.2, 0.12, 0.04))

## A cottage with its ridge along z and its door in the wall at -x. `style` is timber, lime or stone.
func _house(k: Kit, w: float, d: float, tall: float, style: String, door := 0.4, ajar := 0.0, gone := [], hollow := false) -> void:
	var thick := 0.5 if style == "stone" else 0.3
	var stuff := "stone" if style == "stone" else "lime"
	var tone := {timber = LIME.darkened(k.r.randf() * 0.12), lime = LIME.lightened(0.15), stone = STONE}[style] as Color
	var hw := w * 0.5
	var hd := d * 0.5
	var foot := 0.45
	for s in [-1.0, 1.0]:      # stone footing, broken at the door
		k.wall("stone", STONE.darkened(0.1), Vector2(s * hw, -hd - 0.08), Vector2(s * hw, hd + 0.08), -0.7, foot, thick + 0.16, [[door + hd - 0.42, door + hd + 0.58, 0.0, foot]] if s < 0 else [])
		k.wall("stone", STONE.darkened(0.1), Vector2(-hw, s * hd), Vector2(hw, s * hd), -0.7, foot, thick + 0.16)
	var lights := [-hd + 1.35, 0.35 * hd if door < 0.0 else -0.12 * hd, hd - 1.3].filter(func(z: float) -> bool: return absf(z - door) > 1.15)
	var holes := [[door + hd - 0.5, door + hd + 0.5, 0.0, 1.95]]
	for z: float in lights:
		holes.append([z + hd - 0.4, z + hd + 0.4, 1.15, 1.85])
	k.wall(stuff, tone, Vector2(-hw, -hd), Vector2(-hw, hd), foot, tall, thick, holes)
	k.wall(stuff, tone, Vector2(hw, -hd), Vector2(hw, hd), foot, tall, thick, [[hd - 0.4, hd + 0.4, 1.15, 1.85]])
	k.wall(stuff, tone, Vector2(-hw, -hd), Vector2(hw, -hd), foot, tall, thick, [[hw - 0.4, hw + 0.4, 1.2, 1.85]])
	k.wall(stuff, tone, Vector2(-hw, hd), Vector2(hw, hd), foot, tall, thick)
	var rise := w * 0.56
	for s in [-1.0, 1.0]:
		k.gable(stuff, tone.darkened(0.04), w + thick, tall, rise * (1.0 + thick / w), s * hd, thick)
	k.face("lime", THATCH.darkened(0.45), [Vector3(-hw, 0.06, -hd), Vector3(hw, 0.06, -hd), Vector3(hw, 0.06, hd), Vector3(-hw, 0.06, hd)], Vector3.UP)
	if not hollow:              # nobody lets you in, so the dark inside is only a dark box
		k.box("lime", DARK, Vector3(w - thick - 0.5, tall - 0.2, d - thick - 0.5), Vector3(0, tall * 0.5, 0))
	if style == "timber":
		var bays := maxi(3, roundi(d / 1.9))
		for sx in [-1.0, 1.0]:
			var x: float = sx * (hw + 0.01)
			for i in bays + 1:
				var z := (i / float(bays) - 0.5) * d
				if sx > 0 or absf(z - door) > 0.55:
					k.beam(OAK, Vector3(x, foot, z), Vector3(x, tall, z), thick + 0.07, 0.19)
			k.beam(OAK, Vector3(x, tall - 0.08, -hd), Vector3(x, tall - 0.08, hd), 0.2, thick + 0.09)
			k.beam(OAK, Vector3(x, foot + 0.05, -hd if sx > 0 else door + 0.6), Vector3(x, foot + 0.05, hd), 0.17, thick + 0.08)
			for s in [-1.0, 1.0]:
				k.beam(OAK, Vector3(x, tall * 0.45, s * hd), Vector3(x, tall - 0.1, s * (hd - 0.9)), thick + 0.05, 0.13)
		for sz in [-1.0, 1.0]:
			var z: float = sz * (hd + 0.01)
			for i in 4:
				var x := (i / 3.0 - 0.5) * w
				k.beam(OAK, Vector3(x, foot, z), Vector3(x, tall, z), 0.19, thick + 0.07)
			k.beam(OAK, Vector3(-hw, tall, z), Vector3(hw, tall, z), thick + 0.09, 0.2)
			k.beam(OAK, Vector3(0, tall, z), Vector3(0, tall + rise * 0.9, z), 0.17, thick + 0.06)
			for s in [-1.0, 1.0]:
				k.beam(OAK, Vector3(s * hw * 0.62, tall, z), Vector3(s * hw * 0.12, tall + rise * 0.7, z), 0.14, thick + 0.05)
	k.roof("thatch", THATCH.darkened(0.25 if not gone.is_empty() else k.r.randf() * 0.2), w + thick, d + thick, tall, rise * (1.0 + thick / w), 0.36, 0.45, gone)
	for z: float in lights:
		_window(k, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-hw, 1.5, z)), 0.8, 0.7, k.r.randf() < 0.7)
	_window(k, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(hw, 1.5, 0)), 0.8, 0.7)
	_window(k, Transform3D(Basis(Vector3.UP, PI), Vector3(0, 1.52, -hd)), 0.8, 0.65, false)
	_door(k, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-hw, 0.0, door)), 1.0, 1.95, ajar)
	# the stack stands outside the far end and draws in above the eaves
	var z := hd + thick * 0.5 + 0.3
	k.box("stone", STONE, Vector3(1.7, tall + 1.0, 0.9), Vector3(0, tall * 0.5, z))
	k.box("stone", STONE.darkened(0.05), Vector3(1.25, 0.5, 0.85), Vector3(0, tall + 0.7, z))
	k.box("stone", STONE, Vector3(0.8, rise + 0.9, 0.75), Vector3(0, tall + 0.6 + rise * 0.5, z))
	k.box("stone", STONE.lightened(0.08), Vector3(0.98, 0.14, 0.93), Vector3(0, tall + rise + 1.05, z))

# ---- yard things ----

func _barrel(k: Kit, p: Vector3, size := 1.0) -> void:
	k.drum("wood", GREY, p, p + Vector3(0, 0.42, 0) * size, 0.24 * size, 0.29 * size, 9)
	k.drum("wood", GREY, p + Vector3(0, 0.42, 0) * size, p + Vector3(0, 0.84, 0) * size, 0.29 * size, 0.24 * size, 9)
	for y in [0.2, 0.64]:
		k.drum("wood", DARK, p + Vector3(0, y, 0) * size, p + Vector3(0, y + 0.05, 0) * size, 0.29 * size, 0.29 * size, 9)

func _logs(k: Kit, p: Vector3, long: float, rows: int) -> void:
	for j in rows:
		for i in int(long / 0.19) - j:
			var z := p.z + (i + j * 0.5) * 0.19
			k.drum("wood", OAK.lightened(k.r.randf() * 0.2), Vector3(p.x - 0.4, p.y + 0.09 + j * 0.16, z), Vector3(p.x + 0.4 + k.r.randf() * 0.08, p.y + 0.09 + j * 0.16, z), 0.09, 0.085, 5)

func _bench(k: Kit, p: Vector3, along: Vector3) -> void:
	k.beam(GREY, p + Vector3(0, 0.45, 0) - along * 0.8, p + Vector3(0, 0.45, 0) + along * 0.8, 0.07 if absf(along.x) < 0.5 else 0.34, 0.34 if absf(along.x) < 0.5 else 0.07)
	for s in [-0.6, 0.6]:
		k.beam(OAK, p + along * s - Vector3(0, 0.1, 0), p + along * s + Vector3(0, 0.43, 0), 0.1, 0.1)

func _cart(k: Kit, t: Transform3D) -> void:
	var was := k.at
	k.at = t
	k.box("wood", GREY, Vector3(1.4, 0.08, 2.4), Vector3(0, 0.85, 0))
	for s in [-1.0, 1.0]:
		k.box("wood", GREY, Vector3(0.05, 0.42, 2.4), Vector3(s * 0.7, 1.08, 0), Vector3(0, 0, -s * 8.0))
		k.beam(OAK, Vector3(s * 0.42, 0.82, 1.1), Vector3(s * 0.38, 0.3, 3.1), 0.08, 0.08)
		for i in 10:
			var a := i * TAU / 10.0
			var b := (i + 1) * TAU / 10.0
			var hub := Vector3(s * 0.88, 0.62, -0.1)
			k.beam(OAK, hub + Vector3(0, cos(a), sin(a)) * 0.6, hub + Vector3(0, cos(b), sin(b)) * 0.6, 0.09, 0.08)
			if i % 2 == 0:
				k.beam(GREY, hub, hub + Vector3(0, cos(a), sin(a)) * 0.6, 0.05, 0.05)
	k.beam(OAK, Vector3(-0.95, 0.62, -0.1), Vector3(0.95, 0.62, -0.1), 0.1, 0.1)
	k.box("wood", GREY, Vector3(1.4, 0.4, 0.05), Vector3(0, 1.06, 1.18))
	k.at = was

func _rick(k: Kit, p: Vector3) -> void:
	k.drum("thatch", THATCH.lightened(0.12), p - Vector3(0, 0.3, 0), p + Vector3(0, 2.0, 0), 1.6, 1.95, 14)
	k.drum("thatch", THATCH.darkened(0.08), p + Vector3(0, 1.95, 0), p + Vector3(0, 3.9, 0), 2.25, 0.0, 14)

## Along the ground through the points: "rails", "wattle" or "wall".
func _fence(k: Kit, points: Array, kind: String) -> void:
	for i in points.size() - 1:
		var a: Vector2 = points[i]
		var b: Vector2 = points[i + 1]
		var n := maxi(1, roundi(a.distance_to(b) / (1.9 if kind != "wall" else 1.3)))
		for j in n:
			var p := a.lerp(b, j / float(n))
			var q := a.lerp(b, (j + 1.0) / n)
			var g := _ground(p.x, p.y)
			var h := _ground(q.x, q.y)
			var up := Vector3(0, 1, 0)
			match kind:
				"rails":
					k.beam(GREY, g - up * 0.3, g + up * 1.05, 0.12, 0.12)
					for y in [0.45, 0.88]:
						k.beam(GREY, g + up * (y + k.r.randf_range(-0.04, 0.04)), h + up * (y + k.r.randf_range(-0.04, 0.04)), 0.05, 0.09)
				"wattle":
					k.beam(OAK, g - up * 0.3, g + up * (1.0 + k.r.randf() * 0.15), 0.07, 0.07)
					var side := Vector3(q.y - p.y, 0, p.x - q.x).normalized() * 0.035
					for w in 8:
						k.beam(GREY.lightened(k.r.randf() * 0.1), g + up * (0.06 + w * 0.115) + side * (1 if w % 2 else -1), h + up * (0.06 + w * 0.115) - side * (1 if w % 2 else -1), 0.05, 0.1)
				"wall":
					var tall := 1.0 + k.r.randf() * 0.22
					var y0 := minf(g.y, h.y) - 0.3
					k.wall("stone", STONE.darkened(k.r.randf() * 0.1), p, q + (q - p).normalized() * 0.04, y0, y0 + 0.3 + tall + absf(g.y - h.y) * 0.5, 0.5)
					k.wall("stone", STONE.lightened(0.05), p, q, y0 + 0.3 + tall + absf(g.y - h.y) * 0.5, y0 + 0.42 + tall + absf(g.y - h.y) * 0.5, 0.6)

func _kit(seed_: int) -> Kit:
	var k := Kit.new()
	k.r.seed = seed_
	return k

# ---- the places ----

func _mill() -> void:
	var p: Vector2 = land.spot("mill")
	var c: float = land.cx(p.y)
	var k := _kit(3)
	_stand(k, Vector2(c - 12.9, p.y), 0.0)
	const W := 7.0
	const L := 10.4
	const LOW := 2.7
	const TALL := 5.0
	var door := [[L * 0.5 - 0.65, L * 0.5 + 0.65, 0.0, 2.1], [1.4, 2.2, 1.1, 1.8]]
	for s in [-1.0, 1.0]:
		k.wall("stone", STONE, Vector2(s * W * 0.5, -L * 0.5), Vector2(s * W * 0.5, L * 0.5), -1.6, LOW, 0.6, door if s < 0 else [[1.6, 2.4, 1.1, 1.8], [7.9, 8.7, 1.1, 1.8]])
		k.wall("stone", STONE, Vector2(-W * 0.5, s * L * 0.5), Vector2(W * 0.5, s * L * 0.5), -1.6, LOW, 0.6, [[3.1, 3.9, 1.2, 1.9]] if s > 0 else [])
		k.wall("lime", LIME, Vector2(s * (W * 0.5 + 0.1), -L * 0.5 - 0.1), Vector2(s * (W * 0.5 + 0.1), L * 0.5 + 0.1), LOW, TALL, 0.3, [[2.6, 3.4, 3.6, 4.3], [7.0, 7.8, 3.6, 4.3]])
		k.wall("lime", LIME, Vector2(-W * 0.5, s * (L * 0.5 + 0.1)), Vector2(W * 0.5, s * (L * 0.5 + 0.1)), LOW, TALL, 0.3)
		k.gable("lime", LIME.darkened(0.04), W + 0.5, TALL, 4.2, s * (L * 0.5 + 0.1), 0.3)
		for i in 6:
			var z := (i / 5.0 - 0.5) * (L + 0.2)
			k.beam(OAK, Vector3(s * (W * 0.5 + 0.1), LOW, z), Vector3(s * (W * 0.5 + 0.1), TALL, z), 0.38, 0.2)
		k.beam(OAK, Vector3(s * (W * 0.5 + 0.1), LOW + 0.05, -L * 0.5 - 0.2), Vector3(s * (W * 0.5 + 0.1), LOW + 0.05, L * 0.5 + 0.2), 0.24, 0.44)
		k.beam(OAK, Vector3(-W * 0.5 - 0.2, LOW + 0.05, s * (L * 0.5 + 0.1)), Vector3(W * 0.5 + 0.2, LOW + 0.05, s * (L * 0.5 + 0.1)), 0.24, 0.44)
		k.beam(OAK, Vector3(-W * 0.5, TALL, s * (L * 0.5 + 0.1)), Vector3(W * 0.5, TALL, s * (L * 0.5 + 0.1)), 0.22, 0.4)
		for x in [-1.8, 0.0, 1.8]:
			k.beam(OAK, Vector3(x, LOW, s * (L * 0.5 + 0.1)), Vector3(x, TALL + 4.0 * (1.0 - absf(x) / 3.6), s * (L * 0.5 + 0.1)), 0.18, 0.37)
		for z in [-2.2, 2.2]:
			_window(k, Transform3D(Basis(Vector3.UP, s * PI * 0.5), Vector3(s * (W * 0.5 + 0.1), 3.95, z)), 0.8, 0.7)
	k.box("lime", DARK, Vector3(W - 1.1, TALL - 0.4, L - 1.1), Vector3(0, TALL * 0.5, 0))
	k.roof("thatch", THATCH, W + 0.5, L + 0.5, TALL, 4.2, 0.4, 0.5)
	_door(k, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-W * 0.5 - 0.1, 0.0, 0.0)), 1.3, 2.1, 0.0)
	k.box("stone", STONE, Vector3(1.0, 4.4, 1.0), Vector3(0.9, TALL + 3.2, -2.6))
	k.box("stone", STONE.lightened(0.08), Vector3(1.2, 0.15, 1.2), Vector3(0.9, TALL + 5.4, -2.6))
	# the hoist, out over the yard
	k.box("wood", GREY, Vector3(2.0, 1.7, 1.5), Vector3(0, TALL + 1.5, L * 0.5 + 0.9))
	k.beam(OAK, Vector3(0, TALL + 2.5, L * 0.5), Vector3(0, TALL + 2.5, L * 0.5 + 2.3), 0.16, 0.16)
	for s in [-1.0, 1.0]:
		k.box("wood", GREY.darkened(0.15), Vector3(1.5, 0.08, 2.0), Vector3(s * 0.6, TALL + 2.72, L * 0.5 + 0.9), Vector3(0, 0, -s * 35.0))
	k.beam(THATCH, Vector3(0, TALL + 2.4, L * 0.5 + 2.2), Vector3(0, 1.0, L * 0.5 + 2.2), 0.03, 0.03)
	k.drum("lime", LIME.darkened(0.1), Vector3(0, 0.2, L * 0.5 + 2.2), Vector3(0, 1.0, L * 0.5 + 2.2), 0.3, 0.16, 8)
	# the yard
	for q: Vector3 in [Vector3(-4.2, 0, 2.6), Vector3(-4.3, 0, 3.4)]:
		k.drum("stone", STONE.lightened(0.1), q + Vector3(0, 0.62, 0), q + Vector3(-0.2, 0.68, 0), 0.62, 0.62, 14)
	for q: Vector3 in [Vector3(-4.4, 0, -1.6), Vector3(-4.5, 0, -2.3), Vector3(-5.0, 0, -1.9)]:
		k.drum("lime", LIME.darkened(0.12), q, q + Vector3(0.05, 0.78, 0), 0.3, 0.14, 8)
	_barrel(k, Vector3(-4.2, 0, -3.6))
	_cart(k, k.at * Transform3D(Basis(Vector3.UP, 0.7), Vector3(-9.0, 0, 4.5)))
	k.at = Transform3D.IDENTITY
	_fence(k, [Vector2(c - 25, p.y - 13), Vector2(c - 33, p.y - 12), Vector2(c - 34, p.y - 10)], "rails")
	_fence(k, [Vector2(c - 35, p.y - 4), Vector2(c - 32, p.y + 13), Vector2(c - 14, p.y + 15)], "rails")
	# hatches across the mouth of the wheel pit
	for x in [-8.2, -6.4, -4.6]:
		k.beam(OAK, Vector3(c + x, -1.9, p.y - 4.4), Vector3(c + x, 1.0, p.y - 4.4), 0.2, 0.2)
	k.beam(OAK, Vector3(c - 8.6, 0.95, p.y - 4.4), Vector3(c - 4.3, 0.95, p.y - 4.4), 0.2, 0.2)
	for x in [-7.3, -5.5]:
		k.box("wood", GREY, Vector3(1.55, 0.7, 0.07), Vector3(c + x, -0.35, p.y - 4.4))
		k.beam(OAK, Vector3(c + x, -0.4, p.y - 4.4), Vector3(c + x, 1.35, p.y - 4.4), 0.09, 0.12)
	_raise(k)
	_wheel(Vector3(c - 6.4, 0.75, p.y))
	_bridge(land.spot("bridge"))

func _wheel(at: Vector3) -> void:
	mill_wheel = Node3D.new()
	mill_wheel.position = at
	add_child(mill_wheel)
	var k := _kit(4)
	k.drum("wood", OAK, Vector3(-3.2, 0, 0), Vector3(1.0, 0, 0), 0.17, 0.17, 8)
	for i in 16:
		var a := i * TAU / 16.0
		var b := (i + 1) * TAU / 16.0
		var u := Vector3(0, cos(a), sin(a))
		var v := Vector3(0, cos(b), sin(b))
		for s in [-0.5, 0.5]:
			k.beam(OAK, Vector3(s, 0, 0) + u * 2.02, Vector3(s, 0, 0) + v * 2.02, 0.09, 0.22)
			if i % 2 == 0:
				k.beam(GREY, Vector3(s, 0, 0), Vector3(s, 0, 0) + u * 2.0, 0.08, 0.1)
		k.block("wood", GREY, Transform3D(Basis(Vector3.RIGHT, u, Vector3.RIGHT.cross(u)), u * 2.08), Vector3(1.1, 0.52, 0.05))
	var i := MeshInstance3D.new()
	i.mesh = k.mesh()
	mill_wheel.add_child(i)

func _bridge(p: Vector2) -> void:
	var k := _kit(5)
	var c: float = land.cx(p.y)
	for i in 38:
		var x := c - 9.6 + i * 0.52
		k.box("wood", GREY.darkened(k.r.randf() * 0.12), Vector3(0.48, 0.08, 1.7), Vector3(x, 0.38 + k.r.randf() * 0.015, p.y), Vector3(0, k.r.randf_range(-2, 2), 0))
	for s in [-1.0, 1.0]:      # boards down to the bank at either end
		var foot := _ground(c + s * 12.4, p.y) + Vector3(0, 0.02, 0)
		for z in [-0.57, 0.0, 0.57]:
			k.beam(GREY.darkened(k.r.randf() * 0.12), Vector3(c + s * 9.7, 0.38, p.y + z), foot + Vector3(0, 0, z), 0.08, 0.54)
	for z in [-0.6, 0.6]:
		k.beam(OAK, Vector3(c - 9.8, 0.22, p.y + z), Vector3(c + 9.8, 0.22, p.y + z), 0.22, 0.18)
	for x in [-9.4, -5.6, 5.6, 9.4]:      # nothing in midstream, or drifting timber lodges against it
		for z in [-0.85, 0.85]:
			k.beam(OAK, Vector3(c + x, -1.9, p.y + z * 1.15), Vector3(c + x, 1.35 if z < 0 else 0.4, p.y + z), 0.17, 0.17)
		k.beam(OAK, Vector3(c + x, 0.1, p.y - 1.05), Vector3(c + x, 0.1, p.y + 1.05), 0.16, 0.16)
	for y in [0.85, 1.28]:
		k.beam(GREY, Vector3(c - 9.4, y, p.y - 0.85), Vector3(c + 9.4, y, p.y - 0.85), 0.07, 0.1)
	_raise(k)

## Yours, if you mend it. The thatch has gone in at one end and the door hangs open.
func _cottage() -> void:
	var p: Vector2 = land.spot("cottage")
	var k := _kit(8)
	_stand(k, p, -0.5, 0.05)
	_house(k, 5.2, 7.4, 2.45, "timber", 2.65, 1.9, [[-1, 1], [-1, 2], [1, 2]], true)
	for i in 5:           # what is left of the rafters, and what fell
		k.beam(OAK, Vector3(-2.95, 2.5, -3.0 + i * 0.62), Vector3(0, 5.5, -3.0 + i * 0.62), 0.09, 0.09)
	var fell := _kit(8)
	_stand(fell, p, -0.5, 0.05)
	fell.beam(OAK, Vector3(-2.2, 0.1, -2.4), Vector3(0.6, 1.5, -1.2), 0.1, 0.1)
	fell.beam(OAK, Vector3(-1.0, 0.1, -0.6), Vector3(1.6, 0.35, -2.6), 0.1, 0.1)
	fell.box("thatch", THATCH.darkened(0.35), Vector3(1.7, 0.4, 1.5), Vector3(-0.8, 0.2, -1.9), Vector3(8, 25, 12))
	_raise(fell)
	litter = get_child(-1)
	k.box("stone", STONE.darkened(0.45), Vector3(1.3, 0.12, 0.7), Vector3(0, 0.12, 3.2))
	k.box("wood", GREY, Vector3(1.3, 0.06, 0.7), Vector3(1.3, 0.72, 0.6), Vector3(0, 12, 0))
	for q: Vector2 in [Vector2(0.8, 0.4), Vector2(1.85, 0.25), Vector2(0.8, 0.9), Vector2(1.85, 0.9)]:
		k.beam(OAK, Vector3(q.x, 0.05, q.y), Vector3(q.x, 0.72, q.y), 0.07, 0.07)
	_barrel(k, Vector3(-3.3, 0, -0.6))
	_logs(k, Vector3(3.3, 0, -2.4), 1.8, 3)
	k.at = Transform3D.IDENTITY
	_fence(k, [p + Vector2(-8, 9), p + Vector2(1, 11), p + Vector2(10, 7), p + Vector2(12, -3)], "wattle")
	_fence(k, [p + Vector2(8, -11), p + Vector2(0, -12)], "wattle")
	k.box("wood", GREY, Vector3(1.8, 0.05, 0.9), _ground(p.x + 10.6, p.y - 7.0) + Vector3(0, 0.12, 0), Vector3(4, 60, 3))
	_raise(k)

func _church(p: Vector2) -> void:
	var k := _kit(9)
	_stand(k, p, -1.2, 0.05)
	const W := 7.0
	const TALL := 5.2
	var lancet := func(t: float, w := 0.8, y0 := 1.7, y1 := 4.0) -> Array: return [t - w * 0.5, t + w * 0.5, y0, y1]
	for s in [-1.0, 1.0]:
		var holes := [lancet.call(2.4), lancet.call(6.0), lancet.call(12.6)]
		holes.append([8.5, 9.9, 0.0, 2.4] if s < 0 else lancet.call(9.4))
		k.wall("stone", STONE, Vector2(s * W * 0.5, -7), Vector2(s * W * 0.5, 7), -1.0, TALL, 0.7, holes)
		k.wall("stone", STONE.darkened(0.04), Vector2(s * 2.5, -13), Vector2(s * 2.5, -7), -1.0, 4.0, 0.6, [lancet.call(3.0, 0.7, 1.5, 3.2)])
		for z in [-6.9, -2.8, 0.7 if s > 0 else 4.2, 6.6]:
			k.box("stone", STONE.darkened(0.06), Vector3(0.9, 4.6, 0.7), Vector3(s * (W * 0.5 + 0.6), 1.3, z))
			k.box("stone", STONE, Vector3(1.0, 0.7, 0.72), Vector3(s * (W * 0.5 + 0.35), 3.8, z), Vector3(0, 0, -s * 40.0))
		for h: Array in holes:
			_arch(k, Vector3(s * W * 0.5, 0, -7.0), s, h, 0.7)
	k.wall("stone", STONE, Vector2(-W * 0.5, -7), Vector2(W * 0.5, -7), -1.0, TALL, 0.7, [[2.4, 4.6, 0.0, 3.4]])
	k.gable("stone", STONE, W + 0.7, TALL, 3.6, -7.0, 0.7)
	k.wall("stone", STONE, Vector2(-2.5, -13), Vector2(2.5, -13), -1.0, 4.0, 0.6, [[1.6, 3.4, 1.4, 3.6]])
	k.gable("stone", STONE, 5.6, 4.0, 2.7, -13.0, 0.6)
	k.box("wood", OAK, Vector3(0.09, 2.2, 0.12), Vector3(0, 2.5, -13))
	k.box("stone", STONE.darkened(0.15), Vector3(W, 0.14, 20.0), Vector3(0, 0.02, -3.0))
	_inside_church(k, W, TALL, lancet)
	k.roof("stone", SLATE, W + 0.7, 13.9, TALL, 3.6, 0.14, 0.25, [], 0.05)
	k.roof("stone", SLATE, 5.6, 6.2, 4.0, 2.7, 0.14, 0.25, [], 0.03)
	# the porch
	for s in [-1.0, 1.0]:
		k.wall("stone", STONE, Vector2(-W * 0.5 - 2.6, 2.2 + s * 1.35), Vector2(-W * 0.5, 2.2 + s * 1.35), -0.6, 2.3, 0.4)
		k.box("stone", SLATE, Vector3(2.9, 0.12, 2.15), Vector3(-W * 0.5 - 1.4, 2.95, 2.2 + s * 0.85), Vector3(s * 38.0, 0, 0))
	k.beam(OAK, Vector3(-W * 0.5 - 2.6, 2.3, 0.9), Vector3(-W * 0.5 - 2.6, 2.3, 3.5), 0.2, 0.25)
	_door(k, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(-W * 0.5, 0.0, 2.2)), 1.4, 2.4, -1.75)
	# the tower
	const T := 5.4
	const H := 19.0
	var z := 7.0 + T * 0.5
	for s in [-1.0, 1.0]:
		k.wall("stone", STONE.lightened(0.05), Vector2(s * T * 0.5, z - T * 0.5), Vector2(s * T * 0.5, z + T * 0.5), -1.2, H, 0.8, [[2.0, 3.4, 14.4, 16.9], [2.5, 2.9, 6.6, 8.0]])
		k.wall("stone", STONE.lightened(0.05), Vector2(-T * 0.5, z + s * T * 0.5), Vector2(T * 0.5, z + s * T * 0.5), -1.2, H, 0.8, [[2.0, 3.4, 14.4, 16.9]] + ([[1.9, 3.5, 3.2, 6.4]] if s > 0 else []))
		for x in [-1.0, 1.0]:
			k.box("stone", STONE, Vector3(1.0, 13.0, 1.0), Vector3(x * T * 0.5, 5.1, z + s * T * 0.5))
			k.box("stone", STONE.lightened(0.08), Vector3(0.9, 0.12, 0.9), Vector3(x * T * 0.5, 11.7, z + s * T * 0.5), Vector3(s * 14.0, 0, x * -14.0))
		for y in [5.4, 13.2, H - 0.1]:
			k.box("stone", STONE.lightened(0.12), Vector3(T + 1.0, 0.2, 0.2), Vector3(0, y, z + s * (T * 0.5 + 0.4)))
			k.box("stone", STONE.lightened(0.12), Vector3(0.2, 0.2, T + 1.0), Vector3(s * (T * 0.5 + 0.4), y, z))
		for i in 4:
			k.box("stone", STONE.lightened(0.05), Vector3(0.95, 1.5 if i % 3 == 0 else 1.3, 0.5), Vector3((i / 3.0 - 0.5) * (T - 0.15), H + 0.55, z + s * (T * 0.5 + 0.12)))
			k.box("stone", STONE.lightened(0.05), Vector3(0.5, 1.5 if i % 3 == 0 else 1.3, 0.95), Vector3(s * (T * 0.5 + 0.12), H + 0.55, z + (i / 3.0 - 0.5) * (T - 0.15)))
		k.box("stone", STONE.lightened(0.05), Vector3(T, 0.7, 0.5), Vector3(0, H + 0.2, z + s * (T * 0.5 + 0.12)))
		k.box("stone", STONE.lightened(0.05), Vector3(0.5, 0.7, T), Vector3(s * (T * 0.5 + 0.12), H + 0.2, z))
		for y in 5:                 # louvres before the bell
			k.box("wood", GREY, Vector3(1.4, 0.05, 0.4), Vector3(0, 14.7 + y * 0.48, z + s * T * 0.5), Vector3(s * 35.0, 0, 0))
			k.box("wood", GREY, Vector3(0.4, 0.05, 1.4), Vector3(s * T * 0.5, 14.7 + y * 0.48, z), Vector3(0, 0, -s * 35.0))
	k.box("lime", DARK, Vector3(T - 1.2, H - 1.0, T - 1.2), Vector3(0, H * 0.5 - 0.3, z))
	k.drum("stone", SLATE, Vector3(0, H, z), Vector3(0, H + 3.4, z), 2.6, 0.0, 4)
	k.beam(DARK, Vector3(0, H + 3.2, z), Vector3(0, H + 4.7, z), 0.05, 0.05)
	k.box("wood", Color(0.7, 0.55, 0.25), Vector3(0.7, 0.28, 0.03), Vector3(0.12, H + 4.5, z))
	for i in 15:               # graves
		var q := Vector3(k.r.randf_range(-15, -7) if i < 9 else k.r.randf_range(7, 13), 0, k.r.randf_range(-12, 9))
		if q.x < 0 and absf(q.z - 2.2) < 1.6:
			continue
		var t := k.at * q
		q = k.at.affine_inverse() * _ground(t.x, t.z)
		if i % 3 == 0:
			k.beam(GREY, q, q + Vector3(0.03, 0.95, 0), 0.1, 0.07)
			k.beam(GREY, q + Vector3(0, 0.66, -0.3), q + Vector3(0, 0.66, 0.3), 0.07, 0.1)
		else:
			k.box("stone", STONE.darkened(k.r.randf() * 0.2), Vector3(0.14, 1.3, 0.62), q + Vector3(0, 0.3, 0), Vector3(k.r.randf_range(-6, 6), k.r.randf_range(-10, 10), k.r.randf_range(-9, 9)))
	k.at = Transform3D.IDENTITY
	var yard := []
	for i in 23:               # the wall, open towards the village
		yard.append(p + Vector2.from_angle(-1.92 + i * (TAU - 0.24) / 22.0) * (20.5 + sin(i * 1.7) * 0.8))
	_fence(k, yard, "wall")
	_raise(k)

## Whitewash, oak and a stone floor, and nothing to spare: benches to kneel at, a table with a cloth, a pulpit, a font.
func _inside_church(k: Kit, w: float, tall: float, lancet: Callable) -> void:
	var white := LIME.lightened(0.12)
	for s in [-1.0, 1.0]:
		var holes := [lancet.call(2.4), lancet.call(6.0), lancet.call(12.6)]
		holes.append([8.4, 10.0, 0.0, 2.5] if s < 0 else lancet.call(9.4))
		k.wall("lime", white, Vector2(s * (w * 0.5 - 0.37), -6.65), Vector2(s * (w * 0.5 - 0.37), 6.9), 0.08, tall, 0.05, holes.map(func(h: Array) -> Array: return [h[0] - 0.35, h[1] - 0.35, h[2], h[3]]))
		k.wall("lime", white, Vector2(s * 2.18, -12.7), Vector2(s * 2.18, -7.3), 0.08, 4.0, 0.05, [lancet.call(2.7, 0.7, 1.5, 3.2)])
	k.wall("lime", white, Vector2(-w * 0.5, 6.85), Vector2(w * 0.5, 6.85), 0.0, tall, 0.12)
	k.gable("lime", white, w, tall, 3.4, 6.8, 0.05)
	k.gable("lime", white, w, tall, 3.4, -6.6, 0.05)
	k.wall("lime", white, Vector2(-w * 0.5, -6.62), Vector2(w * 0.5, -6.62), 0.08, tall, 0.05, [[2.4, 4.6, 0.0, 3.4]])
	k.box("stone", STONE.darkened(0.1), Vector3(4.6, 0.16, 5.6), Vector3(0, 0.1, -9.9))      # a step up to the table
	for z in [-4.4, -0.6, 3.4]:
		k.beam(OAK, Vector3(-w * 0.5, tall - 0.1, z), Vector3(w * 0.5, tall - 0.1, z), 0.28, 0.26)
		k.beam(OAK, Vector3(0, tall, z), Vector3(0, tall + 3.1, z), 0.18, 0.18)
	for z: float in PEWS:
		for s in [-1.0, 1.0]:
			if s < 0 and z > 0.9 and z < 3.6:        # the way in
				continue
			k.box("wood", OAK.lightened(0.06), Vector3(2.0, 0.06, 0.36), Vector3(s * 1.95, 0.52, z))
			k.box("wood", OAK, Vector3(2.0, 0.34, 0.05), Vector3(s * 1.95, 0.84, z + 0.21), Vector3(-6, 0, 0))
			for e in [-0.96, 0.96]:
				k.box("wood", OAK.darkened(0.08), Vector3(0.07, 0.92, 0.46), Vector3(s * 1.95 + e, 0.53, z + 0.04))
	k.box("wood", OAK, Vector3(1.7, 0.08, 0.75), Vector3(0, 0.98, -12.0))
	for x in [-0.72, 0.72]:
		for z in [-12.28, -11.72]:
			k.beam(OAK, Vector3(x, 0.1, z), Vector3(x, 0.96, z), 0.1, 0.1)
	k.box("lime", Color(0.86, 0.84, 0.78), Vector3(1.78, 0.02, 0.82), Vector3(0, 1.03, -12.0))
	k.box("lime", Color(0.84, 0.82, 0.76), Vector3(1.78, 0.34, 0.015), Vector3(0, 0.87, -11.58))
	for x in [-0.5, 0.5]:
		k.drum("wood", Color(0.62, 0.55, 0.34), Vector3(x, 1.03, -12.05), Vector3(x, 1.2, -12.05), 0.06, 0.03, 8)
		k.drum("lime", Color(0.88, 0.84, 0.7), Vector3(x, 1.2, -12.05), Vector3(x, 1.44, -12.05), 0.022, 0.02, 8)
	k.drum("wood", OAK, Vector3(2.35, 0.08, -5.7), Vector3(2.35, 1.0, -5.7), 0.16, 0.2, 8)
	k.drum("wood", OAK.lightened(0.04), Vector3(2.35, 1.0, -5.7), Vector3(2.35, 2.0, -5.7), 0.6, 0.66, 8)
	k.box("wood", OAK, Vector3(0.5, 0.04, 0.4), Vector3(2.2, 2.06, -5.2), Vector3(18, 0, 0))
	k.drum("stone", STONE.lightened(0.08), Vector3(-2.2, 0.08, 5.6), Vector3(-2.2, 0.75, 5.6), 0.26, 0.2, 8)
	k.drum("stone", STONE.lightened(0.1), Vector3(-2.2, 0.75, 5.6), Vector3(-2.2, 1.1, 5.6), 0.3, 0.46, 8)

const PEWS := [-4.3, -3.0, -1.7, -0.4, 4.4]      # how far along the nave the benches stand

## Turns the square head of an opening into a pointed one. `h` is the hole as Kit.wall takes it.
func _arch(k: Kit, foot: Vector3, s: float, h: Array, thick: float) -> void:
	var mid: float = (h[0] + h[1]) * 0.5
	var drop: float = (h[1] - h[0]) * 0.8
	for o in [-1.0, 1.0]:
		var x: float = o * (thick * 0.5 + 0.005)
		for e: float in [h[0], h[1]]:
			k.face("stone", STONE, [foot + Vector3(x, h[3], e), foot + Vector3(x, h[3], mid), foot + Vector3(x, h[3] - drop, e)], Vector3(o, 0, 0))
	for e: float in [h[0], h[1]]:
		k.face("stone", STONE.darkened(0.2), [foot + Vector3(-thick * 0.5, h[3], mid), foot + Vector3(thick * 0.5, h[3], mid), foot + Vector3(thick * 0.5, h[3] - drop, e), foot + Vector3(-thick * 0.5, h[3] - drop, e)], Vector3(0, -1, mid - e))

func _village() -> void:
	var i := 0
	var k := _kit(20)
	for h: Array in land.layout.houses:
		var p := Vector2(h[0], h[1])
		_stand(k, p, h[2], 0.05)
		_house(k, h[3], h[4], 2.5 + k.r.randf() * 0.4, h[5], [0.6, -1.0, 1.1][i % 3])
		var x: float = -h[3] * 0.5 - 0.6
		match i % 4:
			0:
				_barrel(k, Vector3(x, 0, -2.2))
				_bench(k, Vector3(x - 0.1, 0, 2.6), Vector3.BACK)
			1:
				_logs(k, Vector3(h[3] * 0.5 + 0.8, 0, -2.0), 2.6, 5)
				_barrel(k, Vector3(x, 0, 2.7), 0.8)
			2:
				_cart(k, k.at * Transform3D(Basis(Vector3.UP, 0.3), Vector3(x - 1.6, 0, -3.4)))
			3:
				_bench(k, Vector3(x - 0.1, 0, -2.7), Vector3.BACK)
				_logs(k, Vector3(h[3] * 0.5 + 0.8, 0, 0.4), 2.0, 4)
		var garden := []                  # a plot behind each house
		for q: Vector3 in [Vector3(h[3] * 0.5, 0, -h[4] * 0.5), Vector3(h[3] * 0.5 + 9, 0, -h[4] * 0.5 - 0.5), Vector3(h[3] * 0.5 + 9.5, 0, h[4] * 0.5), Vector3(h[3] * 0.5 + 0.2, 0, h[4] * 0.5)]:
			var g := k.at * q
			garden.append(Vector2(g.x, g.z))
		if not land.on_path(garden[1].x, garden[1].y) and not land.on_path(garden[2].x, garden[2].y):
			var was := k.at
			k.at = Transform3D.IDENTITY
			_fence(k, garden, "wattle" if i % 2 else "rails")
			k.at = was
		i += 1
	k.at = Transform3D.IDENTITY
	var w: Vector2 = land.spot("well")
	var g := _ground(w.x, w.y)
	for a in 8:
		k.box("stone", STONE, Vector3(0.62, 1.1, 0.3), g + Vector3(sin(a * PI * 0.25) * 0.75, 0.35, cos(a * PI * 0.25) * 0.75), Vector3(0, a * 45.0, 0))
	for s in [-1.0, 1.0]:
		k.beam(OAK, g + Vector3(s * 0.95, 0, 0), g + Vector3(s * 0.95, 2.1, 0), 0.14, 0.14)
		k.box("wood", GREY, Vector3(2.5, 0.05, 0.95), g + Vector3(0, 2.25, s * 0.38), Vector3(s * 38.0, 0, 0))
	k.drum("wood", OAK, g + Vector3(-0.95, 1.35, 0), g + Vector3(1.05, 1.35, 0), 0.12, 0.12, 8)
	k.beam(THATCH, g + Vector3(0.1, 1.3, 0), g + Vector3(0.1, 0.75, 0), 0.03, 0.03)
	k.drum("wood", GREY, g + Vector3(0.1, 0.5, 0), g + Vector3(0.1, 0.78, 0), 0.13, 0.17, 8)
	k.drum("lime", DARK, g + Vector3(0, 0.5, 0), g + Vector3(0, 0.52, 0), 0.6, 0.6, 8)
	if not land.beyond:
		for q: Vector2 in [Vector2(146, 200), Vector2(151, 205), Vector2(240, 208)]:
			_rick(k, _ground(q.x, q.y))
		_bench(k, _ground(191, 218), Vector3.RIGHT)
	_raise(k)

## Came down some winter past. Two of its frames still stand.
func _barn(p: Vector2) -> void:
	var k := _kit(31)
	_stand(k, p, 0.35, 0.05)
	k.wall("stone", STONE.darkened(0.05), Vector2(-3.4, -6.5), Vector2(-3.4, 6.5), -0.6, 0.9, 0.5, [[5.4, 8.0, 0.0, 0.9]])
	k.wall("stone", STONE.darkened(0.05), Vector2(3.4, -6.5), Vector2(3.4, 2.0), -0.6, 0.7, 0.5)
	k.wall("stone", STONE, Vector2(-3.4, -6.5), Vector2(3.4, -6.5), -0.6, 2.2, 0.5, [[4.2, 6.8, 1.3, 2.2]])
	for f: Array in [[-6.0, 0.0, 1.0], [-2.2, 6.0, 1.0], [1.8, 24.0, 0.93]]:       # crucks: the first upright, the last going over
		var was := k.at
		k.at = was * Transform3D(Basis(Vector3.RIGHT, deg_to_rad(f[1])), Vector3(0, 0, f[0]))
		for s in [-1.0, 1.0]:
			k.beam(GREY, Vector3(s * 3.1, 0, 0), Vector3(s * 2.5, 2.7, 0), 0.32, 0.24)
			k.beam(GREY, Vector3(s * 2.5, 2.6, 0), Vector3(0, 5.6 * f[2], 0), 0.28, 0.22)
		k.beam(GREY, Vector3(-2.4, 2.8, 0), Vector3(2.4, 2.8, 0), 0.24, 0.2)
		k.at = was
	k.beam(GREY, Vector3(-2.5, 2.9, -6.3), Vector3(-2.6, 2.7, -1.6), 0.18, 0.18)
	k.beam(GREY, Vector3(0, 5.6, -6.4), Vector3(0, 5.3, -1.2), 0.2, 0.2)
	for i in 8:                # rafters still up on one side
		k.beam(GREY, Vector3(-3.4, 1.8, -6.2 + i * 0.6), Vector3(-0.05, 5.5, -6.2 + i * 0.6), 0.09, 0.09)
	k.box("thatch", THATCH.darkened(0.3), Vector3(3.2, 0.3, 2.6), Vector3(-2.0, 3.65, -5.1), Vector3(0, 0, 47.8))
	k.box("thatch", THATCH.darkened(0.38), Vector3(4.6, 0.4, 5.2), Vector3(1.9, 0.75, 3.9), Vector3(6, 18, 15))
	k.box("thatch", THATCH.darkened(0.42), Vector3(3.0, 0.5, 2.2), Vector3(-1.6, 0.2, 1.0), Vector3(-7, 40, 5))
	for i in 12:
		var a := Vector3(k.r.randf_range(-3, 4.5), 0.15 + k.r.randf() * 0.5, k.r.randf_range(-3, 7.5))
		var turn := k.r.randf() * TAU
		k.beam(GREY.darkened(k.r.randf() * 0.15), a, a + Vector3(cos(turn), k.r.randf_range(-0.05, 0.22), sin(turn)) * k.r.randf_range(1.6, 3.6), 0.13, 0.13)
	_cart(k, k.at * Transform3D(Basis.from_euler(Vector3(0, 0.9, 0.16)), Vector3(-6.6, -0.12, 3.0)))
	_raise(k)

func _fold(p: Vector2) -> void:
	var k := _kit(41)
	var ring := []
	for i in 19:
		ring.append(p + Vector2.from_angle(1.05 + i * (TAU - 0.34) / 18.0) * (7.6 + sin(i * 2.1) * 0.5))
	_fence(k, ring, "wall")
	_fence(k, [p + Vector2(-7.2, 0.5), p + Vector2(-0.6, 1.4), p + Vector2(0.8, -7.0)], "wattle")
	_stand(k, p + Vector2(-3.4, -3.2), 0.75)
	for s in [-1.0, 1.0]:
		k.wall("stone", STONE.darkened(0.08), Vector2(s * 1.4, -1.7), Vector2(s * 1.4, 1.7), -0.5, 1.7, 0.4)
	k.wall("stone", STONE.darkened(0.08), Vector2(-1.4, -1.7), Vector2(1.4, -1.7), -0.5, 1.7, 0.4)
	k.wall("stone", STONE.darkened(0.08), Vector2(-1.4, 1.7), Vector2(1.4, 1.7), -0.5, 1.7, 0.4, [[0.95, 1.85, 0.0, 1.6]])
	for s in [-1.0, 1.0]:
		k.gable("stone", STONE.darkened(0.08), 3.2, 1.7, 1.3, s * 1.7, 0.4)
	k.roof("thatch", THATCH.darkened(0.3), 3.2, 3.8, 1.7, 1.3, 0.24, 0.25)
	k.box("wood", GREY, Vector3(1.6, 0.3, 0.5), Vector3(3.6, 0.2, 0.4))
	_raise(k)

func _small_things() -> void:
	var k := _kit(51)
	# the spring: a stone mouth and a trough
	var s: Vector2 = land.spot("spring")
	var g := _ground(s.x, s.y - 1.9)
	for q: Array in [[-0.75, 0.9], [0.75, 0.9]]:
		k.box("stone", STONE.darkened(0.1), Vector3(0.5, 1.2, 0.6), g + Vector3(q[0], 0.3, 0), Vector3(0, q[0] * 9.0, 0))
	k.box("stone", STONE.darkened(0.04), Vector3(2.2, 0.34, 0.75), g + Vector3(0, 1.02, 0), Vector3(0, 0, 2))
	k.box("lime", DARK, Vector3(1.0, 0.9, 0.3), g + Vector3(0, 0.4, -0.1))
	for i in 9:
		var a := 0.5 + i * (PI * 1.5 / 8.0) - PI * 0.25
		k.box("stone", STONE.darkened(k.r.randf() * 0.2), Vector3(0.62, 0.42, 0.42), _ground(s.x + cos(a) * 1.55, s.y + sin(a) * 1.55), Vector3(0, -rad_to_deg(a) + 90.0, k.r.randf_range(-6, 6)))
	# the lookout: a seat, and a beacon nobody has lit since the wars
	var l: Vector2 = land.spot("lookout")
	var b := _ground(l.x - 2.0, l.y - 2.0)
	k.beam(GREY, b - Vector3(0, 0.6, 0), b + Vector3(0, 6.4, 0), 0.3, 0.3)
	for i in 14:
		k.beam(OAK, b + Vector3(-0.35, 0.6 + i * 0.4, 0), b + Vector3(0.35, 0.6 + i * 0.4, 0), 0.05, 0.05)
	for i in 6:
		var o := Vector3(cos(i * TAU / 6.0), 0, sin(i * TAU / 6.0))
		k.beam(DARK, b + Vector3(0, 6.3, 0) + o * 0.2, b + Vector3(0, 7.1, 0) + o * 0.48, 0.05, 0.05)
	for turn in 3:
		var o := Vector3(cos(turn * TAU / 3.0), 0, sin(turn * TAU / 3.0))
		k.beam(GREY, b + o * 1.7 - Vector3(0, 0.3, 0), b + Vector3(0, 2.6, 0), 0.15, 0.15)
	k.drum("wood", GREY, _ground(l.x + 1.0, l.y + 0.2) + Vector3(0, 0.22, 0), _ground(l.x + 2.4, l.y - 1.6) + Vector3(0, 0.22, 0), 0.26, 0.24, 9)
	# the old stone where three holdings meet, and felled trunks for the manor's jury to sit on
	var c: Vector2 = land.spot("crossing")
	k.box("stone", STONE.darkened(0.12), Vector3(0.55, 1.5, 0.3), _ground(c.x + 3.2, c.y - 2.4) + Vector3(0, 0.35, 0), Vector3(4, 25, 7))
	for t: Array in [[Vector2(-5.6, 2.2), Vector2(-3.4, 4.8)], [Vector2(-1.8, 5.4), Vector2(1.2, 5.6)]]:
		var a := _ground(c.x + t[0].x, c.y + t[0].y)
		var e := _ground(c.x + t[1].x, c.y + t[1].y)
		k.drum("wood", GREY, a + Vector3(0, 0.2, 0), e + Vector3(0, 0.2, 0), 0.25, 0.22, 9)
	# the road over the hill, shut at the parish bound
	var g_: Vector2 = land.spot("gate")
	var way: Array = land.layout.get("gate_way", [23, -6])
	var out := Vector2(way[0], way[1]).normalized()    # which way the road runs there
	var over := Vector2(-out.y, out.x)                 # the gate itself is far.gd's, so that it can open
	for s_ in [-1.0, 1.0]:
		_fence(k, [g_ + over * s_ * 2.2, g_ + over * s_ * 9.0 + out * 0.8, g_ + over * s_ * 17.0], "wall")
	_raise(k)

## A tree the storm laid from bank to bank, roots first. You climb over it at the bank and timber floats under,
## but there is no way past it for a horse.
func _fallen(a: Vector2, b: Vector2) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(a.y)
	var foot := _ground(a.x, a.y) + Vector3(0, 0.35, 0)
	var tip := _ground(b.x, b.y) + Vector3(0, 0.25, 0)
	add_child(Timber.log_between(foot, tip, 0.33, int(-a.y), "alder root"))
	var dir := (tip - foot).normalized()
	for i in 9:                # what is left of its boughs, none of them hanging in the stream
		var t := r.randf_range(0.42, 0.97)
		var from := foot.lerp(tip, t)
		var out := (dir * r.randf_range(0.5, 1.2) + dir.cross(Vector3.UP).normalized() * r.randf_range(0.3, 1.1) * (1.0 if i % 2 else -1.0) + Vector3(0, r.randf_range(0.25, 1.1), 0)).normalized()
		add_child(Timber.log_between(from, from + out * r.randf_range(1.3, 3.4) * (1.2 - t * 0.5), r.randf_range(0.05, 0.1), i + int(-a.y), "alder snapped"))

## Three things to stop for on the long bends. Nobody says anything about them.
func _wayside() -> void:
	var at: Dictionary = land.layout.get("wayside", {})
	if at.is_empty():
		return
	# a dead tree by the bog, and a heron that thinks it is his
	var p := _ground(at.heron[0], at.heron[1])
	var boughs := []
	var i := MeshInstance3D.new()
	i.mesh = land.dead_tree(6.5, 0.3, 4, boughs)
	i.material_override = land.plain()
	i.position = p
	add_child(i)
	# he has the end of a low bough, well out from the rest
	var out := func(q: Vector3) -> float: return Vector2(q.x, q.z).length() - q.x * 0.4 - absf(q.y - 4.0) * 0.6
	var perch: Vector3 = boughs.reduce(func(a: Vector3, b: Vector3) -> Vector3: return b if out.call(b) > out.call(a) else a)
	add_child(Timber.log_between(_ground(p.x + 1.9, p.z + 1.6) + Vector3(0, 0.08, 0), _ground(p.x + 4.4, p.z + 0.2) + Vector3(0, 0.1, 0), 0.12, 13, "drift snapped"))
	var bird := Heron.new()
	bird.perches = [p + perch + Vector3(0, 0.02, 0), _ground(p.x + 24.0, p.z + 6.0), _ground(p.x + 34.0, p.z - 15.0)]
	add_child(bird)
	# the stone at the parish bound, with the mark they cut in it, and what somebody small has left on top
	var k := _kit(61)
	var grey := STONE.darkened(0.12)
	_stand(k, Vector2(at.bound[0], at.bound[1]), 0.35)
	k.at *= Transform3D(Basis.from_euler(Vector3(0.06, 0, 0.08)), Vector3.ZERO)
	var ring := func(y: float, x: float, z: float, lift: float) -> Array:
		return [Vector3(-x, y, -z), Vector3(x, y - lift * 0.4, -z * 0.94), Vector3(x * 0.9, y + lift * 0.5, z), Vector3(-x * 1.05, y + lift, z * 0.95)]
	var rings := [ring.call(-0.4, 0.2, 0.37, 0.0), ring.call(0.45, 0.185, 0.35, 0.05), ring.call(0.98, 0.15, 0.31, 0.12), ring.call(1.12, 0.1, 0.22, 0.09)]
	for j in 3:
		for q in 4:
			var a: Vector3 = rings[j][q]
			var b: Vector3 = rings[j][(q + 1) % 4]
			k.face("lime", grey.darkened(0.05 * ((j + q) % 3)), [a, b, rings[j + 1][(q + 1) % 4], rings[j + 1][q]], Vector3(a.x + b.x, 0.15, a.z + b.z))
	k.face("lime", grey.lerp(Color(0.36, 0.44, 0.22), 0.55), rings[3], Vector3.UP)
	k.box("lime", grey.darkened(0.42), Vector3(0.03, 0.22, 0.03), Vector3(-0.179, 0.64, 0.0), Vector3(0, 0, -4))
	k.box("lime", grey.darkened(0.42), Vector3(0.03, 0.03, 0.22), Vector3(-0.179, 0.64, 0.0), Vector3(0, 0, -4))
	for j in 4:
		var q := Vector3(-0.02 + j % 2 * 0.045, 1.155, -0.09 + j * 0.05)
		k.drum("wood", Color(0.62, 0.4, 0.2).darkened(j * 0.05), q, q + Vector3(0, 0.028, 0), 0.014, 0.006, 6)
	for q: Array in [[0.5, 0.45, 0.5], [-0.35, -0.6, 0.4], [-0.55, 0.35, 0.3]]:
		var g := _ground(at.bound[0] + q[0], at.bound[1] + q[1])
		Shape.put(self, Shape.blob(0.2, 1), grey, g, Vector3(0, q[1] * 200.0, 0), Vector3(1.2, 0.6, 0.9) * q[2])
	# hurdles from some spring's lambing, and the wool still on them
	var h := Vector2(at.hurdles[0], at.hurdles[1])
	for t: Array in [[Vector2(0, 0), 0.5, -14.0, 9], [Vector2(1.75, -0.95), 0.62, 20.0, 7], [Vector2(-1.7, 1.5), 1.1, -86.0, 5]]:
		_stand(k, h + t[0], t[1])
		k.at *= Transform3D(Basis(Vector3.RIGHT, deg_to_rad(t[2])), Vector3(0, 0.05, 0))
		_hurdle(k, t[3])
	_stand(k, h + Vector2(0.95, -0.35), 0.0)
	k.beam(OAK, Vector3(0, -0.3, 0), Vector3(0.12, 1.35, 0.05), 0.07, 0.07)
	_raise(k)

## Split ash, about as long as a man. `whole` of its ten rails are still there.
func _hurdle(k: Kit, whole: int) -> void:
	for x in [-0.92, 0.92]:
		k.beam(GREY, Vector3(x, -0.12, 0), Vector3(x, 1.12, 0), 0.05, 0.07)
	for i in 5:
		var y := 0.16 + i * 0.2
		if i * 2 < whole:
			k.beam(GREY.lightened(k.r.randf() * 0.12), Vector3(-0.96, y, 0.02), Vector3(0.96, y + k.r.randf_range(-0.03, 0.03), 0.02), 0.035, 0.06)
		else:                  # broken short
			k.beam(GREY.lightened(k.r.randf() * 0.12), Vector3(-0.96, y, 0.02), Vector3(k.r.randf_range(-0.5, 0.1), y - k.r.randf_range(0.05, 0.2), 0.04), 0.035, 0.06)
	k.beam(GREY, Vector3(-0.9, 0.12, -0.03), Vector3(0.0, 1.0, -0.03), 0.03, 0.05)
	for i in 4:
		var q := Vector3(k.r.randf_range(-0.8, 0.5), 0.2 + (k.r.randi() % 3) * 0.2, 0.05)
		k.box("lime", Color(0.93, 0.91, 0.84), Vector3(0.07, 0.025, 0.025) * k.r.randf_range(0.6, 1.3), q, Vector3(0, 0, k.r.randf_range(-40, 40)))

## Stands and looks. Come too near and he goes, slowly, to the bog; once you are well away he is back on his tree.
class Heron extends Node3D:
	const SHY := 11.0
	const AIR := Color(0.55, 0.6, 0.64)
	var perches: Array[Vector3] = []
	var on := 0
	var from := Vector3.ZERO
	var flown := 1.0           # how much of the way is done
	var wings: Array[Node3D] = []
	var legs := Node3D.new()
	var neck := Node3D.new()
	var clock := 0.0

	func _ready() -> void:
		position = perches[0]
		rotation.y = 0.9
		legs.position.y = 0.48         # they swing from the body
		add_child(legs)
		add_child(neck)
		for s: float in [-1.0, 1.0]:
			Shape.rod(legs, Vector3(s * 0.04, -0.48, 0.02), Vector3(s * 0.05, 0.0, 0), 0.007, 0.011, Color(0.5, 0.46, 0.3), 5)
		Shape.put(self, Shape.blob(0.05), AIR, Vector3(0, 0.58, 0.05), Vector3(24, 0, 0), Vector3(0.17, 0.19, 0.46))
		Shape.put(self, Shape.blob(0.05), AIR.darkened(0.5), Vector3(0, 0.5, 0.27), Vector3(32, 0, 0), Vector3(0.1, 0.07, 0.26))
		neck.position = Vector3(0, 0.64, -0.13)
		var bend := [Vector3.ZERO, Vector3(0, 0.1, -0.1), Vector3(0, 0.22, -0.06), Vector3(0, 0.36, -0.08)]
		for i in 3:
			Shape.rod(neck, bend[i], bend[i + 1], 0.036 - i * 0.006, 0.03 - i * 0.004, Color(0.8, 0.81, 0.79), 6)
		Shape.put(neck, Shape.blob(0.05), Color(0.86, 0.86, 0.84), bend[3] + Vector3(0, 0.01, -0.03), Vector3.ZERO, Vector3(0.055, 0.055, 0.12))
		Shape.rod(neck, bend[3] + Vector3(0, 0.02, -0.02), bend[3] + Vector3(0, -0.02, 0.17), 0.013, 0.003, Color(0.13, 0.13, 0.16), 4)
		Shape.rod(neck, bend[3] + Vector3(0, 0.005, -0.08), bend[3] + Vector3(0, -0.02, -0.25), 0.014, 0.002, Color(0.74, 0.6, 0.27), 5)
		for s: float in [-1.0, 1.0]:
			var w := Node3D.new()
			w.position = Vector3(s * 0.06, 0.63, 0.0)
			add_child(w)
			Shape.box(w, Vector3(0.42, 0.02, 0.22), AIR, Vector3(s * 0.21, 0, 0.04), Vector3(0, s * -8.0, 0))
			Shape.box(w, Vector3(0.36, 0.015, 0.14), AIR.darkened(0.62), Vector3(s * 0.57, 0, 0.09), Vector3(0, s * -20.0, 0))
			w.visible = false
			wings.append(w)

	func _process(dt: float) -> void:
		var cam := get_viewport().get_camera_3d()
		if cam == null:
			return
		clock += dt
		if flown >= 1.0:
			neck.rotation.y = 0.7 * sin(clock * 0.23) * absf(sin(clock * 0.11))        # nothing gets by him
			var off := cam.global_position.distance_to(global_position)
			if off < SHY:
				_go(on % (perches.size() - 1) + 1)
			elif on != 0 and off > 45.0 and cam.global_position.distance_to(perches[0]) > 45.0:
				_go(0)
			return
		var to := perches[on]
		flown = minf(1.0, flown + dt * 5.5 / maxf(from.distance_to(to), 8.0))
		position = from.lerp(to, flown * flown * (3.0 - 2.0 * flown)) + Vector3(0, sin(flown * PI) * 5.0, 0)
		var beat := sin(clock * 6.5) * 0.55
		wings[0].rotation.z = -beat
		wings[1].rotation.z = beat
		legs.rotation.x = lerpf(0.0, -1.4, smoothstep(0.0, 0.12, flown) * (1.0 - smoothstep(0.9, 1.0, flown)))
		if flown >= 1.0:
			for w in wings:
				w.visible = false
			legs.rotation.x = 0.0

	func _go(where: int) -> void:
		from = position
		on = where
		flown = 0.0
		var way := perches[on] - from
		rotation.y = atan2(-way.x, -way.z)
		neck.rotation.y = 0.0
		for w in wings:
			w.visible = true

func _stall(p: Vector2) -> void:
	var n := Node3D.new()
	n.position = Vector3(p.x, land.height(p.x, p.y), p.y)
	n.rotation.y = -PI * 0.5
	add_child(n)
	for x in [-1.25, 1.25]:
		for z in [-0.6, 0.6]:
			Shape.rod(n, Vector3(x, -0.2, z), Vector3(x, 2.15 + z * 0.3, z), 0.045, 0.04, OAK, 6)
	Shape.box(n, Vector3(2.9, 0.05, 1.7), Color(0.6, 0.42, 0.3), Vector3(0, 2.2, 0), Vector3(-17, 0, 0))
	Shape.box(n, Vector3(2.6, 0.07, 0.85), Color(0.5, 0.37, 0.23), Vector3(0, 0.88, 0.35))
	Shape.box(n, Vector3(2.55, 0.8, 0.05), Color(0.43, 0.31, 0.2), Vector3(0, 0.46, 0.74))
	Shape.box(n, Vector3(1.75, 0.42, 0.05), Color(0.27, 0.2, 0.14), Vector3(0, 1.98, 0.93))
	Shape.words(n, "Pike’s Wares", 0.27, Color(0.93, 0.86, 0.68), Vector3(0, 1.985, 0.965))
	for i in 5:
		Shape.put(n, Shape.tube(0.09, 0.12, 0.2, 8), [Color(0.55, 0.33, 0.2), Color(0.45, 0.42, 0.36), Color(0.6, 0.5, 0.3)][i % 3], Vector3(-1.05 + i * 0.27, 1.02, 0.25))
	Shape.put(n, Shape.blob(0.05), Color(0.66, 0.48, 0.27), Vector3(0.45, 0.99, 0.2), Vector3.ZERO, Vector3(0.3, 0.17, 0.2))
	satchel = Node3D.new()
	satchel.position = Vector3(0.85, 1.28, 0.62)
	n.add_child(satchel)
	make_satchel(satchel)
	Shape.rod(n, Vector3(0.85, 1.93, 0.5), Vector3(0.85, 2.33, 0.5), 0.008, 0.008, Color(0.2, 0.2, 0.21), 5)      # the hook
	var tag := Shape.box(n, Vector3(0.2, 0.13, 0.008), Color(0.88, 0.82, 0.68), Vector3(0.85, 1.05, 0.79), Vector3(0, 0, 4))
	tag.name = "tag"
	Shape.words(n, "vi d.", 0.11, Color(0.14, 0.1, 0.08), Vector3(0.85, 1.05, 0.797))
	var s := BoxShape3D.new()
	s.size = Vector3(0.6, 0.7, 0.5)
	_body(satchel, "satchel", s)
	var b := BoxShape3D.new()
	b.size = Vector3(2.7, 1.0, 1.1)
	_body(n, "stall", b, Transform3D(Basis(), Vector3(0, 0.5, 0.35)))

static func make_satchel(n: Node3D) -> void:
	Pockets.hang(n)
