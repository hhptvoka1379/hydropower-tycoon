extends Node3D
## The neighbours: the first gathering where the paths cross, what they make of the work as it goes, the news from
## over the hill, and the last gathering. What they say is all in logic/talk.gd.

const Folk := preload("res://scripts/folk.gd")
const Talk := preload("res://logic/talk.gd")
const Name := preload("res://logic/name.gd")
const Juno := preload("res://logic/juno.gd")

const EDGE := Vector2(4.6, 0.6)        # where you begin, from the crossing; you face west, over the stream
const RING := {"edgar": Vector2(0.4, -2.1), "thomas": Vector2(-1.9, -0.6), "perry": Vector2(-1.6, 1.4), "joan": Vector2(0.3, 2.2),
	"bram": Vector2(2.2, 2.4), "pike": Vector2(2.4, -1.9)}
const NEIGHBOURS := ["edgar", "thomas", "perry", "joan"]
const EARSHOT := 26.0
const HAIL := {"edgar": 8.0, "thomas": 9.0, "perry": 15.0, "joan": 11.0, "bram": 7.0, "pike": 7.0}   # near enough to call to you
const EVENING := 19.3

var days: Variant = load("res://logic/days.gd") if ResourceLoader.exists("res://logic/days.gd") else null
var m: Node3D
var land: Node3D
var tale: RefCounted
var talk: RefCounted          # shared with talker.gd
var name_: RefCounted
var kept := {}                 # outlives the crossing of the hill
var folk := {}                 # who -> the figure
var home := {}                 # who -> where they belong
var facing := {}               # and which way they look there
var ways := {}                 # who -> the places still to walk through
var was_at := {}               # bram and pike, before the last gathering called them away
var stage := "work"            # gather, offer, seek, work, meet, close
var lines: Array = []          # being said, in turn
var after := Callable()
var wait := 0.0
var begun := false
var since_offer := 0.0
var prompts := 0
var off := 0.0                 # how long you have been walking away from the offer
var offered := false
var chases := 0
var looking := false           # they have all seen you
var hail := 0.0                # quiet before anybody else calls out
var seen := {}                 # who -> the news they have already remarked on
var seen_at := {}
var said_thicket := 0
var said_bog := 0
var next_thicket := 0.0
var next_bog := 0.0
var at_bog := false
var news := ""                 # "", "coming" or "telling"
var news_wait := 0.0
var last_out := 0.0
var last_out_day := 1
var high := false

func _ready() -> void:
	land = m.land
	tale = m.tale
	talk = Talk.of(tale)
	name_ = Name.of(tale)
	if tale.beyond:                # they are all on the other side of the hill
		set_process(false)
		return
	if not tale.kept.has("manor"):
		tale.kept.manor = {}
	kept = tale.kept.manor
	_people()
	tale.told.connect(_told)
	if tale.has("finished", {jam = 4}) and not kept.has("closed"):
		_meet()
	elif not tale.has("work"):
		stage = "gather"
		for who: String in NEIGHBOURS:
			_snap(who, _green(who), _crossing())
	else:
		for who: String in NEIGHBOURS:
			_go_home(who, false)

func _crossing() -> Vector2:
	return land.spot("crossing")

func _green(who: String) -> Vector2:
	return _crossing() + RING[who]

func _people() -> void:
	var at := _crossing()
	for who: String in ["edgar", "perry", "joan"]:
		var f := Folk.at(land, at.x, at.y)
		f.be(who)
		f.speed = 1.6
		_solid(f, who)
		folk[who] = f
	folk.thomas = m.folk("tomas")
	folk.bram = m.folk("bram")
	folk.pike = m.folk("pike")
	home = {"edgar": at + Vector2(2.2, -1.5), "thomas": land.spot("tomas"), "perry": Vector2(land.cx(-9.0) - 11.3, -9.0), "joan": land.spot("mill") + Vector2(-6.3, 0.9)}
	facing = {"edgar": PI * 0.75, "thomas": -PI * 0.5, "perry": PI * 0.5, "joan": PI * 0.5}

