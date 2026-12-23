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
const Weather := preload("res://scripts/weather.gd")
const Pockets := preload("res://scripts/pockets.gd")

const EARSHOT := 26.0
const SATCHEL_COST := 6
const HORSE_COST := 8
const HOUR := 60.0           # real seconds to an hour of the day

var land: Node3D
var place: Node3D
var cam: Camera3D
var hands: Node3D
var wheel: Node3D
var paper: Node3D
var pockets: Node3D
var weather: Node3D
var rope: MeshInstance3D
var sound := {}

var mode := "sheet"          # sheet, map, pockets, wheel, or "" when your hands are free
var pos: Vector3:
	get: return player.position
	set(p):
		player.position = p
		player.velocity = Vector3.ZERO
		last_pos = p
		solid.follow(p)
var player: CharacterBody3D
var solid: Node3D
var drift: Node3D
var last_pos := Vector3.ZERO
var surge := 0.0             # the rush below the jam, 0 to 1, dying away
var rush := 0.0
var yaw := 0.0
var pitch := -0.08
var speed := 0.0
var stepped := 0.0
var hour := 6.3
var target: Node3D
var target_kind := ""
var tied := false
var rented := false
var pulling := false
var pulled := false
var log_ends: Array[Vector3] = []
var glow: StandardMaterial3D
var hit_at := Vector3.ZERO
var shown := -0.2           # the water as drawn, easing after what the rules say
var warned := false
var opened := false
var lost := 0.0              # hours still to pass while you shore up a bank
var lad_prod := 0.0
var pictures := 0
var frames := 0
var played := 0.0
var when := {}               # seconds played at the first log out, the stream running, and finished
var took := 0                # times the water took you
var left := {hand = 0, bunch = 0, horse = 0, water = 0}      # how each log got out of the stream
var worst := 0.0

func _ready() -> void:
	land = Land.new()
	land.name = "Land"
	add_child(land)
	place = Place.new()
	add_child(place)
	solid = Solid.new()
	solid.land = land
	add_child(solid)
	solid.wall(place.buildings, [place.satchel, place.mill_wheel])
	player = Player.new()
	drift = Drift.new()
	for b: Node3D in [player, drift]:
		b.land = land
		b.flow = flow
		b.level = water_at
	add_child(player)
	drift.player = player
	add_child(drift)
	place.drift = drift
	player.knocked.connect(func() -> void:
		took += 1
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
	rope = Shape.put(self, Shape.tube(0.022, 0.022, 1.0, 5), Color(0.62, 0.51, 0.33))
	rope.visible = false
	glow = StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.86, 0.5, 0.2)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for s in ["stream", "rush", "bell", "knock", "step", "rustle"]:
		var a := AudioStreamPlayer.new()
		var w: AudioStreamWAV = load("res://audio/%s.wav" % s)
		if s in ["stream", "rush"]:
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_end = int(w.get_length() * w.mix_rate)
		a.stream = w
		a.volume_db = {"stream": -17.0, "rush": -60.0, "bell": -21.0, "step": -20.0}.get(s, -9.0)
		add_child(a)
		sound[s] = a
	sound.stream.play()
	sound.rush.play()
	var st: Vector2 = land.spot("start")
	pos = Vector3(st.x, land.height(st.x, st.y), st.y)
	yaw = 0.36
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for t in ["tour", "look", "body", "look_hauling"]:
		if "--" + t in OS.get_cmdline_user_args():
			add_child(load("res://tests/%s.gd" % t).new())

# ---- input ----

func _unhandled_input(e: InputEvent) -> void:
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
				if mode == "":
					sound.rustle.play()
					hands.next_tool()
				else:
					swap("")
			KEY_ENTER, KEY_SPACE, KEY_E: act()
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
	get_viewport().get_texture().get_image().save_jpg(dir.path_join("yours-%02d.jpg" % pictures), 0.9)
	sound.knock.play()

func _exit_tree() -> void:
	if frames > 60:
		print("played %d s, %.0f frames a second, slowest frame %.0f ms, %d pictures, purse %d, satchel %s, horse hired %s, " % [played, frames / played, worst * 1000.0, pictures, pockets.pence, pockets.satchel, rented]
			+ "first log out %s, stream running %s, finished %s, floods %d, swept off your feet %d, " % (["first", "running", "finished"].map(_clock) + [place.jam.floods, took])
			+ "logs by hand %d, bunch %d, horse %d, water %d" % [left.hand, left.bunch, left.horse, left.water])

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

