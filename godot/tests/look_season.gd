extends SceneTree
## The same places on different days, at dawn, noon and dusk: from cold spring into hay time.
## Run: godot --path godot --windowed --resolution 960x600 -s res://tests/look_season.gd -- <folder> [jam corn ...] [day=1,4,7,10] [hour=6.2,12,19] [healed]
## "healed": both meadows by the first jam as they are once its stream has run some days.

const VIEWS := {      # x, z, look at, metres above your eyes
	"jam": [9.6, 8.5, Vector3(-2, 0.4, -8), 0],
	"dry": [-26.0, 24.0, Vector3(-70, 0.6, 30), 0],
	"corn": [150.0, 78.0, Vector3(172, 12.0, 92), 0],
	"mill": [8.0, 226.0, Vector3(-18, 2.0, 262), 0],
	"crossing": [20.0, 18.0, Vector3(70, 2.6, 40), 0],
	"wood": [0.0, -80.0, Vector3(-6, 1.5, -108), 0],
	"hedge": [88.0, 70.0, Vector3(94, 6.5, 78), 0],
	"orchard": [0.0, 0.0, Vector3.ZERO, 0],      # wherever the sheet has one
	"meadow": [0.0, 0.0, Vector3.ZERO, 0],
	"stream": [0.8, 12.0, Vector3(1.0, -0.4, 30), 0],
	"above": [60.0, 120.0, Vector3(-20, 0.0, -60), 70],
	"lookout": [-211.0, -72.0, Vector3(60, 0.0, 60), 0],
	"folk": [0.0, 0.0, Vector3.ZERO, 0],
	"breath": [0.0, 0.0, Vector3.ZERO, 0],        # close beside whoever it is, every puff held half out
	"horse": [0.0, 0.0, Vector3.ZERO, 0],
	"midges": [0.0, 0.0, Vector3.ZERO, 0],
}
var m: Node3D

func _initialize() -> void:
	_go.call_deferred()

func _numbers(a: PackedStringArray, name_: String, other: Array) -> Array:
	for w in a:
		if w.begins_with(name_ + "="):
			return Array(w.get_slice("=", 1).split(",")).map(func(s: String) -> float: return float(s))
	return other

func _go() -> void:
	var a := OS.get_cmdline_user_args()
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	m.set_physics_process(false)
	m.set_process(false)
	m.swap("")
	m.hands.visible = false
	if "healed" in a:
		m.tale.tell("running", {jam = 0})
		m.tale.kept.ran = -9.0
		m.place.sites[0].opened = true
	var puff: Shader = m.weather.breath.multimesh.mesh.material.shader
	if "breath" in a or "horse" in a:
		puff.code = puff.code.replace("fract(TIME / 3.6 + INSTANCE_CUSTOM.x) * 1.9", "0.35")
	var names := Array(a.slice(1)).filter(func(w: String) -> bool: return VIEWS.has(w))
	for name_: String in names if names else ["jam", "dry", "corn", "mill"]:
		var v: Array = _place(name_)
		m.pos = Vector3(v[0], m.land.height(v[0], v[1]) + v[3], v[1])
		var d: Vector3 = v[2] - (m.pos + Vector3(0, m.player.eye, 0))
		m.yaw = atan2(-d.x, -d.z)
		m.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		for day: float in _numbers(a, "day", [1, 4, 7, 10]):
			m.tale.day = int(day)
			for hour: float in _numbers(a, "hour", [6.2, 12.0, 19.0]):
				m.weather.looked = 0.0
				var f: Node3D = {breath = m.place.tomas, horse = m.place.horse}.get(name_)
				for i in (80 if f else 14):
					m.hour = hour
					if f:
						var face: Vector3 = f.global_position + Vector3(0, 1.55, 0) - f.global_basis.z.normalized() * (1.5 if name_ == "horse" else 0.3)
						m.pos = face + f.global_basis.x.normalized() * (3.0 if name_ == "horse" else 1.3) - Vector3(0, 1.6, 0)
						m.yaw = atan2(m.pos.x - face.x, m.pos.z - face.z)
						m.pitch = 0.0
					m._process(0.03)
					await process_frame
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_jpg(a[0].path_join("%s-%02d-%04.1f.jpg" % [name_, day, hour]), 0.88)
	quit()

func _place(name_: String) -> Array:
	var land: Node3D = m.land
	if name_ in ["orchard", "meadow"]:
		for area: Dictionary in land.layout.areas:
			if area.kind == name_:
				var c := Vector2.ZERO
				for p: Array in area.points:
					c += Vector2(p[0], p[1]) / area.points.size()
				var from := c.lerp(Vector2(area.points[0][0], area.points[0][1]), 0.75)
				return [from.x, from.y, Vector3(c.x, land.height(c.x, c.y) + 1.0, c.y), 0]
	if name_ == "midges":
		var x: float = land.cx(44.0) - 3.5
		return [x + 4.5, 42.0, Vector3(x, land.water_level(x, 44.0) + 1.3, 44.0), 0]
	if name_ == "folk":
		var f: Vector3 = m.place.tomas.position
		return [f.x + 1.6, f.z + 1.6, f + Vector3(0, 1.5, 0), 0]
	return VIEWS[name_]
