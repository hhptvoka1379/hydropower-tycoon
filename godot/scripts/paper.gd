extends Node3D
## A sheet held in both hands: the broadside of keys, or the map you are drawing.

const Land := preload("res://scripts/land.gd")
const Tale := preload("res://logic/tale.gd")
const Page := preload("res://scripts/page.gd")
const WIDE := 0.84           # the map fits within this, held
const HIGH := 0.66
const CELL := 7.5            # metres of ground to a point of what you have seen
const SIGHT := 52.0          # how far about you goes onto the map
const FROM_HIGH := 230.0     # and from the lookout
const UP_THERE := 16.0       # how near the lookout's flag you must stand
const PEN := 900             # points along the long side of the sheet the later ink is drawn on
const SPEED := 90.0          # of those points a second: slow enough to watch

var sheet: MeshInstance3D
var chart: MeshInstance3D
var seen: Image
var seen_tex: ImageTexture
var layout: Dictionary
var valley := "layout"       # which valley's map this is
var size := Vector2.ZERO     # of the map held, in metres
var up := {"sheet": 0.0, "map": 0.0}
var last := Vector2i(-1, -1)
var high := false
var pen: Image
var pen_tex: ImageTexture
var page: SubViewport        # your jobs, written over it
var kept := {}               # outlives the walk over the hill: what was seen and what was inked

func setup(layout_: Dictionary, valley_ := "") -> void:
	layout = layout_
	valley = valley_ if valley_ != "" else Land.sheet.get_file().get_basename()
	if Tale.now:
		kept = Tale.now.kept.get_or_add("paper:" + valley, {})
	var map: Dictionary = layout.map
	if not kept.has("seen"):
		var long := PEN / maxf(map.w, map.h)
		kept.seen = Image.create(ceili(map.w / CELL), ceili(map.h / CELL), false, Image.FORMAT_L8)
		kept.pen = Image.create(int(map.w * long), int(map.h * long), false, Image.FORMAT_L8)
		kept.queue = []          # strokes still to be drawn, the first perhaps half done
		kept.marks = {}
		kept.along = 0.0
	seen = kept.seen
	pen = kept.pen
	seen_tex = ImageTexture.create_from_image(seen)
	pen_tex = ImageTexture.create_from_image(pen)
	var aspect := float(map.w) / float(map.h)
	var h := minf(HIGH, WIDE / aspect)
	size = Vector2(h * aspect, h)
	sheet = _page(0.5, 0.7, "sheet")
	var base := "map" if valley == "layout" else valley + "-map"
	# A map somebody drew with the tool goes over the made one.
	chart = _page(size.x, size.y, base + "-ink" if ResourceLoader.exists("res://art/%s-ink.png" % base) else base)
	chart.material_override.set_shader_parameter("seen", seen_tex)
	chart.material_override.set_shader_parameter("pen", pen_tex)
	chart.material_override.set_shader_parameter("is_map", true)
	page = Page.new(size, kept.get_or_add("jobs", {}))
	add_child(page)
	chart.material_override.set_shader_parameter("jobs", page.get_texture())
	if Tale.now:
		Tale.now.told.connect(_told)
		for e: Array in Tale.now.events:
			_told(e[0], e[1])

func _page(w: float, h: float, art: String) -> MeshInstance3D:
	var p := PlaneMesh.new()
	p.size = Vector2(w, h)
	p.orientation = PlaneMesh.FACE_Z
	p.subdivide_width = 24
	p.subdivide_depth = 24
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/paper.gdshader")
	var path := "res://art/%s.png" % art
	if ResourceLoader.exists(path):
		m.set_shader_parameter("ink", load(path))
	else:                        # no art for this valley yet: bare paper
		m.set_shader_parameter("ink", ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8)))
	m.set_shader_parameter("paper", load("res://art/paper.png"))
	m.set_shader_parameter("half_size", Vector2(w, h) * 0.5)
	var i := MeshInstance3D.new()
	i.mesh = p
	i.material_override = m
	i.visible = false
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)
	return i

