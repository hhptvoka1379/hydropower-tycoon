extends SceneTree
## Pictures of the cottage, the straw rick and hay time, in the real game.
## Run: godot --path godot --windowed --resolution 960x600 -s res://tests/look_cottage.gd -- <folder> [names...]

var m: Node3D
var c: Node3D
var to := ""
var only := PackedStringArray()

func _initialize() -> void:
	_go.call_deferred()

func wait(seconds: float) -> void:
	await create_timer(seconds).timeout

## Stand at one place and look at another, both in the world.
func shot(name_: String, from: Vector3, at: Vector3, hour: float, seconds := 0.6) -> void:
	if not only.is_empty() and name_ not in only:
		return
	m.hour = hour
	m.pos = from
	await wait(0.3)
	m.pos = from               # it may have dropped to the ground
	var d: Vector3 = at - (from + Vector3(0, 1.62, 0))
	m.yaw = atan2(-d.x, -d.z)
	m.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	m.player.eye = 1.62
	await wait(seconds)
	m.hour = hour
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(to.path_join(name_ + ".jpg"), 0.9)
	print("%s: %.0f frames a second" % [name_, Engine.get_frames_per_second()])

func ground(x: float, z: float) -> Vector3:
	return Vector3(x, m.land.height(x, z) + 0.05, z)

## The same, given in the cottage's own measure.
func by_house(name_: String, from: Vector3, at: Vector3, hour: float, seconds := 0.6) -> void:
	var w: Vector3 = c.house.to_global(from)
	await shot(name_, ground(w.x, w.z) if from.y == 0.0 else w, c.house.to_global(at), hour, seconds)

func _go() -> void:
	var a := OS.get_cmdline_user_args()
	to = a[0]
	only = a.slice(1)
	DirAccess.make_dir_recursive_absolute(to)
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.swap("")
	await wait(1.0)
	c = m.get_node("Cottage")
	var d: RefCounted = c.days
	var bed_side := Vector3(-0.9, 0.12, -0.4)

	await by_house("1-front", Vector3(-9.5, 0, 6.5), Vector3(-0.5, 2.4, -0.3), 10.0)
	await by_house("2-back", Vector3(9.0, 0, 5.0), Vector3(0, 2.8, 0.5), 10.0)
	await by_house("3-inside-noon", Vector3(0.2, 0.12, 2.0), Vector3(-0.6, 1.9, -2.5), 12.0)
	await by_house("4-inside-morning", Vector3(0.2, 0.12, 2.0), Vector3(1.6, 2.4, -2.5), 8.0)
	await shot("5-rick", ground(c.RICK.x - 3.4, c.RICK.y - 1.6), Vector3(c.RICK.x + 0.4, m.land.height(c.RICK.x, c.RICK.y) + 0.7, c.RICK.y), 11.0)
	d.take_straw()
	c.bundles.visible = true
	await shot("6-carrying", ground(c.RICK.x - 5.0, c.RICK.y - 3.0), ground(c.RICK.x - 30.0, c.RICK.y - 20.0) + Vector3(0, 2, 0), 11.0)
	for i in 3:
		d.cut_hazel()
	c.bundles.visible = false
	c._pile()
	await by_house("7-yard", Vector3(-7.6, 0, -0.6), Vector3(-4.0, 0.4, -3.2), 11.0)
	await by_house("8-hazel", Vector3(-8.6, 0, 4.0), Vector3(-5.8, 1.1, 5.2), 11.0)
	c._place_ladder(1)
	for i in 3:                # one course pegged, the next one on but loose
		d.thatch(1)
	c._patch(1)
	c._pile()
	await by_house("9-ladder", Vector3(-7.8, 0, 3.0), Vector3(-2.6, 2.4, 0.6), 11.0)
	if only.is_empty() or "10-up" in only:
		c._climb(true)
		await wait(2.0)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_jpg(to.path_join("10-up.jpg"), 0.9)
	d.thatch(1)
	c._patch(1)
	await by_house("11-inside-half", Vector3(0.2, 0.12, 2.0), Vector3(-1.4, 2.2, -1.5), 12.0)
	for h in 3:
		while not d.patched(h):
			d.thatch(h)
		c._patch(h)
	d.shelf.append_array(["meal", "cheese", "candle", "ale"] as Array[String])
	c._stock()
	await by_house("12-whole", Vector3(-9.5, 0, 6.5), Vector3(-0.5, 2.4, -0.3), 10.0)
	c._burn(true)
	c._light_candle()
	await by_house("13-evening", bed_side, Vector3(1.5, 0.9, 3.2), 19.6, 2.0)
	await by_house("14-shelf", Vector3(0.7, 0.12, 1.9), Vector3(2.3, 1.45, 2.1), 19.6)
	await by_house("15-smoke", Vector3(-12, 0, -9), Vector3(0, 4.5, 2), 19.4, 6.0)
	c._burn(false)
	d.work(1)
	d.work(0)
	await by_house("21-swept", Vector3(0.2, 0.12, 2.4), Vector3(-0.3, 1.2, -2.5), 11.0)
	await by_house("16-sill", Vector3(-4.6, 0, -2.6), Vector3(-2.7, 1.2, -2.35), 18.5)

	var t: Vector2 = m.land.spot("tomas")
	m.tale.day = 5
	await shot("17-scythe-out", ground(t.x + 3.2, t.y + 3.4), ground(t.x - 0.4, t.y + 0.6) + Vector3(0, 0.9, 0), 11.0)
	m.tale.day = 7
	await shot("18-mowing", ground(-12.0, 17.0), ground(-24.0, 9.0) + Vector3(0, 0.6, 0), 11.0, 22.0)
	m.tale.day = 9
	await shot("19-haycocks", ground(-12.0, 17.0), ground(-24.0, 9.0) + Vector3(0, 0.6, 0), 16.0)
	c.flown = 0
	await by_house("20-rooks", Vector3(-30, 0, -8), Vector3(-10, 12, 0), 19.1, 8.0)
	quit()
