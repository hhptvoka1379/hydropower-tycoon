extends RefCounted
## Clay for hands, people, the horse and bags: tapered tubes made of rings, soft lumps melted into
## one skin, and bones to bend them. Everything on one figure goes into a single mesh.

const Weave := preload("res://scripts/weave.gd")
enum { SKIN, GLAZE, LINEN, TWILL, KNIT, FELT, LEATHER }      # what a point is made of: Clay.kind

static var _mat: StandardMaterial3D
static var _stuff := {}

## The one material: colour comes from the points of the mesh.
static func mat() -> StandardMaterial3D:
	if _mat == null:
		_mat = StandardMaterial3D.new()
		_mat.vertex_color_use_as_albedo = true
		_mat.vertex_color_is_srgb = true
		_mat.roughness = 0.95
		_mat.metallic_specular = 0.15
	return _mat

## Ceramic and cloth, for meshes made with `mesh(bones, true)`. `fine` is the size of their threads beside ours.
static func stuff(fine := 1.0, satin := 0.35) -> ShaderMaterial:
	var key := Vector2(fine, satin)
	if not _stuff.has(key):
		var m := ShaderMaterial.new()
		m.shader = load("res://scripts/clay.gdshader")
		m.set_shader_parameter("weave", Weave.all())
		m.set_shader_parameter("fine", fine)
		m.set_shader_parameter("satin", satin)
		_stuff[key] = m
	return _stuff[key]

## Turns direction `d0` (with `h0` to one side of it) into `d` and `h`.
static func turn(d0: Vector3, h0: Vector3, d: Vector3, h: Vector3) -> Basis:
	return _frame(d, h) * _frame(d0, h0).transposed()

static func _frame(d: Vector3, h: Vector3) -> Basis:
	var y := d.normalized()
	var x := h.slide(y)
	x = (x if x.length_squared() > 1e-8 else y.cross(Vector3(0.31, 0.2, 0.93))).normalized()
	return Basis(x, y, x.cross(y))

## Where the elbow or knee goes when a limb from `a` reaches for `b` and bends towards `pole`.
static func elbow(a: Vector3, b: Vector3, upper: float, lower: float, pole: Vector3) -> Vector3:
	var d := b - a
	var far := clampf(d.length(), absf(upper - lower) + 0.001, (upper + lower) * 0.9995)
	var along := (upper * upper - lower * lower + far * far) / (2.0 * far)
	d = d.normalized()
	return a + d * along + pole.slide(d).normalized() * sqrt(maxf(0.0, upper * upper - along * along))

## A turn about a point, for bones.
static func about(p: Vector3, b: Basis) -> Transform3D:
	return Transform3D(b, p - b * p)

## A loose skeleton: every bone is moved on its own, and starts with the figure as it was modelled.
static func skeleton(parent: Node3D, mesh: Mesh, bones: int, with: Material = null) -> Skeleton3D:
	var sk := Skeleton3D.new()
	var skin := Skin.new()
	for b in bones:
		sk.add_bone("b%d" % b)
		skin.add_bind(b, Transform3D())
	parent.add_child(sk)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.skin = skin
	mi.material_override = with if with else mat()
	sk.add_child(mi)
	mi.skeleton = NodePath("..")
	return sk

