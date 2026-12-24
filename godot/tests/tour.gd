extends Node
## Plays the scene with real key and pointer events and checks what happens.
## Run: godot --headless --path godot --fixed-fps 30 -- --bare --tour .
## Without --headless it also saves pictures to the folder named last.

var m: Node3D
var out := ""
var bad := 0
var ended := false           # a script error stops the tour part way without a failure

func _ready() -> void:
	m = get_parent()
	var a := OS.get_cmdline_user_args()
	out = a[a.find("--tour") + 1]
	_play.call_deferred()

func wait(s: float) -> void:
	await get_tree().create_timer(s).timeout

func key(k: Key, held := 0.0) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = down
		Input.parse_input_event(e)
		await wait(held if down and held > 0.0 else 0.06)

## `glance`: if the click empties your hands, look straight up before anything else can be under them.
var clicks := 0
var stirred := false         # what a stroke was aimed at moved, and stayed where it was

## A click, and if it began a stroke, the whole of the stroke.
func click(glance := false) -> void:
	clicks += 1
	var had: int = m.place.jam.logs.size()
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		Input.parse_input_event(e)
		Input.flush_buffered_events()
		if glance and m.target == null:
			m.pitch = 1.2
			m.cam.rotation.x = 1.2
		await wait(0.06)
	var thing: Node3D = m.target
	var was := thing.position if thing else Vector3.ZERO
	while m.stroke.on():
		await get_tree().process_frame
		stirred = stirred or (m.target_kind == "log" and m.target == thing and thing.position != was and m.place.jam.logs.size() == had)
		if glance and m.place.jam.logs.size() < had:
			m.pitch = 1.2
			m.cam.rotation.x = 1.2

func slide(d: Vector2) -> void:
	var e := InputEventMouseMotion.new()
	e.relative = d
	Input.parse_input_event(e)
	await wait(0.05)

func shot(name_: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(name_ + ".png"))

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what + "  (%d s)" % (Time.get_ticks_msec() / 1000))
	bad += 0 if ok else 1

func face(p: Vector3) -> void:
	var d: Vector3 = p - (m.pos + Vector3(0, m.player.eye, 0))
	m.yaw = atan2(-d.x, -d.z)
	m.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await wait(0.25)

func stand(x: float, z: float) -> void:
	m.pos = Vector3(x, m.land.height(x, z) + 0.05, z)
	await wait(0.1)

func tool(t: String) -> void:
	while m.hands.current() != t:
		await key(KEY_O)
	await wait(0.6)

func say(words: String) -> void:
	await key(KEY_U)
	await wait(0.4)
	while m.wheel.chosen() != words:
		await key(KEY_DOWN)
	await wait(0.5)