## Open one thing, putting away whatever else you had out. The same key puts it back.
func swap(what: String) -> void:
	mode = "" if mode == what else what
	if mode in ["pockets", "map", "sheet"] or mode == "":
		sound.rustle.play()
	wheel.show_wheel(mode == "wheel")
	pockets.open = mode == "pockets"

func act() -> void:
	match mode:
		"sheet", "map", "pockets": swap("")
		"wheel":
			var words: String = wheel.chosen()
			swap("")
			shout(words)
		_: use()

# ---- what your hands do ----

func _find_target() -> void:
	var from := cam.global_position
	var q := PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * 4.6, 1 | 2 | 16)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var thing: Node3D = null
	var kind := ""
	if hit and mode == "" and hit.collider.has_meta("kind"):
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

## What you had hold of is gone.
func _empty() -> void:
	target = null
	target_kind = ""

func _shine(n: Node, m: Material) -> void:
	if n is MeshInstance3D:
		n.material_overlay = m
	for c in n.get_children():
		if not c is Label3D:
			_shine(c, m)

func use() -> void:
	match target_kind:
		"satchel", "stall", "pike": _pike()
		"bram", "horse": _bram()
		"tomas": place.tomas.say("No water, no hay. But loose it all at once and you’ll drown my meadow instead.")
		"lad": target.say(["Whole stream’s sat behind this, look.", "We’ll stand clear if you shout for it."][place.lads.find(target)])
		_:
			hands.use()
			_tool()

func _pike() -> void:
	place.pike.turn_to(pos)
	if pockets.satchel:
		place.pike.say("That’s the only one I had. Mind the strap.")
	elif pockets.buy(SATCHEL_COST):
		pockets.satchel = true
		_empty()
		place.satchel.visible = false
		place.satchel.position.y = -50.0
		sound.rustle.play()
		place.pike.say("Sixpence, and she’s yours. That’ll carry more than your pouch.")
	else:
		place.pike.say("Sixpence for the satchel. Come back when you have it.")

func _bram() -> void:
	place.bram.turn_to(pos)
	if pulled:
		place.bram.say("That’s how it’s done. She’s yours till sundown.")
	elif rented:
		place.bram.say("Cut the big one clean, tie it, get those lads out, then shout for her to pull.")
	elif pockets.buy(HORSE_COST):
		rented = true
		place.bram.say("Eightpence, and Juno’s yours for the day. Big logs or a bound bunch. She’ll not be bothered for sticks.")
	else:
		place.bram.say("Eightpence the day for the horse. She eats whether she works or no.")

func _tool() -> void:
	var t: String = hands.current()
	if target_kind == "brush":
		sound.rustle.play()
		if t == "billhook":
			var gone := target
			_empty()
			place.cut(gone)
	elif target_kind == "log":
		var id: String = target.get_meta("id")
		if t == "rod" and hit_at.y < -0.3:
			_prod()
		elif t == "rope":
			_tie(id)
		else:
			_heave(id, 2.0 if t == "lever" else 1.0)

## A rod in the packed stuff at the base lets the water bleed.
func _prod() -> void:
	sound.knock.pitch_scale = 0.7
	sound.knock.play()
	place.jam.prod()
	var s: CPUParticles3D = place._spray(hit_at, 14, 0.8)
	get_tree().create_timer(8.0).timeout.connect(func() -> void: s.emitting = false)
	get_tree().create_timer(9.5).timeout.connect(s.queue_free)

## Put your back into it. What stirs is what it holds.
func _heave(id: String, strength: float) -> void:
	var got: String = place.jam.heave(id, strength)
	sound.knock.pitch_scale = {"stuck": 0.55, "brush": 0.8, "stirs": 1.0, "free": 1.15}[got]
	sound.knock.play()
	match got:
		"brush":
			sound.rustle.play()
			for c: Node3D in place.brush[id]:
				var tw := c.create_tween()
				tw.tween_property(c, "rotation:z", 0.12, 0.08)
				tw.tween_property(c, "rotation:z", 0.0, 0.3)
		"stuck": place.stir(id, 0.012)
		"stirs":
			place.stir(id, 0.07)
			_groan(id)
		"free": _follow(place.take(id))