## How far out from the middle of the map each hand goes.
func grip() -> float:
	return size.x * 0.5 - 0.006

## Your jobs, each with `at`, where it is in the valley. Numbers that would lie on one another stand side by side.
func jobs(all: Array) -> void:
	var taken: Array[Vector2] = []
	for j: Dictionary in all:
		var u: Vector2 = uv(Vector3(j.at.x, 0, j.at.y)).clamp(Vector2(0.045, 0.045), Vector2(0.955, 0.955))
		u = (u * 250.0).round() / 250.0
		while taken.any(func(v: Vector2) -> bool: return ((v - u) * size).length() < size.y * 0.048):
			u.x += 0.05
		taken.append(u)
		j.uv = u
	page.show_jobs(all)

func uv(p: Vector3) -> Vector2:
	return Vector2((p.x - layout.map.x0) / layout.map.w, (p.z - layout.map.z0) / layout.map.h)

## Draw in what can be seen from here.
func walk(p: Vector3) -> void:
	var u := uv(p)
	chart.material_override.set_shader_parameter("me", u)
	var c := Vector2i(u * Vector2(seen.get_size()))
	var on_top := layout.has("lookout") and Vector2(p.x - layout.lookout[0], p.z - layout.lookout[1]).length() < UP_THERE
	if c == last and on_top == high:
		return
	last = c
	high = on_top
	var far := FROM_HIGH if on_top else SIGHT
	var cell := Vector2(float(layout.map.w), float(layout.map.h)) / Vector2(seen.get_size())
	var reach := Vector2i((Vector2.ONE * far * 1.3 / cell).ceil())
	for x in range(maxi(0, c.x - reach.x), mini(seen.get_width(), c.x + reach.x + 1)):
		for y in range(maxi(0, c.y - reach.y), mini(seen.get_height(), c.y + reach.y + 1)):
			# Half inked at `far`, where the shader's ragged edge falls.
			var k := clampf((far * 1.3 - (Vector2(x - c.x, y - c.y) * cell).length()) / (far * 0.6), 0.0, 1.0)
			if k > seen.get_pixel(x, y).r:
				seen.set_pixel(x, y, Color(k, k, k))
	seen_tex.update(seen)

func drawn() -> float:
	var t := 0.0
	for x in seen.get_width():
		for y in seen.get_height():
			t += seen.get_pixel(x, y).r
	return t / (seen.get_width() * seen.get_height())

# ---- ink that comes later ----

func _told(what: String, about: Dictionary) -> void:
	var map: Dictionary = layout.map
	if what == "given" and about.get("what") == "news" and valley == "layout":
		var edge := Vector2(map.x0 + map.w - 84.0, layout.gate[1] - 58.0)
		mark("road", edge)
		mark("cross", edge)
	elif what == "running":
		var j := int(about.get("jam", 0))
		if valley == "layout" and j < layout.jams.size():
			mark("wave", Vector2(layout.jams[j][0], layout.jams[j][1]))
		elif valley != "layout" and j == 4:
			mark("wave", Vector2(layout.jam[0], layout.jam[1]))

## A small mark made with the pen, stroke by stroke, the next time the map is held. `at` is a place in the valley.
##   road: the way from the end of the road to `at`     cross: a cross there     wave: water running by the jam there
func mark(name_: String, at: Vector2) -> void:
	var key := "%s %d %d" % [name_, roundi(at.x), roundi(at.y)]
	if kept.marks.has(key):
		return
	kept.marks[key] = true
	var r := RandomNumberGenerator.new()
	r.seed = key.hash()
	match name_:
		"cross":
			_stroke([at + Vector2(-24, -21), at + Vector2(2, -1), at + Vector2(23, 24)], 8.0, r)
			_stroke([at + Vector2(21, -25), at + Vector2(-3, 2), at + Vector2(-21, 23)], 8.0, r)
		"road":
			var way := [Vector2(layout.gate[0], layout.gate[1])]
			for l: Dictionary in layout.lines:
				if l.kind == "road":
					way = l.points.map(func(q: Array) -> Vector2: return Vector2(q[0], q[1]))
			var from: Vector2 = way[-1]
			var d := at - from
			var side := d.orthogonal().normalized()
			way.append_array([from + d * 0.3 + side * 8.0, from + d * 0.55 - side * 5.0, at - d.normalized() * 22.0])
			for s in [-4.0, 4.0]:
				_stroke(way.map(func(q: Vector2) -> Vector2: return q + side * s), 2.4, r)
		"wave":
			var o := at + Vector2(float(layout.stream.bank_half) + 18.0, -6.0)
			for row in 2:
				var q := []
				for i in 13:
					q.append(o + Vector2(i * 3.6 + row * 7.0, row * 16.0 - sin(i * PI / 3.0) * 6.0))
				_stroke(q, 4.2, r)

