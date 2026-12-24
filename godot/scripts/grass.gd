extends Node3D
## The grass. Nothing is sown while you walk: a few square tiles of blades are made once, stand round the eye in three rings and jump
## along in whole steps, and sward.gdshader looks up what grows at each blade's place in the world. land.gd makes this and tells it
## of the season; whoever digs or treads the ground later calls `changed`.

## What grows on a metre of ground, as sward.gdshader knows it. REED is any wet bank.
enum {NONE, TURF, PASTURE, MEADOW, DRY, BOG, BARLEY, WHEAT, FALLOW, WOOD, REED, LOW_REED, WITHY}
## metres to a tile, tufts to the square metre, blades to a tuft, how wide a tuft, triangles to a blade, how far out it stands
const RINGS := [[2.0, 22, 12, 0.13, 3, 11.0], [8.0, 9, 7, 0.2, 1, 35.0], [16.0, 1.6, 4, 0.25, 1, 78.0]]

var land: Node3D
var _paint: ShaderMaterial
var _rings := []             # [size of a tile, how many a side, its tiles, the first of them on the ground, how far out they must reach]
var _stale := true
var _high: PackedFloat32Array      # the land's own heights, not a copy unless somebody digs
var _wide: int

func _init(land_: Node3D) -> void:
	land = land_

func _ready() -> void:
	_paint = land._paint("sward")
	_paint.set_shader_parameter("grows", _picture(land._once("grows", bake.bind(land)), Image.FORMAT_RG8, land.W, land.D))
	_paint.set_shader_parameter("drift", _picture(land._once("drift", _drift), Image.FORMAT_RGB8, 128, 128))
	for name_: String in ["tint", "mend", "weir", "from", "size"]:
		_paint.set_shader_parameter(name_, land._earth.get_shader_parameter(name_))
	lay()

func lay() -> void:
	for i in RINGS.size():
		var r: Array = RINGS[i]
		var mesh := _tile(i)
		var side := ceili(r[5] * 2.0 / r[0]) + 1
		var tiles: Array[MeshInstance3D] = []
		for k in side * side:
			var t := MeshInstance3D.new()
			t.mesh = mesh
			t.material_override = _paint
			t.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			t.visibility_range_end = r[5] + r[0] * 0.75
			add_child(t)
			tiles.append(t)
		_rings.append([r[0], side, tiles, Vector2i(1 << 20, 0), r[5]])

func set_mown(z: float) -> void:
	_paint.set_shader_parameter("mown", z)

func set_eased(parched: float, drowned: float) -> void:
	_paint.set_shader_parameter("eased", Vector2(parched, drowned))

## Someone has dug or trodden the ground.
func changed() -> void:
	_stale = true

func _process(_dt: float) -> void:
	if _stale:         # not before the first picture, when every part has laid its floors and ditches
		_stale = false
		var h := Image.create_from_data(land.W, land.D, false, Image.FORMAT_RF, land.high.to_byte_array())
		h.convert(Image.FORMAT_RH)           # not every card can smooth between whole floats
		_show("high", h)
		_show("way", Image.create_from_data(land.W, land.D, false, Image.FORMAT_R8, land.way))
	var cam := get_viewport().get_camera_3d()
	if cam:
		tend(cam.global_position)

func _show(name_: String, i: Image) -> void:
	var t: ImageTexture = _paint.get_shader_parameter(name_)
	if t:
		t.update(i)
	else:
		_paint.set_shader_parameter(name_, ImageTexture.create_from_image(i))

## Every tile has its own places in the world, a whole ring apart, so only those left behind move.
func tend(eye: Vector3) -> void:
	_high = land.high
	_wide = land.W
	for r: Array in _rings:
		var size: float = r[0]
		var lo := Vector2i(floori((eye.x - r[4]) / size), floori((eye.z - r[4]) / size))
		if lo == r[3]:
			continue
		var side: int = r[1]
		var old: Vector2i = r[3]
		r[3] = lo
		for j in range(lo.y, lo.y + side):
			for i in range(lo.x, lo.x + side):
				if i < old.x or j < old.y or i >= old.x + side or j >= old.y + side:
					_stand(r[2][posmod(j, side) * side + posmod(i, side)], i, j, size)
	_high = PackedFloat32Array()       # let go, or the next spade would copy the valley

func _stand(t: MeshInstance3D, i: int, j: int, size: float) -> void:
	var mid := Vector2(i + 0.5, j + 0.5) * size
	var lo := INF
	var hi := -INF
	var x := int(mid.x - size * 0.5) - int(land.X0)
	var z := int(mid.y - size * 0.5) - int(land.Z0)
	var step := int(size * 0.5)
	for v in 3:            # straight out of the picture of the heights: land.height is ten times the work
		for u in 3:
			var y: float = _high[clampi(z + v * step, 0, land.D - 1) * _wide + clampi(x + u * step, 0, _wide - 1)]
			lo = minf(lo, y)
			hi = maxf(hi, y)
	# a quarter turn or two, so that nobody sees it is the same tile again
	var turn: Vector2i = [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)][posmod(hash(Vector2i(i, j)), 4)]
	t.transform = Transform3D(Vector3(turn.x, 0, turn.y), Vector3.UP, Vector3(-turn.y, 0, turn.x), Vector3(mid.x, lo, mid.y))
	t.custom_aabb = AABB(Vector3(-size * 0.5 - 0.5, -1.5, -size * 0.5 - 0.5), Vector3(size + 1.0, hi - lo + 5.0, size + 1.0))