func _solid(f: Node3D, kind: String) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 2
	b.set_meta("kind", kind)
	b.set_meta("thing", f)
	var c := CollisionShape3D.new()
	c.shape = CapsuleShape3D.new()
	c.shape.radius = 0.3
	c.shape.height = 1.75
	c.position.y = 0.9
	b.add_child(c)
	f.add_child(b)

# ---- where people stand and walk ----

func _you() -> Vector2:
	return Vector2(m.pos.x, m.pos.z)

func _at(who: String) -> Vector2:
	return Vector2(folk[who].position.x, folk[who].position.z)

func _far(who: String) -> float:
	return _you().distance_to(_at(who))

## Hay time: cottage.gd has him in the dry meadow, and nothing here may move him.
func _mowing(who := "thomas") -> bool:
	return who == "thomas" and days != null and not tale.beyond and days.hay(tale.day)

func _snap(who: String, p: Vector2, face: Vector2) -> void:
	if _mowing(who):
		return
	var f: Node3D = folk[who]
	ways.erase(who)
	f.goal = Vector3.INF
	f.position = Vector3(p.x, land.height(p.x, p.y), p.y)
	_turn(who, face)
	f.rotation.y = f.facing

func _turn(who: String, p: Vector2) -> void:
	folk[who].turn_to(Vector3(p.x, 0, p.y))

func _seen(p: Vector2) -> bool:
	return _you().distance_to(p) < 70.0 and m.cam.is_position_in_frustum(Vector3(p.x, land.height(p.x, p.y) + 1.0, p.y))

## Back to where they belong: on foot while you might be watching.
func _go_home(who: String, walk := true) -> void:
	if _mowing(who) or _busy(who):
		return
	if not walk:
		_snap(who, home[who], home[who])
		folk[who].facing = facing[who]
		folk[who].rotation.y = facing[who]
		return
	var way: Array = {
		"thomas": [Vector2(14, 15), Vector2(7, 12), Vector2(-8, 8)],
		"perry": [Vector2(14, 14), Vector2(7, 9), Vector2(-7, 7), Vector2(-11, -1)],
		"joan": [Vector2(22, 22), Vector2(36, 36), Vector2(47, 60), Vector2(51, 92), Vector2(42, 122), Vector2(24, 150), Vector2(9, 178), Vector2(1, 208), Vector2(1, 236), Vector2(-14, 240), Vector2(-30, 242), Vector2(-33, 258)],
	}.get(who, []).duplicate()
	way.append(home[who])
	ways[who] = way

func _walk() -> void:
	for who: String in ways.keys():
		if _busy(who):                 # another part took him on the way
			ways.erase(who)
			continue
		var f: Node3D = folk[who]
		var way: Array = ways[who]
		if not way.is_empty() and not _seen(_at(who)) and not _seen(way[-1]) and _far(who) > 45.0:
			_go_home(who, false)
		elif f.moving():
			if _far(who) < 0.9:        # you are in the way
				way.push_front(Vector2(f.goal.x, f.goal.z))
				f.goal = Vector3.INF
		elif way.is_empty():
			ways.erase(who)
			f.facing = facing[who]
		elif _far(who) >= 0.9:
			var to: Vector2 = way.pop_front()
			f.go(to.x, to.y)

# ---- talking ----

func say(who: String, words: String, seconds := 0.0) -> void:
	folk[who].say(words.format({you = Talk.Words.CALLED[name_.to(who) + 1]}), seconds)

## Say these in turn, then do what comes next.
func _tell(what: Array, then := Callable()) -> void:
	lines = what.duplicate()
	after = then
	wait = 0.0

