extends SceneTree
## Pictures of Bram's overgrown way: each thicket as it stands, half cut, open to a horse and cleared, then Bram.
## Run: godot --path godot --windowed --resolution 960x600 -s res://tests/look_thicket.gd -- <folder> [1 to 8, bram ...]

const Worker := preload("res://tests/worker.gd")
var g: Node3D
var th: Node3D
var a := OS.get_cmdline_user_args()

func _initialize() -> void:
	_go.call_deferred()

func _go() -> void:
	seed(3)
	g = load("res://main.tscn").instantiate()
	root.add_child(g)
	var w := Worker.new()
	w.job = Callable(self, "_play")
	g.add_child(w)
	await w.done
	quit()

func _shot(name_: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(a[0].path_join(name_ + ".jpg"), 0.88)

## Stand `u` towards the gap and `z` along the way from the middle of thicket `i`, and look at another such place.
func _see(w: Node, i: int, u: float, z: float, at: Vector3, name_: String) -> void:
	var s: Dictionary = th.spots[i]
	var p: Vector3 = s.at * Vector3(-s.side * u, 0, z)
	await w.stand(p.x, p.z)
	await w.face(s.at * Vector3(-s.side * at.x, at.y, at.z))
	await w.wait(0.4)
	await _shot(name_)

func _play(w: Node) -> void:
	await w.click()
	await w.have("billhook")
	g.hour = 11.0
	th = g.parts.filter(func(p: Node) -> bool: return p.name == "Thicket")[0]
	for i: int in th.spots.size():
		if a.size() > 1 and not str(i + 1) in a:
			continue
		var s: Dictionary = th.spots[i]
		var name_ := "%d-%s" % [i + 1, s.kind]
		await _see(w, i, 0.75, -4.6, Vector3(0.9, 0.7, 0), name_ + "-a")
		for n: Node3D in s.clumps.duplicate():
			for k in 3:
				if th.clumps.has(n) and th.clumps[n].lane:
					th.hack(n)
		await w.wait(1.4)
		await _see(w, i, 0.75, -3.0, Vector3(0.6, 0.6, 0), name_ + "-b")
		for n: Node3D in s.clumps.duplicate():
			while th.clumps.has(n) and (th.clumps[n].lane or th.clumps[n].tie):
				th.hack(n)
		for k in 6:
			if not th._aside(i):
				th._heave(i)
		await w.wait(1.8)
		await _see(w, i, 0.75, -4.6, Vector3(0.9, 0.7, 0), name_ + "-c")
		for n: Node3D in s.clumps.duplicate():
			while th.clumps.has(n):
				th.hack(n)
		await w.wait(1.8)
		await _see(w, i, 1.1, -1.7, Vector3(-0.4, 0.5, 0.1), name_ + "-d")
	if a.size() == 1 or "bram" in a:
		var way: PackedVector2Array = th.route()
		await w.stand(way[60].x, way[60].y)
		await w.face(Vector3(way[66].x, g.land.height(way[66].x, way[66].y) + 1.0, way[66].y))
		g.place.bram.position = Vector3(20, 0, 0)      # he may be on his way already, to where you were
		g.place.horse.position = Vector3(20, 0, 0)
		th.bringing = false
		th.walk = {}
		th.told_at = 0.0
		for k in 120:
			await w.wait(0.5)
			if th.walk and th.walk.said > 0.0:
				break
		await w.face(g.place.bram.position + Vector3(0, 1.3, 0))
		await w.wait(0.5)
		await _shot("bram")
