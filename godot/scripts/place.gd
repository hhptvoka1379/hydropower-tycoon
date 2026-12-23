extends Node3D
## The jams, one after another up the stream, and everyone standing about.
##
## Each jam is a Site (site.gd). `place.jam`, `timber`, `brush`, `pile` and the rest are those of the jam you are
## at; anything that takes a log's id, a clump or a loose log finds its own jam, wherever you are.

const Folk := preload("res://scripts/folk.gd")
const Buildings := preload("res://scripts/buildings.gd")
const Timber := preload("res://scripts/timber.gd")
const Site := preload("res://scripts/site.gd")
const SLACK := 15.0         # how much nearer another jam must be before it becomes the one you are at

var land: Node3D
var sites: Array[Node3D] = []
var here := 0               # the jam you are at, or were last at
var buildings: Node3D
var drift: Node3D:          # set by main.gd before anything can move
	set(d):
		drift = d
		for s in sites:
			s.drift = d
var satchel: Node3D
var mill_wheel: Node3D
var lads: Array[Node3D] = []
var bram: Node3D
var horse: Node3D
var pike: Node3D
var tomas: Node3D

var site: Node3D:
	get: return sites[here]
var jam: RefCounted:
	get: return site.jam
var timber: Dictionary:
	get: return site.timber
var brush: Dictionary:
	get: return site.brush
var great: Node3D:
	get: return site.great
var pile: RefCounted:
	get: return site.pile
var pile_at: Vector3:
	get: return site.pile_at
var packing: Node3D:
	get: return site.packing
var spill: Array[CPUParticles3D]:
	get: return site.spill

func _ready() -> void:
	land = get_parent().get_node("Land")
	for i: int in land.layout.jams.size() if land.layout.has("jams") else 1:
		var s := Site.new()
		s.setup(land, i)
		sites.append(s)
		add_child(s)
	Timber.wet(site.up + land.layout.stream.pool)
	var b := Buildings.new()
	b.land = land
	add_child(b)
	buildings = b
	satchel = b.satchel
	mill_wheel = b.mill_wheel
	_people()

# ---- which jam ----

## The jam nearest to here.
func site_near(p: Vector3) -> Node3D:
	return sites.reduce(func(a: Node3D, b: Node3D) -> Node3D: return b if _off(b, p) < _off(a, p) else a)

func _off(s: Node3D, p: Vector3) -> float:
	return s.at.distance_to(Vector2(p.x, p.z))

## The jam a log belongs to, or came from. Its id says so: the first jam's have no number before them.
func site_of(id: String) -> Node3D:
	return sites[int(id.get_slice("-", 0)) if "-" in id else 0]

## You have moved. The jam you are at changes only when another is well nearer.
func near(p: Vector3) -> void:
	var s := site_near(p)
	if s != site and _off(s, p) < _off(site, p) - SLACK:
		here = s.i
		Timber.wet(s.up + land.layout.stream.pool)

# ---- working on them ----

func cut(clump: Node3D) -> void:
	site_of(clump.get_meta("id")).cut(clump)

func cut_all(id: String) -> void:
	site_of(id).cut_all(id)

func stir(id: String, far: float) -> void:
	site_of(id).stir(id, far)

func take(id: String, hauled := false) -> Dictionary:
	return site_of(id).take(id, hauled)

func by_pile(body: RigidBody3D, slack := 1.6) -> bool:
	return sites.any(func(s: Node3D) -> bool: return s.by_pile(body, slack))

func lay_up(body: RigidBody3D) -> void:
	site_near(body.global_position).lay_up(body)

func _spray(p: Vector3, count: int, power: float) -> CPUParticles3D:
	return site_near(p).spray(p, count, power)

# ---- the stream ----

## A moment of every jam's water. Returns those that began to run free in it.
func water(dt: float, from: Vector3) -> Array[Node3D]:
	near(from)
	var ran: Array[Node3D] = []
	for s in sites:
		s.look(from)
		if s.water(dt):
			ran.append(s)
	return ran

## The jams either side of a place on the stream: [the one that holds the water here, the one it comes from].
func _between(z: float) -> Array:
	var down: Node3D = null
	for s in sites:
		if z >= s.at.y:
			return [down, s]
		down = s
	return [down, null]