class Clay:
	var v := PackedVector3Array()
	var n := PackedVector3Array()      # left at nought where the smoothing should work it out
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	var bone := PackedInt32Array()
	var weight := PackedFloat32Array()
	var kind := 0                      # what the next points are made of
	var kinds := PackedByteArray()

	func point(p: Vector3, col: Color, a := 0, b := 0, w := 0.0, normal := Vector3.ZERO) -> int:
		v.append(p)
		n.append(normal)
		c.append(col)
		bone.append_array([a, b, 0, 0])
		weight.append_array([1.0 - w, w, 0.0, 0.0])
		kinds.append(kind)
		return v.size() - 1

	func tri(a: int, b: int, d: int) -> void:
		ix.append(a)
		ix.append(b)
		ix.append(d)

	func quad(a: int, b: int, d: int, e: int) -> void:
		ix.append_array([a, b, d, a, d, e])

	## A tube through `rows`: each [centre, (half width, front, back), colour, bone, next bone, share].
	## Every span is cut into `steps` along a smooth curve. `shape` (angle, 0 to 1 along) swells it;
	## the front is at a quarter turn. `square` above 2 flattens the sides. ends: 1 near, 2 far, 3 both.
	func tube(rows: Array, seg: int, front: Vector3, steps := 1, shape := Callable(), square := 2.0, ends := 3) -> int:
		var from := v.size()
		var ps := PackedVector3Array()
		var ss := PackedVector3Array()
		var meta := []
		var last := rows.size() - 1
		for i in last + 1:
			for k in (steps if i < last else 1):
				var t := float(k) / steps
				var r0: Array = rows[i]
				var r1: Array = rows[mini(i + 1, last)]
				var ra: Array = rows[maxi(i - 1, 0)]
				var rb: Array = rows[mini(i + 2, last)]
				ps.append((r0[0] as Vector3).cubic_interpolate(r1[0], ra[0], rb[0], t))
				ss.append((r0[1] as Vector3).cubic_interpolate(r1[1], ra[1], rb[1], t).max(Vector3.ONE * 0.0002))
				var near := r0 if t < 0.5 else r1
				var a: int = r0[3] if r0.size() > 3 else 0
				var b: int = r0[4] if r0.size() > 4 else a
				var w: float = r0[5] if r0.size() > 5 else 0.0
				if k > 0:
					var a1: int = r1[3] if r1.size() > 3 else 0
					var w1: float = r1[5] if r1.size() > 5 else 0.0
					if a1 == a:
						w = lerpf(w, w1, t)
						b = r1[4] if w1 > 0.0 else b
					else:
						b = a1
						w = lerpf(w, 1.0, t)
				meta.append([(r0[2] as Color).lerp(r1[2], t) if r0.size() < 7 else near[2], a, b, w])
		var count := ps.size()
		# Rings strung on one straight line all lie square to it, even where the profile doubles back.
		var end := ps[0]
		for p in ps:
			if p.distance_squared_to(ps[0]) > end.distance_squared_to(ps[0]):
				end = p
		var line := (end - ps[0]).normalized()
		for p in ps:
			if (p - ps[0]).slide(line).length() > 0.0015:
				line = Vector3.ZERO
				break
		var out := 0.0
		var ix0 := ix.size()
		for i in count:
			var t := line if line != Vector3.ZERO else (ps[mini(i + 1, count - 1)] - ps[maxi(i - 1, 0)]).normalized()
			var f := front.slide(t).normalized()
			var x := f.cross(t)
			var m: Array = meta[i]
			for k in seg:
				var a := TAU * k / seg
				var ca := cos(a)
				var sa := sin(a)
				if square != 2.0:
					ca = signf(ca) * pow(absf(ca), 2.0 / square)
					sa = signf(sa) * pow(absf(sa), 2.0 / square)
				var g: float = shape.call(a, float(i) / (count - 1)) if shape.is_valid() else 1.0
				point(ps[i] + (x * ca * ss[i].x + f * sa * (ss[i].y if sa > 0.0 else ss[i].z)) * g, m[0], m[1], m[2], m[3])
			if i > 0:
				for k in seg:
					var p := from + (i - 1) * seg
					var q := (k + 1) % seg
					quad(p + k, p + q, p + seg + q, p + seg + k)
					out += (v[p + seg + k] - v[p + k]).cross(v[p + q] - v[p + k]).dot(v[p + k] - ps[i - 1])
		for e in 2:
			if ends & (e + 1):
				var i := 0 if e == 0 else count - 1
				var m: Array = meta[i]
				var mid := point(ps[i], m[0], m[1], m[2], m[3])
				for k in seg:
					var p := from + i * seg + k
					var q := from + i * seg + (k + 1) % seg
					if e == 0:
						tri(mid, q, p)
					else:
						tri(mid, p, q)
		if out < 0.0:
			flip(ix0)
		return from

	func flip(ix0: int) -> void:
		for t in range(ix0, ix.size(), 3):
			var k := ix[t + 1]
			ix[t + 1] = ix[t + 2]
			ix[t + 2] = k

	## A rounded lump.
	func ball(p: Vector3, r: Vector3, col: Color, seg := 8, rings := 5, b := 0, basis := Basis()) -> int:
		var from := v.size()
		var ix0 := ix.size()
		for i in rings + 1:
			var a := PI * i / rings
			for k in seg:
				var q := Vector3(cos(TAU * k / seg) * sin(a), cos(a), sin(TAU * k / seg) * sin(a))
				point(p + basis * (q * r), col, b)
				if i > 0:
					var o := from + (i - 1) * seg
					var k1 := (k + 1) % seg
					if i > 1:
						tri(o + k, o + k1, o + seg + k1)
					if i < rings:
						tri(o + k, o + seg + k1, o + seg + k)
		for i in seg:         # one normal at each tip
			n[from + i] = basis * Vector3.UP
			n[from + rings * seg + i] = basis * Vector3.DOWN
		if basis.determinant() > 0.0:
			flip(ix0)
		return from

	## A crisp-edged block.
	func block(p: Vector3, size: Vector3, col: Color, b := 0, basis := Basis()) -> int:
		var from := v.size()
		for ax in 3:
			for s in [-1.0, 1.0]:
				var u := Vector3.ZERO
				u[ax] = s
				var a := Vector3.ZERO
				a[(ax + 1) % 3] = 1.0
				var d := u.cross(a)
				var i := v.size()
				for q: Vector3 in [u - a - d, u - a + d, u + a + d, u + a - d]:
					point(p + basis * (q * size * 0.5), col, b, b, 0.0, basis * u)
				quad(i, i + 3, i + 2, i + 1)
				if (v[i + 1] - v[i]).cross(v[i + 3] - v[i]).dot(basis * u) < 0.0:
					flip(ix.size() - 6)
		return from

	## A flat sheet of points, `wide` to a row, seen from both sides when `both`.
	func sheet(pts: PackedVector3Array, wide: int, col: Color, b := 0, both := false) -> int:
		var from := v.size()
		for side in (2 if both else 1):
			var o := v.size()
			for p in pts:
				point(p, col, b)
			for i in pts.size() / wide - 1:
				for k in wide - 1:
					var a := o + i * wide + k
					if side == 0:
						quad(a, a + 1, a + wide + 1, a + wide)
					else:
						quad(a, a + wide, a + wide + 1, a + 1)
		return from

	## Take in what was made apart, on another thread.
	func join(o: Clay) -> void:
		var from := v.size()
		v.append_array(o.v)
		n.append_array(o.n)
		c.append_array(o.c)
		bone.append_array(o.bone)
		weight.append_array(o.weight)
		kinds.append_array(o.kinds)
		for i in o.ix:
			ix.append(i + from)

	## Recolour what was added since `from`: fn(point, colour) gives the new colour.
	func paint(from: int, fn: Callable) -> void:
		for i in range(from, v.size()):
			c[i] = fn.call(v[i], c[i])

	## Give points since `from` to new bones: fn(point) gives [bone, bone, share of the second].
	func bind(from: int, fn: Callable) -> void:
		for i in range(from, v.size()):
			var b: Array = fn.call(v[i])
			bone[i * 4] = b[0]
			bone[i * 4 + 1] = b[1]
			weight[i * 4] = 1.0 - b[2]
			weight[i * 4 + 1] = b[2]

	## Copy what was added since `from` to the other side. Paired bones (from `pairs` up) move on by one.
	func mirror(from: int, ix0: int, pairs := 99) -> void:
		var shift := v.size() - from
		for i in range(from, from + shift):
			var p := v[i]
			v.append(Vector3(-p.x, p.y, p.z))
			var m := n[i]
			n.append(Vector3(-m.x, m.y, m.z))
			c.append(c[i])
			kinds.append(kinds[i])
			for k in 4:
				var b := bone[i * 4 + k]
				bone.append(b + 1 if b >= pairs else b)
				weight.append(weight[i * 4 + k])
		for t in range(ix0, ix.size(), 3):
			tri(ix[t] + shift, ix[t + 2] + shift, ix[t + 1] + shift)

	## `coarser`: with fewer triangles from further off, which takes a while to work out.
	func mesh(bones := false, stuffs := false, coarser := false) -> ArrayMesh:
		var sum := PackedVector3Array()
		sum.resize(v.size())
		for t in range(0, ix.size(), 3):
			var a := ix[t]
			var b := ix[t + 1]
			var d := ix[t + 2]
			var f := (v[d] - v[a]).cross(v[b] - v[a])
			sum[a] += f
			sum[b] += f
			sum[d] += f
		for i in v.size():
			if n[i] == Vector3.ZERO:
				n[i] = sum[i].normalized() if sum[i].length_squared() > 1e-20 else Vector3.UP
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_INDEX] = ix
		if bones:
			a[Mesh.ARRAY_BONES] = bone
			a[Mesh.ARRAY_WEIGHTS] = weight
		var flags := 0
		if stuffs:
			_custom(a)
			flags = Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
		if coarser:
			var lods := ImporterMesh.new()
			lods.add_surface(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, null, "", flags)
			lods.generate_lods(25.0, 60.0, [])
			return lods.get_mesh()
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, flags)
		return m

	## Where each point was modelled and of what; which way it faced; and how far its neighbours stand out before it.
	func _custom(a: Array) -> void:
		var hollow := PackedFloat32Array()
		var near := PackedInt32Array()
		hollow.resize(v.size())
		near.resize(v.size())
		for t in range(0, ix.size(), 3):
			for e in 3:
				var p := ix[t + e]
				var q := ix[t + (e + 1) % 3]
				var d := (v[q] - v[p]).normalized()
				hollow[p] += n[p].dot(d)
				hollow[q] -= n[q].dot(d)
				near[p] += 1
				near[q] += 1
		var c0 := PackedFloat32Array()
		var c1 := PackedFloat32Array()
		for i in v.size():
			c0.append_array([v[i].x, v[i].y, v[i].z, kinds[i]])
			c1.append_array([n[i].x, n[i].y, n[i].z, clampf(hollow[i] / maxi(near[i], 1) * 3.0, -1.0, 1.0)])
		a[Mesh.ARRAY_CUSTOM0] = c0
		a[Mesh.ARRAY_CUSTOM1] = c1

	func node(parent: Node3D) -> MeshInstance3D:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh()
		mi.material_override = load("res://scripts/body.gd").mat()
		parent.add_child(mi)
		return mi

