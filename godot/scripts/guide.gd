extends Node3D
## Where everything is, and getting you there: \go, \next and the numbers on the map all come through here.
## Also what tells you where to go without a word: the jobs written on the map, and the pole with a red rag.

const Jobs := preload("res://logic/jobs.gd")
const Commands := preload("res://logic/commands.gd")

const ROOM := 0.34           # how much of you there is, from side to side
const ALSO := {"home": "cottage", "house": "cottage", "bridge": "mill bridge", "horse": "juno", "steward": "edgar", "miller": "joan", "tomas": "thomas",
	"shop": "stall", "well": "village well", "spade": "grips", "channels": "grips", "ricks": "straw", "ford": "ford", "bed": "bed"}

var m: Node3D
var land: Node3D
var tale: RefCounted
var pole: Node3D
var stick: MeshInstance3D
var rag: MeshInstance3D
var tall := 7.0
var foot := Vector3.INF      # where it stands
var stood := Vector3.INF
var look := 0.0

func _ready() -> void:
	land = m.land
	tale = m.tale
	_make_pole()
	_finish_going.call_deferred()

# ---- where things are ----

## name -> [where, how far off to stand, the place you would best stand, or INF, how high to look, may be under a roof]
func places() -> Dictionary:
	var out := {}
	var put := func(name_: String, at: Vector2, off := 3.0, want := Vector2.INF, look := 1.0, inside := false) -> void:
		out[name_] = [at, off, want, look, inside]
	var sites: Array = m.place.sites
	for i in sites.size():
		var s: Node3D = sites[i]
		var bank: float = float(land.layout.stream.bank_half) + 1.0
		var side := signf(s.pile_at.x - s.at.x)
		put.call("great jam" if tale.beyond else "jam %d" % (i + 1), s.at, bank, Vector2(land.cx(s.at.y + 5.0) + side * bank, s.at.y + 5.0), 0.0)
	put.call("crossing", land.spot("crossing"), 4.0, land.spot("crossing") + Vector2(4.6, 0.6))
	put.call("village", land.spot("village"), 3.0)
	put.call("church", land.spot("church"), 14.0, Vector2.INF, 3.0)
	put.call("gate", land.spot("gate"), 3.0, land.spot("gate") - _way_out() * 3.0)
	put.call("lookout", land.spot("lookout"), 2.0)
	put.call("start", land.spot("start"), 0.0, land.spot("start"))
	put.call("oak", land.spot("oak"), 5.0, Vector2.INF, 2.0)
	put.call("spring", land.spot("spring"), 3.5, Vector2.INF, 0.0)
	put.call("sheepfold", land.spot("sheepfold"), 7.0)
	put.call("barn", land.spot("barn"), 9.0, Vector2.INF, 1.5)
	put.call("village well", land.spot("well"), 2.2)
	if tale.beyond:
		put.call("ferry", land.spot("ford"), 15.0, Vector2(-17.0, 44.0), 0.0)
		put.call("timber yard", land.spot("cottage"), 7.0)
		return out
	put.call("ford", land.spot("ford"), 10.0, Vector2.INF, 0.0)
	put.call("mill bridge", land.spot("bridge"), 10.0, Vector2.INF, 0.0)
	put.call("mill", land.spot("mill"), 8.0, land.spot("mill") + Vector2(-9.0, -3.0), 1.5)
	put.call("stall", land.spot("stall"), 2.8, land.spot("stall") + Vector2(-2.8, 0.0))
	put.call("wood", Vector2(8, -122), 4.0, Vector2(10.5, -115.0))
	if m.has_node("Channels"):
		var g: Vector2 = m.get_node("Channels").GATE
		put.call("grips", g, 2.4)
	var c := m.get_node_or_null("Cottage")
	if c and c.house:
		var h := func(x: float, z: float) -> Vector2:
			var p: Vector3 = c.house.to_global(Vector3(x, 0, z))
			return Vector2(p.x, p.z)
		put.call("cottage", h.call(-2.7, 0.4), 4.5, h.call(-7.4, 0.2), 1.7)
		put.call("bed", h.call(1.85, 2.1), 2.0, h.call(-0.2, 1.3), 0.3, true)
		put.call("sill", h.call(-2.75, -2.35), 2.0, h.call(-4.9, -2.3), 1.2)
		put.call("hazel", h.call(-5.8, 5.2), 2.2, h.call(-7.6, 4.2), 1.0)
		put.call("straw", c.RICK, 2.6, Vector2.INF, 0.5)
	return out