func _talking(dt: float) -> void:
	wait -= dt
	if wait > 0.0:
		return
	if lines.is_empty():
		if after.is_valid():
			var then := after
			after = Callable()
			then.call()
		return
	var line: Array = lines.pop_front()
	var who: String = line[0]
	for other: String in folk:             # heads come round to whoever is speaking
		if other != who and other in NEIGHBOURS and not ways.has(other) and _at(other).distance_to(_at(who)) < 7.0 and not looking and stage != "offer":
			_turn(other, _at(who))
	if stage in ["gather", "meet", "close"] and _at(who).distance_to(_green(who)) < 1.0:
		_turn(who, _you() if looking or (stage == "close" and _you().distance_to(_crossing()) < 12.0) else _crossing())
	for other: String in folk:             # one voice at a time where they stand together
		if other != who and folk[other].talk > 0.6 and _at(other).distance_to(_at(who)) < 7.0:
			folk[other].talk = 0.6
	say(who, line[1])
	wait = folk[who].talk + (line[2] if line.size() > 2 else 0.7)

# ---- the first gathering ----

func _gathering(dt: float) -> void:
	if not begun and (m.mode != "sheet" or m.played > 40.0):
		begun = true
		_tell(Talk.OPENING, _notice)
		wait = 1.5

func _notice() -> void:
	if _you().distance_to(_crossing()) > 18.0:
		_tell(Talk.GONE, func() -> void:
			_disperse()
			stage = "seek")
		return
	looking = true
	for who: String in NEIGHBOURS:
		_turn(who, _you())
	_tell(Talk.NOTICE, func() -> void:
		stage = "offer"
		offered = true
		_tell(Talk.OFFER))

func _disperse() -> void:
	for who: String in ["thomas", "perry", "joan"]:
		if _at(who).distance_to(home[who]) > 0.5 and not ways.has(who):
			_go_home(who)

## The offer stands. Edgar holds to it, and goes after you if you wander off.
func _offering(dt: float) -> void:
	_turn("edgar", _you())
	if not lines.is_empty() or wait > 0.0:
		return
	since_offer += dt
	if since_offer > 25.0:
		_disperse()
	if _far("edgar") > 14.0 and chases < 2:
		off += dt
		if off > 6.0:
			off = 0.0
			chases += 1
			_disperse()
			stage = "seek"
	else:
		off = 0.0
		if since_offer > 18.0 * (prompts + 1) and prompts < 2:
			say("edgar", talk.pick("edgar", "prompt", Talk.PROMPT))
			prompts += 1

## Somewhere dry for Edgar to stand and be heard: beside you, or on his own bank if you are in or over the water.
func _beside() -> Vector2:
	var you := _you()
	var me := _at("edgar")
	var side := signf(me.x - land.cx(me.y))
	var over: bool = signf(you.x - land.cx(you.y)) != side or absf(you.x - land.cx(you.y)) < 8.0
	if over:
		return Vector2(land.cx(you.y) + side * 9.5, you.y)
	return you + (me - you).limit_length(3.0)

## Walk towards you. True once he is near enough to be heard.
func _come() -> bool:
	if _far("edgar") > 80.0:
		return false
	var to := _beside()
	if _far("edgar") < 7.0 or (_at("edgar").distance_to(to) < 0.6 and _far("edgar") < 22.0):
		folk.edgar.goal = Vector3.INF
		ways.erase("edgar")
		_turn("edgar", _you())
		return true
	ways.erase("edgar")
	folk.edgar.go(to.x, to.y)
	return false

func _seeking() -> void:
	if not lines.is_empty() or wait > 0.0 or not _come() or m.mode != "":
		return
	stage = "offer"
	since_offer = 0.0
	prompts = 0
	if offered:
		say("edgar", talk.pick("edgar", "prompt", Talk.PROMPT))
	else:
		offered = true
		_tell(Talk.FOUND)

## Yes: by clicking him, or calling it from the wheel. Or by getting the stream running without a word.
func _yes(unsaid := false) -> void:
	stage = "work"
	looking = false
	tale.tell("work")
	tale.tell("met", {who = "edgar"})
	_turn("edgar", _you())
	var said: Array = Talk.UNSAID if unsaid else Talk.YES
	var near: Array = said.filter(func(l: Array) -> bool: return l[0] == "edgar" or _far(l[0]) < 18.0)
	_tell(near, func() -> void:
		_disperse()
		_go_home("edgar"))
	hail = 30.0

