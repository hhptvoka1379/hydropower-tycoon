extends Node3D
## Everything you hear. `m.sounds.at("chop", where)` plays a sound where it happens and `m.sounds.hand("chop")` in your
## hands, never the same take twice running, each a little different in pitch and loudness. Every one is a recording;
## where each comes from is in audio/CREDITS.md. The players in `old` are what `m.sound.<name>.play()` still means.

const DIR := "res://audio/"
## name: [how many takes, how loud in decibels, how many metres off it still sounds its full loudness]
const TABLE := {
	"thud": [4, -4.0, 5.0], "timber": [4, -5.0, 6.0], "crack": [4, -4.0, 7.0], "roll": [1, -5.0, 6.0],
	"chop": [4, -4.0, 6.0], "twigs": [5, -6.0, 3.0], "spade": [6, -6.0, 4.0], "prod": [3, -7.0, 3.0],
	"bite": [5, -4.0, 6.0], "give": [4, -4.0, 6.0], "drag": [4, -7.0, 4.0],
	"splash": [3, -4.0, 7.0], "creak": [5, -6.0, 5.0], "groan": [3, -3.0, 12.0], "rope": [3, -7.0, 3.0],
	"coin": [4, -9.0, 2.0], "paper": [4, -9.0, 2.0], "straw": [4, -8.0, 3.0], "whet": [3, -9.0, 5.0],
	"anvil": [3, -8.0, 7.0], "gate": [3, -8.0, 5.0], "cloth": [5, -9.0, 2.0], "robin": [6, -8.0, 4.0],
	"grass": [6, -12.0, 3.0], "mud": [4, -11.0, 3.0], "plank": [4, -9.0, 3.0], "wade": [4, -10.0, 3.0],
}
const VOICES := 14            # at once, not counting what never stops
const BELL_UP := Vector3(0.49, 15.8, 9.69)      # in the tower, from the middle of the church

signal heard(name_: String)

var m: Node3D
var old := {}
var takes := {}               # name: AudioStreamRandomizer
var voices: Array[AudioStreamPlayer3D] = []
var turn := 0
var was := {}                 # loose timber: how fast it was falling, and whether it was wet
var rolled := 0.0
var purse := -1

func _ready() -> void:
	for s: String in TABLE:
		takes[s] = _takes(s)
	for s: String in ["knock", "step", "rustle"]:
		var a := AudioStreamPlayer.new()
		a.stream = takes[{"knock": "timber", "step": "grass", "rustle": "cloth"}[s]]
		a.volume_db = -12.0 if s == "step" else -9.0
		a.max_polyphony = 3
		add_child(a)
		old[s] = a
	for s: String in ["stream", "rush"]:       # main.gd says how loud, and here only where from
		old[s] = _loop(s, -17.0 if s == "stream" else -60.0)
		old[s].attenuation_model = AudioStreamPlayer3D.ATTENUATION_DISABLED
		old[s].panning_strength = 0.6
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

## One that never stops.
func _loop(s: String, db: float, reach := 6.0) -> AudioStreamPlayer3D:
	var a := _voice(db, reach)
	a.stream = load(DIR + s + ".ogg")
	a.stream.loop = true
	a.play(randf() * a.stream.get_length())
	return a

func _process(dt: float) -> void:
	_timber(dt)
	if purse >= 0 and m.pockets.pence != purse:      # paid, or paid out
		hand("coin")
	purse = m.pockets.pence
	var p: Vector3 = m.player.position
	var x: float = m.land.cx(p.z)
	old.stream.position = Vector3(x, m.land.water_level(x, p.z), p.z)
	var most := 0.0
	for s: Node3D in m.place.sites:
		var near: float = s.rush / maxf(s.at.distance_to(Vector2(p.x, p.z)), 5.0)
		if near > most:
			most = near
			old.rush.position = Vector3(s.at.x, m.land.water_level(s.at.x, s.at.y), s.at.y)

## Logs that come down on the grass, go into the water, or roll.
func _timber(dt: float) -> void:
	rolled -= dt
	var now := {}
	for b: RigidBody3D in m.drift.loose:
		var v := b.linear_velocity
		var p := b.global_position
		var top: float = m.drift.level.call(p)
		var wet: bool = p.y - float(b.get_meta("r")) < top and top - m.land.height(p.x, p.z) > 0.05
		var before: Array = was.get(b.get_instance_id(), [v.y, wet])
		now[b.get_instance_id()] = [v.y, wet]
		if wet and not before[1] and before[0] < -0.8:
			at("splash", b.global_position)
		elif not wet and before[0] < -1.2 and v.y > before[0] + 0.4:
			at("thud", b.global_position)
		elif not wet and rolled <= 0.0 and absf(b.angular_velocity.dot(b.global_basis.y)) > 1.5 and Vector2(v.x, v.z).length() > 0.5:
			rolled = 1.2
			at("roll", b.global_position)
	was = now

func _takes(s: String) -> AudioStreamRandomizer:
	var r := AudioStreamRandomizer.new()
	r.random_pitch = 1.07
	r.random_volume_offset_db = 1.5
	for i: int in TABLE[s][0]:
		r.add_stream(-1, load(DIR + "%s%d.wav" % [s, i + 1]))
	return r

func at(s: String, where: Vector3, pitch := 1.0, db := 0.0) -> void:
	var a := voices[turn]
	turn = (turn + 1) % VOICES
	a.stream = takes[s]
	a.volume_db = TABLE[s][1] + db
	a.max_db = a.volume_db      # no louder close by than at its reach
	a.unit_size = TABLE[s][2]
	a.pitch_scale = pitch
	a.position = where
	a.play()
	heard.emit(s)

func hand(s: String, pitch := 1.0, db := 0.0) -> void:
	at(s, m.cam.global_transform * Vector3(0.2, -0.4, -0.7), pitch, db)

## One footstep, on what is underfoot.
func tread() -> void:
	var p: Vector3 = m.player.position
	var on := _underfoot(p)
	at(on, p, 0.93 if m.speed < 1.5 else 1.0, 2.0 if m.speed > 4.0 else 0.0)

func _underfoot(p: Vector3) -> String:
	if m.player.depth() > 0.1:
		return "wade"
	var b: Vector2 = m.land.spot("bridge")
	if absf(p.z - b.y) < 1.1 and absf(p.x - m.land.cx(b.y)) < 12.4:
		return "plank"
	var wet: bool = m.land.height(p.x, p.z) < m.land.water_level(p.x, p.z) + 0.25
	return "mud" if wet or (m.land.on_path(p.x, p.z) and m.weather.season < 0.5) else "grass"
