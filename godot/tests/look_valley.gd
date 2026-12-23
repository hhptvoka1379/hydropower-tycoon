extends SceneTree
## Pictures of the valley from set places, and how fast it draws. Runs the real game and moves you about in it.
## Run: godot --path godot --windowed --resolution 1440x900 -s res://tests/look_valley.gd -- <folder> all
##      Name views instead of "all" for just those. "walk" measures a walk through the whole valley at the
##      size of the MacBook it is played on. With --headless, "check" tries every way with your own body.

const VIEWS := {   # hour, x, z, look at, metres above your eyes
	"jam": [11.0, 9.6, 8.5, Vector3(-2, 0.4, -8), 0],
	"below": [10.0, 2.0, 30.0, Vector3(14, -0.6, 62), 0],
	"bog": [9.5, 10.0, -20.0, Vector3(-40, -1.0, -32), 0],
	"dry": [14.0, -26.0, 24.0, Vector3(-70, 0.6, 30), 0],
	"crossing": [10.5, 20.0, 18.0, Vector3(70, 2.6, 40), 0],
	"tower": [10.0, 24.0, 23.0, Vector3(226, 30, 262), 0],
	"lane": [11.5, 92.0, 72.0, Vector3(114, 9.0, 100), 0],
	"ford": [12.0, 42.0, 66.0, Vector3(24, -0.8, 74), 0],
	"village": [11.0, 183.0, 189.0, Vector3(206, 20, 236), 0],
	"church": [15.0, 206.0, 236.0, Vector3(226, 24, 262), 0],
	"mill": [10.0, 8.0, 226.0, Vector3(-18, 2.0, 262), 0],
	"sunken": [12.0, 78.0, -2.0, Vector3(97, 5.0, -32), 0],
	"cottage": [16.0, 158.0, -112.0, Vector3(172, 13.5, -128), 0],
	"door": [15.0, 160.0, -129.5, Vector3(170, 17.0, -127.5), 0],
	"oak": [13.0, 132.0, -180.0, Vector3(98, 17.0, -212), 0],
	"barn": [10.0, 136.0, -280.0, Vector3(150, 15, -296), 0],
	"hollow": [13.0, -128.0, -12.0, Vector3(-150, 9.0, -30), 0],
	"lookout": [10.0, -211.0, -72.0, Vector3(60, 0.0, 60), 0],
	"spring": [9.0, -116.0, -122.0, Vector3(-124, 9.5, -131), 0],
	"fold": [15.0, -150.0, -208.0, Vector3(-168, 13, -226), 0],
	"corn": [12.0, 128.0, 60.0, Vector3(190, 14, 10), 0],
	"wood": [11.0, 0.0, -80.0, Vector3(-6, 1.5, -108), 0],
	"jam2": [11.0, -22.0, -139.0, Vector3(-42, 1.0, -150), 0],
	"overgrown": [12.0, 17.0, -118.5, Vector3(-2, 2.0, -126), 0],
	"bog3": [10.0, 21.0, -347.0, Vector3(-50, 1.0, -372), 0],
	"road": [10.0, 200.0, 151.0, Vector3(262, 27.0, 132), 0],
	"gate": [15.0, 277.5, 125.0, Vector3(420, 12.0, 90), 0],
	"jam3": [14.0, 32.0, -310.0, Vector3(13, 1.4, -330), 0],
	"jam4": [9.0, 1.0, -458.0, Vector3(-16, 2.2, -480), 0],
	"withies": [16.0, 10.0, 172.0, Vector3(-30, 1.0, 168), 0],
	"ditch": [14.0, -6.0, 22.0, Vector3(-20, -0.5, 14), 0],
	"ditches": [14.0, -4.0, 24.0, Vector3(-30, -1.0, 24), 9],
	"across": [11.0, -34.0, -88.0, Vector3(-39, 0.2, -98), 0],
	"across2": [11.0, 2.0, -226.0, Vector3(-11, 0.8, -212), 0],
	"heron": [10.0, -97.5, -376.5, Vector3(-86, 7.5, -372), 0],
	"bird": [10.0, -86.0, -364.0, Vector3(-77, 7.0, -369), 0],
	"bound": [15.0, 30.0, -238.5, Vector3(33, 2.6, -238), 0],
	"hurdles": [16.0, 37.0, 127.0, Vector3(41, 0.8, 131), 0],
	"dawn": [6.4, 10.0, -12.0, Vector3(-12, 0.6, -60), 0],
	"dusk": [18.6, 44.0, 112.0, Vector3(10, 1.0, 170), 0],
	"above": [12.0, 60.0, 120.0, Vector3(-20, 0.0, -60), 70],
	"above2": [12.0, 120.0, 330.0, Vector3(190, 10.0, 200), 45],
	"above3": [12.0, 10.0, -250.0, Vector3(-10, 0.0, -420), 60],
}
var m: Node3D

