extends SceneTree
## Pictures and numbers for timber.gd.
## Checks only:  godot --headless --path godot -s res://tests/look_timber.gd
## Pictures too: godot --path godot --windowed --resolution 1440x900 -s res://tests/look_timber.gd -- <folder> [view ...]

const Timber := preload("res://scripts/timber.gd")
const SORTS := ["oak snapped", "ash cut", "alder snapped", "willow fork", "birch cut", "oak root", "ash fork", "drift", "willow hollow", "alder cut", "birch snapped", "oak hollow"]

var main: Node3D
var stage: Node3D
var fails := 0

func check(what: String, good: bool) -> void:
	print("ok   " if good else "FAIL ", what)
	fails += int(not good)

func _initialize() -> void:
	_go.call_deferred()

func _go() -> void:
	_shape()
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	_cost()
	if DisplayServer.get_name() != "headless":
		await _pictures()
	print("failures ", fails)
	quit(fails)

## The rules treat a log as a straight capsule, so the bark has to keep near one.
func _shape() -> void:
	var least := INF
	var most := 0.0
	var same := true
	for i in 240:
		var r := 0.1 + 0.27 * (i % 10) / 9.0
		var a := Vector3(-2.0 - i % 3, 0, 0)
		var n := Timber.log_between(a, Vector3(2, 0.4, 0.7), r, i, "" if i < 120 else SORTS[i % SORTS.size()])
		var s: Array = n.mesh.surface_get_arrays(0)
		if i % 20 == 0:
			var again := Timber.log_between(a, Vector3(2, 0.4, 0.7), r, i, "" if i < 120 else SORTS[i % SORTS.size()])
			same = same and s == again.mesh.surface_get_arrays(0) and n.transform == again.transform
			again.free()
		for k in s[Mesh.ARRAY_VERTEX].size():
			var c: Color = s[Mesh.ARRAY_COLOR][k]
			if is_equal_approx(s[Mesh.ARRAY_TEX_UV2][k].x, r) and c.g < 0.99 and c.a < 0.5 and s[Mesh.ARRAY_TEX_UV][k].x <= 1.0:
				var p: Vector3 = s[Mesh.ARRAY_VERTEX][k]
				var d := Vector2(p.x, p.z).length() / r
				if s[Mesh.ARRAY_TEX_UV2][k].y - floorf(s[Mesh.ARRAY_TEX_UV2][k].y) < 0.9:      # not the earth in a root plate
					least = minf(least, d)
				most = maxf(most, d)
		n.free()
	check("bark keeps to the rules' capsule (%.2f to %.2f of r)" % [least, most], least > 0.79 and most < 1.26)
	check("the same call gives the same log", same)

func _faces(n: Node) -> int:
	var t := 0
	if n is MeshInstance3D and n.mesh:
		t = n.mesh.get_faces().size() / 3
	for c in n.get_children():
		t += _faces(c)
	return t

## Where silt and sticks would lie in the first jam: a bank of it rising upstream under the logs.
func lie(x: float, z: float) -> float:
	return maxf(main.land.height(x, z), lerpf(-1.3, -0.5, smoothstep(-0.9, -2.7, z)))

func _packing() -> Node3D:
	var r := RandomNumberGenerator.new()
	r.seed = 4
	return Timber.debris(Rect2(main.place.jam.x0 - 6.2, -3.3, 12.4, 2.9), r, lie)

func _cost() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var made := Node3D.new()
	var t := Time.get_ticks_usec()
	for i in main.place.jam.logs.size():
		var p: Dictionary = main.place.jam.logs[i]
		made.add_child(Timber.log_between(p.a, p.b, p.r, i))
	var t1 := Time.get_ticks_usec()
	var f1 := _faces(made)
	for i in 15:
		made.add_child(Timber.brush(1.0, r))
	var f2 := _faces(made)
	var t2 := Time.get_ticks_usec()
	made.add_child(_packing())
	var t3 := Time.get_ticks_usec()
	var all := _faces(made)
	print("logs      %d, %d triangles, %.0f ms" % [main.place.jam.logs.size(), f1, (t1 - t) / 1000.0])
	print("clumps    15, %d triangles" % [f2 - f1])
	print("packing   1, %d triangles, %.0f ms" % [all - f2, (t3 - t2) / 1000.0])
	print("whole jam %d triangles, %d meshes, built in %.0f ms" % [all, made.get_child_count(), (t3 - t) / 1000.0])
	check("under 150,000 triangles", all < 150000)
	check("built in under a second", t3 - t < 1000000)
	made.free()

