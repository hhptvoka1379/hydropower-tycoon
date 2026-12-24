extends SceneTree
## Every modelled person there is, on bare ground: every call on them, their feet, hands, eyes and coat, and what
## fourteen of them cost. Run: bash godot/tests/run.sh figures

const Folk := preload("res://scripts/folk.gd")
const Figure := preload("res://scripts/figure.gd")
const DT := 1.0 / 60.0
var bad := 0
var land: Node3D
var cam: Camera3D

class Slope extends Node3D:
	var steep := 0.0
	func height(x: float, z: float) -> float:
		return (z * 0.18 + 0.1 * sin(x * 2.0)) * steep

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1

func _init() -> void:
	_go.call_deferred()

func _go() -> void:
	seed(3)
	land = Slope.new()
	root.add_child(land)
	cam = Camera3D.new()
	root.add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.6, -6), Vector3(0, 1, 0))
	await process_frame
	var t0 := Time.get_ticks_usec()
	Figure._scene("joan")
	print("     reading Joan from the disk: %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	var names: Array = Folk.WHO.keys()
	var made := names.filter(func(n: String) -> bool: return Figure.has(n))
	check("Joan is there", "joan" in made)
	for n: String in names + ["juno", "a stranger"]:
		_calls(n)
	for n: String in names + ["a stranger"]:
		_grounded(n)
	for n: String in made:
		_shape(n)
		_walks(n)
		_turns(n)
		_smooth(n)
		_looks(n)
		_holds(n)
		_coat(n)
	_season()
	_crowd(made)
	await _valley()
	quit(bad)

func one(who: String) -> Node3D:
	var f := Folk.at(land, 0, 0)
	f.be(who)
	f.set_process(false)
	return f

func run(f: Node3D, secs: float, each := Callable()) -> void:
	for i in roundi(secs / DT):
		f._process(DT)
		if each.is_valid():
			each.call()

func bone(f: Node3D, b: String) -> Transform3D:
	var sk: Skeleton3D = f.figure.bones
	return sk.global_transform * sk.get_bone_global_pose(sk.find_bone(b))

func sound(f: Node3D) -> bool:
	if f.figure == null:
		return true
	var sk: Skeleton3D = f.figure.bones
	for b in sk.get_bone_count():
		var t := sk.get_bone_global_pose(b)
		if not t.is_finite() or t.origin.length() > 4.0 or absf(t.basis.determinant() - 1.0) > 0.12:
			return false
	return true

func _calls(who: String) -> void:
	var f := one(who)
	var all := true
	f.say("Is this your doing, or are you only looking at it?")
	run(f, 0.5)
	all = all and sound(f) and f.speech.text != ""
	f.turn_to(Vector3(3, 0, 1))
	run(f, 1.0)
	f.go(1.5, 0.5)
	all = all and f.moving()
	f.speed = 1.6
	run(f, 2.5)
	all = all and sound(f) and not f.moving() and Vector2(f.position.x - 1.5, f.position.z - 0.5).length() < 0.15
	f.habit = 1
	f.look = 0.4
	if who != "juno":
		f.give_rod()
		f.wade = true
		run(f, 2.0)
		all = all and sound(f)
		f.go(0, 0)
		run(f, 1.0)
		all = all and sound(f)
		f.wade = false
		f.rod = null
		f.lean = 1.0
		run(f, 1.0)
		all = all and sound(f)
		f.lean = 0.0
		var log_ := Node3D.new()
		land.add_child(log_)
		log_.position = f.position + Vector3(0, 0.95, -0.4)
		f.carry(log_, Vector3.ZERO, Vector3.FORWARD)
		run(f, 1.0)
		all = all and sound(f)
		log_.free()
		run(f, 0.5)
		f.let_go()
	f.coat(false)
	f.coat(true)
	f.position = Vector3(40, 0, 40)
	run(f, 0.5)
	check("%s answers every call%s" % [who, "" if f.figure else " (the old body)"], all and sound(f))
	f.free()

## The lowest point of the skin against the ground right under it, as he goes down a slope and then stands.
func _grounded(who: String) -> void:
	var f := one(who)
	var mesh: MeshInstance3D = f.figure.near_mesh if f.figure else f.bones.get_child(0)
	var s := mesh.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = s[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = s[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = s[Mesh.ARRAY_WEIGHTS]
	var per := ids.size() / v.size()
	var sk: Skeleton3D = mesh.get_node(mesh.skeleton)
	var binds: Array[int] = []
	for b in mesh.skin.get_bind_count():
		binds.append(sk.find_bone(mesh.skin.get_bind_name(b)) if mesh.skin.get_bind_name(b) != &"" else mesh.skin.get_bind_bone(b))
	var low := []
	for i in v.size():
		if v[i].y < 0.05:
			low.append(i)
	var gap := func() -> float:
		var least := INF
		for i: int in low:
			var p := Vector3.ZERO
			for j in per:
				if w[i * per + j] > 0.0:
					p += w[i * per + j] * (sk.get_bone_global_pose(binds[ids[i * per + j]]) * mesh.skin.get_bind_pose(ids[i * per + j]) * v[i])
			p = sk.global_transform * p
			least = minf(least, p.y - land.height(p.x, p.z))
		return least
	land.steep = 1.0
	f.position = Vector3(0, land.height(0, 3), 3)
	f.speed = 1.6
	f.go(0, -3)
	var high := -INF
	var sunk := INF
	for i in 24:
		run(f, 0.1)
		if i > 4:
			var g: float = gap.call()
			high = maxf(high, g)
			sunk = minf(sunk, g)
	run(f, 3.0)
	var still: float = gap.call()
	land.steep = 0.0
	check("%s keeps to the ground: %.0f mm over it standing, %.0f to %.0f walking downhill" % [who, still * 1000.0, sunk * 1000.0, high * 1000.0], still < 0.035 and high < 0.05 and still > -0.07 and sunk > -0.12)         # the old feet lie flat on any slope
	f.free()

func _shape(who: String) -> void:
	var f := one(who)
	var tris := {}
	for n: MeshInstance3D in f.find_children("*_LOD*", "MeshInstance3D", true, false):
		var l := int(n.name.right(1))
		tris[l] = tris.get(l, 0) + n.mesh.surface_get_array_index_len(0) / 3
	var make: Object = f.figure.make
	var said: float = Figure.number(who, "walk", 0.0)
	print("     %s: %s triangles, %.2f m, walk %.2f m/s in %.2f s" % [who, tris.values(), f.tall, make.walk, make.clips.walk.long if make.clips.has("walk") else 0.0])
	check("%s has 24 bones, three distances and three clips" % who, f.figure.bones.get_bone_count() == 24 and tris.size() == 3 and make.clips.size() == 3)
	check("%s can blink, speak and smile" % who, f.figure.shapes.has_all(["blink", "mouth_open", "smile"]))
	check("%s walks as fast as figures.json says (%.2f, %.2f)" % [who, make.walk, said], absf(make.walk - said) < 0.05)
	f.free()

## How far a foot slides while it bears weight. The ball of the foot counts, for the heel may rise.
func _slide(f: Node3D, secs: float) -> Array:
	var worst := [0.0, 0.0, 0]              # slide in one step, how far off the ground, how many steps
	var since := [null, null]
	var fig: Node3D = f.figure
	run(f, secs, func() -> void:
		cam.position = f.position + Vector3(0, 1.6, -6)        # who is behind you is not kept up to date
		for i in 2:
			var a := bone(f, "foot_" + "LR"[i]).origin
			if fig.down[i] and (fig.walked or fig.step_[i] >= 1.0):
				if since[i] == null:
					since[i] = a
					worst[2] += 1
				worst[0] = maxf(worst[0], Vector2(a.x - since[i].x, a.z - since[i].z).length())
				worst[1] = maxf(worst[1], absf(a.y - land.height(a.x, a.z) - fig.make.at[fig.make.bone["foot_" + "LR"[i]]].y))
			else:
				since[i] = null)
	return worst

func _walks(who: String) -> void:
	for pace: float in [1.2, 1.6, 2.1]:
		var f := one(who)
		cam.position = Vector3(0, 1.6, -6)
		f.speed = pace
		f.go(0, -12)
		var r := _slide(f, 5.0)
		check("%s at %.1f m/s: feet slide %.1f cm in %d steps" % [who, pace, r[0] * 100.0, r[2]], r[0] < 0.03 and r[2] >= 8)
		f.free()
	land.steep = 1.0
	var f := one(who)
	f.speed = 1.6
	f.go(2, -10)
	var r := _slide(f, 5.0)
	check("%s uphill: %.1f cm" % [who, r[0] * 100.0], r[0] < 0.04)
	run(f, 3.0)
	var off := 0.0
	for s: String in ["L", "R"]:
		var a := bone(f, "foot_" + s).origin
		off = maxf(off, absf(a.y - land.height(a.x, a.z) - f.figure.make.at[f.figure.make.bone["foot_" + s]].y))
	check("%s stands with both feet on the slope (%.1f cm off)" % [who, off * 100.0], off < 0.02)
	land.steep = 0.0
	f.free()

func _turns(who: String) -> void:
	var f := one(who)
	run(f, 0.5)
	f.facing = 2.4
	var r := _slide(f, 3.0)
	var ok := absf(angle_difference(f.figure.held_yaw[0], f.rotation.y)) < 0.35 and absf(angle_difference(f.figure.held_yaw[1], f.rotation.y)) < 0.35
	check("%s turns by stepping (%d steps, %.1f cm slid)" % [who, r[2], r[0] * 100.0], ok and r[0] < 0.03 and r[2] >= 3)
	f.free()

## Nothing jumps from one frame to the next, whatever is asked of them in whatever order.
func _smooth(who: String) -> void:
	var f := one(who)
	var sk: Skeleton3D = f.figure.bones
	var was: Array[Transform3D] = []
	var worst := [0.0, "", 0.0, ""]
	var doing := [""]
	var each := func() -> void:
		cam.position = f.position + Vector3(0.5, 1.6, -3)
		for b in sk.get_bone_count():
			var t := sk.global_transform * sk.get_bone_global_pose(b)
			if was.size() == sk.get_bone_count():
				var far := (t.origin - was[b].origin).length() / DT
				var round_ := rad_to_deg(t.basis.orthonormalized().get_rotation_quaternion().angle_to(was[b].basis.orthonormalized().get_rotation_quaternion()))
				if far > worst[0]:
					worst[0] = far
					worst[1] = doing[0] + " " + sk.get_bone_name(b)
				if round_ > worst[2] and not sk.get_bone_name(b).begins_with("eye"):
					worst[2] = round_
					worst[3] = doing[0] + " " + sk.get_bone_name(b)
				was[b] = t
			else:
				was.append(t)
	f.speed = 1.6
	for it: Array in [["standing", func() -> void: pass, 1.0], ["setting off", func() -> void: f.go(3, -3), 1.1], ["stopping", func() -> void: f.goal = Vector3.INF, 1.0],
			["turning", func() -> void: f.facing += 2.5, 2.0], ["talking", func() -> void: f.say("Mind yourself."), 1.0], ["off again", func() -> void: f.go(f.position.x - 3, f.position.z), 1.3], ["round", func() -> void: f.go(f.position.x, f.position.z + 3), 2.5],
			["rod", func() -> void: f.give_rod(), 1.0], ["wading", func() -> void: f.wade = true, 2.0], ["with the rod", func() -> void: f.go(f.position.x + 2, f.position.z), 2.0], ["rod away", func() -> void: f.rod = null, 1.5], ["leaning", func() -> void: f.lean = 1.0, 1.0]]:
		doing[0] = it[0]
		it[1].call()
		run(f, it[2], each)
	check("%s moves without a jerk (at most %.1f m/s, %s; %.0f degrees a frame, %s)" % ([who] + worst), worst[0] < 9.0 and worst[2] < 28.0)
	f.free()

func _looks(who: String) -> void:
	for x: float in [-1.8, 0.0, 1.8]:
		var f := one(who)
		cam.look_at_from_position(Vector3(x, 1.6, -1.5), Vector3(0, 1.4, 0))
		f.say("Good day to you, whoever you are, and mind the step.")
		run(f, 1.5)
		var k: Object = f.figure.make
		var off := 0.0
		for i in 2:
			var e := bone(f, "eye_" + "LR"[i])
			var way: Vector3 = e.basis.orthonormalized() * ((k.whole[k.bone["eye_" + "LR"[i]]] as Quaternion).inverse() * (k.gaze[i] as Vector3))
			off = maxf(off, rad_to_deg(way.angle_to(cam.global_position - e.origin)))
		var chest: Vector3 = bone(f, "chest").basis.orthonormalized() * ((k.whole[k.bone.chest] as Quaternion).inverse() * Vector3.BACK)
		check("%s looks you in the eye from %+.1f m (%.0f degrees off), chest turned %.0f" % [who, x, off, rad_to_deg(chest.signed_angle_to(Vector3.FORWARD, Vector3.UP))], off < 6.0)
		f.free()
	cam.look_at_from_position(Vector3(0, 1.6, -6), Vector3(0, 1, 0))

func _holds(who: String) -> void:
	var f := one(who)
	f.give_rod()
	f.wade = true
	var gap := [0.0]
	run(f, 1.5)
	run(f, 4.0, func() -> void:
		for i in 2:
			var a: Vector3 = f.to_global(f.ROD_A)
			var way: Vector3 = (f.to_global(f.ROD_B) - a).normalized()
			var knuckle: Vector3 = bone(f, "fingers_" + "LR"[i]).origin
			gap[0] = maxf(gap[0], (knuckle - a).slide(way).length()))
	check("%s keeps both hands on the rod (%.1f cm from knuckle to its middle)" % [who, gap[0] * 100.0], gap[0] < 0.06)
	f.free()

func _coat(who: String) -> void:
	var f := one(who)
	var coats: Array = f.figure.coats
	if coats.is_empty():
		print("     %s has nothing to take off" % who)
	else:
		f.coat(false)
		var off := coats.all(func(c: Node3D) -> bool: return not c.visible)
		f.coat(true)
		check("%s takes the coat off and puts it on" % who, coats.size() == 3 and off and coats.all(func(c: Node3D) -> bool: return c.visible))
	f.free()

class Tale:
	var day := 1
class Game extends Node3D:
	var tale := Tale.new()
	var weather: Node3D

## The coat comes off as it grows warm, but not before your eyes.
func _season() -> void:
	var game := Game.new()
	root.add_child(game)
	var ground := Slope.new()
	game.add_child(ground)
	var worn := func(f: Node3D) -> bool: return f.figure.coated()
	var all := []
	for n: String in ["joan", "thomas", "perry", "edgar", "bram"]:      # Joan in five names, with a spare of her for a coat
		var f := Folk.at(ground, 0, 0)
		f.be("joan")
		f.who = n
		f.figure.coats.append(f.figure.near_mesh.duplicate())
		f.figure.near_mesh.add_sibling(f.figure.coats[0])
		f.set_process(false)
		all.append(f)
	var log_ := []
	var before := Vector3(0, 1.6, -6)
	for day in range(1, 10):
		game.tale.day = day
		cam.look_at_from_position(before, Vector3(0, 1, 0))
		var was := all.map(worn)
		for f: Node3D in all:
			run(f, 1.0)
		if day > 1 and all.map(worn) != was:
			log_.append("seen")
		cam.look_at_from_position(before, before + Vector3.FORWARD)
		for f: Node3D in all:
			run(f, 1.0)
		log_.append(all.map(worn).count(true))
	check("coats on at first, off by hay time, not all on one day, never while you look %s" % [log_], log_[0] == 5 and log_[5] == 0 and log_.count(5) < 4 and not "seen" in log_ and log_.slice(1, 5).any(func(c: int) -> bool: return c > 0 and c < 5))
	game.free()

## Fourteen at once, all before you, then all behind you.
func _crowd(made: Array) -> void:
	var all: Array[Node3D] = []
	var t0 := Time.get_ticks_usec()
	for i in 14:
		var f := one(made[i % made.size()])
		f.position = Vector3(i % 5 * 1.4 - 2.8, 0, i / 5 * 1.5)
		all.append(f)
	print("     making fourteen: %.0f ms" % ((Time.get_ticks_usec() - t0) / 1000.0))
	for it: Array in [["before you", Vector3(0, 1.6, -5), 1.0, 5.0], ["behind you", Vector3(0, 1.6, -5), -1.0, 1.0], ["40 m off", Vector3(0, 1.6, -40), 1.0, 1.6]]:
		cam.look_at_from_position(it[1], it[1] + Vector3(0, 0, it[2]))
		for f in all:
			f.speed = 1.6
			f.go(f.position.x, f.position.z + 3.0 * it[2])
		t0 = Time.get_ticks_usec()
		for i in 120:
			for f in all:
				f._process(DT)
		var ms := (Time.get_ticks_usec() - t0) / 120000.0
		print("     fourteen %s: %.2f ms a frame" % [it[0], ms])
		check("cheap enough %s" % it[0], ms < it[3] * 1.5)
	for f in all:
		f.free()

## The game itself: everyone against the ground as it is drawn near you, and shadows that begin at their feet.
func _valley() -> void:
	var m: Node3D = load("res://main.tscn").instantiate()
	root.add_child(m)
	for i in 30:
		await process_frame
	var l: Node3D = m.land
	var worst := 0.0
	var count := 0
	for f: Node3D in l.get_children().filter(func(n: Node) -> bool: return n.get_script() == Folk and n.visible):
		var x: float = f.position.x - l.X0
		var z: float = f.position.z - l.Z0
		var k := int(z) * int(l.W) + int(x)
		var u: float = x - floorf(x)
		var v: float = z - floorf(z)
		var a: float = l.high[k]
		var c: float = l.high[k + l.W + 1]
		var drawn: float = a + (l.high[k + 1] - a) * u + (c - l.high[k + 1]) * v if u > v else a + (l.high[k + l.W] - a) * v + (c - l.high[k + l.W]) * u
		worst = maxf(worst, absf(f.position.y - drawn))
		count += 1
	check("all %d in the valley stand on the ground you see (%.1f cm off at most)" % [count, worst * 100.0], count >= 9 and worst < 0.08)
	var sun: DirectionalLight3D = m.weather.sun
	check("shadows begin at the feet", sun.shadow_bias <= 0.05 and sun.shadow_normal_bias <= 1.5)
	m.queue_free()
	await process_frame
