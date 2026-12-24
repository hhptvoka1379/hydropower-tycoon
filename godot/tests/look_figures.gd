extends SceneTree
## Pictures of the modelled people. Arguments: a folder, then
##   stage <name> [any of: stand look talk walk rod carry lean mow turn]     by themselves on bare ground, quick
##   crowd                                                         fourteen of them, and what they cost to draw
##   <name> [home]                                                  in the game, from 1 to 30 m, at morning, noon and dusk

const Folk := preload("res://scripts/folk.gd")
const Shape := preload("res://scripts/shape.gd")
var out := ""
var cam: Camera3D

class Bare extends Node3D:
	func height(_x: float, _z: float) -> float:
		return 0.0

func _init() -> void:
	_go.call_deferred()

func wait(n: int) -> void:
	for i in n:
		await process_frame

func shot(name_: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name_ + ".jpg"), 0.88)

func _go() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	if a[1] == "stage":
		await _stage(a[2], a.slice(3))
	elif a[1] == "crowd":
		await _crowd()
	else:
		await _game(a[1])
	quit()

func _from(p: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(p, at)

func _stage(who: String, only: Array) -> void:
	var land := Bare.new()
	root.add_child(land)
	cam = Camera3D.new()
	cam.fov = 40.0
	root.add_child(cam)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 205, 0)
	sun.shadow_enabled = true
	sun.light_energy = 0.7
	root.add_child(sun)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.62, 0.68)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.75, 0.8, 0.9)
	env.environment.ambient_light_energy = 0.35
	root.add_child(env)
	Shape.box(land, Vector3(20, 0.1, 20), Color(0.4, 0.42, 0.3), Vector3(0, -0.05, 0))
	var step := func(f: Node3D, secs: float) -> void:
		for i in int(secs * 60):
			f._process(1.0 / 60.0)
	for what: String in (only if only else ["stand", "look", "talk", "walk", "rod", "carry", "lean", "mow", "turn"]):
		var f := Folk.at(land, 0, 0)
		f.be(who)
		f.set_process(false)
		f.beat = 0.0
		var views := [["front", Vector3(0.6, 1.25, -3.1), Vector3(0, 0.88, 0)], ["side", Vector3(-3.1, 1.2, -0.3), Vector3(0, 0.88, 0)]]
		match what:
			"stand":
				views.append(["back", Vector3(-1.0, 1.4, 3.0), Vector3(0, 0.88, 0)])
				views.append(["face", Vector3(0.1, 1.5, -1.0), Vector3(0, 1.45, 0)])
			"look":
				views = []
				for x: float in [-1.6, -0.8, 0.9, 1.7]:
					views.append(["%+.1f" % x, Vector3(x, 1.6, -0.75), Vector3(0, 1.42, 0)])
			"talk":
				f.say("Is this your doing, or are you only looking at it?")
				views = [["a", Vector3(0.2, 1.5, -1.3), Vector3(0, 1.4, 0)], ["b", Vector3(0.2, 1.5, -1.3), Vector3(0, 1.4, 0)], ["c", Vector3(0.5, 1.4, -2.6), Vector3(0, 0.95, 0)]]
			"walk":
				views = []
				f.speed = 1.6
				f.go(0, -400)
				for i in 4:
					views.append(["%d" % i, Vector3(-3.0, 0.9, 0), Vector3(0, 0.85, 0)])
				views.append(["front", Vector3(-0.6, 1.3, -3.0), Vector3(0, 0.88, 0)])
				views.append(["back", Vector3(1.4, 1.3, 2.8), Vector3(0, 0.88, 0)])
			"rod":
				f.give_rod()
				f.wade = true
				views = [["front", Vector3(-1.2, 1.4, -2.9), Vector3(0, 0.88, 0)], ["left", Vector3(-3.1, 1.2, -0.3), Vector3(0, 0.88, 0)], ["right", Vector3(2.8, 1.5, -1.2), Vector3(0, 0.88, 0)], ["hands", Vector3(-0.7, 1.35, -1.2), Vector3(0.1, 1.05, -0.2)]]
			"carry":
				var l := Shape.rod(land, Vector3(0, 1.0, -0.26), Vector3(0, 0.2, -3.4), 0.1, 0.12, Color(0.4, 0.3, 0.2), 9)
				f.carry(l, l.global_transform.affine_inverse() * Vector3(0, 0.97, -0.38), (l.global_basis.inverse() * Vector3(0, -0.24, -1)).normalized(), 0.1)
				f.set_meta("prop", l)
			"mow":
				var c: Node3D = load("res://scripts/cottage.gd").new()
				var scythe: Node3D = c._scythe()
				c.free()
				f.add_child(scythe)
				f.hold(scythe, [Vector3(0.27, 1.07, 0.0), Vector3(-0.06, -0.48, -0.4)], [Vector3(0.31, 0.845, -0.19), Vector3(0.12, 0.04, 0.02)])
				views = [["front", Vector3(-1.2, 1.4, -2.9), Vector3(0, 0.88, 0)], ["left", Vector3(-3.1, 1.2, -0.3), Vector3(0, 0.88, 0)], ["right", Vector3(2.8, 1.5, -1.2), Vector3(0, 0.88, 0)]]
			"turn":
				f.facing = 2.0
				views = []
				for i in 5:
					views.append(["%d" % i, Vector3(-0.8, 1.2, -3.0), Vector3(0, 0.85, 0)])
			"lean":
				f.lean = 1.0
		for v: Array in views:
			_from(v[1] + f.position, v[2] + f.position)
			step.call(f, 0.25 if what == "turn" else 2.2 if what != "walk" or v[0] == "0" else 0.19)
			_from(v[1] + f.position, v[2] + f.position)
			await wait(2)
			await shot("%s_%s_%s" % [who, what, v[0]])
		if f.has_meta("prop"):
			f.get_meta("prop").queue_free()
		f.queue_free()
		await wait(1)