func _way_out() -> Vector2:
	var w: Array = land.layout.get("gate_way", [23, -6])
	return Vector2(w[0], w[1]).normalized()

## Everybody there is to find in this valley.
func people() -> Dictionary:
	var out := {}
	var talker := m.get_node_or_null("Talker")
	if talker:
		out = talker._people()
	var others := m.get_node_or_null("Villagers")
	if others:
		out.merge(others.folk)
	if m.place.horse.visible:
		out.juno = m.place.horse
	for who: String in out.keys():
		if not out[who].visible or absf(out[who].position.x) > 2000.0:
			out.erase(who)
	return out

const HERE := ["jam 1", "jam 2", "jam 3", "jam 4", "mill", "cottage", "stall", "wood", "grips", "straw", "lookout", "mill bridge", "sill", "hazel", "bed", "start"]
const THERE := ["great jam", "ferry", "timber yard"]

## All that \go knows, on this side of the hill and the other.
func known() -> Array:
	var out := places().keys()
	out.append_array(people().keys())
	for n: String in (HERE if tale.beyond else THERE):
		if n not in out:
			out.append(n)
	return out.filter(func(n: String) -> bool: return n not in ["sill", "hazel", "start"])

# ---- getting there ----

## Puts you beside a place or a person. Says where you are, or that there is no such place.
func go(said: String) -> String:
	var name_ := Commands.plain(said)
	if name_ == "":
		return "Go where? \\go mill, \\go joan, \\go jam 2."
	if name_.is_valid_int():                    # a number by itself is the job's
		for j in Jobs.numbered(tale, m.hour):
			if j.n == name_.to_int():
				_choose(j)
				return to_job(j, false)
	name_ = name_.trim_prefix("to ").trim_prefix("the ")
	var all := known() + ["sill", "hazel", "start"]
	var got := Commands.matches(name_, all)
	if ALSO.has(name_) and ALSO[name_] in all:
		got = [ALSO[name_]]
	elif name_ == "jam" and not tale.beyond:
		got = ["jam %d" % (m.place.here + 1)]
	if got.is_empty():
		for word: String in ALSO:
			if word.begins_with(name_) and ALSO[word] in all:
				got = [ALSO[word]]
	if got.is_empty():
		return "There’s no “%s” hereabouts. \\go %s, was it?" % [said.strip_edges(), Commands.nearest(name_, all)]
	return _go(got[0])

func _go(name_: String) -> String:
	var folk := people()
	if folk.has(name_):
		var f: Node3D = folk[name_]
		var at := Vector2(f.position.x, f.position.z)
		var before := at - Vector2(sin(f.facing), cos(f.facing)) * 2.2      # in front of them
		if not stand(at, 2.2, before, 1.3):
			return "You can’t get near %s just now." % name_.capitalize()
		return "Beside %s." % name_.capitalize()
	var all := places()
	if not all.has(name_):
		return _over(name_)
	if not stand.callv(all[name_]):
		return "There’s nowhere to stand there."
	return _said(name_)

func _said(name_: String) -> String:
	if name_.begins_with("jam "):
		return "By the %s jam." % Jobs.NTH[int(name_) - 1]
	return {"bed": "Home. That’s your bed.", "sill": "Home, by the window.", "hazel": "Home, by the hazel.", "straw": "By the ricks, where Ann has the straw.",
		"grips": "By Thomas’s channels.", "wood": "Where Bram’s old way goes into the wood."}.get(name_, "By the %s." % name_)

