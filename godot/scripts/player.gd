extends CharacterBody3D
## Your body: walks, climbs over timber, wades, and loses its footing when the water takes it.

const EYE := 1.62
const STEP := 0.95           # how high you can haul yourself up
const HOIST := 2.4           # and how fast, metres a second
const LOSE_FOOTING := 1.3    # water speed times depth that knocks you down

signal knocked

var land: Node3D
var flow: Callable           # flow(position) -> how the water moves there
var level: Callable          # level(position) -> height of the water there
var tug := Vector3.ZERO      # what the current does to whatever you are holding
var swept := false
var ended := 0.0             # time since the water let go
var tumble := 0.0
var hoist := 0.0             # still pulling yourself up
var eye := EYE
var _spot := Vector3.ZERO    # where you last got a metre further
var _pushing := 0.0          # and how long you have pushed against loose timber since

func _ready() -> void:
	var c := CollisionShape3D.new()
	var s := CapsuleShape3D.new()
	s.radius = 0.28
	s.height = 1.7
	c.shape = s
	c.position.y = 0.85
	add_child(c)
	collision_layer = 8
	collision_mask = 1 | 2 | 4
	floor_max_angle = deg_to_rad(52)
	floor_snap_length = 0.35
	max_slides = 5

func depth() -> float:
	return maxf(0.0, float(level.call(position)) - position.y)

func knock(push: Vector3) -> void:
	velocity += push
	if not swept:
		swept = true
		collision_mask = 1 | 2      # loose timber jostles you but does not pin you
		ended = 0.0
		knocked.emit()

## wish: where you mean to go, in metres a second.
func step(dt: float, wish: Vector3) -> void:
	var d := depth()
	var run: Vector3 = flow.call(position)
	if not swept and run.length() * d > LOSE_FOOTING:
		knock(run * 0.4)
	if swept:
		_carried(dt, wish, run, d)
	else:
		var slow := 1.0 - minf(d, 1.0) * 0.6
		var lean := run * clampf(d / 0.6, 0.0, 1.0) * 0.45 + tug      # a current shoves before it takes you
		var flat := Vector3(velocity.x, 0, velocity.z).lerp(wish * slow + lean, 1.0 - exp(-dt * (12.0 if is_on_floor() else 2.5)))
		velocity = Vector3(flat.x, velocity.y - 14.0 * dt if not is_on_floor() else -0.5, flat.z)
		if _clamber(dt, wish):
			return
		move_and_slide()
		_squeeze(dt, wish)
	if position.y < land.height(position.x, position.z) - 0.6:      # never through the ground
		position.y = land.height(position.x, position.z)
		velocity.y = 0.0
	tumble = move_toward(tumble, 1.0 if swept else 0.0, dt * (3.0 if swept else 0.8))
	var afloat: float = maxf(0.35, float(level.call(position)) - position.y + 0.12)
	eye = lerpf(eye, minf(afloat, EYE) if swept else EYE, 1.0 - exp(-dt * (6.0 if swept else 2.2)))

## Loose timber can close round you and over you, with no way out on any side: push for a while and you worm through.
func _squeeze(dt: float, wish: Vector3) -> void:
	if position.distance_to(_spot) > 1.0:
		if collision_mask & 4 or not _in_timber():
			collision_mask |= 4
			_spot = position
			_pushing = 0.0
		return
	for i in get_slide_collision_count():
		var b := get_slide_collision(i).get_collider() as CollisionObject3D
		if wish.length() > 0.2 and b and b.collision_layer & 4:
			_pushing += dt
			break
	if _pushing > 3.0:
		collision_mask = 1 | 2

func _in_timber() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = (get_child(0) as CollisionShape3D).shape
	q.transform = global_transform.translated(Vector3(0, 0.85, 0))
	q.collision_mask = 4
	q.exclude = get_collision_exceptions().map(func(b: PhysicsBody3D) -> RID: return b.get_rid())
	return not get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func _carried(dt: float, wish: Vector3, run: Vector3, d: float) -> void:
	var to := run + wish.limit_length(1.0) * 0.8           # you can only strike out a little for the bank
	velocity = velocity.lerp(Vector3(to.x, velocity.y, to.z), 1.0 - exp(-dt * 3.0))
	velocity.y = velocity.y - 9.0 * dt if not is_on_floor() else -0.2
	move_and_slide()
	ended = ended + dt if run.length() < 0.9 or d < 0.2 else 0.0
	if ended > 0.7:
		swept = false
		collision_mask = 1 | 2 | 4

## Up and over a log or a bank edge, if there is room to stand above it.
func _clamber(dt: float, wish: Vector3) -> bool:
	hoist = maxf(0.0, hoist - dt)
	if wish.length() < 0.2 or not (is_on_floor() or hoist > 0.0):
		return false
	var way := wish.normalized() * 0.14
	var hit := KinematicCollision3D.new()
	if not test_move(global_transform, way, hit) or hit.get_normal().y > 0.65:
		return false
	for rise: float in [0.3, 0.6, STEP]:
		var up := Vector3(0, rise, 0)
		if test_move(global_transform, up):
			return false
		if not test_move(global_transform.translated(up), way * 2.0):
			position.y += minf(HOIST * dt, rise)
			velocity = Vector3.ZERO
			hoist = 0.12
			return true
	return false
