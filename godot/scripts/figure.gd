extends Node3D
## A modelled person from models/<name>.glb, worn by a folk.gd. Joan's 24 bones; the file faces +z.
##
## The clips idle, walk and talk are mixed here, then the bones are bent on top of them: feet that stay where they
## were put down, hands on what they hold, eyes, head and chest turned to you. Everything is worked out from the way
## each body stands in its own file, never from fixed angles. "Here" below means in the file's own space.

const Body := preload("res://scripts/body.gd")
const Worn := preload("res://scripts/worn.gd")
const NEAR := 25.0           # beyond this the clips play as they are
const FAR := 70.0            # and beyond this only while walking, a few times a second
const LODS := [[0.0, 12.0], [12.0, 35.0], [35.0, 400.0]]
const ROLL := 16.0           # radians a second, the quickest a foot turns
const PATH := 48             # how many places in a step are worked out beforehand

static var _known := {}      # what is worked out once for each name
static var _pace := {}
static var _scenes := {}

class Clip:
	var anim: Animation
	var from := 0.0
	var long := 1.0
	var turn := PackedInt32Array()     # the track of each bone, or -1
	var size := PackedInt32Array()
	var move := -1
	var face := PackedInt32Array([-1, -1, -1])

	func at(share: float) -> float:
		return from + fposmod(share, 1.0) * long

## What does not change from day to day about one body.
class Make:
	var clips := {}
	var parent := PackedInt32Array()
	var rest: Array[Quaternion] = []           # each bone to its parent
	var arm := PackedVector3Array()
	var whole: Array[Quaternion] = []          # and in the file's space
	var at := PackedVector3Array()
	var bone := {}
	var tall := 1.7
	var walk := 0.0                            # metres a second the walk was made for
	var foot: Array = [PackedVector3Array(), PackedVector3Array()]      # where each ankle goes in a step
	var tread: Array = [[], []]
	var plant: Array = [Vector2.ZERO, Vector2.ZERO]        # when it comes down, and for how long it stays
	var mid := 0.0
	var reach := 1.6                           # how much longer a step may be made
	var face := Vector3.BACK
	var gaze: Array = [Vector3.BACK, Vector3.BACK]         # and where each eye looks
	var hinge := {}                            # the way each arm and leg folds
	var hand: Array = [Basis(), Basis()]       # at rest: thumb, fingers, palm

var folk: Node3D
var name_ := ""
var make: Make
var bones: Skeleton3D
var near_mesh: MeshInstance3D
var coats: Array[MeshInstance3D] = []
var shapes := {}
var round_ := 0.0            # how far through a step
var idle := randf()
var words := 0.0             # how far through the talking
var telling := 0.0           # 0 silent, 1 talking
var pace := 0.0
var held := [Vector3.INF, Vector3.INF]         # where in the world each foot stands
var held_yaw := [0.0, 0.0]
var wrung := [0.0, 0.0]      # how far each forearm is turned with the hand it carries
var rolled := [null, null]   # how each foot lay in the world a moment ago
var step_ := [1.0, 1.0]      # a foot shifted while standing: how far along it is
var from_ := [Vector3.ZERO, Vector3.ZERO]
var from_yaw := [0.0, 0.0]
var down := [true, true]
var mend := [0.0, 0.0]       # a foot left far from where it should be, being fetched
var lost := [Vector3.ZERO, Vector3.ZERO]
var knuckles := [Vector3.ZERO, Vector3.ZERO]
var last := Vector3.INF
var walked := false
var gripping := [0.0, 0.0]
var grips := [[], []]
var labour := 0.0
var aside := 0.0
var bow := 0.0
var regard := 0.0            # how much of the look is at you
var gaze := Vector2.ZERO     # where the head is turned: round, and up
var eye := Vector2.ZERO
var turned := 0.0            # and the chest
var glance := 4.0
var blink := randf() * 4.0
var gq: Array[Quaternion] = []
var go := PackedVector3Array()
var lq: Array[Quaternion] = []
var size_ := PackedVector3Array()

static func has(who: String) -> bool:
	return ResourceLoader.exists(_file(who))

static func _file(who: String) -> String:
	return "res://models/%s.glb" % who

static func _scene(who: String) -> PackedScene:
	if not _scenes.has(who):
		_scenes[who] = load(_file(who))
	return _scenes[who]

static func wear(who: String, folk_: Node3D) -> Node3D:
	var f: Node3D = load("res://scripts/figure.gd").new()
	f.folk = folk_
	f.name_ = who
	folk_.add_child(f)
	f._put_on()
	return f

# ---- what each body is like ----