## The other valley: up comes the map, as it does in the lane, and the rest of the way when that world is there.
func _over(name_: String) -> String:
	var far := m.get_node_or_null("Far")
	if far == null:
		return "That’s over the hill."
	if not far.going:
		tale.kept.go = name_
		if not far.opened:
			far._open()
		if far.bake == null:
			far.bake = Thread.new()
			far.bake.start(far._ahead.bind(far.HOME if far.far else far.FAR))
		PhysicsServer3D.set_active(false)      # making a valley takes every hand there is, and the physics engine cannot bear to wait for one
		far.going = true
	return "Over the hill."

func _finish_going() -> void:
	PhysicsServer3D.set_active(true)
	if tale.kept.has("go"):
		var name_: String = tale.kept.go
		tale.kept.erase("go")
		await get_tree().physics_frame          # until then nothing here is solid
		await get_tree().physics_frame
		go(name_)
		m.swap("")

## To a job's place. On foot is how the day sees it, unless you typed it.
func to_job(j: Dictionary, on_foot := true) -> String:
	var from := Vector2(m.pos.x, m.pos.z)
	if j.beyond != tale.beyond:
		return _over(j.place)
	var said := _go(j.place)
	if j.id.begins_with("jam") and tale.has("running", {jam = int(j.id)}):      # by the nearest that is still in the water
		var wet := in_the_water(_site(j))
		if not wet.is_empty():
			stand(Vector2(wet[0].global_position.x, wet[0].global_position.z), 4.0, Vector2.INF, 0.0)
	if on_foot:
		var far := from.distance_to(Vector2(m.pos.x, m.pos.z)) * 1.25      # no way there is straight
		if far > 12.0:
			m.hour = maxf(m.hour, minf(20.2, m.hour + minf(1.0, far / 3.2 / m.HOUR)))
	return said

## Stand somewhere dry and open near `at`, as near as can be to `want` (or `off` away, on a path if there is one), and
## look at it. False if there is no such place.
func stand(at: Vector2, off: float, want := Vector2.INF, look := 1.0, inside := false) -> bool:
	var may := []
	var given := want != Vector2.INF
	for ring in 22:
		var r := ring * 0.6 if given else maxf(1.4, off - 1.2) + ring * 0.6
		for k in (1 if r == 0.0 else 20):
			var p := (want if given else at) + Vector2.from_angle(k * TAU / 20.0 + ring * 0.13) * r
			if p.distance_to(at) < minf(1.4, off):
				continue
			may.append([r if given else absf(r - off) + (0.0 if land.on_path(p.x, p.y) else 2.5), p])
	may.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	var blind := Vector2.INF
	for c: Array in may:
		if not fit(c[1], inside):
			continue
		if _sees(c[1], at, look):
			_put(c[1], at, look)
			return true
		if blind == Vector2.INF:
			blind = c[1]
	if blind == Vector2.INF:
		return false
	_put(blind, at, look)
	return true

## Dry, not steep, open to the sky, and with room for you.
func fit(p: Vector2, inside := false) -> bool:
	var y: float = land.height(p.x, p.y)
	if land.water_level(p.x, p.y) > y - 0.05:
		return false
	var top := y
	for d: Vector2 in [Vector2(0.4, 0), Vector2(-0.4, 0), Vector2(0, 0.4), Vector2(0, -0.4)]:
		var h: float = land.height(p.x + d.x, p.y + d.y)
		if absf(h - y) > 0.4:
			return false
		top = maxf(top, h)
	var edge: Rect2 = land.edge.grow(-2.0)
	if not edge.has_point(p):
		return false
	var space: PhysicsDirectSpaceState3D = m.get_world_3d().direct_space_state
	var q := PhysicsShapeQueryParameters3D.new()
	var s := CapsuleShape3D.new()
	s.radius = ROOM
	s.height = 1.5
	q.shape = s
	q.transform = Transform3D(Basis(), Vector3(p.x, top + 0.22 + 0.75, p.y))
	q.collision_mask = 1 | 2 | 4
	q.exclude = [m.player.get_rid()]
	if not space.intersect_shape(q, 1).is_empty():
		return false
	if inside:
		return true
	var up := PhysicsRayQueryParameters3D.create(Vector3(p.x, top + 0.5, p.y), Vector3(p.x, top + 30.0, p.y), 1 | 2 | 4)
	return space.intersect_ray(up).is_empty()