func _play() -> void:
	await wait(1.2)
	await shot("01-sheet")
	check("the drawn jam matches the rules", m.place.timber.size() == m.place.jam.logs.size())
	check("starts with the sheet in hand", m.mode == "sheet")
	await click()
	await wait(0.9)
	check("a click folds it away", m.mode == "")
	for t in ["rod", "billhook", "lever", "rope"]:
		await tool(t)
		await shot("02-" + t)
	var before: Vector3 = m.pos
	await key(KEY_W, 0.8)
	check("W walks", m.pos.distance_to(before) > 0.8)
	var y: float = m.yaw
	await slide(Vector2(60, 0))
	check("the pointer looks about", absf(m.yaw - y) > 0.05)
	await key(KEY_I)
	await wait(0.8)
	await slide(Vector2(-160, 60))
	await wait(0.5)
	await shot("03-pockets")
	check("pockets hold fifteen pence", m.pockets.things[0][1] == "fifteen pence")
	await key(KEY_P)
	await wait(0.9)
	await shot("04-map-early")
	check("P swaps straight to the map", m.mode == "map" and not m.pockets.open)
	var early: float = m.paper.drawn()
	for p in [[47, 60], [142, 108], [24, 150], [-3, -80], [24, -184], [20, -366]]:
		await stand(p[0], p[1])
	check("the map fills in as you walk", m.paper.drawn() > early * 2.0)
	await stand(10, 4)
	await wait(0.4)
	await shot("05-map-later")
	await key(KEY_P)

	await stand(15.2, 13)
	await face(m.place.satchel.global_position)
	await wait(0.3)
	await shot("06-stall")
	check("the satchel can be picked out", m.target_kind == "satchel")
	await click()
	await wait(0.5)
	check("sixpence buys the satchel", m.pockets.satchel and m.pockets.pence == 9)
	await shot("07-pike")
	await key(KEY_I)
	await wait(0.9)
	await shot("08-satchel")
	await key(KEY_I)

	await stand(9.0, 1.4)
	await face(m.place.great.global_position + Vector3(2.5, 0.3, 0.2))
	await tool("rope")
	await say("Pull!")
	await click()
	check("nothing to pull yet", not m.crew.pulling)
	await tool("billhook")
	for i in 12:
		if m.place.brush.great.is_empty():
			break
		await face(m.place.brush.great[-1].global_position)
		await click()
		await wait(0.65)
	check("the billhook clears the big log", not m.place.jam.find("great").brush)
	await tool("rope")
	await face(m.place.great.global_position + m.place.great.basis.y.normalized() * 3.7)
	await shot("09-great-log")
	check("the big log is in reach", m.target_kind == "log" and m.target == m.place.great)
	await click()
	check("no hitch before the horse is hired", not m.crew.tied)
	await stand(12.5, 2.0)
	await face(m.place.bram.global_position + Vector3(0, 1.3, 0))
	await click()
	await wait(0.4)
	await shot("10-bram")
	check("eightpence hires the horse", m.crew.rented and m.pockets.pence == 1)
	await stand(9.0, 1.4)
	await face(m.place.great.global_position + m.place.great.basis.y.normalized() * 3.7)
	await click()
	check("the log is hitched", m.crew.tied)
	await stand(9.6, 6.2)
	await face(Vector3(2.5, 0.0, -1.0))
	await say("Pull!")
	await shot("11-wheel")
	await click()
	await wait(0.4)
	await shot("12-refused")
	check("the horse will not pull with lads below", not m.crew.pulling)
	await say("Stand clear!")
	await click()
	await wait(0.5)
	await shot("13-stand-clear")
	await wait(4.5)
	await say("Pull!")
	await click()
	check("now she pulls", m.crew.pulling)
	for i in 60:
		await wait(0.25)
		if not m.place.timber.has("great"):
			break
	check("the log comes out and the water goes", not m.place.timber.has("great"))
	await wait(1.2)
	await shot("14-breach")
	for i in 120:
		await wait(0.25)
		if not m.crew.pulling:
			break
	check("she draws it to the pile", m.how.get("great") == "horse" and m.place.pile.pile.size() == 1)
	await wait(2.0)
	await shot("15-pile")
	var lad: Node3D = m.place.lads[0]
	await stand(lad.position.x + 1.4, lad.position.z - 1.2)
	await face(lad.position + Vector3(0, 1.1, 0))
	await click()
	check("a lad says his price before you pay", m.crew.lads[0].asked and m.pockets.pence == 1)
	await wait(0.4)
	await click()
	check("and will not work for a penny", not m.crew.lads[0].paid and m.pockets.pence == 1)
	await by_hand()
	check("the tour gets to its end", ended)
	print("fps ", Engine.get_frames_per_second(), "  failures ", bad)
	get_tree().quit(1 if bad else 0)

