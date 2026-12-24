extends Node3D
## One stroke of a tool, with your weight in it. A click starts it; until it is over no other click does anything, not
## even later. What it does happens where it bites, not at the click. The spade has its own pace: see channels.gd.

const LONG := 2.0            # seconds from one to the next
const BITE := 0.46           # how far through it the tool goes in
const REACH := 5.4           # walk off further than this and you have struck at nothing
const LEVER := 7.0           # what a stroke of the lever is worth against jam.gd's effort: nothing you can shift wants more than four
const BARE := 3.5            # and of your hands, or a tool that is not made for it
const PRODS := 3             # what a stroke of the rod is worth in prods
const CUTS := 3              # of the billhook, in cuts at a thicket, and of the lever at a fallen bough
const FAR := 3               # of the lever on a loose log, in heaves

var m: Node3D
var u := -1.0                # how far through, 0 to 1; below nought there is none
var blow := {}               # kind, thing, tool, at: what you struck at. Empty once it has bitten.
var kick := 0.0              # what your view still feels of it
var made := 0                # strokes so far

func on() -> bool:
	return u >= 0.0

## Is this work for a stroke, or something you simply do?
func wants(kind: String, thing: Node3D, tool: String) -> bool:
	match kind:
		"log": return true
		"brush", "thicket", "hazel": return tool == "billhook"
		"bough": return tool in ["lever", "billhook"]
		"loose":
			var b := thing as RigidBody3D
			return tool == "rope" or (not m.drift.gripped(b) and m.Haul.pace(m.drift.kg(b), m.drift.afloat(b)) <= 0.0 and (tool == "lever" or not m.get_node("Lend").willing(b)))
	return false

func begin(kind: String, thing: Node3D, tool: String, at: Vector3) -> void:
	u = 0.0
	made += 1
	blow = {kind = kind, thing = thing, tool = tool, at = at}

func stop() -> void:
	u = -1.0
	blow = {}
	m.hands.stroke = -1.0

func _process(dt: float) -> void:
	kick = move_toward(kick, 0.0, dt * 2.6)
	if u < 0.0:
		return
	if m.mode != "" or m.player.swept or m.held or m.hands.current() != (blow.tool if blow else m.hands.current()):
		stop()
		return
	u += minf(dt, 0.1) / LONG
	m.hands.stroke = u
	if blow and u >= BITE:
		var b := blow
		blow = {}
		kick = 1.0
		if is_instance_valid(b.thing) and not b.thing.is_queued_for_deletion() and m.cam.global_position.distance_to(b.at) < REACH:
			_chips(b)
			m.strike(b.kind, b.thing, b.tool, b.at)
	if u >= 1.0:
		stop()

## How your view goes with it: [how far down and forward, how much it tips].
func lean() -> Vector2:
	if u < 0.0:
		return Vector2.ZERO
	var back := smoothstep(0.0, 0.3, u) * (1.0 - smoothstep(0.34, BITE, u))
	var into := smoothstep(0.34, BITE, u) * (1.0 - smoothstep(0.62, 0.95, u))
	return Vector2(into - back * 0.45, into * 0.8 - back * 0.5 + sin(kick * 14.0) * kick * 0.35)

## Bark flies off dry wood, drops off wet, leaves off what grows.
func _chips(b: Dictionary) -> void:
	if b.tool == "rope":
		return
	var wet: bool = b.at.y < float(m.land.water_level(b.at.x, b.at.z)) + 0.25
	var green: bool = b.kind in ["brush", "thicket", "hazel"]
	var c := CPUParticles3D.new()
	c.one_shot = true
	c.explosiveness = 0.95
	c.amount = 22
	c.lifetime = 0.9
	c.position = b.at
	c.direction = (m.cam.global_position - (b.at as Vector3)).normalized() + Vector3(0, 0.9, 0)
	c.spread = 42.0
	c.initial_velocity_min = 1.2
	c.initial_velocity_max = 3.4
	c.gravity = Vector3(0, -7.5, 0)
	c.angular_velocity_min = -500.0
	c.angular_velocity_max = 500.0
	c.scale_amount_min = 0.5
	c.scale_amount_max = 1.5
	var chip := BoxMesh.new()
	chip.size = Vector3(0.012, 0.012, 0.012) if wet else Vector3(0.03, 0.014, 0.005) if green else Vector3(0.045, 0.02, 0.006)
	c.mesh = chip
	var stuff := StandardMaterial3D.new()
	stuff.albedo_color = Color(0.75, 0.82, 0.84, 0.75) if wet else Color(0.27, 0.34, 0.13) if green else Color(0.3, 0.21, 0.13)
	stuff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if wet else BaseMaterial3D.TRANSPARENCY_DISABLED
	stuff.roughness = 1.0
	c.material_override = stuff
	add_child(c)
	c.emitting = true
	get_tree().create_timer(1.6).timeout.connect(c.queue_free)
