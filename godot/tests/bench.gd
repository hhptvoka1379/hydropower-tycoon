extends SceneTree
## Walks a set route and prints how fast the scene draws, so one change can be compared with the next.
## Run: godot --path godot --windowed --resolution 3420x2082 -s res://tests/bench.gd
## After "--": --hour 6.3 fixes the hour (otherwise the walk runs from 5:00 to 20:00); --frames 1500 sets the length;
## --slow lists the ten slowest frames and where they fell; --size 1920x1200 draws at another size;
## --things does what a player does one at a time (sheet, map, pouch, shout, picture...) and prints the worst frame of each.
## --off shade,water,plants,smooth leaves those out, to see what each costs (for the mist, compare --hour 6 with --hour 12); --scale 1 forces the drawing scale.
## --off grass leaves out only the grass; --day 7 fixes the day (1 raw spring, 7 hay time).
## --meadow runs (7 m/s at 60 a second) through tall hay and corn instead, the dearest place for grass.
## --wait 5 stands still that many seconds first, so what is left over from starting up is not counted.
## The route is stepped by frame, not by the clock, so every run draws the same pictures.

const ROUTE := [Vector2(9.6, 8.5), Vector2(10.5, -4), Vector2(9.0, -20), Vector2(14, -6), Vector2(20, 11), Vector2(9.5, 14),
	Vector2(6.0, 9.0), Vector2(0.8, 4.2), Vector2(0.5, 14), Vector2(4.4, 21), Vector2(11, 30), Vector2(26, 4), Vector2(24, -12)]
const MEADOW := [Vector2(-20, 100), Vector2(-50, 112), Vector2(-80, 100), Vector2(-150, 75), Vector2(-110, 60), Vector2(-60, 92), Vector2(-14, 120), Vector2(-30, 160)]      # tall hay, corn, a wet bank
const LOOK := [Vector2(0, -3), Vector2(0, -24), Vector2(4, -40), Vector2(18, 13), Vector2(47, -33), Vector2(0, -3),
	Vector2(0, -2), Vector2(0, -2), Vector2(-9, 35), Vector2(-9, 35), Vector2(0, 0), Vector2(30, -15), Vector2(0, 0)]

func _initialize() -> void:
	_go.call_deferred()

func _arg(name_: String, other: float) -> float:
	var a := OS.get_cmdline_user_args()
	return float(a[a.find(name_) + 1]) if name_ in a else other

func _go() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var a := OS.get_cmdline_user_args()
	var want: PackedStringArray = (a[a.find("--size") + 1] if "--size" in a else "3420x2082").split("x")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(int(want[0]), int(want[1]))
	var t0 := Time.get_ticks_msec()
	var m: Node3D = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.mode = ""
	if "--day" in a:
		m.tale.day = int(_arg("--day", 1))
	m.set_physics_process(false)
	_leave_out(m, (a[a.find("--off") + 1] if "--off" in a else "").split(",", false))
	if "--scale" in a:
		root.scaling_3d_scale = _arg("--scale", 1.0)
	var view := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	await process_frame
	await process_frame
	print("first picture after %d ms" % (Time.get_ticks_msec() - t0))
	var idle := 0.0
	var t1 := Time.get_ticks_msec()
	var before := Time.get_ticks_usec()
	while Time.get_ticks_msec() - t1 < _arg("--wait", 0.0) * 1000.0:
		await process_frame
		idle = maxf(idle, (Time.get_ticks_usec() - before) / 1000.0)
		before = Time.get_ticks_usec()
	if idle > 0.0:
		print("while waiting, worst %.0f ms" % idle)
	if "--things" in a:
		await _things(m)
		quit()
		return
	var frames := int(_arg("--frames", 1500))
	var fixed := _arg("--hour", -1.0)
	var ms := PackedFloat32Array()
	var gpu := PackedFloat32Array()
	var sower: Node = m.land.get("grass") if m.land.get("grass") else m.land      # whose _process tends the grass
	sower.set_process(false)
	var tended := PackedFloat32Array()
	var tris := 0.0
	var calls := 0.0
	var most_tris := 0.0
	var most_calls := 0.0
	var last := Time.get_ticks_usec()
	for f in frames:
		var route: Array = MEADOW if "--meadow" in a else ROUTE
		var s := float(f) / frames * (route.size() - 1)
		var i := int(s)
		var t := s - i
		var p: Vector2 = route[i].lerp(route[i + 1], t)
		var l: Vector2 = p + (route[i + 1] - route[i]).lerp(route[mini(i + 2, route.size() - 1)] - route[mini(i + 1, route.size() - 2)], t) if "--meadow" in a else LOOK[i].lerp(LOOK[i + 1], smoothstep(0.0, 1.0, t))
		m.pos = Vector3(p.x, m.land.height(p.x, p.y), p.y)
		m.yaw = atan2(p.x - l.x, p.y - l.y)
		m.pitch = -0.08
		m.hour = fixed if fixed >= 0.0 else 5.0 + 15.0 * f / frames
		var t2 := Time.get_ticks_usec()
		sower._process(1.0 / 60.0)
		tended.append((Time.get_ticks_usec() - t2) / 1000.0)
		await process_frame
		var now := Time.get_ticks_usec()
		ms.append((now - last) / 1000.0)
		last = now
		gpu.append(RenderingServer.viewport_get_measured_render_time_gpu(view))
		var n := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		var c := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		tris += n
		calls += c
		most_tris = maxf(most_tris, n)
		most_calls = maxf(most_calls, c)
	var sum := func(a: PackedFloat32Array) -> float:
		var q := 0.0
		for v in a: q += v
		return q
	var order := Array(ms)
	order.sort()
	var tail: Array = order.slice(int(frames * 0.99))
	var g := Array(gpu)
	g.sort()
	var size := DisplayServer.window_get_size()
	print("%s, %s, %d by %d, scale %.2f" % [RenderingServer.get_current_rendering_method(), RenderingServer.get_video_adapter_name(), size.x, size.y, root.scaling_3d_scale])
	print("average %.2f ms (%.0f a second), middle %.2f ms, slowest 1%% %.2f ms, worst %.1f ms" % [sum.call(ms) / frames, frames * 1000.0 / sum.call(ms), order[frames / 2], tail.reduce(func(a: float, b: float) -> float: return a + b) / tail.size(), order[-1]])
	print("graphics card average %.2f ms, middle %.2f ms, slowest 1%% from %.2f ms" % [sum.call(gpu) / frames, g[frames / 2], g[int(frames * 0.99)]])
	print("tending the grass, on the processor: average %.3f ms, worst %.2f ms" % [sum.call(tended) / frames, Array(tended).max()])
	print("triangles %d thousand (most %d), draw calls %d (most %d)" % [tris / frames / 1000.0, most_tris / 1000.0, calls / frames, most_calls])
	if "--slow" in OS.get_cmdline_user_args():
		var ix := range(frames)
		ix.sort_custom(func(a: int, b: int) -> bool: return ms[a] > ms[b])
		for k: int in ix.slice(0, 10):
			print("  frame %d: %.1f ms, graphics card %.1f ms" % [k, ms[k], gpu[k]])
	quit()