## Metres in, the pen's own points out, a little unsteady.
func _stroke(points: Array, wide: float, r: RandomNumberGenerator) -> void:
	var map: Dictionary = layout.map
	var k := Vector2(pen.get_size()) / Vector2(float(map.w), float(map.h))
	var out := PackedVector2Array()
	for i in points.size() - 1:
		var a: Vector2 = (points[i] - Vector2(map.x0, map.z0)) * k
		var b: Vector2 = (points[i + 1] - Vector2(map.x0, map.z0)) * k
		var n := maxi(1, int(a.distance_to(b) / 6.0))
		for j in n:
			out.append(a.lerp(b, float(j) / n) + Vector2(r.randf_range(-0.8, 0.8), r.randf_range(-0.8, 0.8)))
		if i == points.size() - 2:
			out.append(b)
	kept.queue.append([out, wide * k.x])

## Draw on for this long.
func _ink(dt: float) -> void:
	if kept.queue.is_empty():
		return
	var line: PackedVector2Array = kept.queue[0][0]
	var wide: float = kept.queue[0][1]
	var from: float = kept.along
	var to := from + SPEED * dt
	var gone := 0.0
	var total := 0.0
	for i in line.size() - 1:
		total += line[i].distance_to(line[i + 1])
	for i in line.size() - 1:
		var long := line[i].distance_to(line[i + 1])
		var t := maxf(0.0, from - gone)
		while t <= minf(long, to - gone):
			# The nib presses in the middle of a stroke and lifts at the ends.
			_dot(line[i].lerp(line[i + 1], t / maxf(long, 0.001)), wide * 0.5 * (0.65 + 0.45 * sin(PI * clampf((gone + t) / total, 0.0, 1.0))))
			t += 0.5
		gone += long
	kept.along = to
	if to >= total:
		kept.queue.pop_front()
		kept.along = -SPEED * 0.15      # lifting to the next
	pen_tex.update(pen)

func _dot(p: Vector2, r: float) -> void:
	for x in range(int(p.x - r), int(p.x + r) + 2):
		for y in range(int(p.y - r), int(p.y + r) + 2):
			if x < 0 or y < 0 or x >= pen.get_width() or y >= pen.get_height():
				continue
			var k := clampf(r + 0.5 - Vector2(x, y).distance_to(p), 0.0, 1.0)
			if k > pen.get_pixel(x, y).r:
				pen.set_pixel(x, y, Color(k, k, k))

func step(dt: float, which: String) -> void:
	for k in up:
		up[k] = move_toward(up[k], 1.0 if which == k else 0.0, dt * 4.0)
		var page := sheet if k == "sheet" else chart
		var t := ease(up[k], 0.4)
		page.visible = up[k] > 0.01
		page.position = Vector3(0, lerpf(-0.9, 0.0 if k == "sheet" else -0.03, t), -0.62 if k == "sheet" else -0.66)
		page.rotation.x = lerpf(-1.2, -0.12 if k == "sheet" else -0.3, t)
		page.material_override.set_shader_parameter("open", t)
	if up.map >= 1.0:
		_ink(dt)
		page.write(dt)
