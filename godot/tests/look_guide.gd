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
	if _want("bunch"):
		await _bunch()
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

func _see(from: Vector2, at: Vector3) -> void:
	m.pos = Vector3(from.x, m.land.height(from.x, from.y) + 0.05, from.y)
	var d: Vector3 = at - m.pos - Vector3(0, 1.62, 0)
	m.yaw = atan2(-d.x, -d.z)
	m.pitch = atan2(d.y, Vector2(d.x, d.z).length())

## As in their picture: two along the water's edge and one across under them, then the rope.
func _bunch() -> void:
	m.get_node("Manor")._yes()
	while m.hands.current() != "rope":
		m.hands.next_tool()
	var one: RigidBody3D
	for a: Array in [[7.2, 4.4, 1.35], [8.0, 4.6, 1.25], [7.4, 6.2, 0.2]]:
		var may: Array = m.place.jam.logs.filter(func(p: Dictionary) -> bool: return p.r < 0.2 and p.long < 5.0)
		var id: String = may[-1].id
		m.place.cut_all(id)
		one = m.place.take(id).body
		one.remove_meta("shove")
		one.linear_velocity = Vector3.ZERO
		var way := Vector3(cos(a[2]), 0, sin(a[2]))
		one.global_transform = Transform3D(Basis(way.cross(Vector3.UP), way, Vector3.UP), Vector3(a[0], m.land.height(a[0], a[1]) + 0.5, a[1]))
	_see(Vector2(10.4, 5.4), Vector3(7.6, 0, 5.0))
	await _shoot("bunch-1", 2.5)
	m.get_node("Bunch").tool("loose", one, "rope", Vector3.ZERO)
	await _shoot("bunch-2", 2.0)
