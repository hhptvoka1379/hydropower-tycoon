extends SceneTree
## Checks the talk you steer with 1, 2 and 3: the words and rules by themselves, a kind and a rude player from first day to last,
## then real key presses in the real scene.
## Run: bash godot/tests/run.sh talk          print three conversations: ... -s res://tests/talk.gd -- --bare aloud

const Talk := preload("res://logic/talk.gd")
const Words := preload("res://logic/words.gd")
const Name := preload("res://logic/name.gd")
const Tale := preload("res://logic/tale.gd")
const Days := preload("res://logic/days.gd")
const Manor := preload("res://tests/manor.gd")
const HOW := ["kind", "dry", "rude"]
var bad := 0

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

## Every line there is, with where it stands.
func _all(v: Variant, at: String, out: Array) -> Array:
	if v is String:
		out.append([at, v])
	elif v is Array:
		for i in v.size():
			_all(v[i], at + "/" + str(i), out)
	elif v is Dictionary:
		for k: Variant in v:
			_all(v[k], at + "/" + str(k), out)
	return out

func _pair(p: Variant) -> bool:
	return p is Array and p.size() in [2, 3] and p[0] != "" and p[1] != "" and (p.size() == 2 or p[2] in ["liked", "hurt"])

func _plain() -> void:
	var who: Array = Words.PASS.keys()
	var wrong := []
	for w: String in who:
		for how: String in HOW:
			if Words.PASS[w][how].size() < 2:
				wrong.append(w + " pass " + how)
			for on: String in Words.TOPICS[w]:
				if not _pair(Words.TOPICS[w][on].get(how)):
					wrong.append("%s %s %s" % [w, on, how])
		for set_: Dictionary in [Words.LEFT, Words.QUIET, Words.GREET.well, Words.GREET.ill]:
			if set_.get(w, "") == "":
				wrong.append(w + " left, quiet or greeting")
		if w == "hayward":
			continue
		var story: Dictionary = Words.THREADS[w]
		for s: Dictionary in story.steps + [story.well, story.ill]:
			for x: Dictionary in s.ex:
				if not HOW.all(func(h: String) -> bool: return _pair(x.get(h))):
					wrong.append(w + " story")
	check("everyone has a full set of words %s" % [wrong], wrong.is_empty())
	for w: String in Words.VILLAGE:
		var v: Dictionary = Words.VILLAGE[w]
		if v.before.size() < 2 or v.after.size() < 2 or not HOW.all(func(h: String) -> bool: return v[h].size() == 2 and v[h].all(_pair)):
			wrong.append(w)
	check("and so has the village %s" % [wrong], wrong.is_empty())
	var lines := []
	for set_: Array in [["hello", Words.HELLO], ["part", Words.PART], ["pass", Words.PASS], ["left", Words.LEFT], ["quiet", Words.QUIET], ["greet", Words.GREET], ["offered", Words.OFFERED],
			["hush", Words.HUSH], ["juno", Words.JUNO], ["topics", Words.TOPICS], ["threads", Words.THREADS], ["asks", Words.ASKS], ["horse", Words.HORSE], ["lads", Words.LADS],
			["satchel", Words.SATCHEL], ["jobs", Words.JOBS.values().map(func(j: Dictionary) -> String: return j.words)], ["woman", Words.WOMAN], ["village", Words.VILLAGE], ["bram", Words.BRAM], ["last", Words.LAST_OF_JUNO], ["heard", Words.HEARD], ["door", Words.DOOR], ["slow", Words.SLOWING], ["close", Words.CLOSE_WITH], ["name", Words.CLOSE_NAME]]:
		_all(set_[1], set_[0], lines)
	lines = lines.filter(func(l: Array) -> bool: return " " in l[1])
	var ugly := lines.filter(func(l: Array) -> bool: return "'" in l[1] or "\"" in l[1] or "…" in l[1] or "—" in l[1] or "  " in l[1] or l[1].right(1) not in [".", "!", "?", "’"])
	check("%d lines, all fit to print %s" % [lines.size(), ugly], lines.size() >= 450 and ugly.is_empty())
	var long := lines.filter(func(l: Array) -> bool: return l[1].length() > 175)
	check("none too long to read over a shoulder %s" % [long], long.is_empty())
	var once := {}
	var again := []
	for l: Array in lines:
		if once.has(l[1]):
			again.append(l[1])
		once[l[1]] = true
	check("nothing is written twice %s" % [again], again.is_empty())

