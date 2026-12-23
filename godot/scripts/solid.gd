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

## What timber lies on and lodges against, near you or not: the length of the stream, and the mill wheel.
func bed(wheel: Vector3) -> void:
	var b := StaticBody3D.new()
	b.collision_layer = 4
	add_child(b)
	var c := CollisionShape3D.new()
	c.shape = HeightMapShape3D.new()
	c.shape.map_width = 47
	c.shape.map_depth = 81
	var h := PackedFloat32Array()
	for k in 81:
		for i in 47:
			h.append(land.height(i - 23.0, k - 25.0))
	c.shape.map_data = h
	c.position.z = 15.0
	b.add_child(c)
	c = CollisionShape3D.new()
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
	var h := PackedFloat32Array()
	h.resize(SIZE * SIZE)
	var half := (SIZE - 1) * 0.5
	for k in SIZE:
		for i in SIZE:
			h[k * SIZE + i] = land.height(m.x + i - half, m.y + k - half)
	ground.shape.map_data = h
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
