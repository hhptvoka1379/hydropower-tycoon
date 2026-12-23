extends RefCounted
## What has happened so far, shared by every part of the game. Nothing drawn, no clock of its own.
## Any part may tell something; any part may listen to `told`, or ask later.
##
##   log_out  {id, jam, by}     a log is free of the jam (by: hand, horse or water)
##   running  {jam}             the stream runs there
##   finished {jam}             and no loose timber is left in it
##   flood    {jam}             a rush of water went over somebody's meadow
##   swept    {}                the water took you off your feet
##   day      {day}             a new morning
##   met      {who}             you have spoken to them
##   paid     {pence, why}      money came to you
##   helped   {who}             you did what they needed (bram: his way is cut; thomas: his channels are dug)
##   fined    {pence, why}      money went from you
##   given    {what}            something is yours: cottage, news (of the second river), roof, meal, cheese, candle, ale, loaf
##   work     {}                the first gathering is over and the work is yours

signal told(what: String, about: Dictionary)

static var now: RefCounted   # kept when the world is built again on the far side of the hill

var day := 1
var jam := 0                 # the jam you are at, or were last at: 0 to 3, and 4 is the great one
var beyond := false          # over the hill, by the second river
var kept := {}               # anything a part must remember when you cross the hill, under its own name
var events: Array = []       # [what, about, day], in order

func tell(what: String, about := {}) -> void:
	events.append([what, about, day])
	told.emit(what, about)

## How often it has happened, counting only those that match `like`: times("flood", {jam = 1}).
func times(what: String, like := {}) -> int:
	return events.filter(func(e: Array) -> bool:
		return e[0] == what and like.keys().all(func(k: String) -> bool: return e[1].get(k) == like[k])).size()

func has(what: String, like := {}) -> bool:
	return times(what, like) > 0
