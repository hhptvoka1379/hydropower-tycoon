extends "res://tests/tour.gd"
## Saves pictures of hauled timber. Run: godot --path godot --windowed --resolution 1440x900 -- --look_hauling <folder> [<view> ...]

func _ready() -> void:
	m = get_parent()
	var a := OS.get_cmdline_user_args()
	out = a[a.find("--look_hauling") + 1]
	_go.call_deferred(a.slice(a.find("--look_hauling") + 2))

func see(name_: String, x: float, z: float, at: Vector3, up := 0.0) -> void:
	m.mode = "x"           # no light on whatever is in front of you
	await stand(x, z)
	m.pos.y += up
	m.player.set_physics_process(false)
	await face(at)
	m.set_physics_process(false)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out.path_join(name_ + ".jpg"), 0.85)
	m.set_physics_process(true)

func _go(only: Array) -> void:
	await wait(0.5)
	await click()
	m.crew.rented = true
	for v in ["pile", "bunch", "pull", "mill"]:
		if only.is_empty() or v in only:
			m.hour = 11.0
			await call(v)
	print("frame time %.1f ms" % (1000.0 / Engine.get_frames_per_second()))
	get_tree().quit()

func give(least: float, most: float) -> RigidBody3D:
	var p: Dictionary = m.place.jam.logs.filter(func(q: Dictionary) -> bool:
		var kg: float = m.Haul.heft(q.long, q.r)
		return kg > least and kg < most)[-1]
	m.place.cut_all(p.id)
	return m.place.take(p.id).body

func put(b: RigidBody3D, at: Vector3, turn: float) -> void:
	b.remove_meta("shove")
	var way := Vector3(cos(turn), 0, sin(turn))
	b.global_transform = Transform3D(Basis(way.cross(Vector3.UP), way, Vector3.UP), at)
	b.linear_velocity = Vector3.ZERO

func pile() -> void:
	for i in 12:
		m.bring_in(give(0.0, 3000.0), "hand")
		await wait(0.2)
	await wait(2.0)
	await see("pile", 10.5, 6.5, m.place.pile_at + Vector3(0, 0.4, 0))

func bunch() -> void:
	for k in 2:
		var three := []
		for i in 3:
			three.append(give(60.0, 400.0))
			put(three[i], Vector3(9.8 + k * 0.5, 0.6, 5.4 + i * 0.55 + k * 3.4), [[0.0, 0.05, -0.05], [0.1, 0.8, -0.6]][k][i])
		await wait(2.0)
		m.drift.bind(three)
	await wait(1.5)
	await see("bunch", 8.6, 10.4, Vector3(10.0, 0.2, 7.2))
	var b := give(60.0, 330.0)
	put(b, Vector3(10.0, 0.5, 14.0), 0.0)
	await wait(1.5)
	m.mode = ""
	await stand(10.0 + float(b.get_meta("half")) + 0.8, 14.0)
	await face(b.global_position)
	m.held = m.drift.hold(b, m.pos, m._hand_at)
	m.player.add_collision_exception_with(b)
	await wait(2.0)
	await face(m.pos + Vector3(-3.0, 0.5, -0.4))
	await wait(1.5)
	print("held end is %.2f m from the hand, %.2f m up" % [m.drift.strain(m.held), b.to_global(m.held.at).y - m.pos.y])
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out.path_join("held.jpg"), 0.85)
	m._let_go()

func pull() -> void:
	m.shout("Stand clear!")
	var b := give(500.0, 1100.0)
	await wait(5.0)
	m.crew.tie("", b)
	await wait(4.0)
	m.crew.pull()
	await wait(2.2)
	await see("pull", 5.6, 5.6, Vector3(9.5, 0.4, -1.0))

func mill() -> void:
	m.opened = true
	for i in 4:
		put(give(60.0, 1000.0), Vector3(m.land.cx(26.0) - 3.0 + i, -0.5, 24.0 + i), 1.4)
	await wait(25.0)
	m.place.jam.load = 0.0
	m.surge = 0.0
	m.rush = 0.0
	m.player.swept = false
	await stand(8.5, 33.0)
	await wait(3.0)
	await see("mill", -7.6, 28.5, Vector3(m.land.cx(35.0) - 5.5, -0.3, 35.0))
