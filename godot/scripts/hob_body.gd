extends Node3D
## Hob, knee high, in a red cap. hob_clay.gd makes his body, once; here he is moved; hob.gd says what he does.
## Metres, his feet at the origin, facing -Z.

const Body := preload("res://scripts/body.gd")
const Made := preload("res://scripts/hob_clay.gd")
const FINE := 0.7            # his cloth is woven finer than ours

static var _made := {}       # slow enough to do on a thread, and only once

var bones: Skeleton3D
var head: Node3D             # carries the eyes and lids
var lids: Array[Node3D] = []
var eyes: Array[Node3D] = []
var work: int = -1
var ready_ := false

# How he is just now; hob.gd sets these, and `move` brings the joints to them.
var run := 0.0               # 0 standing, 1 running flat out
var stride := 0.0
var point := 0.0             # how far his arm is out
var aim := Vector3.FORWARD   # which way, in his own measure
var glance := Vector2.ZERO   # his head: round, up
var gab := 0.0               # talking
var crouch := 0.0
var t := 0.0
var flop := Vector2.ZERO     # the cap's end, trailing
var flop_v := Vector2.ZERO
var swing := PackedFloat32Array([0.0, 0.0, 0.0, 0.0])      # the skirts of his coat: front left, front right, back left, back right
var blink := 2.0
var was_at := Vector3.ZERO

func _ready() -> void:
	if _made.is_empty():
		work = WorkerThreadPool.add_task(func() -> void: _made = Made.sculpt())
	set_process(true)

func _exit_tree() -> void:
	if work >= 0:
		WorkerThreadPool.wait_for_task_completion(work)
		work = -1

## Wait for him if you must have him now.
func hurry() -> void:
	if ready_:
		return
	if work >= 0:
		WorkerThreadPool.wait_for_task_completion(work)
		work = -1
	_put_together()

func _process(_dt: float) -> void:
	if not ready_ and (work < 0 or WorkerThreadPool.is_task_completed(work)):
		hurry()
		set_process(false)

func _bit(mesh: Mesh, at: Vector3) -> Node3D:
	var i := MeshInstance3D.new()
	i.mesh = mesh
	i.material_override = Body.stuff(FINE)
	i.position = at
	head.add_child(i)
	return i

func _put_together() -> void:
	ready_ = true
	bones = Body.skeleton(self, _made.body, Made.COUNT, Body.stuff(FINE))
	head = Node3D.new()
	add_child(head)
	for i in 2:
		eyes.append(_bit(_made.eye, Made.EYE * Made.side(i)))
		lids.append(_bit(_made.lid, Made.EYE * Made.side(i)))
	move(0.0)

# ---- how he moves ----