const CASES := {
	waiting = [["work"]],
	flood = [["work"], ["log_out", {jam = 0}], ["flood", {jam = 0}]],
	running = [["work"], ["running", {jam = 0}]],
	wheel = [["work"], ["finished", {jam = 0}], ["day"], ["day"], ["log_out", {jam = 1}]],
	helped = [["work"], ["finished", {jam = 0}], ["running", {jam = 1}], ["helped", {who = "thomas"}], ["helped", {who = "bram"}]],
	days = [["work"], ["day"], ["day"], ["day"]],
	great = [["work"], ["finished", {jam = 4}]],
}

## Every person, every case, every way of talking and mixtures of them, for ten days.
func _never_stuck() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var dumb := []
	var twice := []
	var unended := []
	var said := 0
	for name_: String in CASES:
		for lying in [false, true]:
			for manner in [["kind"], ["dry"], ["rude"], HOW]:
				var tale := _tale(CASES[name_])
				var t := Talk.new()
				for day in 10:
					tale.day += 1
					for who: String in Words.PASS:
						var was := ""
						var mine := ""
						for i in 5:
							var how: String = manner[r.randi() % manner.size()]
							var s: Dictionary = t.speak(who, how, tale, {lying = lying}, float(tale.day) + 0.1 * i)
							said += 1
							if s.you == "" or s.them == "":
								dumb.append([who, name_, how])
							if s.them == was or s.you == mine:
								twice.append([who, name_, s])
							was = s.then if s.then != "" else s.them
							mine = s.you
						t.close()
				for who: String in Words.THREADS:
					if who == "bram" and name_ == "great":      # with Juno's work done he has other things to say
						continue
					if not t.ended.has(who) or (manner == ["kind"] and t.ended[who] != "well") or (manner == ["rude"] and who not in Talk.OVER and t.ended[who] != "ill"):
						unended.append([who, name_, manner, t.ended.get(who)])
	check("everyone answers every tone in every case (%d times) %s" % [said, dumb.slice(0, 3)], dumb.is_empty())
	check("nobody says a thing twice running, nor do you %s" % [twice.slice(0, 3)], twice.is_empty())
	check("every story comes to an end, by how you spoke %s" % [unended.slice(0, 5)], unended.is_empty())

func _flow() -> void:
	var tale := _tale([["work"]])
	var t := Talk.new()
	var s := []
	for how: String in ["dry", "kind", "rude", "kind"]:
		s.append(t.speak("joan", how, tale, {}, 1.2))
	check("one conversation runs from the work to her own story and to good day", s[0].them == Words.TOPICS.joan.slow.dry[1] and s[0].then == Words.THREADS.joan.steps[0].open[""]
		and s[1].them == Words.THREADS.joan.steps[0].ex[0].kind[1] and s[2].them == Words.THREADS.joan.steps[0].ex[1].rude[1] and s[3].them in Words.PASS.joan.kind)
	t.close()
	check("the next step is not told the same day", t.next_step("joan", tale, 1.9).is_empty())
	check("but is the next", t.speak("joan", "rude", tale, {}, 2.1).them == Words.THREADS.joan.steps[1].open)
	check("walk off, and she notices", t.dropped("joan", true, 2.1) == Words.LEFT.joan)
	check("and will begin again another day", t.next_step("joan", tale, 2.5).is_empty() and t.next_step("joan", tale, 3.0) == Words.THREADS.joan.steps[1])
	t.call_out("joan", tale, 3.0)
	check("she may ask you something", t.open.what == "ask")
	t.speak("joan", "kind", tale, {}, 3.0)
	check("and a kind answer is your word", t.promised.has("joan"))
	tale.day = 7
	check("broken, if days go by", t.reckon(tale) == [["joan", "broken"]] and t.call_out("joan", tale, 7.0) == Words.ASKS.joan.broken)
	t.promised.joan = 9
	tale.tell("finished", {jam = 0})
	check("kept, if the wheel turns", t.reckon(tale) == [["joan", "kept"]])
	t.promised.edgar = 9
	check("no timber lying is known in the morning", t.reckon(tale).is_empty() and t.reckon(tale, true, true) == [["edgar", "broken"]])

