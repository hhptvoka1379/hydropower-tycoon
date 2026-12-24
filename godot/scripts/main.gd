extends Node3D
## First-person play: walking, looking, and the four things your hands can do.

const Shape := preload("res://scripts/shape.gd")
const Land := preload("res://scripts/land.gd")
const Place := preload("res://scripts/place.gd")
const Hands := preload("res://scripts/hands.gd")
const Wheel := preload("res://scripts/wheel.gd")
const Paper := preload("res://scripts/paper.gd")
const Player := preload("res://scripts/player.gd")
const Solid := preload("res://scripts/solid.gd")
const Drift := preload("res://scripts/drift.gd")
const Crew := preload("res://scripts/crew.gd")
const Haul := preload("res://logic/haul.gd")
const Weather := preload("res://scripts/weather.gd")
const Pockets := preload("res://scripts/pockets.gd")
const Tale := preload("res://logic/tale.gd")
const Sounds := preload("res://scripts/sounds.gd")

## Each a Node3D in scripts/ that gets `m` (this) before it is added. Any of these may be left out:
##   use(kind, thing) -> bool             you clicked it with nothing particular in mind; true if that was for you
##   tool(kind, thing, tool, at) -> bool  the same, but asked before the tools do their usual work
##   shout(words) -> bool                 true if nobody else should answer
##   tone(how, kind, thing) -> bool       1, 2 or 3 was pressed: "kind", "dry" or "rude", to whatever is before you
const PARTS := ["stroke", "lend", "manor", "thicket", "channels", "cottage", "far", "hob", "talker", "bunch", "guide", "line", "villagers"]

const EARSHOT := 26.0
const SATCHEL_COST := 6
const RUNNING := -0.8         # how high the stream stands once it runs free
const TWINE := 3              # its place among the things in your pouch
const WALK := 3.2            # metres a second
const RUN := 7.0
const HOUR := 60.0           # real seconds to an hour of the day

var land: Node3D
var place: Node3D
var cam: Camera3D
var hands: Node3D
var wheel: Node3D
var paper: Node3D
var pockets: Node3D
var weather: Node3D
var crew: Node3D
var tale: RefCounted          # what has happened so far
var parts: Array[Node3D] = []
var sounds: Node3D           # everything you hear
var sound := {}

var mode := "sheet"          # sheet, map, pockets, wheel, or "" when your hands are free
var pos: Vector3:
	get: return player.position
	set(p):
		player.position = p
		player.velocity = Vector3.ZERO
		last_pos = p
		_at_jam(p)
		solid.follow(p)
var player: CharacterBody3D
var solid: Node3D
var drift: Node3D
var last_pos := Vector3.ZERO
var yaw := 0.0
var pitch := -0.08
var speed := 0.0
var stepped := 0.0
var hour := 6.3
var target: Node3D
var target_kind := ""
var held := {}               # the timber you have hold of
var twine: Node3D            # the ball of twine, when it is in your hand
var glow: ShaderMaterial
var hit_at := Vector3.ZERO
var opened: bool:            # these four are those of the jam you are at; every jam in place.sites has its own
	get: return place.site.opened
	set(v): place.site.opened = v
var shown: float:
	get: return place.site.shown
	set(v): place.site.shown = v
var surge: float:
	get: return place.site.surge
	set(v): place.site.surge = v
var rush: float:
	get: return place.site.rush
	set(v): place.site.rush = v
var lost := 0.0              # hours still to pass while you shore up a bank
var lad_prod := 0.0
var pictures := 0
var saving: Array[int] = []
var frames := 0
var played := 0.0
var when := {}               # seconds played at the first log out, the stream running, and finished
var took := 0                # times the water took you
var how := {}                # how each log got out of the stream: hand, bunch, horse or water
var turning := 0.0           # the mill wheel, 0 to 1
var worst := 0.0
var brisk := 1.0             # quicker than anyone could run, for those in a hurry
var stroke: Node3D           # the one you are making
var wash := 0.0              # when the water about the log you draw is next heard
var line: Node3D             # where you type; while it is open no key does anything else

