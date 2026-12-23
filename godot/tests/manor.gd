extends SceneTree
## Checks the neighbours: the talk rules by themselves, then both gatherings and the news in the real scene.
## Run: bash godot/tests/run.sh manor

const Talk := preload("res://logic/talk.gd")
const Tale := preload("res://logic/tale.gd")
const WHO := ["edgar", "thomas", "perry", "joan", "bram", "pike"]
var bad := 0

## Real clicks and shouts, from the tour.
class Hands extends "res://tests/tour.gd":
	signal done
	var job: Callable
	var manor: Node3D

	func _ready() -> void:
		m = get_parent()
		manor = m.get_node("Manor")
		_go.call_deferred()

	func _go() -> void:
		await wait(0.5)
		await job.call(self)
		done.emit()

	## Stand a little way from somebody and look at them.
	func meet(who: String, off := Vector2(2.6, 0.3)) -> void:
		var p: Vector3 = manor.folk[who].position
		await stand(p.x + off.x, p.z + off.y)
		await face(manor.folk[who].position + Vector3(0, 1.3, 0))

	func until(ok: Callable, seconds: float) -> bool:
		var t := 0.0
		while t < seconds and not ok.call():
			await wait(1.0)
			t += 1.0
		return ok.call()

	func words(who: String) -> String:
		var f: Node3D = manor.folk[who]
		return f.speech.text if f.speech else ""

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1

func _tale(events: Array) -> RefCounted:
	var t := Tale.new()
	for e: Array in events:
		if e[0] == "day":
			t.day += 1
		t.tell(e[0], e[1] if e.size() > 1 else {})
	return t

func _rules() -> void:
	var t := Talk.new()
	var missing := []
	var repeats := []
	for mood: String in Talk.CASES:
		for who: String in WHO:
			var l: Array = Talk.CASES[mood].get(who, [])
			if l.size() < 2 or l.any(func(s: String) -> bool: return s.is_empty()):
				missing.append(who + " " + mood)
				continue
			var was := ""
			for i in 7:
				var now: String = t.pick(who, mood, l)
				if now == was:
					repeats.append(who + " " + mood)
				was = now
	check("every case has two lines or more for everyone %s" % [missing], missing.is_empty())
	check("nothing is said twice running %s" % [repeats], repeats.is_empty())
	var work := [["work"], ["log_out", {jam = 0}]]
	var dry := _tale(work)
	var wet := _tale(work + [["flood", {jam = 0}]])
	check("before anything, they are waiting", t.moods(_tale([["work"]]))[0] == "waiting")
	check("with timber coming out, working", t.moods(dry)[0] == "working")
	check("after a flood other things are said", t.moods(wet)[0] == "flood" and WHO.all(func(w: String) -> bool: return t.remark(w, wet) != t.remark(w, dry)))
	var up := _tale(work + [["flood", {jam = 1}]])
	check("a flood further up was not over Thomas’s grass", t.remark("thomas", up) in Talk.FLOOD_ELSEWHERE and t.remark("thomas", wet) in Talk.CASES.flood.thomas)
	check("a new flood is news again", t.news_of(wet) != t.news_of(_tale(work + [["flood", {jam = 0}], ["flood", {jam = 0}]])))
	check("running water", t.moods(_tale(work + [["running", {jam = 0}]]))[0] == "running")
	check("a jam done well", t.moods(_tale(work + [["running", {jam = 0}], ["finished", {jam = 0}]]))[0] == "well")
	check("not so well after a flood there", "well" not in t.moods(_tale(work + [["flood", {jam = 0}], ["running", {jam = 0}], ["finished", {jam = 0}]])))
	check("later, the wheel", t.moods(_tale(work + [["finished", {jam = 0}], ["day"], ["day"], ["log_out", {jam = 1}]]))[0] == "wheel")
	check("timber left lying", t.moods(dry, {lying = true})[0] == "lying")
	check("days gone by", t.moods(_tale(work + [["day"], ["day"]]))[0] == "days")
	var well := _tale([["work"], ["finished", {jam = 0}], ["helped", {who = "bram"}], ["helped", {who = "thomas"}], ["finished", {jam = 4}]])
	var ill := _tale([["work"], ["flood", {jam = 0}], ["flood", {jam = 0}], ["flood", {jam = 2}], ["swept"], ["log_out", {jam = 0, by = "water"}], ["finished", {jam = 4}]])
	var said := func(tale: RefCounted) -> String: return " ".join(Talk.new().closing(tale, {satchel = true}).map(func(l: Array) -> String: return l[1]))
	check("done well, the cottage is yours", Talk.CLOSE.good_end in said.call(well) and Talk.CLOSE.dry in said.call(well) and Talk.CLOSE.channels in said.call(well))
	check("done ill, it is yours with a grumble", Talk.CLOSE.grumble_end in said.call(ill) and Talk.CLOSE.wet_often % "twice" in said.call(ill) and Talk.CLOSE.elsewhere % "once" in said.call(ill) and Talk.CLOSE.lost % "one" in said.call(ill))
	check("and nothing is left to be filled in", "%s" not in said.call(well) + said.call(ill))