func _put_on() -> void:
	var scene: Node3D = _scene(name_).instantiate()
	scene.rotation.y = PI
	add_child(scene)
	bones = scene.find_children("*", "Skeleton3D", true, false)[0]
	var player: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	var all: Array[MeshInstance3D] = []
	for n: MeshInstance3D in scene.find_children("*_LOD*", "MeshInstance3D", true, false):
		all.append(n)
		var l := int(n.name.right(1))
		n.visibility_range_begin = LODS[l][0]
		n.visibility_range_end = LODS[l][1]
		n.extra_cull_margin = 0.4                # arms go further than they do at rest
		if n.name.to_lower().contains("_coat_"):
			coats.append(n)
		elif l == 0:
			near_mesh = n
			for i in n.mesh.get_blend_shape_count():
				shapes[String(n.mesh.get_blend_shape_name(i))] = i
	Worn.put(name_, all, bones)
	if not _known.has(name_):
		_known[name_] = _learn(player)
	make = _known[name_]
	player.free()
	var count := bones.get_bone_count()
	gq.resize(count)
	lq.resize(count)
	go.resize(count)
	size_.resize(count)

static func number(who: String, what: String, otherwise: float) -> float:
	if _pace.is_empty() and FileAccess.file_exists("res://models/figures.json"):
		_pace = JSON.parse_string(FileAccess.get_file_as_string("res://models/figures.json"))
	return _pace.get(who, {}).get(what, otherwise)

func _learn(player: AnimationPlayer) -> Make:
	var k := Make.new()
	for b in bones.get_bone_count():
		k.parent.append(bones.get_bone_parent(b))
		var r := bones.get_bone_rest(b)
		k.rest.append(r.basis.get_rotation_quaternion())
		k.arm.append(r.origin)
		var g := bones.get_bone_global_rest(b)
		k.whole.append(g.basis.get_rotation_quaternion())
		k.at.append(g.origin)
		k.bone[bones.get_bone_name(b)] = b
	for c: String in ["idle", "walk", "talk"]:
		if player.has_animation(c):
			k.clips[c] = _clip(player.get_animation(c))
	if k.bone.has("upperarm_L"):
		k.tall = (k.at[k.bone.upperarm_L].y + k.at[k.bone.upperarm_R].y) * 0.5 / 1.372 * 1.7
		for s: String in ["L", "R"]:
			for it: Array in [["upperarm_", "forearm_", "hand_", 1.0], ["thigh_", "shin_", "foot_", -1.0]]:
				var a: int = k.bone[it[0] + s]
				var u: Vector3 = (k.at[k.bone[it[1] + s]] - k.at[a]).normalized()
				var h := u.cross((k.at[k.bone[it[2] + s]] - k.at[k.bone[it[1] + s]]).normalized())
				k.hinge[a] = h + u.cross(Vector3(0, 0, it[3])) * maxf(0.0, 0.12 - h.length())       # or nearly straight
		var across: Vector3 = k.at[k.bone.eye_L] - k.at[k.bone.eye_R]
		k.face = across.cross(Vector3.UP).normalized()
		for i in 2:
			k.hand[i] = _palm(k, i)
			var e: int = k.bone["eye_" + "LR"[i]]          # the ball is a cap with the pupil in the middle of it
			var sum := Vector3.ZERO
			for p in _skin([e]):
				sum += (p - k.at[e]).normalized()
			k.gaze[i] = sum.normalized() if sum.length() > 0.1 else k.face
	if k.bone.has("foot_L") and k.clips.has("walk"):
		_paths(k)
	elif k.clips.has("walk"):            # Juno, on legs of her own
		k.walk = number(name_, "walk", 1.1)
	return k

func _clip(anim: Animation) -> Clip:
	var c := Clip.new()
	c.anim = anim
	for b in bones.get_bone_count():
		var path := ":" + bones.get_bone_name(b)
		var t := -1
		var s := -1
		for i in anim.get_track_count():
			if String(anim.track_get_path(i)).ends_with(path):
				match anim.track_get_type(i):
					Animation.TYPE_ROTATION_3D: t = i
					Animation.TYPE_SCALE_3D: s = i
					Animation.TYPE_POSITION_3D: c.move = i if bones.get_bone_name(b) == "hips" else c.move
		c.turn.append(t)
		c.size.append(s)
	for i in anim.get_track_count():
		if anim.track_get_type(i) == Animation.TYPE_BLEND_SHAPE and not String(anim.track_get_path(i)).to_lower().contains("_coat_"):
			var k := ["blink", "mouth_open", "smile"].find(String(anim.track_get_path(i)).get_slice(":", 1))
			if k >= 0:
				c.face[k] = i
	# The scripts that make them begin at the first frame, not at nought: then that one is the same as the last.
	var off := 0.0
	for b in c.turn.size():
		var t := c.turn[b]
		if t >= 0:
			off = maxf(off, anim.rotation_track_interpolate(t, 1.0 / 30.0).angle_to(anim.rotation_track_interpolate(t, anim.length)))
	c.from = 1.0 / 30.0 if off < 0.02 else 0.0
	c.long = anim.length - c.from
	return c