func _initialize() -> void:
	var t := Time.get_ticks_msec()
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	print("built in %d ms" % (Time.get_ticks_msec() - t))
	_go()

func _go() -> void:
	var a := OS.get_cmdline_user_args()
	for w in a:                    # "healed=0.5": the meadows by the first jam, that far back to health
		if w.begins_with("healed="):
			m.place.sites[0].opened = true
			for i in 60:
				m._water(0.5)
			m.land.heal("parched", float(w.trim_prefix("healed=")))
			m.land.heal("drowned", float(w.trim_prefix("healed=")))
	a = Array(a).filter(func(w: String) -> bool: return not w.begins_with("healed="))
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(3420, 2082))
	await process_frame
	m.swap("")
	if "check" in a:
		await _check()
		return
	if "walk" in a:
		await _walk()
		for id: String in m.place.timber:      # again, for what the valley costs without the first jam's timber
			m.place.timber[id].visible = false
			for b: Node3D in m.place.brush.get(id, []):
				b.visible = false
		await _walk()
	else:
		for name_: String in VIEWS if "all" in a else a.slice(1):
			await _shoot(name_, a[0])
	quit()

func _count() -> String:
	return "%d triangles, %d draw calls" % [Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)]

func _shoot(name_: String, dir: String) -> void:
	var v: Array = VIEWS[name_]
	m.set_process(false)
	m.set_physics_process(false)
	m.hands.visible = false
	m.pos = Vector3(v[1], m.land.height(v[1], v[2]) + v[4], v[2])
	var d: Vector3 = v[3] - (m.pos + Vector3(0, m.player.eye, 0))
	m.yaw = atan2(-d.x, -d.z)
	m.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	for i in 12:
		m.hour = v[0]
		m._process(0.03)
		await process_frame
	if name_ == "bird":        # held still a second and a half into his flight
		var heron: Node3D = m.place.buildings.get_children().filter(func(n: Node) -> bool: return "perches" in n)[0]
		heron.set_process(false)
		heron.position = heron.perches[0]
		heron._go(1)
		for i in 45:
			heron._process(1.0 / 30.0)
		var at := m.cam.global_position.direction_to(heron.global_position) as Vector3
		m.yaw = atan2(-at.x, -at.z)
		m.pitch = asin(at.y)
		m._process(0.03)
	var view := root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	var t := Time.get_ticks_usec()
	for i in 30:
		await process_frame
	t = Time.get_ticks_usec() - t
	await RenderingServer.frame_post_draw
	print("%s: %.1f ms (%.1f on the graphics card), %s" % [name_, t / 30000.0, RenderingServer.viewport_get_measured_render_time_gpu(view), _count()])
	root.get_texture().get_image().save_jpg(dir.path_join(name_ + ".jpg"), 0.88)

