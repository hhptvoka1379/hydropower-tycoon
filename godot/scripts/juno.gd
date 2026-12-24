extends Node3D
## Juno once her work is done: her day on the grass behind the church, and the morning after it, when Bram tells you.
## She is never seen to die. When it happens is in logic/juno.gd, what is said in logic/words.gd.

const Juno := preload("res://logic/juno.gd")
const Shape := preload("res://scripts/shape.gd")

## Her, with nothing on.
class Bare extends "res://scripts/folk.gd":
	func _harness(_clay: Body.Clay) -> void:
		pass

const GRASS := Vector2(243, 283)       # behind the church, outside its wall
const BY_HER := Vector2(-2.4, 1.2)     # where Bram stands there
const POST := Vector2(-1.2, -1.6)
const NOON := 11.5                     # he does not wait at your gate all day

var m: Node3D
var talker: Node3D
var talk: RefCounted
var tale: RefCounted
var was := ""
var waiting := false                   # at your gate
var way: Array[Vector2] = []           # still to walk, from there to the church
var shown: Node3D                      # the post and her collar

func _ready() -> void:
	tale = m.tale
	talk = talker.talk

func _process(_dt: float) -> void:
	if tale.beyond or not Juno.done(tale):
		return
	var now := Juno.now(tale)
	if now != was:
		was = now
		_set_out(now)
	if now != "gone":
		return
	var bram: Node3D = m.place.bram
	if waiting or not way.is_empty() or bram.moving():
		m.crew.again = m.played + 2.0          # crew.gd would call him back to where she was
	if talk.juno_told == "":
		if waiting and m.hour > NOON:
			waiting = false
			_stand(bram, GRASS + BY_HER, GRASS)
		if m.mode == "" and _far(bram) < 8.0 and talker.with == "":
			tell()
	elif waiting and talk.open.get("what", "over") == "over" and talker.queue.is_empty():
		waiting = false
		way = _way_there()
		bram.speed = 2.3
	elif not way.is_empty():
		_walk(bram)
	elif talk.juno_there and m.mode == "" and talker.with == "" and _far(bram) < 8.0 and _flat(bram.position).distance_to(GRASS) < 6.0:
		talk.juno_there = false
		_say(talk.Words.LAST_OF_JUNO[talk.juno_told].there)

func tell() -> void:
	_say(talk.tell_juno(tale))

func _say(lines: Array) -> void:
	talker.with = "bram"
	talker.still = 0.0
	talker.pause = 0.6
	talker.queue = lines.map(func(words: String) -> Array: return ["bram", words])

func _set_out(now: String) -> void:
	if now == "rest":
		return
	var horse: Node3D = m.place.horse
	_stand(horse, GRASS, GRASS + Vector2(9, 3))
	_stand(m.place.bram, GRASS + BY_HER, GRASS)
	if now == "grass":
		_unharness(horse)
		return
	horse.visible = false
	for b in horse.get_children():
		if b is StaticBody3D:
			b.collision_layer = 0
	_collar()
	if talk.juno_told == "" and talk.manner(tale) == "well":
		waiting = true
		var h: Node3D = m.get_node("Cottage").house
		var gate: Vector3 = h.to_global(Vector3(-7.4, 0, 2.4))
		_stand(m.place.bram, _flat(gate), _flat(h.to_global(Vector3(-2.7, 0, 0.4))))

## A made model (models/juno.glb) keeps what it has on: it would need a part of its own to take off.
func _unharness(horse: Node3D) -> void:
	if horse.bones == null or horse.figure:
		return
	var bare := Bare.new()
	bare.horse(Color(0.47, 0.31, 0.2))     # her coat, as folk.gd has it
	horse.bones.queue_free()
	horse.bones = bare.bones
	bare.bones.reparent(horse, false)
	bare.free()

static func _flat(p: Vector3) -> Vector2:
	return Vector2(p.x, p.z)

func _far(f: Node3D) -> float:
	return _flat(f.position).distance_to(_flat(m.pos))

func _stand(f: Node3D, at: Vector2, face: Vector2) -> void:
	f.goal = Vector3.INF
	f.position = Vector3(at.x, m.land.height(at.x, at.y), at.y)
	f.turn_to(Vector3(face.x, 0, face.y))
	f.rotation.y = f.facing

## Down the path from your gate, along the road and the lane, through the village and round the churchyard.
func _way_there() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var line := func(from: Vector2, to: Vector2) -> void:
		for l: Dictionary in m.land.layout.lines:
			var a := Vector2(l.points[0][0], l.points[0][1])
			var b := Vector2(l.points[-1][0], l.points[-1][1])
			if l.kind in ["path", "lane"] and (a.distance_to(from) < 2.0 and b.distance_to(to) < 2.0 or a.distance_to(to) < 2.0 and b.distance_to(from) < 2.0):
				var got: Array = l.points.map(func(q: Array) -> Vector2: return Vector2(q[0], q[1]))
				if a.distance_to(to) < 2.0:
					got.reverse()
				out.append_array(got)
	line.call(Vector2(165, -112), Vector2(158, 124))
	line.call(Vector2(22, 20), Vector2(196, 226))          # the lane from the crossing, of which he wants the last part
	var joins := out.find_custom(func(p: Vector2) -> bool: return p.distance_to(Vector2(22, 20)) < 2.0)
	while joins >= 0 and joins < out.size() and out[joins].y < 136.0:
		out.remove_at(joins)
	line.call(Vector2(196, 226), Vector2(220, 250))
	var c: Vector2 = m.land.spot("church")
	for a: float in [2.6, 2.0, 1.4]:                       # outside the wall, on the south side
		out.append(c + Vector2.from_angle(a) * 24.0)
	out.append(GRASS + BY_HER)
	return out

## At a walk while you are with him; if you are not, and cannot see, he is there.
func _walk(bram: Node3D) -> void:
	if _far(bram) > 45.0 and not _seen(_flat(bram.position)) and not _seen(GRASS):
		way.clear()
		_stand(bram, GRASS + BY_HER, GRASS)
	elif not bram.moving():
		var to: Vector2 = way.pop_front()
		bram.go(to.x, to.y)
		if way.is_empty():
			bram.speed = 1.7

func _seen(p: Vector2) -> bool:
	return p.distance_to(_flat(m.pos)) < 80.0 and m.cam.is_position_in_frustum(Vector3(p.x, m.land.height(p.x, p.y) + 1.0, p.y))

## Her collar, hung on a post by the grass.
func _collar() -> void:
	if shown:
		return
	shown = Node3D.new()
	add_child(shown)
	var p := GRASS + POST
	shown.position = Vector3(p.x, m.land.height(p.x, p.y), p.y)
	Shape.rod(shown, Vector3(0, -0.3, 0), Vector3(0.03, 1.35, 0), 0.055, 0.045, Color(0.42, 0.37, 0.3), 7)
	Shape.rod(shown, Vector3(0.03, 1.22, 0.02), Vector3(0.03, 1.3, 0.2), 0.02, 0.016, Color(0.36, 0.3, 0.24), 5)
	var ring := TorusMesh.new()
	ring.inner_radius = 0.17
	ring.outer_radius = 0.29
	ring.rings = 20
	ring.ring_segments = 8
	var collar := Shape.put(shown, ring, Color(0.27, 0.17, 0.1), Vector3(0.03, 0.96, 0.13), Vector3(82, 0, 6), Vector3(0.88, 1.0, 1.28))
	collar.name = "collar"
