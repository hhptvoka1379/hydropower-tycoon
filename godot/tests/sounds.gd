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
	print("failures ", bad)
	quit(bad)
