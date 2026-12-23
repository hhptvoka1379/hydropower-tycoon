extends SceneTree
## Pictures of the sheet and the map in the hand, in the real game.
## Run: godot --path godot --windowed --resolution 960x600 -s res://tests/look_paper.gd -- <folder>

var main: Node3D
var to := ""

func _initialize() -> void:
	_go.call_deferred()

## Holds one thing up and takes its picture. `grip` is the hands' pose the lead is asked to put in main.gd.
func _shot(name_: String, mode: String, seconds: float) -> void:
	main.mode = mode
	for i in int(seconds * 20.0):
		main.paper.step(0.05, mode)
	var g: float = main.paper.grip() if mode == "map" else 0.254
	var y := -0.24 if mode == "map" else -0.304
	var tilt := Vector3(45, 32, 95) if mode == "map" else Vector3(51, 39, -86)
	if mode == "map":
		tilt.z = -95
	for i in 30:
		main.hands.empty([Vector3(-g, y, -0.581), Vector3(tilt.x, -tilt.y, -tilt.z), 0.62], [Vector3(g, y, -0.581), tilt, 0.62])
		main.hands.step(0.05, 0.0)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(to.path_join(name_ + ".png"))

func _go() -> void:
	var a := OS.get_cmdline_user_args()
	to = a[0]
	main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.set_process(false)
	main.set_physics_process(false)
	main.hour = 11.0
	main.weather.show_hour(11.0)
	var st: Vector2 = main.land.spot("start")
	main.cam.position = Vector3(st.x, main.land.height(st.x, st.y) + 1.6, st.y)
	main.cam.rotation = Vector3(-0.08, 0.36, 0)
	await _shot("sheet", "sheet", 1.0)
	main.paper.walk(main.cam.position)
	await _shot("map-start", "map", 1.0)
	for p in [[30, 40], [47, 80], [24, 130], [10, 180], [-10, 230], [15, -60], [22, -120], [-42, -150]]:
		main.paper.walk(Vector3(p[0], 0, p[1]))
	await _shot("map-walked", "map", 0.2)
	main.paper.walk(Vector3(main.land.layout.lookout[0], 0, main.land.layout.lookout[1]))
	await _shot("map-lookout", "map", 0.2)
	main.tale.tell("running", {jam = 0})
	main.tale.tell("given", {what = "news"})
	await _shot("map-penning", "map", 2.0)
	await _shot("map-news", "map", 25.0)
	quit()