## \\skip: the first gathering is over and the work is yours; later, whatever is being said has been said.
func skip() -> String:
	var first := stage in ["gather", "offer", "seek"]
	if first:
		begun = true
		offered = true
		_yes()
	elif lines.is_empty() and not after.is_valid():
		return "Nobody’s telling you anything."
	lines = []
	wait = 0.0
	var then := after
	after = Callable()
	if then.is_valid():
		then.call()
	for who: String in folk:
		folk[who].talk = 0.0
	return "The work’s yours. \\next takes you straight to it, \\jobs lists the rest." if first else "Told."

# ---- as the work goes ----

## Another part has them just now: Thomas at his channels, Bram with a load on or bringing Juno up his way.
func _busy(who: String) -> bool:
	if who == "thomas":
		var c := m.get_node_or_null("Channels")
		return c != null and c.get("his") in ["waiting", "digging", "done"]
	if who == "bram":
		var t := m.get_node_or_null("Thicket")
		return m.crew.tied or (t != null and t.get("bringing") == true) or (Juno.now(tale) == "gone" and talk.juno_told == "")
	return false

func _facts() -> Dictionary:
	var down: Array = m.drift.loose.filter(func(b: RigidBody3D) -> bool: return not m.drift.gripped(b) and not m.drift.in_stream(b, m.RUNNING))
	return {lying = (not down.is_empty() and tale.day > last_out_day) or (down.size() >= 3 and m.played - last_out > 150.0)}

func _call_out(dt: float) -> void:
	hail -= dt
	if hail > 0.0 or m.mode != "" or not lines.is_empty():
		return
	hail = 0.4
	var facts := _facts()
	var what: String = talk.news_of(tale, facts)
	for who: String in HAIL:
		if _far(who) > HAIL[who] or folk[who].talk > 0.0 or (who == "edgar" and stage != "work"):
			continue
		if _busy(who):
			continue
		var wants: bool = stage == "work" and talk.job(who, tale, true) != ""      # what they want of you, before any passing word
		if not wants and seen.get(who) == what and m.played - float(seen_at.get(who, 0.0)) < 240.0:
			continue
		seen[who] = what
		seen_at[who] = m.played
		_turn(who, _you())
		var first: String = talk.greeting(who, name_.to(who), tale)
		if first != "" or wants:
			seen.erase(who)             # and the rest in a moment
		say(who, first if first != "" else talk.job(who, tale) if wants else talk.remark(who, tale, facts))
		hail = 5.0 if first != "" else 12.0 if wants else 8.0
		return

func _jam_at(i: int) -> Vector2:
	return Vector2(land.layout.jams[i][0], land.layout.jams[i][1])

## The bog meadow at the third jam, on the near side of it.
func _bog() -> Vector2:
	var z := _jam_at(2).y + 4.0
	return Vector2(land.cx(z) - 8.5, z)

