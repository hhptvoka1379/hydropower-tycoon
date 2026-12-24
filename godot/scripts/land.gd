extends Node3D
## The valley: ground, river, ways and everything growing, all read from layout.json.
##
## The ground is worked out once, a metre apart, into `high`; `height` reads that and is the only source of
## ground height, so what you see, what you stand on and what the water knows are the same surface.
## The valley floor steps up between the jams (`falls`), and every height is measured from it.

const Shape := preload("res://scripts/shape.gd")
const Jam := preload("res://logic/jam.gd")
const Tale := preload("res://logic/tale.gd")
const X0 := -300             # the worked-out ground, a point a metre
const Z0 := -600
const W := 601
const D := 951
const TILE := 50
const STEPS := [1, 2, 5]     # metres between points in the near, middle and far version of a tile
const RANGES := [70.0, 170.0, 0.0]
const PATCH := 16.0          # grass comes and goes in squares this size
const NEAR := 34.0
const FAR := 78.0
const AWASH := -1.04         # stones in the bed stand no higher: clear of the trickle, but timber floats over once the stream runs
const BAR := -1.07           # nor do the bars in the middle: a log lies about 0.25 deep in the running stream, at -0.8
const UPPER := [136, 108, 59]      # the jams further up: picked so that every crest stands above the pool
const EDGE := Rect2(-284, -584, 568, 918)      # as far as you can walk
const DAYS := {parched = 1.5, drowned = 2.0}   # how long each meadow by the first jam takes to come back once the stream runs
const FAR_JAM := 74.0        # how far along the river over the hill the great jam lies

enum {PASTURE, MEADOW, BOG, DRY, BARLEY, WHEAT, FALLOW, WOOD, YARD, WITHY}
const COVER := {meadow = MEADOW, bog = BOG, dry = DRY, barley = BARLEY, wheat = WHEAT, fallow = FALLOW, oakwood = WOOD, deepwood = WOOD, alders = WOOD, withies = WITHY, orchard = MEADOW, yard = YARD}

static var sheet := "res://layout.json"      # which valley: far.gd names another before the world is built again
static var ahead := {}                         # what `bake_ahead` worked out while you walked there

var source := ""             # the sheet this one was read from
var beyond := false          # the valley over the hill
var extra := 0.0             # how much further off the banks are than the first river's
var edge := EDGE             # as far as you can walk here
var _hill := [25.0, 15.0]    # how high the sides stand, and how much that wanders
var _foot := 13.0            # how far off the river they start to rise

var layout: Dictionary
var noise := FastNoiseLite.new()
var pool: MeshInstance3D
var low: MeshInstance3D
var pool_y := -0.2           # the first jam's pool, and the stream below it
var low_y := -1.12
var _pools: Array[float] = []       # the same for every jam, counted from the top of the bank there
var _runs: Array[float] = []
var _tops: Array[float] = []        # how high that bank is
var _weirs: Array[float] = []       # and how far along the stream the jam lies
var _dry := -1.12
var _sheets := []                   # [pool, stream below it] as drawn

var high := PackedFloat32Array()    # ground height
var way := PackedByteArray()        # how worn, 0 to 255
var cover := PackedByteArray()      # what the land is used for
var splat := PackedByteArray()      # mud, way, stones, plough
var tint := PackedByteArray()
var mend := PackedByteArray()       # the colour each place comes back to, and how much of it
var eased := {parched = 0.0, drowned = 0.0}    # how far each meadow has come back
var _rows := []
var _site := 0.0
var season := 1.0                   # 0 raw early spring, 1 hay time: weather.gd says
var _painted: Array[ShaderMaterial] = []      # everything that changes with it

var trees := []                     # [kind, place, size, turn]
var hedges: Array[Transform3D] = []
var gates: Array[Transform3D] = []
var stiles: Array[Transform3D] = []
var stones: Array[Transform3D] = []
var _plain: StandardMaterial3D
var thickets := []                  # [-, where, which side of it the gap is not], told by scripts/thicket.gd
var clear := []                     # [middle, radius] kept free of trees

var _kept := {}                     # what is slow to work out, by name, kept on disk from one launch to the next
var _stamp := ""                    # what it was worked out from
var _fresh := false

func _init(path := sheet) -> void:
	source = path
	layout = JSON.parse_string(FileAccess.get_file_as_string(source))
	_own()
	pool_y = layout.stream.pool
	low_y = layout.stream.trickle
	_site = layout.jam[1]
	_dry = low_y
	for j: Array in layout.jams:
		_pools.append(pool_y)
		_runs.append(low_y)
		_tops.append(fall(j[1]))
		_weirs.append(j[1])
	noise.seed = 5
	noise.frequency = 0.045
	_recall()
	var b: Array = _once("ground", func() -> Array:
		_bake()
		return [high, way, cover, splat, tint, mend, clear.duplicate(), layout.pools.map(func(p: Array) -> float: return p[3])])
	high = b[0]
	way = b[1]
	cover = b[2]
	splat = b[3]
	tint = b[4]
	mend = b[5]
	clear = b[6].duplicate()
	for i in layout.pools.size():
		layout.pools[i][3] = b[7][i]

## What the sheet says of this valley's own shape. The first one says nothing and has the old numbers.
func _own() -> void:
	beyond = layout.get("beyond", false)
	extra = float(layout.stream.bank_half) - 8.0
	_hill = layout.get("hill", _hill)
	_foot = layout.get("plain", _foot)
	if layout.has("edge"):
		var e: Array = layout.edge
		edge = Rect2(e[0], e[1], e[2], e[3])

## The slow part of another valley, on a thread, so that it is there when the world is built from that sheet.
static func bake_ahead(path: String) -> void:
	var l: Node3D = load("res://scripts/land.gd").new(path)
	if "--bare" not in OS.get_cmdline_user_args():
		l._plan()
		l._once("tiles", l._tiles)
		for t: Array in l.trees:
			l._once(t[0], l._tree.bind(t[0], t[0].hash() % 1000))
	var all: Dictionary = l._kept
	l._keep()
	all.source = path
	ahead = all
	l.free()

func spot(name_: String) -> Vector2:
	return Vector2(layout[name_][0], layout[name_][1])

# ---- kept from last time ----

func _file() -> String:
	return "user://valley-%s.bin" % source.get_file().get_basename()