func _sees(p: Vector2, at: Vector2, look: float) -> bool:
	var from := Vector3(p.x, land.height(p.x, p.y) + 1.6, p.y)
	var to := Vector3(at.x, land.height(at.x, at.y) + maxf(look, 0.6), at.y)
	var hit: Dictionary = m.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))
	return hit.is_empty() or hit.position.distance_to(to) < maxf(1.5, from.distance_to(to) * 0.5)

func _put(p: Vector2, at: Vector2, look: float) -> void:
	m.arrive(Vector3(p.x, land.height(p.x, p.y) + 0.05, p.y), Vector3(at.x, land.height(at.x, at.y) + look, at.y))

## The nearest place there is a name for, and how far.
func where() -> String:
	var me := Vector2(m.pos.x, m.pos.z)
	var best := ""
	var near := INF
	var all := places()
	for n: String in all:
		var d: float = all[n][0].distance_to(me)
		if d < near and n != "start":
			near = d
			best = n
	var off := me - (all[best][0] as Vector2)
	var way: String = ["east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east"][posmod(roundi(off.angle() / (PI * 0.25)), 8)]
	var said := _said(best).trim_suffix(".") if near < 15.0 else "%d paces %s of the %s" % [roundi(near / 0.75), way, best if not best.begins_with("jam ") else Jobs.NTH[int(best) - 1] + " jam"]
	return "%s. Day %d, gone %d o’clock. (%d, %d)" % [said, tale.day, (int(m.hour) - 1) % 12 + 1, roundi(me.x), roundi(me.y)]

# ---- the jobs ----

func jobs() -> Array[Dictionary]:
	var out := Jobs.numbered(tale, m.hour)
	var mine: String = chosen().get("id", "")
	for j in out:
		_fit_to_now(j)
		j.mine = j.id == mine
		j.at = at(j)
	return out

## The one you pressed or typed, until it is done; else the next. What you carry comes before either.
func chosen() -> Dictionary:
	var next_ := Jobs.next(tale, m.hour)
	var want: String = tale.kept.get("chosen", "")
	var first: bool = next_.get("id", "") in ["work", "meet"] or (next_.get("id", "") == "bed" and tale.kept.get("chose", 0.0) < tale.day + 0.75) or Jobs.roofing(tale.kept.get("days"))
	if want != "" and not first:
		for j in Jobs.all(tale, m.hour):
			if j.id == want and not j.done:
				return _fit_to_now(j)
	return _fit_to_now(next_) if not next_.is_empty() else next_

func _choose(j: Dictionary) -> void:
	tale.kept.chosen = j.id
	tale.kept.chose = tale.day + m.hour / 24.0      # dusk calls you home from anything you took up before it

const LEFT := ["One log", "Two logs", "Three logs", "Four logs"]

## When there are only a few left in the water, says how many.
func _fit_to_now(j: Dictionary) -> Dictionary:
	if j.id.begins_with("jam") and not j.done and j.beyond == tale.beyond and tale.has("running", {jam = int(j.id)}):
		var n := in_the_water(_site(j)).size()
		if n > 0 and n <= LEFT.size():
			j.how = "%s left in the water. The red rag stands by the nearest." % LEFT[n - 1]
	return j

func _site(j: Dictionary) -> Node3D:
	return m.place.sites[0 if tale.beyond else mini(int(j.id), m.place.sites.size() - 1)]