## The points of the skin that go with these bones.
func _skin(on: Array) -> PackedVector3Array:
	var s := near_mesh.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = s[Mesh.ARRAY_VERTEX]
	var ids: PackedInt32Array = s[Mesh.ARRAY_BONES]
	var w: PackedFloat32Array = s[Mesh.ARRAY_WEIGHTS]
	var per := ids.size() / v.size()
	var skin := near_mesh.skin
	var ours := {}
	for bind in skin.get_bind_count():
		var b := bones.find_bone(skin.get_bind_name(bind)) if skin.get_bind_name(bind) != &"" else skin.get_bind_bone(bind)
		ours[bind] = b in on
	var out := PackedVector3Array()
	for p in v.size():
		var much := 0.0
		for j in per:
			if ours[ids[p * per + j]]:
				much += w[p * per + j]
		if much > 0.8:
			out.append(v[p])
	return out

## How a hand lies at rest: which way its thumb, its fingers and its palm face. Read from the skin on it.
func _palm(k: Make, i: int) -> Basis:
	var side: String = "LR"[i]
	var a: int = k.bone["hand_" + side]
	var b: int = k.bone["fingers_" + side]
	var fingers := (k.at[b] - k.at[a]).normalized()
	var x := fingers.cross(Vector3.UP if absf(fingers.y) < 0.9 else Vector3.RIGHT).normalized()
	var y := fingers.cross(x)
	var pts := PackedVector3Array()
	for p in _skin([a, b]):
		var d := p - k.at[a]
		pts.append(Vector3(d.dot(x), d.dot(y), d.dot(fingers)))
	if pts.size() < 8:
		return Basis(x, fingers, x.cross(fingers))
	# The hand is widest across the knuckles.
	var best := 0.0
	var wide := x
	for j in 36:
		var t := PI * j / 36.0
		var lo := INF
		var hi := -INF
		for p in pts:
			if p.z > 0.05 and p.z < 0.13:
				var u := p.x * cos(t) + p.y * sin(t)
				lo = minf(lo, u)
				hi = maxf(hi, u)
		if hi - lo > best:
			best = hi - lo
			wide = x * cos(t) + y * sin(t)
	# The thumb stands out on one side of the palm, short of the fingers.
	var lo := 0.0
	var hi := 0.0
	for p in pts:
		if p.z > 0.02 and p.z < 0.1:
			var u := p.x * wide.dot(x) + p.y * wide.dot(y)
			lo = minf(lo, u)
			hi = maxf(hi, u)
	var thumb := wide if hi > -lo else -wide
	return _hand(thumb, fingers, i)

## Thumb, fingers and palm of a left (0) or right (1) hand.
static func _hand(thumb: Vector3, fingers: Vector3, i: int) -> Basis:
	var t := thumb.slide(fingers).normalized()
	return Basis(t, fingers, t.cross(fingers) if i == 1 else fingers.cross(t))

## Follow both ankles through one step of the walk.
func _paths(k: Make) -> void:
	var c: Clip = k.clips.walk
	var far := 0.0
	for j in PATH:
		var t := c.at(float(j) / PATH)
		for i in 2:
			var p := Vector3.ZERO
			var q := Quaternion()
			for part: String in ["root", "hips", "thigh_" + "LR"[i], "shin_" + "LR"[i], "foot_" + "LR"[i]]:
				var b: int = k.bone[part]
				var move: Vector3 = c.anim.position_track_interpolate(c.move, t) if part == "hips" and c.move >= 0 else k.arm[b]
				p += q * move
				q *= c.anim.rotation_track_interpolate(c.turn[b], t) if c.turn[b] >= 0 else k.rest[b]
			k.foot[i].append(p)
			k.tread[i].append(q)
	# On the ground it goes straight back at one speed. That gives the true pace, whatever the file of numbers says.
	for i in 2:
		var back := PackedFloat32Array()
		for j in PATH:
			back.append((k.foot[i][j].z - k.foot[i][(j + 1) % PATH].z) * PATH / c.long)
		var sorted := back.duplicate()
		sorted.sort()
		var speed := sorted[int(PATH * 0.7)]
		var most := 0
		for j in PATH:           # the longest run of standing still
			var n := 0
			while n < PATH and back[(j + n) % PATH] > speed * 0.6:
				n += 1
			if n > most:
				most = n
				k.plant[i] = Vector2(float(j) / PATH, float(n) / PATH)
		var start: int = roundi(k.plant[i].x * PATH)
		var a: Vector3 = k.foot[i][start % PATH]
		var b: Vector3 = k.foot[i][(start + most) % PATH]
		var flat := PackedFloat32Array()      # the ankle goes slower while the foot rolls; most of the time it is flat
		for n in most:
			flat.append(back[(start + n) % PATH])
		flat.sort()
		k.walk += flat[flat.size() / 2] * 0.5
		k.mid += (a.z + b.z) * 0.25
		far = maxf(far, (a.z - b.z) * 0.5)
	var leg: float = k.arm[k.bone.shin_L].length() + k.arm[k.bone.foot_L].length()
	k.reach = clampf(leg * 0.4 / far, 1.0, 1.35)

