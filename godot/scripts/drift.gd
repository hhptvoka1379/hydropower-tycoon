extends Node3D
## Timber loose in the water: real bodies that float, roll, ground on the bed and can hit you.

const TIMBER := 600.0        # how heavy wood is; water is 1000

signal struck(push: Vector3)

var land: Node3D
var flow: Callable
var level: Callable
var player: CharacterBody3D
var loose: Array[RigidBody3D] = []

func add_log(look: Node3D, a: Vector3, b: Vector3, r: float) -> void:
	var body := RigidBody3D.new()
	body.collision_layer = 4
	body.collision_mask = 1 | 4
	body.mass = maxf(PI * r * r * a.distance_to(b) * TIMBER, 5.0)
	body.angular_damp = 0.6
	body.continuous_cd = true
	var c := CollisionShape3D.new()
	c.shape = CapsuleShape3D.new()
	c.shape.radius = r
	c.shape.height = maxf(a.distance_to(b), r * 2.1)
	body.add_child(c)
	add_child(body)
	body.global_transform = Transform3D(look.global_transform.basis.orthonormalized(), (a + b) * 0.5)
	look.reparent(body)
	look.transform = Transform3D.IDENTITY
	body.set_meta("half", a.distance_to(b) * 0.5)
	body.set_meta("r", r)
	body.set_meta("age", 0.0)
	body.linear_velocity = Vector3(randf_range(-0.6, 0.6), 0.4, 1.5)
	body.angular_velocity = Vector3(randf_range(-0.5, 0.5), randf_range(-0.8, 0.8), 0)
	loose.append(body)

func _physics_process(dt: float) -> void:
	for body: RigidBody3D in loose.duplicate():
		var half: float = body.get_meta("half")
		var r: float = body.get_meta("r")
		var y := body.global_basis.y
		for t: float in [-0.7, 0.0, 0.7]:
			var arm := y * half * t
			var p := body.global_position + arm
			var under := clampf((float(level.call(p)) - (p.y - r)) / (2.0 * r), 0.0, 1.0)
			if under > 0.0:
				var v := body.linear_velocity + body.angular_velocity.cross(arm)
				var run: Vector3 = flow.call(p)
				var f := Vector3(0, 9.8 * under * 1000.0 / TIMBER, 0) + (run - v) * Vector3(1.6, 2.5, 1.6) * under
				body.apply_force(f * body.mass / 3.0, arm)
			var floor_ := float(land.height(p.x, p.z))
			if p.y < floor_ - 0.5:          # beyond the solid patch
				body.global_position.y += floor_ - p.y
				body.linear_velocity.y = maxf(body.linear_velocity.y, 0.0)
		if player:
			var chest := player.global_position + Vector3(0, 0.6, 0)
			var on := Geometry3D.get_closest_point_to_segment(chest, body.global_position - y * half, body.global_position + y * half)
			if on.distance_to(chest) < r + 0.5 and (body.linear_velocity - player.velocity).length() > 1.6:
				struck.emit(body.linear_velocity * 0.7)
		var age: float = body.get_meta("age") + dt
		body.set_meta("age", age)
		if age > 60.0 and (not player or body.global_position.distance_to(player.global_position) > 60.0):
			loose.erase(body)
			body.queue_free()
