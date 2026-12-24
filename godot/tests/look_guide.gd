extends SceneTree
## Pictures of what tells you what to do. Run as look_manor.gd: look_guide.gd -- <folder> [which ...]

var m: Node3D
var line: Node3D
var out := ""
var only: Array = []

func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	out = OS.get_cmdline_user_args()[0]
	only = Array(OS.get_cmdline_user_args().slice(1))
	line = m.get_node("Line")
	m.swap("")
	m.hour = 10.0
	if _want("line"):
		await _line()
	quit()

func _want(what: String) -> bool:
	return only.is_empty() or what in only

func _type(words: String) -> void:
	for c in words:
		var e := InputEventKey.new()
		e.pressed = true
		e.unicode = c.unicode_at(0)
		line.key(e)

func _shoot(name_: String, after := 0.4) -> void:
	await create_timer(after).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name_ + ".jpg"), 0.85)
	print("took ", name_)

func _line() -> void:
	m.get_node("Guide").go("jam 1")
	_type("\\go vi")
	await _shoot("line-go", 1.0)
	line.shut()
	_type("\\")
	await _shoot("line-open")
	line.shut()
	line.answer(line.run("\\help"))
	await _shoot("line-help")
	m.get_node("Manor")._yes()
	m.tale.tell("running", {jam = 0})
	line.answer(line.run("\\jobs"))
	await _shoot("line-jobs")
	line.answer(line.run("\\how roof"))
	await _shoot("line-how")