## Lumps that melt into one another. The first group is the core; later groups (the fingers) melt
## into the core and not into each other. A lump with `soft` below nought is scooped out instead.
class Lump:
	var a := PackedVector3Array()
	var b := PackedVector3Array()          # to the far end of a rod, or the radii of an egg
	var r0 := PackedFloat32Array()         # below nought marks an egg
	var r1 := PackedFloat32Array()
	var soft := PackedFloat32Array()
	var turned: Array[Basis] = []
	var starts := PackedInt32Array([0])
	var melt := PackedFloat32Array([0.0])
	var mid := PackedVector3Array([Vector3.ZERO])
	var wide := PackedFloat32Array([0.0])

	func group(k: float) -> void:
		starts.append(a.size())
		melt.append(k)
		mid.append(Vector3.ZERO)
		wide.append(0.0)

	func rod(p: Vector3, q: Vector3, r: float, s: float, k: float) -> void:
		a.append(p)
		b.append(q - p)
		r0.append(r)
		r1.append(s)
		soft.append(k)
		turned.append(Basis())

	func egg(p: Vector3, r: Vector3, k: float, basis := Basis()) -> void:
		a.append(p)
		b.append(r)
		r0.append(-1.0)
		r1.append(0.0)
		soft.append(k)
		turned.append(basis.transposed())

	## Work out the reach of each group, so that far ones can be passed over.
	func ready() -> void:
		starts.append(a.size())
		for g in range(1, melt.size()):
			var m := Vector3.ZERO
			for i in range(starts[g], starts[g + 1]):
				m += a[i] + b[i] * (0.5 if r0[i] >= 0.0 else 0.0)
			m /= starts[g + 1] - starts[g]
			var w := 0.0
			for i in range(starts[g], starts[g + 1]):
				if r0[i] >= 0.0:
					w = maxf(w, maxf((a[i] - m).length() + r0[i], (a[i] + b[i] - m).length() + r1[i]))
				else:
					w = maxf(w, (a[i] - m).length() + b[i][b[i].max_axis_index()])
			mid[g] = m
			wide[g] = w

	func part(g: int, p: Vector3) -> float:
		var d := 1000.0
		for i in range(starts[g], starts[g + 1]):
			var q := p - a[i]
			var e: float
			if r0[i] >= 0.0:
				var ba := b[i]
				var h := clampf(q.dot(ba) / ba.length_squared(), 0.0, 1.0)
				e = (q - ba * h).length() - r0[i] - (r1[i] - r0[i]) * h
			else:
				q = turned[i] * q
				var r := b[i]
				var k0 := (q / r).length()
				e = k0 * (k0 - 1.0) / maxf((q / (r * r)).length(), 0.0001)
			var k := soft[i]
			if k >= 0.0:
				var h := maxf(k - absf(d - e), 0.0)
				d = minf(d, e) - (h * h / (4.0 * k) if h > 0.0 else 0.0)
			else:
				var h := maxf(-k - absf(d + e), 0.0)
				d = maxf(d, -e) + (h * h / (-4.0 * k) if h > 0.0 else 0.0)
		return d

	## How far `p` is outside the skin.
	func away(p: Vector3) -> float:
		var core := part(0, p)
		var d := core
		for g in range(1, melt.size()):
			var k := melt[g]
			if (p - mid[g]).length() - wide[g] > core + k:
				continue
			var e := part(g, p)
			var h := maxf(k - absf(core - e), 0.0)
			d = minf(d, minf(core, e) - h * h / (4.0 * k))
		return d

	func lean(p: Vector3) -> Vector3:
		const E := 0.0006
		var g := Vector3(1, -1, -1) * away(p + Vector3(E, -E, -E)) + Vector3(-1, -1, 1) * away(p + Vector3(-E, -E, E)) \
			+ Vector3(-1, 1, -1) * away(p + Vector3(-E, E, -E)) + Vector3(1, 1, 1) * away(p + Vector3(E, E, E))
		return g.normalized()

	## Come in from `p` along `d` until the skin is met.
	func meet(p: Vector3, d: Vector3, far := 0.3) -> Vector3:
		var t := 0.0
		for i in 24:
			var e := away(p + d * t)
			t += e * 0.9
			if absf(e) < 0.0002 or t > far:
				break
		return p + d * minf(t, far)

	## Lay a net of small squares over the skin inside `box`. Returns [points, corners of triangles].
	func net(box: AABB, cell: float) -> Array:
		const B := 4                         # cells to a block; far blocks are passed over
		var nb := Vector3i((box.size / (cell * B)).ceil())
		var nx := nb.x * B + 1
		var ny := nb.y * B + 1
		var nz := nb.z * B + 1
		var f := PackedFloat32Array()
		f.resize(nx * ny * nz)
		f.fill(1000.0)
		var o := box.position
		var live: Array[Vector3i] = []
		for z in nb.z:
			for y in nb.y:
				for x in nb.x:
					if absf(away(o + (Vector3(x, y, z) + Vector3.ONE * 0.5) * cell * B)) < cell * B * 0.95:
						live.append(Vector3i(x, y, z) * B)
		for q in live:
			for z in range(q.z, q.z + B + 1):
				for y in range(q.y, q.y + B + 1):
					for x in range(q.x, q.x + B + 1):
						var i := x + nx * (y + ny * z)
						if f[i] == 1000.0:
							f[i] = away(o + Vector3(x, y, z) * cell)
		var pts := PackedVector3Array()
		var where := {}
		var step := [1, nx, nx * ny]
		for q in live:
			for z in range(q.z, q.z + B):
				for y in range(q.y, q.y + B):
					for x in range(q.x, q.x + B):
						var i := x + nx * (y + ny * z)
						var sum := Vector3.ZERO
						var hits := 0
						for ax in 3:
							var s1: int = step[(ax + 1) % 3]
							var s2: int = step[(ax + 2) % 3]
							for k in 4:
								var j := i + (s1 if k & 1 else 0) + (s2 if k & 2 else 0)
								var d0 := f[j]
								var d1 := f[j + step[ax]]
								if (d0 < 0.0) != (d1 < 0.0):
									var p := Vector3.ZERO
									p[ax] = d0 / (d0 - d1)
									p[(ax + 1) % 3] = float(k & 1)
									p[(ax + 2) % 3] = float(k >> 1)
									sum += p
									hits += 1
						if hits:
							where[i] = pts.size()
							pts.append(o + (Vector3(x, y, z) + sum / hits) * cell)
		var tris := PackedInt32Array()
		for i: int in where:
			for ax in 3:
				var d0 := f[i]
				var d1 := f[i + step[ax]]
				if (d0 < 0.0) == (d1 < 0.0) or d1 == 1000.0:
					continue
				var s1: int = step[(ax + 1) % 3]
				var s2: int = step[(ax + 2) % 3]
				if not (where.has(i - s1) and where.has(i - s2) and where.has(i - s1 - s2)):
					continue
				var q := [where[i], where[i - s1], where[i - s1 - s2], where[i - s2]]
				if d0 >= 0.0:
					tris.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
				else:
					tris.append_array([q[0], q[2], q[1], q[0], q[3], q[2]])
		return [pts, tris]
