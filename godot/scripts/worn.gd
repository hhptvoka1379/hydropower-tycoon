extends RefCounted
## Ceramic and cloth for the modelled people. Which stuff each patch of their picture shows is worked out from the
## model itself: cloth was painted rough and skin smooth, and the bones say where on the body it is.

const Body := preload("res://scripts/body.gd")
const Weave := preload("res://scripts/weave.gd")
const FINE := 1.5            # threads somewhat thicker than true ones, or nobody would see them
const SIZE := 128            # of the mask
const WHOLE := 8.0           # metres, as in worn.gdshader

static var _of := {}

## Put the stuffs on all meshes of one person. `bones` names the bones of the skin.
static func put(who: String, meshes: Array[MeshInstance3D], bones: Skeleton3D) -> void:
	if DisplayServer.get_name() == "headless" or meshes.is_empty():
		return
	if not _of.has(who):
		_of[who] = _make(meshes, bones)
	if _of[who]:
		for n in meshes:
			n.material_override = _of[who]

static func _make(meshes: Array[MeshInstance3D], bones: Skeleton3D) -> ShaderMaterial:
	var old := meshes[0].mesh.surface_get_material(0) as BaseMaterial3D
	if old == null or old.albedo_texture == null or old.roughness_texture == null:
		return null
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/worn.gdshader")
	m.set_shader_parameter("weave", Weave.all())
	m.set_shader_parameter("fine", FINE)
	m.set_shader_parameter("paint", old.albedo_texture)
	m.set_shader_parameter("relief", old.normal_texture)
	m.set_shader_parameter("orm", old.roughness_texture)
	var paint := _read(old.albedo_texture)
	var orm := _read(old.roughness_texture)
	var mask := Image.create_empty(SIZE, SIZE, false, Image.FORMAT_RGB8)
	mask.fill(Color8(Body.TWILL, 48, 48))
	var patches := []
	for n in meshes:
		if String(n.name).right(1) == "0":
			patches.append_array(_patches(n, bones, paint, orm))
	patches.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.box.get_area() > b.box.get_area())
	for p: Dictionary in patches:
		var a := Vector2i((p.box.position * SIZE + Vector2.ONE * 0.25).floor())
		var b := Vector2i((p.box.end * SIZE - Vector2.ONE * 0.25).ceil())
		mask.fill_rect(Rect2i(a, (b - a).max(Vector2i.ONE)), Color8(p.kind, clampi(roundi(p.whole.x / WHOLE * 255.0), 1, 255), clampi(roundi(p.whole.y / WHOLE * 255.0), 1, 255)))
	m.set_shader_parameter("mask", ImageTexture.create_from_image(mask))
	return m

static func _read(t: Texture2D) -> Image:
	var im := t.get_image()
	if im.is_compressed():
		im.decompress()
	return im

static func _look(im: Image, uv: Vector2) -> Color:
	return im.get_pixel(clampi(int(uv.x * im.get_width()), 0, im.get_width() - 1), clampi(int(uv.y * im.get_height()), 0, im.get_height() - 1))

## The pieces the picture is cut into: triangles that hang together. Each: {box, whole, kind}.
static func _patches(n: MeshInstance3D, bones: Skeleton3D, paint: Image, orm: Image) -> Array:
	var s := n.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = s[Mesh.ARRAY_VERTEX]
	var uv: PackedVector2Array = s[Mesh.ARRAY_TEX_UV]
	var ix: PackedInt32Array = s[Mesh.ARRAY_INDEX]
	var on: PackedInt32Array = s[Mesh.ARRAY_BONES]
	var share: PackedFloat32Array = s[Mesh.ARRAY_WEIGHTS]
	var per := on.size() / v.size()
	var up := PackedInt32Array(range(v.size()))
	var same := {}               # points split only for their normals are one point still
	for i in v.size():
		var key := Vector2i((uv[i] * 8192.0).round())
		if same.has(key):
			up[i] = same[key]
		else:
			same[key] = i
	var top := func(i: int) -> int:
		while up[i] != i:
			up[i] = up[up[i]]
			i = up[i]
		return i
	for t in range(0, ix.size(), 3):
		var a: int = top.call(ix[t])
		up[top.call(ix[t + 1])] = a
		up[top.call(ix[t + 2])] = a
	var found := {}
	for t in range(0, ix.size(), 3):
		var i := ix[t]
		var root: int = top.call(i)
		if not found.has(root):
			found[root] = {box = Rect2(uv[i], Vector2.ZERO), rough = [], pale = Color(0, 0, 0), area = 0.0, len = Vector2.ZERO, bone = {}}
		var p: Dictionary = found[root]
		var a := uv[i]
		var b := uv[ix[t + 1]]
		var c := uv[ix[t + 2]]
		p.box = p.box.expand(a).expand(b).expand(c)
		var mid := (a + b + c) / 3.0
		p.rough.append(_look(orm, mid).g)
		var ab := b - a
		var ac := c - a
		var det := ab.cross(ac)
		if absf(det) > 1e-9:                 # how far on the body one goes along the picture, and down it
			var pb := v[ix[t + 1]] - v[i]
			var pc := v[ix[t + 2]] - v[i]
			var much := pb.cross(pc).length()
			p.len += Vector2(((pb * ac.y - pc * ab.y) / det).length(), ((pc * ab.x - pb * ac.x) / det).length()) * much
			p.pale += _look(paint, mid) * much
			p.area += much
		for k in per:
			p.bone[on[i * per + k]] = p.bone.get(on[i * per + k], 0.0) + share[i * per + k]
	var out := []
	for p: Dictionary in found.values():
		p.rough.sort()
		p.whole = p.len / maxf(p.area, 1e-9)
		var c: Color = p.pale / maxf(p.area, 1e-9)
		var most := 0
		for b: int in p.bone:
			if p.bone[b] > p.bone.get(most, 0.0):
				most = b
		var where := String(n.skin.get_bind_name(most))
		if where == "":
			where = bones.get_bone_name(n.skin.get_bind_bone(most))
		var wide: float = p.box.size.x * p.whole.x
		p.kind = Body.TWILL
		var rough: float = p.rough[p.rough.size() / 2]
		var leg := where.begins_with("shin") or where.begins_with("foot")
		if rough < 0.7:              # hair was painted a little smoother than skin; on a leg it is a buckle
			p.kind = Body.SKIN if rough > 0.52 and not leg and c.r > c.b * 1.25 and c.get_luminance() > 0.3 else Body.GLAZE
		elif leg and wide < 0.6:
			p.kind = Body.KNIT
		elif c.get_luminance() > 0.55 and c.s < 0.35:
			p.kind = Body.LINEN
		elif where == "head":
			p.kind = Body.FELT
		if OS.has_environment("WORN"):
			print(n.name, " ", where, " kind ", p.kind, " rough %.2f" % p.rough[p.rough.size() / 2], " ", c, " whole ", p.whole, " box ", p.box)
		out.append(p)
	return out
