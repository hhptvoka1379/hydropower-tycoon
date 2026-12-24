extends RefCounted
## The rules of one jam. No scene, no clock, no drawing: main.gd shows whatever this says.
##
## Every log is a real length of timber lying on whatever is under it. Take one out and each log that
## rested on it is laid again, lower. So you can see what holds what, and nothing is scripted.
## Lengths are metres, time is seconds. Heights are the world's own; `up` is the top of the bank here,
## and the levels below (FULL, EMPTY, full, leak_to) are counted from it.

const STRIP := 0.6           # how wide the upright strips are that the face is measured in
const GAP := 0.4             # leaves and silt stop a hole up to this tall
# The names in small letters differ from jam to jam: see tune().
const FULL := -0.2          # how high the stream will fill the pool
const EMPTY := -0.95         # below this the stream runs free
var full := FULL             # lower it and the pool sinks to that by another way out, such as channels, and stays there
var drains := 0.01           # how fast it does, metres a second. None of that comes down through the ditches.
var half := 6.0              # half the width of the water at the jam
var count := 25              # how many logs the floods left
var parts := 1               # a wide river finds its level by the gap in each of so many parts of its width
var great := {14: [4.1, 8.3, 0.4]}      # which of them are great trunks: [how far from the middle, length, thickness]
var seep_in := 0.0025      # the stream refills the pool, metres a second
var leak_each := 0.0012    # each good prod at the base opens a lasting leak
var leak_most := 0.009
var leak_to := -0.6        # prodding draws the pool down this far; the rest needs timber out
const FIRST := 184          # the first jam's layout, picked with tests/jam.gd
var ditches := 0.3        # how much sudden water the ditches will carry
var ditches_clear := 0.012 # and how fast it runs off, a second
var swept_adds := 0.035          # each log washed down adds this
const FALL := 0.16           # a log that drops this far has come loose
var hands := 14.0          # the most you can shift by hand; a lever doubles it

var ground: Callable         # ground(x, z) -> height
var up := 0.0                # the top of the bank
var tag := ""                # goes before every log's id, so that no two jams share one
var x0 := 0.0                # middle of the stream
var z0 := 0.0
var logs: Array[Dictionary] = []   # id, x, z, turn, long, r, a, b (ends), on (what it rests on), brush, heaved
var level := FULL
var leak := 0.0
var load := 0.0              # sudden water still on its way through the ditches
var floods := 0
var _low := NAN              # the lowest crest, until the timber changes

## Make this jam its own: tune({ditches = 0.2, hands = 14.0}). Before build().
func tune(how: Dictionary) -> void:
	for k: String in how:
		assert(k in self, "a jam has no " + k)
		set(k, how[k])
	if how.has("great"):         # a sheet can only number them in words
		great = {}
		for k: Variant in how.great:
			great[int(k)] = how.great[k]

func setup(ground_: Callable, x: float, z: float, up_ := 0.0) -> void:
	ground = ground_
	x0 = x
	z0 = z
	up = up_
	level = up + full

# ---- laying timber ----

## Where along a log something underneath could touch it: [how far along, height there, what].
func _contacts(p: Dictionary, under: Array) -> Array:
	var out := []
	var dir := Vector2(cos(p.turn), sin(p.turn)) * float(p.long)
	var from := Vector2(p.x, p.z) - dir * 0.5
	for k in 7:
		var t := k / 6.0
		var q := from + dir * t
		out.append([t, float(ground.call(q.x, q.y)) + p.r, "ground"])
	for o: Dictionary in under:
		var oa := Vector2(o.a.x, o.a.z)
		var od := Vector2(o.b.x, o.b.z) - oa
		var reach: float = p.r + o.r
		var cross := dir.cross(od)
		if absf(cross) > 0.001:
			var t := (oa - from).cross(od) / cross
			var u := (oa - from).cross(dir) / cross
			if t >= 0.0 and t <= 1.0 and u >= 0.0 and u <= 1.0:
				out.append([t, lerpf(o.a.y, o.b.y, u) + reach, o.id])
				continue
		var first: Array = []       # side by side: they touch along a stretch, so keep both ends of it
		var last: Array = []
		for k in 9:
			var t := k / 8.0
			var q := from + dir * t
			var u := clampf((q - oa).dot(od) / od.length_squared(), 0.0, 1.0)
			var away := q.distance_to(oa + od * u)
			if away < reach * 0.85:
				last = [t, lerpf(o.a.y, o.b.y, u) + sqrt(reach * reach - away * away), o.id]
				if first.is_empty():
					first = last
		if not first.is_empty():
			out.append(first)
			if last[0] != first[0]:
				out.append(last)
	return out

