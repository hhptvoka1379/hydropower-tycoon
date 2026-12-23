extends SceneTree
## Your hands, the spade, the lever, a log's end and the satchel, in the real scene.
## Without a window it checks the rules of them: bash godot/tests/run.sh look_people
## With one it takes close pictures. Arguments: a folder, then any of: spade lever carry held bag stall

const Shape := preload("res://scripts/shape.gd")
const Pockets := preload("res://scripts/pockets.gd")
var m: Node3D
var out := ""
var bad := 0

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1

func _init() -> void:
	_go.call_deferred()

func _go() -> void:
	var a := OS.get_cmdline_user_args()
	var blind := DisplayServer.get_name() == "headless"
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_physics_process(false)
	m.swap("")                    # fold the sheet away
	await wait(40)
	m.set_process(false)          # it takes up the tool again every frame
	if blind:
		checks()
		m.queue_free()
		await wait(2)
		quit(bad)
		return
	out = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	for v: String in ["spade", "lever", "carry", "held", "bag", "stall"]:
		if a.size() == 1 or v in a:
			await call(v)
	quit()

func checks() -> void:
	var h: Node3D = m.hands
	var seen := []
	for i in 5:
		seen.append(h.next_tool())
	check("no spade until it is lent", "spade" not in seen and h.kit().size() == 4)
	h.take_back("spade")
	h.lend("scythe")
	check("nothing lent, nothing to take back, and no strange tools", h.lent.is_empty())
	h.lend("spade")
	check("lent, it comes into your hands", h.current() == "spade")
	h.use()
	check("the click that took it does not dig", h.swing == 0.0)
	settle()
	check("only the spade is seen", h.tools.keys().filter(func(t: String) -> bool: return h.tools[t].visible) == ["spade"])
	h.lend("spade")
	check("lent twice is still one spade", h.kit().count("spade") == 1)
	h.use()
	var off := 0.0
	var deep := INF
	var load_ := 0
	var strokes := 0.0
	while h.swing > 0.0:
		h.hold()              # as main does, every frame
		h.step(1.0 / 60.0, 0.0)
		strokes += 1.0 / 60.0
		var s: Transform3D = h.tools.spade.transform
		for g: Array in [["r", 0.0], ["l", 0.42]]:       # the middle of each fist against the shaft
			off = maxf(off, (h.hand[g[0]].transform * Vector3(0, -0.032, -0.084)).distance_to(s * Vector3(0, -g[1], 0)))
		deep = minf(deep, (Basis(Vector3.RIGHT, deg_to_rad(-33)) * (s * Vector3(0, -1.155, 0))).y)
		load_ += int(h.clod.visible)
	check("both hands stay on it (%.0f mm)" % (off * 1000.0), off < 0.03)
	check("it goes into the ground, eyes down (%.2f m below them)" % -deep, deep < -1.62 and deep > -1.9)
	check("earth comes up and is thrown", load_ > 15 and not h.clod.visible)
	check("a spadeful in under a second (%.2f)" % strokes, strokes < 1.05)
	check("it is remembered over the hill", m.tale.kept.lent == ["spade"])
	h.empty([Vector3.ZERO, Vector3.ZERO, 0.5], [Vector3.ZERO, Vector3.ZERO, 0.5])
	h.take_back("spade")
	check("taken back with your hands full", h.hidden_tool and h.current() == "rod" and m.tale.kept.lent.is_empty())
	h.hold()
	h.next_tool()
	h.lend("spade")
	h.next_tool()
	h.next_tool()
	h.take_back("spade")
	check("taken back while you hold another, you keep that one", h.current() == "billhook")
	h.next_tool()
	settle()
	h.use()
	var jump := 0.0
	var fist: Vector3 = h.hand.l.position
	var was: Vector3 = h.transform * fist
	while h.swing > 0.0:
		h.step(1.0 / 60.0, 0.0)
		jump = maxf(jump, (h.transform * fist).distance_to(was))
		was = h.transform * fist
	check("the lever's stroke has no jump in it (%.0f mm a frame)" % (jump * 1000.0), jump < 0.03 and h.position.length() < 0.001)
	for heavy: bool in [false, true]:
		h.carry(Vector3(0.2, -0.36, -0.62), 0.12, heavy, Vector3(0.3, 0, 1))
		settle()
		var near: float = h.hand.l.position.distance_to(h.hand.r.position)
		check("a %s end in both hands, a wrist either side" % ("heavy" if heavy else "light"), h.hidden_tool and h.strain == heavy and h.hand.l.position.x < h.hand.r.position.x and near < 0.6)
	var gap := 0.0
	var high := -INF
	var worst := ""
	for i in 24:          # whichever way it lies, both palms are on the bark
		var way := Vector3(sin(TAU * i / 24.0), 0, -cos(TAU * i / 24.0))
		for heavy: bool in [false, true]:
			h.carry(Vector3(0.2, -0.36, -0.62), 0.12, heavy, way)
			for s: String in ["l", "r"]:
				var p: Vector3 = h.want[s] * Vector3(0, -0.02, -0.07) - Vector3(0.2, -0.36, -0.62)
				h.hand[s].transform = h.want[s]
				h._bend(s, h.want_curl[s])
				var arm: Vector3 = h.want[s] * (h.bones[s].get_bone_pose(2) * Vector3(0, 0, 0.45))
				if arm.y > high:
					high = arm.y
					worst = "%s, %s hand, %d degrees" % ["heavy" if heavy else "light", s, i * 15]
				gap = maxf(gap, absf(p.slide(way).length() - 0.12))
				if not (h.want[s] as Transform3D).is_finite() or absf(h.want[s].basis.determinant() - 1.0) > 0.01:
					gap = INF
	check("palms on the bark whichever way it lies (%.0f mm off)" % (gap * 1000.0), gap < 0.005)
	check("and no sleeve before your eyes (%.2f m, %s)" % [high, worst], high < -0.2)
	h.hold()
	check("put down, the tool is back and your arms are steady", not h.hidden_tool and not h.strain)
	var peg := Node3D.new()
	m.add_child(peg)
	Pockets.hang(peg)
	var box: AABB = peg.get_child(0).transform * peg.get_child(0).get_aabb()
	check("the satchel hangs from its hook, true to size (%s)" % box.size, absf(box.end.y - 0.66) < 0.02 and box.position.y > -0.2 and box.size.x < 0.45 and box.size.z < 0.3)
	check("the purse is spoken in shillings when it is fat", Pockets.spoken(0) == "no pence" and Pockets.spoken(16) == "sixteen pence" and Pockets.spoken(23) == "twenty-three pence"
		and Pockets.spoken(24) == "two shillings" and Pockets.spoken(43) == "three shillings and seven pence" and Pockets.spoken(500) == "forty-one shillings and eight pence")