## Anything kept is thrown away when this script, the sheet or Godot changes. Nothing is kept if they cannot be read.
func _recall() -> void:
	if ahead.get("source") == source:
		_kept = ahead
		ahead = {}
		return
	var code := FileAccess.get_file_as_string("res://scripts/land.gd")
	if code.is_empty():
		return
	_stamp = (code + FileAccess.get_file_as_string(source) + str(Engine.get_version_info())).md5_text()
	if not FileAccess.file_exists(_file()):
		return
	var f := FileAccess.open_compressed(_file(), FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var was: Variant = f.get_var() if f else null
	if was is Dictionary and was.get("stamp") == _stamp:
		_kept = was

func _once(name_: String, make: Callable) -> Variant:
	if not _kept.has(name_):
		_kept[name_] = make.call()
		_fresh = true
	return _kept[name_]

## Written aside and then moved into place, as several games may be starting at once. Then the memory is given back.
func _keep() -> void:
	if _fresh and _stamp != "":
		var aside := "%s.%d" % [_file(), OS.get_process_id()]
		var f := FileAccess.open_compressed(aside, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
		if f:
			_kept.stamp = _stamp
			f.store_var(_kept)
			f.close()
			DirAccess.rename_absolute(aside, _file())
	_kept = {}

# ---- the shape of the valley ----

## The middle of the river. tools/make_art.cjs repeats this sum.
func cx(z: float) -> float:
	var s: Dictionary = layout.stream
	var mid: float = layout.jam[1]
	var x: float = s.amp * (sin(z * s.freq + s.phase) - sin(mid * s.freq + s.phase))
	var on := smoothstep(s.bends_from[0], s.bends_from[1], absf(z - mid))
	if on > 0.0:
		for b: Array in s.bends:
			x += on * b[0] * sin(z * b[1] + b[2])
	return x

## How far the valley floor has climbed by here, going upstream.
func fall(z: float) -> float:
	var y := 0.0
	if z < layout.stream.falls[0][1]:
		for f: Array in layout.stream.falls:
			y += f[2] * (1.0 - smoothstep(f[0], f[1], z))
	return y

func height(x: float, z: float) -> float:
	var u := x - X0
	var v := z - Z0
	if u < 0.0 or v < 0.0 or u >= W - 1 or v >= D - 1:
		return _lie(x, z, cx(z), fall(z))
	if not beyond and z > _site - 5.0 and z < _site + 10.0 and absf(x) < 9.5:      # the first jam's layout was picked on this exact ground
		return _lie(x, z, cx(z), 0.0)
	var i := int(u)
	var j := int(v)
	var k := j * W + i
	u -= i
	return lerpf(lerpf(high[k], high[k + 1], u), lerpf(high[k + W], high[k + W + 1], u), v - j)

func _cell(x: float, z: float) -> int:
	return clampi(roundi(z) - Z0, 0, D - 1) * W + clampi(roundi(x) - X0, 0, W - 1)

func on_path(x: float, z: float) -> bool:
	return way[_cell(x, z)] > 127

func in_field(x: float, z: float) -> bool:
	return cover[_cell(x, z)] in [BARLEY, WHEAT, FALLOW]

## The height of the water at a place, whether or not the ground there is above it.
func water_level(x: float, z: float) -> float:
	for p: Array in layout.pools:
		if Vector2(x - p[0], z - p[1]).length_squared() < p[2] * p[2]:
			return p[3]
	if z >= _weirs[0]:
		return low_y
	var up := fall(z)
	for i in range(1, _weirs.size()):
		if z >= _weirs[i]:
			return maxf(_tops[i - 1] + _pools[i - 1], up + _runs[i])
	return maxf(_tops[-1] + _pools[-1], up + _dry)

func water_depth(x: float, z: float) -> float:
	return maxf(0.0, water_level(x, z) - height(x, z))

## The bare lie of the land: river bed, banks and hills, before anyone dug or trod it.
func _lie(x: float, z: float, mid: float, up: float) -> float:
	var s: Dictionary = layout.stream
	var side := x - mid
	var d := absf(side)
	var n := noise.get_noise_2d(x, z) * 0.5 + 0.5
	var y := lerpf(s.bed + n * 0.14, 0.0, smoothstep(s.bed_half, s.bank_half, d))
	if d < 6.8 + extra:
		var away := INF
		for j: Array in layout.jams:
			away = minf(away, absf(z - j[1] - 3.0))
		var bars := smoothstep(8.0, 17.0, away) * (1.0 - smoothstep(4.5 + extra, 6.8 + extra, d))
		if bars > 0.0:      # clear of the jams the bed is all bars, with one thread of water wandering through
			var thread := smoothstep(0.8, 3.6, absf(side - sin(z * 0.09 + 1.0) * 3.0))
			y += bars * thread * (0.2 + maxf(0.0, noise.get_noise_2d(x * 1.8, z * 0.7 + 70.0)) * 0.3)
			y = minf(y, lerpf(BAR, y, smoothstep(4.4 + extra, 5.6 + extra, d)))
	else:
		var hill: float = _hill[0] + _hill[1] * noise.get_noise_2d(x * 0.1 + 300.0, z * 0.1)
		var u := maxf(d - _foot, 0.0)
		y += hill * (1.0 - exp(-u * u * 0.00068 / 25.0)) + n * 0.5 * smoothstep(8.0 + extra, 16.0 + extra, d)
		if side < 0.0 and d < 34.0 + extra:      # the meadow edge above each jam lies low and drowns
			for j: Array in layout.jams:
				var above: float = j[1] - z
				if above > 6.0 and above < 62.0:
					y -= 0.62 * smoothstep(6.8 + extra, 9.6 + extra, d) * (1.0 - smoothstep(17.0 + extra, 33.0 + extra, d + n * 8.0)) * smoothstep(6.0, 16.0, above) * (1.0 - smoothstep(36.0, 62.0, above))
	if x > 236.0 and not beyond:           # over the hill the land goes down again, to a bigger river
		return lerpf(y + up, 6.0, maxf(smoothstep(236.0, 420.0, x), smoothstep(276.0, 326.0, x)))      # steep past the gate, to see it over the brow
	return y + up

## The middle of that second river, only ever seen from the gate on the hill.
func far_cx(z: float) -> float:
	return (9000.0 if beyond else 505.0) + 20.0 * sin(z * 0.011)      # none to be seen once you are there

## Half its breadth. The great jam holds it back, so above that it has spread over the meadows.
func far_half(z: float) -> float:
	return lerpf(46.0, 15.0, smoothstep(FAR_JAM - 14.0, FAR_JAM + 30.0, z))

func _bake() -> void:
	high.resize(W * D)
	way.resize(W * D)
	cover.resize(W * D)
	_each_row(_lie_row)
	high.clear()
	for r: PackedFloat32Array in _rows:
		high.append_array(r)
	for a: Dictionary in layout.areas:
		_stamp_area(a)
	_shelves()
	for l: Dictionary in layout.lines:
		if l.kind != "hedge":
			_stamp_line(l)
	var green := spot("crossing")           # trodden bare where the manor gathers
	for z in range(int(green.y) - 6, int(green.y) + 7):
		for x in range(int(green.x) - 6, int(green.x) + 7):
			var k := (z - Z0) * W + x - X0
			way[k] = maxi(way[k], int(170.0 * (1.0 - smoothstep(2.0, 5.5, Vector2(x, z).distance_to(green)))))
	_dig()
	_each_row(_paint_row)
	for r: Array in _rows:
		splat.append_array(r[0])
		tint.append_array(r[1])
		mend.append_array(r[2])
	_rows.clear()

func _each_row(work: Callable) -> void:
	_rows.clear()
	_rows.resize(D)
	work.call(0)      # untyped sums settle their types on first use, and Godot crashes if threads race to do it
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(work, D, -1, true))

func _lie_row(j: int) -> void:
	var z := float(Z0 + j)
	var mid := cx(z)
	var up := fall(z)
	var r := PackedFloat32Array()
	r.resize(W)
	for i in W:
		r[i] = _lie(X0 + i, z, mid, up)
	_rows[j] = r

static func _ring(points: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Array in points:
		out.append(Vector2(p[0], p[1]))
	return out

## Woods, bogs and grass wander across their drawn edges by a few metres; fields and yards keep to theirs.
func _stray(a: Dictionary, x: float, z: float) -> Vector2:
	if a.kind in ["barley", "wheat", "fallow", "yard", "orchard"]:
		return Vector2(x, z)
	return Vector2(x + 14.0 * noise.get_noise_2d(x * 0.9, z * 0.9 + 900.0), z + 14.0 * noise.get_noise_2d(x * 0.9 + 900.0, z * 0.9))

func _stamp_area(a: Dictionary) -> void:
	var ring := _ring(a.points)
	var kind: int = COVER[a.kind]
	var box := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		box = box.expand(p)
	box = box.grow(8.0)
	var along := (ring[1] - ring[0]).normalized()
	for z in range(int(box.position.y), int(box.end.y) + 1):
		for x in range(int(box.position.x), int(box.end.x) + 1):
			var p := _stray(a, x, z)
			if not Geometry2D.is_point_in_polygon(p, ring):
				continue
			var k := (z - Z0) * W + x - X0
			cover[k] = kind
			if kind in [BOG, BARLEY, WHEAT, FALLOW]:
				var rim := INF
				for i in ring.size():
					rim = minf(rim, p.distance_squared_to(Geometry2D.get_closest_point_to_segment(p, ring[i], ring[(i + 1) % ring.size()])))
				rim = smoothstep(0.0, 9.0, sqrt(rim))
				if kind == BOG:
					high[k] -= rim * (0.42 + 0.25 * noise.get_noise_2d(x * 2.2, z * 2.2)) * smoothstep(9.0, 12.0, absf(x - cx(z)))
				else:          # ridge and furrow, thrown up by a hundred years of the same plough
					high[k] += rim * 0.13 * sin(p.dot(along.orthogonal()) * TAU / 8.0)

## Level standing for buildings.
func _shelves() -> void:
	var at := [[spot("cottage"), 11.0], [spot("church"), 17.0], [spot("mill"), 9.0], [spot("sheepfold"), 9.0], [spot("barn"), 10.0], [spot("village"), 15.0], [spot("lookout"), 5.0], [spot("crossing"), 5.5]]
	for h: Array in layout.houses:
		at.append([Vector2(h[0], h[1]), 7.0])
	for s: Array in at:
		var c: Vector2 = s[0]
		var r: float = s[1]
		clear.append([c, r * 1.35])
		var y := height(c.x, c.y)
		if c == spot("mill"):
			y = 0.35
		elif c == spot("church"):
			y += 3.0
		elif c == spot("lookout"):
			y += 4.0
		var soft := 2.4 if c == spot("church") else (4.0 if c == spot("lookout") else 1.9)
		var wide := int(r * soft)
		for z in range(int(c.y) - wide, int(c.y) + wide + 1):
			for x in range(int(c.x) - wide, int(c.x) + wide + 1):
				var t := 1.0 - smoothstep(r, r * soft, Vector2(x, z).distance_to(c))
				if t > 0.0 and absf(x - cx(z)) > 8.0 + extra:
					var k := (z - Z0) * W + x - X0
					high[k] = lerpf(high[k], y, t)

## A curve through the points, about a metre between samples.
static func curve(points: Array) -> PackedVector2Array:
	var q := _ring(points)
	var out := PackedVector2Array()
	for i in q.size() - 1:
		var a := q[maxi(i - 1, 0)]
		var e := q[mini(i + 2, q.size() - 1)]
		var n := maxi(2, int(q[i].distance_to(q[i + 1])))
		for k in n:
			out.append(q[i].cubic_interpolate(q[i + 1], a, e, k / float(n)))
	out.append(q[-1])
	return out

func _stamp_line(l: Dictionary) -> void:
	var line := curve(l.points)
	var wide: float = l.width * 0.5
	var deep: float = l.get("depth", 0.0)
	var reach := ceili(wide + (4.5 if l.kind in ["hollow", "sunken"] else 2.0))
	var near := {}                       # cell -> how far off the line it is, and which sample is nearest
	for i in line.size():
		for z in range(roundi(line[i].y) - reach, roundi(line[i].y) + reach + 1):
			for x in range(roundi(line[i].x) - reach, roundi(line[i].x) + reach + 1):
				if x < X0 or z < Z0 or x >= X0 + W or z >= Z0 + D:
					continue
				var k := (z - Z0) * W + x - X0
				var d := line[i].distance_to(Vector2(x, z))
				if not near.has(k) or d < near[k][0]:
					near[k] = [d, i]
	if l.has("bed") and not l.has("drain"):
		for i in range(0, line.size(), 3):
			clear.append([line[i], wide + 1.6])
	var level := PackedFloat32Array()
	for p in line:
		level.append(height(p.x, p.y))
	var soft := PackedFloat32Array()     # an even grade underfoot
	for i in level.size():
		var t := 0.0
		for k in range(-4, 5):
			t += level[clampi(i + k, 0, level.size() - 1)]
		soft.append(t / 9.0)
	for k: int in near:
		var d: float = near[k][0]
		var i: int = near[k][1]
		var x := X0 + k % W
		var z := Z0 + k / W
		var ends := smoothstep(5.0, 28.0, minf(i, line.size() - 1 - i))
		var dry := smoothstep(7.5 + extra, 9.5 + extra, absf(x - cx(z)))      # ways and drains leave the river itself alone
		match l.kind:
			"ditch" when l.has("bed"):       # cut right through the bank, falling evenly from the river to its far end
				var to: float = fall(z) + lerpf(l.bed[0], l.bed[1], i / (line.size() - 1.0))
				high[k] = minf(high[k], lerpf(to, high[k], smoothstep(0.75, wide + 1.0, d)))
			"ditch", "rill":
				high[k] -= deep * (1.0 - smoothstep(wide * 0.6, wide + 0.9, d)) * smoothstep(0.0, 5.0, line.size() - 1 - i) * dry
			"hollow", "sunken":
				var y := soft[i] - deep * ends
				high[k] = lerpf(y, high[k] + 0.35 * ends * (1.0 - smoothstep(wide + 2.4, wide + 4.5, d)), smoothstep(wide + 0.1, wide + 2.4, d))
			_:
				high[k] = lerpf(high[k], soft[i] - 0.05, (1.0 - smoothstep(wide * 0.7, wide + 1.8, d)) * dry)
		if l.kind not in ["ditch", "rill"]:
			var worn := (1.0 - smoothstep(wide - 0.5, wide + 0.7, d)) * (0.55 if l.kind == "overgrown" else (1.0 if l.width > 1.5 else 0.85)) * dry
			way[k] = maxi(way[k], int(worn * 255.0))

## Holes that hold water, and the pit the mill wheel hangs in.
func _dig() -> void:
	for p: Array in layout.pools:
		var c := Vector2(p[0], p[1])
		if p[3] == null:
			p[3] = height(c.x, c.y) - 0.12
		clear.append([c, p[2] + 2.0])
		var r: float = p[2]
		for z in range(int(c.y - r) - 3, int(c.y + r) + 4):
			for x in range(int(c.x - r) - 3, int(c.x + r) + 4):
				var d := Vector2(x, z).distance_to(c) / r + noise.get_noise_2d(x * 3.0, z * 3.0) * 0.16
				var k := (z - Z0) * W + x - X0
				high[k] = lerpf(p[3] - minf(0.8, r * 0.2), maxf(high[k], p[3] + 0.06), smoothstep(0.35, 1.0, d)) if d < 1.0 else maxf(high[k], p[3] + 0.06 * (1.6 - minf(d, 1.6)))
	var m := spot("mill")
	for z in range(int(m.y) - 4, int(m.y) + (-4 if beyond else 5)):      # no mill over the hill
		for x in range(int(cx(z)) - 9, int(cx(z)) - 3):
			var k := (z - Z0) * W + x - X0
			high[k] = minf(high[k], lerpf(-1.55, 0.35, smoothstep(6.9, 8.2, cx(z) - x)))

const GREENS := {
	PASTURE: [Color(0.36, 0.49, 0.17), Color(0.5, 0.56, 0.24)], MEADOW: [Color(0.31, 0.5, 0.15), Color(0.47, 0.58, 0.21)],
	BOG: [Color(0.27, 0.38, 0.15), Color(0.4, 0.42, 0.19)], DRY: [Color(0.68, 0.61, 0.34), Color(0.57, 0.55, 0.28)],
	BARLEY: [Color(0.4, 0.5, 0.2), Color(0.47, 0.56, 0.24)], WHEAT: [Color(0.3, 0.46, 0.2), Color(0.36, 0.52, 0.22)],
	FALLOW: [Color(0.42, 0.4, 0.24), Color(0.36, 0.42, 0.2)], WOOD: [Color(0.33, 0.33, 0.16), Color(0.4, 0.31, 0.18)],
	YARD: [Color(0.42, 0.48, 0.21), Color(0.5, 0.49, 0.27)], WITHY: [Color(0.3, 0.41, 0.17), Color(0.4, 0.45, 0.2)]}

func _paint_row(j: int) -> void:
	var z := float(Z0 + j)
	var mid := cx(z)
	var up := fall(z)
	var s := PackedByteArray()
	var t := PackedByteArray()
	var back := PackedByteArray()
	s.resize(W * 4)
	t.resize(W * 3)
	back.resize(W * 4)
	for i in W:
		var x := float(X0 + i)
		var k := j * W + i
		var y := high[k] - up
		var d := absf(x - mid)
		var kind := cover[k]
		var n := noise.get_noise_2d(x * 2.3 + 90.0, z * 2.3)
		var mud := 0.0
		var pebbles := 0.0
		var soil := 0.0
		if d < 14.0 + extra:
			mud = 1.0 - smoothstep(-0.5, 0.02, y + n * 0.25)
			if d < 6.5 + extra:
				pebbles = smoothstep(-0.05, 0.3, noise.get_noise_2d(x * 1.8, z * 0.7 + 70.0)) * 0.8 + 0.12
		match kind:
			BOG, WITHY: mud = maxf(mud, 0.36 + n * 0.5 + (0.4 if y < -0.12 else 0.0))
			DRY: mud = maxf(mud, 0.16 + n * 0.35 + (0.5 if y < -0.05 else 0.0))
			MEADOW: mud = maxf(mud, 0.6 * smoothstep(0.0, -0.15, y))
			WOOD: mud = maxf(mud, 0.24 + n * 0.5)
			YARD: soil = 0.3 + n * 0.6
			BARLEY: soil = 0.62 + n * 0.25
			WHEAT: soil = 0.42 + n * 0.3
			FALLOW: soil = 1.0
		if i > 0 and i < W - 1 and j > 0 and j < D - 1 and d > 13.0 + extra:
			var steep := Vector2(high[k + 1] - high[k - 1], high[k + W] - high[k - W]).length() * 0.5
			mud = maxf(mud, smoothstep(0.65, 1.25, steep) * 0.8)
		s[i * 4] = int(clampf(mud, 0.0, 1.0) * 255.0)
		s[i * 4 + 1] = way[k]
		s[i * 4 + 2] = int(clampf(pebbles, 0.0, 1.0) * 255.0)
		s[i * 4 + 3] = int(clampf(soil, 0.0, 1.0) * 255.0)
		var g: Array = GREENS[kind]
		var broad := noise.get_noise_2d(x * 0.35, z * 0.35 + 500.0)
		var c: Color = g[0].lerp(g[1], clampf(0.5 + n * 0.7 + broad * 0.8, 0.0, 1.0))
		var better := c
		var much := 0.0
		if kind == DRY or (kind == BOG and layout.jams.size() > 1 and z > layout.jams[1][1]):      # what the first jam parched, and what it drowned
			better = GREENS[MEADOW][0].lerp(GREENS[MEADOW][1], clampf(0.5 + n * 0.7 + broad * 0.8, 0.0, 1.0))
			much = smoothstep(-0.75, -0.35, y)
		if kind == PASTURE and z > layout.jam[1]:      # no water below the jam
			much = 1.0
			c = c.lerp(GREENS[DRY][0], clampf(0.3 + broad, 0.0, 0.5) * (1.0 - smoothstep(60.0, 190.0, d)))
		t[i * 3] = c.r8
		t[i * 3 + 1] = c.g8
		t[i * 3 + 2] = c.b8
		back[i * 4] = better.r8
		back[i * 4 + 1] = better.g8
		back[i * 4 + 2] = better.b8
		back[i * 4 + 3] = int(much * 255.0)
	_rows[j] = [s, t, back]

func _ready() -> void:
	_plan()
	_plan_late()
	if "--bare" in OS.get_cmdline_user_args():     # for tests that do not look at anything
		_water()
	else:
		_ground()
		_water()
		_growth()
	_ditches()
	_keep()
	for which: String in eased:
		heal(which, eased[which])

# ---- the ground as drawn ----

func _up(x: int, z: int) -> Vector3:
	var i := clampi(x - X0, 1, W - 2)
	var k := clampi(z - Z0, 1, D - 2) * W + i
	return Vector3(high[k - 1] - high[k + 1], 2.0, high[k - W] - high[k + W]).normalized()

## One tile at one coarseness, with a skirt so neighbours of another coarseness show no gap.
func _tile(x0: int, z0: int, step: int) -> Array:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var count := TILE / step
	for j in range(-1, count + 2):
		for i in range(-1, count + 2):
			var x := clampi(i, 0, count) * step
			var z := clampi(j, 0, count) * step
			var skirt := i < 0 or j < 0 or i > count or j > count
			v.append(Vector3(x, high[(z0 + z - Z0) * W + x0 + x - X0] - (0.25 * step if skirt else 0.0), z))
			n.append(_up(x0 + x, z0 + z))
	return [v, n]

static func _weave(across: int, down: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	for j in down - 1:
		for i in across - 1:
			var k := j * across + i
			out.append_array([k, k + 1, k + across + 1, k, k + across + 1, k + across])
	return out

func _tiles() -> Array:
	var across := (W - 1) / TILE
	var all := []
	all.resize(across * ((D - 1) / TILE))
	var build := func(k: int) -> void:
		var made := []
		for step: int in STEPS:
			made.append(_tile(X0 + k % across * TILE, Z0 + k / across * TILE, step))
		all[k] = made
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(build, all.size(), -1, true))
	return all

func _ground() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/ground.gdshader")
	_wintry(m)
	m.set_shader_parameter("grain", load("res://textures/ground.png"))
	m.set_shader_parameter("splat", ImageTexture.create_from_image(Image.create_from_data(W, D, false, Image.FORMAT_RGBA8, splat)))
	m.set_shader_parameter("tint", ImageTexture.create_from_image(Image.create_from_data(W, D, false, Image.FORMAT_RGB8, tint)))
	m.set_shader_parameter("mend", ImageTexture.create_from_image(Image.create_from_data(W, D, false, Image.FORMAT_RGBA8, mend)))
	m.set_shader_parameter("weir", _site)
	_earth = m
	m.set_shader_parameter("from", Vector2(X0, Z0))
	m.set_shader_parameter("size", Vector2(W, D))
	var across := (W - 1) / TILE
	var tiles: Array = _once("tiles", _tiles)
	for i in STEPS.size():
		var side: int = TILE / STEPS[i] + 3
		var index := _weave(side, side)
		for k in tiles.size():
			var at := Vector3(X0 + k % across * TILE, 0, Z0 + k / across * TILE)
			_sod(tiles[k][i], index, m, at, RANGES[i - 1] if i > 0 else 0.0, RANGES[i])
	# the hills beyond, out to where the air hides them
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	const GAP := 25
	for j in 77:
		for i in 65:
			var p := Vector2(-800 + i * GAP, -1100 + j * GAP)
			var inside := Rect2(X0, Z0, W - 1, D - 1).grow(-1.0).has_point(p)
			v.append(Vector3(p.x, _lie(p.x, p.y, cx(p.y), fall(p.y)) - (9.0 if inside else 0.0), p.y))
			n.append(Vector3.UP)
	_sod([v, n], _weave(65, 77), m, Vector3.ZERO, 0.0, 0.0)

## Early in the year last year's grass lies pale over the ground, and by hay time the new is ripening in places. Put into ground.gdshader, whichever version is there.
const WINTRY := """
	grass = mix(grass, vec3(0.2, 0.17, 0.055), 0.4 * season * season * clamp(b.g + c.a - 0.7, 0.0, 1.0));
	grass = mix(grass, vec3(dot(grass, vec3(0.45, 0.5, 0.05))) * vec3(1.0, 0.97, 0.62), 0.4 * (1.0 - season));
	grass = mix(grass, mix(vec3(0.115, 0.098, 0.042), vec3(0.3, 0.245, 0.125), g.r) * 1.25, (1.0 - season) * clamp(0.5 + (b.g + c.a - 0.9) * 0.9, 0.25, 0.85));
	grass *= 0.32 + 0.95 * g.r;"""

func _wintry(m: ShaderMaterial) -> void:
	var s := Shader.new()
	s.code = m.shader.code.replace("uniform vec2 from;", "uniform vec2 from;\nuniform float season = 1.0;").replace("\n\tgrass *= 0.32 + 0.95 * g.r;", WINTRY)
	s.resource_path = "res://scripts/season/ground.gdshader"      # channels.gd knows the ground by this name
	m.shader = s
	m.set_shader_parameter("season", season)
	_painted.append(m)

func _sod(made: Array, index: PackedInt32Array, m: Material, at: Vector3, from: float, to: float) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = made[0]
	a[Mesh.ARRAY_NORMAL] = made[1]
	a[Mesh.ARRAY_INDEX] = index
	var i := MeshInstance3D.new()
	i.mesh = ArrayMesh.new()
	i.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	i.material_override = m
	i.position = at
	i.visibility_range_begin = from
	i.visibility_range_end = to
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)

# ---- water ----

var _still: ShaderMaterial
var _running: ShaderMaterial
var _ponds: ShaderMaterial

## A ribbon of water along the river. `level` gives its height at z; the node's own height is added to that.
func _ribbon(z0: float, z1: float, half: float, m: Material, level: Callable) -> MeshInstance3D:
	var v := PackedVector3Array()
	var rows := maxi(2, int((z1 - z0) / 2.0) + 1)
	for j in rows:
		var z := lerpf(z0, z1, j / (rows - 1.0))
		for i in 13:
			v.append(Vector3(cx(z) + (i / 6.0 - 1.0) * half, level.call(z), z))
	return _pour(v, _weave(13, rows), m)

func _pour(v: PackedVector3Array, index: PackedInt32Array, m: Material) -> MeshInstance3D:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = index
	var i := MeshInstance3D.new()
	i.mesh = ArrayMesh.new()
	i.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)
	return i

