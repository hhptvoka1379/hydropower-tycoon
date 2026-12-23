extends SceneTree
## Close pictures of people, hands, tools and the satchel, in the real scene.
## Run: godot --path godot --windowed --resolution 960x600 -s res://tests/look_people.gd -- <folder> [name ...]

const Folk := preload("res://scripts/folk.gd")
const AT := Vector2(9.6, 9.5)        # where they stand

var m: Node3D
var cam: Camera3D
var out := ""
var cast: Array[Node3D] = []

func _initialize() -> void:
	_go.call_deferred()

func _go() -> void:
	var a := OS.get_cmdline_user_args()
	out = a[0]
	var only := a.slice(1)
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_physics_process(false)
	await wait(3)
	m.swap("")
	for p: String in ["bram", "tomas", "pike", "horse"]:
		m.place.get(p).visible = false
	for l: Node3D in m.place.lads:
		l.visible = false
	var who := [
		[Color(0.5, 0.45, 0.38), Color(0.55, 0.2, 0.15), Color(0.28, 0.21, 0.16), 1.63, {kind = "woman"}],
		[Color(0.14, 0.13, 0.15), Color(0.17, 0.15, 0.15), Color(0.1, 0.09, 0.09), 1.76, {kind = "steward"}],
		[Color(0.45, 0.29, 0.19), Color(0.33, 0.27, 0.2), Color(0.25, 0.2, 0.15), 1.68, {kind = "old"}],
		[Color(0.55, 0.45, 0.31), Color(0.35, 0.33, 0.27), Color(0.66, 0.56, 0.35), 1.74, {}],
		[Color(0.43, 0.3, 0.2), Color(0.31, 0.29, 0.25), Color(0.23, 0.18, 0.14), 1.78, {}],
		[Color(0.42, 0.44, 0.42), Color(0.4, 0.35, 0.27), Color(0.42, 0.34, 0.22), 1.52, {}],
	]
	for i in who.size():
		var w: Array = who[i]
		var f := Folk.at(m.land, AT.x + (i - 2.5) * 0.85, AT.y)
		f.person(w[0], w[1], w[2], w[3], w[4])
		f.facing = PI
		f.rotation.y = PI
		cast.append(f)
	cam = Camera3D.new()
	cam.near = 0.03
	m.add_child(cam)
	cam.current = true
	m.hour = 12.0
	m.weather.show_hour(12.0)
	for v: String in ["row", "row_back", "walk_side", "walk_front", "faces", "dusk", "spade", "carry"]:
		if only.is_empty() or v in only:
			await call(v)
	quit()

func wait(n: int) -> void:
	for i in n:
		await process_frame

func shot(name_: String, from: Vector3, at: Vector3, fov := 50.0) -> void:
	cam.fov = fov
	cam.position = from
	cam.look_at(at)
	await wait(4)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name_ + ".jpg"), 0.9)

func ground(x: float, z: float, y: float) -> Vector3:
	return Vector3(x, m.land.height(x, z) + y, z)

func row() -> void:
	await shot("row", ground(AT.x, AT.y + 4.6, 1.5), ground(AT.x, AT.y, 0.9), 52.0)

func row_back() -> void:
	for f in cast:
		f.facing = 0.0
		f.rotation.y = 0.0
	await shot("row_back", ground(AT.x, AT.y + 4.6, 1.5), ground(AT.x, AT.y, 0.9), 52.0)
	for f in cast:
		f.facing = PI
		f.rotation.y = PI

func _stride(way: float, phase: float) -> void:
	for f in cast:
		f.set_process(false)
		f.facing = way
		f.rotation.y = way
		f.gait = 1.0
		f.stride = phase
		f._stand(0.0)

func _halt() -> void:
	for f in cast:
		f.gait = 0.0
		f.facing = PI
		f.rotation.y = PI
		f.set_process(true)

func walk_side() -> void:
	for i in cast.size():
		cast[i].position.x = AT.x + (i - 2.5) * 1.1
	for k in 2:
		_stride(PI * 0.5, 0.4 + k * 1.6)
		await shot("walk_side%d" % k, ground(AT.x, AT.y + 5.0, 1.2), ground(AT.x, AT.y, 0.8), 58.0)
	for i in cast.size():
		cast[i].position.x = AT.x + (i - 2.5) * 0.85
	_halt()

func walk_front() -> void:
	_stride(PI - 0.6, 1.0)
	await shot("walk_front", ground(AT.x, AT.y + 4.6, 1.5), ground(AT.x, AT.y, 0.8), 52.0)
	_halt()

func faces() -> void:
	for i in cast.size():
		var f := cast[i]
		var y: float = f.tall * 0.92
		await shot("face%d" % i, Vector3(f.position.x + 0.12, f.position.y + y, AT.y + 0.85), f.position + Vector3(0, y - 0.04, 0), 36.0)

func dusk() -> void:
	m.hour = 19.8
	m.weather.show_hour(19.8)
	await shot("dusk", ground(AT.x - 1.3, AT.y + 2.2, 1.55), ground(AT.x - 1.3, AT.y, 1.35), 45.0)

## Through your own eyes: the hands node is in the game's camera, so look with that one.
func _own(at: Vector3) -> void:
	for f in cast:
		f.visible = false
	m.cam.current = true
	m.hour = 11.0
	m.weather.show_hour(11.0)
	m.pos = ground(10.5, 9.5, 0.0)
	var d: Vector3 = at - (m.pos + Vector3(0, m.player.eye, 0))
	m.cam.position = m.pos + Vector3(0, m.player.eye, 0)
	m.cam.rotation = Vector3(atan2(d.y, Vector2(d.x, d.z).length()), atan2(-d.x, -d.z), 0)

func _snap(name_: String, frames: int, dt := 0.0) -> void:
	for i in frames:
		m.hands.step(dt if dt > 0.0 else 0.05, 0.0)
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name_ + ".jpg"), 0.9)

func spade() -> void:
	_own(ground(16.0, 9.5, 0.6))
	m.hands.lend("spade")
	await _snap("spade", 30)
	m.hands.use()
	var done := 0.0
	for u: float in [0.14, 0.34, 0.56, 0.76]:
		while 1.0 - m.hands.swing < u:
			m.hands.step(0.02, 0.0)
		await _snap("spade_%02d" % roundi(u * 100), 2, 0.0001)
	m.hands.take_back("spade")

func carry() -> void:
	_own(ground(16.0, 9.5, 0.6))
	var log_ := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.height = 1.6
	log_.mesh = mesh
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.3, 0.22, 0.15)
	log_.material_override = bark
	m.cam.add_child(log_)
	for heavy in [false, true]:
		var r := 0.16 if heavy else 0.08
		var at := Vector3(0.12, -0.3, -0.62)
		mesh.top_radius = r
		mesh.bottom_radius = r
		log_.position = at + Vector3(0, 0, -0.78)
		log_.rotation.x = PI * 0.5
		m.hands.carry(at, r, heavy)
		await _snap("carry_heavy" if heavy else "carry_light", 30)
	log_.queue_free()
