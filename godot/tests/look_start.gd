extends SceneTree
## How long the game takes to start, by part, up to the third picture. Run it twice: the first run may have to work out
## the ground. Run: godot --path godot --windowed -s res://tests/look_start.gd -- <folder>

func _initialize() -> void:
	var t := Time.get_ticks_msec()
	var scene: PackedScene = load("res://main.tscn")
	print("scripts and textures %d ms" % (Time.get_ticks_msec() - t))
	var last := [Time.get_ticks_msec()]
	node_added.connect(func(n: Node) -> void:         # a part is added, then readies itself, then the next is added
		if n.get_parent() == null:
			return
		if n.name == "Main" or n.get_parent().name == "Main" or n.get_parent() is Camera3D:
			var now := Time.get_ticks_msec()
			if now - last[0] > 40:
				print("  %d ms before %s" % [now - last[0], n.get_script().resource_path.get_file() if n.get_script() else String(n.name)])
			last[0] = now)
	t = Time.get_ticks_msec()
	var m := scene.instantiate()
	m.name = "Main"
	root.add_child(m)
	print("made in %d ms" % (Time.get_ticks_msec() - t))
	for i in 3:
		t = Time.get_ticks_msec()
		await process_frame
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
		print("picture %d: %d ms" % [i + 1, Time.get_ticks_msec() - t])
	print("from the start of the engine %d ms" % Time.get_ticks_msec())
	quit()