# ---- every frame ----

func coat(on: bool) -> void:
	for n in coats:
		n.visible = on

func coated() -> bool:
	return coats.is_empty() or coats[0].visible

## `away` is how far off you are; `eyes` where you look from, in the world.
func step(dt: float, away: float, eyes: Vector3) -> void:
	var g := smoothstep(0.0, 1.0, folk.gait as float)
	var now := folk.position
	var went := Vector2(now.x - last.x, now.z - last.z).length() if last != Vector3.INF else 0.0
	if went > 0.6 + dt * 4.0 or last == Vector3.INF:             # put somewhere else
		went = 0.0
		held = [Vector3.INF, Vector3.INF]
		rolled = [null, null]
	last = now
	pace = lerpf(pace, went / maxf(dt, 0.001), 1.0 - exp(-dt * 8.0))
	var longer := clampf(sqrt(pace / maxf(make.walk, 0.1)), 0.6, make.reach) if make.walk > 0.0 else 1.0
	if make.clips.has("walk"):
		round_ = fposmod(round_ + went / maxf(make.walk * make.clips.walk.long * longer, 0.05), 1.0)
	idle = fposmod(idle + dt / (make.clips.idle.long if make.clips.has("idle") else 8.0), 1.0)
	telling = move_toward(telling, 1.0 if folk.talk > 0.35 else 0.0, dt * 4.0)
	if telling > 0.0 and make.clips.has("talk"):
		words = fposmod(words + dt / make.clips.talk.long, 1.0)
	elif telling == 0.0:
		words = 0.0
	_mix(g)
	if make.bone.has("foot_L") and away < NEAR:
		_bend(dt, g, longer, away, eyes)
		_put(true)
	else:
		held = [Vector3.INF, Vector3.INF]
		rolled = [null, null]
		_put(false)
	if near_mesh and away < 14.0 and not shapes.is_empty():
		_features(dt)

func _turn(c: Clip, b: int, t: float) -> Quaternion:
	return c.anim.rotation_track_interpolate(c.turn[b], t) if c.turn[b] >= 0 else make.rest[b]

## The three clips together, each bone against its parent.
func _mix(g: float) -> void:
	var a: Clip = make.clips.get("idle")
	var w: Clip = make.clips.get("walk")
	var s: Clip = make.clips.get("talk") if telling > 0.0 else null
	var ta := a.at(idle) if a else 0.0
	var tw := w.at(round_) if w else 0.0
	var ts := s.at(words) if s else 0.0
	var hips: int = make.bone.get("hips", -1)
	var head: int = make.bone.get("head", -1)
	for b in lq.size():
		var q := make.rest[b]
		if a and g < 1.0:
			q = _turn(a, b, ta)
		if s:
			var much := telling * (1.0 if b == head else 1.0 - g)
			if much > 0.0 and b > hips:
				q = q.slerp(_turn(s, b, ts), much)
		if w and g > 0.0:
			var to := _turn(w, b, tw)
			q = to if g >= 1.0 and not (s and b == head) else q.slerp(to, g if b != head else g * (1.0 - 0.6 * telling))
		lq[b] = q
		var z := Vector3.ONE
		if a and a.size[b] >= 0 and g < 1.0:
			z = z.lerp(a.anim.scale_track_interpolate(a.size[b], ta), 1.0 - g)
		size_[b] = z
	if hips >= 0:
		var p := make.arm[hips]
		if a and a.move >= 0:
			p = a.anim.position_track_interpolate(a.move, ta)
		if w and w.move >= 0:
			p = p.lerp(w.anim.position_track_interpolate(w.move, tw), g)
		go[hips] = p

