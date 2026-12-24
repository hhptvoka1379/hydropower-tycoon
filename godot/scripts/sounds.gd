extends Node3D
## Everything you hear. `m.sounds.at("axe", where)` plays a sound where it happens and `m.sounds.hand("axe")` in your
## hands, never the same take twice running, each a little different in pitch and loudness. Where each file comes from
## is in audio/CREDITS.md. The six players in `old` are what `m.sound.<name>.play()` still means all over the game.

const DIR := "res://audio/"
## name: [files, how loud in decibels, how many metres off it still sounds its full loudness]
const TABLE := {
}
const VOICES := 14            # at once, not counting what never stops
const BELL_UP := Vector3(0.49, 15.8, 9.69)      # in the tower, from the middle of the church

signal heard(name_: String)

var m: Node3D
var old := {}
var voices: Array[AudioStreamPlayer3D] = []
var turn := 0
var before := {}              # the last take of each

func _ready() -> void:
	for s: String in ["stream", "rush", "knock", "step", "rustle"]:
		var a := AudioStreamPlayer.new()
		var w: AudioStreamWAV = load(DIR + s + ".wav")
		if s in ["stream", "rush"]:
			w.loop_mode = AudioStreamWAV.LOOP_FORWARD
			w.loop_end = int(w.get_length() * w.mix_rate)
		a.stream = w
		a.volume_db = {"stream": -17.0, "rush": -60.0, "step": -20.0}.get(s, -9.0)
		add_child(a)
		old[s] = a
	old.stream.play()
	old.rush.play()
	var c: Vector2 = m.land.spot("church")
	var bell := _voice(-10.0, 60.0)
	bell.stream = load(DIR + "bell.ogg")
	bell.max_db = -10.0        # no louder under the tower than sixty metres off
	bell.max_polyphony = 9     # a stroke rings for thirteen seconds, and the next comes after 1.7
	bell.position = Vector3(c.x, m.land.height(c.x, c.y), c.y) + BELL_UP
	old.bell = bell
	for i in VOICES:
		voices.append(_voice(0.0, 6.0))

func _voice(db: float, reach: float) -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	a.volume_db = db
	a.unit_size = reach
	add_child(a)
	return a