## Where blades could stand: the vertex is the foot, the rest is told in sward.gdshader.
func _tile(ring: int) -> ArrayMesh:
	var q: Array = RINGS[ring]
	var r := RandomNumberGenerator.new()
	r.seed = 5 + ring
	var v := PackedVector3Array()
	var uv := PackedVector2Array()
	var own := PackedFloat32Array()
	var index := PackedInt32Array()
	var corners := [Vector2(-1, 0), Vector2(1, 0), Vector2(-1, 0.5), Vector2(1, 0.5), Vector2(0, 1)] if q[4] == 3 else [Vector2(-1, 0), Vector2(1, 0), Vector2(0, 1)]
	var weave := [0, 1, 3, 0, 3, 2, 2, 3, 4] if q[4] == 3 else [0, 1, 2]
	var half: float = q[0] * 0.5
	for i in int(q[0] * q[0] * q[1]):
		var mid := Vector2(r.randf_range(-half, half), r.randf_range(-half, half)).snapped(Vector2.ONE / 32.0)
		for k: int in q[2]:
			var off: Vector2 = Vector2.from_angle(r.randf() * TAU) * sqrt(r.randf()) * q[3]
			var rank := r.randf_range(0.01, 0.99)
			for w: int in weave:
				index.append(v.size() + w)
			for p: Vector2 in corners:
				v.append(Vector3(mid.x + off.x, 0, mid.y + off.y))
				uv.append(p)
				own.append_array([-off.x, -off.y, ring + rank, k + 1.0])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_TEX_UV] = uv
	a[Mesh.ARRAY_CUSTOM0] = own
	a[Mesh.ARRAY_INDEX] = index
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return m

static func _picture(b: PackedByteArray, format: int, wide: int, down: int) -> ImageTexture:
	return ImageTexture.create_from_image(Image.create_from_data(wide, down, false, format, b))

## Three noises that repeat without a seam: clover and gusts, flowers, how lush.
static func _drift() -> PackedByteArray:
	var n := FastNoiseLite.new()
	n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.fractal_octaves = 2
	n.frequency = 0.05
	var one: Array[PackedByteArray] = []
	for k in 3:
		n.seed = 20 + k
		one.append(n.get_seamless_image(128, 128).get_data())
	var all := PackedByteArray()
	for i in 128 * 128:
		for k in 3:
			all.append(one[k][i])
	return all

# ---- what grows where, worked out once ----

## For every metre what grows there, and a slow noise.
static func bake(land_: Node3D) -> PackedByteArray:
	land_._each_row(_row.bind(land_))
	var all := PackedByteArray()
	for r: PackedByteArray in land_._rows:
		all.append_array(r)
	land_._rows.clear()
	return all

static func _row(j: int, land_: Node3D) -> void:
	var wide: int = land_.W
	var z: float = land_.Z0 + j
	var mid: float = land_.cx(z)
	var up: float = land_.fall(z)
	var extra: float = land_.extra
	var high: PackedFloat32Array = land_.high
	var cover: PackedByteArray = land_.cover
	var noise: FastNoiseLite = land_.noise
	var x0: int = land_.X0
	var out := PackedByteArray()
	out.resize(wide * 2)
	for i in wide:
		var x := float(x0 + i)
		var n := noise.get_noise_2d(x * 1.7 - 40.0, z * 1.7)
		out[i * 2] = grows(land_, cover[j * wide + i], x, z, absf(x - mid) - extra, high[j * wide + i] - up, n)
		out[i * 2 + 1] = int(clampf(n * 0.5 + 0.5, 0.0, 1.0) * 255.0)
	land_._rows[j] = out

## `d` metres off the middle of the stream, less what this river is broader by; `y` above the valley floor.
static func grows(land_: Node3D, cover: int, x: float, z: float, d: float, y: float, n: float) -> int:
	if d < 5.5 or (d < 9.0 and y < -0.72) or (cover in [land_.MEADOW, land_.DRY] and y < -0.4):
		return NONE
	var site: float = land_._site
	if d < 14.0 and y < 0.12 - 0.02 * d and n > -0.32 and not land_._trodden(x, z):
		if absf(z - site) < 4.0 and d < 9.0:
			return NONE
		return LOW_REED if cover == land_.BOG else REED
	match cover:
		land_.PASTURE: return TURF if land_._trodden(x, z) else PASTURE
		land_.MEADOW: return MEADOW
		land_.DRY: return DRY
		land_.BOG: return BOG
		land_.WITHY: return WITHY
		land_.BARLEY: return BARLEY
		land_.WHEAT: return WHEAT
		land_.FALLOW: return FALLOW
		land_.WOOD: return WOOD
	return TURF