## What came out of this jam and still lies in the stream, the nearest first.
func in_the_water(s: Node3D) -> Array:
	var out: Array = m.drift.loose.filter(func(b: RigidBody3D) -> bool:
		return m.drift.in_stream(b, m.RUNNING) and b.get_meta("parts").any(func(p: Dictionary) -> bool: return m.place.site_of(p.id) == s))
	out.sort_custom(func(a: RigidBody3D, b: RigidBody3D) -> bool: return a.global_position.distance_squared_to(m.pos) < b.global_position.distance_squared_to(m.pos))
	return out

## Where a job is, on this side of the hill. The other side's lie by the gate.
func at(j: Dictionary) -> Vector2:
	if j.beyond != tale.beyond:
		return land.spot("gate")
	if j.id.begins_with("jam"):
		var s := _site(j)
		if tale.has("running", {jam = int(j.id)}):
			var wet := in_the_water(s)
			if not wet.is_empty():
				return Vector2(wet[0].global_position.x, wet[0].global_position.z)
		return s.at + (Vector2(s.pile_at.x, s.pile_at.z) - s.at).normalized() * (float(land.layout.stream.bank_half) + 1.5)
	var all := places()
	if all.has(j.place):
		var p: Array = all[j.place]
		return all.cottage[2] if j.place == "bed" else p[0]
	var folk := people()
	if folk.has(j.place):
		return Vector2(folk[j.place].position.x, folk[j.place].position.z)
	return land.spot("crossing")

## A number pressed while you hold the map: that is the job now, and there you are.
func press(n: int) -> void:
	for j in jobs():
		if j.n == n and not j.done:
			_choose(j)
			m.swap("")
			to_job(j)
			return
	m.sounds.hand("paper")

# ---- the pole ----

const SIGHT := 330.0
const REACH := 52.0          # the tallest it ever stands

func _make_pole() -> void:
	pole = Node3D.new()
	pole.visible = false
	add_child(pole)
	stick = MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.7
	c.bottom_radius = 1.0
	c.height = 1.0
	c.radial_segments = 8
	c.rings = 6
	stick.mesh = c
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color(0.46, 0.38, 0.28)
	bark.roughness = 1.0
	stick.material_override = bark
	pole.add_child(stick)
	rag = MeshInstance3D.new()
	var q := PlaneMesh.new()
	q.orientation = PlaneMesh.FACE_Z
	q.size = Vector2(1.0, 0.62)
	q.center_offset = Vector3(0.5, 0, 0)
	q.subdivide_width = 14
	q.subdivide_depth = 6
	rag.mesh = q
	rag.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var red := ShaderMaterial.new()
	red.shader = Shader.new()
	red.shader.code = """shader_type spatial;
render_mode cull_disabled, fog_disabled, specular_disabled;
varying float along;
void vertex() {
	along = VERTEX.x;
	float t = TIME * 5.0;
	float w = VERTEX.x * VERTEX.x;
	VERTEX.z += w * 0.22 * sin(t - VERTEX.x * 7.0 + VERTEX.y * 1.5);
	VERTEX.y += -w * 0.22 + w * 0.05 * sin(t * 0.7 + VERTEX.x * 4.0);
	NORMAL = normalize(vec3(-0.9 * VERTEX.x * cos(t - VERTEX.x * 7.0), 0.0, 1.0));
}
void fragment() {
	// torn along the end
	if (along > 0.90 + 0.07 * sin(UV.y * 31.0) + 0.05 * sin(UV.y * 73.0)) discard;
	ALBEDO = vec3(0.68, 0.035, 0.02) * (0.86 + 0.14 * sin(UV.y * 140.0) * sin(UV.x * 160.0));
	EMISSION = vec3(0.30, 0.012, 0.008);
	ROUGHNESS = 1.0;
}"""
	rag.material_override = red
	pole.add_child(rag)

