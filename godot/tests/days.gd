extends SceneTree
## Pay, the days, hay time and the cottage: the rules by themselves, then every click in the real scene.
## Run: godot --headless --path godot --fixed-fps 60 -s res://tests/days.gd -- --bare

const Days := preload("res://logic/days.gd")
var bad := 0
var m: Node3D
var c: Node3D          # the cottage part

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1

# ---- rules ----

## A whole game of days. `spend` is what goes out on a day when the purse allows it.
func _purse(length: int, spend: Array, hire_hay := true) -> Dictionary:
	var d := Days.new()
	var pence := 15
	var low := 99
	var high := 0
	var could := 0
	for day in range(1, length + 1):
		pence += d.collect(day, 6.0)
		if pence >= Days.horse_cost(day):
			could += 1
		for cost: int in spend:
			var real := Days.horse_cost(day) if cost == Days.HORSE else cost
			if pence >= real and (hire_hay or not Days.hay(day) or cost != Days.HORSE):
				pence -= real
		d.work(day)
		pence += d.collect(day, 18.0)
		pence += d.collect(day, 19.0)      # asked twice, paid once
		low = mini(low, pence)
		high = maxi(high, pence)
	return {pence = pence, low = low, high = high, could = could, paid = d.paid.size()}

func _rules() -> void:
	var d := Days.new()
	check("no work, no wage", d.owing(3, 12.0) == 0)
	d.work(1)
	check("today's is not waiting at noon", d.owing(1, 12.0) == 0)
	check("it is at evening", d.owing(1, 18.0) == Days.WAGE)
	check("and next morning", d.owing(2, 6.0) == Days.WAGE)
	check("paid once", d.collect(2, 6.0) == 8 and d.collect(2, 6.0) == 0)
	d.work(1)
	check("not again for the same day", d.owing(3, 12.0) == 0)
	var lavish := _purse(12, [8, 3, 3, 6])
	check("spend all you can and the horse is still there the second day", lavish.low >= 0 and lavish.could >= 6 and _purse(2, [8, 3, 3]).could == 2)
	var careful := _purse(10, [8])
	check("a horse every day never makes you rich (%d at most)" % careful.high, careful.high <= 24)
	check("two lads every day and never the horse, ten days: under three shillings (%d)" % _purse(10, [3, 3]).high, _purse(10, [3, 3]).high <= 36)
	check("hiring nobody at all, ten days: under eight shillings (%d)" % _purse(10, []).high, _purse(10, []).high < 96)
	check("every worked day is paid", lavish.paid == 12)
	check("hay time comes on the sixth and goes after the ninth", not Days.hay(5) and Days.hay(6) and Days.hay(9) and not Days.hay(10))
	check("Bram asks double then", Days.horse_cost(5) == 8 and Days.horse_cost(7) == 16)

	d = Days.new()
	check("no straw, no thatching", d.thatch(0) == "no straw")
	check("a load sees the job out", d.take_straw() and d.straw == 9 and not d.take_straw())
	check("straw goes on but will not stay without pegs", d.thatch(0) == "laid" and d.thatch(0) == "no pegs")
	var rods := 0
	while d.cut_hazel():
		rods += 1
	check("three rods of hazel peg it all (%d)" % rods, rods == 3)
	var clicks := 1
	for h in Days.HOLES:
		while not d.patched(h):
			d.thatch(h)
			clicks += 1
	check("the roof can be finished (%d clicks)" % clicks, d.whole() and clicks == 18 and d.straw == 0 and d.pegs == 0)

	d = Days.new()
	d.promise("cheese")
	d.promise("cheese")
	check("meal once the wheel turns, and gifts once", d.morning(3, false) == ["cheese"] and d.morning(4, true) == ["meal"] and d.morning(5, true).is_empty() and d.morning(7, true) == ["meal"])

# ---- in the scene ----

func frames(n: int) -> void:
	for i in n:
		await physics_frame
		await process_frame

func aim(p: Vector3) -> void:
	for i in 2:
		var d: Vector3 = p - m.cam.global_position
		m.yaw = atan2(-d.x, -d.z)
		m.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await frames(2)

func click(p: Vector3, kind: String) -> bool:
	await aim(p)
	if m.target_kind != kind:
		print("     looked for %s, saw '%s'" % [kind, m.target_kind])
		return false
	m.act()
	await frames(2)
	while m.stroke.on():         # a click while one lasts does nothing
		await frames(1)
	return true

func stand(x: float, z: float) -> void:
	m.pos = Vector3(x, m.land.height(x, z) + 0.05, z)
	await frames(20)

func at_house(x: float, z: float) -> void:
	var w: Vector3 = c.house.to_global(Vector3(x, 0, z))
	await stand(w.x, w.z)

func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)

func _walk_to(x: float, z: float, seconds: float) -> void:
	var w: Vector3 = c.house.to_global(Vector3(x, 0, z))
	key(KEY_W, true)
	for i in int(seconds * 60):
		var d := Vector2(w.x - m.pos.x, w.z - m.pos.z)
		if d.length() < 0.3:
			break
		m.yaw = atan2(-d.x, -d.y)
		await physics_frame
	key(KEY_W, false)
	await frames(10)

func have(t: String) -> void:
	while m.hands.current() != t:
		m.hands.next_tool()
	await frames(2)

