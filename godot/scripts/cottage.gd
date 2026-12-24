extends Node3D
## Your cottage: the thatch to patch from a ladder, the bed, the hearth and the shelf; your wage on the sill;
## and how the days and hay time look from where you stand. The rules are in logic/days.gd.

const Shape := preload("res://scripts/shape.gd")
const Folk := preload("res://scripts/folk.gd")
const Buildings := preload("res://scripts/buildings.gd")
const Days := preload("res://logic/days.gd")
const Name := preload("res://logic/name.gd")
const Juno := preload("res://logic/juno.gd")
const Talk := preload("res://logic/talk.gd")

# The roof as buildings.gd lays it on the cottage, and the three pieces it leaves out.
const SPAN := 5.5
const LONG := 7.7
const EAVES := 2.45
const RISE := 3.08
const THICK := 0.36
const OVER := 0.45
const PIECES := 5
const HOLE := [[-1, 1], [-1, 2], [1, 2]]        # side, piece
const ROWS := [[3], [2], [1, 0]]                # thatch goes on from the eaves up
const STRAW := Color(0.74, 0.61, 0.36)
const HAZEL := Color(0.5, 0.4, 0.27)
const RICK := Vector2(151.6, 199.6)             # thatching straw, in the open by the village ricks
const HEAR := 7.0            # near enough that a passing word is meant for you

# What the neighbours let fall, by day. Trial lines.
const WEATHER := {
	4: {tomas = "Swallows are flying high. Grass is near fit.", bram = "Wind’s in the east and dry. Somebody’ll be whetting soon.", pike = "Whetstones going fast this week. Odd, that."},
	5: {tomas = "If it holds I mow tomorrow, and you’ll not see me till it’s in.", bram = "Hay tomorrow. Juno will be worth double, and she knows it.", pike = "Buy what you need now. Come morning I’m in a meadow.",
		lad0 = "Dad says we’re mowing. All week.", lad1 = "Mam says I’m raking. I’d rather stand in the brook."},
	6: {tomas = "Hay don’t wait. Nor does rain.", bram = "Double, and cheap at that.", lad0 = "No brook for us till it’s in."},
	8: {tomas = "Turn it, cock it, pray. In that order.", lad1 = "I’ve hay in places I’ll not name."},
	10: {tomas = "Hay’s in. You can have your lads back, what’s left of them.", bram = "Her price is down again. Juno’s sorry about it."},
}
const DUSK_TALK := ["Light’s going. Get yourself home.", "That’s the day spent. Your bed won’t walk to you.", "Owls’ll be out directly. So should you not be."]

var m: Node3D
var land: Node3D
var days: RefCounted
var house: Node3D            # in the cottage's own measure: x across it, z along it, the floor at nought
var slept := false
var patches: Array[Node3D] = []
var targets: Array[StaticBody3D] = []
var shafts: Array[MeshInstance3D] = []
var ladder: Node3D
var side := -1
var rung: StaticBody3D       # what you stand on up there
var up := false
var climbing := {}
var pile: Node3D
var bundles: Node3D          # the straw on your shoulder
var stool: Node3D
var rods: Array = []         # [wood, leaves] of each long one still standing
var straw_mesh: Mesh
var beam: StandardMaterial3D # sunlight in dusty air
var sill: Node3D
var sill_body: StaticBody3D
var sill_shown := -1
var shelf: Node3D
var stocked := 0
var fire: CPUParticles3D
var smoke: CPUParticles3D
var glow: OmniLight3D
var candle: Node3D
var woman: Node3D
var said := {}               # who has had their word today
var notes: Array[String] = []          # waiting for the next neighbour you pass
var fine_due := false
var lit_hour := -1.0
var clock := 0.0
var birds: Node3D
var flown := 0               # the day the rooks last went over
var meadow: Array = []       # [swathes, cocks]
var mowing := {}             # folk -> {home, speed, wade, at, scythe, turn}
var leaning: Node3D

func _ready() -> void:
	land = m.land
	days = m.tale.kept.get("days")
	if days == null:
		days = Days.new()
		m.tale.kept["days"] = days
	m.tale.told.connect(_told)
	if m.tale.beyond:          # no cottage over the hill
		set_process(false)
		return
	var p: Vector2 = land.spot("cottage")
	house = Node3D.new()
	house.transform = Transform3D(Basis(Vector3.UP, -0.5), Vector3(p.x, land.height(p.x, p.y) - 0.05, p.y))
	add_child(house)
	_roof()
	_ladder()
	_yard()
	_room()
	_village()
	_stock()

# ---- what has happened ----

func _told(what: String, about: Dictionary) -> void:
	match what:
		"day": _morning()
		"log_out", "running": days.work(m.tale.day)
		"met":
			if about.get("who") == "edgar":
				_pay()
		"finished":
			if about.get("jam") == 0:
				days.promise("cheese")
		"helped":
			days.promise({bram = "candle", thomas = "ale"}.get(about.get("who"), "loaf"))

func _morning() -> void:
	var day: int = m.tale.day
	said.clear()
	notes.clear()
	if not slept:              # out all night: you get going late
		m.hour = Days.LATE
		notes.append("You look like you slept in a hedge.")
	slept = false
	if days.owing(day, m.hour) > 0:
		notes.append("Edgar’s left your wage on your sill, he says. Mind the jackdaws.")
	for what: String in days.morning(day, m.tale.has("running", {jam = 0})):
		m.tale.tell("given", {what = what})
	if Days.hay(day - 1) and _timber_in_the_wet():
		fine_due = true
	if house:
		_burn(false)
		_stock()

func _timber_in_the_wet() -> bool:
	return m.drift.loose.any(func(b: RigidBody3D) -> bool: return not m.drift.gripped(b) and m.drift.in_stream(b, m.RUNNING))

# ---- your clicks ----

func tool(kind: String, _thing: Node3D, with: String, _at: Vector3) -> bool:
	if kind in ["log", "brush", "loose"]:
		days.work(m.tale.day)
	if kind != "hazel":
		return false
	if with == "billhook" and days.cut_hazel():
		_cut_rod()
	else:
		_sound("rustle")
	return true

func use(kind: String, thing: Node3D) -> bool:
	if m.tale.beyond:
		return false
	var day: int = m.tale.day
	match kind:
		"lad":
			if not Days.hay(day):
				return false
			thing.turn_to(m.pos)
			thing.say("Not till the hay’s in. We’re mowing.")
		"bram", "horse":
			if not Days.hay(day) or m.crew.rented or Juno.done(m.tale):
				return false
			_dear_horse()
		"coins": _pay()
		"bed": _bed()
		"hearth":
			_burn(not fire.emitting)
			_sound("knock", 1.4)
		"candle": _light_candle()
		"straw": _take_straw()
		"ladder": _climb(not up)
		"hole": _hole(thing.get_meta("hole"))
		_: return false
	return true