## A log comes to rest at the lowest place that clears everything under it, held at two points
## either side of its middle and well enough apart not to tip.
func _lay(p: Dictionary, under: Array) -> void:
	var c := _contacts(p, under)
	var best := INF
	var slope := 0.0
	var l: Array
	var h: Array
	for a: Array in c:
		if a[0] > 0.5:
			continue
		for b: Array in c:
			if b[0] < 0.5 or b[0] - a[0] < 0.25:
				continue
			var s: float = (b[1] - a[1]) / (b[0] - a[0])
			var lift := 0.0
			var y: float = a[1] + s * (0.5 - a[0])
			for o: Array in c:
				lift = maxf(lift, o[1] - y - s * (o[0] - 0.5))
				if y + lift * 1.5 >= best:
					break
			if y + lift * 1.5 < best:
				best = y + lift * 1.5       # needing to be propped up higher counts against a resting place
				slope = s
				l = a
				h = b
	var mid := -INF
	for o: Array in c:
		mid = maxf(mid, o[1] - slope * (o[0] - 0.5))
	var dir := Vector2(cos(p.turn), sin(p.turn)) * float(p.long) * 0.5
	p.a = Vector3(p.x - dir.x, mid - slope * 0.5, p.z - dir.y)
	p.b = Vector3(p.x + dir.x, mid + slope * 0.5, p.z + dir.y)
	p.on = []
	for o: Array in c:         # everything it truly touches
		if mid + slope * (o[0] - 0.5) - o[1] < 0.02 and o[2] not in p.on:
			p.on.append(o[2])
	for o: Array in [l, h]:
		if o[2] not in p.on and p.on.size() < 2:
			p.on.append(o[2])

func add(id: String, x: float, z: float, turn: float, long: float, r: float) -> Dictionary:
	var p := {id = id, x = x, z = z, turn = turn, long = long, r = r, brush = false, heaved = 0.0}
	_lay(p, logs)
	logs.append(p)
	_low = NAN
	return p

## The jam as the floods left it: cross timbers, with some driven in end first, and the great trunks.
func build(seed_: int) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = seed_
	logs.clear()
	level = up + full
	_low = NAN
	leak = 0.0
	load = 0.0
	floods = 0
	var wide := half / 6.0
	for i in count:
		var best := {}
		for tries in 9:          # flood timber finds the low places
			var p := {}
			if great.has(i):
				p = {id = tag + ("great" if great.size() == 1 else "great%d" % i), x = x0 + float(great[i][0]) + r.randf_range(-0.3, 0.3), z = z0 + r.randf_range(-0.1, 0.7), turn = r.randf_range(0.0, 0.16), long = float(great[i][1]), r = float(great[i][2])}
			elif i % 4 == 3:
				p = {id = tag + "d%d" % i, x = x0 + r.randf_range(-5.2, 5.2) * wide, z = z0 + r.randf_range(-0.6, 0.7), turn = PI * 0.5 + r.randf_range(-0.6, 0.6), long = r.randf_range(2.6, 4.0), r = r.randf_range(0.11, 0.17)}
			else:
				p = {id = tag + "c%d" % i, x = x0 + r.randf_range(-4.8, 4.8) * wide, z = z0 + r.randf_range(-1.0, 1.0), turn = r.randf_range(-0.3, 0.3), long = r.randf_range(3.8, 7.6), r = r.randf_range(0.15, 0.3)}
			p.merge({brush = false, heaved = 0.0})
			_lay(p, logs)
			var y: float = (p.a.y + p.b.y) * 0.5 + 0.8 * absf(p.a.y - p.b.y) / p.long * 2.0
			if best.is_empty() or y < best.y:
				best = p
				best.y = y
		best.erase("y")
		logs.append(best)
	var n := 0
	for i in logs.size():       # brush caught in the upper timbers
		var p: Dictionary = logs[i]
		if big(p) or (i > 8 and r.randf() < 0.5 and n < 7 * wide):
			p.brush = true
			n += 1

# ---- reading it ----

## Too great for the water to carry off.
func big(p: Dictionary) -> bool:
	return p.r > 0.33

func find(id: String) -> Dictionary:
	for p in logs:
		if p.id == id:
			return p
	return {}

## The logs lying directly on this one. They stir when you try it.
func above(id: String) -> Array:
	return logs.filter(func(p: Dictionary) -> bool: return id in p.on)

func weight(p: Dictionary) -> float:
	return PI * p.r * p.r * p.long * 3.0

## What bears down on a log: its share of everything resting on it.
func burden(p: Dictionary) -> float:
	var t := 0.0
	for q: Dictionary in above(p.id):
		t += (weight(q) + burden(q)) / q.on.size()
	return t

