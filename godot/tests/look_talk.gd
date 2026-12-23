extends SceneTree
## Pictures of talk you steer, in the real game. Run as look_manor.gd: look_talk.gd -- <folder>

var m: Node3D
var talker: Node3D
var out := ""

func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	talker = m.get_node("Talker")
	m.swap("")
	out = OS.get_cmdline_user_args()[0]
	var manor: Node3D = m.get_node("Manor")
	manor._yes()
	manor.lines = []
	manor.after = Callable()
	manor._go_home("joan", false)
	var j: Node3D = manor.folk.joan
	for far: float in [2.2, 5.0]:
		await _stand(j, far)
		await _talk("joan-%d" % far, "dry")
	await _stand(m.get_node("Cottage").woman, 3.0)
	await _talk("ann", "kind")
	quit()

func _stand(f: Node3D, far: float) -> void:
	m.hour = 10.0
	var away := Vector2(-1.0, -0.7).normalized() * far
	m.pos = Vector3(f.position.x + away.x, m.land.height(f.position.x + away.x, f.position.z + away.y) + 0.05, f.position.z + away.y)
	m.yaw = atan2(away.x, away.y)
	m.pitch = -0.1
	await create_timer(1.5).timeout

func _talk(name_: String, how: String) -> void:
	m.ask("tone", [how, "", null])
	await _shoot(name_ + "-you", 0.6)
	for i in 60:
		if talker.queue.size() == 0 or talker.queue.size() == 1 and talker.pause > 0.0 and talker._people()[talker.with].talk > 0.0:
			break
		await create_timer(0.2).timeout
	await _shoot(name_ + "-them", 0.3)

func _shoot(name_: String, after: float) -> void:
	await create_timer(after).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name_ + ".jpg"), 0.88)
