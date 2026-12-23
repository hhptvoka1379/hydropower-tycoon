extends RefCounted
## The rules of the old grips that Thomas's father cut from the pool under the bog, round the jam, back to the stream.
## Nothing drawn. Each grip is a run of short lengths, silted up. Water gets into a length only when every length
## between it and the pool is open, and only downhill. Let it into one that goes nowhere and it drops its silt again.
## Levels are metres from the top of the bank, as in jam.gd.

const FULL := -0.2          # how high the pool stands with nothing dug
const LONG := 3.0           # about how long a length is
const SPITS := 6.0          # spadefuls to clear a length
const WASH := 3.0           # and how many more once the water has washed silt on to it
const CREEP := 1.1          # seconds for water to creep down one length
const DWELL := 1.6          # seconds it stands against a shut length before the silt drops

## The lie of each: from the pool end down. `beds` are how deep the old cut goes at its two ends; `drop` is how much
## lower the pool stands once it runs to the stream, `carry` how much more sudden water the ditches will then take.
const GRIPS := {
	foot = {points = [Vector2(0, -310), Vector2(6, -302), Vector2(12, -299), Vector2(16, -297.8)], beds = [-0.88, -1.05], into = "", spits = SPITS},
	near = {points = [Vector2(1, -342), Vector2(-3, -332), Vector2(-2, -320), Vector2(0, -310)], beds = [-0.66, -0.88], into = "foot", spits = SPITS, drop = 0.17, carry = 0.13},
	bog = {points = [Vector2(-14, -352), Vector2(-16, -338), Vector2(-15, -324), Vector2(-9, -318), Vector2(-4, -314), Vector2(0, -310)], beds = [-0.68, -0.88], into = "foot", spits = SPITS + 1.0, drop = 0.2, carry = 0.17},
}

var lengths: Array[Dictionary] = []     # grip, a, b, bed_a, bed_b, down, ups, need, done, fill, blind
var first := {}             # grip -> its length by the pool
var washes := 0             # how often you have let the water in too soon

func _init() -> void:
	for name_: String in GRIPS:
		_cut(name_, GRIPS[name_])
	for name_: String in GRIPS:
		if GRIPS[name_].into != "":
			var last := _last(name_)
			lengths[last].down = first[GRIPS[name_].into]
			lengths[first[GRIPS[name_].into]].ups.append(last)

func _last(grip: String) -> int:
	for i in range(lengths.size() - 1, -1, -1):
		if lengths[i].grip == grip:
			return i
	return -1

static func _along(points: Array, d: float) -> Vector2:
	for i in points.size() - 1:
		var step: float = points[i].distance_to(points[i + 1])
		if d <= step or i == points.size() - 2:
			return points[i].lerp(points[i + 1], clampf(d / step, 0.0, 1.0))
		d -= step
	return points[-1]

func _cut(name_: String, g: Dictionary) -> void:
	var total := 0.0
	for i in g.points.size() - 1:
		total += g.points[i].distance_to(g.points[i + 1])
	var n := maxi(1, roundi(total / LONG))
	first[name_] = lengths.size()
	for k in n:
		var at := lengths.size()
		var p := {grip = name_, a = _along(g.points, total * k / n), b = _along(g.points, total * (k + 1) / n),
			bed_a = lerpf(g.beds[0], g.beds[1], float(k) / n), bed_b = lerpf(g.beds[0], g.beds[1], (k + 1.0) / n),
			down = -1, ups = [], need = float(g.spits), done = 0.0, fill = 0.0, blind = 0.0}
		if k > 0:
			p.ups.append(at - 1)
			lengths[at - 1].down = at
		lengths.append(p)

# ---- reading it ----

func open(i: int) -> bool:
	return lengths[i].done >= lengths[i].need

## How far dug, 0 to 1.
func dug(i: int) -> float:
	return clampf(lengths[i].done / lengths[i].need, 0.0, 1.0)

## Open all the way from the pool to the stream.
func through(grip: String) -> bool:
	var i: int = first[grip]
	while i >= 0:
		if not open(i):
			return false
		i = lengths[i].down
	return true

## How high the pool can stand.
func stand() -> float:
	var y := FULL
	for g: String in GRIPS:
		if GRIPS[g].has("drop") and through(g):
			y -= float(GRIPS[g].drop)
	return y

## How much more the ditches will carry.
func carry() -> float:
	var c := 0.0
	for g: String in GRIPS:
		if GRIPS[g].has("carry") and through(g):
			c += float(GRIPS[g].carry)
	return c

## Enough is open to take the pool safely.
func safe() -> bool:
	return GRIPS.keys().all(func(g: String) -> bool: return not GRIPS[g].has("carry") or through(g))

## The lengths you could dig with no fear: whatever lies below them is already open.
func frontier() -> Array:
	return range(lengths.size()).filter(func(i: int) -> bool:
		return not open(i) and (lengths[i].down < 0 or open(lengths[i].down)))

## Whether it is safe for Thomas to dig it: never the sod by the pool while anything below is shut.
func sensible(i: int) -> bool:
	if open(i):
		return false
	if not lengths[i].ups.is_empty():
		return true
	var d: int = lengths[i].down
	while d >= 0:
		if not open(d):
			return false
		d = lengths[d].down
	return true

# ---- working on it ----

## One spadeful. "open" when that one clears it, "dug" before then, "" if there was nothing to do.
func spit(i: int) -> String:
	if open(i):
		return ""
	lengths[i].done = minf(lengths[i].done + 1.0, lengths[i].need)
	return "open" if open(i) else "dug"

## Water creeps on. `level` is how high the pool stands now. Returns what happened:
## {kind = "wash", at = the shut length it came to, silted = [lengths filled in again]}.
func step(dt: float, level: float) -> Array:
	var out := []
	for i in lengths.size():
		var p := lengths[i]
		var fed: bool = level > p.bed_a if p.ups.is_empty() else p.ups.any(func(u: int) -> bool: return lengths[u].fill >= 1.0)
		if open(i):
			p.fill = move_toward(p.fill, 1.0 if fed else 0.0, dt / CREEP)
			p.blind = 0.0
			continue
		p.fill = 0.0
		if p.ups.is_empty() or not fed:
			p.blind = 0.0
			continue
		p.blind += dt
		if p.blind >= DWELL:
			p.blind = 0.0
			out.append(_wash(i))
	return out

## The water has nowhere to go: it lays its silt on the shut length and back up all it came down.
func _wash(at: int) -> Dictionary:
	washes += 1
	var silted := []
	var back: Array = lengths[at].ups.duplicate()
	while not back.is_empty():
		var u: int = back.pop_back()
		if lengths[u].fill <= 0.0:
			continue
		silted.append(u)
		back.append_array(lengths[u].ups)
	for u: int in silted:
		lengths[u].done = floorf(lengths[u].need * 0.5)
		lengths[u].fill = 0.0
	lengths[at].need = minf(lengths[at].need + WASH, float(GRIPS[lengths[at].grip].spits) + WASH)
	return {kind = "wash", at = at, silted = silted}

# ---- kept while the world is built again ----

func pack() -> Array:
	return lengths.map(func(p: Dictionary) -> Array: return [p.done, p.need])

func unpack(all: Array) -> void:
	for i in mini(all.size(), lengths.size()):
		lengths[i].done = all[i][0]
		lengths[i].need = all[i][1]
		lengths[i].fill = 1.0 if open(i) else 0.0