## They grumble about what is in your way before anyone has said a word about help.
func _troubles() -> void:
	if _you().distance_to(_jam_at(1)) < 30.0:
		kept.wood = true
	if kept.get("wood", false) and not Juno.done(tale) and not tale.has("helped", {who = "bram"}) and _far("bram") < 14.0 and folk.bram.talk <= 0.0 and m.played > next_thicket and not _busy("bram"):
		_turn("bram", _you())
		say("bram", Talk.THICKET[said_thicket % Talk.THICKET.size()])
		said_thicket += 1
		next_thicket = m.played + (6.0 if said_thicket % Talk.THICKET.size() else 200.0)
		hail = maxf(hail, 8.0)

	var bog := _bog()
	if not tale.has("helped", {who = "thomas"}) and not m.has_node("Channels") and not _mowing():      # there he speaks for himself
		if _you().distance_to(bog) < 45.0 and _at("thomas").distance_to(bog) > 45.0 and not _seen(bog) and not _seen(_at("thomas")):
			_snap("thomas", bog, bog + Vector2(-8, -12))
			at_bog = true
		if _at("thomas").distance_to(_jam_at(2)) < 30.0 and _far("thomas") < 14.0 and folk.thomas.talk <= 0.0 and m.played > next_bog:
			_turn("thomas", _at("thomas") + Vector2(-8, -12))
			say("thomas", Talk.BOG[said_bog % Talk.BOG.size()])
			said_bog += 1
			next_bog = m.played + (7.0 if said_bog % Talk.BOG.size() else 200.0)
			hail = maxf(hail, 8.0)
	if at_bog and _at("thomas").distance_to(bog) > 1.0:
		at_bog = false             # somebody else has him now
	elif at_bog and _you().distance_to(bog) > 75.0 and not _seen(bog) and not _seen(home.thomas):
		at_bog = false
		_go_home("thomas", false)

# ---- word from over the hill ----

func _from_over_the_hill(dt: float) -> void:
	if news == "":
		if tale.has("running", {jam = 2}) and not tale.has("given", {what = "news"}):
			news_wait += dt
			if news_wait > 25.0:
				news = "coming"
				_fetch_edgar()
	elif news == "coming" and lines.is_empty():
		news_wait += dt
		if _far("edgar") > 45.0 and news_wait > 20.0:
			_fetch_edgar()
		if _come() and m.mode == "":
			_bring_news()

## Put him down out of sight, a short walk behind you.
func _fetch_edgar() -> void:
	news_wait = 0.0
	if _far("edgar") < 35.0:
		return
	var back := Vector2(sin(m.yaw), cos(m.yaw))
	for d: float in [22.0, 16.0, 30.0]:
		for turn: float in [0.0, 0.7, -0.7, 1.4, -1.4, 2.4, -2.4]:
			var p := _you() + back.rotated(turn) * d
			if land.water_depth(p.x, p.y) < 0.02 and absf(p.x - land.cx(p.y)) > 8.5 and absf(land.height(p.x, p.y) - m.pos.y) < 2.5 and not _seen(p):
				_snap("edgar", p, _you())
				return

func _bring_news() -> void:
	news = "telling"
	_turn("edgar", _you())
	_tell(Talk.NEWS, func() -> void:
		tale.tell("given", {what = "news"})
		_go_home("edgar"))

# ---- the last gathering ----

func _meet() -> void:
	stage = "meet"
	lines = []
	after = Callable()
	for who: String in RING:
		if who in ["bram", "pike"]:
			was_at[who] = [_at(who), folk[who].facing]
		_snap(who, _green(who), _crossing())

func _close() -> void:
	stage = "close"
	_tell(talk.closing(tale, {satchel = m.pockets.satchel, name = name_.to("edgar"), tongue = name_.words <= -2.0}), func() -> void:
		stage = "work"
		kept.closed = tale.day
		tale.tell("given", {what = "cottage"})
		for who: String in NEIGHBOURS:
			_go_home(who))

## Then it is evening, and it stays evening until you have slept.
func _evening(dt: float) -> void:
	if kept.get("closed", -1) != tale.day:
		return
	if m.hour < EVENING:
		m.hour = move_toward(m.hour, EVENING, dt * 0.8)
	m.hour = minf(m.hour, 19.6)
	for who: String in was_at.keys():
		if _far(who) > 30.0 and not _seen(_at(who)):
			_snap(who, was_at[who][0], was_at[who][0])
			folk[who].facing = was_at[who][1]
			was_at.erase(who)

# ---- what reaches the part ----