func _put(bent: bool) -> void:
	var hips: int = make.bone.get("hips", -1)
	if bent:
		for b in lq.size():
			var p := make.parent[b]
			lq[b] = (gq[p].inverse() * gq[b]) if p >= 0 else gq[b]
		var up := make.parent[hips]
		go[hips] = gq[up].inverse() * (go[hips] - go[up])
	for b in lq.size():
		bones.set_bone_pose_rotation(b, lq[b])
		if size_[b] != Vector3.ONE:
			bones.set_bone_pose_scale(b, size_[b])
	if hips >= 0:
		bones.set_bone_pose_position(hips, go[hips])

## Work out where bones are, from `b` on, when those before it are known.
func _on(b: int) -> void:
	var p := make.parent[b]
	gq[b] = gq[p] * lq[b]
	go[b] = go[p] + gq[p] * make.arm[b]

func _bend(dt: float, g: float, longer: float, away: float, eyes: Vector3) -> void:
	var here := bones.global_transform.affine_inverse()
	var k := make.bone
	var work := 1.0 if folk.rod and folk.wade and not folk.moving() else 0.0
	labour = move_toward(labour, work, dt * 2.5)
	bow = lerpf(bow, clampf(folk.lean, 0.0, 1.0), 1.0 - exp(-dt * 4.0))
	var thrust: float = maxf(0.0, sin(folk.beat * 2.6)) * labour
	var wading: float = g if folk.wade else 0.0

	# Hips first, then the feet, then hips again if a leg will not reach.
	var hips: int = k.hips
	gq[0] = lq[0]
	go[0] = Vector3.ZERO
	gq[hips] = gq[0] * lq[hips]
	go[hips] += Vector3(0, -0.03 * labour - 0.02 * thrust - 0.05 * bow, 0.05 * thrust - 0.03 * labour - 0.06 * bow)
	var feet := _feet(dt, longer, wading)
	var low := 0.0
	for i in 2:
		var top := go[hips] + gq[hips] * make.arm[k["thigh_" + "LR"[i]]]
		var leg := (make.arm[k["shin_" + "LR"[i]]].length() + make.arm[k["foot_" + "LR"[i]]].length()) * 0.998
		var to: Vector3 = feet[i].origin
		var flat := Vector2(to.x - top.x, to.z - top.z).length()
		low = maxf(low, top.y - to.y - sqrt(maxf(0.0, leg * leg - flat * flat)))
	go[hips].y -= minf(low, 0.22)

	# The trunk leans into the work and turns a little to whoever is near.
	_heed(dt, here, away, eyes, g)
	var held_: float = maxf(gripping[0], gripping[1])
	var lean: float = 0.2 * labour + 0.14 * thrust + 0.5 * bow + 0.06 * wading
	var toward := Vector3.ZERO                 # the middle of what the hands are on
	for i in 2:
		if gripping[i] > 0.0 and is_instance_valid(grips[i][0]):
			toward += here * (grips[i][0] as Node3D).to_global(grips[i][1]) * 0.5
	aside = lerpf(aside, clampf(atan2(toward.x, maxf(toward.z, 0.25)) * 0.65, -0.6, 0.6), 1.0 - exp(-dt * 5.0))
	var twist: float = aside * held_ + turned * regard * (1.0 - held_)
	for b in range(hips + 1, lq.size()):
		_on(b)
		if b == k.spine or b == k.chest:
			gq[b] = Quaternion(Vector3.UP, twist * 0.5) * Quaternion(Vector3.RIGHT, lean * 0.5) * gq[b]
	if held_ > 0.0:
		for b in size_.size():
			size_[b] = size_[b].lerp(Vector3.ONE, held_)
	for i in 2:
		var s: String = "LR"[i]
		var a: int = k["thigh_" + s]
		var knee := go[k["shin_" + s]] - go[a]
		var pole := knee.slide((go[k["foot_" + s]] - go[a]).normalized()) * 3.0 + gq[hips] * make.whole[hips].inverse() * Vector3(0.1 if i == 0 else -0.1, 0, 0.4)
		_limb(a, k["shin_" + s], k["foot_" + s], feet[i].origin, pole)
		gq[k["foot_" + s]] = feet[i].basis.get_rotation_quaternion()
	_hands(dt, here)
	_look(lean)