## How the water runs at a place, in metres a second.
func flow(p: Vector3) -> Vector3:
	var way := Vector3(land.cx(p.z + 1.0) - land.cx(p.z), 0, 1).normalized()
	var side := absf(p.x - land.cx(p.z)) / float(land.layout.stream.bank_half)
	var slack := clampf(1.25 - side * side, 0.0, 1.0)            # slower by the banks
	var b := _between(p.z)
	var still := 0.0
	if b[0]:
		still = 0.05 + b[0].rush * 1.6 * clampf(1.0 + (p.z - b[0].at.y) / 9.0, 0.0, 1.0)
	if not b[1]:
		return way * still * slack
	var s: Node3D = b[1]
	var runs: float = lerpf(0.35, 0.9, inverse_lerp(land.layout.stream.trickle, s.RUNNING, s.below - s.up)) + s.rush * 5.2
	if b[0]:          # it slackens where it meets the next pool
		runs = lerpf(runs, still, smoothstep(0.05, 0.4, b[0].shown - land.fall(p.z) - s.below + s.up))
	return way * runs * slack

## The same for timber. At the mill the race draws everything in under the wheel; below the jams further up
## there is a slack by the near bank where it turns and gathers.
func race(p: Vector3) -> Vector3:
	var s: Node3D = _between(p.z)[1]
	var z: float
	var to: Vector2
	if s and s.how.has("catch"):
		z = s.at.y + s.how.catch
		to = Vector2(land.cx(z) + 2.6, z)
	elif land.layout.has("mill"):
		z = land.layout.mill[1]
		to = Vector2(land.cx(z) - 5.3, z - 1.0)
	else:
		return flow(p)
	var near := smoothstep(z - 12.0, z - 4.0, p.z)
	if s and s.how.has("catch"):
		near *= 1.0 - smoothstep(z + 12.0, z + 20.0, p.z)      # further down, in the next pool, it does not draw things back up
	return flow(p).lerp(Vector3(to.x - p.x, 0, to.y - p.z).limit_length(1.0), near)

func _people() -> void:
	var h: Vector2 = land.spot("horse")
	horse = Folk.at(land, h.x, h.y)
	horse.horse(Color(0.47, 0.31, 0.2))
	horse.facing = -PI * 0.5
	bram = Folk.at(land, h.x + 1.3, h.y + 1.7)
	bram.person(Color(0.43, 0.3, 0.2), Color(0.31, 0.29, 0.25), Color(0.23, 0.18, 0.14), 1.78)
	bram.facing = 0.35 * PI + PI * 0.5
	var s: Vector2 = land.spot("stall")
	pike = Folk.at(land, s.x + 0.75, s.y + 0.2)
	pike.person(Color(0.31, 0.36, 0.31), Color(0.35, 0.28, 0.2), Color(0.35, 0.26, 0.16), 1.66)
	pike.facing = PI * 0.5
	var t: Vector2 = land.spot("tomas")
	tomas = Folk.at(land, t.x, t.y)
	tomas.person(Color(0.55, 0.45, 0.31), Color(0.35, 0.33, 0.27), Color(0.66, 0.56, 0.35), 1.74)
	tomas.facing = -PI * 0.5
	for i in 2:
		var lad := Folk.at(land, [-1.7, 1.1][i], [1.5, 2.0][i])
		lad.person([Color(0.42, 0.44, 0.42), Color(0.5, 0.33, 0.23)][i], Color(0.4, 0.35, 0.27), Color(0.42, 0.34, 0.22), [1.52, 1.58][i])
		lad.give_rod()
		lad.wade = true
		lad.speed = 2.1
		lad.facing = [-0.15, 0.2][i]
		lads.append(lad)
	for p in [[bram, "bram"], [horse, "horse"], [pike, "pike"], [tomas, "tomas"], [lads[0], "lad"], [lads[1], "lad"]]:
		var c := CapsuleShape3D.new()
		c.radius = 0.42 if p[1] == "horse" else 0.3
		c.height = 2.6 if p[1] == "horse" else 1.75
		Site.body(p[0], p[1], c, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 1.1, 0)) if p[1] == "horse" else Transform3D(Basis(), Vector3(0, 0.9, 0)))
