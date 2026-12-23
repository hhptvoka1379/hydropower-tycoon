extends RefCounted
## A way round things on a grid. Nothing drawn and nothing known: what stands where is for the caller to say.

const AROUND := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]

const LIMIT := 1500      # cells to look at before making do with the nearest that was found

var cell := 0.5
var cost: Callable      # cost(p: Vector2) -> float: 1 is open ground, more is worth going round, INF cannot be
var rise: Callable      # rise(p: Vector2) -> float: how high the ground is
var steep := 1.0        # the steepest bank to be taken: so much up or down for one along
var known := {}         # cells already asked about
var high := {}          # and how high they are
var spots := {}         # the same for spots between them
var heap := []          # [how promising, cell], best first

# The search in hand.
var a: Vector2
var b: Vector2
var start: Vector2i
var came := {}
var gone := {}
var done := {}
var best: Vector2i
var best_left := 0.0
var path := PackedVector2Array()

func _cell(p: Vector2) -> Vector2i:
	return Vector2i((p / cell).round())

func at(c: Vector2i) -> float:
	var v: Variant = known.get(c)
	if v == null:
		v = cost.call(Vector2(c) * cell)
		known[c] = v
	return v

func _high(c: Vector2i) -> float:
	var v: Variant = high.get(c)
	if v == null:
		v = rise.call(Vector2(c) * cell)
		high[c] = v
	return v

## The very spot, near enough: the middle of a cell can be open and its corner not.
func _spot(p: Vector2) -> float:
	var c := Vector2i((p / cell * 4.0).round())
	var v: Variant = spots.get(c)
	if v == null:
		v = cost.call(p)
		spots[c] = v
	return v

## Open ground all the way there.
func straight(from: Vector2, to: Vector2) -> bool:
	var n := maxi(1, ceili(from.distance_to(to) / (cell * 0.5)))
	var step := from.distance_to(to) / n
	var last: float = rise.call(from)
	for i in range(1, n + 1):
		var p := from.lerp(to, float(i) / n)
		if _spot(p) > 1.0 and (step * i > 0.3 or _spot(p) > _spot(from)):      # you may be up against something, and leave it
			return false
		var y: float = rise.call(p)
		if absf(y - last) > steep * step:
			return false
		last = y
	return true

## The points to walk to, one after another, to get from a to b. If b cannot be had it ends as near as can be got;
## empty when there is nowhere nearer to go.
func find(a: Vector2, b: Vector2) -> PackedVector2Array:
	begin(a, b)
	while not look():
		pass
	return path

func begin(a_: Vector2, b_: Vector2) -> void:
	a = a_
	b = b_
	start = _cell(a)
	came = {}
	gone = {start: 0.0}
	done = {}
	best = start
	best_left = a.distance_to(b)
	heap = [[best_left, start]]
	path = PackedVector2Array()

## Some of the search, so that a long one can be spread over a few moments. True when `path` is ready.
func look(cells := LIMIT) -> bool:
	if done.is_empty() and straight(a, b):
		path = PackedVector2Array([b])
		return true
	var free := _spot(a) < INF              # in a gap, though the middle of the cell be shut
	var end := _cell(b)
	var open_end: bool = at(end) < INF
	var there := false
	var enough := mini(done.size() + cells, LIMIT)
	while not heap.is_empty():
		if done.size() >= enough:
			if enough < LIMIT:
				return false
			break
		var c: Vector2i = _pop()
		if done.has(c):
			continue
		done[c] = true
		var here := Vector2(c) * cell
		var left := here.distance_to(b)
		if left < best_left:
			best = c
			best_left = left
		if c == end or (not open_end and left < cell * 1.5):
			best = c
			there = c == end
			break
		var first := free and c == start
		if first:
			here = a
		var stuck: bool = at(c) == INF and not first      # already in among it: any way out will do
		for d: Vector2i in AROUND:
			var q := c + d
			if done.has(q):
				continue
			var k := at(q)
			if k == INF:
				if not stuck:
					continue
				k = 20.0
			var p := Vector2(q) * cell
			var step := here.distance_to(p)
			if not stuck and (absf(_high(q) - _high(c)) > steep * step or ((first or (d.x != 0 and d.y != 0)) and _spot((here + p) * 0.5) == INF)):
				continue                    # too steep, or across the corner of something
			var far: float = gone[c] + step * k
			if far < gone.get(q, INF):
				gone[q] = far
				came[q] = c
				_push(far + p.distance_to(b), q)
	_trace(there)
	return true

func _trace(there: bool) -> void:
	var line := PackedVector2Array()
	var c := best
	while c != start:
		line.append(Vector2(c) * cell)
		c = came[c]
	line.reverse()
	if there:
		if line.is_empty():
			line.append(b)
		else:
			line[line.size() - 1] = b
	# Pull the string tight: go straight wherever the ground between is open.
	var from := a
	var i := 0
	while i < line.size():
		var j := i
		while j + 1 < line.size() and straight(from, line[j + 1]):
			j += 1
		from = line[j]
		path.append(from)
		i = j + 1

func _push(f: float, c: Vector2i) -> void:
	var i := heap.size()
	heap.append([f, c])
	while i > 0:
		var up := (i - 1) / 2
		if heap[up][0] <= f:
			break
		heap[i] = heap[up]
		i = up
	heap[i] = [f, c]

func _pop() -> Vector2i:
	var top: Vector2i = heap[0][1]
	var last: Array = heap.pop_back()
	var n := heap.size()
	var i := 0
	while i * 2 + 1 < n:
		var k := i * 2 + 1
		if k + 1 < n and heap[k + 1][0] < heap[k][0]:
			k += 1
		if heap[k][0] >= last[0]:
			break
		heap[i] = heap[k]
		i = k
	if n > 0:
		heap[i] = last
	return top