## How hard it is to draw out: its own weight, what lies on it, and the water leaning on it.
func effort(p: Dictionary) -> float:
	var wet := clampf((level - (p.a.y + p.b.y) * 0.5) / 0.8, 0.0, 1.0)
	return weight(p) * 0.8 + burden(p) * 1.2 + wet * 2.0 + 1.0

func crests() -> Array:
	var out := []
	var strips := roundi(half * 2.0 / STRIP)
	for k in strips + 1:
		var x := x0 + lerpf(-half, half, k / float(strips))
		var spans := []
		for p in logs:
			var d: float = p.b.x - p.a.x
			if absf(d) < 0.01:
				if absf(p.x - x) < 0.3:
					spans.append(Vector2(minf(p.a.y, p.b.y) - p.r, maxf(p.a.y, p.b.y) + p.r))
				continue
			var t: float = (x - p.a.x) / d
			var over := 0.3 / absf(d)       # a log blocks a little to each side of its line
			if t > -over and t < 1.0 + over:
				var y0 := lerpf(p.a.y, p.b.y, clampf(t - over, 0.0, 1.0))
				var y1 := lerpf(p.a.y, p.b.y, clampf(t + over, 0.0, 1.0))
				spans.append(Vector2(minf(y0, y1) - p.r, maxf(y0, y1) + p.r))
		spans.sort()
		var h := float(ground.call(x, z0))
		for s: Vector2 in spans:
			if s.x > h + GAP:
				break
			h = maxf(h, s.y)
		out.append(h)
	return out

## The pool can stand no higher than the lowest place in the jam. One gap in a wide river lets only its share by.
func brim() -> float:
	if is_nan(_low):
		var c := crests()
		_low = 0.0
		for k in parts:
			_low += clampf(c.slice(k * c.size() / parts, (k + 1) * c.size() / parts).min(), up + EMPTY - 0.1, up + FULL) / parts
	return _low

## Is this share of the width, one of so many counted from the west, open to the stream in each of its parts?
func gone(k: int, of: int) -> bool:
	var c := crests()
	return range(k * parts / of, (k + 1) * parts / of).all(func(n: int) -> bool:
		return c.slice(n * c.size() / parts, (n + 1) * c.size() / parts).min() <= up + EMPTY)

func open() -> bool:
	return level <= up + EMPTY

# ---- working on it ----

func cut(id: String) -> void:
	find(id).brush = false

## A prod at the base. Slow water, no harm to anyone.
func prod() -> void:
	leak = minf(leak + leak_each, leak_most)

## One heave. "brush", "stuck", "stirs" or "free".
func heave(id: String, strength := 1.0) -> String:
	var p := find(id)
	if p.brush:
		return "brush"
	var need := effort(p)
	if need > hands * strength:
		return "stuck"
	p.heaved += strength
	return "free" if p.heaved >= need else "stirs"

func heaves(p: Dictionary, strength := 1.0) -> int:
	return 999 if effort(p) > hands * strength else ceili(effort(p) / strength)

## Take a log right out. Says what else moved, what washed away and what the water did.
func take(id: String) -> Dictionary:
	var before := {}
	for p in logs:
		before[p.id] = (p.a.y + p.b.y) * 0.5
	logs.erase(find(id))
	_low = NAN
	var under: Array = []
	var fell := []
	var swept := []
	for p in logs.duplicate():
		_lay(p, under)
		var y: float = (p.a.y + p.b.y) * 0.5
		if before[p.id] - y > FALL:
			fell.append(p.id)
			p.heaved = 0.0
			if y < level - 0.15 and not big(p):      # loose, and the water has it
				swept.append(p.id)
				logs.erase(p)
				continue
		under.append(p)
	var was := level
	level = minf(level, brim())
	load += was - level + swept.size() * swept_adds
	var flood := load > ditches
	if flood:
		floods += 1
	return {fell = fell, swept = swept, drop = was - level, flood = flood, load = load}

func copy() -> RefCounted:
	var j: RefCounted = get_script().new()
	j.setup(ground, x0, z0, up)
	j.logs.assign(logs.map(func(p: Dictionary) -> Dictionary: return p.duplicate(true)))
	j.level = level
	j.leak = leak
	j.load = load
	for k in ["seep_in", "leak_each", "leak_most", "leak_to", "ditches", "ditches_clear", "swept_adds", "hands", "full", "drains", "half", "tag", "count", "parts", "great"]:
		j.set(k, get(k))
	return j

func pass_time(dt: float) -> void:
	if level > up + full:
		level = maxf(level - drains * dt, up + full)
	var was := level
	var most := minf(brim(), maxf(level, up + full))
	level = minf(maxf(level - leak * dt, minf(level, up + leak_to)) + seep_in * dt, most) if leak > 0.0 else minf(level + seep_in * dt, most)
	load = maxf(0.0, load + maxf(0.0, was - level) - ditches_clear * dt)