## Nobody leaves the hay for a shout. "Hold!" is left alone, as it also stops the horse.
func shout(words: String) -> bool:
	if m.tale.beyond or not Days.hay(m.tale.day) or words not in ["To work!", "Come here!", "Stand clear!"]:
		return false
	for f: Node3D in mowing:
		if _near(f, m.EARSHOT):
			_say(f, "Hay first!" if words == "To work!" else "Can’t stop! It’ll rain!")
			break
	return true

func _sound(which: String, pitch := 1.0) -> void:
	m.sound[which].pitch_scale = pitch
	m.sound[which].play()

func _dear_horse() -> void:
	var bram: Node3D = m.place.bram
	bram.turn_to(m.pos)
	m.tale.tell("met", {who = "bram"})
	var stand: int = Name.of(m.tale).to("bram")
	var price: int = Name.of(m.tale).price(Days.horse_cost(m.tale.day), "bram")
	if m.pockets.buy(price):
		m.crew.rented = true
		bram.say(Talk.Words.HORSE.hay[stand + 1] % Talk.pence(price))
	else:
		bram.say(Talk.Words.HORSE.hay_dear[stand + 1] % Talk.pence(price))

## Your wage, into your hand.
func _pay() -> void:
	var pence: int = days.collect(m.tale.day, m.hour)
	if pence == 0:
		return
	m.pockets.pence += pence
	m.tale.tell("paid", {pence = pence, why = "wage"})
	_sound("knock", 2.6)
	var hand := Node3D.new()
	m.cam.add_child(hand)
	hand.position = Vector3(0.05, -0.19, -0.45)
	for i in mini(pence, 24):
		var a := i * 2.4
		_coin(hand, Vector3(cos(a), 0, sin(a)) * 0.011 * sqrt(i) + Vector3(0, i * 0.0006, 0), 0.016).rotation = Vector3(0.5, 0, sin(a) * 0.2)
	var tw := hand.create_tween()
	tw.tween_interval(1.6)
	tw.tween_property(hand, "position", Vector3(0.2, -0.55, -0.4), 0.5).set_ease(Tween.EASE_IN)
	tw.tween_callback(hand.queue_free)

func _coin(parent: Node3D, at: Vector3, r: float) -> MeshInstance3D:
	var c := Shape.put(parent, Shape.tube(r, r, r * 0.22, 8), Color(0.72, 0.45, 0.24), at)
	var shine := Shape.mat(Color(0.72, 0.45, 0.24)).duplicate() as StandardMaterial3D
	shine.metallic = 0.6
	shine.roughness = 0.35
	shine.emission_enabled = true
	shine.emission = Color(0.2, 0.11, 0.04)
	c.material_override = shine
	return c

func _bed() -> void:
	_sound("rustle", 0.7)
	if m.hour >= Days.BEDTIME:
		if m.get_node("Talker/Ending").to_bed():
			return
		slept = true
		m.hour = 20.4            # main.gd turns the day over on its next frame
		m.player.eye = 0.45
	else:                        # you lie a moment and look up at your roof
		m.player.eye = 0.6
		m.pitch = 0.95

# ---- the roof ----

static func roof_at(s: float, k: float, i: float, top: bool) -> Vector3:
	var half := SPAN * 0.5
	var lean := Vector2(half, RISE).normalized()
	var t := k / 4.0
	var x := t * (half + OVER)
	var h := EAVES + RISE - x * RISE / half
	if top:
		h += THICK / lean.x * (1.0 - 0.25 * t * t)
		h += 0.02 * float(hash(Vector3i(int(k), int(i), int(s))) % 100) / 50.0
	h -= 0.14 * sin(PI * i / PIECES) * (1.0 - t * 0.6)
	return Vector3(s * x, h, (i / float(PIECES) - 0.5) * (LONG + OVER * 2.0))

## The middle of a hole, on the outside of the thatch.
func _mid(hole: int) -> Vector3:
	return roof_at(HOLE[hole][0], 2.0, HOLE[hole][1] + 0.5, true)

func _roof() -> void:
	beam = StandardMaterial3D.new()
	beam.vertex_color_use_as_albedo = true
	beam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	beam.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.disable_fog = true
	for h in HOLE.size():
		var n := Node3D.new()
		house.add_child(n)
		patches.append(n)
		var a := roof_at(HOLE[h][0], 0.0, HOLE[h][1] + 0.5, true)
		var b := roof_at(HOLE[h][0], 4.0, HOLE[h][1] + 0.5, true)
		var x := (b - a).normalized()
		var z := Vector3(0, 0, 1) * float(HOLE[h][0])
		var normal := z.cross(x).normalized()
		var body := _touch(n, "hole", Vector3(a.distance_to(b), 0.12, (LONG + OVER * 2.0) / PIECES), Transform3D(Basis(x, normal, x.cross(normal)), (a + b) * 0.5 + normal * 0.05))
		n.set_meta("hole", h)
		targets.append(body)
		var light := MeshInstance3D.new()
		light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		house.add_child(light)
		shafts.append(light)
		_patch(h)

## Battens across the hole, then whatever thatch is on them.
func _patch(h: int) -> void:
	var n := patches[h]
	for c in n.get_children():
		if not c is StaticBody3D:
			n.remove_child(c)
			c.queue_free()
	var s: float = HOLE[h][0]
	var i: float = HOLE[h][1]
	var k := Buildings.Kit.new()
	k.r.seed = 40 + h
	for row in [0.6, 1.6, 2.6, 3.5]:
		if not days.patched(h):
			k.beam(HAZEL.darkened(0.25), roof_at(s, row, i, false) + Vector3(0, 0.07, 0), roof_at(s, row, i + 1.0, false) + Vector3(0, 0.07, 0), 0.06, 0.05)
	var courses: int = int(days.done[h]) + (1 if days.laid[h] else 0)
	for c in courses:
		_course(k, h, c, c >= int(days.done[h]))
	if (range(HOLE.size()).filter(func(o: int) -> bool: return HOLE[o][1] == HOLE[h][1]) as Array).all(days.patched):
		for e: float in [-1.0, 1.0]:        # the ridge roll over the top
			var a := roof_at(e, 0.0, i, true) + Vector3(0, 0.1, 0)
			var b := roof_at(e, 0.0, i + 1.0, true) + Vector3(0, 0.1, 0)
			var drop := Vector3(e * 0.42, -0.42 * RISE / (SPAN * 0.5) + 0.03, 0)
			k.face("thatch", STRAW.darkened(0.12), [a, b, b + drop, a + drop], Vector3(e, 1, 0), -drop)
	if not k.parts.is_empty():
		var mi := MeshInstance3D.new()
		mi.mesh = k.mesh()
		n.add_child(mi)
	if days.patched(h) and targets.size() > h:
		targets[h].collision_layer = 0
	lit_hour = -1.0
	var litter: Variant = m.place.buildings.get("litter")      # what fell in, once buildings.gd keeps it apart
	if litter:
		litter.visible = not days.whole()