## Whoever wants something says it once, plainly; and that you are a woman is remarked on, once each, and not by Joan.
func _said_plainly() -> void:
	var tale := _tale([["work"], ["running", {jam = 0}]])
	var t := Talk.new()
	check("Edgar says where the second jam is, once", "in the wood" in t.job("edgar", tale) and t.job("edgar", tale) == "")
	check("nobody asks for what is not wanted yet, or is done", t.job("perry", tale) == "" and t.job("joan", tale) == "" and t.job("bram", _tale([["work"], ["running", {jam = 0}], ["helped", {who = "bram"}]])) == "")
	check("Bram asks a favour", t.call_out("bram", tale, 1.0) == Words.ASKS.bram.open)
	var s: Dictionary = t.speak("bram", "dry", tale, {}, 1.0)
	check("and says exactly what it is, and not again", s.then == Words.JOBS.way.words and t.job("bram", tale) == "")
	var heard := {}
	for day in 12:
		tale.day += 1
		if day == 1:
			tale.tell("log_out", {jam = 0, id = "x", by = "hand"})
			tale.tell("finished", {jam = 0})
		for who: String in Words.PASS:
			for i in 4:
				var d: Dictionary = t.speak(who, "dry", tale, {}, float(tale.day))
				for w: String in Words.WOMAN:
					if Words.WOMAN[w].open in [d.them, d.then]:
						heard[w] = heard.get(w, 0) + 1
			t.close()
	check("that you are a woman is said once by each who says it %s" % heard, heard.size() == Words.WOMAN.size() and heard.values().all(func(n: int) -> bool: return n == 1) and not Words.WOMAN.has("joan"))

## The village: any name will do, and nobody says a thing twice running.
func _village() -> void:
	var t := Talk.new()
	var tale := _tale([["work"]])
	var fine := true
	for who: String in Words.VILLAGE.keys() + ["child1", "child2", "goodwife"]:
		for how: String in HOW:
			var a: Dictionary = t.speak(who, how, tale)
			var b: Dictionary = t.speak(who, how, tale)
			fine = fine and a.them != b.them and a.you != b.you
		fine = fine and t.passing(who, tale) != t.passing(who, tale)
	check("the village answers every tone, twice, and differently", fine)
	check("and has something else to say once there is water", t.passing("mercy", _tale([["work"], ["running", {jam = 0}]])) in Words.VILLAGE.mercy.after and Talk.voice("child2") == "child" and Talk.voice("goodwife") == "anyone")

func _name_rules() -> void:
	var n := Name.new()
	n.word("rude", "hurt", ["joan"])
	n.deed("flood", ["joan"])
	check("those in earshot know at once, the rest do not", n.to("joan") == -1 and n.to("pike") == 0)
	n.morning()
	check("and by morning everybody does", n.to("pike") == -1)
	var w := Name.new()
	for i in 40:
		w.word("kind", "", [])
	check("a day of kind words does not make a name", w.now() < Name.WELL)
	w.word("rude", "liked", [])
	check("nor does making them laugh cost you one", is_equal_approx(w.now(), Name.A_DAY))
	var well := Name.new()
	well.works = 8.0
	well.morning()
	var all := [Days.HORSE, 3, 6, Days.HORSE * 2]
	check("a good name is a penny or two off", all.map(func(c: int) -> int: return c - well.price(c, "bram")) == [1, 1, 1, 2])
	check("a bad one is at most a penny on, and a day’s wage still pays it", all.all(func(c: int) -> bool: return n.price(c, "bram") - c in [0, 1] and (n.price(c, "bram") <= Days.WAGE or n.price(c, "bram") == c)))

