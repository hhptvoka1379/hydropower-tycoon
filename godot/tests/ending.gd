extends SceneTree
## Checks the end: the last gathering, the evening at your door, the page of names and the morning after; and Juno, whose
## last work is the great jam. By the rules first, then lived through in the real scene, once kind to Bram and once rude.
## Run: bash godot/tests/run.sh ending       read the page and hear Bram: ... -s res://tests/ending.gd -- --bare aloud

const Talk := preload("res://logic/talk.gd")
const Words := preload("res://logic/words.gd")
const Tale := preload("res://logic/tale.gd")
const Juno := preload("res://logic/juno.gd")
const Ending := preload("res://scripts/ending.gd")
const Manor := preload("res://tests/manor.gd")
var bad := 0

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1

func _day(t: RefCounted) -> void:
	t.day += 1
	t.tell("day", {day = t.day})

## Three days with Bram, in one way or another, and then the great jam.
func _known(how: String) -> RefCounted:
	var tale := Tale.new()
	tale.tell("work")
	var t := Talk.of(tale)
	for day in 4:
		if how != "":
			for i in 5:
				t.speak("bram", how, tale, {}, float(tale.day))
			t.close()
		_day(tale)
	tale.tell("finished", {jam = 2})
	return tale

func _rules() -> void:
	var tale := _known("kind")
	var t := Talk.of(tale)
	check("since the third jam she is slow, and he says so once a day", Juno.now(tale) == "slow" and t.remark("bram", tale) == Words.SLOWING[0] and t.remark("bram", tale) not in Words.SLOWING)
	_day(tale)
	tale.tell("finished", {jam = 4})
	check("the great jam is her last", Juno.done(tale) and Juno.now(tale) == "rest" and t.remark("bram", tale) in Words.BRAM.rest.lines)
	_day(tale)
	check("she waits for the last gathering as you do", Juno.now(tale) == "rest")
	tale.tell("given", {what = "cottage"})
	_day(tale)
	check("then she has her day on the grass", Juno.now(tale) == "grass")
	_day(tale)
	check("and in the morning she is gone", Juno.now(tale) == "gone")
	check("the others leave it to him to tell", t.job("joan", tale) == "")
	for how: String in ["kind", "dry", "rude", ""]:
		var life := _known(how)
		check("%s to Bram: he tells it %s" % [how if how else "a stranger", Talk.of(life).manner(life)], Talk.of(life).manner(life) == {kind = "well", dry = "plain", rude = "ill"}.get(how, "plain"))
	t.tell_juno(tale)
	check("then the others have a word for her, once each", t.job("joan", tale) == Words.HEARD.joan and t.job("joan", tale) == "")
	var dumb := []
	for state: String in ["rest", "grass", "after", "after_ill"]:
		for how: String in ["kind", "dry", "rude"]:
			if Words.BRAM[state][how].size() != 2 or Words.BRAM[state].part[how].size() < 2:
				dumb.append(state + " " + how)
	check("Bram answers every tone to the last %s" % [dumb], dumb.is_empty())
	var full := Ending.written({joan = "well", ann = "ill", ferryman = "well"}, 1)
	check("everybody stands on the page, and you last", full.size() == Words.PAGE.names.size() + 1 and full.all(func(n: Array) -> bool: return n[0] != "" and n[1] is String and n[1] != "") and full[0][1] == Words.PAGE.names[0][1].well and full[9][1] == "who has been across" and full[-1][0] == "And a neighbour")

func _aloud() -> void:
	for how: String in ["kind", "rude"]:
		var tale := _known(how)
		var t := Talk.of(tale)
		tale.tell("finished", {jam = 4})
		tale.tell("given", {what = "cottage"})
		_day(tale)
		_day(tale)
		print("\n---- Juno, told to somebody ", how)
		for l: String in t.tell_juno(tale):
			print("Bram: ", l)
		var s: Dictionary = t.speak("bram", how, tale)
		print("You: %s\nBram: %s" % [s.you, s.them])
		for l: String in Words.LAST_OF_JUNO[t.juno_told].there:
			print("(by the grass) Bram: ", l)
		var ended := {}
		for who: String in Words.THREADS:
			ended[who] = "well" if how == "kind" else "ill"
		print("\n---- the page\n", Words.PAGE.head, "\n", Words.PAGE.under)
		for n: Array in Ending.written(ended, 1 if how == "kind" else -1):
			print("  ", n[0], ", ", n[1])
		print(Words.PAGE.last)

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	seed(3)
	if "aloud" in OS.get_cmdline_user_args():
		_aloud()
		quit()
		return
	_rules()
	Engine.time_scale = 6.0
	for job: String in ["kind", "rude"]:
		print("-- ", job)
		Tale.now = _known(job)
		var g: Node3D = load(ProjectSettings.get_setting("application/run/main_scene")).instantiate()
		root.add_child(g)
		var w := Manor.Hands.new()
		w.job = Callable(self, "_live").bind(job)
		g.add_child(w)
		await w.done
		g.queue_free()
		await process_frame
		await process_frame
	print("failures ", bad)
	quit(1 if bad else 0)