## One course of straw. Loose, it stands proud and ragged; pegged, it lies flat under two hazel spars.
func _course(k: RefCounted, h: int, c: int, loose: bool) -> void:
	var s: float = HOLE[h][0]
	var i: float = HOLE[h][1]
	var lift := Vector3(0, 0.09 if loose else 0.0, 0)
	var tone := STRAW.lightened(0.14) if loose else STRAW.darkened(0.04 * (c % 2))
	var out := Vector3(s * RISE, SPAN * 0.5, 0).normalized()
	var down := Vector3(s * SPAN * 0.5, -RISE, 0).normalized()
	for row: int in ROWS[c]:
		var top: Array = [roof_at(s, row, i, true) + lift, roof_at(s, row, i + 1.0, true) + lift, roof_at(s, row + 1, i + 1.0, true) + lift, roof_at(s, row + 1, i, true) + lift]
		var low: Array = [roof_at(s, row, i, false), roof_at(s, row, i + 1.0, false), roof_at(s, row + 1, i + 1.0, false), roof_at(s, row + 1, i, false)]
		k.face("thatch", tone, top, out, down)
		k.face("thatch", tone.darkened(0.4), low, -out, down)
		k.face("thatch", tone.darkened(0.2), [top[3], top[2], low[2], low[3]], down, Vector3.UP)
		k.face("thatch", tone.darkened(0.2), [top[0], top[3], low[3], low[0]], Vector3.FORWARD, down)
		k.face("thatch", tone.darkened(0.2), [top[1], top[2], low[2], low[1]], Vector3.BACK, down)
	var row: int = ROWS[c][0]
	if loose:
		for j in 22:
			var at := roof_at(s, row + k.r.randf_range(0.0, 1.0), i + k.r.randf_range(0.02, 0.98), true) + lift + out * 0.03
			k.beam(STRAW.lightened(k.r.randf() * 0.25), at - down * 0.2, at + down * 0.3 + Vector3(0, 0, k.r.randf_range(-0.1, 0.1)), 0.035, 0.02, "thatch")
	else:
		for at: float in [0.3, 0.7]:
			var a := roof_at(s, row + at, i + 0.04, true) + out * 0.05
			var b := roof_at(s, row + at, i + 0.96, true) + out * 0.05
			k.beam(HAZEL, a, b, 0.035, 0.035)

func _hole(h: int) -> void:
	if days.patched(h):
		return
	if not up:                  # the ladder goes where the work is, then you go up it
		if _place_ladder(h):
			_climb(true)
		else:
			_sound("knock", 0.6)
		return
	if side != HOLE[h][0]:
		return
	var got: String = days.thatch(h)
	match got:
		"laid": _sound("rustle", 0.85)
		"pegged": _sound("knock", 1.5)
		"closed":
			_sound("knock", 1.2)
			_sound("rustle", 0.6)
			if days.whole():
				m.tale.tell("given", {what = "roof"})
				notes.append("Your roof’s on. I looked for stars through it and found none.")
		_:
			_sound("rustle", 1.6)
	_patch(h)
	_pile()

# ---- the ladder ----

func _ladder() -> void:
	ladder = Node3D.new()
	house.add_child(ladder)
	var top := Vector3(1.15, 2.45, 0)
	for z: float in [-0.23, 0.23]:
		Shape.rod(ladder, Vector3(0, -0.05, z), top + Vector3(0.05, 0.1, z * 0.85), 0.035, 0.03, Color(0.56, 0.45, 0.3), 6)
	for i in 8:
		var at := top * ((i + 0.7) / 8.6)
		Shape.rod(ladder, at + Vector3(0, 0, -0.24), at + Vector3(0, 0, 0.24), 0.022, 0.022, Color(0.48, 0.37, 0.24), 5)
	var y := top.normalized()
	_touch(ladder, "ladder", Vector3(0.16, top.length(), 0.6), Transform3D(Basis(Vector3(y.y, -y.x, 0), y, Vector3(0, 0, 1)), top * 0.5))
	rung = StaticBody3D.new()
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = Vector3(0.8, 0.1, 0.8)
	c.disabled = true
	rung.add_child(c)
	house.add_child(rung)
	_set_ladder(-1, 1.35)

func _ground_in_house(x: float, z: float) -> float:
	var w := house.to_global(Vector3(x, 0, z))
	return land.height(w.x, w.z) - house.position.y

func _set_ladder(s: int, z: float) -> void:
	side = s
	var foot := _ground_in_house(s * 4.35, z)
	ladder.position = Vector3(s * 4.35, foot, z)
	ladder.rotation.y = 0.0 if s < 0 else PI
	rung.position = Vector3(s * 3.74, foot + 1.22, z)

## Carry it to the foot of a hole. True if it was there already.
func _place_ladder(h: int) -> bool:
	var z: float = roof_at(HOLE[h][0], 4.0, HOLE[h][1] + 0.5, true).z
	if side == HOLE[h][0] and absf(ladder.position.z - z) < 0.1:
		return true
	_set_ladder(HOLE[h][0], z)
	_sound("knock", 0.8)
	return false

func _climb(to_top: bool) -> void:
	var foot := house.to_global(ladder.position + Vector3(side * 0.25, 0.05, 0))
	var top := house.to_global(rung.position + Vector3(0, 0.07, 0))
	var way: Array = [m.pos, foot, top] if to_top else [m.pos, foot + (foot - top).slide(Vector3.UP).normalized() * 0.25]
	climbing = {way = way, t = 0.0, up = to_top}
	up = false
	rung.get_child(0).disabled = true
	_sound("step", 0.7)

func _ascend(dt: float) -> void:
	var way: Array = climbing.way
	climbing.t += dt * (way.size() - 1) / 1.1
	var i := mini(int(climbing.t), way.size() - 2)
	var t := clampf(climbing.t - i, 0.0, 1.0)
	m.pos = (way[i] as Vector3).lerp(way[i + 1], smoothstep(0.0, 1.0, t))
	if climbing.t < way.size() - 1:
		return
	up = climbing.up
	climbing = {}
	if up:
		rung.get_child(0).disabled = false
		var look: Vector3 = house.to_global(roof_at(side, 2.6, (ladder.position.z / (LONG + OVER * 2.0) + 0.5) * PIECES, true)) - (m.pos + Vector3(0, 1.62, 0))
		m.yaw = atan2(-look.x, -look.z)
		m.pitch = atan2(look.y, Vector2(look.x, look.z).length())

