extends SceneTree
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	for sheet in ["res://layout.json", "res://far.json"]:
		load("res://scripts/land.gd").sheet = sheet
		var t := Time.get_ticks_msec()
		var m: Node3D = load("res://main.tscn").instantiate()
		if sheet.contains("far"):
			load("res://logic/tale.gd").now.beyond = true
		root.add_child(m)
		await process_frame
		await physics_frame
		print(sheet, " scene ", Time.get_ticks_msec() - t)
		m.queue_free()
		await process_frame
	quit()