func _harm(out: Dictionary) -> float:
	return out.drop + out.swept.size() * 0.035

## Timber that is about to let the water go tells you: it groans, and the spouts jump.
func _groan(id: String) -> void:
	var c: RefCounted = place.jam.copy()
	var harm := _harm(c.take(id))
	if harm < 0.12:
		return
	sound.knock.pitch_scale = 0.38
	sound.knock.play()
	for s: CPUParticles3D in place.spill.slice(0, 5):
		s.initial_velocity_max = 1.2 + minf(harm, 0.6) * 7.0
	get_tree().create_timer(1.6).timeout.connect(func() -> void:
		for s: CPUParticles3D in place.spill.slice(0, 5):
			s.initial_velocity_max = 1.2)

## What the water and the neighbours do once a log is out.
func _follow(out: Dictionary) -> void:
	_empty()
	_mark("first")
	left["horse" if pulled and not "great" in place.timber and pulling else "hand"] += 1
	left.water += out.swept.size()
	surge = maxf(surge, clampf(_harm(out) * 2.2, 0.0, 1.0))
	if out.fell.size() > 1:
		for i in mini(out.fell.size(), 4):
			get_tree().create_timer(0.15 + i * 0.13).timeout.connect(func() -> void: sound.knock.play())
	if out.drop > 0.2 or not out.swept.is_empty():
		var s: CPUParticles3D = place._spray(Vector3(place.jam.x0, shown - 0.3, -0.6), 150, 2.4)
		get_tree().create_timer(3.5).timeout.connect(func() -> void: s.emitting = false)
		get_tree().create_timer(5.0).timeout.connect(s.queue_free)
		for i in 2:
			var lad: Node3D = place.lads[i]
			if lad.wade:
				lad.wade = false
				lad.go(9.0 + i * 1.1, 4.4 + i * 0.7)
				lad.say(["Oi! Call out next time!", "I’m soaked through!"][i])
	if out.flood:
		lost = 5.0
		place.jam.load = 0.0
		place.tomas.say("My meadow’s under water! You’ll shore that bank with me, now!", 7.0)
	elif not opened and place.jam.open():
		opened = true
		_mark("running")
		place.tomas.say("She’s running! She’s running!", 6.0)

func _tie(id: String) -> void:
	if tied or pulled:
		return
	if id != "great":
		place.bram.say("Not that stick! Juno’s for the big one, or a bunch bound together.")
	elif place.jam.find(id).brush:
		place.bram.say("It’s all fouled up. Cut the brush off it first or the rope will slip.")
	elif not rented:
		place.bram.say("And whose horse is pulling that? Eightpence the day.")
	else:
		tied = true
		place.bram.say("That’s a good hitch. Now mind those lads.")

func shout(words: String) -> void:
	var heard := func(f: Node3D) -> bool: return Vector2(f.position.x - pos.x, f.position.z - pos.z).length() < EARSHOT
	match words:
		"Stand clear!":
			for i in 2:
				var lad: Node3D = place.lads[i]
				if heard.call(lad):
					lad.wade = false
					lad.go(9.0 + i * 1.1, 4.4 + i * 0.7)
					lad.say(["Clear!", "Coming out!"][i])
		"To work!":
			for i in 2:
				var lad: Node3D = place.lads[i]
				if heard.call(lad) and not pulling:
					lad.wade = true
					lad.go([-1.7, 1.1][i], [1.5, 2.0][i])
					lad.say(["Right you are.", "In we go."][i])
		"Come here!":
			for i in 2:
				var lad: Node3D = place.lads[i]
				if heard.call(lad):
					lad.wade = false
					var side := Vector3(cos(yaw), 0, -sin(yaw)) * (i * 1.6 - 0.8)
					var to := pos - Vector3(sin(yaw), 0, cos(yaw)) * 2.6 + side
					if land.water_depth(to.x, to.z) < 0.8:
						lad.go(to.x, to.z)
					lad.say(["What is it?", "Here!"][i])
		"Hold!":
			for f in place.lads + [place.horse, place.bram]:
				f.goal = Vector3.INF
			if pulling:
				pulling = false
				place.bram.say("Whoa, Juno.")
		"Good day!":
			for f in [place.tomas, place.pike, place.bram] + place.lads:
				if heard.call(f):
					f.turn_to(pos)
			if heard.call(place.tomas): place.tomas.say("And to you.")
			if heard.call(place.pike): place.pike.say("Good day! Come and look.")
		"Pull!": _pull(heard)

