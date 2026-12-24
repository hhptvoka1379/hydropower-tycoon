extends SceneTree
## Checks the jam rules and shows how different ways of working compare.
## Run: godot --headless --path godot -s res://tests/jam.gd            (add "-- search" to look for layouts, "-- search 2" for the third jam's, "-- search far" for the great one's; "-- far" checks that)

const Jam := preload("res://logic/jam.gd")
const Site := preload("res://scripts/site.gd")
const Land := preload("res://scripts/land.gd")
var land: Node3D
var bad := 0
var which := 0               # which jam of the sheet
var rules := {}

func fresh(seed_: int) -> RefCounted:
	var j: RefCounted = Jam.new()
	var z: float = land.layout.jams[which][1]
	j.tune(rules)
	j.setup(land.height, land.cx(z), z, land.fall(z))
	j.build(seed_)
	return j

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1

## Work at the jam one way until the stream runs. Returns seconds, floods, pulls and logs that fell.
func work(seed_: int, way: String) -> Dictionary:
	var j := fresh(seed_)
	var t := 0.0
	var pulls := 0
	var fell := 0
	var swept := 0
	var spend := func(s: float) -> void: j.pass_time(s)
	if way in ["key", "bleed"]:
		for i in 8:
			j.prod()
			spend.call(1.5)
			t += 1.5
	while not j.open() and t < 1500.0 and not j.logs.is_empty():
		var can: Array = j.logs.filter(func(p: Dictionary) -> bool: return j.heaves(p, 2.0) < 99)
		if can.is_empty():
			break
		var pick: Dictionary
		match way:
			"top", "bleed": pick = can.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return b if b.a.y + b.b.y > a.a.y + a.b.y else a)
			"base": pick = can.reduce(func(a: Dictionary, b: Dictionary) -> Dictionary: return b if b.a.y + b.b.y < a.a.y + a.b.y else a)
			"key":      # the pull that brings down most for the work, without flooding anyone
				var best := -INF
				for p: Dictionary in can:
					var c: RefCounted = j.copy()
					var out: Dictionary = c.take(p.id)
					if out.flood:
						continue
					var worth: float = (out.swept.size() * 2.0 + out.drop * 6.0 + 0.4) / (j.heaves(p, 2.0) + (2.0 if p.brush else 0.0) + 2.0)
					if worth > best:
						best = worth
						pick = p
				if pick.is_empty():
					spend.call(5.0)
					t += 5.0
					continue
		var s: float = 2.0 + 1.1 * j.heaves(pick, 2.0) + (1.5 if pick.brush else 0.0)
		j.cut(pick.id)
		spend.call(s)
		t += s
		if j.find(pick.id).is_empty():
			continue
		var out: Dictionary = j.take(pick.id)
		pulls += 1
		fell += out.fell.size()
		swept += out.swept.size()
		if out.flood:
			t += 120.0         # shoring up someone's ditch bank
			j.load = 0.0
	return {t = roundi(t), floods = j.floods, pulls = pulls, fell = fell, swept = swept, open = j.open(), left = j.logs.size()}

func _apart(p: Dictionary, q: Dictionary) -> float:
	var c := Geometry3D.get_closest_points_between_segments(p.a, p.b, q.a, q.b)
	return c[0].distance_to(c[1]) - p.r - q.r

func _checks() -> void:
	var j := fresh(Jam.FIRST)
	var worst := 0.0
	var held := true
	for i in j.logs.size():
		held = held and not j.logs[i].on.is_empty()
		for k in i:
			worst = minf(worst, _apart(j.logs[i], j.logs[k]))
	check("every log lies on something", held)
	check("no log is sunk deep in another (worst %.2f m)" % worst, worst > -0.3)
	check("the pool starts full", j.brim() >= Jam.FULL - 0.05)
	check("the same layout every time", str(fresh(Jam.FIRST).logs) == str(j.logs))
	var w := {}
	for way in ["base", "top", "bleed", "key"]:
		w[way] = work(Jam.FIRST, way)
		print("       ", way, "  ", w[way])
	check("tearing at the base floods the ditches", w.base.floods > 0)
	check("working down without draining floods too", w.top.floods > 0)
	check("draining first, then top down, is safe", w.bleed.floods == 0 and w.bleed.open)
	check("finding the holding log is safe, with a third fewer pulls", w.key.floods == 0 and w.key.open and w.key.pulls * 3 <= w.bleed.pulls * 2)
	check("and quicker", w.key.t < w.bleed.t)
	for i in 400:
		j.pass_time(1.0)
	check("waiting does not open it", not j.open())
	for i in 400:
		j.prod()
		j.pass_time(1.0)
	check("prodding alone does not open it (pool %.2f)" % j.level, not j.open())
	var stuck := []
	for s in 12:             # any order at all, bare hands only
		var r := RandomNumberGenerator.new()
		r.seed = s
		var g := fresh(Jam.FIRST)
		for i in 60:
			if g.open():
				break
			var can: Array = g.logs.filter(func(p: Dictionary) -> bool: return g.effort(p) <= g.hands)
			if can.is_empty():
				break
			g.take(can[r.randi() % can.size()].id)
		if not g.open():
			stuck.append(s)
	check("any order gets there in the end with bare hands %s" % [stuck], stuck.is_empty())

