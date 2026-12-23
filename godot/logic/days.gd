extends RefCounted
## Money, the length of a day, hay time and the roof over your head. Rules only: nothing drawn, no clock.
## Anyone may ask `Days.hay(m.tale.day)`; the rest belongs to whoever keeps one of these (cottage.gd).

const WAGE := 8             # pence for a day with work in the stream (a trial number)
const PAY_FROM := 17.5      # today's is waiting from this hour
const HAY_FIRST := 6
const HAY_LAST := 9
const HORSE := 8            # crew.gd's own price; double while the grass is down
const FINE := 1             # for timber left lying in the wet at hay time
const BEDTIME := 17.0       # before this you only lie a moment
const DUSK := 19.0
const LATE := 6.75          # when you get going after a night out
const MEAL_EVERY := 3
const HOLES := 3
const COURSES := 3

var worked := {}            # day -> true
var paid := {}              # day -> true
var straw := 0              # yealms you have to hand
var pegs := 0
var done := [0, 0, 0]       # courses pegged down, for each hole
var laid := [false, false, false]      # the next course is on but not pegged
var shelf: Array[String] = []
var owed_gifts: Array[String] = []     # to be left while you sleep
var meal_from := 0          # the first day another peck may come

static func hay(day: int) -> bool:
	return day >= HAY_FIRST and day <= HAY_LAST

static func horse_cost(day: int) -> int:
	return HORSE * 2 if hay(day) else HORSE

## You did some work in the stream today.
func work(day: int) -> void:
	worked[day] = true

func _due(day: int, hour: float) -> Array:
	return worked.keys().filter(func(d: int) -> bool: return not paid.has(d) and (d < day or (d == day and hour >= PAY_FROM)))

## Pence waiting for you now.
func owing(day: int, hour: float) -> int:
	return _due(day, hour).size() * WAGE

## Take them. A day is never paid twice.
func collect(day: int, hour: float) -> int:
	var due := _due(day, hour)
	for d: int in due:
		paid[d] = true
	return due.size() * WAGE

# ---- the roof ----

## Straw still wanted.
func wanted() -> int:
	var n := 0
	for h in HOLES:
		n += COURSES - int(done[h]) - (1 if laid[h] else 0)
	return n

## As much as one load holds, which is enough to see the job out.
func take_straw() -> bool:
	if straw >= wanted():
		return false
	straw = wanted()
	return true

## One good rod of hazel makes the pegs for one hole.
func cut_hazel() -> bool:
	if pegs >= wanted() + laid.count(true):
		return false
	pegs += COURSES
	return true

func patched(hole: int) -> bool:
	return int(done[hole]) >= COURSES

func whole() -> bool:
	return range(HOLES).all(patched)

## One click on a hole from the ladder: lay straw, or peg down what is laid. Says which it did:
## "laid", "pegged", "closed" (that hole is finished), or "no straw", "no pegs", "sound" (nothing to do).
func thatch(hole: int) -> String:
	if patched(hole):
		return "sound"
	if not laid[hole]:
		if straw < 1:
			return "no straw"
		straw -= 1
		laid[hole] = true
		return "laid"
	if pegs < 1:
		return "no pegs"
	pegs -= 1
	laid[hole] = false
	done[hole] += 1
	return "closed" if patched(hole) else "pegged"

# ---- the shelf ----

## Someone means to leave you something; you find it in the morning.
func promise(what: String) -> void:
	if what not in shelf and what not in owed_gifts:
		owed_gifts.append(what)

## What is new on the shelf this morning. `turning`: the mill wheel is going, so Joan sends meal now and then.
func morning(day: int, turning: bool) -> Array[String]:
	var new: Array[String] = owed_gifts.duplicate()
	owed_gifts.clear()
	if turning and day >= meal_from and shelf.count("meal") + new.count("meal") < 3:
		new.append("meal")
		meal_from = day + MEAL_EVERY
	shelf.append_array(new)
	return new