func _ready() -> void:
	if Tale.now == null:
		Tale.now = Tale.new()
	tale = Tale.now
	land = Land.new()
	land.name = "Land"
	add_child(land)
	place = Place.new()
	add_child(place)
	solid = Solid.new()
	solid.land = land
	add_child(solid)
	solid.wall(place.buildings, [place.satchel, place.mill_wheel, place.buildings.litter])
	solid.bed(place.mill_wheel.position)
	solid.beds(place.sites)
	player = Player.new()
	drift = Drift.new()
	for b: Node3D in [player, drift]:
		b.land = land
		b.flow = flow
		b.level = water_at
	drift.flow = race
	add_child(player)
	drift.player = player
	add_child(drift)
	place.drift = drift
	crew = Crew.new()
	add_child(crew)
	player.knocked.connect(func() -> void:
		took += 1
		tale.tell("swept")
		_let_go()
		swap("" if mode == "" else mode)
		sound.rush.volume_db = -4.0)
	drift.struck.connect(func(push: Vector3) -> void: player.knock(push))
	weather = Weather.new()
	weather.land = land
	add_child(weather)
	cam = Camera3D.new()
	cam.fov = 68.0
	cam.near = 0.03
	cam.far = 400.0
	add_child(cam)
	hands = Hands.new()
	cam.add_child(hands)
	wheel = Wheel.new()
	cam.add_child(wheel)
	paper = Paper.new()
	cam.add_child(paper)
	paper.setup(land.layout)
	pockets = Pockets.new()
	cam.add_child(pockets)
	glow = ShaderMaterial.new()      # what you point at catches a little light along its edges
	glow.shader = Shader.new()
	glow.shader.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
