extends "res://tests/guide.gd"
## Checks the village and the church: everybody stands somewhere they can, keeps hours, answers, costs nothing when you
## are far away, and you can walk into the church and stand among them.
## Run: bash godot/tests/run.sh villagers

var v: Node3D

func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	line = m.get_node("Line")
	guide = m.get_node("Guide")
	v = m.get_node("Villagers")
	await wait(0.6)
	m.swap("")
	m.get_node("Manor").skip()
	m.hour = 10.0
	await _village()
	await _church()
	print("failures ", bad)
	quit(bad)

## Is there room for a body here, taking no notice of the body itself?
func _room(f: Node3D) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.2
	s.height = 1.2
	q.shape = s
	q.transform.origin = f.global_position + Vector3(0, 1.05, 0)
	q.collision_mask = 1
	return m.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func _village() -> void:
	check("far off nobody stirs", not v.near and v.folk.values().all(func(f: Node3D) -> bool: return f.process_mode == Node.PROCESS_MODE_DISABLED))
	guide.go("village")
	await wait(1.0)
	check("near, they do", v.near)
	var out: Array = v.folk.keys().filter(func(n: String) -> bool: return not n.begins_with("church") and n != "widow")
	var women: int = out.filter(func(n: String) -> bool: return v.folk[n].woman and not n.begins_with("child")).size()
	var men: int = out.filter(func(n: String) -> bool: return not v.folk[n].woman and not n.begins_with("child")).size()
	check("%d women and %d men about the village" % [women, men], women >= 6 and women > men)
	for n: String in out:
		var f: Node3D = v.folk[n]
		var p: Vector3 = f.global_position
		check("%s stands on dry ground with nothing through him" % n, f.visible and m.land.water_depth(p.x, p.z) < 0.02 and (_room(f) or f.pose != ""))
	for n: String in ["mercy", "giles", "anyone1", "child1", "noll"]:
		said("\\go " + n)
		await wait(0.4)
		var f: Node3D = v.folk[n]
		check("you can get beside %s (%.1f m)" % [n, f.global_position.distance_to(m.pos)], f.global_position.distance_to(m.pos) < 5.0)
	said("\\go mercy")
	await wait(0.4)
	m.get_node("Talker").quiet = 100.0
	v.speak = 100.0
	var f: Node3D = v.folk.mercy
	var d: Vector3 = f.global_position + Vector3(0, 1.2, 0) - m.cam.global_position
	m.yaw = atan2(-d.x, -d.z)
	m.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await wait(0.3)
	check("a click finds her (%s)" % m.target_kind, m.target_kind == "mercy")
	await _click()
	await wait(0.4)
	check("and she answers: %s" % (f.speech.text if f.speech else ""), f.speech != null and f.speech.text != "")
	var was: Vector3 = v.nag.position
	var kids: Vector3 = v.folk.child1.position
	var basket: Vector3 = v.folk.anyone1.position
	m.pos = Vector3(214, m.land.height(214, 215) + 0.05, 215)
	await wait(30.0)
	check("the cart goes along the lane, and follows the nag", v.nag.position.distance_to(was) > 8.0 and v.cart.position.distance_to(v.nag.position) < 4.5)
	check("the children run about", v.folk.child1.position.distance_to(kids) > 0.3)
	check("and the baskets go from door to door", v.folk.anyone1.position.distance_to(basket) > 2.0)
	var spoke := false
	v.speak = 0.0
	guide.go("hannah")
	for i in 80:
		await wait(0.25)
		spoke = spoke or v.folk.values().any(func(q: Node3D) -> bool: return q.talk > 0.0)
	check("somebody has something to say without being asked", spoke)
	m.hour = 22.0
	m.hour = 20.0
	m.pos = Vector3(130, m.land.height(130, 200) + 0.05, 200)
	m.yaw = PI * 0.5
	await wait(2.0)
	check("in the evening they are gone home", v.folk.values().all(func(q: Node3D) -> bool: return not q.visible))
	m.hour = 10.0
	await wait(1.5)

func _local(p: Vector3) -> Vector3:
	return v.church.affine_inverse() * p

## On your own feet, by keys, to a place in the church's own measure.
func _walk(x: float, z: float) -> bool:
	var to: Vector3 = v.church * Vector3(x, 0, z)
	Input.parse_input_event(_key(KEY_W, true))
	for i in 480:
		var d := Vector2(to.x - m.pos.x, to.z - m.pos.z)
		if d.length() < 0.35:
			break
		m.yaw = atan2(-d.x, -d.y)
		await physics_frame
	Input.parse_input_event(_key(KEY_W, false))
	await wait(0.2)
	return Vector2(to.x - m.pos.x, to.z - m.pos.z).length() < 0.6

func _key(k: Key, down: bool) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	return e

func _church() -> void:
	var out: Vector3 = v.church * Vector3(-7.6, 0, 2.2)
	m.pos = Vector3(out.x, m.land.height(out.x, out.z) + 0.05, out.z)
	await wait(1.0)
	check("you walk in by the porch", await _walk(0.0, 2.2))
	check("on to a floor (%.2f)" % _local(m.pos).y, absf(_local(m.pos).y - v.FLOOR) < 0.12 and v.in_church(m.pos))
	check("up the middle to the step", await _walk(0.0, -6.0))
	check("and in to the table", await _walk(0.0, -10.4))
	check("Hob stays out", m.get_node("Hob")._hush())
	check("and out again", await _walk(0.0, -6.0) and await _walk(0.0, 2.2) and await _walk(-7.0, 2.2) and not v.in_church(m.pos))
	var there := func() -> Array: return v.folk.keys().filter(func(n: String) -> bool: return (n.begins_with("church") or n == "widow") and v.folk[n].visible)
	m.yaw += PI
	await wait(1.0)
	check("on a Sunday there are nine (%d)" % there.call().size(), there.call().size() == 9)
	for n: String in there.call():
		var q := _local(v.folk[n].global_position)
		check("%s is in it, on the floor (%.2f)" % [n, q.y], absf(q.x) < 3.1 and q.z > -6.5 and q.z < 6.5 and absf(q.y - (v.FLOOR - v.folk[n].DROP[v.folk[n].pose] * v.folk[n].scale.y)) < 0.05)
	m.tale.day = 3
	m.tale.tell("day", {day = 3})
	m.hour = 10.0
	await wait(1.5)
	check("on another day five (%d), most of them women" % there.call().size(), there.call().size() == 5 and there.call().filter(func(n: String) -> bool: return v.folk[n].woman).size() >= 3)