## How high it must stand to be seen from here over whatever lies between: the ground, and trees on it.
func _clear_of(p: Vector3) -> float:
	var eye: Vector3 = m.cam.global_position
	var d := Vector2(p.x - eye.x, p.z - eye.z)
	var far := d.length()
	var need := 6.0
	for i in range(1, 12):
		var u := i / 12.0
		var x := eye.x + d.x * u
		var z := eye.z + d.y * u
		var over: float = land.height(x, z) + clampf(far * u * 0.25, 0.0, 15.0)
		need = maxf(need, eye.y + (over - eye.y) / u - p.y)
	return clampf(need, 6.0, REACH)

func _process(dt: float) -> void:
	look -= dt
	if look <= 0.0:
		look = 0.4
		var j := chosen()
		m.paper.jobs(jobs())
		foot = Vector3.INF
		if not j.is_empty():
			var p := at(j)
			if not j.id.begins_with("jam"):
				p += Vector2(0.9, 0.7)      # beside whoever or whatever it is
			foot = Vector3(p.x, land.height(p.x, p.y), p.y)
	pole.visible = foot != Vector3.INF
	if not pole.visible:
		return
	var eye: Vector3 = m.cam.global_position
	var far := eye.distance_to(foot)
	var want := maxf(_clear_of(foot), 6.0 + far * 0.05)
	tall = want if stood.distance_to(foot) > 30.0 else lerpf(tall, want, 1.0 - exp(-dt * 1.2))
	stood = foot
	var k := minf(1.0, SIGHT / maxf(far, 1.0))      # beyond what the eye is given to see it stands nearer and as much smaller
	pole.position = eye + (foot - eye) * k
	pole.scale = Vector3.ONE * k
	var fat := maxf(0.026, far * 0.0012)
	stick.scale = Vector3(fat, tall, fat)
	stick.position.y = tall * 0.5
	var big := clampf(far * 0.05, 1.1, 34.0)
	rag.scale = Vector3.ONE * big
	rag.position.y = tall - big * 0.36
	rag.rotation.y = atan2(eye.x - foot.x, eye.z - foot.z) + 0.35 * sin(m.played * 0.4)      # it always flies across your view

func list() -> String:
	var out := PackedStringArray()
	for j in jobs():
		out.append("%d   %s. %s" % [j.n, j.what, "Done." if j.done else j.how])
	return "\n".join(out) if out else "Nothing at all. Sit on a wall."

func next() -> String:
	var j := chosen()
	if j.is_empty():
		return "Nothing left to do. Sit on a wall."
	to_job(j, false)
	return j.what + ". " + j.how

# ---- a jam done at a word ----

## As though you had worked it: the timber is on its pile, the stream runs, and the rest follows from that by itself.
func clear() -> String:
	var s: Node3D = m.place.site
	if s.done:
		return "That one’s clear already."
	if m.held:
		m._let_go()
	if m.crew.tied:
		m.crew._untie()
	var n: int = m._number(s.i)
	s.dress()
	m._drop_sight()
	var out: Array = s.jam.logs.map(func(p: Dictionary) -> String: return p.id)
	for p: Dictionary in s.jam.logs.duplicate():
		m.how[p.id] = "hand"
		if s.timber.has(p.id):
			s.lay_up(s._wash(p.id, [p.a, p.b, p.r]))
	for id: String in s.brush:
		for c: Node3D in s.brush[id]:
			c.queue_free()
	s.brush.clear()
	s.jam.logs.clear()
	s.jam._low = NAN
	s.jam.level = minf(s.jam.level, s.jam.brim())
	for b: RigidBody3D in m.drift.loose.duplicate():
		if b.get_meta("parts").any(func(p: Dictionary) -> bool: return m.place.site_of(p.id) == s) and m.drift.in_stream(b, m.RUNNING):
			for p: Dictionary in b.get_meta("parts"):
				m.how[p.id] = "hand"
			s.lay_up(b)
	m._mark("first")
	for id: String in out:
		tale.tell("log_out", {id = id, jam = n, by = "hand"})
	return "Done, and stacked. Don’t tell the others how."