func _water() -> void:
	_still = ShaderMaterial.new()
	_running = ShaderMaterial.new()
	_ponds = ShaderMaterial.new()
	for m: ShaderMaterial in [_still, _running, _ponds]:
		m.shader = load("res://scripts/water.gdshader")
		m.set_shader_parameter("speed", 0.55 if m == _running else 0.03)
	var flat := func(_z: float) -> float: return 0.0
	var jams: Array = layout.jams
	var falls: Array = layout.stream.falls
	for i in jams.size():
		var z: float = jams[i][1]
		var top: float = falls[i][0] if i < falls.size() else float(Z0)
		var still := _ribbon(top, z, (84.0 if i in [0, 2] else 34.0) + extra, _still, flat)
		if i == 0:      # wide enough for the channels it fills
			_sheets.append([still, _ribbon(z, Z0 + D - 1, 34.0 + extra, _running, flat)])
		else:
			_sheets.append([still, _ribbon(z, falls[i - 1][1], 8.0 + extra, _running, fall)])
	pool = _sheets[0][0]
	low = _sheets[0][1]
	var v := PackedVector3Array()
	var index := PackedInt32Array()
	for j in 41:
		var z := -300.0 + j * 20.0
		for side in [-1.0, 1.0]:
			v.append(Vector3(far_cx(z) + side * far_half(z), 6.2, z))
	index.append_array(_weave(2, 41))
	for p: Array in layout.pools:
		var first := v.size()
		v.append(Vector3(p[0], p[3], p[1]))
		for k in 16:
			v.append(Vector3(p[0] + cos(k * TAU / 16.0) * p[2] * 1.12, p[3], p[1] + sin(k * TAU / 16.0) * p[2] * 1.12))
			index.append_array([first, first + 1 + k, first + 1 + (k + 1) % 16])
	_pour(v, index, _ponds)
	for i in jams.size():
		set_levels(_pools[i], _runs[i], i)

## The water shows the sky it lies under.
func sky(top: Color, horizon: Color, light: float) -> void:
	for m: ShaderMaterial in [_still, _running, _ponds]:
		m.set_shader_parameter("top", top)
		m.set_shader_parameter("horizon", horizon)
		m.set_shader_parameter("light", light)

## How high jam i holds its pool and how high the stream stands below it, both from the top of the bank there.
func set_levels(p: float, l: float, i := 0) -> void:
	_pools[i] = p
	_runs[i] = l
	if i == 0:
		pool_y = p
		low_y = l
	if i < _sheets.size():
		_sheets[i][0].position.y = _tops[i] + p
		_sheets[i][1].position.y = l

# ---- the season ----