## Work the rest of the jam from the stream bed, only with what a player can see and reach.
func by_hand() -> void:
	var jam: RefCounted = m.place.jam
	var before: int = jam.logs.size()
	await stand(0.8, 1.6)
	await tool("rod")
	await face(Vector3(jam.x0 + 0.6, -0.7, -1.4))
	check("the rod finds the base (%s)" % m.target_kind, m.target_kind == "log")
	for i in 8:
		await click()
		await wait(0.3)
	check("prodding opens a leak", jam.leak > 0.005)
	await wait(60.0)
	check("the pool bleeds down with no flood (%.2f)" % jam.level, jam.level < -0.5 and jam.floods == 0)
	stirred = false
	var clicked := false
	for turn in 420:
		if jam.open():
			break
		var spot := Vector3(jam.x0 + [-4.4, -2.6, -1.0, 0.8, 2.6, 4.4][turn % 6], 0, 1.6 + 0.7 * (turn / 6 % 2))
		await stand(spot.x, spot.z)
		var best := {}
		for p: Dictionary in jam.logs:
			var mid: Vector3 = (p.a + p.b) * 0.5
			if absf(mid.x - spot.x) < 2.2 and jam.effort(p) < 26.0 and (best.is_empty() or mid.y > (best.a.y + best.b.y) * 0.5):
				best = p
		if best.is_empty():
			continue
		await face((best.a + best.b) * 0.5)
		if m.target_kind == "brush":
			await tool("billhook")
			await click()
			await wait(0.3)
		elif m.target_kind == "log":
			await tool("lever")
			for i in 12:
				if m.target_kind != "log":
					break
				var held: int = jam.logs.size()
				await click(true)
				if jam.logs.size() < held and not clicked:      # looking up as it came free: nothing there to touch
					clicked = true
					check("your hands are empty once a log is free (%s)" % m.target_kind, m.target == null and m.target_kind == "")
					await click()
					break
				await wait(0.2)
			await wait(1.0)
		if light().size() >= 6:
			break
	check("a log stirs under a heave", stirred)
	check("the drawn jam still matches the rules", m.place.timber.size() == jam.logs.size())
	check("freed logs lie where they came loose (%d)" % m.drift.loose.size(), m.place.pile.pile.size() == 1 and m.drift.loose.size() > 3)
	await haul_and_bundle()

## Loose logs one person can drag.
func light() -> Array:
	var may: Array = m.drift.loose.filter(func(b: RigidBody3D) -> bool: return m.drift.kg(b) < 320.0 and not b.get_meta("bound"))
	may.sort_custom(func(b: RigidBody3D, c: RigidBody3D) -> bool: return m.drift.kg(b) < m.drift.kg(c))
	return may

## One log to the pile by hand, then three laid side by side, bound, and given to the horse.
func haul_and_bundle() -> void:
	var w: Node = load("res://tests/worker.gd").new()
	w.job = func(_w: Node) -> void: pass
	m.add_child(w)
	m.hour = 12.0                     # with a stroke every two seconds the rest ran into the night, and the horse is hired by the day
	var got := light()
	await w.drag(got[0], Vector2(m.place.pile_at.x - 1.8, m.place.pile_at.z - 2.4))
	await wait(2.5)
	check("one is dragged to the pile by hand", m.how.values().count("hand") == 1 and m.place.pile.pile.size() == 2)
	var row := 8.0                    # the furthest first: each comes up from the stream behind you, and would ride over any nearer
	var laid := []
	for b: RigidBody3D in got.slice(1):
		if laid.size() == 3:
			break
		await w.drag(b, Vector2(9.4 + float(b.get_meta("half")), row), [Vector2(7.6, row)] as Array[Vector2])
		await wait(1.0)
		if is_instance_valid(b) and b.global_position.x > 8.0:        # one may lie pinned under a heavier; leave it and take the next
			laid.append(b)
			row -= 0.6
	await shot("16-laid")
	await w.go(9.6, 9.6)
	await w.twine()
	check("twine comes to hand", m.twine != null)
	await w.sight(laid[1], laid[1].get_meta("half"))
	await click()
	await wait(1.2)
	var bunch: Array = m.drift.loose.filter(func(b: RigidBody3D) -> bool: return b.get_meta("bound"))
	check("three laid side by side are bound, and set right", bunch.size() == 1 and bunch[0].get_meta("right"))
	await shot("17-bunch")
	if bunch:
		await w.by_horse(bunch[0])
	check("the horse draws the bunch to the pile", m.how.values().count("bunch") == 3 and m.place.pile.pile.size() == 5)
	await wait(2.0)
	await shot("18-pile")
	ended = true