func wait(n: int) -> void:
	for i in n:
		await process_frame

func shot(name_: String) -> void:
	await wait(3)
	await RenderingServer.frame_post_draw
	var im := root.get_texture().get_image()
	im.resize(1100, 1100 * im.get_height() / im.get_width(), Image.INTERPOLATE_LANCZOS)
	im.save_jpg(out.path_join(name_ + ".jpg"), 0.85)

func ground(x: float, z: float, y: float) -> Vector3:
	return Vector3(x, m.land.height(x, z) + y, z)

func stand(from: Vector3, at: Vector3, hour := 11.0) -> void:
	m.weather.show_hour(hour)
	m.cam.position = from
	m.cam.look_at(at)

func settle() -> void:
	for i in 40:
		m.hands.step(0.05, 0.0)

## Click, and stop the stroke at each of these shares of it.
func stroke(name_: String, at: Array) -> void:
	await shot(name_)
	m.hands.use()
	for u: float in at:
		while 1.0 - m.hands.swing < u:
			m.hands.step(0.01, 0.0)
		await shot("%s_%02d" % [name_, roundi(u * 100)])

func spade() -> void:
	stand(ground(10.5, 9.5, 1.6), ground(12.8, 9.5, 0.0))
	m.hands.lend("spade")
	settle()
	await stroke("spade", [0.16, 0.36, 0.56, 0.76, 0.88])
	m.hands.take_back("spade")

func lever() -> void:
	stand(ground(10.5, 9.5, 1.6), ground(14.0, 9.5, 0.4))
	while m.hands.current() != "lever":
		m.hands.next_tool()
	settle()
	await stroke("lever", [0.3, 0.5, 0.8])

