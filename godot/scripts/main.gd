extends Node3D
## First-person play: walking, looking, and the four things your hands can do.

const Shape := preload("res://scripts/shape.gd")
const Land := preload("res://scripts/land.gd")
const Place := preload("res://scripts/place.gd")
const Hands := preload("res://scripts/hands.gd")
const Wheel := preload("res://scripts/wheel.gd")
const Paper := preload("res://scripts/paper.gd")
const Pockets := preload("res://scripts/pockets.gd")

const EYE := 1.62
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
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ShaderMaterial
var ink: ShaderMaterial
var rope: MeshInstance3D
var sound := {}

var mode := "sheet"          # sheet, map, pockets, wheel, or "" when your hands are free
var pos := Vector3.ZERO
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
var shown := -0.22           # the water as drawn, easing after what the rules say
var warned := false
var opened := false
var lost := 0.0              # hours still to pass while you shore up a bank
var lad_prod := 0.0
var pictures := 0
var frames := 0
var played := 0.0
var worst := 0.0

func _ready() -> void:
	land = Land.new()
	land.name = "Land"
	add_child(land)
	place = Place.new()
	add_child(place)
	_sky()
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
	for t in ["tour", "look"]:
		if "--" + t in OS.get_cmdline_user_args():
			add_child(load("res://tests/%s.gd" % t).new())

func _sky() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_blur = 1.4
	add_child(sun)
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://scripts/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_sun_scatter = 0.12
	var w := WorldEnvironment.new()
	w.environment = env
	add_child(w)
	var over := CanvasLayer.new()
	add_child(over)
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ink = ShaderMaterial.new()
	ink.shader = load("res://scripts/ink.gdshader")
	r.material = ink
	over.add_child(r)
	_light()

## The day: hour, sky overhead, sky at the edge, mist, sun, sun's colour, shade. Dim and misty at
## either end, bright through the middle.
const DAY := [
	[5.0, Color(0.16, 0.19, 0.23), Color(0.33, 0.35, 0.36), 0.055, 0.0, Color(1, 0.8, 0.65), 0.2],
	[6.3, Color(0.43, 0.47, 0.49), Color(0.68, 0.69, 0.66), 0.04, 0.16, Color(1, 0.84, 0.68), 0.36],
	[7.6, Color(0.48, 0.57, 0.62), Color(0.82, 0.78, 0.68), 0.018, 0.5, Color(1, 0.84, 0.64), 0.42],
	[9.5, Color(0.33, 0.52, 0.7), Color(0.82, 0.85, 0.8), 0.0032, 0.98, Color(1, 0.95, 0.85), 0.6],
	[15.5, Color(0.32, 0.51, 0.7), Color(0.84, 0.85, 0.78), 0.0028, 0.98, Color(1, 0.94, 0.82), 0.6],
	[17.8, Color(0.47, 0.52, 0.55), Color(0.86, 0.72, 0.55), 0.007, 0.52, Color(1, 0.7, 0.44), 0.36],
	[19.2, Color(0.36, 0.38, 0.4), Color(0.7, 0.6, 0.49), 0.012, 0.16, Color(1, 0.68, 0.48), 0.32],
	[20.4, Color(0.13, 0.15, 0.19), Color(0.27, 0.25, 0.26), 0.035, 0.0, Color(1, 0.55, 0.35), 0.17],
]