func _game(who: String) -> void:
	var m: Node3D = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.swap("")
	await wait(10)
	m.set_process(false)
	m.set_physics_process(false)
	m.hands.visible = false
	cam = m.cam
	var f: Node3D = m.parts.filter(func(p: Node3D) -> bool: return p.name == "Manor")[0].folk[who]
	f.goal = Vector3.INF
	var home: Vector2 = m.parts.filter(func(p: Node3D) -> bool: return p.name == "Manor")[0].home[who]
	if "home" in OS.get_cmdline_user_args():
		f.position = Vector3(home.x, m.land.height(home.x, home.y), home.y)
	for hour: float in [7.0, 12.0, 19.6]:
		m.weather.show_hour(hour)
		for far: float in [1.0, 3.0, 10.0, 30.0]:
			var way := Vector3(-sin(f.rotation.y + 0.35), 0, -cos(f.rotation.y + 0.35))
			var p := f.position + way * far
			p.y = m.land.height(p.x, p.z) + 1.6
			_from(p, f.position + Vector3(0, 1.42 if far < 2.0 else 0.95, 0))
			for i in 90:
				f._process(1.0 / 60.0)
			await wait(4)
			await shot("%s_%02d_%02d" % [who, int(hour), int(far)])

func _drawn() -> Array:
	await wait(3)
	return [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]

func _crowd() -> void:
	await _stage("joan", ["none"])
	var land: Node3D = root.get_children().filter(func(n: Node) -> bool: return n is Bare)[0]
	_from(Vector3(0, 1.7, -6), Vector3(0, 1, 0))
	var bare: Array = await _drawn()
	var names: Array = Folk.WHO.keys().filter(func(n: String) -> bool: return Folk.Figure.has(n))
	var all := []
	for i in 14:
		var f := Folk.at(land, i % 5 * 1.3 - 2.6, i / 5 * 2.0)
		f.be(names[i % names.size()])
		all.append(f)
	await wait(20)
	var full: Array = await _drawn()
	await shot("crowd")
	print("ok   fourteen at 6 m: %d draw calls and %d triangles more" % [full[0] - bare[0], full[1] - bare[1]])
	_from(Vector3(0, 1.7, -20), Vector3(0, 1, 0))
	full = await _drawn()
	print("ok   and at 20 m: %d and %d" % [full[0] - bare[0], full[1] - bare[1]])
