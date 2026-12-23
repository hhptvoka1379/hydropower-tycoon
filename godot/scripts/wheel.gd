extends Node3D
## The shouting wheel: a small mill wheel seen from its face, one phrase to a paddle.

signal shouted(words: String)
const Shape := preload("res://scripts/shape.gd")
const WORDS := ["Stand clear!", "Pull!", "Hold!", "To work!", "Come here!", "Good day!"]
const PADDLES := 12
const R := 0.36
const OAK := Color(0.36, 0.26, 0.17)

var open := false
var pick := 0.0        # where you have turned it to, in paddles
var shown := 0.0
var rise := 0.0
var drum: Node3D
var paddles: Array = []

func _ready() -> void:
	drum = Node3D.new()
	add_child(drum)
	for i in PADDLES:
		var a := i * TAU / PADDLES
		var p := Node3D.new()
		p.rotation.x = -a
		drum.add_child(p)
		var board := Shape.box(p, Vector3(0.62, 0.135, 0.022), OAK, Vector3(0, 0, R))
		board.material_override = StandardMaterial3D.new()
		board.material_override.roughness = 1.0
		for g in 3:
			Shape.box(p, Vector3(0.6, 0.0025, 0.002), OAK.darkened(0.5), Vector3(0.0, -0.045 + g * 0.043, R + 0.0115))
		var l := Shape.words(p, WORDS[i % WORDS.size()], 0.1, Color.WHITE, Vector3(0, 0.002, R + 0.0135))
		paddles.append([board.material_override, l])
		for s in [-1.0, 1.0]:
			var u := Vector3(s * 0.33, 0, R - 0.01)
			Shape.rod(p, u, u.rotated(Vector3.RIGHT, -TAU / PADDLES), 0.021, 0.021, OAK.darkened(0.2), 5)
			if i % 2 == 0:
				Shape.rod(p, Vector3(s * 0.33, 0, 0), u, 0.015, 0.015, OAK.darkened(0.3), 5)
	Shape.rod(drum, Vector3(-0.45, 0, 0), Vector3(0.45, 0, 0), 0.045, 0.045, OAK.darkened(0.25), 8)
	visible = false

func turn(by: float) -> void:
	pick += by

func settle(by: int) -> void:
	pick = roundf(pick) + by

func chosen() -> String:
	return WORDS[posmod(roundi(pick), WORDS.size())]

func show_wheel(on: bool) -> void:
	open = on
	pick = roundf(pick)

func step(dt: float) -> void:
	rise = move_toward(rise, 1.0 if open else 0.0, dt * 4.5)
	visible = rise > 0.01
	if not visible:
		return
	# The wheel eases into the nearest paddle, as a real one rests on its weight.
	shown = lerpf(shown, lerpf(pick, roundf(pick), 0.7), 1.0 - exp(-dt * 13.0))
	drum.rotation.x = shown * TAU / PADDLES
	position = Vector3(0, lerpf(-0.95, -0.13, ease(rise, 0.35)), -1.2)
	for i in PADDLES:
		var off := absf(wrapf(i - shown, -PADDLES / 2.0, PADDLES / 2.0))
		var near := clampf(1.0 - off, 0.0, 1.0)
		paddles[i][0].albedo_color = OAK.darkened(0.25).lerp(Color(0.62, 0.48, 0.3), near)
		paddles[i][1].modulate = Color(0.62, 0.54, 0.4).lerp(Color(0.12, 0.08, 0.05), near)
		paddles[i][1].visible = off < 2.6