# ---- the yard: straw, pegs and the sill ----

func _touch(parent: Node3D, kind: String, size: Vector3, xf := Transform3D(), thing: Node3D = null) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 16
	b.collision_mask = 0
	b.set_meta("kind", kind)
	b.set_meta("thing", thing if thing else parent)
	var c := CollisionShape3D.new()
	c.shape = BoxShape3D.new()
	c.shape.size = size
	c.transform = xf
	b.add_child(c)
	parent.add_child(b)
	return b

## A tied bundle of straw lying along x.
func _bundle(parent: Node3D, at: Vector3, turn := 0.0, long := 1.1) -> Node3D:
	var n := Node3D.new()
	n.position = at
	n.rotation.y = turn
	parent.add_child(n)
	n.scale = Vector3.ONE * long
	if straw_mesh == null:
		var k := Buildings.Kit.new()
		k.r.seed = 3
		k.drum("thatch", STRAW.lightened(0.1), Vector3(-0.5, 0, 0), Vector3(-0.1, 0, 0), 0.19, 0.12, 9)
		k.drum("thatch", STRAW, Vector3(-0.1, 0, 0), Vector3(0.5, 0, 0), 0.12, 0.17, 9)
		k.drum("wood", HAZEL.darkened(0.2), Vector3(-0.13, 0, 0), Vector3(-0.08, 0, 0), 0.133, 0.133, 9)
		for j in 34:              # loose ends
			var a := j * 2.4
			var out := Vector3(0, sin(a), cos(a)) * k.r.randf_range(0.06, 0.18)
			var x := -0.5 if j % 2 else 0.5
			k.beam(STRAW.lightened(k.r.randf() * 0.25), Vector3(x * 0.94, out.y, out.z), Vector3(x * k.r.randf_range(1.1, 1.35), out.y * 1.25, out.z * 1.25), 0.012, 0.008, "thatch")
		straw_mesh = k.mesh()
	var mi := MeshInstance3D.new()
	mi.mesh = straw_mesh
	n.add_child(mi)
	return n

func _yard() -> void:
	pile = Node3D.new()
	pile.position = Vector3(-4.4, _ground_in_house(-4.4, -3.4), -3.4)
	house.add_child(pile)
	stool = Node3D.new()
	stool.position = Vector3(-5.8, _ground_in_house(-5.8, 5.2), 5.2)
	house.add_child(stool)
	_hazel()
	sill = Node3D.new()
	sill.position = Vector3(-2.72, 1.21, -2.35)
	house.add_child(sill)
	sill_body = _touch(sill, "coins", Vector3(0.34, 0.24, 0.7), Transform3D(Basis(), Vector3(-0.05, 0.06, 0)))
	bundles = Node3D.new()
	m.cam.add_child(bundles)
	bundles.position = Vector3(0.74, -0.12, -0.8)
	bundles.rotation = Vector3(0.25, -1.15, 0.3)
	for j in 3:
		_bundle(bundles, Vector3(0, j * 0.1 - 0.08, (j % 2) * 0.16), 0.08 * j, 0.95)
	bundles.visible = false
	_pile()

## An old stool of hazel: thin stuff, and three rods grown long and straight. The leaves are not part of what
## lights up when you point at it, or every spray would show as a square.
func _hazel() -> void:
	var leafy: Material = land._leafy()
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var wood := Node3D.new()
	stool.add_child(wood)
	for j in 17:
		var long := j < 3
		var a := j * 2.4 + r.randf_range(-0.3, 0.3)
		var foot := Vector3(cos(a), 0, sin(a)) * r.randf_range(0.08, 0.26)
		var tip := foot * (1.8 if long else r.randf_range(2.0, 4.2)) + Vector3(0, 2.7 if long else r.randf_range(0.8, 1.9), 0)
		var rod := Shape.rod(wood, foot - Vector3(0, 0.1, 0), tip, 0.03 if long else 0.014, 0.012 if long else 0.004, HAZEL if long else HAZEL.darkened(0.2), 6)
		var v := PackedVector3Array()
		var n := PackedVector3Array()
		var c := PackedColorArray()
		var uv := PackedVector2Array()
		for q in (11 if long else 7):
			var at := foot.lerp(tip, r.randf_range(0.62 if long else 0.35, 1.0)) + Vector3(r.randf_range(-1, 1), r.randf_range(-0.5, 0.5), r.randf_range(-1, 1)) * 0.17
			land._leaf(v, n, c, at, at - Vector3(0, 0.7, 0), r.randf_range(0.11, 0.17), r, Color(0.5, 0.64, 0.24).lerp(Color(0.38, 0.54, 0.2), r.randf()), 1.15, uv)
		var leaves := MeshInstance3D.new()
		leaves.mesh = land._cut(v, n, c, uv)
		leaves.material_override = leafy
		stool.add_child(leaves)
		if long:
			rods.append([rod, leaves])
	Shape.put(wood, Shape.blob(0.25), HAZEL.darkened(0.4), Vector3(0, 0.02, 0), Vector3.ZERO, Vector3(0.6, 0.2, 0.6))
	_touch(stool, "hazel", Vector3(1.1, 2.0, 1.1), Transform3D(Basis(), Vector3(0, 1.0, 0)), wood)

## What lies ready by the wall.
func _pile() -> void:
	for c in pile.get_children():
		pile.remove_child(c)
		c.queue_free()
	if not bundles.visible:
		for j in days.straw:
			_bundle(pile, Vector3((j % 2) * 0.1, 0.17 + (j / 3) * 0.3, (j % 3) * 0.36 - 0.36), 0.1 * (j % 2))
	for j in days.pegs:
		var a := Vector3(0.75 + (j % 3) * 0.06, 0.03 + (j / 3) * 0.04, -0.4 + (j % 2) * 0.03)
		Shape.rod(pile, a, a + Vector3(0.05, 0, 0.7), 0.016, 0.006, HAZEL.lightened(0.1), 4)

func _cut_rod() -> void:
	_sound("knock", 1.7)
	if rods:
		for n: Node3D in rods.pop_back():
			n.visible = false
	_pile()

func _take_straw() -> void:
	if woman:
		woman.turn_to(m.pos)
	if not days.take_straw():
		woman.say("You’ve straw enough. It’s a roof, not a nest.")
		return
	bundles.visible = true
	_sound("rustle", 0.6)
	woman.say("Shoulder what you can. Carry it home and set it down by your door. Then up the ladder with it, and peg it, and it’ll see you a few winters.")
	_pile()

# ---- inside ----