## Two bones reach for `to`, bending towards `pole`; `much` of the way there from how the clips have them.
func _limb(a: int, b: int, c: int, to: Vector3, pole: Vector3, much := 1.0) -> void:
	var u := make.at[b] - make.at[a]
	var l := make.at[c] - make.at[b]
	var joint := Body.elbow(go[a], to, u.length(), l.length(), pole)
	var u1 := joint - go[a]
	var l1 := to - joint
	var hinge := u1.cross(to - go[a])
	gq[a] = gq[a].slerp(Quaternion(Body.turn(u, make.hinge[a], u1, hinge)) * make.whole[a], much)
	gq[b] = gq[b].slerp(Quaternion(Body.turn(l, make.hinge[a], l1, hinge)) * make.whole[b], much)
	go[b] = go[a] + gq[a] * make.arm[b]
	go[c] = go[b] + gq[b] * make.arm[c]

# ---- feet ----

func _yaw() -> float:
	return folk.rotation.y

## Where both feet are to be. A foot on the ground stays there until its turn to be lifted.
func _feet(dt: float, longer: float, wading: float) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var there := bones.global_transform
	var walking: bool = folk.moving() and make.walk > 0.0
	if walking and not walked and held[0] != Vector3.INF:        # set off with whichever foot is behind, already in the air
		var behind := 0 if (there.affine_inverse() * (held[0] as Vector3)).z < (there.affine_inverse() * (held[1] as Vector3)).z else 1
		round_ = fposmod(make.plant[behind].x + make.plant[behind].y * 0.5 + 0.5, 1.0)
	walked = walking
	for i in 2:
		var b: int = make.bone["foot_" + "LR"[i]]
		var rest := make.at[b]
		var goal := Vector3(rest.x, rest.y, rest.z)
		var tread := make.whole[b]
		var side := 1.0 if i == 0 else -1.0
		goal += Vector3(side * 0.05, 0, side * 0.15) * labour + Vector3(side * 0.03, 0, -side * 0.1) * bow
		var lift := 0.0
		if walking:
			var u := round_ * PATH
			var j := int(u) % PATH
			goal = (make.foot[i][j] as Vector3).lerp(make.foot[i][(j + 1) % PATH], u - floorf(u))
			tread = (make.tread[i][j] as Quaternion).slerp(make.tread[i][(j + 1) % PATH], u - floorf(u))
			lift = goal.y - rest.y
			goal.z = make.mid + (goal.z - make.mid) * longer
			var plant: Vector2 = make.plant[i]
			var since := fposmod(round_ - plant.x, 1.0)
			var stands: bool = since < plant.y
			var ideal := there * goal
			var astray: bool = held[i] == Vector3.INF or Vector2(held[i].x - ideal.x, held[i].z - ideal.z).length() > 0.5 * longer
			if astray and mend[i] == 0.0:
				mend[i] = 1.0
				lost[i] = Vector3.ZERO if held[i] == Vector3.INF else held[i] - ideal
				from_yaw[i] = held_yaw[i]
			if mend[i] > 0.0:
				mend[i] = maxf(0.0, mend[i] - dt / 0.25)
				var t := smoothstep(0.0, 1.0, mend[i])
				held[i] = ideal + lost[i] * t
				held_yaw[i] = lerp_angle(_yaw(), from_yaw[i], t)
				lift = maxf(lift, 0.06 * sin(PI * mend[i]))
				down[i] = stands and mend[i] == 0.0
				if not stands:
					from_[i] = Vector3.ZERO
					step_[i] = 0.0
				else:
					step_[i] = 1.0
			elif stands:
				step_[i] = 1.0
				if not down[i]:            # it has just come down
					held[i] = ideal
					held_yaw[i] = _yaw()
				down[i] = true
			else:
				var u1 := (since - plant.y) / (1.0 - plant.y)
				if down[i]:                # it has just been lifted: whatever it is out by goes as it swings
					from_[i] = held[i] - ideal
					from_yaw[i] = held_yaw[i]
					step_[i] = u1
				down[i] = false
				lift = (lift + 0.09 * wading * sin(PI * u1)) * minf(1.0, folk.gait * 1.5)
				var t := smoothstep(step_[i], lerpf(step_[i], 1.0, 0.85), u1)
				held[i] = ideal + from_[i] * (1.0 - t)
				held_yaw[i] = lerp_angle(from_yaw[i], _yaw(), t)
		else:
			mend[i] = 0.0
			var ideal := there * goal
			if not down[i]:            # stopped with this foot in the air: it goes on to where he stands
				step_[i] = 0.5
				from_[i] = held[i] * 2.0 - ideal
				from_yaw[i] = held_yaw[i]
			if held[i] == Vector3.INF:
				held[i] = ideal
				held_yaw[i] = _yaw()
				step_[i] = 1.0
			var off := Vector2(held[i].x - ideal.x, held[i].z - ideal.z).length()
			if step_[i] >= 1.0 and step_[1 - i] >= 1.0 and (off > 0.05 or absf(angle_difference(held_yaw[i], _yaw())) > 0.3):
				step_[i] = 0.0
				from_[i] = held[i]
				from_yaw[i] = held_yaw[i]
			if step_[i] < 1.0:
				step_[i] = minf(1.0, step_[i] + dt / 0.32)
				var t := smoothstep(0.0, 1.0, step_[i])
				held[i] = (from_[i] as Vector3).lerp(ideal, t)
				held_yaw[i] = lerp_angle(from_yaw[i], _yaw(), t)
				lift = 0.055 * sin(PI * step_[i])
			down[i] = true
		var p: Vector3 = held[i]
		p.y = there.origin.y + clampf(folk.land.height(p.x, p.z) - there.origin.y, -0.3, 0.3)
		p = there.affine_inverse() * p
		p.y += rest.y + lift
		var way := Quaternion(Vector3.UP, held_yaw[i]) * tread          # in the world, and never round in a snap
		if rolled[i] is Quaternion:
			var by := (rolled[i] as Quaternion).angle_to(way)
			if by > dt * ROLL:
				way = (rolled[i] as Quaternion).slerp(way, dt * ROLL / by)
		rolled[i] = way
		out.append(Transform3D(Basis(Quaternion(Vector3.UP, -_yaw()) * way), p))
	return out