## The whole valley moves on at once, by a number on a few materials: nothing is sown or built again.
func ripen(to: float, day: int) -> void:
	season = to
	for m in _painted:
		m.set_shader_parameter("season", season)
	if _grass:
		_grass.set_shader_parameter("mown", _mown(day))

const Days := preload("res://logic/days.gd")
const CUT := [0.35, 0.7, 1.0, 1.0]      # as cottage.gd lays its swathes

## How far south the dry meadow is mown on this day. The scythes start at its north end.
func _mown(day: int) -> float:
	if beyond or not Days.hay(day):
		return 1e6 if day > Days.HAY_LAST and not beyond else -1e6
	for a: Dictionary in layout.areas:
		if a.kind == "dry":
			var ring := _ring(a.points)
			var rows := []
			var all := 0
			var box := Rect2(ring[0], Vector2.ZERO)
			for p in ring:
				box = box.expand(p)
			for z in range(int(box.position.y), int(box.end.y)):
				var n := 0
				for x in range(int(box.position.x), int(box.end.x)):
					n += int(x < cx(z) - 10.0 and Geometry2D.is_point_in_polygon(Vector2(x, z), ring))
				rows.append([z, n])
				all += n
			var left: float = all * CUT[day - Days.HAY_FIRST]
			for q: Array in rows:
				left -= q[1]
				if left <= 0.0:
					return q[0] + 1.0
			return box.end.y + 15.0      # its edge wanders
	return -1e6

# ---- the meadows by the first jam come back ----

const INSIDE := 34.0 / 3.0   # how far off the middle the stream's own sheet stops beside the parched meadow
var _earth: ShaderMaterial
var _drains := []            # [its line from the river's edge inland, the water in it, how many metres that has come]
var _looked := 0.0
var _sown := {parched = 0, drowned = 0}

## The ditches in the parched meadow. The stream's own sheet is cut away over them, as it would fill them all at once;
## each has a tongue of water instead, that comes in from the river.
func _ditches() -> void:
	for l: Dictionary in layout.lines:
		if l.has("drain"):
			var line := Array(curve(l.points)).filter(func(p: Vector2) -> bool: return cx(p.y) - p.x > INSIDE)
			line.push_front(Vector2(cx(line[0].y) - INSIDE, line[0].y))
			var n := MeshInstance3D.new()
			n.material_override = _still
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			low.add_child(n)
			_drains.append([line, n, -1.0])
	if _drains.is_empty():
		return
	var a := low.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var was: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var index := PackedInt32Array()
	for i in range(0, was.size(), 3):
		var p := (v[was[i]] + v[was[i + 1]] + v[was[i + 2]]) / 3.0
		if p.x > cx(p.z) - INSIDE or p.z > _site + 60.0:
			index.append_array(was.slice(i, i + 3))
	a[Mesh.ARRAY_INDEX] = index
	low.mesh = ArrayMesh.new()
	low.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)

## A meadow comes back: "parched", below the first jam, or "drowned", above it. 0 is as you found it, 1 is good hay.
## Water is all along the ditches a twelfth of the way, and the grass follows it.
func heal(which: String, how_far: float) -> void:
	how_far = clampf(how_far, 0.0, 1.0)
	eased[which] = how_far
	if _earth:
		_earth.set_shader_parameter("eased", Vector2(eased.parched, eased.drowned))
	if _sown[which] != int(how_far * 8.0):       # sown again a little better, a square at a time
		_sown[which] = int(how_far * 8.0)
		for key: Vector2i in _patches:
			if (key.y * PATCH + PATCH > _site) if which == "parched" else (key.y * PATCH < _site):
				_patches[key].stale = true
				_behind = true
	if which == "parched":
		for d: Array in _drains:
			var far: float = minf(how_far * 12.0, 1.0) * d[0].size()
			if d[2] != far:
				d[2] = far
				_tongue(d[0], d[1], far)

## Water `far` metres along a ditch, thinning to nothing at its tip. It rides on the stream, whose child it is.
func _tongue(line: Array, n: MeshInstance3D, far: float) -> void:
	if far < 0.5:
		n.mesh = null
		return
	var v := PackedVector3Array()
	var rows := mini(ceili(far) + 1, line.size())
	for i in rows:
		var p: Vector2 = line[i]
		var along: Vector2 = (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		for side: float in [-1.7, 1.7]:
			var q := p + along.orthogonal() * side
			if i == 0:         # it starts where the stream's own sheet ends
				q.x = cx(q.y) - INSIDE
			v.append(Vector3(q.x, -0.3 * (1.0 - smoothstep(0.0, 4.0, far - i)) if far < line.size() else 0.0, q.y))
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_INDEX] = _weave(2, rows)
	n.mesh = ArrayMesh.new()
	n.mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)

## By the days that have gone since the first jam's stream ran, which the tale keeps for when you come back over the hill.
func _come_back() -> void:
	var t := Tale.now
	var m := get_parent()
	if t == null or t.beyond or not "hour" in m:
		return
	var now: float = t.day + m.hour / 24.0
	if not t.kept.has("ran"):
		if not t.has("running", {jam = 0}):
			return
		t.kept.ran = now
	for which: String in DAYS:
		var far: float = clampf((now - t.kept.ran) / DAYS[which], 0.0, 1.0)
		if far != eased[which]:
			heal(which, far)

# ---- where everything stands ----

## Where you need to see and work, the growth stays low.
func _trodden(x: float, z: float) -> bool:
	return x > cx(z) + 4.0 + extra and x < cx(z) + 25.0 + extra and z > -8.0 and z < 23.0

func _free(x: float, z: float, room: float) -> bool:
	for a in 5:
		var o := Vector2.ZERO if a == 4 else Vector2.from_angle(a * PI * 0.5) * room
		if way[_cell(x + o.x, z + o.y)] > 40:
			return false
	for c: Array in clear:
		if c[0].distance_squared_to(Vector2(x, z)) < c[1] * c[1]:
			return false
	return not _trodden(x, z)

func _tree_at(kind: String, x: float, z: float, size: float, r: RandomNumberGenerator) -> void:
	var p := Vector2(x, z)      # the church tower is seen from the crossing, so nothing grows across that view
	if p.distance_to(Geometry2D.get_closest_point_to_segment(p, spot("crossing"), spot("church") - Vector2(16, 16))) < 9.0:
		return
	trees.append([kind, Vector3(x, height(x, z) - 0.12, z), size * r.randf_range(0.85, 1.2), r.randf() * TAU])

func _wild(kinds: Array, r: RandomNumberGenerator) -> String:
	return kinds[r.randi() % kinds.size()]

## Decides where every tree, hedge, gate and stone goes, so `solids` knows it even when nothing is drawn.
func _plan() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 11
	var mix: Dictionary = layout.get("trees", {})       # which trees grow here: by the water, in the grass, round the edge
	for c: Array in layout.get("clear", []):
		clear.append([Vector2(c[0], c[1]), c[2]])
	for w: Array in layout.get("rows", []):             # [kind, metres apart, points]: trees planted in a line
		var line := curve(w[2])
		for i in range(0, line.size(), int(w[1])):
			_tree_at(w[0], line[i].x, line[i].y, 1.0, r)
	var oak := spot("oak")
	trees.append(["great", Vector3(oak.x, height(oak.x, oak.y) - 0.2, oak.y), 1.2, 1.0])
	clear.append([oak, 42.0])
	clear.append([spot("lookout"), 17.0])
	clear.append([spot("ford"), 9.0])
	clear.append([spot("bridge"), 13.0])
	clear.append([spot("gate"), 24.0])
	clear.append([spot("tomas"), 5.0])
	for j: Array in layout.jams:
		clear.append([Vector2(j[0], j[1]), 11.0])
	for side in [-1.0, 1.0]:        # along the water
		var z := -590.0
		while z < 342.0:
			z += r.randf_range(4.5, 13.0)
			var x: float = cx(z) + side * (r.randf_range(9.2, 13.5) + extra)
			var kind := cover[_cell(cx(z) + side * (20.0 + extra), z)]
			if not _free(x, z, 1.6) or r.randf() < 0.18:
				continue
			_tree_at("pollard" if kind in [DRY, BOG, MEADOW, WITHY] and r.randf() < 0.8 else _wild(mix.get("bank", ["alder", "alder", "withy", "thorn", "pollard"]), r), x, z, 1.0, r)
	for a: Dictionary in layout.areas:
		if a.kind in ["oakwood", "deepwood", "alders", "withies", "orchard"]:
			_wood(a, r)
		elif a.get("hedge", false):
			for i in a.points.size():
				_hedge([a.points[i], a.points[(i + 1) % a.points.size()]], r)
	for l: Dictionary in layout.lines:
		if l.kind == "hedge" and not l.has("late"):
			_hedge(l.points, r)
	for i in 330:      # the belts that close the valley, thick where you could otherwise walk out
		var u := r.randf()
		var p := Vector2((-1.0 if r.randf() < 0.5 else 1.0) * r.randf_range(258, 297), lerpf(Z0 + 2, Z0 + D - 3, u))
		if r.randf() < 0.28:
			p = Vector2(r.randf_range(-260, 260), r.randf_range(Z0 + 2, Z0 + 28) if r.randf() < 0.5 else r.randf_range(328, 349))
		if absf(p.x - cx(p.y)) > 10.0 + extra and _free(p.x, p.y, 1.8):
			_tree_at(_wild(mix.get("belt", ["oak", "elm", "ash", "thorn"]), r), p.x, p.y, 1.0, r)
	for i in 210:      # odd trees left standing in the grass
		var p := Vector2(r.randf_range(-250, 250), r.randf_range(-570, 320))
		if absf(p.x - cx(p.y)) > 24.0 + extra and cover[_cell(p.x, p.y)] == PASTURE and _free(p.x, p.y, 2.0):
			_tree_at(_wild(mix.get("field", ["thorn", "thorn", "thorn", "ash", "oak", "elm"]), r), p.x, p.y, r.randf_range(0.8, 1.15), r)
	var c := spot("church")
	for p: Vector2 in [Vector2(-12, 7), Vector2(11, -9), Vector2(12, 11)]:
		_tree_at("yew", c.x + p.x, c.y + p.y, 1.0, r)
	for i in (0 if beyond else 60):       # along the river over the hill
		var z := r.randf_range(-220.0, 420.0)
		_tree_at(_wild(["alder", "elm", "pollard"], r), far_cx(z) + (far_half(z) + 4.0 + absf(r.randfn(0.0, 26.0))) * (-1.0 if r.randf() < 0.6 else 1.0), z, 1.1, r)
	r.state = 1431816941660058727      # the stones keep their places in the river, whatever is planted: floating timber is checked against them
	_stones(r)

## Hedges and bare places that came later. By themselves and last, so that nothing planted before stands anywhere else.
func _plan_late() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 13
	var bare := {}
	var keep_off := func(at: Vector2, far: float) -> void:
		for z in range(floori(at.y - far), ceili(at.y + far) + 1):
			for x in range(floori(at.x - far), ceili(at.x + far) + 1):
				if at.distance_to(Vector2(x, z)) < far:
					bare[_cell(x, z)] = true
	for l: Dictionary in layout.lines:
		if l.has("late"):
			_hedge(l.points, r)
		if l.has("drain"):
			for p in curve(l.points):
				keep_off.call(p, 2.6)
	for p: Array in layout.get("wayside", {}).values():
		keep_off.call(Vector2(p[0], p[1]), p[2])
	trees = trees.filter(func(t: Array) -> bool: return not bare.has(_cell(t[1].x, t[1].z)))