func _room() -> void:
	for x in range(int(house.position.x) - 6, int(house.position.x) + 7):
		for z in range(int(house.position.z) - 6, int(house.position.z) + 7):
			var q := house.to_local(Vector3(x, house.position.y, z))
			if absf(q.x) < 2.9 and absf(q.z) < 4.0:
				var cell: int = land._cell(x, z)
				land.way[cell] = maxi(land.way[cell], 90)      # land.gd sows no grass on worn ground
	var k := Buildings.Kit.new()
	k.r.seed = 6
	for x: float in [-0.88, 0.88]:
		k.box("stone", Color(0.55, 0.51, 0.43), Vector3(0.3, 1.25, 0.62), Vector3(x, 0.66, 3.28))
	k.box("lime", Color(0.1, 0.085, 0.075), Vector3(1.5, 1.2, 0.04), Vector3(0, 0.66, 3.53))
	k.box("wood", HAZEL.darkened(0.45), Vector3(2.2, 0.22, 0.66), Vector3(0, 1.38, 3.27))
	k.box("lime", Color(0.75, 0.7, 0.6), Vector3(1.9, 1.7, 0.5), Vector3(0, 2.32, 3.36))
	var made := MeshInstance3D.new()
	made.mesh = k.mesh()
	house.add_child(made)
	var bed := Node3D.new()
	bed.position = Vector3(1.85, 0.06, 2.1)
	house.add_child(bed)
	Shape.box(bed, Vector3(1.0, 0.1, 2.0), Color(0.36, 0.28, 0.2), Vector3(0, 0.1, 0))
	Shape.box(bed, Vector3(0.92, 0.16, 1.9), STRAW.darkened(0.12), Vector3(0, 0.22, 0))
	Shape.box(bed, Vector3(0.96, 0.07, 1.25), Color(0.48, 0.24, 0.17), Vector3(-0.01, 0.31, -0.3), Vector3(0, 2, 0))
	Shape.put(bed, Shape.blob(0.05), Color(0.62, 0.575, 0.48), Vector3(0, 0.34, 0.68), Vector3.ZERO, Vector3(0.75, 0.2, 0.38))
	_touch(bed, "bed", Vector3(1.0, 0.45, 2.0), Transform3D(Basis(), Vector3(0, 0.25, 0)))
	var hearth := Node3D.new()
	hearth.position = Vector3(0, 0.18, 3.22)
	house.add_child(hearth)
	for j in 5:
		var a := j * PI / 5.0
		var way := Vector3(cos(a), 0, sin(a) * 0.6) * 0.27
		Shape.rod(hearth, -way + Vector3(0, 0.05 + j * 0.012, 0), way + Vector3(0, 0.05 + j * 0.012, 0), 0.042, 0.035, Color(0.32, 0.23, 0.16), 6)
	for x: float in [-0.45, 0.45]:
		Shape.box(hearth, Vector3(0.07, 0.24, 0.34), Color(0.16, 0.15, 0.14), Vector3(x, 0.1, 0))
	_touch(hearth, "hearth", Vector3(1.1, 0.55, 0.6), Transform3D(Basis(), Vector3(0, 0.2, 0)))
	fire = _rising(hearth, Vector3(0, 0.12, 0), 34, 0.55, Vector2(0.14, 0.22), Color(1.0, 0.55, 0.14), Color(0.8, 0.16, 0.03), 0.55, true)
	fire.emission_box_extents = Vector3(0.2, 0.02, 0.09)
	smoke = _rising(house, Vector3(0, 6.75, 4.15), 26, 6.0, Vector2(0.55, 0.55), Color(0.62, 0.62, 0.6), Color(0.7, 0.7, 0.7), 0.6, false)
	glow = OmniLight3D.new()
	glow.position = Vector3(0, 0.75, 2.85)
	glow.light_color = Color(1.0, 0.62, 0.3)
	glow.omni_range = 6.5
	glow.shadow_enabled = true
	glow.visible = false
	house.add_child(glow)
	shelf = Node3D.new()
	shelf.position = Vector3(2.3, 1.42, 2.2)
	house.add_child(shelf)
	Shape.box(shelf, Vector3(0.3, 0.045, 1.9), Color(0.42, 0.32, 0.22))
	for z: float in [-0.75, 0.75]:
		Shape.rod(shelf, Vector3(0.13, -0.3, z), Vector3(-0.1, -0.03, z), 0.022, 0.022, Color(0.36, 0.27, 0.18), 5)

