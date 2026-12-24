extends Node3D
## Talk you steer: 1 kind, 2 dry, 3 rude, to whoever you are facing. What is said, and when, is in logic/words.gd and logic/talk.gd.
## Your words hang in the air a little way before you, where you said them, and stay behind if you walk on.
## It also carries your name about: who heard what, what it costs you, and what it gets you.

const Shape := preload("res://scripts/shape.gd")
const Talk := preload("res://logic/talk.gd")
const Words := preload("res://logic/words.gd")
const Name := preload("res://logic/name.gd")
const Juno := preload("res://logic/juno.gd")

const NEAR := 5.5            # who you can speak to
const GONE := 9.0            # you have walked off
const CALLS := 7.0           # near enough that they speak first
const PATIENCE := 11.0       # how long they wait for you to say something
const REST := 45.0           # between one person calling to you and the next
const SETTLED := 14.0        # after which it is a new conversation
const DUSK := 19.0
const FAR_OFF := 0.00042     # as folk.gd sizes its words
const GIFTS := ["loaf", "ale", "candle", "cheese"]

var m: Node3D
var tale: RefCounted
var talk: RefCounted
var name_: RefCounted
var yours: Label3D
var hang := 0.0
var with := ""               # who you are talking with
var queue: Array = []        # [who, words] still to come, or something to do
var pause := 0.0
var still := 0.0             # how long nobody has said anything
var quiet := 25.0            # before anybody calls to you
var called := {}             # who -> the day they last spoke first
var idle := {}               # who -> how long they have been silent
var asked_lads := -100.0
var home := {}               # lads gone at sundown

func _ready() -> void:
	tale = m.tale
	talk = Talk.of(tale)
	name_ = Name.of(tale)
	talk.close()
	tale.told.connect(_told)
	for p: String in ["Juno", "Ending"]:      # what comes last has a part to itself
		var part: Node3D = load("res://scripts/%s.gd" % p.to_lower()).new()
		part.name = p
		part.m = m
		part.talker = self
		add_child(part)

func _people() -> Dictionary:
	var out := {thomas = m.place.tomas, bram = m.place.bram, pike = m.place.pike, will = m.place.lads[0], dick = m.place.lads[1]}
	var manor := m.get_node_or_null("Manor")
	if manor:
		for who: String in ["edgar", "perry", "joan"]:
			out[who] = manor.folk.get(who)
	var cottage := m.get_node_or_null("Cottage")
	out.ann = cottage.woman if cottage else null
	var far := m.get_node_or_null("Far")
	if far:
		out.merge({hayward = far.keeper, ferryman = far.ferryman, foreman = far.foreman})
	out.merge(_village())
	for who: String in out.keys():
		if out[who] == null or not is_instance_valid(out[who]) or not out[who].visible:
			out.erase(who)
	return out

## Who villagers.gd has put there: name -> figure.
func _village() -> Dictionary:
	var v := m.get_node_or_null("Villagers")
	return v.folk if v and v.get("folk") is Dictionary else {}

func _far(f: Node3D) -> float:
	return Vector2(f.position.x - m.pos.x, f.position.z - m.pos.z).length()

func _when() -> float:
	return tale.day + clampf((m.hour - 5.0) / 15.4, 0.0, 0.99)

func _facts() -> Dictionary:
	var manor := m.get_node_or_null("Manor")
	return manor._facts() if manor else {}

func _hearing() -> Array:
	var all := _people()
	return all.keys().filter(func(who: String) -> bool: return _far(all[who]) < m.EARSHOT)

# ---- saying it ----

## Whoever is in front of you. Someone already talking with you need not be so exactly.
func _faced(thing: Node3D) -> String:
	var all := _people()
	var best := ""
	var nearest := 0.93
	var look: Vector3 = -m.cam.global_basis.z
	for who: String in all:
		var f: Node3D = all[who]
		if thing == f:
			return who
		var far := _far(f)
		if far > (GONE if who == with else NEAR):
			continue
		var to: Vector3 = f.global_position + Vector3(0, 1.35, 0) - m.cam.global_position
		var d := look.dot(to.normalized()) + (0.25 if who == with else 0.0)
		if d > nearest:
			nearest = d
			best = who
	return best

func tone(how: String, kind: String, thing: Node3D) -> bool:
	if kind == "horse" and m.place.bram.visible:
		_yours(Words.JUNO[how][0], thing)
		_then([["bram", Words.JUNO[how][1]]] if _far(m.place.bram) < 12.0 else [])
		return true
	var who := _faced(thing)
	if who == "":
		return false
	var f: Node3D = _people()[who]
	f.turn_to(m.pos)
	if with == who and not queue.is_empty():       # you cannot wait: neither do they
		pause = 0.0
		return true
	if with != "" and with != who:
		talk.close()
		queue.clear()
	with = who
	still = 0.0
	tale.tell("met", {who = who})
	var r: Dictionary = _at_the_gathering(who, how)
	if r.is_empty():
		r = talk.speak(who, how, tale, _facts(), _when())
		name_.word(how, r.mark, _hearing())
	_yours(r.you, f)
	yours.font_size = _loud(who)
	var next: Array = [[who, r.them]] if r.them != "" else []
	if r.then != "":
		next.append([who, r.then])
	if r.has("does"):
		next.append(r.does)
	_then(next)
	return true

