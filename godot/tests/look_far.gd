extends SceneTree
## Pictures of the valley over the hill, and of the gate and lane on this side.
## Run: godot --path godot -s res://tests/look_far.gd -- <output folder> [name...]
## "cross" walks the lane there and back instead, the first time with no ground kept on disk, and says how long the picture stood still.

const Land := preload("res://scripts/land.gd")
const Tale := preload("res://logic/tale.gd")
## name -> [over the hill, hour, x, z, looking at (its height is from the ground there), height above standing]
const VIEWS := {
	gate = [false, 10.0, 274.0, 128.5, Vector3(284, 1.0, 122), 0.0],
	lane = [false, 10.0, 295.0, 108.0, Vector3(296, 1.5, 80), 0.0],
	arrive = [true, 10.0, -296.3, 83.0, Vector3(-295, 1.5, 60), 0.0],
	over = [true, 10.0, -276.0, 39.5, Vector3(0, -1, 30), 0.0],
	road = [true, 15.0, -120.0, 41.0, Vector3(0, 2, 30), 0.0],
	jam = [true, 9.0, 6.0, 20.0, Vector3(0, 1.6, -2), 0.4],
	jam_bank = [true, 16.0, -21.0, 8.0, Vector3(2, 1.0, -6), 0.0],
	ferry = [true, 9.5, -22.0, 56.0, Vector3(4, 0, 46), 0.0],
	boat = [true, 9.5, -15.0, 40.0, Vector3(-7, 0.3, 50), 0.0],
	yard = [true, 14.0, -36.0, 44.0, Vector3(-56, 1, 24), 0.0],
	village = [true, 17.0, 60.0, 44.0, Vector3(110, 3, 38), 0.0],
	windfall = [true, 11.0, 22.0, -16.0, Vector3(56, 0, -70), 0.0],
	meadows = [true, 18.0, -26.0, 60.0, Vector3(-40, 1, 140), 0.0],
	high = [true, 11.0, -90.0, 110.0, Vector3(20, 0, -10), 40.0],
}
var m: Node3D

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	root.size = Vector2i(1280, 800)
	var a := OS.get_cmdline_user_args()
	if "cross" in a:
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://valley-far.bin"))
		await _cross(a[0])
		quit()
		return
	for far in [false, true]:
		var names: Array = VIEWS.keys().filter(func(n: String) -> bool: return VIEWS[n][0] == far and (a.size() < 2 or n in a))
		if names.is_empty():
			continue
		Tale.now = Tale.new()
		Tale.now.beyond = far
		Land.sheet = "res://far.json" if far else "res://layout.json"
		m = load("res://main.tscn").instantiate()
		root.add_child(m)
		m.swap("")
		for i in 40:
			await process_frame
		for n: String in names:
			await _shoot(n, a[0])
		if far and (a.size() < 2 or "map" in a):
			m.hands.visible = true
			m.paper.seen.fill(Color.WHITE)
			m.paper.seen_tex.update(m.paper.seen)
			m.swap("map")
			for i in 60:
				m._process(0.03)
				await process_frame
			await _save(a[0], "map")
		m.free()
	quit()

func _shoot(name_: String, dir: String) -> void:
	var v: Array = VIEWS[name_]
	m.set_process(false)
	m.set_physics_process(false)
	m.hands.visible = false
	m.pos = Vector3(v[2], m.land.height(v[2], v[3]) + v[5], v[3])
	var d: Vector3 = v[4] + Vector3(0, m.land.height(v[4].x, v[4].z), 0) - (m.pos + Vector3(0, m.player.eye, 0))
	m.yaw = atan2(-d.x, -d.z)
	m.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	for i in 14:
		m.hour = v[1]
		m._process(0.03)
		await process_frame
	await _save(dir, name_)

func _save(dir: String, name_: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(dir.path_join("%s.jpg" % name_), 0.85)
	print("%s: %d triangles, %d draw calls" % [name_, Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])

func _world() -> Node3D:
	return root.get_children().filter(func(n: Node) -> bool: return "tale" in n and "place" in n and not n.is_queued_for_deletion())[-1]

func _key(down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEY_W
	e.keycode = KEY_W
	e.pressed = down
	Input.parse_input_event(e)

func _cross(dir: String) -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.tale.tell("given", {what = "news"})
	m.get_node("Far")._open()
	for out in [true, false]:
		m.swap("")
		var points: Array = m.land.layout.lines.filter(func(l: Dictionary) -> bool: return l.kind == "sunken")[0].points
		if not out:
			points.reverse()
		m.pos = Vector3(points[0][0], m.land.height(points[0][0], points[0][1]) + 0.05, points[0][1])
		for i in 60:
			await process_frame
		_key(true)
		var from := m
		var began := Time.get_ticks_usec()
		var t := began
		var worst := 0
		var i := 1
		while _world() == from and Time.get_ticks_usec() - began < 90000000:
			var d := Vector2(points[i][0] - m.pos.x, points[i][1] - m.pos.z)
			if d.length() < 1.0 and i < points.size() - 1:
				i += 1
			m.yaw = lerp_angle(m.yaw, atan2(-d.x, -d.y), 0.1)
			if m.mode == "map" and not FileAccess.file_exists(dir.path_join("cross_before_%s.jpg" % out)) and m.paper.up.map >= 1.0:
				await _save(dir, "cross_before_%s" % out)
				t = Time.get_ticks_usec()
			await process_frame
			var now := Time.get_ticks_usec()
			if _world() == from:
				worst = maxi(worst, now - t)
				t = now
		await RenderingServer.frame_post_draw
		var still := Time.get_ticks_usec() - t
		m = _world()
		await _save(dir, "cross_after_%s" % out)
		_key(false)
		print("%s: %.1f s in the lane, the slowest picture there %d ms, and %d ms standing still at the change" % ["out" if out else "back", (t - began) / 1e6, worst / 1000, still / 1000])
		for k in 60:
			await process_frame