func _scene() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await frames(10)
	c = m.get_node("Cottage")
	m.swap("")
	var days: RefCounted = c.days

	await stand(c.RICK.x - 2.2, c.RICK.y - 0.4)
	check("you take straw at the village rick", await click(Vector3(c.RICK.x, m.land.height(c.RICK.x, c.RICK.y) + 0.45, c.RICK.y), "straw") and days.straw == 9 and c.bundles.visible)
	await at_house(-7.0, -3.0)
	check("and set it down by your wall", not c.bundles.visible and c.pile.get_child_count() == 9)
	await have("billhook")
	await at_house(-7.3, 5.2)
	for i in 3:
		await click(c.stool.global_position + Vector3(0, 1.1, 0), "hazel")
	check("three rods of hazel with the billhook", days.pegs == 9)

	for h in 3:
		var s: float = c.HOLE[h][0]
		var mid: Vector3 = c.house.to_global(c._mid(h))
		var z: float = c._mid(h).z
		await at_house(s * 6.2, z + 0.3)
		var low: Vector3 = c.house.to_global(c.roof_at(s, 3.7, c.HOLE[h][1] + 0.75, true))
		check("hole %d is there to click from the ground" % h, await click(low, "hole"))
		if c.climbing.is_empty():      # that only brought the ladder; the next takes you up it
			await click(low, "hole")
		await frames(100)
		check("up the ladder", c.up and m.pos.y > c.house.position.y + 0.9)
		for i in 6:
			if not await click(mid, "hole"):
				break
		check("hole %d thatched from the ladder" % h, days.patched(h) and c.targets[h].collision_layer == 0)
		if h == 1:
			await aim(c.ladder.to_global(Vector3(0.85, 1.85, 0)))
			if m.target_kind == "ladder":
				m.act()
			await frames(100)
			check("and down it again", not c.up and m.pos.y < c.house.position.y + 0.6)
	check("the roof is whole and the tale knows", days.whole() and m.tale.has("given", {what = "roof"}))

	m.hour = 12.0
	await at_house(-5.0, 2.65)
	await _walk_to(-1.0, 2.6, 4.0)
	await _walk_to(0.2, 2.0, 2.0)
	var inside: Vector3 = c.house.to_local(m.pos)
	check("you can walk in at your door", absf(inside.x) < 2.3 and absf(inside.z) < 3.5)
	check("the bed will not have you at noon", await click(c.house.to_global(Vector3(1.85, 0.36, 1.8)), "bed") and m.tale.day == 1 and m.hour < 13.0)
	check("you light the hearth", await click(c.house.to_global(Vector3(0, 0.4, 3.2)), "hearth") and c.fire.emitting)
	days.work(1)
	m.hour = 18.5
	await frames(3)
	check("at evening your wage lies on the sill", c.sill_shown == 8 and c.sill_body.collision_layer == 16)
	var had: int = m.pockets.pence
	await click(c.house.to_global(Vector3(1.85, 0.36, 1.8)), "bed")
	await frames(5)
	check("your bed brings morning", m.tale.day == 2 and m.hour < 5.3 and not c.fire.emitting)
	await at_house(-4.4, -2.35)
	check("you take it off the sill", await click(c.sill.to_global(Vector3(-0.05, 0.04, 0)), "coins") and m.pockets.pence == had + 8 and m.tale.has("paid", {pence = 8}))
	await frames(3)
	check("once", c.sill_body.collision_layer == 0)

	days.work(2)
	m.tale.tell("finished", {jam = 0})
	m.hour = 20.39
	await frames(60)
	check("out all night, you start late", m.tale.day == 3 and m.hour >= Days.LATE and m.hour < 7.2)
	check("and there is a cheese on your shelf", "cheese" in days.shelf and c.stocked == days.shelf.size() and m.tale.has("given", {what = "cheese"}))
	m.tale.tell("met", {who = "edgar"})
	await frames(3)
	check("Edgar pays you when you meet him", m.pockets.pence == had + 16)

	m.tale.day = 5
	await frames(3)
	check("the day before hay, a scythe is out", c.leaning != null)
	m.tale.day = 6
	await frames(120)
	var lad: Node3D = m.place.lads[0]
	check("at hay time they are in the meadow", c.mowing.size() == 3 and not lad.wade and c.meadow[0].multimesh.visible_instance_count > 30)
	m.shout("To work!")
	await frames(10)
	check("and no shout brings them", not lad.wade and lad.goal.distance_to(Vector3(c.mowing[lad].at.x, 0, c.mowing[lad].at.y)) < 4.5)
	check("they put their rods by", not lad.rod.visible)
	await stand(lad.position.x + 1.8, lad.position.z + 1.8)
	m.pockets.pence = 20
	lad.speed = 0.0
	await click(lad.position + Vector3(0, 0.9, 0), "lad")
	check("a lad says no", not m.crew.lads[0].paid and m.pockets.pence == 20)
	var h: Node3D = m.place.horse
	await stand(h.position.x - 2.6, h.position.z - 1.0)
	await have("rod")
	check("Bram asks sixteen pence", await click(h.position + Vector3(0, 1.1, 0), "horse") and m.crew.rented and m.pockets.pence == 4)
	m.tale.day = 10
	await frames(5)
	check("after it the lads come back", c.mowing.is_empty() and lad.wade and lad.rod.visible)

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	seed(7)
	_rules()
	await _scene()
	quit(bad)