func _live(w: Node, how: String) -> void:
	var m: Node3D = w.m
	var manor: Node3D = w.manor
	var talker: Node3D = m.get_node("Talker")
	var end: Node3D = talker.get_node("Ending")
	var hers: Node3D = talker.get_node("Juno")
	var guide: Node3D = m.get_node("Guide")
	var bram: Node3D = m.place.bram
	var horse: Node3D = m.place.horse
	var her_body: Mesh = horse.bones.get_child(0).mesh
	var key: int = {kind = KEY_1, rude = KEY_3}[how]
	var said := func() -> String: return bram.speech.text if bram.speech else ""
	await w.click()
	m.hour = 12.0
	m.pockets.pence = 40
	m.tale.tell("finished", {jam = 4})
	await w.wait(0.5)
	check("the great jam out, they meet", manor.stage == "meet")
	guide.go("crossing")
	check("and it is told to its end", await w.until(func() -> bool: return m.tale.has("given", {what = "cottage"}), 400.0))
	check("nothing comes of standing there", end.stage == "")
	check("it gets to evening", await w.until(func() -> bool: return m.hour > 19.2, 60.0))
	guide.go("cottage")
	if how == "rude":                  # straight to bed
		await w.wait(1.0)
		var today: int = m.tale.day
		m.ask("use", ["bed", null])
		check("going to bed does not lose you the end", end.stage == "dark" and m.tale.day == today)
	else:
		check("at your own door you say something of it", await w.until(func() -> bool: return talker.yours != null and talker.yours.text == Words.DOOR.poor, 12.0) and m.mode == "")
	await w.until(func() -> bool: return end.stage == "names", 60.0)
	check("then it goes dark, and there are the names", end.stage == "names" and end.night.color.a == 1.0 and m.mode == "end")
	var at: Vector3 = m.pos
	var day: int = m.tale.day
	await w.key(KEY_W)
	check("a key only brings the rest of them", end.stage == "names" and m.pos.distance_to(at) < 0.1 and end.t > 10.0)
	check("and the last line, by itself", await w.until(func() -> bool: return end.stage == "last" and end.last.modulate.a > 0.9, 30.0))
	check("then it is the next morning, at your bed (%.1f)" % m.hour, await w.until(func() -> bool: return m.tale.day == day + 1 and m.mode == "", 30.0) and m.hour < 6.7 and end._off() < 6.0)
	check("and you can go on", await w.until(func() -> bool: return end.stage == "over", 12.0) and end.cover == null)
	# her day
	check("Juno is on her grass, and Bram by her", horse.visible and horse.position.distance_to(Vector3(hers.GRASS.x, horse.position.y, hers.GRASS.y)) < 1.0 and bram.position.distance_to(horse.position) < 4.0)
	check("with nothing on her", horse.bones.get_parent() == horse and horse.bones.get_child(0).mesh != her_body)
	check("which is dry, and level enough", m.land.water_depth(hers.GRASS.x, hers.GRASS.y) <= 0.0 and absf(horse.position.y - bram.position.y) < 0.8)
	guide.go("bram")
	await w.wait(0.5)
	m.ask("use", ["bram", bram])
	check("she is not for hire, at any price", said.call() in Words.BRAM.grass.lines and not m.crew.rented and m.pockets.pence == 40)
	await w.wait(8.0)
	# and the next
	guide.go("cottage")
	m.get_node("Cottage").slept = true
	m.hour = 20.39
	await w.until(func() -> bool: return m.tale.day == day + 2, 8.0)
	await w.wait(0.5)
	check("the next morning she is gone", not horse.visible and "juno" not in guide.people())
	var t: Dictionary = Words.LAST_OF_JUNO["well" if how == "kind" else "ill"]
	if how == "kind":
		check("Bram is at your gate", bram.position.distance_to(m.get_node("Cottage").house.position) < 10.0)
	else:
		check("Bram is where she was, and nobody comes for you", bram.position.distance_to(horse.position) < 4.0)
	guide.go("bram")
	var heard := {}
	await w.until(func() -> bool:
		heard[said.call()] = true
		return heard.has(t.open[-1]), 60.0)
	check("he tells you, in few words (%d)" % t.open.size(), t.open.all(func(l: String) -> bool: return heard.has(l)))
	await w.wait(4.0)
	await w.key(key)
	check("and has an answer for you", await w.until(func() -> bool: return said.call() == t[how][1], 10.0))
	if how == "kind":
		check("he goes up there, and you may go too", await w.until(func() -> bool: return bram.moving(), 20.0))
		var a: Vector3 = bram.position
		await w.wait(12.0)
		check("at a walk (%.0f m)" % a.distance_to(bram.position), a.distance_to(bram.position) > 15.0 or bram.position.distance_to(horse.position) < 4.0)
		var way: Array = hers._way_there()
		check("by the road, dry all the way", way.size() > 6 and way.all(func(p: Vector2) -> bool: return m.land.water_depth(p.x, p.y) <= 0.05))
		m.arrive(Vector3(20, m.land.height(20, 20), 20), Vector3(0, 0, 200))
		check("or is there before you", await w.until(func() -> bool: return bram.position.distance_to(horse.position) < 4.0, 60.0))
		guide.go("bram")
		await w.until(func() -> bool:
			heard[said.call()] = true
			return heard.has(t.there[-1]), 60.0)
		check("and says the rest there", t.there.all(func(l: String) -> bool: return heard.has(l)))
	check("her collar hangs there", hers.shown != null)
	await w.wait(20.0)
	m.ask("use", ["bram", bram])
	check("afterwards there is no horse", said.call() in Words.BRAM["after" if how == "kind" else "after_ill"].lines and not m.crew.rented)
	m.shout("Pull!")
	check("nor anybody to call to", said.call() == Words.BRAM.pull[1])
	guide.go("joan")
	check("Joan has a word for her", await w.until(func() -> bool: return w.words("joan") == Words.HEARD.joan, 40.0))
	await w.wait(1.0)
	guide.go("cottage")
	m.hour = 19.5
	await w.wait(30.0)
	check("and the end comes only once", end.stage == "over" and m.mode == "")