# ---- hands ----

## A hand on something: [what, where on it, which way the thumb points, where the palm faces or nought, how thick].
func _hands(dt: float, here: Transform3D) -> void:
	for i in 2:
		var want: Array = folk.grip(i)
		if want:
			grips[i] = want
		gripping[i] = move_toward(gripping[i], 1.0 if want else 0.0, dt * 3.5)
		if gripping[i] == 0.0 or grips[i].is_empty() or not is_instance_valid(grips[i][0]):
			gripping[i] = 0.0
			knuckles[i] = Vector3.ZERO
			wrung[i] = 0.0
			continue
		var much := smoothstep(0.0, 1.0, gripping[i])
		var s: String = "LR"[i]
		var a: int = make.bone["upperarm_" + s]
		var b: int = make.bone["forearm_" + s]
		var c: int = make.bone["hand_" + s]
		var on: Transform3D = here * (grips[i][0] as Node3D).global_transform
		var at: Vector3 = on * (grips[i][1] as Vector3)
		var thumb := (on.basis * (grips[i][2] as Vector3)).normalized()
		var thick: float = grips[i][4]
		var out := 1.0 if i == 0 else -1.0
		var pole := Vector3(out, -0.6, -0.5)
		var fingers: Vector3
		if grips[i][3] != Vector3.ZERO:
			var palm: Vector3 = (on.basis * (grips[i][3] as Vector3)).slide(thumb).normalized()
			fingers = palm.cross(thumb) if i == 1 else thumb.cross(palm)
		else:
			var joint := Body.elbow(go[a], at, (go[b] - go[a]).length(), (go[c] - go[b]).length(), pole)
			fingers = (at - joint).slide(thumb).normalized()
			if knuckles[i] != Vector3.ZERO:
				fingers = (knuckles[i] as Vector3).lerp(fingers, 1.0 - exp(-dt * 8.0)).slide(thumb).normalized()
			knuckles[i] = fingers
		var frame := _hand(thumb, fingers, i)
		var wrist := at - fingers * make.arm[make.bone["fingers_" + s]].length() * 0.95 - frame.z * (thick + 0.012)
		# Short in the arm: slide the hand along what it holds until it comes within reach.
		var span := (make.arm[b].length() + make.arm[c].length()) * 0.97
		var along := (wrist - go[a]).dot(thumb)
		var off := (wrist - go[a]).slide(thumb).length()
		if off < span and (wrist - go[a]).length() > span:
			wrist += thumb * (signf(along) * sqrt(span * span - off * off) - along)
		var hand := Quaternion(frame * (make.hand[i] as Basis).transposed()) * make.whole[c]
		var was := gq[c]
		_limb(a, b, c, wrist, pole, much)
		hand = was.slerp(hand, much)
		# Half of the turn of the wrist is made by the forearm.
		var axis := (go[c] - go[b]).normalized()
		var over := hand * make.whole[c].inverse() * (gq[b] * make.whole[b].inverse()).inverse()
		var d := Vector3(over.x, over.y, over.z).dot(axis)
		var roll := wrapf(2.0 * atan2(d, over.w), -PI, PI)
		wrung[i] = lerpf(wrung[i], roll * 0.5 * smoothstep(PI, 2.0, absf(roll)), 1.0 - exp(-dt * 12.0))
		gq[b] = Quaternion(axis, wrung[i]) * gq[b]
		gq[c] = hand
		var f: int = make.bone["fingers_" + s]
		_on(f)
		var hinge := hand * make.whole[c].inverse() * (make.hand[i] as Basis).x
		gq[f] = Quaternion(hinge, (1.0 if i == 1 else -1.0) * (1.7 if thick < 0.04 else 0.7) * much) * gq[f]