void fragment() {
	float edge = 1.0 - abs(dot(NORMAL, VIEW));
	ALBEDO = vec3(1.0, 0.82, 0.5);
	ALPHA = 0.04 + 0.34 * edge * edge * edge;
}"""
	sounds = Sounds.new()
	sounds.m = self
	add_child(sounds)
	sound = sounds.old
	var begun: bool = tale.has("work") or tale.beyond      # before that you come upon the first gathering
	var st: Vector2 = land.spot("start") if begun else land.spot("crossing") + Vector2(4.6, 0.6)
	pos = Vector3(st.x, land.height(st.x, st.y), st.y)
	yaw = 0.36 if begun else PI * 0.5
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for p: String in PARTS:
		if ResourceLoader.exists("res://scripts/%s.gd" % p):
			var part: Node3D = load("res://scripts/%s.gd" % p).new()
			part.name = p.capitalize()
			part.m = self
			parts.append(part)
			add_child(part)
	line = get_node_or_null("Line")
	stroke = get_node("Stroke")
	for t in ["tour", "look", "body", "look_hauling"]:
		if "--" + t in OS.get_cmdline_user_args():
			add_child(load("res://tests/%s.gd" % t).new())

# ---- input ----

func typing() -> bool:
	return line != null and line.open

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventKey and line and line.key(e):
		return
	if typing() and not e is InputEventMouseMotion:
		return
	if e is InputEventMouseMotion and (Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or DisplayServer.get_name() == "headless"):
		_move_look(e.relative * 0.0022)
	elif e is InputEventPanGesture and mode == "wheel":
		wheel.turn(e.delta.y * 0.12)
	elif e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_LEFT:
				if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and DisplayServer.get_name() != "headless":
					Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
				else:
					act()
			MOUSE_BUTTON_WHEEL_DOWN:
				if mode == "wheel": wheel.settle(1)
			MOUSE_BUTTON_WHEEL_UP:
				if mode == "wheel": wheel.settle(-1)
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_I: swap("pockets")
			KEY_U: swap("wheel")
			KEY_P: swap("map")
			KEY_H: swap("sheet")
			KEY_O:
				if twine:
					_stow()
				elif held:
					_let_go()
				elif mode == "":
					sound.rustle.play()
					hands.next_tool()
				else:
					swap("")
			KEY_ENTER, KEY_SPACE, KEY_E: act()
			KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
				if mode == "map":
					get_node("Guide").press(e.physical_keycode - KEY_0)
				elif mode == "" and e.physical_keycode <= KEY_3:
					ask("tone", [["kind", "dry", "rude"][e.physical_keycode - KEY_1], target_kind, target])
			KEY_K: _picture()
			KEY_ESCAPE:
				if mode != "": swap("")
				else: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			KEY_UP, KEY_W:
				if mode == "wheel": wheel.settle(-1)
			KEY_DOWN, KEY_S:
				if mode == "wheel": wheel.settle(1)

## K saves a picture of what you are looking at, for showing someone what you mean.
func _picture() -> void:
	var a := OS.get_cmdline_user_args()
	var dir := a[a.find("--shots") + 1] if "--shots" in a else OS.get_user_data_dir()
	await RenderingServer.frame_post_draw
	pictures += 1
	var im := get_viewport().get_texture().get_image()
	var to := dir.path_join("yours-%02d.jpg" % pictures)
	saving.append(WorkerThreadPool.add_task(func() -> void: im.save_jpg(to, 0.9)))      # packing it takes 80 ms
	sounds.hand("paper")

func _exit_tree() -> void:
	for t in saving:
		WorkerThreadPool.wait_for_task_completion(t)
	if frames > 60:
		print("played %d s, %.0f frames a second, slowest frame %.0f ms, %d pictures, purse %d, satchel %s, horse hired %s, " % [played, frames / played, worst * 1000.0, pictures, pockets.pence, pockets.satchel, crew.rented or crew.hauled > 0]
			+ "first log out %s, stream running %s, finished %s, floods %d, swept off your feet %d, " % (["first", "running", "finished"].map(_clock) + [place.sites.reduce(func(n: int, s: Node3D) -> int: return n + s.jam.floods, 0), took])
			+ "logs left by hand %d, bunch %d, horse %d, water %d" % ["hand", "bunch", "horse", "water"].map(func(w: String) -> int: return ways().count(w)))

## How each log left the stream. One drawn up the bank and left lying there went by hand.
func ways() -> Array:
	var all := how.duplicate()
	for b: RigidBody3D in drift.loose:
		if not drift.in_stream(b, RUNNING):
			for p: Dictionary in b.get_meta("parts"):
				if not all.has(p.id):
					all[p.id] = "hand"
	return all.values()

func _clock(what: String) -> String:
	return "%.1f min" % (when[what] / 60.0) if when.has(what) else "never"

func _mark(what: String) -> void:
	if not when.has(what):
		when[what] = played

func _move_look(by: Vector2) -> void:
	match mode:
		"wheel": wheel.turn(by.y * 5.0)
		"pockets": pockets.point(Vector2(by.x, -by.y) * 0.3)
		_:
			yaw -= by.x
			pitch = clampf(pitch - by.y, -1.35, 1.25)

## Put you down somewhere else, looking at something, with nothing left hanging from your hands.
func arrive(p: Vector3, at: Vector3) -> void:
	_let_go()
	_stow()
	player.swept = false
	player.tumble = 0.0
	player.eye = Player.EYE
	pos = p
	cam.position = p + Vector3(0, player.eye, 0)
	var d := at - cam.position
	yaw = atan2(-d.x, -d.z)
	pitch = clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.7, 0.5)
	cam.rotation = Vector3(pitch, yaw, 0)
	_drop_sight()
	if place.site.at.distance_to(Vector2(p.x, p.z)) < 60.0:      # it would be laid a log at a time as you walked up
		place.site.dress()
		place.site.look(p)

## Open one thing, putting away whatever else you had out. The same key puts it back.
func swap(what: String) -> void:
	_stow()
	mode = "" if mode == what else what
	if mode in ["pockets", "map", "sheet"] or mode == "":
		sounds.hand("paper" if mode in ["map", "sheet"] else "cloth")
	wheel.show_wheel(mode == "wheel")
	pockets.open = mode == "pockets"

func act() -> void:
	match mode:
		"pockets":
			var twined: bool = pockets.nearest() == TWINE
			swap("")
			if twined:
				_twine()
		"sheet", "map": swap("")
		"wheel":
			var words: String = wheel.chosen()
			swap("")
			shout(words)
		_: use()

## Ask each part in turn; the first to say yes has it.
func ask(what: String, with: Array) -> bool:
	for p in parts:
		if p.has_method(what) and p.callv(what, with):
			return true
	return false

## Speech from anywhere: a part finds its people with this. bram, tomas, pike, lad0 and lad1 are in the place.
func folk(who: String) -> Node3D:
	if who.begins_with("lad"):
		return place.lads[int(who.right(1))]
	return place.get(who)

# ---- what your hands do ----

func _find_target() -> void:
	var from := cam.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * 4.6, 1 | 2 | 4 | 16)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var thing: Node3D = null
	var kind := ""
	if hit and mode == "" and not held and hit.collider.has_meta("kind"):
		kind = hit.collider.get_meta("kind")
		thing = hit.collider.get_meta("thing")
		hit_at = hit.position
	target_kind = kind
	if thing == target:
		return
	if is_instance_valid(target):
		_shine(target, null)
	target = thing
	if thing and kind not in ["stall", "stack"]:
		_shine(thing, glow)

## What was in front of you is not there to be touched any more.
func _drop_sight() -> void:
	if is_instance_valid(target):
		_shine(target, null)
	target = null
	target_kind = ""

func _shine(n: Node, m: Material) -> void:
	if n is MeshInstance3D:
		n.material_overlay = m
	for c in n.get_children():
		if not c is Label3D:
			_shine(c, m)

func use() -> void:
	if held:
		var was: RigidBody3D = held.body
		_let_go()
		if is_instance_valid(was):
			get_node("Bunch").set_down(was)
		return
	if twine:
		if target_kind == "loose":
			_bind(target)
		else:
			_stow()
		return
	if stroke.on():             # you are in the middle of one, and it is the only one you will get
		return
	if stroke.wants(target_kind, target, hands.current()):
		stroke.begin(target_kind, target, hands.current(), hit_at)
		return
	if ask("tool", [target_kind, target, hands.current(), hit_at]) or ask("use", [target_kind, target]):
		hands.use()
		return
	if target_kind in ["bram", "pike"]:
		tale.tell("met", {who = target_kind})
	match target_kind:
		"satchel", "stall", "pike": _pike()
		"bram", "horse": crew.ask_bram()
		"lad": crew.ask_lad(place.lads.find(target))
		"loose": _loose(target)
		_:
			hands.use()
			if target_kind == "brush":
				sounds.at("twigs", hit_at)

## The stroke has bitten: what comes of it.
func strike(kind: String, thing: Node3D, t: String, at: Vector3) -> void:
	hit_at = at
	for i in (stroke.CUTS if kind == "thicket" or (kind == "bough" and t == "lever") else 1):
		var w := get_node_or_null("Thicket")
		if i > 0 and (not is_instance_valid(thing) or thing.is_queued_for_deletion() or (kind == "thicket" and not w.clumps.has(thing))):
			return
		if w:
			w.ready_at = 0.0       # the pace is the stroke's now
		if not ask("tool", [kind, thing, t, at]) and i == 0:
			if kind == "loose":
				_loose(thing)
			elif kind in ["log", "brush"]:
				_tool(kind, thing, t)

# ---- loose timber ----

## The rope ties it to the horse. The lever shifts what you could never drag. Otherwise take hold.
func _loose(body: RigidBody3D) -> void:
	var t: String = hands.current()
	var heavy := Haul.pace(drift.kg(body), drift.afloat(body)) <= 0.0
	if t == "rope":
		crew.tie("", body)
	elif drift.gripped(body):
		return
	elif heavy and t == "lever":
		sounds.at("bite", hit_at)
		sounds.at("creak", hit_at)
		drift.shove(body, _across(body) * Haul.pry(drift.kg(body), drift.afloat(body)) * stroke.FAR, 1.3)
	elif heavy and not get_node("Lend").willing(body):      # it rocks and settles back
		sounds.at("creak", hit_at, 0.8)
		drift.wake(body)
		body.apply_central_impulse(Vector3(0, 0.5, 0) * body.mass)
	else:
		sound.rustle.play()
		held = drift.hold(body, hit_at, _hand_at)
		player.add_collision_exception_with(body)
		_drop_sight()

## A lever rolls a log sideways, or slides it end on, whichever is nearer to the way you face.
func _across(body: RigidBody3D) -> Vector3:
	var face := -Vector3(sin(yaw), 0, cos(yaw))
	var along := body.global_basis.y.slide(Vector3.UP).normalized()
	var way := along if absf(along.dot(face)) > 0.7 else along.cross(Vector3.UP)
	return way * signf(way.dot(face))

## You drag it at your right side, the rest trailing behind.
func _hand_at() -> Vector3:
	return player.position + Basis(Vector3.UP, yaw) * Vector3(0.24, 1.1, -0.85)

## Your hands stay either side of the log's end wherever you look, as far as your arms reach.
func _carry() -> void:
	var body: RigidBody3D = held.body
	var tip: Vector3 = cam.to_local(body.to_global(held.at + Vector3(0, signf(held.at.y) * 0.1, 0)))
	var at := tip.limit_length(1.0) if tip.z < -0.25 else Vector3(0.24, -0.5, -0.8)
	hands.carry(at, float(body.get_meta("r")), Haul.pace(drift.share(body), drift.afloat(body)) < 0.6, cam.global_basis.inverse() * body.global_basis.y * -signf(held.at.y))
	if played >= wash and drift.afloat(body) > 0.05 and body.linear_velocity.length() > 0.4:
		wash = played + 2.2        # as long as the sound is
		sounds.at("drag", body.global_position)

func _let_go() -> void:
	if not held:
		return
	var body: RigidBody3D = held.body
	held = {}
	if is_instance_valid(body):
		drift.let_go(body)
		var id := body.get_instance_id()
		get_tree().create_timer(0.8).timeout.connect(func() -> void:
			var b := instance_from_id(id) as RigidBody3D
			if b and not (held and held.body == b):
				player.remove_collision_exception_with(b))

func _twine() -> void:
	twine = pockets.things[TWINE][0].duplicate()
	cam.add_child(twine)
	twine.position = Vector3(0.17, -0.2, -0.46)
	twine.scale = Vector3.ONE * 1.3

func _stow() -> void:
	if twine:
		twine.queue_free()
		twine = null

## Whatever lies beside this log on the bank goes into one bunch with it.
func _bind(body: RigidBody3D) -> void:
	var may: Array = drift.loose.filter(func(b: RigidBody3D) -> bool:
		return not b.get_meta("bound") and not drift.gripped(b) and not drift.in_stream(b, RUNNING))
	var i := may.find(body)
	var got: Array = Haul.beside(may.map(func(b: RigidBody3D) -> Array: return drift.logs_in(b)[0].slice(2)), i) if i >= 0 else []
	if got.size() < Haul.FEW:
		get_node("Bunch").explain(body)
		return
	sounds.at("rope", body.global_position)
	_drop_sight()
	drift.bind(got.map(func(k: int) -> RigidBody3D: return may[k]))
	_stow()

## A load reaches the pile.
func bring_in(body: RigidBody3D, by: String) -> void:
	for p: Dictionary in body.get_meta("parts"):
		if not how.has(p.id):
			how[p.id] = by
	if held and held.body == body:
		_let_go()
	if target == body:
		_drop_sight()
	sounds.at("timber", body.global_position)
	place.lay_up(body)

## What the loose timber is doing: brought to the pile, slipping its twine, stopping the mill, or gone.
func _timber(dt: float) -> void:
	if held and not is_instance_valid(held.body):
		held = {}
	var blocked := false
	var wet := {}              # which jams still have timber loose in the stream
	for b: RigidBody3D in drift.loose.duplicate():
		if drift.gripped(b):
			if drift.in_stream(b, RUNNING):
				_whose(b, wet)
		elif drift.in_stream(b, RUNNING):
			_whose(b, wet)
			if absf(b.global_position.z - land.layout.mill[1]) < 6.0:
				blocked = true
				for p: Dictionary in b.get_meta("parts"):
					how[p.id] = "water"
		elif place.by_pile(b) and (b.freeze or b.linear_velocity.length() < 0.3) and not (crew.tied and crew.cargo == b):
			bring_in(b, "bunch" if b.get_meta("bound") else "hand")
	if held and drift.slips(held.body):
		var was: RigidBody3D = held.body
		_let_go()
		drift.slip(was)
	turning = move_toward(turning, 1.0 if place.sites[0].opened and not blocked else 0.0, dt * 0.4)
	place.mill_wheel.rotation.x += dt * 0.55 * turning
	for s: Node3D in place.sites:
		s.quiet = s.quiet + dt if s.opened and not wet.has(s.i) else 0.0
		if s.quiet > 3.0 and not s.done:
			s.done = true
			tale.tell("finished", {jam = _number(s.i)})
			if s.i == 0:
				_mark("finished")

func _whose(b: RigidBody3D, wet: Dictionary) -> void:
	for p: Dictionary in b.get_meta("parts"):
		wet[place.site_of(p.id).i] = true

## How the tale counts jams: 0 to 3 up this stream, then 4 for the great one over the hill.
func _number(i: int) -> int:
	return i + 4 if tale.beyond else i

func _at_jam(p: Vector3) -> void:
	place.near(p)
	tale.jam = _number(place.here)

func _pike() -> void:
	place.pike.turn_to(pos)
	if pockets.satchel:
		place.pike.say("That’s the only one I had. Mind the strap.")
	elif pockets.buy(SATCHEL_COST):
		pockets.satchel = true
		_drop_sight()
		place.satchel.visible = false
		place.satchel.position.y = -50.0
		sounds.hand("cloth")
		place.pike.say("Sixpence, and she’s yours. That’ll carry more than your pouch.")
	else:
		place.pike.say("Sixpence for the satchel. Come back when you have it.")

func _tool(kind: String, thing: Node3D, t: String) -> void:
	var id: String = thing.get_meta("id")
	if kind == "brush":
		sounds.at("chop", hit_at)
		sounds.at("twigs", hit_at)
		_drop_sight()
		place.cut_all(id)       # every clump there is on that log
	else:
		if t == "rod" and hit_at.y < place.site_of(id).up - 0.3:
			_prod()
		elif t == "rope":
			crew.tie(id, null)
		else:
			_heave(id, 2.0 if t == "lever" else 1.0, stroke.LEVER if t == "lever" else stroke.BARE)

## A rod in the packed stuff at the base lets the water bleed.
func _prod() -> void:
	sounds.at("prod", hit_at)
	for i in stroke.PRODS:
		place.site_near(hit_at).jam.prod()
	var s: CPUParticles3D = place._spray(hit_at, 14, 0.8)
	get_tree().create_timer(8.0).timeout.connect(func() -> void: s.emitting = false)
	get_tree().create_timer(9.5).timeout.connect(s.queue_free)

## Put your back into it. What stirs is what it holds. `strength` is what decides whether it can move at all, `worth`
## how far one stroke brings it. A log that would let the water go never comes at the first stroke: it stirs, and groans.
func _heave(id: String, strength: float, worth: float) -> void:
	var site: Node3D = place.site_of(id)
	var p: Dictionary = site.jam.find(id)
	var need: float = site.jam.effort(p)
	if not p.brush and need <= site.jam.hands * strength:
		if p.heaved == 0.0 and _harm(site.jam.copy().take(id)) >= 0.12:
			worth = minf(worth, need - 0.1)
		p.heaved += worth - strength
	var got: String = site.jam.heave(id, strength)
	sounds.at("bite", hit_at)
	match got:
		"brush":
			sounds.at("twigs", hit_at)
			for c: Node3D in site.brush[id]:
				var tw := c.create_tween()
				tw.tween_property(c, "rotation:z", 0.12, 0.08)
				tw.tween_property(c, "rotation:z", 0.0, 0.3)
		"stuck":
			sounds.at("creak", hit_at, 0.75)
			place.stir(id, 0.02)
			_turn(id, 0.012)
		"stirs":
			sounds.at("creak", hit_at)
			place.stir(id, 0.12)
			_turn(id, 0.09)
			_groan(id)
		"free":
			sounds.at("crack" if site.jam.big(p) else "give", hit_at)
			_follow(place.take(id))

## Where you struck it shows: out near an end the log swings about, by what lies on it hardly at all.
func _turn(id: String, much: float) -> void:
	var site: Node3D = place.site_of(id)
	var n: Node3D = site.timber.get(id)
	var p: Dictionary = site.jam.find(id)
	if n == null:
		return
	var way: Vector3 = p.b - p.a
	var t := clampf((hit_at - (p.a as Vector3)).dot(way) / way.length_squared(), 0.0, 1.0)
	for o: Dictionary in site.jam.above(id):
		var c := Geometry3D.get_closest_points_between_segments(p.a, p.b, o.a, o.b)
		if c[0].distance_to(hit_at) < 0.6:
			much *= 0.2
	var by := much * (t - 0.5) * 2.0 * signf(way.x if absf(way.x) > 0.01 else 1.0)
	var tw := n.create_tween()
	tw.tween_method(func(a: float) -> void:
		if site.timber.get(id) == n:
			n.basis = Basis(Vector3.UP, a) * Shape.straight(p.a, p.b), 0.0, by, 0.1).set_ease(Tween.EASE_OUT)
	tw.tween_method(func(a: float) -> void:
		if site.timber.get(id) == n:
			n.basis = Basis(Vector3.UP, a) * Shape.straight(p.a, p.b), by, 0.0, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _harm(out: Dictionary) -> float:
	return out.drop + out.swept.size() * 0.035

## Timber that is about to let the water go tells you: it groans, and the spouts jump.
func _groan(id: String) -> void:
	var site: Node3D = place.site_of(id)
	var c: RefCounted = site.jam.copy()
	var harm := _harm(c.take(id))
	if harm < 0.12:
		return
	sounds.at("groan", Vector3(site.at.x, site.shown, site.at.y))
	for s: CPUParticles3D in site.spill:
		s.initial_velocity_max = 1.2 + minf(harm, 0.6) * 7.0
	get_tree().create_timer(1.6).timeout.connect(func() -> void:
		for s: CPUParticles3D in site.spill:
			s.initial_velocity_max = 1.2)

## What the water and the neighbours do once a log is out.
func _follow(out: Dictionary) -> void:
	var site: Node3D = place.sites[out.site]
	var n := _number(site.i)
	_drop_sight()
	_mark("first")
	tale.tell("log_out", {id = out.id, jam = n, by = "horse" if crew.tied else "hand"})
	for id: String in out.swept:
		tale.tell("log_out", {id = id, jam = n, by = "water"})
	site.surge = maxf(site.surge, clampf(_harm(out) * 2.2, 0.0, 1.0))
	if out.fell.size() > 1:
		for i in mini(out.fell.size(), 4):
			get_tree().create_timer(0.15 + i * 0.13).timeout.connect(func() -> void: sounds.at("timber", Vector3(site.at.x, site.shown, site.at.y)))
	if out.drop > 0.2 or not out.swept.is_empty():
		var s: CPUParticles3D = site.spray(Vector3(site.at.x, site.shown - 0.3, site.at.y + 1.4), 150, 2.4)
		get_tree().create_timer(3.5).timeout.connect(func() -> void: s.emitting = false)
		get_tree().create_timer(5.0).timeout.connect(s.queue_free)
		for i in 2:
			var lad: Node3D = place.lads[i]
			if place.site_near(lad.position) == site and (lad.wade or land.height(lad.position.x, lad.position.z) < site.up - 0.5):
				crew.stand_clear(i)
				lad.say(["Oi! Call out next time!", "I’m soaked through!"][i])
	if out.flood:
		lost = 5.0
		tale.tell("flood", {jam = n})
		site.jam.load = 0.0

func shout(words: String) -> void:
	if ask("shout", [words]):
		return
	var heard := func(f: Node3D) -> bool: return Vector2(f.position.x - pos.x, f.position.z - pos.z).length() < EARSHOT
	match words:
		"Stand clear!":
			for i in 2:
				var lad: Node3D = place.lads[i]
				if heard.call(lad):
					crew.stand_clear(i)
					lad.say(["Clear!", "Coming out!"][i])
		"To work!":
			for i in 2:
				var lad: Node3D = place.lads[i]
				if heard.call(lad) and not crew.pulling:
					crew.to_work(i)
					lad.say(["Right you are.", "In we go."][i])
		"Come here!":
			for i in 2:
				var lad: Node3D = place.lads[i]
				if heard.call(lad):
					crew.stand_clear(i)
					var side := Vector3(cos(yaw), 0, -sin(yaw)) * (i * 1.6 - 0.8)
					var to := pos - Vector3(sin(yaw), 0, cos(yaw)) * 2.6 + side
					if land.water_depth(to.x, to.z) < 0.8:
						lad.go(to.x, to.z)
					lad.say(["What is it?", "Here!"][i])
		"Hold!":
			for i in 2:
				crew.stand_clear(i)
			for f in place.lads + [place.horse, place.bram]:
				f.goal = Vector3.INF
			crew.halt()
		"Good day!":
			for f in [place.tomas, place.pike, place.bram] + place.lads:
				if heard.call(f):
					f.turn_to(pos)
			if heard.call(place.pike): place.pike.say("Good day! Come and look.")
		"Pull!":
			if heard.call(place.bram):
				crew.pull()

## The water follows the rules: down as a jam gives, and up below it when it goes in a rush.
func _water(dt: float) -> void:
	for i in 2:
		var lad: Node3D = place.lads[i]
		if lad.wade and not lad.moving():
			lad_prod += dt
			if lad_prod > 9.0:
				lad_prod = 0.0
				place.site_near(lad.position).jam.prod()
	for s: Node3D in place.water(dt, pos):
		tale.tell("running", {jam = _number(s.i)})
		if s.i == 0:
			_mark("running")
	tale.jam = _number(place.here)
	var heard := 0.0
	for s: Node3D in place.sites:
		heard = maxf(heard, s.rush * (1.0 - smoothstep(60.0, 170.0, s.at.distance_to(Vector2(pos.x, pos.z)))))
	sound.rush.volume_db = lerpf(sound.rush.volume_db, lerpf(-45.0, -5.0, sqrt(heard)), 1.0 - exp(-dt * 2.0))
	if lost > 0.0:             # the rest of the day goes while you shore up a bank
		var go := minf(lost, dt * 1.2)
		lost -= go
		hour += go

# ---- every frame ----

func water_at(p: Vector3) -> float:
	return land.water_level(p.x, p.z)

## How the water runs at a place, in metres a second; and the same for timber.
func flow(p: Vector3) -> Vector3:
	return place.flow(p)

func race(p: Vector3) -> Vector3:
	return place.race(p)

func _walk(dt: float) -> void:
	var w := Vector2.ZERO
	if mode in ["", "map"] and not typing():
		w = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))).limit_length()
	var fast := (RUN if Input.is_physical_key_pressed(KEY_SHIFT) and mode == "" else WALK) * brisk
	last_pos = player.position
	var wish := Basis(Vector3.UP, yaw) * Vector3(w.x, 0, w.y) * fast
	player.tug = Vector3.ZERO
	if held:
		var body: RigidBody3D = held.body
		var at: Vector3 = body.to_global(held.at)
		wish = wish.limit_length(2.5) * maxf(Haul.pace(drift.share(body), drift.afloat(body)), 0.3)
		player.tug = flow(at) * Haul.tug(drift.share(body), drift.afloat(body))
		var off := _hand_at() - at
		off.y = 0.0
		if off.length() > 0.6 and wish.dot(off) > 0.0:      # it holds you back until it comes
			wish -= off.normalized() * wish.dot(off.normalized()) * smoothstep(0.6, 1.1, off.length())
		if drift.torn(held):
			_let_go()
	player.step(dt, wish)
	solid.follow(player.position)
	speed = Vector2(player.velocity.x, player.velocity.z).length() if not player.swept else 0.0
	stepped += speed * dt
	if stepped > (1.55 if speed < 4.0 else 2.3) and player.is_on_floor():
		stepped = 0.0
		sounds.tread()

func _process(dt: float) -> void:
	played += dt
	frames += 1
	if played > 3.0:
		worst = maxf(worst, dt)
	dt = minf(dt, 0.1)
	var arrows := Vector2(float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_UP)))
	if arrows != Vector2.ZERO and mode != "wheel" and not typing():
		_move_look(arrows * dt * 1.5)
	var here := last_pos.lerp(player.position, Engine.get_physics_interpolation_fraction())
	cam.position = here + Vector3(0, player.eye + sin(hands.bob) * 0.012 * minf(speed, 2.5), 0)
	var roll := Time.get_ticks_msec() * 0.001
	cam.rotation = Vector3(pitch + sin(roll * 2.3) * 0.3 * player.tumble, yaw + sin(roll * 1.7) * 0.25 * player.tumble, sin(roll * 2.9) * 0.55 * player.tumble)
	var into: Vector2 = stroke.lean()
	cam.position += cam.basis * Vector3(0, -0.045 * into.x, -0.07 * into.x)
	cam.rotation += Vector3(-0.028 * into.x, 0, 0.012 * into.y)
	paper.walk(pos)
	paper.step(dt, mode)
	wheel.step(dt)
	pockets.step(dt)
	match mode:
		"wheel": hands.empty([Vector3(-0.38, -0.19, -0.6), Vector3(14, -12, 69), 0.5], [Vector3(0.38, -0.19, -0.6), Vector3(14, 12, -69), 0.5])
		"map": hands.empty([Vector3(-paper.grip(), -0.24, -0.581), Vector3(45, -32, 95), 0.62], [Vector3(paper.grip(), -0.24, -0.581), Vector3(45, 32, -95), 0.62])
		"sheet": hands.empty([Vector3(-0.254, -0.304, -0.585), Vector3(51, -39, 86), 0.62], [Vector3(0.254, -0.304, -0.585), Vector3(51, 39, -86), 0.62])
		"pockets":
			if pockets.satchel:
				hands.empty([Vector3(-0.348, -0.142, -0.436), Vector3(25, -8, 92), 0.36], [Vector3(0.348, -0.142, -0.436), Vector3(25, 8, -92), 0.36], true)
			else:
				hands.empty([Vector3(-0.297, 0.054, -0.407), Vector3(38, -32, 58), 0.8], [Vector3(0.297, 0.054, -0.407), Vector3(38, 32, -58), 0.8], true)
		_:
			if held:
				_carry()
			elif twine:
				hands.empty([Vector3(-0.2, -0.27, -0.45), Vector3(20, -25, 40), 0.55], [Vector3(0.2, -0.24, -0.44), Vector3(20, 25, -60), 0.75])
			elif not ask("grasp", []):
				hands.hold()
	hands.step(dt, clampf(speed / 2.5, 0.0, 1.5))
	_water(dt)
	_timber(dt)
	var was := int(hour)
	hour += dt / HOUR
	if hour >= 20.4:
		hour = 5.0
		crew.day_over()
		tale.day += 1
		tale.tell("day", {day = tale.day})
	if int(hour) != was:
		_toll(((int(hour) - 1) % 12) + 1)
	weather.show_hour(hour)
	var near := absf(pos.x - land.cx(pos.z))
	sound.stream.volume_db = lerpf(-12.0, -32.0, clampf(near / 35.0, 0.0, 1.0))

func _toll(n: int) -> void:
	for i in n:
		sound.bell.play()
		await get_tree().create_timer(1.7).timeout

func _physics_process(dt: float) -> void:
	_walk(dt)
	_find_target()