func _init() -> void:
	_run.call_deferred()

func _scene(job: String) -> void:
	print("-- ", job)
	Tale.now = null
	var g: Node3D = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
	root.add_child(g)
	var w := Hands.new()
	w.job = Callable(self, "_" + job)
	g.add_child(w)
	await w.done
	bad += w.bad
	g.queue_free()
	await process_frame
	await process_frame

func _run() -> void:
	seed(3)
	var a := OS.get_cmdline_user_args()
	_rules()
	Engine.time_scale = 6.0
	for job: String in ["asked", "gone", "last"]:
		if "only" not in a or a[a.find("only") + 1] == job:
			await _scene(job)
	print("failures ", bad)
	quit(1 if bad else 0)

## Stay where you begin: they talk, look at you, and you say yes.
func _asked(w: Hands) -> void:
	var manor := w.manor
	var m: Node3D = w.m
	var c: Vector2 = m.land.spot("crossing")
	await w.stand(c.x + manor.EDGE.x, c.y + manor.EDGE.y)
	m.yaw = PI * 0.5
	check("the gathering waits where the paths cross", manor.stage == "gather" and ["edgar", "thomas", "perry", "joan"].all(func(p: String) -> bool: return manor._at(p).distance_to(c) < 3.0))
	await w.click()
	var t: float = m.played
	check("they talk among themselves", await w.until(func() -> bool: return w.words("edgar") != "", 6.0))
	await w.meet("perry", Vector2(1.6, 1.2))
	await w.click()
	check("clicked, a neighbour puts you off", w.words("perry") in Talk.ASIDE.perry and manor.stage == "gather")
	await w.stand(c.x + manor.EDGE.x, c.y + manor.EDGE.y)
	var facing_you := func(p: String) -> bool:
		var to: Vector2 = manor._you() - manor._at(p)
		return absf(angle_difference(manor.folk[p].rotation.y, atan2(-to.x, -to.y))) < 0.2
	check("they all turn to look at you", await w.until(func() -> bool: return manor.stage == "offer", 320.0) and manor.NEIGHBOURS.all(facing_you))
	check("they come to you in the end", await w.until(func() -> bool: return manor.stage == "offer" and manor.lines.is_empty() and manor.wait <= 0.0, 320.0))
	var took: float = m.played - t
	check("after about three minutes (%.0f s)" % took, took > 130.0 and took < 260.0)
	check("nothing is told before you answer", not m.tale.has("work"))
	await w.meet("edgar", Vector2(2.4, 1.6))
	check("Edgar can be picked out", m.target_kind == "edgar")
	await w.click()
	check("a click is yes", m.tale.has("work") and manor.stage == "work")
	await w.stand(c.x + 30.0, c.y + 20.0)
	m.yaw = -PI * 0.75
	var homes := func() -> bool: return ["thomas", "perry", "joan"].all(func(p: String) -> bool: return manor._at(p).distance_to(manor.home[p]) < 0.6)
	check("and they walk to their own places", await w.until(homes, 240.0))
	await w.meet("joan", Vector2(-2.4, 0.4))
	await w.click()
	var first := w.words("joan")
	await w.click()
	check("Joan at the mill has something to say, and not the same twice", first != "" and w.words("joan") != "" and w.words("joan") != first)
	await w.wait(20.0)
	await w.meet("thomas")
	await w.click()
	check("Thomas's click is his own now", w.words("thomas") in Talk.CASES.waiting.thomas or w.words("thomas") in Talk.CASES.days.thomas)
	m.tale.tell("flood", {jam = 0})
	await w.wait(0.3)
	check("a flood gets a shout, over main's", w.words("thomas") in Talk.NOW.flood)
	await w.wait(9.0)
	await w.click()
	check("and afterwards he talks of it", w.words("thomas") in Talk.CASES.flood.thomas)
	# troubles
	var two: Array = m.land.layout.jams[1]
	await w.stand(two[0] + 14.0, two[1] + 12.0)
	await w.wait(1.0)
	await w.meet("bram", Vector2(1.0, 3.0))
	m.tale.tell("flood", {jam = 1})
	await w.wait(0.3)
	check("Thomas does not cry over a flood he cannot see", w.words("thomas") not in Talk.NOW.flood)
	check("Bram grumbles about the way to the second jam", await w.until(func() -> bool: return w.words("bram") in Talk.THICKET, 20.0))
	var bog: Vector2 = m.get_node("Channels").GATE      # there he belongs to the channels part, and has its words
	await w.stand(bog.x + 22.0, bog.y + 20.0)
	m.yaw = PI
	await w.wait(1.0)
	check("Thomas is by his gate at the third jam", manor._at("thomas").distance_to(bog) < 3.0)
	await w.stand(bog.x + 0.5, bog.y + 5.0)
	check("and speaks of the channels his father cut", await w.until(func() -> bool: return "My father" in w.words("thomas"), 12.0))
	# hay time, with the rule of the days part, or one like it until that is here
	if manor.days == null:
		var rule := GDScript.new()
		rule.source_code = "extends RefCounted\nstatic func hay(day: int) -> bool:\n\treturn day >= 6 and day <= 9\n"
		rule.reload()
		manor.days = rule
	m.tale.day = 6
	m.tale.tell("day", {day = 6})
	await w.wait(0.1)
	check("on the first hay morning Thomas is home from the bog", manor._at("thomas").distance_to(manor.home.thomas) < 1.5)
	manor.folk.thomas.position.x -= 5.0
	var mows: Vector2 = manor._at("thomas")
	manor._go_home("thomas")
	manor._snap("thomas", c, c)
	await w.stand(bog.x + 22.0, bog.y + 20.0)
	m.yaw = PI
	await w.wait(2.0)
	check("and nothing here moves him while he mows", manor._at("thomas").distance_to(mows) < 6.0)
	m.tale.day = 1
	var met: int = m.tale.times("met", {who = "edgar"})
	await w.meet("edgar", Vector2(2.4, 1.6))
	await w.click()
	check("a word with Edgar is told, for his purse", m.tale.times("met", {who = "edgar"}) == met + 1)
	# word from over the hill
	m.tale.tell("running", {jam = 2})
	check("Edgar brings news after the third jam runs", await w.until(func() -> bool: return manor.news == "telling", 90.0))
	check("and it is told", await w.until(func() -> bool: return m.tale.has("given", {what = "news"}), 60.0))

