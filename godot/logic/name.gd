extends RefCounted
## Your name in the valley: one number that nobody is ever shown. Words move it a little, work a good deal.
## Whoever is in earshot knows at once, and the rest by next morning. Rules only.

const Days := preload("res://logic/days.gd")
const WORD := {kind = 0.25, dry = 0.0, rude = -0.4}
const HURT := 2.0            # a word that went in counts so many times over
const A_DAY := 1.2           # as much as one day's talk can do, either way
const WORDS := 4.0           # and all of it together
const WORKS := 8.0
const ILL := -2.0            # below this you are badly spoken of
const WELL := 3.0            # above this, well
const DEEDS := {flood = -2.0, lying = -0.6, lost = -0.15, clean = 1.5, cleared = 0.7, helped = 2.0, fined = -0.3, kept = 1.0, broken = -1.0}

var words := 0.0
var works := 0.0
var today := 0.0
var known := {}              # who -> what they have heard, until the morning brings them level
var yesterday := 0.0         # what everybody else goes by

static func of(tale: RefCounted) -> RefCounted:
	if not tale.kept.has("name"):
		tale.kept.name = new()
	return tale.kept.name

func now() -> float:
	return words + works

func word(how: String, mark: String, by: Array) -> void:
	if how == "rude" and mark == "liked":
		return
	var was := now()
	var spent := today
	today = clampf(today + float(WORD[how]) * (HURT if mark == "hurt" and how == "rude" else 1.0), -A_DAY, A_DAY)
	words = clampf(words + today - spent, -WORDS, WORDS)
	_heard(by, now() - was)

func deed(what: String, by: Array) -> void:
	var was := now()
	works = clampf(works + float(DEEDS[what]), -WORKS, WORKS)
	_heard(by, now() - was)

func _heard(by: Array, change: float) -> void:
	for who: String in by:
		known[who] = float(known.get(who, yesterday)) + change

## Word has gone round. What they knew before is now what they all know.
func morning() -> void:
	today = 0.0
	known.clear()
	yesterday = now()

## -1 badly spoken of, 0 nobody in particular, 1 well thought of.
func to(who: String) -> int:
	var n: float = known.get(who, yesterday)
	return -1 if n < ILL else 1 if n > WELL else 0

## A penny off, or a penny on, but never more than one day's wage unless it was so already.
func price(cost: int, who: String) -> int:
	match to(who):
		1: return cost - (2 if cost > Days.WAGE else 1)
		-1: return maxi(cost, mini(cost + 1, Days.WAGE))
	return cost