## Up the pack-horse way from the mill to the furthest jam, then the lane from the stream to the village.
func _walk() -> void:
	m.hour = 10.0
	var ways: Array = m.land.layout.lines
	var times: Array[float] = []
	var most := [0.0, 0.0]
	var up: PackedVector2Array = m.land.curve(ways[0].points)
	up.reverse()
	for line: PackedVector2Array in [up.slice(90, 860), m.land.curve(ways[1].points)]:
		var i := 0.0
		for settle in 90:          # arriving is not walking
			m.player.position = Vector3(line[0].x, m.land.height(line[0].x, line[0].y), line[0].y)
			await process_frame
		while i < line.size() - 6:
			var p := line[int(i)].lerp(line[int(i) + 1], fmod(i, 1.0))
			var to := line[int(i) + 5] - p
			m.player.position = Vector3(p.x, m.land.height(p.x, p.y), p.y)
			m.player.velocity = Vector3.ZERO
			m.yaw = lerp_angle(m.yaw, atan2(-to.x, -to.y), 0.05)
			m.pitch = -0.04
			var t := Time.get_ticks_usec()
			await process_frame
			var dt := (Time.get_ticks_usec() - t) / 1e6
			times.append(dt)
			if dt > 0.04:
				print("  %.0f ms at %s" % [dt * 1000.0, p.round()])
			most[0] = maxf(most[0], Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
			most[1] = maxf(most[1], Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			i += minf(dt, 0.1) * 9.0
	var sum := 0.0
	for t in times:
		sum += t
	times.sort()
	print("walk at %s: %.2f ms on average, %.2f ms for the slowest hundredth, %.1f ms at worst; at most %d triangles and %d draw calls" % [root.size, sum / times.size() * 1000.0, times[int(times.size() * 0.99)] * 1000.0, times[-1] * 1000.0, most[0], most[1]])

var bad := 0

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1

## The hay meadows are watered, the ways stay dry when the stream runs, timber has room, and the upper jams hold.
func _waters(land: Node3D) -> void:
	var was: float = land.low_y
	land.set_levels(land.pool_y, -0.8)       # as it runs once the first jam is open
	for a: Dictionary in land.layout.areas:
		if a.kind not in ["meadow", "dry"]:
			continue
		var good := 0
		for l: Dictionary in land.layout.lines:
			if not l.has("bed"):
				continue
			var line: PackedVector2Array = land.curve(l.points)
			if not Geometry2D.is_point_in_polygon(line[line.size() / 2], land._ring(a.points)):
				continue
			var least := INF
			for p in line:
				least = minf(least, land.water_depth(p.x, p.y))
			var mouth := line[0]
			check("the channel from %s starts in the river, falls away from it and holds water all along (%.2f m)" % [l.points[0], least],
				absf(mouth.x - land.cx(mouth.y)) < 8.0 and l.bed[1] < l.bed[0] and least > 0.1)
			good += 1
		check("the meadow at %s has a channel (%d)" % [a.points[0], good], good > 0)
	var wet := []
	for l: Dictionary in land.layout.lines:
		if l.kind in ["hedge", "ditch", "rill"]:
			continue
		for p: Vector2 in land.curve(l.points):
			if land.EDGE.has_point(p) and land.water_depth(p.x, p.y) > 0.02 and p.distance_to(land.spot("bridge")) > 13.0 and p.distance_to(land.spot("ford")) > 13.0:
				wet.append(p.round())
	check("no way is under water when the stream runs %s" % [wet.slice(0, 4)], wet.is_empty())
	land.set_levels(land.pool_y, was)
	var high := -INF
	for z in range(12, 250):
		for k in range(-8, 9):
			high = maxf(high, land.height(land.cx(z) + k * 0.5, z))
	check("the middle 8 m of the bed is low enough for timber down to the mill (%.2f)" % high, high < -1.0)
	for i in range(1, land.layout.jams.size()):
		var z: float = land.layout.jams[i][1]
		var j: RefCounted = land.Jam.new()
		j.setup(func(x: float, zz: float) -> float: return land.height(x, zz) - land.fall(z), land.cx(z), z)
		j.build(land.UPPER[i - 1])
		check("jam %d holds its pool: lowest crest %.2f, water %.2f" % [i + 1, j.crests().min(), j.FULL], j.crests().min() > j.FULL)

## Can something a metre and a fifth wide, that wades no deeper than its knees and takes no slope steeper than 6 in 10,
## come to the second jam's pile from anywhere round about? `open` is how many streams run.
func _horse_ways(open: int) -> Vector2:
	var land: Node3D = m.land
	for i in 4:
		land.set_levels(-0.8 if i < open else -0.2, -0.8 if i < open else -1.12, i)
	const S := 0.5
	var box := Rect2(-130, -262, 190, 280)
	var w := int(box.size.x / S)
	var h := int(box.size.y / S)
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = CapsuleShape3D.new()
	q.shape.radius = 0.6
	q.shape.height = 1.25
	q.collision_mask = 1
	var space := m.get_world_3d().direct_space_state
	var free := func(k: int) -> bool:
		var x: float = box.position.x + (k % w) * S
		var z: float = box.position.y + (k / w) * S
		q.transform = Transform3D(Basis(), Vector3(x, land.height(x, z) + 1.22, z))
		return land.water_depth(x, z) <= 0.55 and space.intersect_shape(q, 1).is_empty()
	var goal: Vector2 = Vector2(m.place.sites[1].pile_at.x, m.place.sites[1].pile_at.z)
	var seen := PackedByteArray()
	seen.resize(w * h)
	var todo: Array[int] = []
	for k in w * h:
		if (k % w in [0, w - 1] or k / w in [0, h - 1]) and free.call(k):
			seen[k] = 1
			todo.append(k)
	var i := 0
	while i < todo.size():
		var k := todo[i]
		i += 1
		var at := box.position + Vector2(k % w, k / w) * S
		if at.distance_to(goal) < 9.0:
			return at
		for step: int in [-1, 1, -w, w]:
			var n := k + step
			if n < 0 or n >= w * h or absi(n % w - k % w) > 1 or seen[n]:
				continue
			var to := box.position + Vector2(n % w, n / w) * S
			if absf(land.height(to.x, to.y) - land.height(at.x, at.y)) < 0.6 * S and free.call(n):
				seen[n] = 1
				todo.append(n)
	return Vector2.INF

func _second_jam(land: Node3D) -> void:
	for open: int in [1, 2, 4]:
		var in_ := _horse_ways(open)
		check("a horse cannot come to the second jam round the old way, with %d of the jams open %s" % [open, "" if in_ == Vector2.INF else in_], in_ == Vector2.INF)
	for i in 4:
		land.set_levels(-0.2, -1.12, i)
	for f: Array in land.layout.fallen:       # you climb over at the bank, going up the stream
		var over := []
		for t: float in [0.12, 0.18, 0.24, 0.3, 0.78, 0.84, 0.9]:
			var a := Vector2(f[0], f[1]).lerp(Vector2(f[2], f[3]), t)
			m.pos = Vector3(a.x, land.height(a.x, a.y + 2.5) + 0.05, a.y + 2.5)
			for i in 200:
				await physics_frame
				m.player.step(1.0 / 60.0, Vector3(0, 0, -2.5))
				if m.pos.z < a.y - 1.5:
					over.append(roundi(a.x))
					break
		check("you can climb over the fallen tree at %s, at x %s" % [f, over], not over.is_empty())
		var a := Vector2(f[0], f[1]).lerp(Vector2(f[2], f[3]), 0.6)
		var least := INF        # and timber goes under
		for i in 21:
			var x: float = land.cx(a.y) - 4.0 + i * 0.4
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, 0, a.y - 1.2), Vector3(x, 0, a.y + 1.2), 1)
			for y in 30:
				q.from.y = land.fall(a.y) - 0.8 + y * 0.05
				q.to.y = q.from.y
				if not m.get_world_3d().direct_space_state.intersect_ray(q).is_empty():
					least = minf(least, y * 0.05)
					break
		check("timber floats under it: %.2f m clear of the running stream" % least, least >= 0.45)