func carry() -> void:
	stand(ground(10.5, 9.5, 1.6), ground(16.0, 9.5, 0.6))
	var log_ := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.height = 1.6
	log_.mesh = mesh
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.3, 0.22, 0.15)
	log_.material_override = bark
	m.cam.add_child(log_)
	for it: Array in [["light", 0.08, false, 0.0], ["heavy", 0.18, true, 0.0], ["askew", 0.13, true, 0.5]]:
		var at := Vector3(0.24, -0.5, -0.82)
		mesh.top_radius = it[1]
		mesh.bottom_radius = it[1]
		var way := Vector3(-sin(it[3]), 0, -cos(it[3]))
		log_.basis = Basis(way.cross(Vector3.UP), way, Vector3.UP)
		log_.position = at + way * 0.65
		m.hands.carry(at, it[1], it[2], way)
		settle()
		await shot("carry_" + it[0])
	log_.queue_free()
	m.hands.hold()

## Real logs in the running game: it needs the change to main.gd in the report.
func held() -> void:
	m.set_process(true)
	m.set_physics_process(true)
	for it: Array in [["light", 60.0, 160.0], ["heavy", 230.0, 340.0]]:
		var fit: Array = m.place.jam.logs.filter(func(q: Dictionary) -> bool:
			var kg: float = m.Haul.heft(q.long, q.r)
			return kg > it[1] and kg < it[2])
		if fit.is_empty():
			print("no log to hold: ", it[0])
			continue
		m.place.cut_all(fit[0].id)
		var b: RigidBody3D = m.place.take(fit[0].id).body
		b.remove_meta("shove")
		b.global_transform = Transform3D(Basis(Vector3.BACK, Vector3.RIGHT, Vector3.UP), ground(10.0, 14.0, 0.4))
		b.linear_velocity = Vector3.ZERO
		await create_timer(1.5).timeout
		m.pos = ground(10.0 + float(b.get_meta("half")) + 0.8, 14.0, 0.0)
		m.yaw = PI * 0.5
		m.pitch = -0.3
		m.held = m.drift.hold(b, m.pos, m._hand_at)
		m.player.add_collision_exception_with(b)
		for v: Array in [["", 0.5, -0.3], ["_level", 0.5, 0.0], ["_aside", 0.85, -0.35], ["_other", 0.2, -0.35], ["_trail", -0.25, -0.5]]:
			m.yaw = PI * v[1]
			m.pitch = v[2]
			await create_timer(1.5).timeout
			await shot("held_" + it[0] + v[0])
		print("%s: %.0f kg, held %s, pace %.2f" % [it[0], m.drift.kg(b), not m.held.is_empty(), m.Haul.pace(m.drift.kg(b))])
		m._let_go()
		b.global_position.y = -30.0
	m.set_process(false)
	m.set_physics_process(false)

func bag() -> void:
	stand(ground(10.5, 9.5, 1.6), ground(16.0, 9.5, 0.6))
	m.pockets.open = true
	m.pockets.satchel = true
	m.hands.empty([Vector3(-0.348, -0.142, -0.436), Vector3(25, -8, 92), 0.36], [Vector3(0.348, -0.142, -0.436), Vector3(25, 8, -92), 0.36], true)
	settle()
	for i in 40:
		m.pockets.step(0.05)
	await shot("bag")
	m.pockets.open = false
	for i in 40:
		m.pockets.step(0.05)
	m.hands.hold()

func stall() -> void:
	m.hands.visible = false
	var s: Node3D = m.place.satchel
	if s.get_child_count() > 2:          # still the old box, and two rods for its strap: see the report
		for c in s.get_children() + [s.get_parent().get_child(s.get_index() + 1), s.get_parent().get_child(s.get_index() + 2)]:
			if c is MeshInstance3D:
				c.visible = false
		Pockets.hang(s)
		Shape.rod(s, Vector3(0, 0.65, -0.12), Vector3(0, 1.05, -0.12), 0.008, 0.008, Color(0.2, 0.2, 0.21), 5)
	for v: Array in [["stall_near", Vector3(0.25, 0.25, 0.95), 11.0], ["stall", Vector3(-0.9, 0.35, 2.4), 11.0], ["stall_dusk", Vector3(0.4, 0.3, 1.4), 19.6]]:
		stand(s.to_global(v[1]), s.global_position, v[2])
		await shot(v[0])
