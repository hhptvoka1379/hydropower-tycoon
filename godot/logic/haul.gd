extends RefCounted
## The rules for loose timber: what a person can shift, what binds into a bunch, and how a pile lies.
## No scene, no clock, no drawing: drift.gd, place.gd and main.gd show whatever this says.
## Weights are kilograms, lengths metres.

const TIMBER := 600.0        # a cubic metre of wood; water is 1000
const LIGHT := 140.0         # a lad can carry this much alone
const MOST := 330.0          # the most one person can drag over the ground
const GOING := 1.2           # once you have it in hand you keep this much more moving than you could start
const FEW := 3               # fewer than this is not a bunch
const MANY := 6              # and the twine goes round no more than this
const BESIDE := 0.8          # how far apart logs may lie and still be drawn together
const TRUE := 0.93           # how far from in line a log may lie: about 21 degrees
const FLUSH := 1.1           # and how far its middle may be from the others'

var wide := 1.7              # half the width of the pile
var pile: Array[Vector3] = []      # what lies on it, end on: across, up, and how thick

static func heft(long: float, r: float) -> float:
	return PI * r * r * long * TIMBER

## What it weighs in the hand. Water carries most of whatever floats.
static func felt(kg: float, afloat: float) -> float:
	return kg * (1.0 - 0.75 * clampf(afloat, 0.0, 1.0))

## How much of your pace is left while you drag this. None at all means it will not move.
static func pace(kg: float, afloat := 0.0) -> float:
	var w := felt(kg, afloat)
	return 0.0 if w > MOST else lerpf(0.95, 0.24, w / MOST)

## Will it still come, now that you have hold of it? Lifting its end takes it half out of the water that carried it.
static func comes(kg: float, afloat := 0.0) -> bool:
	return pace(kg / GOING, afloat) > 0.0

## How far one heave of the lever shifts it along the ground.
static func pry(kg: float, afloat := 0.0) -> float:
	return clampf(200.0 / felt(kg, afloat), 0.12, 0.5)

## How much of the current at the log you feel through your arms.
static func tug(kg: float, afloat: float) -> float:
	return clampf(afloat, 0.0, 1.0) * clampf(kg / 600.0, 0.1, 0.6)

## Which logs would be bound with log i. Each log is [one end, the other, thickness].
static func beside(logs: Array, i: int) -> Array[int]:
	var got: Array[int] = [i]
	var at := 0
	while at < got.size() and got.size() < MANY:
		var near := []
		for k in logs.size():
			if k not in got:
				var c := Geometry3D.get_closest_points_between_segments(logs[got[at]][0], logs[got[at]][1], logs[k][0], logs[k][1])
				var gap: float = c[0].distance_to(c[1]) - logs[got[at]][2] - logs[k][2]
				if gap < BESIDE:
					near.append([gap, k])
		near.sort()
		for n: Array in near:
			if got.size() < MANY:
				got.append(n[1])
		at += 1
	return got

## The line a heap of logs lies along, taking no notice of which end is which.
static func line(logs: Array) -> Vector3:
	var way := Vector3.ZERO
	for l: Array in logs:
		var d: Vector3 = (l[1] - l[0]).normalized()
		way += d if d.dot(way) >= 0.0 else -d
	return way.normalized()

## Side by side and the ends about even: it will hold. Anything else slips apart when it is pulled.
static func set_right(logs: Array) -> bool:
	if logs.size() < FEW:
		return false
	var way := line(logs)
	var mid := Vector3.ZERO
	for l: Array in logs:
		mid += (l[0] + l[1]) * 0.5 / logs.size()
	return logs.all(func(l: Array) -> bool:
		return absf((l[1] - l[0]).normalized().dot(way)) > TRUE and absf(((l[0] + l[1]) * 0.5 - mid).dot(way)) < FLUSH)

## The horse is for big logs and bunches, not for sticks.
static func fit_for_horse(kg: float, count: int) -> bool:
	return count >= FEW or kg > MOST

## Roll one more on to the pile: it lies on the ground or in the hollow between two others,
## in the lowest place there is. Says where: across, up.
func stack(r: float) -> Vector2:
	var may: Array[Vector2] = [Vector2(r - wide, r)]
	for p in pile:
		if p.y < p.z + 0.01:
			may.append(Vector2(p.x + 2.0 * sqrt(r * p.z), r))
		for q in pile:
			var d := Vector2(q.x - p.x, q.y - p.y)
			var a := p.z + r
			var b := q.z + r
			if q.x <= p.x or d.length() >= a + b:
				continue
			var along := (a * a - b * b + d.length_squared()) / (2.0 * d.length())
			if absf(along) < a:
				var c := Vector2(p.x, p.y) + d.normalized() * along + Vector2(-d.y, d.x).normalized() * sqrt(a * a - along * along)
				if c.x > p.x and c.x < q.x:
					may.append(c)
	var best := Vector2(0, INF)
	for c in may:
		if c.y < best.y and c.x + r < wide + 0.01 and pile.all(func(p: Vector3) -> bool: return Vector2(p.x, p.y).distance_to(c) > p.z + r - 0.001):
			best = c
	pile.append(Vector3(best.x, best.y, r))
	return best