func use(kind: String, _thing: Node3D) -> bool:
	if folk.is_empty():
		return false
	var who := "thomas" if kind == "tomas" else kind
	var shopping: bool = who == "pike" and m.pockets.satchel and stage == "work"
	if not (who in NEIGHBOURS or shopping):
		return false
	tale.tell("met", {who = who})
	_turn(who, _you())
	if who == "edgar" and stage in ["offer", "seek"]:
		_yes()
	elif stage in ["gather", "offer", "seek"]:
		say(who, talk.pick(who, "aside", Talk.ASIDE[who]))
	elif who == "edgar" and stage == "meet":
		_close()
	elif stage == "meet":
		say(who, talk.pick("edgar", "waiting_on_you", Talk.WAITING_ON_YOU) if who == "edgar" else talk.remark(who, tale, _facts()))
	elif stage == "close" or (news == "telling" and who == "edgar" and not lines.is_empty()):
		wait = 0.0                  # get on with it
	elif who == "edgar" and news == "coming":
		_bring_news()
	elif who == "thomas" and at_bog and not tale.has("helped", {who = "thomas"}):
		say(who, talk.pick(who, "bog", Talk.BOG))
	elif stage == "work" and talk.job(who, tale, true) != "":
		say(who, talk.job(who, tale))
	else:
		say(who, talk.remark(who, tale, _facts()))
		seen[who] = talk.news_of(tale, _facts())
		seen_at[who] = m.played
	return true

func shout(words: String) -> bool:
	if folk.is_empty():
		return false
	if words == "To work!" and stage in ["offer", "seek"] and _far("edgar") < EARSHOT:
		_yes()
	elif words == "Good day!":
		var best := ""
		for who: String in NEIGHBOURS:
			if _far(who) < (EARSHOT if best == "" else _far(best)):
				best = who
		if best:
			_turn(best, _you())
			var first: String = talk.greeting(best, name_.to(best), tale)
			_answer.call_deferred(best, first if first != "" else talk.pick(best, "day", Talk.GOOD_DAY[best]))
	return false               # the lads and the others hear it too

## Said at the end of the frame, over anything main.gd had him say.
func _answer(who: String, words: String, seconds := 0.0) -> void:
	say(who, words, seconds)
	hail = maxf(hail, 6.0)

func _cry(what: String, seconds := 0.0) -> void:
	_answer.call_deferred("thomas", talk.pick("thomas", what, Talk.NOW[what]), seconds)

## Thomas shouts about what he can see: the first jam from his meadow, any other only when he is by you.
func _told(what: String, about: Dictionary) -> void:
	var his: bool = about.get("jam", 0) == 0 or _far("thomas") < EARSHOT
	match what:
		"day":
			if _mowing() and (at_bog or ways.has("thomas")):     # first hay morning: he sets out from home, and goes back there after
				at_bog = false
				ways.erase("thomas")
				folk.thomas.goal = Vector3.INF
				folk.thomas.position = Vector3(home.thomas.x, land.height(home.thomas.x, home.thomas.y), home.thomas.y)
		"log_out":
			last_out = m.played
			last_out_day = tale.day
		"flood":
			if about.get("jam", 0) == 0:
				_cry("flood", 7.0)
		"running":
			if his:
				_cry("running", 6.0)
			if stage in ["gather", "offer", "seek"]:
				_yes(true)
		"finished":
			if about.get("jam", 0) == 4:
				if not tale.beyond:
					_meet()
			elif his:
				_cry("wheel" if about.get("jam", 0) == 0 else "finished", 7.0)

func _process(dt: float) -> void:
	_walk()
	var j: RefCounted = m.place.sites[0].jam
	if j.load > j.ditches * 0.65 and not high:
		high = true
		if not _busy("thomas"):
			_cry("high", 5.0)
	elif j.load < 0.1:
		high = false
	_talking(dt)
	match stage:
		"gather": _gathering(dt)
		"offer":
			_offering(dt)
			_troubles()
			_call_out(dt)
		"seek":
			_seeking()
			_troubles()
			_call_out(dt)
		"meet":
			if _you().distance_to(_crossing()) < 9.0 and m.mode != "sheet":
				_close()
		"work":
			_evening(dt)
			_from_over_the_hill(dt)
			_troubles()
			_call_out(dt)
