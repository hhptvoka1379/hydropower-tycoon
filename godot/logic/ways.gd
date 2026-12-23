extends RefCounted
## A way round things on a grid. Nothing drawn and nothing known: what stands where is for the caller to say.

const AROUND := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)]

var cell := 0.5
var cost: Callable      # cost(p: Vector2) -> float: 1 is open ground, more is worth going round, INF cannot be
var climb: Callable     # climb(a: Vector2, b: Vector2) -> bool: is the bank between them one you can take
var known := {}         # cells already asked about
var heap := []          # [how promising, cell], best first

func _cell(p: Vector2) -> Vector2i:
	return Vector2i((p / cell).round())

func at(c: Vector2i) -> float:
	var v: Variant = known.get(c)
	if v == null:
		v = cost.call(Vector2(c) * cell)
		known[c] = v
	return v

## Open ground all the way there.
func straight(a: Vector2, b: Vector2) -> bool:
	var n := maxi(1, ceili(a.distance_to(b) / (cell * 0.5)))
	var last := a
	var from := _cell(a)
	for i in range(1, n + 1):
		var p := a.lerp(b, float(i) / n)
		var c := _cell(p)
		if (c != from and at(c) > 1.0) or not climb.call(last, p):
			return false
		last = p
	return true

## The points to walk to, one after another, to get from a to b. If b cannot be had it ends as near as can be got;
## empty when there is nowhere nearer to go.
func find(a: Vector2, b: Vector2, limit := 5000) -> PackedVector2Array:
	if straight(a, b):
		return PackedVector2Array([b])
	var start := _cell(a)
	var end := _cell(b)
	var open_end: bool = at(end) < INF
	var came := {}
	var gone := {start: 0.0}
	var done := {}
	var best := start
	var best_left := a.distance_to(b)
	var there := false
	heap = [[best_left, start]]
	while not heap.is_empty() and done.size() < limit:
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
		var stuck: bool = at(c) == INF      # already in among it: any way out will do
		for d: Vector2i in AROUND:
			var q := c + d
			if done.has(q):
				continue
			var k := at(q)
			if k == INF:
				if not stuck:
					continue
				k = 20.0
			elif d.x != 0 and d.y != 0 and not stuck and (at(c + Vector2i(d.x, 0)) == INF or at(c + Vector2i(0, d.y)) == INF):
				continue                    # not across the corner of something
			var p := Vector2(q) * cell
			if not climb.call(here, p):
				continue
			var far: float = gone[c] + here.distance_to(p) * k
			if far < gone.get(q, INF):
				gone[q] = far
				came[q] = c
				_push(far + p.distance_to(b), q)
	var cells := PackedVector2Array()
	var c := best
	while c != start:
		cells.append(Vector2(c) * cell)
		c = came[c]
	cells.reverse()
	if there:
		if cells.is_empty():
			cells.append(b)
		else:
			cells[cells.size() - 1] = b
	# Pull the string tight: go straight wherever the ground between is open.
	var out := PackedVector2Array()
	var from := a
	var i := 0
	while i < cells.size():
		var j := i
		while j + 1 < cells.size() and straight(from, cells[j + 1]):
			j += 1
		from = cells[j]
		out.append(from)
		i = j + 1
	return out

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
