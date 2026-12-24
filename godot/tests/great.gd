extends SceneTree
## The great jam worked to its last log with real keys, at a person's speed, and how many minutes that takes.
## Run: godot --headless --path godot --fixed-fps 60 -s res://tests/great.gd -- --bare        (add "only hand" or "only horse", "--talk" to follow it)

const Land := preload("res://scripts/land.gd")
const Tale := preload("res://logic/tale.gd")
const Worker := preload("res://tests/worker.gd")
var bad := 0

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	seed(7)
	var a := OS.get_cmdline_user_args()
	for way: String in ["horse", "hand"]:
		if "only" in a and way not in a:
			continue
		print("-- ", way)
		Land.sheet = "res://far.json"
		Tale.now = Tale.new()
		Tale.now.beyond = true
		var g: Node3D = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
		root.add_child(g)
		var w := Worker.new()
		w.job = _whole.bind(way == "horse")
		g.add_child(w)
		await w.done
		g.queue_free()
		await process_frame
		await process_frame
	print("failures ", bad)
	quit(1 if bad else 0)

func _whole(w: Node, hire: bool) -> void:
	var m: Node3D = w.m
	var s: Node3D = m.place.sites[0]
	m.crew.rented = hire
	await w.click()
	await w.stand(s.pile_at.x - 4.0, s.at.y + 4.0)
	await w.wait(2.0)
	check("it is all there to touch (%d logs)" % s.timber.size(), s.timber.size() == s.jam.logs.size() and s.packing != null)
	var many: int = s.jam.logs.size()
	var from: float = m.played
	await w.go(2.0, s.at.y + 3.4)
	await w.have("rod")
	for x: float in [0.6, 1.6, -0.6, 2.4, -2.0]:
		await w.look(Vector3(s.at.x + x, -0.7, s.at.y + 0.6))
		if m.target_kind == "log":
			break
	for i in 9:
		await w.click()
		await w.wait(w.BEAT)
	var t: float = m.played
	while s.jam.level > -0.52 and m.played - t < 120.0:
		await w.wait(1.0)
	w.tell("drained to %.2f, leak %.4f" % [s.jam.level, s.jam.leak])
	await w.out_with_it(from + 7200.0)
	var mins: float = (m.played - from) / 60.0
	check("the great jam is cleared %s (%d of %d on the pile, %d still in it, %d floods)" % ["with Juno" if hire else "with your own two hands", s.pile.pile.size(), many, s.jam.logs.size(), s.jam.floods], s.done and w.loose_in_stream().is_empty())
	check("and it is told", m.tale.has("finished", {jam = 4}))
	print("pace: %.1f minutes at a person's speed: " % mins, w.note)
	if not s.done:
		print(s.jam.logs.map(func(p: Dictionary) -> String: return "%s effort %.0f" % [p.id, s.jam.effort(p)]))
		for b: RigidBody3D in w.drift.loose:
			print("   %.0f kg at %s, afloat %.1f, in the stream %s" % [w.drift.kg(b), b.global_position.snappedf(0.1), w.drift.afloat(b), w.drift.in_stream(b, m.RUNNING)])
