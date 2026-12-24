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
	if _want("hob"):
		await _hob_close()
	if _want("play"):
		await _play()
	if _want("folk"):
		await _folk()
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

## Hob by himself, from close to.
func _hob_close() -> void:
	var h: Node3D = load("res://scripts/hob_body.gd").new()
	root.add_child(h)
	h.hurry()
	m.set_process(false)
	m.hands.visible = false
	var p := Vector3(12.0, m.land.height(12.0, 12.0) + 0.0, 12.0)
	h.position = p
	h.rotation.y = 0.0
	for q: Array in [["front", Vector3(0.0, 0.33, -0.75), 0.0, 0.0], ["three", Vector3(0.5, 0.42, -0.6), 1.0, 0.0], ["side", Vector3(0.78, 0.3, 0.0), 0.0, 0.0], ["back", Vector3(-0.35, 0.45, 0.7), 0.0, 0.0], ["run", Vector3(0.75, 0.25, -0.3), 0.0, 1.0], ["face", Vector3(0.1, 0.4, -0.38), 0.0, 0.0]]:
		h.point = q[2]
		h.run = q[3]
		h.stride = 0.9
		h.aim = Vector3(0.8, 0.05, -0.6)
		h.t = 0.3
		h.gab = q[2]
		h.blink = 1.0
		h.move(0.0)
		m.cam.fov = 40.0
		m.cam.global_position = p + q[1]
		m.cam.look_at(p + (Vector3(0, 0.27, 0) if q[0] != "face" else Vector3(0, 0.38, 0)))
		await _shoot("hob-" + q[0], 0.3)
	m.cam.fov = 68.0
	m.set_process(true)
	h.queue_free()

## Hob at work, the map with its numbers, and the pole from near and far.
func _play() -> void:
	var hob: Node3D = m.get_node("Hob")
	var guide: Node3D = m.get_node("Guide")
	var manor: Node3D = m.get_node("Manor")
	manor._yes()
	manor.lines = []
	manor.after = Callable()
	manor._disperse()
	guide.go("jam 1")
	hob._say("map", null, Vector3.INF, null)
	await _shoot("play-hob", 1.5)
	while hob.state != "run":
		await process_frame
	await _shoot("play-run", 0.7)
	while hob.state != "":
		await process_frame
	for i in 3:
		var id: String = m.place.jam.logs.filter(func(p: Dictionary) -> bool: return p.r < 0.2 and p.long < 5.0)[-1].id
		m.place.cut_all(id)
		var b: RigidBody3D = m.place.take(id).body
		b.remove_meta("shove")
		b.global_transform = Transform3D(Basis(Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1)), Vector3(9.8, m.land.height(9.8, 5.0) + 0.5, 4.8 + i * 0.7))
	_see(Vector2(9.2, 8.6), Vector3(9.8, 0.2, 5.4))
	await create_timer(2.5).timeout
	var a: Array = hob.advice()
	hob._say(a[0], a[1], a[2], a[3])
	await _shoot("play-log", 1.3)
	m.tale.tell("running", {jam = 0})
	m.tale.tell("finished", {jam = 0})
	m.hour = 11.0
	for at: Array in [["near", Vector2(22, -104)], ["far", Vector2(60, 60)], ["further", Vector2(170, -110)], ["furthest", Vector2(190, 215)]]:
		var foot: Vector2 = guide.at(guide.chosen())
		guide.stood = Vector3.INF
		_see(at[1], Vector3(foot.x, m.land.height(foot.x, foot.y) + 6.0, foot.y))
		await _shoot("play-pole-" + at[0], 1.2)
	m.swap("map")
	await _shoot("play-map", 14.0)

## The village and the church.
func _folk() -> void:
	var v: Node3D = m.get_node("Villagers")
	m.get_node("Manor").skip()
	m.hour = 10.5
	m.hands.visible = false
	v.speak = 999.0
	for q: Array in [["mercy", 1.0], ["sal", 1.2], ["hannah", 1.0], ["prue", 1.6], ["abel", 1.3], ["noll", 1.8]]:
		m.get_node("Guide").go(q[0])
		var f: Node3D = v.folk[q[0]]
		var d: Vector3 = (m.pos - f.global_position).slide(Vector3.UP).normalized().rotated(Vector3.UP, 0.6) * 2.4 * float(q[1])
		_see(Vector2(f.global_position.x + d.x, f.global_position.z + d.z), f.global_position + Vector3(0, 0.95, 0))
		await _shoot("folk-" + q[0], 1.0)
	for q: Array in [["in", Vector3(0.2, 0, 6.0), Vector3(0, 0.9, -8.0)], ["pray", Vector3(0.2, 0, -5.6), Vector3(-1.4, 0.7, -2.4)]]:
		var a: Vector3 = v.church * (q[1] as Vector3)
		_see(Vector2(a.x, a.z), v.church * (q[2] as Vector3))
		m.pos.y = a.y + 0.12
		await _shoot("folk-church-" + q[0], 1.0)
