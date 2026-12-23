extends Node3D
## A sheet held in both hands: the broadside of keys, or the map you are drawing.

const Shape := preload("res://scripts/shape.gd")
const N := 60

var sheet: MeshInstance3D
var chart: MeshInstance3D
var seen: Image
var seen_tex: ImageTexture
var layout: Dictionary
var up := {"sheet": 0.0, "map": 0.0}
var last := Vector2i(-1, -1)

func setup(layout_: Dictionary) -> void:
	layout = layout_
	seen = Image.create(N, int(N * layout.map.h / layout.map.w), false, Image.FORMAT_L8)
	seen_tex = ImageTexture.create_from_image(seen)
	sheet = _page(0.5, 0.7, "sheet")
	chart = _page(0.84, 0.63, "map")
	chart.material_override.set_shader_parameter("seen", seen_tex)
	chart.material_override.set_shader_parameter("is_map", true)

func _page(w: float, h: float, art: String) -> MeshInstance3D:
	var p := PlaneMesh.new()
	p.size = Vector2(w, h)
	p.orientation = PlaneMesh.FACE_Z
	p.subdivide_width = 24
	p.subdivide_depth = 24
	var m := ShaderMaterial.new()
	m.shader = load("res://scripts/paper.gdshader")
	m.set_shader_parameter("ink", load("res://art/%s.png" % art))
	m.set_shader_parameter("paper", load("res://art/paper.png"))
	m.set_shader_parameter("half_size", Vector2(w, h) * 0.5)
	var i := MeshInstance3D.new()
	i.mesh = p
	i.material_override = m
	i.visible = false
	i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(i)
	return i

func uv(p: Vector3) -> Vector2:
	return Vector2((p.x - layout.map.x0) / layout.map.w, (p.z - layout.map.z0) / layout.map.h)

## Draw in what can be seen from here.
func walk(p: Vector3) -> void:
	var u := uv(p)
	chart.material_override.set_shader_parameter("me", u)
	var c := Vector2i(u * Vector2(seen.get_size()))
	if c == last:
		return
	last = c
	for x in range(c.x - 8, c.x + 9):
		for y in range(c.y - 8, c.y + 9):
			if x < 0 or y < 0 or x >= seen.get_width() or y >= seen.get_height():
				continue
			var k := clampf(1.5 - Vector2(x - c.x, y - c.y).length() / 5.5, 0.0, 1.0)
			if k > seen.get_pixel(x, y).r:
				seen.set_pixel(x, y, Color(k, k, k))
	seen_tex.update(seen)

func drawn() -> float:
	var t := 0.0
	for x in seen.get_width():
		for y in seen.get_height():
			t += seen.get_pixel(x, y).r
	return t / (seen.get_width() * seen.get_height())

func step(dt: float, which: String) -> void:
	for k in up:
		up[k] = move_toward(up[k], 1.0 if which == k else 0.0, dt * 4.0)
		var page := sheet if k == "sheet" else chart
		var t := ease(up[k], 0.4)
		page.visible = up[k] > 0.01
		page.position = Vector3(0, lerpf(-0.9, 0.0 if k == "sheet" else -0.03, t), -0.62 if k == "sheet" else -0.66)
		page.rotation.x = lerpf(-1.2, -0.12 if k == "sheet" else -0.3, t)
		page.material_override.set_shader_parameter("open", t)