## Walk straight off to the jam: Edgar finds you, and "To work!" will do.
func _gone(w: Hands) -> void:
	var manor := w.manor
	var m: Node3D = w.m
	await w.stand(9.6, 6.0)
	await w.click()
	check("walked away, the gathering ends without you", await w.until(func() -> bool: return manor.stage in ["seek", "offer"], 320.0))
	check("Edgar finds you", await w.until(func() -> bool: return manor.stage == "offer" and manor.offered, 40.0))
	check("near enough to be heard (%.0f m), on the dry" % manor._far("edgar"), manor._far("edgar") < 12.0 and m.land.water_depth(manor.folk.edgar.position.x, manor.folk.edgar.position.z) < 0.05)
	await w.say("To work!")
	await w.click()
	await w.wait(0.5)
	check("shouting it from the wheel is yes too", m.tale.has("work") and manor.stage == "work")

## The great jam done: they meet again, say what you did, and it is evening.
func _last(w: Hands) -> void:
	var manor := w.manor
	var m: Node3D = w.m
	var c: Vector2 = m.land.spot("crossing")
	await w.click()
	manor._yes()
	manor.lines = []
	m.hour = 11.0
	await w.stand(9.6, 6.0)      # you begin where they meet, and they start as soon as you are there
	for j in [0, 1, 2, 4]:
		m.tale.tell("finished", {jam = j})
	await w.wait(1.0)
	check("they gather again", manor.stage == "meet" and manor._at("bram").distance_to(c) < 4.0)
	await w.stand(c.x + manor.EDGE.x, c.y + manor.EDGE.y)
	check("and begin when you come", await w.until(func() -> bool: return manor.stage == "close", 5.0))
	var heard := {}
	for i in 200:
		await w.wait(1.0)
		for who: String in manor.folk:
			if w.words(who) != "":
				heard[w.words(who)] = who
		if manor.stage == "work":
			break
	check("each has their say (%d lines, %d people)" % [heard.size(), heard.values().reduce(func(a: Array, v: String) -> Array: return a if v in a else a + [v], []).size()], heard.values().has("bram") and heard.values().has("pike") and heard.has(Talk.CLOSE.good_end))
	check("the cottage is yours", m.tale.has("given", {what = "cottage"}))
	await w.wait(30.0)
	check("and it stays evening (%.1f)" % m.hour, m.hour >= 19.2 and m.hour <= 19.6)
	await w.wait(120.0)
	check("as long as you walk (%.1f)" % m.hour, m.hour >= 19.2 and m.hour <= 19.6 and m.tale.day == 1)