func _pull(heard: Callable) -> void:
	if pulled or not heard.call(place.bram):
		return
	if not tied:
		place.bram.say("Pull what? There’s nothing tied.")
	elif place.lads.any(func(l: Node3D) -> bool: return land.height(l.position.x, l.position.z) < -0.3):
		place.bram.say("Not with the lads down there! Call them clear.")
	else:
		pulling = true
		place.bram.say("Walk on, Juno!")
		place.horse.go(28.0, -1.5)
		place.bram.go(29.0, 0.6)

func _haul(dt: float) -> void:
	var h: Node3D = place.horse
	var back := h.position + Vector3(sin(h.rotation.y), 0, cos(h.rotation.y)) * 1.1 + Vector3(0, 0.95, 0)
	if tied and not pulled and not place.timber.has("great"):
		tied = false               # you had it out yourself
	if tied and not pulled and not pulling:
		var g: Dictionary = place.jam.find("great")      # it lies wherever the jam has it
		log_ends.assign([g.a, g.b])
	if tied:
		if (pulling or pulled) and log_ends[1].distance_to(back) > 3.2:
			var r := 0.36
			var was := log_ends[0]
			log_ends[1] = back + (log_ends[1] - back).normalized() * 3.2
			log_ends[1].y = maxf(land.height(log_ends[1].x, log_ends[1].z) + r, lerpf(log_ends[1].y, land.height(log_ends[1].x, log_ends[1].z) + r, dt * 1.5))
			var tail := log_ends[1] + (was - log_ends[1]).normalized() * 8.3
			tail.y = maxf(tail.y, land.height(tail.x, tail.z) + r * 0.6)
			log_ends[0] = tail
			Shape.lay(place.great, log_ends[0], log_ends[1])
			place.great.scale = Vector3.ONE
			if not pulled and log_ends[0].x > 3.0:
				_breach()
		Shape.lay(rope, log_ends[1], back)
	rope.visible = tied
	if pulling and not h.moving():
		pulling = false
		place.bram.say("Good girl. That’s one less.")

func _breach() -> void:
	pulled = true
	_follow(place.take("great", true))

## The water follows the rules: down as the jam gives, and up below when it goes in a rush.
func _water(dt: float) -> void:
	var j: RefCounted = place.jam
	for i in 2:
		var lad: Node3D = place.lads[i]
		if lad.wade and not lad.moving():
			lad_prod += dt
	if lad_prod > 9.0:
		lad_prod = 0.0
		j.prod()
	j.pass_time(dt)
	if not opened and j.open():
		opened = true
		_mark("running")
		place.tomas.say("She’s running! She’s running!", 6.0)
	shown = lerpf(shown, j.level, 1.0 - exp(-dt * 0.5))
	surge = maxf(0.0, surge - dt / 15.0)
	rush = lerpf(rush, clampf(maxf(surge, j.load / j.DITCHES * 0.35), 0.0, 1.0), 1.0 - exp(-dt * 2.5))
	place.sink(shown)
	land.set_levels(shown, land.layout.stream.trickle + rush * 0.6)
	sound.rush.volume_db = lerpf(sound.rush.volume_db, lerpf(-45.0, -5.0, sqrt(rush)), 1.0 - exp(-dt * 2.0))
	for s: CPUParticles3D in place.spill.slice(0, 5):
		s.position.y = minf(-0.62, shown - 0.15)
		s.emitting = not opened
	if j.load > j.DITCHES * 0.65 and not warned:
		warned = true
		place.tomas.say("The ditches! She’s running high! Go easy up there!", 5.0)
	elif j.load < 0.1:
		warned = false
	if lost > 0.0:             # the rest of the day goes while you shore up a bank
		var go := minf(lost, dt * 1.2)
		lost -= go
		hour += go

