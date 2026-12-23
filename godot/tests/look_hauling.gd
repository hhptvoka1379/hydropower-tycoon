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
	m.hour = 11.0
	for v in ["pile"]:
		if only.is_empty() or v in only:
			await call(v)
	get_tree().quit()

func pile() -> void:
	await see("jam", 0.8, 4.2, Vector3(0.2, -0.5, -2))
	for p: Dictionary in m.place.jam.logs.slice(-22):
		m._follow(m.place.take(p.id))
	await wait(3.0)
	await see("pile", 9.5, 9.0, m.place.pile_at + Vector3(0, 0.4, 0))
	await see("pile-end", 14.0, 12.5, m.place.pile_at + Vector3(0, 0.4, 0))
