extends "res://tests/tour.gd"
## Checks that the world is solid and that the water can take you.
## Run: godot --headless --path godot --fixed-fps 60 -- --bare --body

func _ready() -> void:
	m = get_parent()
	_play.call_deferred()

## Walk from one place towards another for a while and say where that leaves you.
func walk(from: Vector2, to: Vector2, seconds: float) -> Vector3:
	await stand(from.x, from.y)
	await wait(0.3)
	m.yaw = atan2(from.x - to.x, from.y - to.y)
	await key(KEY_W, seconds)
	return m.player.position

func _play() -> void:
	await wait(0.5)
	await click()
	var land: Node3D = m.land
	var x0: float = m.place.jam.x0
	var p: Vector3
	p = await walk(Vector2(9.6, 8.0), Vector2(9.6, 20.0), 4.0)
	check("open ground is easy going (%.1f m in 4 s)" % (p.z - 8.0), p.z > 16.0)
	check("feet on the ground", absf(p.y - land.height(p.x, p.z)) < 0.12)
	var c: Vector2 = land.spot("cottage")
	p = await walk(c + Vector2(-9, 1), c, 5.0)
	check("the cottage wall stops you (%.1f m from its middle)" % Vector2(p.x, p.z).distance_to(c), Vector2(p.x, p.z).distance_to(c) > 2.4)
	var b := Vector2(m.place.bram.position.x, m.place.bram.position.z)
	p = await walk(b + Vector2(0, 3), b, 0.9)
	check("Bram is solid", Vector2(p.x, p.z).distance_to(b) > 0.5)
	p = await walk(Vector2(x0 - 1.0, 5.0), Vector2(x0 - 1.0, -10.0), 1.6)
	var foot := p
	check("the jam stops you or you climb it, never pass through (z %.1f, %.1f m up)" % [p.z, p.y - land.height(p.x, p.z)], p.z > -1.2 or p.y > -0.4)
	p = await walk(Vector2(x0, 5.0), Vector2(x0 + 12.0, 5.0), 6.0)
	check("you can walk out of the stream (height %.2f)" % p.y, p.y > -0.15)
	# onto the timber from the bank, over the big log's end
	var best := -9.0
	for z in [-3.4, -2.6, -1.8, -1.0]:
		p = await walk(Vector2(x0 + 9.5, z), Vector2(x0, z), 4.0)
		best = maxf(best, p.y - land.height(p.x, p.z))
	check("you can clamber onto the jam (%.1f m above the bed)" % best, best > 0.8)
	# the rush
	await stand(9.8, 6.0)
	m.surge = 1.0
	await wait(3.0)
	check("on the bank the rush leaves you be", not m.player.swept and m.player.position.distance_to(Vector3(9.8, 0, 6.0)) < 1.0)
	await wait(16.0)
	await stand(x0, 3.0)
	var pulls := 0
	for i in 8:
		var j: RefCounted = m.place.jam
		if m.place.jam.floods > 0:
			break
		var can: Array = j.logs.filter(func(q: Dictionary) -> bool: return j.effort(q) < 28.0)
		var low: Dictionary = can.reduce(func(q: Dictionary, r: Dictionary) -> Dictionary: return r if r.a.y + r.b.y < q.a.y + q.b.y else q)
		m._follow(m.place.take(low.id))
		pulls += 1
	var logs: int = m.drift.loose.size()
	var taken := false
	for i in 20:
		await wait(0.1)
		taken = taken or m.player.swept
	check("tearing at the base knocks you off your feet (%d logs loose)" % logs, taken and logs > 10)
	var t := 2.0
	while m.player.swept and t < 40.0:
		await wait(0.5)
		t += 0.5
	p = m.player.position
	check("it carries you %.0f m in %.0f s, and lets you go" % [p.z - 3.0, t], p.z > 12.0 and t < 30.0)
	check("you come up standing", absf(p.y - land.height(p.x, p.z)) < 0.5)
	var far := 0
	var lost := 0
	for l: RigidBody3D in m.drift.loose:
		var q := l.global_position
		far += 1 if q.z > 10.0 else 0
		lost += 1 if not q.is_finite() or q.y < land.height(q.x, q.z) - 1.0 or q.y > 6.0 else 0
	check("the timber goes down with the water (%d of %d past 10 m)" % [far, m.drift.loose.size()], far * 2 > logs)
	check("no log falls through the world or flies off", lost == 0)
	print("failures ", bad)
	get_tree().quit(1 if bad else 0)