func _rising(parent: Node3D, at: Vector3, count: int, life: float, size: Vector2, from: Color, to: Color, speed: float, bright: bool) -> CPUParticles3D:
	var c := CPUParticles3D.new()
	c.position = at
	c.amount = count
	c.lifetime = life
	c.emitting = false
	c.direction = Vector3.UP
	c.spread = 8.0 if bright else 14.0
	c.gravity = Vector3(0, 0.5, 0) if bright else Vector3(0.18, 0.06, 0.1)
	c.initial_velocity_min = speed * 0.6
	c.initial_velocity_max = speed
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c.emission_box_extents = Vector3(0.08, 0.02, 0.08)
	var q := QuadMesh.new()
	q.size = size
	var soft := GradientTexture2D.new()
	soft.gradient = Gradient.new()
	soft.gradient.colors = [Color.WHITE, Color(1, 1, 1, 0)]
	soft.fill = GradientTexture2D.FILL_RADIAL
	soft.fill_from = Vector2(0.5, 0.5)
	soft.fill_to = Vector2(0.5, 0.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = soft
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if bright else BaseMaterial3D.BLEND_MODE_MIX
	q.material = mat
	c.mesh = q
	c.color_ramp = Gradient.new()
	c.color_ramp.colors = [Color(from, 0.9 if bright else 0.35), Color(to, 0.0)]
	c.scale_amount_curve = Curve.new()
	c.scale_amount_curve.add_point(Vector2(0, 1.0 if bright else 0.4))
	c.scale_amount_curve.add_point(Vector2(1, 0.25 if bright else 1.0))
	if not bright:
		c.scale_amount_max = 2.0
	parent.add_child(c)
	return c

func _burn(on: bool) -> void:
	fire.emitting = on
	smoke.emitting = on
	glow.visible = on

## One thing on the shelf for each thing you have been given.
func _stock() -> void:
	if days.shelf.size() == stocked:
		return
	for i in range(stocked, mini(days.shelf.size(), 6)):
		var n := Node3D.new()
		n.position = Vector3(0, 0.025, -0.78 + i * 0.31)
		shelf.add_child(n)
		match days.shelf[i]:
			"meal":
				var sack := Color(0.66, 0.57, 0.4)
				Shape.put(n, Shape.blob(0.1), sack, Vector3(0, 0.11, 0), Vector3.ZERO, Vector3(0.22, 0.24, 0.24))
				Shape.put(n, Shape.tube(0.045, 0.065, 0.06, 7), sack.lightened(0.08), Vector3(0, 0.25, 0))
				Shape.put(n, Shape.tube(0.05, 0.05, 0.015, 7), HAZEL.darkened(0.3), Vector3(0, 0.225, 0))
			"cheese":
				Shape.put(n, Shape.tube(0.12, 0.12, 0.11, 8), Color(0.83, 0.66, 0.28), Vector3(0, 0.055, 0))
				Shape.put(n, Shape.tube(0.123, 0.123, 0.02, 8), Color(0.7, 0.52, 0.2), Vector3(0, 0.11, 0))
			"candle":
				Shape.put(n, Shape.tube(0.07, 0.06, 0.03, 8), Color(0.45, 0.33, 0.2), Vector3(0, 0.015, 0))
				Shape.put(n, Shape.tube(0.022, 0.02, 0.17, 7), Color(0.9, 0.84, 0.66), Vector3(0, 0.11, 0))
				_touch(n, "candle", Vector3(0.26, 0.28, 0.26), Transform3D(Basis(), Vector3(0, 0.12, 0)))
				candle = n
			"ale":
				Shape.put(n, Shape.tube(0.085, 0.09, 0.15, 8), Color(0.47, 0.28, 0.17), Vector3(0, 0.075, 0))
				Shape.put(n, Shape.tube(0.09, 0.035, 0.08, 8), Color(0.47, 0.28, 0.17), Vector3(0, 0.19, 0))
				Shape.put(n, Shape.tube(0.038, 0.042, 0.04, 8), Color(0.35, 0.2, 0.12), Vector3(0, 0.25, 0))
			_:
				Shape.put(n, Shape.blob(0.14), Color(0.6, 0.42, 0.22), Vector3(0, 0.07, 0), Vector3.ZERO, Vector3(0.2, 0.15, 0.26))
	stocked = mini(days.shelf.size(), 6)

func _light_candle() -> void:
	var lit := candle.get_node_or_null("flame")
	if lit:
		lit.free()
		return
	var f := Node3D.new()
	f.name = "flame"
	candle.add_child(f)
	var tip := Shape.put(f, Shape.blob(0.02), Color(1.0, 0.72, 0.3), Vector3(0, 0.22, 0), Vector3.ZERO, Vector3(0.022, 0.05, 0.022))
	tip.material_override = Shape.mat(Color(1.0, 0.75, 0.32), true)
	var l := OmniLight3D.new()
	l.position = Vector3(-0.08, 0.3, 0)
	l.light_color = Color(1.0, 0.7, 0.38)
	l.light_energy = 0.6
	l.omni_range = 3.5
	f.add_child(l)

# ---- the village rick ----

func _village() -> void:
	var at := Node3D.new()
	at.position = Vector3(RICK.x, land.height(RICK.x, RICK.y), RICK.y)
	add_child(at)
	for j in 6:
		var row := 0 if j < 3 else 1 if j < 5 else 2
		_bundle(at, Vector3(0, 0.18 + row * 0.3, [-0.4, 0.0, 0.4, -0.2, 0.2, 0.0][j]), 0.05 * j, 1.3)
	_touch(at, "straw", Vector3(1.6, 1.1, 1.3), Transform3D(Basis(), Vector3(0, 0.5, 0)))
	woman = Folk.at(land, RICK.x + 1.5, RICK.y + 1.1)
	woman.be("ann")
	woman.turn_to(at.position)

# ---- every frame ----

func _process(dt: float) -> void:
	clock += dt
	if not climbing.is_empty():
		_ascend(dt)
	elif up and (Vector2(m.pos.x, m.pos.z).distance_to(Vector2(house.to_global(rung.position).x, house.to_global(rung.position).z)) > 0.55 or m.pos.y < house.to_global(rung.position).y - 0.4):
		up = false
		rung.get_child(0).disabled = true
	if bundles.visible and Vector2(m.pos.x - house.position.x, m.pos.z - house.position.z).length() < 9.0:
		bundles.visible = false
		_sound("rustle", 0.7)
		_pile()
	_coins()
	if fire.emitting:
		glow.light_energy = 1.3 + 0.25 * sin(clock * 11.0) + 0.15 * sin(clock * 23.0)
	if absf(m.hour - lit_hour) > 0.12:
		lit_hour = m.hour
		_light()
	_dusk()
	_birds(dt)
	_hay(dt)
	_talk()

func _coins() -> void:
	var owing: int = mini(days.owing(m.tale.day, m.hour), 24)
	if owing == sill_shown:
		return
	sill_shown = owing
	for c in sill.get_children():
		if c is MeshInstance3D:
			sill.remove_child(c)
			c.queue_free()
	for i in owing:
		_coin(sill, Vector3(-0.02 * ((i / 4) % 2), 0.008 + (i % 4) * 0.01, -0.22 + (i / 4) * 0.085 + 0.006 * (i % 3)), 0.038)
	sill_body.collision_layer = 16 if owing > 0 else 0

## Light standing in the room under each hole, leaning with the sun, thinner with every course. Each is a few sheets
## both ways across, clear at their edges, so that no side of it is ever seen.
func _light() -> void:
	var sun: DirectionalLight3D = m.weather.sun
	var way := house.global_basis.inverse() * -sun.global_basis.z
	way = (way * 0.6 + Vector3.DOWN).normalized()
	for h in HOLE.size():
		var strong: float = clampf(sun.light_energy, 0.0, 1.0) * (1.0 - int(days.done[h]) / float(Days.COURSES)) if sun.visible else 0.0
		shafts[h].visible = strong > 0.02
		if strong <= 0.02:
			continue
		var s: float = HOLE[h][0]
		var i: float = HOLE[h][1]
		var v := PackedVector3Array()
		var c := PackedColorArray()
		for j in 5:
			var t := 0.14 + 0.18 * j
			_sheet(v, c, roof_at(s, 0.5, i + t, false), roof_at(s, 2.85, i + t, false), way, 0.03 * strong)
			var k := lerpf(0.7, 2.7, j / 4.0)
			_sheet(v, c, roof_at(s, k, i + 0.05, false), roof_at(s, k, i + 0.95, false), way, 0.03 * strong)
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_COLOR] = c
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		mesh.surface_set_material(0, beam)
		shafts[h].mesh = mesh