## While they are met, and while Edgar's offer stands, other things are said.
func _at_the_gathering(who: String, how: String) -> Dictionary:
	var manor := m.get_node_or_null("Manor")
	if manor == null or manor.stage == "work" or tale.beyond:
		return {}
	var out := {you = talk.pick("you", "part" + how, Words.PART[how]), them = "", then = "", mark = ""}
	match manor.stage:
		"offer", "seek":
			if who == "edgar":
				out.you = Words.OFFERED[how][0]
				out.them = Words.OFFERED[how][1]
				manor.lines = []
				if how != "rude":
					out.does = func() -> void:
						if not tale.has("work"):
							manor._yes()
				return out
		"close":
			out.you = talk.pick("you", "hello" + how, Words.HELLO[how])
			out.them = talk.pick(who, "hush", Words.HUSH)
			return out
		"meet":
			if who == "edgar":
				out.you = talk.pick("you", "hello" + how, Words.HELLO[how])
				out.them = talk.pick("edgar", "waiting_on_you", Talk.WAITING_ON_YOU)
				return out
			return {}
	if not Talk.ASIDE.has(who):
		return {}
	out.you = talk.pick("you", "hello" + how, Words.HELLO[how])
	out.them = talk.pick(who, "aside", Talk.ASIDE[who])
	return out

static func _reading(words: String) -> float:
	return 0.9 + words.length() * 0.042

## Low before you, between you and them, and there it stays.
func _yours(words: String, to: Node3D) -> void:
	if yours == null:
		yours = Shape.words(self, "", 0.05, Color(0.86, 0.84, 0.78), Vector3.ZERO, true)
		yours.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		yours.outline_modulate = Color(0.1, 0.08, 0.06, 0.92)
		yours.outline_size = 22
		yours.width = 1500
		yours.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		yours.no_depth_test = true
		yours.render_priority = 5
		yours.outline_render_priority = 4
	var eye: Vector3 = m.cam.global_position
	var way := (to.global_position - eye).slide(Vector3.UP).normalized()
	var off := minf(1.7, _far(to) * 0.6)
	yours.global_position = eye + way * off + way.cross(Vector3.DOWN) * 0.2 * off + Vector3(0, -0.36 * off, 0)      # clear of your hands
	yours.pixel_size = off * FAR_OFF * 1.3
	yours.text = words
	hang = 1.4 + _reading(words)

func _then(what: Array) -> void:
	queue = what
	pause = _reading(yours.text) * 0.8

func _say(who: String, words: String) -> void:
	var all := _people()
	if not all.has(who):
		return
	var f: Node3D = all[who]
	f.turn_to(m.pos)
	f.say(words.format({you = Words.CALLED[name_.to(who) + 1]}), 2.2 + _reading(words) * 1.3)
	f.speech.font_size = _loud(who)

## In church you both speak low.
func _loud(who: String) -> int:
	return 64 if not Words.PASS.has(who) and Talk.voice(who) in Words.LOW else 96

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	if yours:
		hang -= dt
		yours.modulate.a = clampf(hang * 1.5, 0.0, 1.0)
		yours.outline_modulate.a = yours.modulate.a * 0.92
		yours.visible = hang > 0.0
	_conversation(dt)
	if with == "":
		_calling(dt)
	_sundown()

func _conversation(dt: float) -> void:
	if not queue.is_empty():
		pause -= dt
		if pause <= 0.0:
			var next: Variant = queue.pop_front()
			if next is Callable:
				next.call()
			else:
				_say(next[0], next[1])
				pause = _reading(next[1])
		still = 0.0
		return
	if with == "":
		return
	var f: Node3D = _people().get(with)
	if f == null:
		_end()
		return
	pause = maxf(0.0, pause - dt)
	still += dt if pause <= 0.0 else 0.0
	var waiting: bool = talk.open.get("what", "over") != "over"
	if _far(f) > GONE or (waiting and still > PATIENCE):
		var words: String = talk.dropped(with, _far(f) > GONE, _when())
		if words != "" and _far(f) < m.EARSHOT:
			_say(with, words)
		_end()
	elif not waiting and still > SETTLED:
		_end()
	var manor := m.get_node_or_null("Manor")
	if manor:                    # nobody shouts across it
		manor.hail = maxf(manor.hail, 3.0)

func _end() -> void:
	with = ""
	still = 0.0
	queue.clear()
	talk.close()
	quiet = maxf(quiet, REST)

# ---- they speak first ----

func _free(who: String, f: Node3D) -> bool:
	if f.talk > 0.0 or f.moving() or f.wade:
		return false
	var cottage := m.get_node_or_null("Cottage")
	if cottage and cottage.mowing.has(f):
		return false
	var manor := m.get_node_or_null("Manor")
	if manor and (manor._busy(who) or manor.news in ["coming", "telling"] and who == "edgar"):
		return false
	return true

