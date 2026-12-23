extends SceneTree
## Pictures of the old grips by the third jam: silted, half dug beside Thomas, washed back, and running.
## Run: godot --path godot --windowed --resolution 960x600 -s res://tests/look_channels.gd -- <folder>

var m: Node3D
var part: Node3D
var to := ""

func _initialize() -> void:
	_go.call_deferred()

func _wait(seconds: float) -> void:
	await create_timer(seconds).timeout

## Stand at `from` and look at `at`, `up` metres over its ground.
func _look(from: Vector2, at: Vector2, up := 0.3) -> void:
	m.pos = Vector3(from.x, m.land.height(from.x, from.y), from.y)
	var d := at - from
	m.yaw = atan2(-d.x, -d.y)
	m.pitch = atan2(m.land.height(at.x, at.y) + up - m.pos.y - 1.62, d.length())

func _shot(name_: String, seconds := 1.5) -> void:
	await _wait(seconds)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(to.path_join(name_ + ".jpg"), 0.85)

func _dig(which: Array) -> void:
	for i: int in which:
		while not part.rules.open(i):
			part._dig(i, m.pos)

func _of(grip: String) -> Array:
	return range(part.rules.lengths.size()).filter(func(i: int) -> bool: return part.rules.lengths[i].grip == grip)

func _go() -> void:
	to = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(to)
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	m.mode = ""
	m.get_node("Manor")._yes()      # the first gathering is over
	m.hour = 11.0
	part = m.get_node("Channels")
	for i: int in part.rules.lengths.size():       # how it lies: the ground, the bed, the nearest tree
		var p: Vector2 = part._line(i, 0.5)
		var near: float = m.land.trees.reduce(func(a: float, t: Array) -> float: return minf(a, Vector2(t[1].x, t[1].z if t[1] is Vector3 else t[1].y).distance_to(p)), INF)
		print("%d %s %s ground %.2f floor %.2f river %.1f tree %.1f" % [i, part.rules.lengths[i].grip, p.snappedf(0.1), part._was(p), part._floor(i, 0.5), p.x - m.land.cx(p.y), near])
	_look(Vector2(9, -289), part.GATE, 0.8)
	await _shot("1-coming", 4.0)
	_look(Vector2(-0.5, -296.5), part.GATE, 0.7)
	await _shot("2-gate", 3.0)
	_look(Vector2(-6, -309), Vector2(-3, -330), 0.2)
	await _shot("3-silted")
	_look(Vector2(-19, -333), Vector2(-15.7, -337), -0.2)
	await _shot("4-bog")
	part._lend()
	_dig(_of("foot").slice(3))
	_look(Vector2(4.5, -299), Vector2(6, -303), 0.6)
	await _wait(9.0)
	await _shot("5-thomas")
	for w in 200:
		if part.stroke > 0.0:
			break
		await _wait(0.1)
	var him := Vector2(part.tomas.position.x, part.tomas.position.z)
	var ahead := Vector2(-sin(part.tomas.facing), -cos(part.tomas.facing))
	_look(him + ahead * 2.2 + ahead.orthogonal() * 2.2, him + ahead * 0.6, 0.7)
	for k in 6:
		await _shot("6-stroke-%d" % k, 0.8)
	_look(Vector2(12.5, -297.2), Vector2(9, -300.4), -0.6)
	await _shot("7-dug")
	var near: Array = _of("near")
	_dig([near[0]])
	_look(Vector2(-3.5, -338.5), Vector2(0.6, -341), -0.2)
	await _shot("8-let-in", 1.6)
	await _shot("9-washed", 1.2)
	near.reverse()
	_dig(_of("foot") + near)
	await _wait(35.0)
	_look(Vector2(0.2, -329), Vector2(-2.2, -323), -0.5)
	await _shot("10-near-runs")
	var bog: Array = _of("bog")
	bog.reverse()
	_dig(bog)
	await _wait(45.0)
	_look(Vector2(-12, -331), Vector2(-15.2, -326), -0.5)
	await _shot("11-bog-runs")
	_look(Vector2(10, -302), Vector2(16, -297.6), -0.4)
	await _shot("12-outfall")
	_look(Vector2(-3.5, -309), Vector2(7, -301.5), -0.3)
	await _shot("13-all")
	quit()