## One sheet of light down from the line a to b, brightest in the middle and gone before it lands.
func _sheet(v: PackedVector3Array, c: PackedColorArray, a: Vector3, b: Vector3, way: Vector3, strong: float) -> void:
	var top: Array[Vector3] = []
	var low: Array[Vector3] = []
	for u: float in [0.0, 0.3, 0.7, 1.0]:
		var p := a.lerp(b, u)
		var t := (p.y - 0.09) / -way.y
		for w: Array in [[0, 2.4], [2, 3.5]]:          # as far as the walls
			if absf(way[w[0]]) > 0.001:
				t = minf(t, maxf(0.0, (signf(way[w[0]]) * float(w[1]) - p[w[0]]) / way[w[0]]))
		top.append(p)
		low.append(p + way * t)
	for k in 3:
		var l := Color(1.0, 0.9, 0.66, 0.0 if k == 0 else strong)
		var r := Color(1.0, 0.9, 0.66, 0.0 if k == 2 else strong)
		v.append_array(PackedVector3Array([top[k], top[k + 1], low[k + 1], top[k], low[k + 1], low[k]]))
		c.append_array(PackedColorArray([l, r, Color(r, 0.0), l, Color(r, 0.0), Color(l, 0.0)]))

# ---- evening ----

func _near(who: Node3D, how: float) -> bool:
	return who != null and Vector2(who.position.x - m.pos.x, who.position.z - m.pos.z).length() < how

func _neighbours() -> Dictionary:
	return {tomas = m.place.tomas, bram = m.place.bram, pike = m.place.pike, lad0 = m.place.lads[0], lad1 = m.place.lads[1], woman = woman}

func _say(who: Node3D, words: String) -> void:
	who.turn_to(m.pos)
	who.say(words)

## Rooks going home over your head, and a word from whoever is by.
func _dusk() -> void:
	var day: int = m.tale.day
	if m.hour < Days.DUSK or m.hour > Days.DUSK + 0.8 or flown == day:
		return
	flown = day
	birds = Node3D.new()
	add_child(birds)
	var way := Vector3(house.position.x - m.pos.x, 0, house.position.z - m.pos.z)
	way = way.normalized() if way.length() > 20.0 else Vector3(1, 0, -0.6).normalized()
	birds.position = m.pos - way * 45.0 + Vector3(0, 17, 0)
	birds.set_meta("way", way * 4.5)
	birds.set_meta("age", 0.0)
	var black := Shape.mat(Color(0.07, 0.065, 0.075), true)
	for i in 17:
		var b := Node3D.new()
		b.position = Vector3(sin(i * 5.1) * 9.0, sin(i * 2.3) * 2.0, cos(i * 3.7) * 9.0)
		b.rotation.y = atan2(-way.x, -way.z)
		birds.add_child(b)
		for s: float in [-1.0, 1.0]:
			var wing := Node3D.new()
			b.add_child(wing)
			Shape.box(wing, Vector3(0.42, 0.03, 0.16), Color.BLACK, Vector3(s * 0.21, 0, 0), Vector3(0, -s * 14.0, 0)).material_override = black
	for who: Node3D in _neighbours().values():
		if _near(who, m.EARSHOT):
			_say(who, DUSK_TALK[day % DUSK_TALK.size()])
			return

func _birds(dt: float) -> void:
	if not is_instance_valid(birds):
		return
	var age: float = birds.get_meta("age") + dt
	birds.set_meta("age", age)
	birds.position += (birds.get_meta("way") as Vector3) * dt
	var i := 0
	for b: Node3D in birds.get_children():
		i += 1
		var flap := sin(clock * 9.0 + i * 1.7) * 0.6
		b.get_child(0).rotation.z = -flap
		b.get_child(1).rotation.z = flap
	if age > 24.0:
		birds.queue_free()

## A passing word: what is owed first, then the weather, then your roof. One each a day.
func _talk() -> void:
	var day: int = m.tale.day
	if fine_due and _near(m.place.tomas, m.EARSHOT) and m.place.tomas.talk <= 0.0:
		fine_due = false
		var pence: int = mini(Days.FINE, m.pockets.pence)
		m.pockets.pence -= pence
		m.tale.tell("fined", {pence = pence, why = "timber"})
		_say(m.place.tomas, "Your timber’s lying in the wet and my hay beside it. That’s a penny.")
		return
	var all := _neighbours()
	for who: String in all:
		var f: Node3D = all[who]
		if said.has(who) or not _near(f, HEAR) or f.talk > 0.0 or (who == "bram" and Juno.done(m.tale)):
			continue
		var words: String = ""
		if not notes.is_empty():
			words = notes.pop_front()
		elif WEATHER.get(day, {}).has(who):
			words = WEATHER[day][who]
		elif who in ["tomas", "bram"] and day >= 2 and days.done == [0, 0, 0] and days.straw == 0 and not said.has("roof"):
			said.roof = true
			words = "Your thatch is open. I’d mend it. Ann has the straw, by the ricks in the village, and there’s hazel by your own door for the pegs."
		if words != "":
			said[who] = true
			_say(f, words)
			return

# ---- hay time ----

## A scythe as a mower holds it: the snath from his right hand to the grass, the blade off to the left.
func _scythe() -> Node3D:
	var n := Node3D.new()
	var wood := Color(0.56, 0.43, 0.27)
	var iron := Color(0.6, 0.62, 0.63)
	Shape.rod(n, Vector3(0.28, 1.14, 0.06), Vector3(0.22, 0.66, -0.34), 0.02, 0.02, wood, 5)
	Shape.rod(n, Vector3(0.22, 0.66, -0.34), Vector3(0.02, 0.1, -0.78), 0.02, 0.022, wood, 5)
	Shape.rod(n, Vector3(0.24, 0.82, -0.2), Vector3(0.36, 0.86, -0.18), 0.014, 0.014, wood, 4)
	var edge := [Vector3(0.02, 0.09, -0.78), Vector3(-0.3, 0.07, -0.94), Vector3(-0.63, 0.07, -0.9), Vector3(-0.88, 0.09, -0.7)]
	for i in 3:
		var r := Shape.rod(n, edge[i], edge[i + 1], 0.05 - i * 0.013, 0.037 - i * 0.012, iron, 4)
		r.scale.x = 0.2
	return n