# ---- eyes, head and chest ----

func _heed(dt: float, here: Transform3D, away: float, eyes: Vector3, g: float) -> void:
	if eyes == Vector3.INF:
		regard = 0.0
		return
	var to := here * eyes - Vector3(0, make.at[make.bone.eye_L].y, 0)
	var yaw := atan2(to.x, to.z)
	var sees := away < 5.0 and absf(yaw) < 1.95 and labour < 0.5
	glance -= dt
	if glance < -1.1:                # nobody stares for ever
		glance = randf_range(3.5, 9.0) * (2.0 if telling > 0.0 else 1.0)
	regard = move_toward(regard, 1.0 if sees else 0.0, dt * 1.6)
	var want := Vector2(clampf(yaw, -0.87, 0.87), clampf(atan2(to.y, Vector2(to.x, to.z).length()), -0.4, 0.3))
	if g > 0.5:
		want.x = clampf(want.x, -0.6, 0.6)
	if glance < 0.0 and telling < 0.5:
		want += Vector2(0.16 * signf(sin(folk.beat)), -0.12)
	gaze = gaze.lerp(want if sees else gaze, 1.0 - exp(-dt * 3.2))
	eye = eye.lerp(want if glance < 0.0 else Vector2(yaw, atan2(to.y, Vector2(to.x, to.z).length())), 1.0 - exp(-dt * 16.0))
	turned = lerpf(turned, clampf(want.x * 0.25, -0.21, 0.21), 1.0 - exp(-dt * 1.4))

## The head was turned by the clips; bring it round to where it should look, and the eyes the rest of the way.
func _look(lean: float) -> void:
	var neck: int = make.bone.neck
	var head: int = make.bone.head
	var way := gq[head] * make.whole[head].inverse() * make.face
	var much := smoothstep(0.0, 1.0, regard)
	var yaw := atan2(way.x, way.z)
	var pitch := asin(clampf(way.y, -1.0, 1.0))
	var to := Vector2(lerpf(yaw, gaze.x, much), lerpf(pitch + lean * 0.75 * (1.0 - labour * 0.6), gaze.y, much))
	var right := Vector3(cos(to.x), 0, -sin(to.x))
	var over := Quaternion(right, -(to.y - pitch)) * Quaternion(Vector3.UP, angle_difference(yaw, to.x))
	var loose := gq[head]
	gq[neck] = Quaternion().slerp(over, 0.45) * gq[neck]
	go[head] = go[neck] + gq[neck] * make.arm[head]
	gq[head] = over * loose
	way = over * way
	for i in 2:
		var e: int = make.bone["eye_" + "LR"[i]]
		_on(e)
		if much > 0.0:
			var level := gq[head] * make.rest[e]           # as at rest, then round to you, as far as an eye goes
			var from := gq[head] * make.whole[head].inverse() * (make.gaze[i] as Vector3)
			var at := Vector3(sin(eye.x) * cos(eye.y), sin(eye.y), cos(eye.x) * cos(eye.y))
			at = way.slerp(at, minf(1.0, 0.45 / maxf(way.angle_to(at), 0.001)))
			gq[e] = gq[e].slerp(Quaternion(from, at) * level, much)

func _features(dt: float) -> void:
	blink -= dt
	if blink < -0.2:
		blink = randf_range(1.6, 5.5) if randf() > 0.15 else 0.12
	var shut := clampf(1.0 - absf(blink + 0.09) / 0.07, 0.0, 1.0)
	var s: Clip = make.clips.get("talk")
	var a: Clip = make.clips.get("idle")
	var open := 0.0
	var smile := 0.0
	if a and a.face[2] >= 0:
		smile = a.anim.blend_shape_track_interpolate(a.face[2], a.at(idle))
	if s and telling > 0.0:
		if s.face[1] >= 0:
			open = s.anim.blend_shape_track_interpolate(s.face[1], s.at(words)) * telling
		if s.face[2] >= 0:
			smile = lerpf(smile, s.anim.blend_shape_track_interpolate(s.face[2], s.at(words)), telling)
	for it: Array in [["blink", shut], ["mouth_open", open], ["smile", smile]]:
		if shapes.has(it[0]):
			near_mesh.set_blend_shape_value(shapes[it[0]], it[1])