# ---- every frame ----

func water_at(p: Vector3) -> float:
	return shown if p.z < land.layout.jam[1] else land.low_y

## How the water runs at a place, in metres a second.
func flow(p: Vector3) -> Vector3:
	var way := Vector3(land.cx(p.z + 1.0) - land.cx(p.z), 0, 1).normalized()
	var side := absf(p.x - land.cx(p.z)) / float(land.layout.stream.bank_half)
	var slack := clampf(1.25 - side * side, 0.0, 1.0)            # slower by the banks
	if p.z < land.layout.jam[1]:
		return way * (0.05 + rush * 1.6 * clampf(1.0 + (p.z - land.layout.jam[1]) / 9.0, 0.0, 1.0)) * slack
	return way * (0.35 + rush * 5.2) * slack

func _walk(dt: float) -> void:
	var w := Vector2.ZERO
	if mode in ["", "map"]:
		w = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))).limit_length()
	var fast := 4.4 if Input.is_physical_key_pressed(KEY_SHIFT) and mode == "" else 2.5
	last_pos = player.position
	player.step(dt, Basis(Vector3.UP, yaw) * Vector3(w.x, 0, w.y) * fast)
	solid.follow(player.position)
	speed = Vector2(player.velocity.x, player.velocity.z).length() if not player.swept else 0.0
	stepped += speed * dt
	if stepped > 1.55 and player.is_on_floor():
		stepped = 0.0
		sound.step.pitch_scale = randf_range(0.85, 1.1) * (0.8 if player.depth() > 0.1 else 1.0)
		sound.step.play()

func _process(dt: float) -> void:
	played += dt
	frames += 1
	if played > 3.0:
		worst = maxf(worst, dt)
	dt = minf(dt, 0.1)
	var arrows := Vector2(float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT)),
		float(Input.is_physical_key_pressed(KEY_DOWN)) - float(Input.is_physical_key_pressed(KEY_UP)))
	if arrows != Vector2.ZERO and mode != "wheel":
		_move_look(arrows * dt * 1.5)
	var here := last_pos.lerp(player.position, Engine.get_physics_interpolation_fraction())
	cam.position = here + Vector3(0, player.eye + sin(hands.bob) * 0.012 * minf(speed, 2.5), 0)
	var roll := Time.get_ticks_msec() * 0.001
	cam.rotation = Vector3(pitch + sin(roll * 2.3) * 0.3 * player.tumble, yaw + sin(roll * 1.7) * 0.25 * player.tumble, sin(roll * 2.9) * 0.55 * player.tumble)
	paper.walk(pos)
	paper.step(dt, mode)
	wheel.step(dt)
	pockets.step(dt)
	match mode:
		"wheel": hands.empty([Vector3(-0.38, -0.19, -0.6), Vector3(14, -12, 69), 0.5], [Vector3(0.38, -0.19, -0.6), Vector3(14, 12, -69), 0.5])
		"map": hands.empty([Vector3(-0.412, -0.24, -0.581), Vector3(45, -32, 95), 0.62], [Vector3(0.412, -0.24, -0.581), Vector3(45, 32, -95), 0.62])
		"sheet": hands.empty([Vector3(-0.254, -0.304, -0.585), Vector3(51, -39, 86), 0.62], [Vector3(0.254, -0.304, -0.585), Vector3(51, 39, -86), 0.62])
		"pockets":
			if pockets.satchel:
				hands.empty([Vector3(-0.348, -0.142, -0.436), Vector3(25, -8, 92), 0.36], [Vector3(0.348, -0.142, -0.436), Vector3(25, 8, -92), 0.36], true)
			else:
				hands.empty([Vector3(-0.297, 0.054, -0.407), Vector3(38, -32, 58), 0.8], [Vector3(0.297, 0.054, -0.407), Vector3(38, 32, -58), 0.8], true)
		_: hands.hold()
	hands.step(dt, clampf(speed / 2.5, 0.0, 1.5))
	_haul(dt)
	_water(dt)
	place.mill_wheel.rotation.x += dt * (0.55 if opened else 0.0)
	var was := int(hour)
	hour += dt / HOUR
	if hour >= 20.4:
		hour = 5.0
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