func _light() -> void:
	var i := 0
	while i < DAY.size() - 2 and hour > DAY[i + 1][0]:
		i += 1
	var a: Array = DAY[i]
	var b: Array = DAY[i + 1]
	var t := clampf((hour - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	var top: Color = a[1].lerp(b[1], t)
	var edge: Color = a[2].lerp(b[2], t)
	var lit := lerpf(a[4], b[4], t)
	var shade := lerpf(a[6], b[6], t)
	var up := sin(clampf((hour - 5.0) / 15.4, 0.0, 1.0) * PI)
	sun.rotation = Vector3(-lerpf(0.09, 0.95, up), -(hour - 12.7) / 7.7 * 1.3 + 0.35, 0)
	sun.light_energy = lit
	sun.light_color = a[5].lerp(b[5], t)
	sun.shadow_enabled = lit > 0.05
	env.ambient_light_color = top.lerp(Color(0.8, 0.8, 0.78), 0.6)
	env.ambient_light_energy = shade
	env.fog_light_color = edge
	env.fog_density = lerpf(a[3], b[3], t)
	env.fog_sky_affect = clampf(env.fog_density * 16.0, 0.0, 0.75)
	sky_mat.set_shader_parameter("top", top)
	sky_mat.set_shader_parameter("horizon", edge)
	sky_mat.set_shader_parameter("glow", clampf(lit + 0.25, 0.0, 1.0))
	land.sky(top, edge, clampf(lit * 0.7 + shade, 0.2, 1.1))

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
		print("played %d s, %.0f frames a second, slowest frame %.0f ms, %d pictures, purse %d, satchel %s, horse hired %s, log out %s" % [played, frames / played, worst * 1000.0, pictures, pockets.pence, pockets.satchel, rented, pulled])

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
	var q := PhysicsRayQueryParameters3D.create(from, from - cam.global_basis.z * 4.6)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	var thing: Node3D = null
	var kind := ""
	if hit and mode == "":
		kind = hit.collider.get_meta("kind")
		thing = hit.collider.get_meta("thing")
		hit_at = hit.position
	if thing == target:
		return
	if is_instance_valid(target):
		_shine(target, null)
	target = thing
	target_kind = kind
	if thing and kind != "stall":
		_shine(thing, glow)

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
		target = null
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
			target = null
			place.cut(gone)
	elif target_kind == "log":
		var id: String = target.get_meta("id")
		if t == "rod" and hit_at.y < -0.35:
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
		"stirs": place.stir(id, 0.07)
		"free": _follow(place.take(id))

## What the water and the neighbours do once a log is out.
func _follow(out: Dictionary) -> void:
	target = null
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
				lad.go(6.0 + i * 1.1, 4.4 + i * 0.7)
				lad.say(["Oi! Call out next time!", "I’m soaked through!"][i])
	if out.flood:
		lost = 5.0
		place.jam.load = 0.0
		place.tomas.say("My meadow’s under water! You’ll shore that bank with me, now!", 7.0)
	elif not opened and place.jam.open():
		opened = true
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
					lad.go(6.0 + i * 1.1, 4.4 + i * 0.7)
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
	elif place.lads.any(func(l: Node3D) -> bool: return land.height(l.position.x, l.position.z) < -0.4):
		place.bram.say("Not with the lads down there! Call them clear.")
	else:
		pulling = true
		place.bram.say("Walk on, Juno!")
		place.horse.go(23.0, -1.5)
		place.bram.go(24.0, 0.6)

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
			if not pulled and log_ends[0].x > 0.4:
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
		place.tomas.say("She’s running! She’s running!", 6.0)
	var was := shown
	shown = lerpf(shown, j.level, 1.0 - exp(-dt * 0.5))
	var rush := clampf(j.load / j.DITCHES + (was - shown) / maxf(dt, 0.001) * 2.0, 0.0, 1.0)
	land.set_levels(shown, -1.3 + rush * 0.55)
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

func _walk(dt: float) -> void:
	var w := Vector2.ZERO
	if mode in ["", "map"]:
		w = Vector2(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
			float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))).limit_length()
	var fast := 4.4 if Input.is_physical_key_pressed(KEY_SHIFT) and mode == "" else 2.5
	var depth: float = land.water_depth(pos.x, pos.z)
	speed = lerpf(speed, w.length() * fast * (1.0 - minf(depth, 0.8) * 0.6), 1.0 - exp(-dt * 9.0))
	if w != Vector2.ZERO:
		var d := (Basis(Vector3.UP, yaw) * Vector3(w.x, 0, w.y)).normalized() * speed * dt
		for part: Vector3 in [Vector3(d.x, 0, 0), Vector3(0, 0, d.z)]:
			if _can_stand(pos + part):
				pos += part
	pos.y = lerpf(pos.y, land.height(pos.x, pos.z), 1.0 - exp(-dt * 12.0))
	stepped += speed * dt
	if stepped > 1.55:
		stepped = 0.0
		sound.step.pitch_scale = randf_range(0.85, 1.1)
		sound.step.play()

func _can_stand(p: Vector3) -> bool:
	if absf(p.x) > 112.0 or absf(p.z) > 112.0 or land.water_depth(p.x, p.z) > 1.05:
		return false
	if absf(p.z + 1.6) < 2.3 and absf(p.x - land.cx(p.z)) < 4.7:
		return false
	for b in [["mill", 6.0], ["cottage", 4.4], ["church", 7.5], ["stall", 1.5]]:
		if land.spot(b[0]).distance_to(Vector2(p.x, p.z)) < b[1]:
			return false
	for f in [place.horse, place.bram, place.tomas, place.pike] + place.lads:
		var far := Vector2(f.position.x - p.x, f.position.z - p.z).length()
		if far < (1.1 if f.is_horse else 0.55) and far < Vector2(f.position.x - pos.x, f.position.z - pos.z).length():
			return false
	return true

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
	_walk(dt)
	cam.position = pos + Vector3(0, EYE + sin(hands.bob) * 0.012 * minf(speed, 2.5), 0)
	cam.rotation = Vector3(pitch, yaw, 0)
	paper.walk(pos)
	paper.step(dt, mode)
	wheel.step(dt)
	pockets.step(dt)
	match mode:
		"wheel": hands.empty([Vector3(-0.27, -0.05, -0.3), Vector3(58, -24, 78), 0.3], [Vector3(0.27, -0.05, -0.3), Vector3(58, 24, -78), 0.3])
		"map": hands.empty([Vector3(-0.42, -0.23, -0.56), Vector3(48, -28, 24), 0.62], [Vector3(0.42, -0.23, -0.56), Vector3(48, 28, -24), 0.62])
		"sheet": hands.empty([Vector3(-0.26, -0.2, -0.53), Vector3(48, -24, 24), 0.62], [Vector3(0.26, -0.2, -0.53), Vector3(48, 24, -24), 0.62])
		"pockets":
			if pockets.satchel:
				hands.empty([Vector3(-0.29, -0.1, -0.5), Vector3(30, -20, 70), 0.7], [Vector3(0.29, -0.1, -0.5), Vector3(30, 20, -70), 0.7])
			else:
				hands.empty([Vector3(-0.215, 0.005, -0.47), Vector3(38, -32, 58), 0.8], [Vector3(0.215, 0.005, -0.47), Vector3(38, 32, -58), 0.8])
		_: hands.hold()
	# Ease the scratches off whatever you are trying to read.
	ink.set_shader_parameter("strength", move_toward(ink.get_shader_parameter("strength") if ink.get_shader_parameter("strength") != null else 1.0, (1.0 - 0.6 * clampf(sun.light_energy, 0.0, 1.0)) if mode == "" else 0.3, dt * 3.0))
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
	_light()
	var near := absf(pos.x - land.cx(pos.z))
	sound.stream.volume_db = lerpf(-12.0, -32.0, clampf(near / 35.0, 0.0, 1.0))

func _toll(n: int) -> void:
	for i in n:
		sound.bell.play()
		await get_tree().create_timer(1.7).timeout

func _physics_process(_dt: float) -> void:
	_find_target()