func _wood(a: Dictionary, r: RandomNumberGenerator) -> void:
	var ring := _ring(a.points)
	var box := Rect2(ring[0], Vector2.ZERO)
	for p in ring:
		box = box.expand(p)
	box = box.grow(8.0)
	var gap: float = {oakwood = 6.6, deepwood = 5.6, alders = 5.0, withies = 2.5, orchard = 6.5}[a.kind]
	var loose := 0.12 if a.kind in ["orchard", "withies"] else 0.42
	for j in int(box.size.y / gap):
		for i in int(box.size.x / gap):
			var p := box.position + Vector2(i + 0.5 + r.randf_range(-loose, loose), j + 0.5 + r.randf_range(-loose, loose)) * gap
			if not Geometry2D.is_point_in_polygon(_stray(a, p.x, p.y), ring) or absf(p.x - cx(p.y)) < 10.0 + extra or not _free(p.x, p.y, 1.5 if gap > 3.0 else 0.8):
				continue
			var kind: String = {oakwood = _wild(["oak", "oak", "ash", "elm", "withy", "thorn"], r), deepwood = _wild(["oak", "elm", "ash", "alder", "withy", "withy", "thorn"], r), alders = _wild(["alder", "alder", "withy"], r), withies = "withy", orchard = "apple"}[a.kind]
			_tree_at(kind, p.x, p.y, 0.8 if a.kind == "withies" else 1.0, r)

## Two metres of hedge at a time. Where a way goes through there is a gate, or a stile if it is only a footpath.
func _hedge(points: Array, r: RandomNumberGenerator) -> void:
	var line := curve(points) if points.size() > 2 else PackedVector2Array([Vector2(points[0][0], points[0][1]), Vector2(points[1][0], points[1][1])])
	var walked := 0.0
	var gap: Array[Vector2] = []
	for i in line.size() - 1:
		var whole := line[i].distance_to(line[i + 1])
		var dir := (line[i + 1] - line[i]) / whole
		while walked < whole:
			var p := line[i] + dir * walked
			walked += 2.0
			var worn := maxi(way[_cell(p.x, p.y)], maxi(way[_cell(p.x + dir.x, p.y + dir.y)], way[_cell(p.x - dir.x, p.y - dir.y)]))
			if worn > 60 or absf(p.x - cx(p.y)) < 6.2 + extra:
				gap.append(p)
				continue
			if not gap.is_empty():
				_gap(gap, dir)
				gap = []
			var turn := atan2(-dir.y, dir.x)
			hedges.append(Transform3D(Basis(Vector3.UP, turn + (PI if r.randf() < 0.5 else 0.0)).scaled(Vector3(1.1, r.randf_range(0.85, 1.25), r.randf_range(0.9, 1.2))), Vector3(p.x, height(p.x, p.y) - 0.1, p.y)))
			if r.randf() < 0.045:
				_tree_at(_wild(["elm", "ash", "oak"], r), p.x, p.y, 0.9, r)
		walked -= whole

func _gap(gap: Array[Vector2], dir: Vector2) -> void:
	var p := (gap[0] + gap[-1]) * 0.5
	if gap.size() > 5 or absf(p.x - cx(p.y)) < 12.0 + extra:
		return
	var at := Transform3D(Basis(Vector3.UP, atan2(-dir.y, dir.x)), Vector3(p.x, height(p.x, p.y), p.y))
	if gap.size() > 2:
		gates.append(at)
	else:
		stiles.append(at)

func _stones(r: RandomNumberGenerator) -> void:
	var f := spot("ford")
	for i in (0 if beyond else 14):       # stepping stones, a stride apart, standing just clear of the trickle
		var x := f.x - 7.6 + i * 1.12
		var z := f.y + sin(i * 1.7) * 0.22
		var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(0.95, 0.8, 0.85) * r.randf_range(0.92, 1.1))
		var y := maxf(height(x, z) + 0.16, -0.94)
		if absf(x - cx(z)) < 5.5:
			y = minf(y, AWASH - b.y.y * 0.5)
		stones.append(Transform3D(b, Vector3(x, y, z)))
	for i in 420:
		var z := r.randf_range(-580.0, 330.0)
		var x := cx(z) + r.randf_range(-8.5 - extra, 8.5 + extra)
		var size := r.randf_range(0.25, 0.9)
		if layout.jams.any(func(j: Array) -> bool: return absf(z - j[1]) < 9.0) or absf(z - f.y) < 4.0 or absf(z - layout.mill[1]) < 6.0 or absf(z - layout.bridge[1]) < 4.0:
			continue
		var b := Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(size, size * r.randf_range(0.4, 0.7), size * r.randf_range(0.7, 1.1)))
		var y := height(x, z) + size * 0.05
		if absf(x - cx(z)) < 6.0 + extra:
			y = minf(y, fall(z) + AWASH - b.y.y * 0.5)
		stones.append(Transform3D(b, Vector3(x, y, z)))
	for i in 60:       # a few big ones out in the grass
		var x := r.randf_range(-250, 250)
		var z := r.randf_range(-570, 320)
		if cover[_cell(x, z)] in [PASTURE, WOOD] and absf(x - cx(z)) > 20.0 + extra and _free(x, z, 1.5):
			stones.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled(Vector3(1.5, 1.0, 1.2) * r.randf_range(0.5, 1.3)), Vector3(x, height(x, z), z)))

