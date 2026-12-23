extends Node3D
## Sun, sky, mist and the colour of the light, all following the hour. main.gd calls show_hour().

var land: Node3D
var sun: DirectionalLight3D
var env: Environment
var sky_mat: ShaderMaterial
var hour := 6.3

func _ready() -> void:
	_sky()

func show_hour(h: float) -> void:
	hour = h
	_light()

func _sky() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 70.0
	sun.shadow_blur = 1.4
	add_child(sun)
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://scripts/sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.fog_enabled = true
	env.fog_sun_scatter = 0.12
	var w := WorldEnvironment.new()
	w.environment = env
	add_child(w)
	_light()

## The day: hour, sky overhead, sky at the edge, mist, sun, sun's colour, shade. Dim and misty at
## either end, bright through the middle.
const DAY := [
	[5.0, Color(0.16, 0.19, 0.23), Color(0.33, 0.35, 0.36), 0.055, 0.0, Color(1, 0.8, 0.65), 0.2],
	[6.3, Color(0.43, 0.47, 0.49), Color(0.68, 0.69, 0.66), 0.04, 0.16, Color(1, 0.84, 0.68), 0.36],
	[7.6, Color(0.48, 0.57, 0.62), Color(0.82, 0.78, 0.68), 0.018, 0.5, Color(1, 0.84, 0.64), 0.42],
	[9.5, Color(0.33, 0.52, 0.7), Color(0.82, 0.85, 0.8), 0.0032, 0.98, Color(1, 0.95, 0.85), 0.6],
	[15.5, Color(0.32, 0.51, 0.7), Color(0.84, 0.85, 0.78), 0.0028, 0.98, Color(1, 0.94, 0.82), 0.6],
	[17.8, Color(0.47, 0.52, 0.55), Color(0.86, 0.72, 0.55), 0.007, 0.52, Color(1, 0.7, 0.44), 0.36],
	[19.2, Color(0.36, 0.38, 0.4), Color(0.7, 0.6, 0.49), 0.012, 0.16, Color(1, 0.68, 0.48), 0.32],
	[20.4, Color(0.13, 0.15, 0.19), Color(0.27, 0.25, 0.26), 0.035, 0.0, Color(1, 0.55, 0.35), 0.17],
]

func _light() -> void:
	var i := 0
	while i < DAY.size() - 2 and hour > DAY[i + 1][0]:
		i += 1
	var a: Array = DAY[i]
	var b: Array = DAY[i + 1]
	var t := clampf((hour - a[0]) / (b[0] - a[0]), 0.0, 1.0)
	var top: Color = a[1].lerp(b[1], t)
	var edge: Color = a[2].lerp(b[2], t)
	var lit := lerpf(a[4], b[4], t)
	var shade := lerpf(a[6], b[6], t)
	var up := sin(clampf((hour - 5.0) / 15.4, 0.0, 1.0) * PI)
	sun.rotation = Vector3(-lerpf(0.09, 0.95, up), -(hour - 12.7) / 7.7 * 1.3 + 0.35, 0)
	sun.light_energy = lit
	sun.light_color = a[5].lerp(b[5], t)
	sun.shadow_enabled = lit > 0.05
	env.ambient_light_color = top.lerp(Color(0.8, 0.8, 0.78), 0.6)
	env.ambient_light_energy = shade
	env.fog_light_color = edge
	env.fog_density = lerpf(a[3], b[3], t)
	env.fog_sky_affect = clampf(env.fog_density * 16.0, 0.0, 0.75)
	sky_mat.set_shader_parameter("top", top)
	sky_mat.set_shader_parameter("horizon", edge)
	sky_mat.set_shader_parameter("glow", clampf(lit + 0.25, 0.0, 1.0))
	land.sky(top, edge, clampf(lit * 0.7 + shade, 0.2, 1.1))
