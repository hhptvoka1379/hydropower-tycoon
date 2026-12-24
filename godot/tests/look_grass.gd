extends SceneTree
## The grass from eye height, all places in one sheet: a meadow, a path's edge, a stream bank, corn.
## Run: godot --path godot --windowed --resolution 1500x940 -s res://tests/look_grass.gd -- <file.jpg> [day=7] [only=meadow] [healed]

const VIEWS := {      # x, z, and what you look at, metres above the ground there
	"meadow": [-50.0, 112.0, Vector3(-62, 0.0, 104)], "path": [58.0, 33.0, Vector3(66, 0.3, 39)],
	"bank": [11.0, 40.0, Vector3(4, 0.0, 47)], "pasture": [40.0, 60.0, Vector3(34, 0.0, 65)]}
var m: Node3D

func _initialize() -> void:
	_go.call_deferred()

func _word(name_: String, other: String) -> String:
	for w in OS.get_cmdline_user_args():
		if w.begins_with(name_ + "="):
			return w.get_slice("=", 1)
	return other

func _go() -> void:
	var a := OS.get_cmdline_user_args()
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_physics_process(false)
	m.set_process(false)
	m.swap("")
	m.hands.visible = false
	if "healed" in a:
		m.tale.tell("running", {jam = 0})
		m.tale.kept.ran = -9.0
		m.place.sites[0].opened = true
	m.tale.day = int(_word("day", "7"))
	var only := _word("only", "")
	var names: Array = [only] if only else VIEWS.keys()
	var shots: Array[Image] = []
	for name_: String in names:
		var v: Array = VIEWS[name_]
		m.pos = Vector3(v[0], m.land.height(v[0], v[1]), v[1])
		var d: Vector3 = v[2] + Vector3(0, m.land.height(v[2].x, v[2].z), 0) - (m.pos + Vector3(0, m.player.eye, 0))
		m.yaw = atan2(-d.x, -d.z)
		m.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		m.weather.looked = 0.0
		for i in 14:
			m.hour = 11.0
			m._process(0.03)
			await process_frame
		await RenderingServer.frame_post_draw
		shots.append(root.get_texture().get_image())
	var one := shots[0].get_size()
	var sheet := Image.create(one.x * mini(2, shots.size()), one.y * ceili(shots.size() / 2.0), false, shots[0].get_format())
	for i in shots.size():
		sheet.blit_rect(shots[i], Rect2i(Vector2i.ZERO, one), Vector2i(i % 2 * one.x, i / 2 * one.y))
	sheet.save_jpg(a[0], 0.9)
	quit()
