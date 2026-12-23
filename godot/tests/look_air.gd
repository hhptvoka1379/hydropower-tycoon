extends SceneTree
## Pictures of the light, the mist and the water, taken in the real scene.
## Run: godot --path godot --windowed -s res://tests/look_air.gd -- --to <folder> [name ...]

const VIEWS := {      # hour, x, z, look at
	"0530": [5.5, 9.6, 8.5, Vector3(0, 0.9, -3)], "0630": [6.5, 9.6, 8.5, Vector3(0, 0.9, -3)], "0800": [8.0, 9.6, 8.5, Vector3(0, 0.9, -3)],
	"1200": [12.0, 9.6, 8.5, Vector3(0, 0.9, -3)], "1800": [18.0, 9.6, 8.5, Vector3(0, 0.9, -3)], "1930": [19.5, 9.6, 8.5, Vector3(0, 0.9, -3)],
	"stream": [10.5, 0.8, 12.0, Vector3(1.0, -0.4, 2)], "feet": [12.0, 0.8, 14.0, Vector3(0.6, -1.1, 11.4)],
	"pool-dawn": [6.4, 9.6, -9.5, Vector3(0, 0.4, -24)], "pool-noon": [12.0, 9.6, -9.5, Vector3(0, 0.0, -24)], "pool-dusk": [19.3, 9.6, -9.5, Vector3(0, 0.6, -24)],
	"sun-dawn": [6.6, 9.6, 20.0, Vector3(60, 6, 20)], "sun-dusk": [19.2, 9.6, 20.0, Vector3(-60, 6, 20)], "meadow": [11.0, 13.0, 9.0, Vector3(30, 0.4, 0)],
	"wade-dawn": [6.0, 0.8, 9.0, Vector3(0, 0.0, 40)], "sheet": [8.4, 9.6, 8.5, Vector3(0, 0.9, -3)], "map": [10.5, 10.0, 4.0, Vector3(0, 0.9, -3)],
	"wheel": [9.0, 9.6, 8.5, Vector3(0, 0.9, -3)], "talk": [11.0, 12.6, 5.5, Vector3(14.3, 1.6, 0.2)],
}

func _initialize() -> void:
	_go.call_deferred()

func _go() -> void:
	var a := OS.get_cmdline_user_args()
	var at := a.find("--to")
	root.mode = Window.MODE_WINDOWED
	root.size = Vector2i(1920, 1200) if not "--big" in OS.get_cmdline_user_args() else Vector2i(3420, 2082)
	var m: Node3D = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_physics_process(false)
	for name_: String in (a.slice(at + 2) if a.size() > at + 2 else PackedStringArray(VIEWS.keys())):
		var v: Array = VIEWS[name_]
		m.pos = Vector3(v[1], m.land.height(v[1], v[2]), v[2])
		var d: Vector3 = v[3] - (m.pos + Vector3(0, m.player.eye, 0))
		m.yaw = atan2(-d.x, -d.z)
		m.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		m.mode = "x"
		m.swap(name_ if name_ in ["sheet", "map", "wheel"] else "")
		if name_ == "talk":
			m.place.bram.say("Eightpence the day for the horse.")
		for i in 70:
			m.hour = v[0]
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(a[at + 1].path_join(name_ + ".jpg"), 0.86)
	quit()