## Each view: hour, eye, look at, field of view.
func _pictures() -> void:
	var a := OS.get_cmdline_user_args()
	if a.is_empty():
		return
	main.set_process(false)
	main.set_physics_process(false)
	main.swap("")
	main.hands.visible = false
	main.paper.visible = false
	main.rope.visible = false
	main.place.add_child(_packing())
	_line_up()
	var bed: Vector3 = Vector3(0.8, main.land.height(0.8, 4.2) + main.player.eye, 4.2)
	var views := {
		"sorts-1": [11.0, Vector3(1.0, 42.1, 4.4), Vector3(1.0, 40.3, 0.3), 52.0],
		"sorts-2": [11.0, Vector3(1.0, 42.1, 14.4), Vector3(1.0, 40.3, 10.3), 52.0],
		"ends": [11.0, Vector3(-1.9, 41.0, 1.9), Vector3(-0.6, 40.45, 0), 60.0],
		"ends-2": [11.0, Vector3(-1.9, 41.0, 11.9), Vector3(-0.6, 40.45, 10), 60.0],
		"brush": [11.0, Vector3(1.2, 41.1, 21.7), Vector3(1.2, 40.35, 20), 60.0],
		"packing": [11.0, Vector3(1.0, 41.7, 33.2), Vector3(1.0, 40.1, 30.6), 60.0],
		"jam": [11.0, bed, Vector3(0.2, -0.3, -2), 68.0],
		"near": [11.0, Vector3(1.8, 0.25, 0.4), Vector3(2.6, -0.35, -1.6), 68.0],
		"near-left": [11.0, Vector3(-2.6, 0.35, 0.6), Vector3(-3.2, -0.3, -1.6), 68.0],
		"high-water": [11.0, bed, Vector3(0.2, -0.3, -2), 68.0],      # the same with the wet line raised to 0.4
		"dawn": [6.4, bed, Vector3(0.2, -0.3, -2), 68.0],
		"bank": [9.0, Vector3(9.6, 2.2, 5.5), Vector3(0, -0.2, -2), 62.0],
	}
	for name_: String in views:
		if a.size() > 1 and name_ not in a.slice(1):
			continue
		var v: Array = views[name_]
		for lad in main.place.lads:
			lad.visible = name_ == "bank"
		Timber.wet(0.4 if name_ == "high-water" else -0.2)
		main.weather.show_hour(v[0])
		main.cam.look_at_from_position(v[1], v[2])
		main.cam.fov = v[3]
		for i in 6:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(a[0].path_join("timber-%s.jpg" % name_), 0.9)
	main.cam.look_at_from_position(bed, Vector3(0.2, -0.3, -2))
	main.weather.show_hour(11.0)
	await _speed()

func _speed() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var draws := []
	var ms := []
	for on: bool in [true, false]:
		for n: Node3D in main.place.timber.values() + main.place.brush.values().reduce(func(x: Array, y: Array) -> Array: return x + y, []) + [main.place.get_child(-1)]:
			n.visible = on
		for i in 20:
			await process_frame
		var t := Time.get_ticks_usec()
		for i in 120:
			await process_frame
		ms.append((Time.get_ticks_usec() - t) / 120000.0)
		draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	print("draws for the jam, shadows included: %d (of %d)" % [draws[0] - draws[1], draws[0]])
	print("a frame at %s: %.2f ms with the jam, %.2f ms without" % [root.size, ms[0], ms[1]])

## Every sort on a floor up in the air, out of everything's way but in the game's own light.
func _line_up() -> void:
	stage = Node3D.new()
	root.add_child(stage)
	var ground := MeshInstance3D.new()
	ground.mesh = BoxMesh.new()
	ground.mesh.size = Vector3(30, 0.2, 50)
	ground.position = Vector3(0, 39.9, 16)
	ground.material_override = main.Shape.mat(Color(0.45, 0.42, 0.33))
	stage.add_child(ground)
	for i in SORTS.size():
		var r := 0.3 if "root" in SORTS[i] or "hollow" in SORTS[i] else 0.2
		var x := (i % 6) * 0.95 - 1.2
		var z := 10.0 * (i / 6)
		stage.add_child(Timber.log_between(Vector3(x, 40.0 + r, z + 1.2), Vector3(x - 0.2, 40.0 + r * 0.95, z - 2.8), r, i + 3, SORTS[i]))
	var g := RandomNumberGenerator.new()
	g.seed = 8
	for i in 3:
		var c := Timber.brush([0.75, 1.0, 0.9][i], g)
		c.position = Vector3(i * 1.25, 40.3, 20)
		stage.add_child(c)
	var d := Timber.debris(Rect2(-1.5, 29, 5, 3), g)
	d.position.y = 40.05
	stage.add_child(d)
