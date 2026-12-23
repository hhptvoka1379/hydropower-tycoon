extends Node3D
## Makes the world solid: a patch of ground that follows you, the buildings, and whatever Land lists.

const SIZE := 81             # points along one side of the patch, a metre apart

var land: Node3D
var ground: CollisionShape3D
var middle := Vector2(INF, INF)

func _ready() -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 1
	add_child(b)
	ground = CollisionShape3D.new()
	ground.shape = HeightMapShape3D.new()
	ground.shape.map_width = SIZE
	ground.shape.map_depth = SIZE
	b.add_child(ground)
	if land.has_method("solids"):
		for s: Dictionary in land.solids():
			var c := CollisionShape3D.new()
			c.shape = s.shape
			c.transform = s.transform
			b.add_child(c)

## The ground's height at every whole metre, w by d of them from x0, z0. The valley has these worked out, a row
## at a time is quick, and only the first jam's ground must be asked for point by point (see `height` in land.gd).
func _patch(x0: int, z0: int, w: int, d: int) -> PackedFloat32Array:
	var h := PackedFloat32Array()
	var high: PackedFloat32Array = land.high
	var site: float = land.layout.jam[1]
	for z in range(z0, z0 + d):
		if x0 < land.X0 or x0 + w >= land.X0 + land.W or z < land.Z0 or z >= land.Z0 + land.D - 1:
			for x in range(x0, x0 + w):
				h.append(land.height(x, z))
			continue
		var k: int = (z - land.Z0) * land.W + x0 - land.X0
		h.append_array(high.slice(k, k + w))
		if z > site - 5.0 and z < site + 10.0:
			for x in range(maxi(x0, -9), mini(x0 + w, 10)):
				h[(z - z0) * w + x - x0] = land.height(x, z)
	return h

func _stretch(on: Node, x0: int, z0: int, w: int, d: int) -> void:
	var c := CollisionShape3D.new()
	c.shape = HeightMapShape3D.new()
	c.shape.map_width = w
	c.shape.map_depth = d
	c.shape.map_data = _patch(x0, z0, w, d)
	c.position = Vector3(x0 + (w - 1) * 0.5, 0, z0 + (d - 1) * 0.5)
	on.add_child(c)

func _bed() -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = 4
	add_child(b)
	return b

## What timber from the jams further up lies on: from each jam to where the stream lets it lie, and its pile.
func beds(sites: Array) -> void:
	for s: Node3D in sites:
		if s.how.has("catch"):
			_stretch(_bed(), int(s.at.x) - 31, int(s.at.y) - 14, 63, int(s.how.catch) + 35)

## What timber lies on and lodges against, near you or not: the length of the stream, and the mill wheel.
func bed(wheel: Vector3) -> void:
	var b := _bed()
	_stretch(b, -23, -25, 47, 81)
	var c := CollisionShape3D.new()
	c.shape = CylinderShape3D.new()
	c.shape.radius = 2.4
	c.shape.height = 1.1
	c.rotation.z = PI * 0.5
	c.position = wheel
	b.add_child(c)

func follow(p: Vector3) -> void:
	var m := Vector2(snappedf(p.x, 1.0), snappedf(p.z, 1.0))
	if m.distance_to(middle) < 18.0:
		return
	middle = m
	ground.shape.map_data = _patch(int(m.x) - SIZE / 2, int(m.y) - SIZE / 2, SIZE, SIZE)
	ground.position = Vector3(m.x, 0, m.y)

## One solid shape from every piece of a building bigger than a pot.
func wall(root: Node3D, leave: Array) -> void:
	var faces := PackedVector3Array()
	_gather(root, leave, faces)
	if faces.is_empty():
		return
	var s := ConcavePolygonShape3D.new()
	s.backface_collision = true
	s.set_faces(faces)
	var c := CollisionShape3D.new()
	c.shape = s
	var b := StaticBody3D.new()
	b.collision_layer = 1
	b.add_child(c)
	add_child(b)

func _gather(n: Node, leave: Array, faces: PackedVector3Array) -> void:
	if n in leave or n is Label3D:
		return
	if n is MeshInstance3D and n.mesh:
		var box: AABB = n.global_transform * n.get_aabb()
		if box.get_longest_axis_size() > 0.7:
			for v: Vector3 in n.mesh.get_faces():
				faces.append(n.global_transform * v)
	for c in n.get_children():
		_gather(c, leave, faces)