## The same careless work, done by somebody kind and somebody rude, by the rules alone.
func _two_lives() -> void:
	var ends := {}
	for how: String in ["kind", "rude"]:
		var tale := Tale.new()
		var t := Talk.of(tale)
		var n := Name.of(tale)
		var pence := 15
		tale.tell("work")
		for day in 9:
			for who: String in Words.PASS:
				if who in Talk.OVER and day < 7:
					continue
				for i in 3:
					n.word(how, t.speak(who, how, tale, {}, tale.day + 0.1 * i).mark, [who])
				t.close()
			var jam: int = [-1, 0, -1, 1, -1, 2, -1, -1, 4][day]
			if day in [1, 3]:
				tale.tell("flood", {jam = jam})
				n.deed("flood", [])
			if jam >= 0:
				tale.tell("running", {jam = jam})
				tale.tell("finished", {jam = jam})
				n.deed("cleared" if day in [1, 3] else "clean", [])
			for p: Array in t.reckon(tale):
				n.deed(p[1], [p[0]])
			pence += Days.WAGE - n.price(Days.HORSE, "bram")
			tale.day += 1
			n.morning()
		var close: Array = t.closing(tale, {name = n.to("edgar"), tongue = n.words <= -2.0})
		ends[how] = {name = n.to("edgar"), price = n.price(Days.HORSE, "bram") + n.price(3, "will"), pence = pence, close = close, done = tale.has("finished", {jam = 4})}
		print("     %s: name %.1f, horse and a lad %d pence, purse %d after a horse every day" % [how, n.now(), ends[how].price, pence])
	var last := func(how: String) -> Array: return ends[how].close.map(func(l: Array) -> String: return l[1])
	check("a kind and a rude player end with different names", ends.kind.name > ends.rude.name)
	check("and prices", ends.kind.price < ends.rude.price)
	check("and last gatherings", last.call("kind") != last.call("rude") and Words.CLOSE_WITH.well.joan in last.call("kind") and Words.CLOSE_WITH.ill.joan in last.call("rude"))
	check("both can finish, neither in debt, and both have the cottage", ends.values().all(func(e: Dictionary) -> bool: return e.done and e.pence >= 0) and Talk.CLOSE.grumble_end in last.call("rude"))

## Three conversations, to be heard.
func _aloud() -> void:
	var wheel := [["work"], ["running", {jam = 0}], ["finished", {jam = 0}]]
	for c: Array in [["joan", [["work"]], 0, ["dry", "kind", "rude", "kind"]], ["perry", wheel, 1, ["kind", "dry", "rude", "kind"]], ["edgar", wheel, 1, ["rude", "dry", "dry", "dry"]]]:
		var t := Talk.new()
		var tale := _tale(c[1])
		t.step[c[0]] = c[2]
		print("\n---- ", c[0])
		for how: String in c[3]:
			var s: Dictionary = t.speak(c[0], how, tale, {}, 1.0)
			print("(%s) You: %s\n%s: %s" % [how, s.you, c[0].capitalize(), s.them] + ("\n%s: %s" % [c[0].capitalize(), s.then] if s.then != "" else ""))

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	seed(3)
	if "aloud" in OS.get_cmdline_user_args():
		_aloud()
		quit()
		return
	_plain()
	_never_stuck()
	_flow()
	_said_plainly()
	_village()
	_name_rules()
	_two_lives()
	Engine.time_scale = 4.0
	for job: String in ["scene", "over_the_hill"]:
		print("-- ", job)
		Tale.now = Tale.new()
		if job == "over_the_hill":
			Tale.now.tell("work")
			Tale.now.beyond = true
			load("res://scripts/land.gd").sheet = "res://far.json"
		var g: Node3D = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
		root.add_child(g)
		var w := Manor.Hands.new()
		w.job = Callable(self, "_" + job)
		g.add_child(w)
		await w.done
		g.queue_free()
		await process_frame
		await process_frame
	print("failures ", bad)
	quit(1 if bad else 0)

func _beside(w: Node, f: Node3D, off := Vector2(2.6, 0.3)) -> void:
	await w.stand(f.position.x + off.x, f.position.z + off.y)
	await w.face(f.position + Vector3(0, 1.3, 0))

func _words(f: Node3D) -> String:
	return f.speech.text if f.speech else ""