func move(dt: float) -> void:
	if not ready_:
		return
	t += dt
	stride += dt * lerpf(0.0, 21.0, run)
	var fidget := 1.0 - run
	var hop := absf(sin(stride)) * 0.028 * run
	var tap := maxf(0.0, sin(t * 9.0)) * fidget * (1.0 - crouch) * smoothstep(0.2, 0.6, sin(t * 0.9))     # he taps his foot at you
	var waist := Vector3(0, 0.165, 0)           # he bends at the hips, not at the heels
	var up := Vector3(0.004 * sin(t * 1.7) * fidget, hop - crouch * 0.066 + 0.0015 * sin(t * 2.6), 0)
	var turn := Vector3(-0.42 * run - 0.25 * crouch - 0.05 * gab * maxf(0.0, sin(t * 7.0)), 0.16 * run * sin(stride), 0.05 * sin(t * 1.7) * fidget)
	var trunk := Transform3D(Basis(), up) * Body.about(waist, Basis.from_euler(turn))
	var pelvis := Transform3D(Basis(), Vector3(up.x * 0.4, hop - crouch * 0.062, 0)) * Body.about(waist, Basis.from_euler(turn * 0.4))
	bones.set_bone_pose(Made.TRUNK, trunk)
	bones.set_bone_pose(Made.PELVIS, pelvis)
	for i in 2:
		var s := Made.side(i)
		var a := sin(stride + i * PI)
		var lift := maxf(0.0, cos(stride + i * PI))
		var pitch := a * 0.95 * run + crouch * 1.05
		var hip := Made.HIP * s
		var knee := hip - Vector3(0, Made.KNEE, 0)
		var thigh := Transform3D(Basis(), pelvis * hip - hip) * Body.about(hip, Basis.from_euler(Vector3(pitch, -s.x * 0.28 * fidget, s.x * 0.05 * fidget)))
		var shin := thigh * Body.about(knee, Basis(Vector3.RIGHT, -(0.35 + lift * 1.35) * run - crouch * 1.75 + (0.2 * tap if i == 1 else 0.0)))
		bones.set_bone_pose(Made.THIGH + i, thigh)
		bones.set_bone_pose(Made.SHIN + i, shin)
		_skirts(dt, i, pitch, pelvis)
	# Left fist on his hip, right arm out; running, both pump.
	var pump := sin(stride)
	var beat := sin(t * 8.0) * 0.12 * gab
	var out := (trunk.basis.inverse() * aim).normalized()
	var rest := Basis.from_euler(Vector3(0.15 + beat, 0, 0.3)).get_rotation_quaternion()
	var to := Quaternion(Vector3.DOWN, out) if out.y < 0.999 else rest
	_arm(0, trunk, Basis.from_euler(Vector3(-0.1, 0, -0.95).lerp(Vector3(-pump * 1.15, 0, -0.32), run)), Vector3(0.25, 0, 1.62).lerp(Vector3(1.35, 0, 0.2), run))
	_arm(1, trunk, Basis(rest.slerp(to, point * (1.0 - run)).slerp(Basis.from_euler(Vector3(pump * 1.15, 0, 0.32)).get_rotation_quaternion(), run)), Vector3(lerpf(1.1 + beat * 2.0, 0.06 + absf(beat), point), 0, 0).lerp(Vector3(1.35, 0, -0.2), run))
	var nod := Vector3(glance.y + 0.3 * run + 0.05 * gab * sin(t * 11.0) + crouch * 0.2, glance.x + 0.05 * sin(t * 1.3) * fidget, 0.09 * sin(t * 2.1) * gab + 0.06 * fidget)
	var skull := trunk * Body.about(Made.NECK, Basis.from_euler(nod))
	bones.set_bone_pose(Made.HEAD, skull)
	head.transform = skull * Transform3D(Basis(), Made.NECK)
	var jaw := gab * absf(sin(t * 13.0))
	bones.set_bone_pose(Made.BEARD, skull * Transform3D(Basis(), Vector3(0, -0.0045 * jaw, 0)) * Body.about(Made.NECK + Vector3(0, 0.02, -0.01), Basis(Vector3.RIGHT, -0.09 * jaw - 0.25 * run + 0.02 * sin(t * 2.0) - 0.1 * crouch)))
	blink -= dt
	if blink < -0.14:
		blink = 1.2 + fmod(t * 7.31, 2.6)
	var shut := sin(clampf(-blink / 0.14, 0.0, 1.0) * PI) if blink < 0.0 else 0.0
	for i in 2:
		lids[i].rotation.x = lerpf(-1.02 if i == 0 else -0.90, -1.85, shut)
		eyes[i].rotation = Vector3(clampf(glance.y * 0.3, -0.2, 0.2) + 0.05, clampf(glance.x * 0.3, -0.3, 0.3), 0)
	# The cap's end is always a moment behind him.
	if dt > 0.0:
		var v := (global_position - was_at) / dt if is_inside_tree() else Vector3.ZERO
		was_at = global_position
		if v.length() > 12.0:
			v = Vector3.ZERO
		var push := global_basis.orthonormalized().inverse() * v if is_inside_tree() else Vector3.ZERO
		var want := Vector2(clampf(push.z * 0.12 + push.y * 0.35 - glance.y, -1.1, 1.0), clampf(-push.x * 0.12 + glance.x * 0.7, -0.8, 0.8))
		flop_v += ((want - flop) * 90.0 - flop_v * 7.0) * minf(dt, 0.04)
		flop += flop_v * minf(dt, 0.04)
	var tip := skull * Body.about(Made.joint(0), Basis.from_euler(Vector3(flop.x * 0.5, flop.y * 0.5, 0)))
	bones.set_bone_pose(Made.TIP, tip)
	bones.set_bone_pose(Made.TIP2, tip * Body.about(Made.joint(1), Basis.from_euler(Vector3(flop.x * 0.9 + 0.1, flop.y, 0))))

func _arm(i: int, trunk: Transform3D, upper: Basis, bend: Vector3) -> void:
	var a := Made.arm(i)
	var b := Made.arm(i, true)
	var pose := trunk * Body.about(a.origin, upper * a.basis.transposed())
	bones.set_bone_pose(Made.UPPER + i, pose)
	bones.set_bone_pose(Made.FORE + i, pose * Body.about(b.origin, b.basis * Basis.from_euler(bend) * b.basis.transposed()))

## A leg going forward carries the skirt before it, and one going back the skirt behind; they fall a little late.
func _skirts(dt: float, i: int, pitch: float, pelvis: Transform3D) -> void:
	var s := Made.side(i).x
	for back in 2:
		var k := back * 2 + i
		var want := maxf(pitch, 0.0) * 0.95 if back == 0 else minf(pitch, 0.0) * 0.8 - 0.22 * run
		want += 0.06 * run * sin(stride * 2.0 + k)
		swing[k] = want if dt == 0.0 or absf(want) > absf(swing[k]) else lerpf(swing[k], want, 1.0 - exp(-dt * 11.0))
		var hip := Vector3(s * 0.02, 0.170, -0.062 if back == 0 else 0.056)       # it hangs from the belt: turned about his middle, it would rise over the buckle
		bones.set_bone_pose(Made.SKIRT + k, pelvis * Body.about(hip, Basis(Vector3.RIGHT, swing[k]) * Basis(Vector3.BACK, s * (0.10 * run + 0.12 * crouch))))
