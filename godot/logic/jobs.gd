extends RefCounted
## What there is to do now, worked out from what has happened. Nothing drawn: guide.gd inks it on the map and sets the pole.
##
## A job is {id, what, how, place, beyond, done, n}. `place` is a name guide.gd knows; `n` its number on the map.

const Days := preload("res://logic/days.gd")
const Talk := preload("res://logic/talk.gd")

const NTH := ["first", "second", "third", "fourth"]
const MOST := 9              # as many as there are number keys

const BLEED := "Rod at the foot of it (O), and click, so the pool bleeds off slow. Then lever out logs, top ones first."
const TIMBER := "Drag what is loose up the bank. Three side by side, rope in hand, click one: a bunch, for Juno to draw."

## Everything there is or was to do, in the order you had best do it.
static func all(tale: RefCounted, hour: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var add := func(id: String, what: String, how: String, place: String, done := false, beyond := false) -> void:
		out.append({id = id, what = what, how = how, place = place, done = done, beyond = beyond})
	var work: bool = tale.has("work") or tale.has("running")
	add.call("work", "Take the work", "Go up to Edgar, in black, where the paths cross, and click him.", "crossing", work)
	if not work:
		return out
	var home: bool = tale.has("given", {what = "cottage"})
	if tale.has("finished", {jam = 4}):
		add.call("meet", "Hear what they decided", "They are all met where the paths cross. Click Edgar.", "crossing", home)
	var days: RefCounted = tale.kept.get("days")
	var roof := _roof(tale, days)
	if roof and roofing(days):                 # it is on your shoulder: that comes first
		out.append(roof)
	if hour >= Days.DUSK and not tale.beyond:
		add.call("bed", "Go to bed", "Click the bed in your cottage. Morning comes at once.", "bed")
	var ran := func(i: int) -> bool: return tale.has("running", {jam = i})
	for i in 4:
		if i > 0 and not ran.call(i - 1) and not ran.call(i):
			continue
		if i == 1:
			add.call("way", "Cut Bram’s way clear", "Billhook on what grows across it. Lever, or your hands, on the fallen boughs. Then Juno can come up.", "wood", tale.has("helped", {who = "bram"}))
		if i == 2:
			add.call("grips", "Dig out Thomas’s channels", "Click the spade on his gate. Then the silted grips, starting at the stream.", "grips", tale.has("helped", {who = "thomas"}))
		out.append(_jam(i, "the %s jam" % NTH[i], "jam %d" % (i + 1), tale))
	if tale.has("given", {what = "news"}) or tale.beyond:
		add.call("hill", "Go over the hill", "Click the gate at the end of the road, walk on down the lane.", "gate", tale.beyond or tale.kept.get("far", {}).has("pence"))
		if tale.beyond or tale.kept.get("far", {}).has("pence"):
			var j := _jam(4, "the great jam", "great jam", tale)
			j.beyond = true
			out.append(j)
	if days and days.owing(tale.day, hour) > 0:
		add.call("wage", "Fetch your wage", "%s, on the sill of your cottage. Click it. Or click Edgar." % Talk.pence(days.owing(tale.day, hour)), "sill")
	if roof and not roofing(days) and (roof.done or tale.day > 1 or ran.call(0) or hour >= Days.BEDTIME):
		out.append(roof)
	out.append_array(_promises(tale))
	return out

## Straw on your shoulder or by the wall, or laid and not yet pegged: see that through before anything else.
static func roofing(days: RefCounted) -> bool:
	return days != null and not days.whole() and (days.straw > 0 or days.laid.has(true))

static func _jam(i: int, name_: String, place: String, tale: RefCounted) -> Dictionary:
	var runs: bool = tale.has("running", {jam = i})
	return {id = "jam%d" % i, what = ("Get the loose timber out at " if runs else "Let the water go at ") + name_,
		how = TIMBER if runs else BLEED, place = place, done = tale.has("finished", {jam = i}), beyond = false}

## Whatever comes next with the thatch.
static func _roof(tale: RefCounted, days: RefCounted) -> Dictionary:
	if days == null:
		return {}
	var out := {id = "roof", what = "Mend your roof", how = "", place = "cottage", done = days.whole() or tale.has("given", {what = "roof"}), beyond = false}
	var laid: int = days.laid.count(true)
	if out.done:
		out.how = "It is on."
	elif days.straw == 0 and days.wanted() > 0:
		out.how = "Straw first. Ann has it by the ricks in the village. Click the heap."
		out.place = "straw"
	elif days.pegs < Days.COURSES and days.pegs < days.wanted() + laid:
		out.how = "Pegs next. Billhook on the hazel by your cottage: one long rod."
		out.place = "hazel"
	elif laid > 0:
		out.how = "Up the ladder and click the hole again: that pegs the straw down."
	else:
		out.how = "Click a hole in the roof to bring the ladder, again to climb. Then click the hole to lay straw."
	return out

const PROMISED := {bram = ["Bram", "wood"], thomas = ["Thomas", "grips"]}

## Your word to somebody. What it was about is in words.gd.
static func _promises(tale: RefCounted) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var talk: RefCounted = Talk.of(tale)
	for who: String in talk.promised:
		var a: Dictionary = Talk.Words.ASKS[who]
		var place := who
		var how := "Before day %d is out." % int(talk.promised[who])
		if not a.kept_by.is_empty() and a.kept_by[1].has("jam"):
			place = "jam %d" % (int(a.kept_by[1].jam) + 1) if a.kept_by[1].jam < 4 else "great jam"
			how = "%s wants the water through %s. %s" % [who.capitalize(), "the %s jam" % NTH[a.kept_by[1].jam] if a.kept_by[1].jam < 4 else "the great jam", how]
		elif a.kept_by.is_empty():
			how = "Leave no timber lying about the bank tonight. Get it to the pile."
			place = "jam %d" % (clampi(tale.jam, 0, 3) + 1)
		elif PROMISED.has(who):
			place = PROMISED[who][1]
		out.append({id = "word " + who, what = "Keep your word to %s" % who.capitalize(), how = how, place = place, done = false, beyond = false})
	return out

## The jobs that are on the map, each keeping its number for as long as it stands there. What is done stays, struck
## out, until the next morning or until its number is wanted.
static func numbered(tale: RefCounted, hour: float) -> Array[Dictionary]:
	var k: Dictionary = tale.kept.get_or_add("jobs", {n = {}, struck = {}})
	var jobs := all(tale, hour)
	var by := {}
	for j in jobs:
		by[j.id] = j
	for id: String in k.n.keys():
		if not by.has(id):                      # over and gone
			k.n.erase(id)
			k.struck.erase(id)
		elif by[id].done and not k.struck.has(id):
			k.struck[id] = tale.day
		elif by[id].done and k.struck[id] < tale.day:
			k.n.erase(id)
	for j in jobs:
		if k.n.has(j.id) or j.done:
			continue
		var free := range(1, MOST + 1).filter(func(n: int) -> bool: return n not in k.n.values())
		if free.is_empty():
			for id: String in k.n.keys():
				if by[id].done:
					free = [k.n[id]]
					k.n.erase(id)
					break
		if not free.is_empty():
			k.n[j.id] = free[0]
	var out: Array[Dictionary] = []
	for j in jobs:
		if k.n.has(j.id):
			j.n = k.n[j.id]
			out.append(j)
	return out

## What you ought to be at: the first that is not done.
static func next(tale: RefCounted, hour: float) -> Dictionary:
	for j in all(tale, hour):
		if not j.done:
			return j
	return {}
