extends SceneTree
## Saves pictures of loose timber. Run: godot --path godot -s res://tests/look_loose.gd -- <folder>

var m: Node3D
var out := ""

func _init() -> void:
	_run.call_deferred()

func wait(s: float) -> void:
	await create_timer(s).timeout

func give(least: float, most: float, rooted := false) -> RigidBody3D:
	var may: Array = m.place.jam.logs.filter(func(q: Dictionary) -> bool:
		var kg: float = m.Haul.heft(q.long, q.r)
		return kg > least and kg < most and (not rooted or m.place.timber[q.id].get_meta("bumps", []).size() > 1))
	var p: Dictionary = may[-1]
	m.place.cut_all(p.id)
	return m.place.take(p.id).body

func put(b: RigidBody3D, at: Vector3, turn: float) -> void:
	b.remove_meta("shove")
	b.freeze = false
	var way := Vector3(cos(turn), 0, sin(turn))
	b.global_transform = Transform3D(Basis(way.cross(Vector3.UP), way, Vector3.UP), at)
	b.linear_velocity = Vector3.ZERO

func see(name_: String, x: float, z: float, at: Vector3) -> void:
	m.mode = "x"           # no light on whatever is in front of you
	m.pos = Vector3(x, m.land.height(x, z) + 0.05, z)
	var d: Vector3 = at - (m.pos + Vector3(0, m.player.eye, 0))
	m.yaw = atan2(-d.x, -d.z)
	m.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await wait(0.5)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name_ + ".jpg"), 0.85)

func _run() -> void:
	out = OS.get_cmdline_user_args()[0]
	m = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(m)
	await wait(1.0)
	m.swap("")
	m.hour = 11.0
	# against the face of the jam, and across each other on the bank, roots and stubs and all
	put(give(150.0, 400.0), Vector3(m.land.cx(-7.0), 0.0, -7.0), 0.1)
	for i in 4:
		put(give(60.0, 700.0, true), Vector3(10.4 + i * 0.3, 0.6 + i * 0.5, 9.0 + i * 0.4), i * 0.7)
	await wait(9.0)
	await see("bank", 7.6, 13.0, Vector3(10.8, 0.3, 9.6))
	await see("lodged", 7.5, -5.5, Vector3(0.0, -0.3, -3.0))
	# someone in the way
	var b := give(150.0, 400.0)
	var at: Vector3 = m.place.bram.position + Vector3(0, 0.4, 2.6)
	put(b, at, 0.0)
	m.drift.shove(b, Vector3(0, 0, -3.0), 1.5)
	await see("aside", at.x - 4.0, at.z + 2.0, at + Vector3(0, 0.6, -2.0))
	# trimmed on the pile
	for i in 12:
		if m.place.jam.logs.is_empty():
			break
		m.bring_in(give(0.0, 3000.0), "hand")
		await wait(0.2)
	await wait(3.0)
	await see("pile", 10.5, 6.5, m.place.pile_at + Vector3(0, 0.4, 0))
	quit()
