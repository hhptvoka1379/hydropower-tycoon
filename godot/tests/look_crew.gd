extends SceneTree
## Pictures of the crew about their work, with the true light.
## Run: godot --path godot --windowed --resolution 960x600 -s res://tests/look_crew.gd -- <folder>

var m: Node3D
var dir := ""

func _initialize() -> void:
	dir = OS.get_cmdline_user_args()[0]
	m = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(m)
	await process_frame
	_go()

func stand(x: float, z: float, at: Vector3) -> void:
	m.pos = Vector3(x, m.land.height(x, z) + 0.05, z)
	var d: Vector3 = at - (m.pos + Vector3(0, m.player.eye, 0))
	m.yaw = atan2(-d.x, -d.z)
	m.pitch = atan2(d.y, Vector2(d.x, d.z).length())

func wait(s: float) -> void:
	var until: float = m.played + s
	while m.played < until:
		m.hour = 11.0
		await process_frame

func shoot(name_: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(dir.path_join(name_ + ".jpg"), 0.85)
	print(name_, " she is at ", m.place.horse.position.snappedf(0.1), " lads at ", m.place.lads.map(func(l: Node3D) -> Vector3: return l.position.snappedf(0.1)))

func _go() -> void:
	var crew: Node3D = m.crew
	var place: Node3D = m.place
	m.swap("")
	m.hands.visible = false
	crew.rented = true
	for c: Dictionary in crew.lads:
		c.paid = true
	# On the pack path, going to another jam: Bram beside her.
	crew._put(place.horse, Vector2(20, -30))
	crew._put(place.bram, Vector2(21.4, -31.3))
	stand(27, -42, Vector3(20, 1.2, -34))
	crew.travel(2)
	await wait(2.5)
	stand(27, -42, place.horse.position + Vector3(0, 1.0, 0))
	await wait(0.4)
	await shoot("crew-path")
	# The two of them at a thicket.
	var t: Node = crew._thicket()
	if t and "spots" in t:
		var at: Transform3D = t.spots[2].at
		for k in 2:
			var p := at * Vector3(k - 0.5, 0, 3.5)
			crew._put(place.lads[k], Vector2(p.x, p.z))
		var eye := at * Vector3(2.0, 0, 6.5)
		stand(eye.x, eye.z, at * Vector3(0, 0.8, 0.5))
		await wait(1.0)
		for k in 2:
			crew.to_work(k)
		await wait(7.0)
		await shoot("crew-thicket")
		for n: Node3D in t.clumps.keys():         # and then all of it open
			while t.clumps.has(n):
				t.hack(n)
		for i in t.spots.size():
			for k in 8:
				if t.spots[i].bough:
					t._heave(i)
	# Each jam as you find them there, with a log on the way to the pile at the second.
	for i in [1, 2, 3]:
		var s: Node3D = place.sites[i]
		s.dress()
		crew._untie()
		place.bram.say("")
		var to: Vector2 = crew._stand_at(i)
		crew._put(place.horse, to)
		crew._put(place.bram, to + Vector2(1.4, -1.3))
		crew._arrived(i)
		for k in 2:
			crew._down_tools(k)
			crew.lads[k].yard = i
			crew._put(place.lads[k], crew._clear(i, k))
			place.lads[k].wade = false
		stand(to.x + (1.0 if i == 1 else 6.0), to.y + (8.0 if i == 1 else 11.0), Vector3(to.x + (2.0 if i == 1 else -2.0), s.up + 1.0, to.y))
		await wait(2.0)
		if i == 1:
			for p: Dictionary in s.jam.logs:
				if not p.brush and crew.Haul.fit_for_horse(crew.Haul.heft(p.long, p.r), 1):
					crew.tie(p.id, null)
					break
			await wait(6.0)
			crew.pull()
			await wait(3.0)
		await shoot("crew-jam%d" % (i + 1))
	quit()