func _calling(dt: float) -> void:
	quiet -= dt
	if quiet > 0.0:
		return
	quiet = 0.5
	var manor := m.get_node_or_null("Manor")
	if not tale.has("work") or m.mode != "" or m.held or m.crew.tied or m.speed > 3.0 or (manor and (manor.stage != "work" or not manor.lines.is_empty())):
		return
	var all := _people()
	for who: String in all:
		if not Words.PASS.has(who):               # the village waits to be spoken to
			continue
		var f: Node3D = all[who]
		if f.talk > 0.0 or _far(f) > CALLS:
			idle[who] = 0.0
			continue
		idle[who] = float(idle.get(who, 0.0)) + 0.5
		if idle[who] < 3.0 or not _free(who, f):
			continue
		var due: bool = talk.owed.has(who)
		var words: String = "" if who in Talk.CASES.waiting else talk.greeting(who, name_.to(who), tale)      # those have it from manor.gd
		if words == "" and who not in Talk.CASES.waiting:
			words = talk.job(who, tale)
		if words != "":
			_say(who, words)
			quiet = 5.0
			return
		if (not due and called.get(who, 0) == tale.day) or not talk.has_call(who, tale, _when()):
			continue
		called[who] = tale.day
		words = talk.call_out(who, tale, _when())
		_say(who, words)
		with = who
		still = 0.0
		pause = _reading(words)
		return

# ---- your name ----

func _told(what: String, about: Dictionary) -> void:
	match what:
		"flood": name_.deed("flood", _hearing())
		"helped": name_.deed("helped", _hearing())
		"fined": name_.deed("fined", _hearing())
		"log_out":
			if about.get("by") == "water":
				name_.deed("lost", _hearing())
		"finished": name_.deed("cleared" if tale.has("flood", {jam = about.get("jam")}) else "clean", _hearing())
		"day": _morning()
	if what in ["helped", "finished"]:
		_word_kept(false, false)

func _word_kept(morning: bool, lying: bool) -> void:
	for p: Array in talk.reckon(tale, morning, lying):
		name_.deed(p[1], [p[0]])

func _morning() -> void:
	var lying: bool = _facts().get("lying", false)
	if lying:
		name_.deed("lying", [])
	_word_kept(true, lying)
	name_.morning()
	home.clear()
	var cottage := m.get_node_or_null("Cottage")
	if cottage and name_.to("ann") > 0 and tale.day % 2 == 0:      # something on the shelf, found tomorrow
		for what: String in GIFTS:
			if what not in cottage.days.shelf:
				cottage.days.promise(what)
				break

## Hired, but not by a friend: the lads count the hours.
func _sundown() -> void:
	if m.hour < DUSK or tale.beyond:
		return
	for i in 2:
		var c: Dictionary = m.crew.lads[i]
		if c.paid and not c.gone and not home.has(i) and name_.to(["will", "dick"][i]) < 0:
			home[i] = true
			m.crew.leave(i, Words.LADS.dusk[i])

## Badly spoken of, you call once and are heard, and call again and are answered. "Stand clear!" is never kept waiting.
func shout(words: String) -> bool:
	if words == "Pull!" and Juno.done(tale) and not m.crew.tied and _far(m.place.bram) < m.EARSHOT:
		_say("bram", Words.BRAM.pull[1 if Juno.now(tale) == "gone" else 0])
		return true
	if words != "Come here!" or tale.beyond or name_.to("will") >= 0 or m.played - asked_lads < 25.0:
		return false
	for i in 2:
		if _far(m.place.lads[i]) < m.EARSHOT:
			asked_lads = m.played
			m.place.lads[i].say(Words.LADS.slow[i])
			return true
	return false

## The satchel has its price by your name too.
func use(kind: String, thing: Node3D) -> bool:
	var who: Variant = _village().find_key(thing) if thing else null
	if who != null:
		_say(who, talk.passing(who, tale))
		return true
	if kind in ["bram", "horse"] and Juno.done(tale):
		if Juno.now(tale) == "gone" and talk.juno_told == "":
			$Juno.tell()
		elif with != "bram":
			_say("bram", talk.remark("bram", tale))
		return true
	if kind not in ["satchel", "stall", "pike"]:
		return false
	tale.tell("met", {who = "pike"})
	var pike: Node3D = m.place.pike
	pike.turn_to(m.pos)
	if m.pockets.satchel:
		pike.say(Words.SATCHEL.only)
		return true
	var stand: int = name_.to("pike")
	var price: int = name_.price(m.SATCHEL_COST, "pike")
	if m.pockets.buy(price):
		m.pockets.satchel = true
		m._drop_sight()
		m.place.satchel.visible = false
		m.place.satchel.position.y = -50.0
		m.sounds.hand("cloth")
		pike.say(Words.SATCHEL.sold[stand + 1] % Talk.pence(price))
	else:
		pike.say(Words.SATCHEL.dear[stand + 1] % Talk.pence(price))
	return true