func _meadow() -> void:
	var area: Array = []
	for a: Dictionary in land.layout.areas:
		if a.kind == "dry":
			area = a.points
			break
	var ring := PackedVector2Array()
	var box := Rect2()
	for q: Array in area:
		var p := Vector2(q[0], q[1])
		box = Rect2(p, Vector2.ZERO) if ring.is_empty() else box.expand(p)
		ring.append(p)
	var r := RandomNumberGenerator.new()
	r.seed = 9
	var swathes: Array[Transform3D] = []
	var cocks: Array[Transform3D] = []
	var z := box.position.y + 1.5
	var row := 0
	while z < box.end.y:
		var x := box.end.x
		while x > box.position.x:
			var p := Vector2(x + r.randf_range(-0.15, 0.15), z + sin(x * 0.23) * 0.5)
			x -= 1.5
			if not Geometry2D.is_point_in_polygon(p, ring) or p.x > land.cx(p.y) - 10.0 or land.on_path(p.x, p.y):
				continue
			var at := Vector3(p.x, land.height(p.x, p.y) + 0.06, p.y)
			swathes.append(Transform3D(Basis(Vector3.UP, r.randf_range(-0.12, 0.12)).scaled_local(Vector3(1.0, r.randf_range(0.8, 1.25), 1.0)), at))
			if row % 2 == 0 and int(x / 1.5) % 4 == 0:
				cocks.append(Transform3D(Basis(Vector3.UP, r.randf() * TAU).scaled_local(Vector3.ONE * r.randf_range(0.85, 1.1)), at + Vector3(0, 0, 0.9)))
		z += 2.6
		row += 1
	var k := Buildings.Kit.new()       # a swathe as the scythe leaves it, and a cock as the rakes do
	var green := Color(0.5, 0.5, 0.29)
	for q in 3:
		var from := q * 0.58 - 0.9
		var ends := [0.15 + 0.03 * (q % 2), 0.15 + 0.03 * ((q + 1) % 2)]
		for way: float in [-1.0, 1.0]:
			k.face("thatch", green.darkened(0.05 * q), [Vector3(from, -0.08, way * 0.3), Vector3(from + 0.6, -0.08, way * 0.3), Vector3(from + 0.6, ends[1], 0), Vector3(from, ends[0], 0)], Vector3(0, 1, way), Vector3(1, 0.3, 0))
	for q in 26:                       # stalks lying every way, or it looks like roofing
		var a := q * 2.4
		var at := Vector3(k.r.randf_range(-0.9, 0.9), 0.07, 0.17 * sin(a))
		var tip := at + Vector3(cos(a) * 0.32, k.r.randf_range(-0.02, 0.12), sin(a) * 0.32)
		var wide := Vector3(-sin(a), 0, cos(a)) * 0.022
		k.face("thatch", green.lightened(k.r.randf() * 0.2), [at - wide, at + wide, tip], Vector3.UP, tip - at)
	var heap := Buildings.Kit.new()
	var rings := [[-0.1, 0.62], [0.35, 0.74], [0.8, 0.6], [1.12, 0.32], [1.26, 0.0]]
	for q in 4:
		heap.drum("thatch", Color(0.74, 0.65, 0.37).lightened(0.04 * q), Vector3(0, rings[q][0], 0), Vector3(0, rings[q + 1][0], 0), rings[q][1], rings[q + 1][1], 11)
	for t: Array in [[swathes, k.mesh()], [cocks, heap.mesh()]]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = t[1]
		mm.instance_count = t[0].size()
		for i in t[0].size():
			mm.set_instance_transform(i, t[0][i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.visibility_range_end = 260.0
		add_child(n)
		meadow.append(n)

func _hay(dt: float) -> void:
	var day: int = m.tale.day
	if day >= Days.HAY_FIRST and meadow.is_empty():
		_meadow()
	if not meadow.is_empty():
		var swathes: MultiMeshInstance3D = meadow[0]
		var cocks: MultiMeshInstance3D = meadow[1]
		var cut: float = [0.35, 0.7, 1.0, 1.0][day - Days.HAY_FIRST] if Days.hay(day) else 0.0
		swathes.multimesh.visible_instance_count = int(cut * swathes.multimesh.instance_count)
		cocks.multimesh.visible_instance_count = int((0.0 if day < 8 else 0.4 if day == 8 else 1.0 if day <= Days.HAY_LAST + 2 else 0.0) * cocks.multimesh.instance_count)
	if (day == Days.HAY_FIRST - 1) != (leaning != null):
		_lean_scythe(day == Days.HAY_FIRST - 1)
	if leaning and _near(m.place.tomas, 14.0) and fmod(clock, 7.0) < dt:
		_sound("knock", 3.2)      # a whetstone on the blade
	var mowers: Array = [m.place.tomas, m.place.lads[0], m.place.lads[1]]
	if Days.hay(day):
		for i in mowers.size():
			_mow(mowers[i], i, dt)
	elif not mowing.is_empty():
		for f: Node3D in mowing:
			var w: Dictionary = mowing[f]
			f.let_go()
			w.scythe.queue_free()
			f.speed = w.speed
			f.wade = w.wade
			if f.rod:
				f.rod.visible = true
			f.go(w.home.x, w.home.z)
		mowing.clear()

## Up and down a swathe in the dry meadow, whatever anybody shouts.
func _mow(f: Node3D, i: int, dt: float) -> void:
	if not mowing.has(f):
		var scythe := _scythe()
		f.add_child(scythe)
		f.hold(scythe, [Vector3(0.27, 1.07, 0.0), Vector3(-0.06, -0.48, -0.4)], [Vector3(0.31, 0.845, -0.19), Vector3(0.12, 0.04, 0.02)])
		mowing[f] = {home = f.position, speed = f.speed, wade = f.wade, at = Vector2([-17.0, -22.0, -26.0][i], [9.0, 13.5, 8.0][i]), scythe = scythe, turn = 1.0}
		if f.rod:
			f.rod.visible = false
		f.go(mowing[f].at.x, mowing[f].at.y)
	var w: Dictionary = mowing[f]
	f.wade = false
	var there := Vector2(f.position.x, f.position.z).distance_to(w.at) < 4.5
	f.speed = 0.35 if there else w.speed
	if i > 0:
		m.crew.lads[i - 1].wait = 0.0      # crew.gd sends a lad home who has stood about unpaid
	if not f.moving():
		w.turn = -w.turn if there else w.turn
		f.go(w.at.x + 3.0 * w.turn, w.at.y)
	w.scythe.rotation.y = sin(clock * 2.4 + i * 2.0) * 0.55 if there else 0.0

func _lean_scythe(on: bool) -> void:
	if not on:
		leaning.queue_free()
		leaning = null
		return
	leaning = Node3D.new()       # stood on its end at his right hand
	leaning.position = Vector3(0.42, 0, -0.12)
	m.place.tomas.add_child(leaning)
	Shape.rod(leaning, Vector3(0.06, -0.05, 0), Vector3(-0.02, 1.62, 0), 0.022, 0.02, Color(0.56, 0.43, 0.27), 5)
	var edge := [Vector3(-0.02, 1.62, 0), Vector3(0.2, 1.7, 0.16), Vector3(0.45, 1.62, 0.3), Vector3(0.62, 1.45, 0.38)]
	for i in 3:
		var r := Shape.rod(leaning, edge[i], edge[i + 1], 0.055 - i * 0.015, 0.04 - i * 0.012, Color(0.6, 0.62, 0.63), 4)
		r.scale.z = 0.2