## A jam in one piece, for seeing from far off. site.gd shows it until you are near.
func heap(j: RefCounted, seed_: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	for p: Dictionary in j.logs:
		var bark := Color(0.36, 0.3, 0.23).lerp(Color(0.5, 0.46, 0.39), r.randf())
		_limb(v, n, c, p.a, p.b, p.r, p.r * 0.84, 7, bark)
		for e: Array in [[p.a, p.r, (p.a - p.b).normalized()], [p.b, p.r * 0.84, (p.b - p.a).normalized()]]:
			_limb(v, n, c, e[0], e[0] + e[2] * 0.02, e[1], 0.0, 7, Color(0.58, 0.46, 0.3))
		if p.brush:
			for k in 60:
				_leaf(v, n, c, p.a.lerp(p.b, r.randf()) + Vector3(r.randf_range(-0.5, 0.5), r.randf_range(0.0, 0.7), r.randf_range(-0.5, 0.5)), Vector3(0, 1, 0.4), 0.24, r, Color(0.42, 0.36, 0.18).lerp(Color(0.3, 0.26, 0.15), r.randf()))
	return Shape.surface(v, n, c)

## Wood and stone, which must not sway with the trees.
func plain() -> StandardMaterial3D:
	if not _plain:
		_plain = StandardMaterial3D.new()
		_plain.vertex_color_use_as_albedo = true
		_plain.vertex_color_is_srgb = true
		_plain.roughness = 1.0
		_plain.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		_plain.cull_mode = BaseMaterial3D.CULL_DISABLED
	return _plain

## Everything of the land's that you cannot walk through, gathered into one shape for each square of ground.
## Buildings are not here: solid.gd takes those from their own meshes.
func solids() -> Array:
	var squares := {}
	var add := func(at: Vector3, faces: PackedVector3Array) -> void:
		var key := Vector2i(floori(at.x / 100.0), floori(at.z / 100.0))
		if not squares.has(key):
			squares[key] = PackedVector3Array()
		squares[key].append_array(faces)
	var post := CylinderMesh.new()
	post.top_radius = 1.0
	post.bottom_radius = 1.0
	post.height = 1.0
	post.radial_segments = 7
	post.rings = 0
	var trunk := post.get_faces()
	var block := BoxMesh.new().get_faces()
	for t: Array in trees:
		var girth: float = KINDS[t[0]].girth * t[2]
		if girth > 0.05:
			add.call(t[1], Transform3D(Basis.from_scale(Vector3(girth, 4.0, girth)), t[1] + Vector3(0, 1.8, 0)) * trunk)
	for h in hedges:
		add.call(h.origin, h * Transform3D(Basis.from_scale(Vector3(2.0, 1.7, 0.8)), Vector3(0, 0.8, 0)) * block)
	for set_: Array in [[gates, _gate()], [stiles, _stile()]]:
		var faces: PackedVector3Array = set_[1].get_faces()
		for g: Transform3D in set_[0]:
			add.call(g.origin, g * faces)
	var rock := Shape.blob(0.2, 1).get_faces()
	for s in stones:
		add.call(s.origin, s * rock)
	var out := []
	for key: Vector2i in squares:
		var s := ConcavePolygonShape3D.new()
		s.backface_collision = true
		s.set_faces(squares[key])
		out.append({shape = s, transform = Transform3D.IDENTITY})
	for way_: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:     # the end of the world, inside the outer woods
		var wall := WorldBoundaryShape3D.new()
		var at := Vector3(edge.position.x if way_.x < 0 else edge.end.x, 0, edge.position.y if way_.z < 0 else edge.end.y)
		wall.plane = Plane(-way_, (-way_).dot(at))
		out.append({shape = wall, transform = Transform3D.IDENTITY})
	return out

# ---- plants. Each kind is one mesh near to and a plainer one far off. ----

func _blade(v: PackedVector3Array, c: PackedColorArray, foot: Vector3, lean: Vector3, tall: float, wide: float, parts: int, tint_: Color) -> void:
	var side := Vector3(-lean.z, 0, lean.x).normalized() * wide
	var last := foot
	var last_w := side
	for k in parts:
		var t := (k + 1.0) / parts
		var p := foot + Vector3(0, tall * (t - 0.22 * t * t * lean.length() * 2.0), 0) + lean * tall * t * t
		var w := side * (1.0 - t * 0.96)
		for q in ([last - last_w, last + last_w, p + w, last - last_w, p + w, p - w] if k < parts - 1 else [last - last_w, last + last_w, p]):
			v.append(q)
			c.append(Color(tint_ * lerpf(0.62, 1.0, clampf(q.y / tall, 0.0, 1.0)), 1.0))      # its alpha is kept for SORT
		last = p
		last_w = w

## heads: 0 none, 1 seed heads, 2 flowers.
func _clump(blades: int, parts: int, wide: float, spread: float, heads: int, head: int, seed_: int) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var v := PackedVector3Array()
	var c := PackedColorArray()
	for i in blades:
		var a := r.randf() * TAU
		var o := Vector3(cos(a), 0, sin(a))
		_blade(v, c, o * spread * sqrt(r.randf()), o * r.randf_range(0.08, 0.55), r.randf_range(0.5, 1.0), wide * r.randf_range(0.6, 1.2), parts, Color(1, 1, 1).darkened(r.randf() * 0.3))
	for i in heads:
		var a := r.randf() * TAU
		var o := Vector3(cos(a), 0, sin(a))
		var tall := r.randf_range(1.05, 1.35)
		var foot := o * spread * r.randf()
		_blade(v, c, foot, o * 0.1, tall, wide * 0.5, 1, Color(0.8, 0.78, 0.66) if head == 1 else Color(0.35, 0.5, 0.25))
		if head == 2:
			var top := foot + o * 0.1 * tall + Vector3(0, tall, 0)
			for k in 3:
				var u := Vector3(cos(k * 2.1), 0.25, sin(k * 2.1)) * 0.035
				var w := Vector3(cos(k * 2.1 + 1.4), 0.25, sin(k * 2.1 + 1.4)) * 0.035
				for q in [top, top + u, top + w]:
					v.append(q)
					c.append(Color(1, 1, 1))
			continue
		for k in 4:
			var p := foot + o * 0.1 * tall + Vector3(0, tall * (0.84 + k * 0.045), 0)
			var out := Vector3(cos(k * 2.4), 1.2, sin(k * 2.4)) * 0.026
			for q in [p, p + out, p + out * 0.4 + Vector3(0, 0.022, 0)]:
				v.append(q)
				c.append(Color(0.72, 0.62, 0.45))
	var n := PackedVector3Array()
	n.resize(v.size())
	n.fill(Vector3.UP)
	return Shape.surface(v, n, c)

func _limb(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, a: Vector3, b: Vector3, r0: float, r1: float, sides: int, tint_: Color) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
	var z := x.cross(y)
	for i in sides:
		var u := x * cos(i * TAU / sides) + z * sin(i * TAU / sides)
		var w := x * cos((i + 1) * TAU / sides) + z * sin((i + 1) * TAU / sides)
		for q in [[a + u * r0, u], [b + w * r1, w], [b + u * r1, u], [a + u * r0, u], [a + w * r0, w], [b + w * r1, w]]:
			v.append(q[0])
			n.append(q[1])
			c.append(tint_)

func _bar(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, a: Vector3, b: Vector3, r: float, tint_ := Color(0.58, 0.52, 0.43)) -> void:
	_limb(v, n, c, a, b, r, r, 4, tint_)

## A spray of leaves: one flat piece, facing out. Given `uv`, LEAFY cuts it into a twig with leaves on either side:
## x counts leaves back from the tip of the twig, y goes across it. Without, it stays a plain diamond.
func _leaf(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, at: Vector3, out: Vector3, size: float, r: RandomNumberGenerator, tint_: Color, slim := 1.0, uv: Variant = null) -> void:
	var face := (out.normalized() + Vector3(r.randf_range(-1, 1), r.randf_range(-0.6, 1), r.randf_range(-1, 1)) * 0.8).normalized()
	var s := face.cross(Vector3(r.randf_range(-1, 1), r.randf_range(-1, 1), r.randf_range(-1, 1))).normalized() * size
	var t := s.cross(face) * r.randf_range(0.45, 0.8) * slim
	var lit := (out.normalized() * 0.6 + Vector3(0, 1, 0)).normalized()
	if uv != null:
		while uv.size() < v.size():      # the wood before it is not cut
			uv.append(Vector2.ZERO)
		for q: Vector2 in [Vector2(4, -1), Vector2(0, -0.6), Vector2(0, 0.6), Vector2(4, -1), Vector2(0, 0.6), Vector2(4, 1)]:
			uv.append(q)
			v.append(at + s * (1.0 - q.x * 0.5) + t * q.y)
	else:
		v.append_array([at - s, at + s * 1.1, at + t, at - s, at - t, at + s * 1.1])
	for i in 6:
		n.append(lit)
		c.append(tint_)

## Put into tree.gdshader, whichever version is there. Where the leaves get too small to see they run together again,
## so nothing glitters far off.
const LEAFY := """void fragment() {
	float across = abs(UV.y);
	float px = fwidth(UV.x) + fwidth(UV.y);
	float back = UV.x + across * 1.2 + (UV.y > 0.0 ? 0.5 : 0.0);
	float which = floor(back);
	float along = across / min(0.94, 0.3 + which * 0.18);
	float leaf = 1.3 * along * (1.0 - along) - abs(back - which - 0.5);
	float end = 0.9 * UV.x * (1.3 - UV.x) - across;
	if (which > 4.0) leaf = -1.0;
	float shut = max(bud, 0.0);
	leaf -= shut * 0.2;
	float vein = 1.0 - 0.22 * smoothstep(0.0, 0.05, across) * (1.0 - smoothstep(0.0, 0.6, across));
	if (bud < -0.5) {        // open flowers, sitting where they like along the twig
		float side = UV.y > 0.0 ? 1.0 : 0.0;
		float k = floor(UV.x + side * 0.5);
		float luck = fract(sin(k * 12.9 + side * 78.2 + floor(COLOR.a * 255.0 + 0.5) * 3.7) * 437.5);
		vec2 q = vec2(fract(UV.x + side * 0.5) - 0.35 - luck * 0.3, across - 0.3 - luck * 0.25);
		leaf = luck < 0.25 ? -1.0 : 0.21 + luck * 0.08 + 0.07 * cos(atan(q.y, q.x) * 5.0 + luck * 6.0) - length(q);
		end = -1.0;
		px *= 0.3;
		vein = across < 0.05 ? 0.35 : 1.0 - 0.3 * smoothstep(0.14, 0.04, length(q));
	}
	if (max(max(leaf, end - shut), 0.04 - across) < -px * 0.5 * (1.0 - 0.8 * shut)) discard;
"""

func _leafy() -> ShaderMaterial:
	var m := _paint("tree")
	var s := Shader.new()
	s.code = m.shader.code.replace("void fragment() {", LEAFY).replace("COLOR.rgb", "COLOR.rgb * vein")
	m.shader = s
	return m

static func _cut(v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array) -> ArrayMesh:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = v
	a[Mesh.ARRAY_NORMAL] = n
	a[Mesh.ARRAY_COLOR] = c
	if not uv.is_empty():
		a[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m

## How far on each kind is, in the alpha of its colours: LEAF, from the first spray out to the last. What is not here
## is green all the year.
const LEAF := {
	oak = [0.7, 0.95], great = [0.7, 0.95], elm = [0.58, 0.85], ash = [0.76, 0.95], alder = [0.55, 0.85], thorn = [0.5, 0.65], apple = [0.55, 0.75],
	pollard = [0.5, 0.68], withy = [0.5, 0.68], willow = [0.5, 0.68], poplar = [0.55, 0.8], hedge = [0.5, 0.84],
}
const BLOOM := {thorn = 0.05, hedge = 0.05, apple = 0.28}      # blossom, the same: these and 0.17 more

static func _due(kind: String, blossom: bool, c: Color, luck: float) -> Color:
	if LEAF.has(kind):
		c.a = BLOOM[kind] + luck * 0.17 if blossom else lerpf(LEAF[kind][0], LEAF[kind][1], luck)
	return c

## tall, girth of trunk, how far the boughs reach, bark, two leaf colours, leaf size, sprays on a twig.
const KINDS := {
	oak = {tall = 9.5, girth = 0.42, spread = 0.95, bark = Color(0.39, 0.34, 0.27), leaf = [Color(0.61, 0.68, 0.23), Color(0.46, 0.57, 0.20)], size = 0.22, sprays = 10},
	great = {tall = 12.0, girth = 0.75, spread = 1.25, bark = Color(0.39, 0.34, 0.27), leaf = [Color(0.61, 0.68, 0.23), Color(0.46, 0.57, 0.20)], size = 0.25, sprays = 16},
	elm = {tall = 13.5, girth = 0.4, spread = 0.55, bark = Color(0.36, 0.31, 0.26), leaf = [Color(0.44, 0.63, 0.21), Color(0.33, 0.51, 0.17)], size = 0.22, sprays = 10},
	ash = {tall = 11.5, girth = 0.32, spread = 0.65, bark = Color(0.55, 0.52, 0.44), leaf = [Color(0.68, 0.73, 0.29), Color(0.56, 0.61, 0.24)], size = 0.2, sprays = 4},
	alder = {tall = 8.0, girth = 0.2, spread = 0.5, bark = Color(0.33, 0.29, 0.25), leaf = [Color(0.33, 0.51, 0.20), Color(0.27, 0.41, 0.17)], size = 0.2, sprays = 10},
	thorn = {tall = 4.2, girth = 0.14, spread = 1.0, bark = Color(0.38, 0.33, 0.27), leaf = [Color(0.4, 0.55, 0.19), Color(0.93, 0.92, 0.84)], size = 0.12, sprays = 12},
	apple = {tall = 4.4, girth = 0.16, spread = 1.0, bark = Color(0.44, 0.39, 0.34), leaf = [Color(0.97, 0.88, 0.87), Color(0.5, 0.6, 0.27)], size = 0.12, sprays = 12},
	yew = {tall = 6.0, girth = 0.5, spread = 0.85, bark = Color(0.45, 0.30, 0.22), leaf = [Color(0.16, 0.29, 0.15), Color(0.21, 0.35, 0.16)], size = 0.27, sprays = 11},
	pollard = {tall = 2.3, girth = 0.36, spread = 0.0, bark = Color(0.47, 0.42, 0.34), leaf = [Color(0.67, 0.78, 0.40), Color(0.56, 0.70, 0.33)], size = 0.13, sprays = 10, slim = 0.4},
	withy = {tall = 0.2, girth = 0.0, spread = 0.0, bark = Color(0.68, 0.55, 0.26), leaf = [Color(0.61, 0.74, 0.34), Color(0.51, 0.65, 0.27)], size = 0.1, sprays = 9, slim = 0.4},
	willow = {tall = 7.0, girth = 0.45, spread = 1.15, bark = Color(0.42, 0.37, 0.29), leaf = [Color(0.72, 0.8, 0.5), Color(0.6, 0.72, 0.4)], size = 0.16, sprays = 3, slim = 0.35, weep = true},
	poplar = {tall = 15.0, girth = 0.3, spread = 0.25, bark = Color(0.52, 0.5, 0.42), leaf = [Color(0.5, 0.66, 0.24), Color(0.38, 0.55, 0.2)], size = 0.2, sprays = 8, spire = true},
}

func _grow(limbs: Array, tips: Array, a: Vector3, dir: Vector3, length: float, thick: float, depth: int, spread: float, r: RandomNumberGenerator) -> void:
	var p := a
	var d := dir
	var parts: int = [1, 2, 3, 4][depth]
	var turn := r.randf() * TAU
	for k in parts:
		d = (d + Vector3(r.randf_range(-1, 1), r.randf_range(-0.2, 0.7), r.randf_range(-1, 1)) * (0.055 if depth == 3 else 0.2)).normalized()
		var q := p + d * length / parts
		limbs.append([p, q, thick * (1.0 - 0.7 * k / parts), thick * (1.0 - 0.7 * (k + 1) / parts), depth])
		if depth > 0 and (depth < 3 or k > 0):
			for i: int in [0, 2, 2, 3][depth]:
				turn += 2.4 + r.randf_range(-0.5, 0.5)      # each bough grows into the gap the last ones left
				var out := (d * r.randf_range(0.35, 0.8) + Vector3(cos(turn), r.randf_range(0.05, 0.5), sin(turn)) * maxf(spread, 0.5)).normalized()
				_grow(limbs, tips, p.lerp(q, r.randf_range(0.4, 1.0)), out, length * ([0.0, 0.55, 0.6, 0.5][depth]) * r.randf_range(0.75, 1.15) * (spread if depth == 3 else 1.0), thick * 0.45, depth - 1, spread, r)
		p = q
	if depth <= 1:
		tips.append(p)

## A tree years dead: grey, and only its boughs left. `boughs` is given where each of the lower ones ends.
func dead_tree(tall: float, girth: float, seed_: int, boughs: Array) -> ArrayMesh:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var limbs := []
	_grow(limbs, [], Vector3(0, -0.3, 0), Vector3(0.05, 1, 0.03).normalized(), tall, girth, 3, 0.8, r)
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	for l: Array in limbs:
		if l[4] == 0 and r.randf() < 0.75:
			continue
		_limb(v, n, c, l[0], l[1], l[2], maxf(l[3], 0.012), [3, 4, 6, 9][l[4]], Color(0.66, 0.64, 0.59).darkened(r.randf() * 0.2))
		if l[4] == 2:
			boughs.append(l[1])
	return Shape.surface(v, n, c)

## A poplar: one straight stem, and short boughs that all go up beside it.
func _spire(limbs: Array, tips: Array, k: Dictionary, r: RandomNumberGenerator) -> void:
	var top := Vector3(r.randf_range(-0.2, 0.2), k.tall, r.randf_range(-0.2, 0.2))
	limbs.append([Vector3.ZERO, top * 0.6, k.girth, k.girth * 0.5, 3])
	limbs.append([top * 0.6, top, k.girth * 0.5, 0.02, 3])
	for i in 30:
		var t := lerpf(0.14, 0.93, i / 29.0)
		var out := Vector3(cos(i * 2.4), 0, sin(i * 2.4))
		var long := lerpf(3.2, 1.2, t) * r.randf_range(0.8, 1.2)
		var tip := top * t + (out * 0.34 + Vector3.UP).normalized() * long
		limbs.append([top * t, tip, k.girth * 0.3 * (1.0 - t * 0.6), 0.015, 2])
		tips.append(top * t + (tip - top * t) * 0.6)
		tips.append(tip)

## A willow: whips that hang from the ends of the boughs.
func _weep(limbs: Array, tips: Array, r: RandomNumberGenerator) -> void:
	var hung := []
	for i in range(0, tips.size(), 2):
		var a: Vector3 = tips[i]
		var b := a + Vector3(a.x * 0.18 + r.randf_range(-0.3, 0.3), -r.randf_range(1.4, 3.4), a.z * 0.18 + r.randf_range(-0.3, 0.3))
		b.y = maxf(b.y, 0.9)
		limbs.append([a, b, 0.012, 0.003, 1])
		for t: float in [0.15, 0.32, 0.49, 0.66, 0.83, 1.0]:
			hung.append(a.lerp(b, t))
	tips.append_array(hung)

## The same tree three times: whole, then with the twigs left off, then the boughs, and each time fewer, larger sprays.
## Then once more to throw its shadow: fewer sprays still, as the light comes through between their leaves.
## Each look is [corners, normals, colours, uv], for `_cut`.
func _tree(kind: String, seed_: int) -> Array:
	var k: Dictionary = KINDS[kind]
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	var limbs := []
	var tips := []
	if k.has("spire"):
		_spire(limbs, tips, k, r)
	elif k.spread > 0.0:
		_grow(limbs, tips, Vector3.ZERO, Vector3(r.randf_range(-0.06, 0.06), 1, r.randf_range(-0.06, 0.06)).normalized(), k.tall, k.girth, 3, k.spread, r)
		if k.has("weep"):
			_weep(limbs, tips, r)
	else:              # cut back to a stump or a stool, with a head of straight rods
		if k.girth > 0.0:
			limbs.append([Vector3.ZERO, Vector3(0.1, k.tall * 0.8, 0), k.girth, k.girth * 0.85, 3])
			limbs.append([Vector3(0.1, k.tall * 0.8, 0), Vector3(0.1, k.tall, 0), k.girth * 1.35, k.girth, 3])
		for i in 24:
			var a := r.randf() * TAU
			var out := Vector3(cos(a), 0, sin(a))
			var foot := Vector3(0, k.tall * 0.95, 0) + out * maxf(k.girth, 0.22) * r.randf_range(0.3, 1.0)
			var tip := foot + (out * r.randf_range(0.1, 0.75) + Vector3.UP).normalized() * r.randf_range(1.6, 3.0)
			limbs.append([foot, tip, 0.028, 0.008, 1])
			for t: float in [0.45, 0.7, 0.95]:
				tips.append(foot.lerp(tip, t))
	var mid := Vector3.ZERO
	for t: Vector3 in tips:
		mid += t / tips.size()
	var made := []
	for look in 4:
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		var uv := PackedVector2Array()
		for l: Array in limbs:
			if l[4] >= (0 if look == 0 and k.sprays < 5 else [1, 2, 3, 2][look]) or (k.spread == 0.0 and look == 0):
				_limb(v, n, c, l[0], l[1], l[2] * (1.25 if l[0] == Vector3.ZERO and l[4] == 3 else 1.0), l[3], [[3, 3, 4, 8], [3, 3, 3, 5], [3, 3, 3, 3], [3, 3, 3, 5]][look][l[4]], k.bark.darkened(0.06 * (3 - l[4])))
		for i in tips.size():
			var each: int = [k.sprays, 3 if k.sprays > 4 else 1, int(i % (2 if k.sprays > 4 else 3) == 0), 3 if k.sprays > 4 else 1][look]
			for s in each:
				var at: Vector3 = tips[i] + Vector3(r.randf_range(-1, 1), r.randf_range(-0.8, 0.8), r.randf_range(-1, 1)) * [0.62, 0.5, 0.35, 0.6][look] * (0.25 if k.has("weep") else 1.0)
				var tone: Color = k.leaf[0].lerp(k.leaf[1], r.randf() if kind not in ["thorn", "apple"] else float(r.randf() < 0.45))
				var white := kind in ["thorn", "apple"] and tone.b > 0.7
				_leaf(v, n, c, at, at - mid + Vector3(0, 0.5, 0), k.size * [r.randf_range(0.8, 1.2), 1.6, 3.9, 1.25][look], r, _due(kind, white, tone.darkened(clampf((mid.y - at.y) * 0.05, 0.0, 0.25) + r.randf() * 0.1), fposmod(at.x * 7.31 + at.z * 3.17 + at.y * 5.3, 1.0)), k.get("slim", 1.0), uv if look != 2 else null)
		made.append([v, n, c, uv])
	return made

func _hedge_mesh() -> Array:
	var made := []
	for look in 3:
		var r := RandomNumberGenerator.new()
		r.seed = 77
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		var uv := PackedVector2Array()
		var core := [Color(0.22, 0.29, 0.12), Color(0.26, 0.35, 0.14), Color(0.33, 0.45, 0.17)][look] as Color
		core.a = 0.485
		var ring := [Vector2(-0.38, 0), Vector2(-0.5, 0.7), Vector2(-0.3, 1.35), Vector2(0.3, 1.4), Vector2(0.5, 0.7), Vector2(0.38, 0)]
		for i in ring.size() - 1:
			var a: Vector2 = ring[i]
			var b: Vector2 = ring[i + 1]
			var out := Vector3(0, absf(b.x - a.x) + 0.2, (a.x + b.x) * 0.5).normalized()
			for q in [Vector3(-1.1, a.y, a.x), Vector3(1.1, a.y, a.x), Vector3(1.1, b.y, b.x), Vector3(-1.1, a.y, a.x), Vector3(1.1, b.y, b.x), Vector3(-1.1, b.y, b.x)]:
				v.append(q)
				n.append(out)
				c.append(core)
		for x in [-1.1, 1.1]:
			for q in [Vector3(x, 0, -0.38), Vector3(x, 0.7, -0.5), Vector3(x, 1.4, 0), Vector3(x, 0, -0.38), Vector3(x, 1.4, 0), Vector3(x, 0.7, 0.5), Vector3(x, 0, -0.38), Vector3(x, 0.7, 0.5), Vector3(x, 0, 0.38)]:
				v.append(q)
				n.append(Vector3(signf(x), 0.8, 0).normalized())
				c.append(core)
			for i in [34, 9, 0][look]:
				_leaf(v, n, c, Vector3(x * 1.04, r.randf_range(0.1, 1.35), r.randf_range(-0.45, 0.45)), Vector3(x, 0.4, 0), [0.17, 0.24, 0.4][look], r, _due("hedge", false, Color(0.36, 0.5, 0.18).darkened(r.randf() * 0.2), i / 34.0), 1.0, uv if look != 2 else null)
		for i in [120, 52, 5][look]:
			var a := r.randf_range(-0.2, PI + 0.2)
			var out := Vector3(0, sin(a), cos(a))
			var at := Vector3(r.randf_range(-1.15, 1.15), 0.72 + out.y * 0.72, out.z * 0.52)
			if r.randf() < 0.3:
				at.y *= r.randf()
			var tone := Color(0.4, 0.55, 0.19).lerp(Color(0.29, 0.42, 0.15), r.randf())
			if r.randf() < 0.16:
				tone = Color(0.92, 0.91, 0.83)
			_leaf(v, n, c, at, out + Vector3(0, 0.3, 0), [r.randf_range(0.1, 0.19), 0.24, 0.45][look] * (0.55 if tone.b > 0.8 else 1.0), r, _due("hedge", tone.b > 0.8, tone, fmod(i * 0.618, 1.0)), 1.0, uv if look != 2 else null)
		made.append(_cut(v, n, c, uv))
	made.append(made[2])          # the shadow is that of the solid middle
	return made

func _gate() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	for x in [-1.75, 1.75]:
		_bar(v, n, c, Vector3(x, -0.4, 0), Vector3(x, 1.45, 0), 0.11)
	var swing := Vector3(0.35, 0, 0.94)        # stands open
	for y in [0.3, 0.55, 0.8, 1.05, 1.25]:
		_bar(v, n, c, Vector3(-1.75, y, 0), Vector3(-1.75, y, 0) + swing * 3.1, 0.035)
	_bar(v, n, c, Vector3(-1.75, 0.3, 0) + swing * 3.0, Vector3(-1.75, 1.3, 0) + swing * 3.0, 0.045)
	_bar(v, n, c, Vector3(-1.75, 0.3, 0) + swing * 0.1, Vector3(-1.75, 1.25, 0) + swing * 3.0, 0.035)
	return Shape.surface(v, n, c)

func _stile() -> ArrayMesh:
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	for x in [-0.95, 0.95]:
		_bar(v, n, c, Vector3(x, -0.3, 0), Vector3(x, 1.25, 0), 0.09)
	for y in [0.4, 0.72]:
		_bar(v, n, c, Vector3(-0.95, y, 0), Vector3(0.95, y, 0), 0.05)
	for x in [-0.12, 0.0, 0.12]:
		_bar(v, n, c, Vector3(x, 0.36, -0.6), Vector3(x, 0.36, 0.6), 0.07)
	for z in [-0.45, 0.45]:
		_bar(v, n, c, Vector3(0, -0.3, z), Vector3(0, 0.36, z), 0.09)
	return Shape.surface(v, n, c)

## Planted in patches, so whatever is behind you or far off need not be drawn.
func _scatter(mesh: Mesh, xf: Array, cols: Array, m: Material, size: float, from := 0.0, to := 0.0, shade := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, box := AABB()) -> void:
	var patches := {}
	for i in xf.size():
		var key := Vector2i(floori(xf[i].origin.x / size), floori(xf[i].origin.z / size))
		if not patches.has(key):
			patches[key] = []
		patches[key].append(i)
	for key: Vector2i in patches:
		var mid := Vector3((key.x + 0.5) * size, xf[patches[key][0]].origin.y, (key.y + 0.5) * size)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = mesh
		mm.instance_count = patches[key].size()
		for k in patches[key].size():
			var i: int = patches[key][k]
			mm.set_instance_transform(k, Transform3D(xf[i].basis, xf[i].origin - mid))
			mm.set_instance_color(k, cols[i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = m
		mi.position = mid
		mi.visibility_range_begin = from
		mi.visibility_range_end = to
		mi.cast_shadow = shade
		if box.size != Vector3.ZERO:
			var all := Transform3D(xf[patches[key][0]].basis, xf[patches[key][0]].origin - mid) * box
			for i: int in patches[key]:
				all = all.merge(Transform3D(xf[i].basis, xf[i].origin - mid) * box)
			mi.custom_aabb = all
		add_child(mi)

## Fine, middling and plain versions, each taking over from the last. A fourth throws the shadows for all.
## All in the same squares, seen as the same box, or they would change over at different moments and leave holes.
func _by_distance(looks: Array, xf: Array, cols: Array, m: Material, plain: Material, near: float, far: float) -> void:
	var box: AABB = looks[0].get_aabb().merge(looks[1].get_aabb()).merge(looks[2].get_aabb())
	_scatter(looks[0], xf, cols, m, 50.0, 0.0, near, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, box)
	_scatter(looks[1], xf, cols, m, 50.0, near, far, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, box)
	_scatter(looks[2], xf, cols, plain, 50.0, far, 0.0, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, box)
	_scatter(looks[3], xf, cols, plain if looks[3] == looks[2] else m, 50.0, 0.0, 80.0, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)

func _paint(shader: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/%s.gdshader" % shader)
	m.set_shader_parameter("season", season)
	_painted.append(m)
	return m

func _growth() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 12
	var bark := _paint("tree")
	var leafy := _leafy()
	var still := plain()
	var made := {}
	for t: Array in trees:
		if not made.has(t[0]):
			made[t[0]] = [[], []]
		made[t[0]][0].append(Transform3D(Basis(Vector3.UP, t[3]).scaled(Vector3(1, r.randf_range(0.9, 1.12), 1) * t[2]), t[1]))
		made[t[0]][1].append(Color.WHITE.darkened(r.randf() * 0.18))
	for kind: String in made:
		var looks: Array = _once(kind, _tree.bind(kind, kind.hash() % 1000)).map(func(a: Array) -> ArrayMesh: return _cut(a[0], a[1], a[2], a[3]))
		_by_distance(looks, made[kind][0], made[kind][1], leafy, bark, 90.0 if kind == "great" else 40.0, 115.0)
	var white := []
	white.resize(hedges.size())
	white.fill(Color.WHITE)
	_by_distance(_hedge_mesh(), hedges, white, leafy, bark, 38.0, 90.0)
	_scatter(_gate(), gates, white, still, 100.0, 0.0, 220.0, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	_scatter(_stile(), stiles, white, still, 100.0, 0.0, 160.0, GeometryInstance3D.SHADOW_CASTING_SETTING_ON)
	var grey := []
	for s in stones:
		grey.append(Color(0.52, 0.5, 0.44).darkened(r.randf() * 0.3))
	_scatter(Shape.blob(0.2, 1), stones, grey, still, 50.0, 0.0, 130.0)
	_grass = _paint("grass")
	for k in SOWN.size():
		var s: Array = SOWN[k]
		tufts.append([_clump(s[0], s[1], s[2], s[3], s[4], s[5], k + 3), _clump(s[6], 1, s[2] * 2.6, s[3] * 1.7, 0, 0, k + 30)])
	if not beyond:
		_great_jam(still)

## What stops the river over the hill: from the gate a dark mark across the pale water, and too far off to tell.
func _great_jam(m: Material) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	for i in 260:
		var u := r.randf_range(-1.0, 1.0)
		var z := r.randfn(0.0, 0.42)
		var tall := 6.5 * exp(-z * z * 2.5) * (1.0 - 0.45 * u * u) * r.randf()
		var at := Vector3(far_cx(FAR_JAM) + u * 32.0, 6.4 + tall, FAR_JAM + z * 13.0)
		var way_ := Vector3(r.randf_range(-1, 1), r.randf_range(-0.28, 0.28), r.randf_range(-1, 1)).normalized() * r.randf_range(3.0, 8.0)
		_limb(v, n, c, at - way_, at + way_, r.randf_range(0.3, 0.8), 0.2, 5, Color(0.2, 0.16, 0.13).lerp(Color(0.33, 0.28, 0.23), r.randf()))
	var i := MeshInstance3D.new()
	i.mesh = Shape.surface(v, n, c)
	i.material_override = m
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)

# ---- grass, sown around you as you go ----

## blades, joints, breadth, spread, heads, what sort of head; and blades in the plain version.
const SOWN := [
	[22, 1, 0.0105, 0.36, 0, 0, 7],     # 0 turf
	[13, 2, 0.015, 0.4, 2, 1, 7],      # 1 hay
	[12, 3, 0.012, 0.17, 2, 1, 6],    # 2 reed and rush
	[8, 2, 0.016, 0.17, 0, 0, 4],      # 3 young corn
	[3, 2, 0.011, 0.16, 5, 2, 1],     # 4 flowers
	[15, 2, 0.02, 0.24, 0, 0, 6],     # 5 dock, nettle and fern
]
var tufts := []
var _grass: ShaderMaterial
var _patches := {}           # square -> {level, nodes, task, box}
var _here := Vector2(INF, INF)
var _behind := false         # more squares to sow than hands to sow them

func _process(dt: float) -> void:
	_looked += dt
	if _looked > 0.4:
		_looked = 0.0
		_come_back()
	var cam := get_viewport().get_camera_3d()
	if tufts.is_empty() or cam == null:
		return
	var p := Vector2(cam.global_position.x, cam.global_position.z)
	var jump := p.distance_to(_here) > 40.0
	if jump or _behind or p.distance_to(_here) > 4.0:
		_here = p
		_tend(p, 1000 if jump else 3)
	for key: Vector2i in _patches:
		var e: Dictionary = _patches[key]
		if e.task >= 0 and (jump or WorkerThreadPool.is_task_completed(e.task)):
			WorkerThreadPool.wait_for_task_completion(e.task)
			e.task = -1
			_plant(key, e)
			if not jump:
				break           # one square a frame, so nobody feels it

func _exit_tree() -> void:
	for e: Dictionary in _patches.values():
		if e.task >= 0:
			WorkerThreadPool.wait_for_task_completion(e.task)

func _tend(p: Vector2, hands: int) -> void:
	_behind = false
	for e: Dictionary in _patches.values():
		hands -= int(e.task >= 0)
	var reach := ceili(FAR / PATCH)
	var home := Vector2i((p / PATCH).floor())
	for key: Vector2i in _patches.keys():
		if p.distance_to((Vector2(key) + Vector2(0.5, 0.5)) * PATCH) > FAR + PATCH and _patches[key].task < 0:
			for n: Node in _patches[key].nodes:
				n.queue_free()
			_patches.erase(key)
	for j in range(-reach, reach + 1):
		for i in range(-reach, reach + 1):
			var key := home + Vector2i(i, j)
			var far := p.distance_to((Vector2(key) + Vector2(0.5, 0.5)) * PATCH)
			if far > FAR:
				continue
			var e: Dictionary = _patches.get_or_add(key, {level = -1, nodes = [], task = -1, box = [], stale = false})
			var level := 0 if far < NEAR or (e.level == 0 and far < NEAR + 6.0) else 1
			if (e.level != level or e.stale) and e.task < 0 and hands <= 0:
				_behind = true
			elif (e.level != level or e.stale) and e.task < 0:
				hands -= 1
				e.level = level
				e.stale = false
				e.box = []
				e.task = WorkerThreadPool.add_task(_sow.bind(key, level, e.box, eased.parched, eased.drowned))

func _plant(key: Vector2i, e: Dictionary) -> void:
	for n: Node in e.nodes:
		n.queue_free()
	e.nodes = []
	for k in tufts.size():
		var b: PackedFloat32Array = e.box[k]
		if b.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = tufts[k][e.level]
		mm.instance_count = b.size() / 16
		mm.buffer = b
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = _grass
		mi.position = Vector3(key.x * PATCH, 0, key.y * PATCH)
		mi.custom_aabb = e.box[-1]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		e.nodes.append(mi)

const SORT := [1.0, 0.8, 0.4, 0.6, 0.3, 1.0]      # what grass.gdshader is told of each of SOWN, in the alpha of its colour
const RUST := Color(0.62, 0.42, 0.23)
const STRAW := Color(0.8, 0.71, 0.44)
const OLIVE := Color(0.5, 0.55, 0.23)
const GREEN := Color(0.4, 0.58, 0.2)

## Runs on another thread: only reads the baked ground, and leaves its answer in `box`.
func _sow(key: Vector2i, level: int, box: Array, parched: float, drowned: float) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = hash(key)
	var made: Array[PackedFloat32Array] = []
	for k in SOWN.size():
		made.append(PackedFloat32Array())
	var lo := INF
	var hi := -INF
	for i in (1000 if level == 0 else 420):
		var ox := r.randf() * PATCH
		var oz := r.randf() * PATCH
		var luck := r.randf()
		var tall := r.randf()
		var hue := r.randf()
		var turn := r.randf() * TAU
		var x := key.x * PATCH + ox
		var z := key.y * PATCH + oz
		if x < X0 or z < Z0 or x > X0 + W - 2 or z > Z0 + D - 2:
			continue
		var c := _cell(x, z)
		if way[c] > 70:
			continue
		var land_ := cover[c]
		var mid := cx(z)
		var d := absf(x - mid)
		var y := height(x, z)
		var n := noise.get_noise_2d(x * 1.7 - 40.0, z * 1.7)
		var trodden := _trodden(x, z)
		var back: float = (parched if z > _site else drowned) * (mend[c * 4 + 3] / 255.0)
		var under := Color(tint[c * 3] / 255.0, tint[c * 3 + 1] / 255.0, tint[c * 3 + 2] / 255.0)
		under = under.lerp(Color(mend[c * 4] / 255.0, mend[c * 4 + 1] / 255.0, mend[c * 4 + 2] / 255.0), back)
		var g := under * (1.2 + hue * 0.3)
		var kind := 0
		var opens := 0.0
		var size := 0.09 + tall * 0.15
		var wet: bool = d < 15.0 + extra and y - fall(z) < 0.12 - 0.02 * (d - extra)
		if d < 5.5 + extra or (d < 9.0 + extra and y - fall(z) < -0.72) or (land_ in [MEADOW, DRY] and y - fall(z) < -0.4):
			continue
		if (wet and d < 14.0 + extra and n > -0.32 and not trodden) or (land_ in [BOG, WITHY] and luck < 0.42 * (1.0 - back * 0.85)):
			if absf(z - _site) < 4.0 and d < 9.0 + extra:
				continue
			kind = 2
			size = (0.75 + tall * 0.95) * (0.62 if land_ == BOG else 1.0)
			g = OLIVE.lerp(RUST, smoothstep(0.08, 0.4, n + hue * 0.2)) if n > -0.05 else OLIVE.lerp(GREEN, 0.8)
			g = g.lerp(STRAW, hue * hue * hue * 0.7) * 1.15
		else:
			match land_:
				PASTURE, YARD:
					if luck > 0.86 and land_ == PASTURE and not trodden:
						kind = 5 if n > 0.2 else (4 if luck > 0.95 else 1)
						size = {4: 0.17, 5: 0.3 + tall * 0.25, 1: 0.35}[kind]
				MEADOW:
					kind = 4 if luck > 0.86 else 1
					size = 0.42 + tall * 0.36
				DRY:
					if luck < 0.45 * (1.0 - back):
						continue
					kind = 4 if luck > 1.0 - back * 0.08 else (1 if luck > 0.8 - back * 0.7 else 0)
					size = lerpf(0.1, 0.38, back) + tall * lerpf(0.18, 0.34, back)
				BOG:
					if hue < back:
						kind = 1
						size = 0.2 + tall * 0.28
				BARLEY, WHEAT:
					var ring := 0.5                    # sown in rows along the lands
					z = roundf(z / ring) * ring + (hue - 0.5) * 0.12
					oz = z - key.y * PATCH
					kind = 3
					size = (0.4 if land_ == BARLEY else 0.55) + tall * 0.14
					g *= 1.08
				FALLOW:
					if luck < 0.86:
						continue
				WOOD:
					if luck < 0.35:
						continue
					kind = 4 if n > 0.02 and luck > 0.55 else (5 if luck > 0.62 else 0)
					size = 0.24 + tall * 0.2
		if kind == 5:
			g = Color(0.42, 0.57, 0.22).lerp(Color(0.54, 0.66, 0.28), hue)
		elif kind == 4:            # bluebells in the woods, cowslips and daisies in the grass
			g = Color(0.5, 0.5, 0.86) if land_ == WOOD else [Color(0.98, 0.84, 0.25), Color(0.97, 0.95, 0.88)][int(hue * 2.0) % 2]
			opens = 0.1 + tall * (0.12 if land_ == WOOD else 0.2)
			if opens > 0.2 and land_ == MEADOW:      # with the hay come sorrel, knapweed and ragged robin
				g = [Color(0.72, 0.36, 0.24), Color(0.98, 0.84, 0.25), Color(0.7, 0.42, 0.66), Color(0.97, 0.95, 0.88)][int(hue * 4.0) % 4]
			if level == 1:
				kind = 0
				g = g.lerp(under, 0.45)
		var broad := 0.95 if kind != 2 else size * 0.75
		var sort: float = opens if kind == 4 else (0.7 if land_ == DRY and z > _site else SORT[kind])
		var u := cos(turn) * broad
		var v := sin(turn) * broad
		made[kind].append_array([u, 0.0, v, ox, 0.0, size, 0.0, y - 0.03, -v, 0.0, u, oz, g.r, g.g, g.b, sort])
		lo = minf(lo, y)
		hi = maxf(hi, y)
	box.append_array(made)
	box.append(AABB(Vector3(-0.5, lo - 0.2, -0.5), Vector3(PATCH + 1.0, hi - lo + 2.6, PATCH + 1.0)))
