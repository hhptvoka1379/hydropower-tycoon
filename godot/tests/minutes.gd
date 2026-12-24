extends SceneTree
## A jam up the stream, or the great one, worked to its last log with real keys, at a person's speed, and how many minutes
## that takes: with Juno and whoever helps, then with nobody hired. The first jam's are haul:horse and haul:hand.
## Run: godot --headless --path godot --fixed-fps 60 -s res://tests/minutes.gd -- --bare        (add "only great-horse", "--talk" to follow it)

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
	var a := OS.get_cmdline_user_args()
	for part: String in ["great-horse", "great-hand", "jam2-horse", "jam2-hand", "jam3-horse", "jam3-hand"]:
		if "only" in a and part not in a:
			continue
		print("-- ", part)
		var hire := part.ends_with("horse")
		var great := part.begins_with("great")
		Land.sheet = "res://far.json" if great else "res://layout.json"
		Tale.now = Tale.new()
		Tale.now.beyond = great
		if hire:
			for who: String in ["thomas", "bram"]:
				Tale.now.tell("helped", {who = who})
		if not great:
			Tale.now.tell("work")
		seed(7)
		var g: Node3D = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
		root.add_child(g)
		var w := Worker.new()
		w.job = _whole.bind(hire, 0 if great else int(part[3]) - 1)
		g.add_child(w)
		await w.done
		g.queue_free()
		await process_frame
		await process_frame
	print("failures ", bad)
	quit(1 if bad else 0)

## Juno and the lads as they stand when you have walked up here and called them.
func _with_you(m: Node3D, s: Node3D) -> void:
	var t: Node = m.get_node_or_null("Thicket")
	if t and s.i == 1:
		for n: Node3D in t.clumps.duplicate():
			while n in t.clumps:
				t.hack(n)
	if s.i == 2:                 # and the old grips dug out with Thomas
		var r: RefCounted = m.get_node("Channels").rules
		while not r.safe():
			r.spit(r.frontier()[0])
	m.crew._put(m.place.horse, m.crew._stand_at(s.i))
	m.crew._put(m.place.bram, m.crew._stand_at(s.i) + Vector2(1.4, -1.3))
	m.crew.yard = s.i
	for i in 2:
		m.crew.lads[i].merge({paid = true, yard = s.i}, true)
		m.place.lads[i].wade = false
		m.crew._put(m.place.lads[i], m.crew._clear(s.i, i))

func _whole(w: Node, hire: bool, i: int) -> void:
	var m: Node3D = w.m
	var s: Node3D = m.place.sites[i]
	var great: bool = m.land.beyond
	var n: int = 4 if great else i
	m.crew.rented = hire
	await w.click()
	if hire and not great:
		_with_you(m, s)
	await w.stand(s.pile_at.x - 4.0, s.at.y + 4.0)
	await w.wait(2.0)
	check("it is all there to touch (%d logs)" % s.timber.size(), s.timber.size() == s.jam.logs.size() and s.packing != null)
	if great:
		check("%d have come to help" % m.crew.lads.size(), m.crew.lads.size() == (3 if hire else 2) and m.crew.lads.all(func(c: Dictionary) -> bool: return c.paid and c.who.visible))
	var many: int = s.jam.logs.size()
	var from: float = m.played
	await w.go(s.at.x + 2.0, s.at.y + 3.4)
	await w.have("rod")
	for x: float in [0.6, 1.6, -0.6, 2.4, -2.0]:
		await w.look(Vector3(s.at.x + x, s.up - 0.7, s.at.y + 0.6))
		if m.target_kind == "log":
			break
	for k in 9:
		await w.click()
		await w.wait(w.BEAT)
	var t: float = m.played
	while s.jam.level - s.up > minf(s.jam.leak_to, s.jam.full) + 0.08 and m.played - t < 120.0:
		await w.wait(1.0)
	w.tell("drained to %.2f, leak %.4f" % [s.jam.level - s.up, s.jam.leak])
	await w.out_with_it(from + 7200.0)
	var mins: float = (m.played - from) / 60.0
	check("%s is cleared %s (%d of %d on the pile, %d still in it, %d floods)" % ["the great jam" if great else "jam %d" % (n + 1), "with Juno" if hire else "with your own two hands", s.pile.pile.size(), many, s.jam.logs.size(), s.jam.floods], s.done and w.loose_in_stream().is_empty())
	if great:
		check("each third had its rest (%s)" % [range(1, 4).map(func(k: int) -> bool: return m.tale.has("rested", {jam = 4, stage = k}))], range(1, 4).all(func(k: int) -> bool: return m.tale.has("rested", {jam = 4, stage = k})))
	check("and it is told", m.tale.has("finished", {jam = n}))
	print("pace: %.1f minutes at a person's speed: " % mins, w.note)
	if not s.done:
		print(s.jam.logs.map(func(p: Dictionary) -> String: return "%s effort %.0f" % [p.id, s.jam.effort(p)]))
		for b: RigidBody3D in w.drift.loose:
			print("   %.0f kg at %s, afloat %.1f, in the stream %s" % [w.drift.kg(b), b.global_position.snappedf(0.1), w.drift.afloat(b), w.drift.in_stream(b, m.RUNNING)])