func _great() -> void:
	var seed_: int = land.layout.sites[0].layout
	var j := fresh(seed_)
	check("the great jam's pool starts full too", j.brim() >= Jam.FULL - 0.01)
	for way in ["base", "bleed"]:
		var w := work(seed_, way)
		print("       ", way, "  ", w)
		check("it floods if torn at the base, and not if drained first" if way == "base" else "and the river runs only when nearly all of it is out", w.floods > 0 if way == "base" else w.floods == 0 and w.open and w.left < 9)
	var stuck := []
	for s in 12:             # any order at all, with the lever
		var r := RandomNumberGenerator.new()
		r.seed = s
		var g := fresh(seed_)
		while not g.open():
			var can: Array = g.logs.filter(func(p: Dictionary) -> bool: return g.effort(p) <= g.hands * 2.0)
			if can.is_empty():
				stuck.append(s)
				break
			g.take(can[r.randi() % can.size()].id)
	check("any order gets there with the lever and no horse %s" % [stuck], stuck.is_empty())

## Layouts for the great jam: whole across the river, not too high.
func _wide() -> void:
	for seed_ in range(1, 301):
		var j := fresh(seed_)
		var low: float = j.crests().min()
		var top := -INF
		for p: Dictionary in j.logs:
			top = maxf(top, maxf(p.a.y, p.b.y))
		if low < -0.3 or top > 2.4:
			continue
		var stuck: int = j.logs.filter(func(p: Dictionary) -> bool: return j.effort(p) > j.hands * 2.0).size()
		print(seed_, " low %.2f top %.2f, %d beyond the lever  " % [low, top, stuck], ["bleed", "top", "base"].map(func(way: String) -> Dictionary: return work(seed_, way)))

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	land = Land.new("res://far.json" if "far" in args else "res://layout.json")
	if "far" in args:
		rules = land.layout.sites[0].rules
		if "search" in args:
			_wide()
		else:
			_great()
	elif "search" in args:
		which = int(args[-1])
		rules = Site.HOW[which].get("rules", {})
		var from := Time.get_ticks_msec()
		var seed_ := 0
		while Time.get_ticks_msec() - from < 100000:
			seed_ += 1
			var j := fresh(seed_)
			var c: Array = j.crests()
			var top := -INF
			for p: Dictionary in j.logs:
				top = maxf(top, maxf(p.a.y, p.b.y))
			if c.min() < -0.3 or top > 1.7:
				continue
			var w := {}
			for way in ["top", "bleed", "base", "key"]:
				w[way] = work(seed_, way)
			var good: bool = w.base.floods > 0 and w.top.floods > 0 and w.bleed.floods == 0 and w.bleed.open and w.key.floods == 0 and w.key.open and w.key.pulls * 3 <= w.bleed.pulls * 2 and w.key.t < w.bleed.t
			if good or "all" in OS.get_cmdline_user_args():
				print(seed_, " brim %.2f top %.2f" % [c.min(), top], "  ", w.keys().map(func(k: String) -> String: return "%s %ds f%d p%d s%d %s" % [k, w[k].t, w[k].floods, w[k].pulls, w[k].swept, "" if w[k].open else "NOT OPEN"]))
		print("looked at ", seed_)
	else:
		_checks()
		land.free()
		land = Land.new("res://far.json")
		rules = land.layout.sites[0].rules
		_great()
	land.free()
	quit(1 if bad else 0)