func _leave_out(m: Node3D, what: PackedStringArray) -> void:
	for w in what:
		match w:
			"shade": m.weather.sun.shadow_enabled = false
			"water":
				m.land.pool.visible = false
				m.land.low.visible = false
			"plants":
				for n in m.land.find_children("*", "MultiMeshInstance3D", true, false):
					n.visible = false
			"grass":
				if m.land.get("grass"):
					m.land.grass.visible = false
				else:
					m.land.tufts = []
			"ring0", "ring1", "ring2":           # one ring of the grass, the nearest first
				for n: Node3D in m.land.grass._rings[int(w)][2]:
					n.visible = false
			"smooth": root.msaa_3d = Viewport.MSAA_DISABLED

## One at a time, the things that show something for the first time, and what the worst frame of each cost.
func _things(m: Node3D) -> void:
	m.mode = "sheet"
	m.swap("sheet")
	for i in 60:
		await process_frame
	var todo := {
		"nothing": func() -> void: pass,
		"a jump": func() -> void: m.pos = Vector3(-80, m.land.height(-80, 100), 100),      # as \\go does, into tall hay
		"and back": func() -> void: m.pos = Vector3(9.6, m.land.height(9.6, 8.5), 8.5),
		"sheet": func() -> void: m.swap("sheet"), "map": func() -> void: m.swap("map"), "pouch": func() -> void: m.swap("pockets"),
		"wheel": func() -> void: m.swap("wheel"), "hands free": func() -> void: m.swap("wheel"),
		"someone speaks": func() -> void: m.place.tomas.say("No water, no hay. But loose it all at once and you’ll drown my meadow instead."),
		"satchel": func() -> void:
			m.pockets.satchel = true
			m.swap("pockets"),
		"put away": func() -> void: m.swap("pockets"),
		"a groan": func() -> void: m._groan("great"),
		"bell": func() -> void: m._toll(1),
		"dusk": func() -> void: m.hour = 19.6,
		"log out": func() -> void: m._follow(m.place.take(m.place.jam.logs[0].id)),
		"another": func() -> void: m._follow(m.place.take(m.place.jam.logs[0].id)),
		"turn round": func() -> void: m.yaw += PI,
		"picture": func() -> void: m._picture(),
	}
	for what: String in todo:
		var worst := 0.0
		var last := Time.get_ticks_usec()
		todo[what].call()
		for i in 45:
			await process_frame
			var now := Time.get_ticks_usec()
			worst = maxf(worst, (now - last) / 1000.0)
			last = now
		print("  %-15s worst frame %6.1f ms" % [what, worst])
