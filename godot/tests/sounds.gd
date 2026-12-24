extends SceneTree
## Every sound file loads, has its line in the credits and does not clip; the bell hangs in the church tower, its strokes
## ring into each other, and it is faint far off. bash godot/tests/run.sh sounds

const DIR := "res://audio/"
var bad := 0

func check(what: String, ok: bool) -> void:
	print(("ok   " if ok else "FAIL ") + what)
	bad += 0 if ok else 1

func _initialize() -> void:
	_go.call_deferred()

## The highest peak in a stream, 0 to 1.
func _peak(s: AudioStream) -> float:
	var p := s.instantiate_playback()
	p.start(0.0)
	var top := 0.0
	for i in int(ceilf(s.get_length() * AudioServer.get_mix_rate() / 4096.0)):
		for v: Vector2 in p.mix_audio(1.0, 4096):
			top = maxf(top, maxf(absf(v.x), absf(v.y)))
	return top

## How loud a player is from some way off, in decibels, as Godot reckons it.
func _far(a: AudioStreamPlayer3D, off: float) -> float:
	return minf(a.volume_db - 20.0 * log(off / a.unit_size) / log(10.0), a.max_db)

func _files() -> void:
	var credits := FileAccess.get_file_as_string(DIR + "CREDITS.md")
	var bytes := 0
	for f in DirAccess.get_files_at(DIR):
		if f.get_extension() not in ["wav", "ogg"]:
			continue
		bytes += FileAccess.get_file_as_bytes(DIR + f).size()
		var s := load(DIR + f) as AudioStream
		var top := _peak(s) if s else 0.0
		var line := ""
		for l in credits.split("\n"):
			if l.begins_with("| %s |" % f):
				line = l
		var free := line.contains("https://") and (line.contains("Public Domain") or line.contains("CC0") or line.contains("CC BY"))
		check("%s: %.1f s, peak %.2f, credited" % [f, s.get_length() if s else 0.0, top], s != null and s.get_length() > 0.04 and top > 0.05 and top < 0.999 and free and not line.contains("ND") and not line.contains("SA"))
	check("all of it together is %.1f MB" % (bytes / 1048576.0), bytes < 15 * 1048576)

## Sounds put together in code, not recorded.
func _made() -> void:
	var found := []
	for dir in ["res://", "res://scripts/", "res://logic/"]:
		for f in DirAccess.get_files_at(dir):
			if f.get_extension() == "gd":
				var code := FileAccess.get_file_as_string(dir + f)
				for word in ["AudioStreamWAV.new", "AudioStreamGenerator", "AudioStreamSynchronized", "AudioEffectCapture"]:
					if code.contains(word):
						found.append(f)
	check("no sound is made by a program %s" % [found], found.is_empty())
	check("nothing makes sound files", not FileAccess.file_exists("res://tools/make_audio.py"))

var got: Array[String] = []

## Do it, and say what was heard.
func _hear(what: String, want: String, deed: Callable) -> void:
	got.clear()
	deed.call()
	check("%s sounds of %s: %s" % [what, want, got], want in got)

func _log(m: Node3D, id: String, at: Vector3, r := 0.15) -> RigidBody3D:
	var n := Node3D.new()
	m.add_child(n)
	n.transform = Transform3D(Basis(Vector3.BACK, PI / 2), at)
	return m.drift.add([[id, n, at - Vector3(1, 0, 0), at + Vector3(1, 0, 0), r]])

## Each deed sets off its own sound, and nothing but the two that are cloth still goes by the old names.
func _deeds(m: Node3D) -> void:
	for f in DirAccess.get_files_at("res://scripts/"):
		if f.get_extension() == "gd" and f not in ["sounds.gd", "main.gd"]:      # main.gd: until the strokes of the tools have theirs
			var code := FileAccess.get_file_as_string("res://scripts/" + f)
			check("%s leaves the old knock and step alone" % f, not code.contains("sound.knock") and not code.contains("sound.step")) if code.contains("sound") else null
	m.sounds.heard.connect(func(s: String) -> void: got.append(s))
	var part: Node = m.get_node("Channels")
	_hear("the spade", "spade", func() -> void: part._dig(part.rules.frontier()[0], m.pos))
	var wood: Node = m.get_node("Thicket")
	_hear("the billhook", "chop", func() -> void: wood._cut(wood.clumps.keys()[0], m.pos))
	_hear("a footstep", m.sounds._underfoot(m.player.position), func() -> void: m.sounds.tread())
	m.sounds._process(0.02)
	_hear("a penny", "coin", func() -> void:
		m.pockets.pence += 1
		m.sounds._process(0.02))
	var open := Vector3.INF          # two metres over bare ground, by you
	for i in 24:
		var p: Vector3 = m.player.position + Vector3(sin(i * 0.8), 0, cos(i * 0.8)) * (2.0 + i * 0.15)
		p.y = m.land.height(p.x, p.z) + 2.0
		var under: Dictionary = m.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 3.0))
		if under and absf(under.position.y - p.y + 2.0) < 0.15 and m.land.water_depth(p.x, p.z) == 0.0:
			open = p
			break
	await _falls(m, open, "thud")
	var deep := Vector3.ZERO
	for i in 120:
		var z: float = m.player.position.z - 30.0 + i * 0.5
		var x: float = m.land.cx(z)
		var jammed: bool = m.place.sites.any(func(s: Node3D) -> bool: return s.at.distance_to(Vector2(x, z)) < 9.0)
		if not jammed and m.land.water_depth(x, z) > deep.y:
			deep = Vector3(x, m.land.water_depth(x, z), z)
	deep.y = m.land.water_level(deep.x, deep.z) + 1.5
	await _falls(m, deep, "splash")

func _falls(m: Node3D, from: Vector3, want: String) -> void:
	var b := _log(m, want, from)
	got.clear()
	for i in 150:
		await physics_frame
	check("a log let fall at %s sounds of %s: %s" % [from, want, got], want in got)
	m.drift.drop(b)

func _go() -> void:
	_files()
	_made()
	var m: Node3D = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_process(false)
	m.set_physics_process(false)
	for s in ["stream", "rush", "bell", "knock", "step", "rustle"]:
		check("m.sound.%s still plays" % s, m.sound.has(s) and m.sound[s].stream != null and m.sound[s].has_method("play"))
	var b: AudioStreamPlayer3D = m.sound.bell
	var c: Vector2 = m.land.spot("church")
	check("the bell hangs in the tower, %.0f m up" % (b.global_position.y - m.land.height(c.x, c.y)), Vector2(b.global_position.x, b.global_position.z).distance_to(c) < 13.0 and b.global_position.y > m.land.height(c.x, c.y) + 13.0)
	check("a stroke rings on under the next ones", b.stream.get_length() > 5.0 and b.max_polyphony * 1.7 > b.stream.get_length())
	check("no louder in the churchyard than %.0f dB, and %.0f dB at your cottage" % [_far(b, 16.0), _far(b, 395.0)], _far(b, 16.0) <= -8.0 and _far(b, 395.0) < _far(b, 16.0) - 12.0)
	b.play()
	await _deeds(m)
	print("failures ", bad)
	quit(bad)
