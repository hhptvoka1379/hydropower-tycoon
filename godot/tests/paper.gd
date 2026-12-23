extends SceneTree
## Checks the map in your hands: its shape, how much you uncover, and the ink that comes later.
## Run: godot --headless --path godot -s res://tests/paper.gd

const Paper := preload("res://scripts/paper.gd")
const Land := preload("res://scripts/land.gd")
const Tale := preload("res://logic/tale.gd")
var bad := 0

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1

func _page(layout: Dictionary, valley: String) -> Node3D:
	var p: Node3D = Paper.new()
	root.add_child(p)
	p.setup(layout, valley)
	return p

## Metres of ground seen along a line going east from a place, as the shader would show it.
func _sight(p: Node3D, at: Vector2) -> float:
	var d := 0.0
	while d < 600.0:
		var c := Vector2i(p.uv(Vector3(at.x + d, 0, at.y)) * Vector2(p.seen.get_size()))
		if c.x >= p.seen.get_width() or p.seen.get_pixel(c.x, c.y).r < 0.47:
			break
		d += 2.0
	return d

func _inked(p: Node3D) -> int:
	var n := 0
	for b in p.pen.get_data():
		n += 1 if b > 128 else 0
	return n

func _hold(p: Node3D, seconds: float) -> void:
	for i in int(seconds * 30.0):
		p.step(1.0 / 30.0, "map")

func _initialize() -> void:
	Tale.now = Tale.new()
	var L: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://layout.json"))
	var p := _page(L, "layout")
	check("the page has the valley's shape", absf(p.size.x / p.size.y - L.map.w / L.map.h) < 0.001 and p.size.y <= 0.661)
	check("and the hands go to its edges", absf(p.grip() - p.size.x * 0.5) < 0.02)
	var narrow := L.duplicate(true)
	narrow.map = {x0 = -236, z0 = -470, w = 450, h = 900}
	var q := _page(narrow, "drawn")
	check("a tall drawing gets a tall page", absf(q.size.x / q.size.y - 0.5) < 0.001)
	var art: Image = (p.chart.material_override.get_shader_parameter("ink") as Texture2D).get_image()
	check("the made art is the same shape", absf(float(art.get_width()) / art.get_height() - L.map.w / L.map.h) < 0.002)

	p.walk(Vector3(0, 0, 100))
	var near := _sight(p, Vector2(0, 100))
	check("you uncover 45 to 60 m about you (%d)" % near, near >= 45.0 and near <= 60.0)
	p.walk(Vector3(L.lookout[0], 0, L.lookout[1]))
	var far := _sight(p, Vector2(L.lookout[0], L.lookout[1]))
	check("and far more from the lookout (%d)" % far, far > 180.0)

	_hold(p, 2.0)
	check("nothing is inked before there is word", _inked(p) == 0)
	Tale.now.tell("given", {what = "news"})
	check("news queues the road and the cross", p.kept.queue.size() == 4)
	for i in 60:
		p.step(1.0 / 30.0, "")
	check("nothing is drawn while the map is away", _inked(p) == 0)
	_hold(p, 0.7)
	var first := _inked(p)
	_hold(p, 0.7)
	check("it is drawn stroke by stroke", first > 0 and _inked(p) > first)
	_hold(p, 20.0)
	var news := _inked(p)
	check("and finished", p.kept.queue.is_empty() and news > 200)
	Tale.now.tell("given", {what = "news"})
	check("never twice", p.kept.queue.is_empty())
	Tale.now.tell("running", {jam = 1})
	_hold(p, 20.0)
	check("a running jam gets its wave", _inked(p) > news + 40)
	var all := _inked(p)
	var was: float = p.drawn()
	p.free()
	var again := _page(L, "layout")
	check("after the walk over the hill it is all still there", _inked(again) == all and again.kept.queue.is_empty() and is_equal_approx(again.drawn(), was))
	var other := _page(narrow, "far")
	check("the other valley's map is its own, and blank", other.drawn() == 0.0 and _inked(other) == 0)
	Tale.now = null
	quit(bad)
