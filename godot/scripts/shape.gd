extends RefCounted
## Builds the faceted placeholder shapes. Blender models will replace what is made with these.

static var _mats := {}
static var _meshes := {}

static func mat(c: Color, glow := false) -> StandardMaterial3D:
	var key := "%s%s" % [c.to_html(), glow]
	if not _mats.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = 0.95
		m.metallic_specular = 0.15
		if glow:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mats[key] = m
	return _mats[key]

## Gives every triangle its own normal. `jitter` pushes corners about for a rough look.
static func flat(mesh: Mesh, jitter := 0.0) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var out_v := PackedVector3Array()
	var out_n := PackedVector3Array()
	for t in range(0, ix.size(), 3):
		var p: Array[Vector3] = []
		for k in 3:
			var q := v[ix[t + k]]
			if jitter > 0.0:
				var h := hash(Vector3i((q * 50.0).round()))
				q *= 1.0 + jitter * (float(h % 1000) / 500.0 - 1.0)
			p.append(q)
		var f := (p[1] - p[0]).cross(p[2] - p[0]).normalized()
		if f.dot(n[ix[t]] + n[ix[t + 1]] + n[ix[t + 2]]) < 0.0:
			f = -f
		for q in p:
			out_v.append(q)
			out_n.append(f)
	return surface(out_v, out_n)

static func surface(v: PackedVector3Array, n: PackedVector3Array, c := PackedColorArray()) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	if not c.is_empty():
		a[Mesh.ARRAY_COLOR] = c
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

static func put(parent: Node, mesh: Mesh, c: Color, pos := Vector3.ZERO, deg := Vector3.ZERO, size := Vector3.ONE) -> MeshInstance3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = mat(c)
	i.position = pos
	i.rotation_degrees = deg
	i.scale = size
	parent.add_child(i)
	return i

static func box(parent: Node, size: Vector3, c: Color, pos := Vector3.ZERO, deg := Vector3.ZERO) -> MeshInstance3D:
	if not _meshes.has("box"):
		_meshes["box"] = BoxMesh.new()
	return put(parent, _meshes["box"], c, pos, deg, size)

static func tube(r0: float, r1: float, h: float, seg := 7) -> Mesh:
	var key := "t%.3f,%.3f,%.3f,%d" % [r0, r1, h, seg]
	if not _meshes.has(key):
		var m := CylinderMesh.new()
		m.bottom_radius = r0
		m.top_radius = r1
		m.height = h
		m.radial_segments = seg if seg < 6 else seg * 2
		m.rings = 0
		_meshes[key] = m
	return _meshes[key]

static func blob(jitter := 0.16, kind := 0) -> Mesh:
	var key := "b%.2f,%d" % [jitter, kind]
	if not _meshes.has(key):
		var m := SphereMesh.new()
		m.radius = 0.5 + kind * 0.0001
		m.height = 1.0
		var soft := jitter < 0.1
		m.radial_segments = 16 if soft else 7 + kind % 3
		m.rings = 9 if soft else 4
		_meshes[key] = m if soft else flat(m, jitter)
	return _meshes[key]

## A tapered rod from a to b.
static func rod(parent: Node, a: Vector3, b: Vector3, r0: float, r1: float, c: Color, seg := 7) -> MeshInstance3D:
	var i := put(parent, tube(r0, r1, 1.0, seg), c)
	lay(i, a, b)
	return i

static func lay(i: Node3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var y := d.normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	i.transform = Transform3D(Basis(x, y * maxf(d.length(), 0.001), x.cross(y)), (a + b) * 0.5)

## Which way a thing laid from a to b is turned, at its own size.
static func straight(a: Vector3, b: Vector3) -> Basis:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(x, y, x.cross(y))

static func words(parent: Node, text: String, height: float, c: Color, pos := Vector3.ZERO, italic := false) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://fonts/fell-italic.woff2" if italic else "res://fonts/fell.woff2")
	l.font_size = 96
	l.pixel_size = height / 96.0
	l.modulate = c
	l.outline_size = 0
	l.position = pos
	parent.add_child(l)
	return l