## The meadows by the first jam come back over a day or two, by the tale's own clock.
func _come_back(land: Node3D) -> void:
	var t: RefCounted = m.tale
	check("the parched meadow starts dry", land.eased.parched == 0.0 and land._drains.size() == 3 and land._drains.all(func(d: Array) -> bool: return d[1].mesh == null))
	m.hour = 12.0
	t.tell("running", {jam = 0})
	land._come_back()
	m.hour = 13.5
	land._come_back()
	var far: float = land._drains[0][2] / land._drains[0][0].size()
	check("an hour and a half after the stream runs, water is some way along the ditches (%.2f)" % far, far > 0.2 and far < 0.9)
	t.day += 1
	land._come_back()
	check("a day later they are full, and the grass is over half way (%.2f, %.2f)" % [land.eased.parched, land.eased.drowned], land._drains.all(func(d: Array) -> bool: return d[2] == d[0].size()) and land.eased.parched > 0.5 and land.eased.parched < 1.0 and land.eased.drowned > 0.5)
	t.day += 1
	land._come_back()
	check("and after two days both meadows are whole", land.eased.parched == 1.0 and land.eased.drowned == 1.0)

func _check() -> void:
	var land: Node3D = m.land
	m.set_process(false)
	m.set_physics_process(false)
	check("the first jam is where it was", land.spot("jam") == Vector2(0, -2) and absf(land.cx(-2.0)) < 0.001)
	check("the horse stands within 15 m of it", land.spot("horse").distance_to(land.spot("jam")) < 15.0)
	for i in land.layout.jams.size():
		var j: Array = land.layout.jams[i]
		var x: float = land.cx(j[1])
		check("jam %d lies on the river, deep above and nearly dry below (%.2f, %.2f m)" % [i + 1, land.water_depth(land.cx(j[1] - 12.0), j[1] - 12.0), land.water_depth(land.cx(j[1] + 12.0), j[1] + 12.0)],
			absf(x - j[0]) < 1.5 and land.water_depth(land.cx(j[1] - 12.0), j[1] - 12.0) > 0.8 and land.water_depth(land.cx(j[1] + 12.0), j[1] + 12.0) < 0.35)
	var body := CapsuleShape3D.new()
	body.radius = 0.28
	body.height = 1.25
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = body
	q.collision_mask = 1
	for l: Dictionary in land.layout.lines:
		if l.kind in ["hedge", "ditch", "rill"]:
			continue
		var line: PackedVector2Array = land.curve(l.points)
		var blocked := []
		var wet := []
		var steep := 0.0
		var last := line[0]
		for p in line:
			if not land.EDGE.has_point(p):
				continue
			m.pos = Vector3(p.x, land.height(p.x, p.y), p.y)
			await physics_frame
			q.transform = Transform3D(Basis(), m.pos + Vector3(0, 1.12, 0))
			var bridge: bool = p.distance_to(land.spot("bridge")) < 13.0 or p.distance_to(land.spot("ford")) < 13.0 or p.distance_to(land.spot("gate")) < 4.0
			bridge = bridge or land.stiles.any(func(t: Transform3D) -> bool: return Vector2(t.origin.x, t.origin.z).distance_to(p) < 1.6)
			bridge = bridge or land.thickets.any(func(t: Array) -> bool: return Vector2(t[1].origin.x, t[1].origin.z).distance_to(p) < 3.5)
			if not bridge and not m.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
				blocked.append(p.round())
			if land.water_depth(p.x, p.y) > 0.02 and not bridge:
				wet.append(p.round())
			if absf(p.x - land.cx(p.y)) > 9.0 and p != last:
				var rise := absf(land.height(p.x, p.y) - land.height(last.x, last.y)) / p.distance_to(last)
				steep = maxf(steep, rise)
				if rise > 0.5:
					blocked.append("steep at %s" % p.round())
			last = p
		check("the %s from %s to %s is clear, dry and never steeper than 1 in 2 (%.2f) %s %s" % [l.kind, l.points[0], l.points[-1], steep, blocked.slice(0, 4), wet.slice(0, 4)], blocked.is_empty() and wet.is_empty() and steep < 0.5)
	for a: Dictionary in land.layout.areas:      # every hedged field has a way in
		if a.get("hedge", false):
			var ring: PackedVector2Array = land._ring(a.points)
			var ways_in: int = (land.gates + land.stiles).filter(func(t: Transform3D) -> bool:
				for i in ring.size():
					var at := Vector2(t.origin.x, t.origin.z)
					if at.distance_to(Geometry2D.get_closest_point_to_segment(at, ring[i], ring[(i + 1) % ring.size()])) < 1.5:
						return true
				return false).size()
			check("the %s at %s has a gate or stile (%d)" % [a.kind, a.points[0], ways_in], ways_in > 0)
	print("%d gates, %d stiles" % [land.gates.size(), land.stiles.size()])
	_waters(land)
	await _second_jam(land)
	_come_back(land)
	for i in land.thickets.size():
		var t: Transform3D = land.thickets[i][1]
		m.pos = t.origin
		await physics_frame
		var room := [0.0, 0.0]       # the widest way past for a person, and for a horse
		for who in 2:
			body.radius = [0.28, 0.6][who]
			for k in 38:
				q.transform = Transform3D(Basis(), t * Vector3(-land.thickets[i][2] * k * 0.1, 1.22, 0))
				if m.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
					room[who] += 1
		body.radius = 0.28
		check("thicket %d lets you by but not a horse %s" % [i + 1, room], room[0] > 0 and room[1] == 0)
	var space: PhysicsDirectSpaceState3D = m.get_world_3d().direct_space_state
	var c: Vector2 = land.spot("cottage")
	var house := Transform3D(Basis(Vector3.UP, -0.5), Vector3(c.x, land.height(c.x, c.y) - 0.05, c.y))
	m.pos = house.origin + Vector3(-9, 0, 0)
	await physics_frame
	var stuck := []
	for i in 12:
		q.transform = Transform3D(Basis(), house * Vector3(-4.6 + i * 0.3, 1.22, 2.65))
		if not space.intersect_shape(q, 1).is_empty():
			stuck.append(i)
	check("you can walk in at the cottage door %s" % [stuck], stuck.is_empty())
	var b: Vector2 = land.spot("bridge")
	m.pos = Vector3(b.x + 12, 0, b.y)
	await physics_frame
	var holes := 0
	for i in 60:
		var x: float = land.cx(b.y) - 9.0 + i * 0.3
		var held := false
		for slip in [0.0, 0.1]:        # there are chinks between the planks
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x + slip, 1.2, b.y), Vector3(x + slip, -3, b.y), 1))
			held = held or (hit and absf(hit.position.y - 0.42) < 0.06)
		holes += 0 if held else 1
	check("the footbridge carries you from bank to bank", holes == 0)
	var lane := 0.0
	var line: PackedVector2Array = land.curve(land.layout.lines[1].points)
	for i in line.size() - 1:
		lane += line[i].distance_to(line[i + 1])
	print("stream to village %.0f m, %.1f minutes at 2.5 m/s" % [lane, lane / 150.0])
	print("failures ", bad)
	quit(1 if bad else 0)