func _scene(w: Node) -> void:
	var m: Node3D = w.m
	var manor: Node3D = w.manor
	var talker: Node3D = m.get_node("Talker")
	var n: RefCounted = Name.of(m.tale)
	var c: Vector2 = m.land.spot("crossing")
	await w.click()
	manor.offered = true
	manor.stage = "offer"
	manor._tell(Talk.OFFER)
	await w.meet("edgar", Vector2(2.4, 1.6))
	await w.key(KEY_3)
	check("rude to Edgar’s offer: your words are in the air before you, not on the screen", talker.yours.text == Words.OFFERED.rude[0] and talker.yours.global_position.distance_to(m.cam.global_position) < 2.2)
	check("he answers, and still waits", await w.until(func() -> bool: return w.words("edgar") == Words.OFFERED.rude[1], 6.0) and manor.stage == "offer")
	await w.wait(3.0)
	await w.key(KEY_2)
	check("dry is a yes", await w.until(func() -> bool: return m.tale.has("work"), 8.0))
	await w.until(func() -> bool: return manor.lines.is_empty(), 40.0)
	manor._go_home("joan", false)
	await w.wait(16.0)
	m.pockets.pence = 40
	await w.meet("joan", Vector2(-2.4, 0.4))
	await w.key(KEY_1)
	check("the first key", talker.yours.text == Words.TOPICS.joan.slow.kind[0])
	check("she answers and goes on to something of her own", await w.until(func() -> bool: return w.words("joan") == Words.THREADS.joan.steps[0].open[""], 14.0))
	var at: Vector3 = talker.yours.global_position
	m.yaw += 0.2
	await w.wait(0.2)
	check("your words stay where you said them", talker.yours.global_position == at)
	await w.wait(5.0)
	await w.key(KEY_2)
	check("the next key takes it further", await w.until(func() -> bool: return w.words("joan") == Words.THREADS.joan.steps[0].ex[0].dry[1], 8.0))
	await w.wait(5.0)
	var p: Vector3 = manor.folk.joan.position
	await w.stand(p.x - 13.0, p.z)
	check("walk off and she has a word for it", await w.until(func() -> bool: return w.words("joan") == Words.LEFT.joan, 6.0) and talker.with == "")
	check("nothing holds you", m.mode == "" and m.player.position.distance_to(p) > 10.0)
	await w.face(m.pos + Vector3(0, 30, 1))
	var was: String = talker.yours.text
	await w.key(KEY_1)
	check("to nobody, nothing is said", talker.yours.text == was)
	# they begin
	talker.quiet = 0.0
	var bram: Node3D = m.place.bram
	manor.seen.bram = manor.talk.news_of(m.tale, manor._facts())
	manor.seen_at.bram = m.played
	await _beside(w, bram, Vector2(1.0, 2.6))
	check("Bram speaks first, if you stand by him", await w.until(func() -> bool: return _words(bram) == Words.THREADS.bram.steps[0].open, 40.0))
	check("and makes do without an answer", await w.until(func() -> bool: return _words(bram) == Words.QUIET.bram, 40.0))
	# a bad name
	n.works = -6.0
	n.morning()
	m.crew.rented = false
	var purse: int = m.pockets.pence
	m.crew.ask_lad(0)
	m.crew.ask_lad(0)
	check("a bad name is a penny on each lad", m.pockets.pence == purse - 4)
	var lad: Node3D = m.place.lads[0]
	await _beside(w, lad)
	m.shout("Come here!")
	check("they do not come at the first call", _words(lad) == Words.LADS.slow[0])
	await w.wait(1.0)
	m.shout("Come here!")
	check("but they do at the second", _words(lad) == "What is it?")
	m.shout("Stand clear!")
	check("and nobody waits to be told twice to stand clear", _words(lad) == "Clear!")
	m.hour = 19.05
	await w.wait(0.5)
	check("at sundown he goes", m.crew.lads[0].gone)
	m.hour = 9.0
	# and a good one
	n.works = 8.0
	n.morning()
	purse = m.pockets.pence
	m.crew.ask_bram()
	check("a good name is a penny off the horse, and the price is said (%s)" % _words(bram), m.pockets.pence == purse - 7 and "Sevenpence" in _words(bram))
	purse = m.pockets.pence
	talker.use("satchel", null)
	check("and off the satchel", m.pockets.satchel and m.pockets.pence == purse - 5)
	m.tale.day = 4
	m.tale.tell("day", {day = 4})
	m.tale.day = 5
	m.tale.tell("day", {day = 5})
	check("and something on the shelf (%s)" % [m.get_node("Cottage").days.shelf], "loaf" in m.get_node("Cottage").days.shelf)
	var ann: Node3D = m.get_node("Cottage").woman
	await _beside(w, ann)
	await w.key(KEY_3)
	check("Ann answers too", talker.with == "ann" and await w.until(func() -> bool: return _words(ann) != "", 6.0))

func _over_the_hill(w: Node) -> void:
	var m: Node3D = w.m
	var talker: Node3D = m.get_node("Talker")
	await w.click()
	for who: String in ["ferryman", "foreman"]:
		var f: Node3D = m.get_node("Far").get(who)
		await _beside(w, f)
		talker.quiet = 99.0
		for how in 3:
			await w.key([KEY_1, KEY_2, KEY_3][how])
			check("the %s answers %s" % [who, HOW[how]], talker.with == who and await w.until(func() -> bool: return talker.queue.is_empty() and _words(f) != "", 14.0))
