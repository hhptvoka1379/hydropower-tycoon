extends Node3D
## Sun, sky, mist, wind and the colour of the light, all following the hour. main.gd calls show_hour().

const PIXELS := 3.4e6        # the most the scene is drawn at; denser screens are drawn smaller and enlarged
const CELL := 2.0            # metres between the places the ground is read to find where mist lies
const LETTERS := "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ.,’!?"
const UNSEEN := 1 << 19      # a layer only the warm-up looks at

var land: Node3D
var sun: DirectionalLight3D
var fill: DirectionalLight3D  # the sky's own light, from overhead
var env: Environment
var sky_mat: ShaderMaterial
var mist: ShaderMaterial
var hour := -1.0
var gusts := 0.0             # how far they have run
var warmed := 0
var hidden: Array[Node3D] = []
var layers := {}
var blank: Array[Label3D] = []
var oven: SubViewport

func _ready() -> void:
	_sky()
	_mist()
	show_hour(6.3)
	get_viewport().size_changed.connect(_fit)
	_fit()

func _process(dt: float) -> void:
	if warmed < 3 and DisplayServer.get_name() != "headless":
		_warm()
	# It rises and dies away over a minute or so, and the gusts run on with it.
	var t := Time.get_ticks_msec() * 0.001
	var hard := 0.75 + 0.35 * sin(t * 0.11) + 0.2 * sin(t * 0.37)
	gusts += dt * (0.25 + hard * 0.45)
	RenderingServer.global_shader_parameter_set("wind", Vector4(0.8, 0.6, hard, gusts))
	var cam := get_viewport().get_camera_3d()
	if cam:
		mist.set_shader_parameter("eye", cam.global_position)

## The first time a thing is drawn the graphics card has to be taught how, which stops the game. So on the first
## frame everything put away (map, pouch, wheel) is drawn once in a small picture nobody sees.
func _warm() -> void:
	warmed += 1
	var cam := get_viewport().get_camera_3d()
	if warmed == 1:
		for n: Node3D in get_parent().find_children("*", "Node3D", true, false):
			if not n.is_visible_in_tree() and n is VisualInstance3D:
				layers[n] = n.layers
				n.layers = UNSEEN
			if n is Label3D and n.text == "":          # words nobody has said yet
				if not layers.has(n):
					layers[n] = n.layers
					n.layers = UNSEEN
				blank.append(n)
				n.text = LETTERS
			if not n.visible:
				hidden.append(n)
		for n in hidden:
			n.visible = true
		cam.cull_mask &= ~UNSEEN
		oven = SubViewport.new()
		oven.size = Vector2i(128, 128)
		oven.msaa_3d = get_viewport().msaa_3d
		oven.world_3d = get_viewport().world_3d
		oven.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(oven)
		var eye := Camera3D.new()
		eye.fov = 80.0
		oven.add_child(eye)
		eye.global_transform = cam.global_transform.translated_local(Vector3(0, 0, 1.6))
	elif warmed == 3:
		for l in blank:
			if l.text == LETTERS:
				l.text = ""
		blank.clear()
		for n in hidden:
			n.visible = false
		for n: VisualInstance3D in layers:
			n.layers = layers[n]
		cam.cull_mask |= UNSEEN
		oven.queue_free()
		hidden.clear()
		layers.clear()

## A very dense screen gains nothing you can see from being drawn at every pixel.
func _fit() -> void:
	var v := get_viewport()
	var size: Vector2 = v.get_visible_rect().size if v is SubViewport else Vector2(get_window().size)
	v.scaling_3d_scale = clampf(sqrt(PIXELS / maxf(size.x * size.y, 1.0)), 0.5, 1.0)

func show_hour(h: float) -> void:
	if absf(h - hour) < 0.0015:        # a tenth of a second of play
		return
	hour = h
	_light()

func _sky() -> void:
	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 70.0
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 1.6
	sun.directional_shadow_split_1 = 0.22       # fine shadows as far as 15 m
	sun.shadow_bias = 0.04                      # more, and shadows let go of the feet: everybody seems to float
	sun.shadow_normal_bias = 1.2
	add_child(sun)
	fill = DirectionalLight3D.new()
	fill.rotation.x = -PI * 0.5
	fill.light_specular = 0.0
	fill.light_volumetric_fog_energy = 0.0
	fill.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(fill)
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
	env.fog_sun_scatter = 0.15
	env.volumetric_fog_density = 0.0       # all of it comes from the mist below
	env.volumetric_fog_length = 130.0
	env.volumetric_fog_detail_spread = 2.0
	env.volumetric_fog_anisotropy = 0.55
	var w := WorldEnvironment.new()
	w.environment = env
	add_child(w)

func _mist() -> void:
	mist = ShaderMaterial.new()
	mist.shader = load("res://scripts/fog.gdshader")
	var m: Dictionary = land.layout.map
	var area := Rect2(m.x0, m.z0, m.w, m.h).grow(60.0)
	var fine := Vector2i((area.size / CELL).ceil()).clampi(32, 256)
	var im := Image.create(fine.x, fine.y, false, Image.FORMAT_RGF)
	var wide := Image.create(fine.x, fine.y, false, Image.FORMAT_RF)
	for i in fine.x:
		for j in fine.y:
			var at := area.position + (Vector2(i, j) + Vector2(0.5, 0.5)) / Vector2(fine) * area.size
			wide.set_pixel(i, j, Color(land.height(at.x, at.y), 0, 0))
	im.copy_from(wide)
	im.convert(Image.FORMAT_RGF)
	var few := Vector2i((area.size / 26.0).ceil())          # smoothed over about 26 m
	wide.resize(few.x, few.y, Image.INTERPOLATE_TRILINEAR)
	wide.resize(fine.x, fine.y, Image.INTERPOLATE_CUBIC)
	for i in fine.x:
		for j in fine.y:
			im.set_pixel(i, j, Color(im.get_pixel(i, j).r, wide.get_pixel(i, j).r, 0))
	mist.set_shader_parameter("ground", ImageTexture.create_from_image(im))
	mist.set_shader_parameter("area", Vector4(area.position.x, area.position.y, area.size.x, area.size.y))
	var f := FogVolume.new()
	f.shape = RenderingServer.FOG_VOLUME_SHAPE_WORLD
	f.material = mist
	add_child(f)

## The day, hour by hour. Dim and misty at either end, bright through the middle.
## sky overhead, sky at the edge, sun's colour, sun, light from the sky, shade,
## mist: thickness, height, how broken up, colour; and the haze of distance.
const DAY := [
	[5.0, Color(0.2, 0.25, 0.32), Color(0.4, 0.43, 0.46), Color(1, 0.72, 0.55), 0.0, 0.16, 0.28, 0.085, 4.5, 0.2, Color(0.4, 0.44, 0.48), 0.004],
	[5.6, Color(0.33, 0.39, 0.46), Color(0.62, 0.62, 0.61), Color(1, 0.74, 0.55), 0.1, 0.28, 0.52, 0.085, 4.8, 0.3, Color(0.6, 0.63, 0.65), 0.004],
	[6.5, Color(0.43, 0.52, 0.6), Color(0.84, 0.78, 0.68), Color(1, 0.8, 0.58), 0.75, 0.34, 0.6, 0.07, 4.0, 0.6, Color(0.74, 0.74, 0.72), 0.004],
	[8.0, Color(0.38, 0.56, 0.73), Color(0.88, 0.87, 0.8), Color(1, 0.89, 0.72), 1.3, 0.32, 0.5, 0.03, 2.0, 1.0, Color(0.86, 0.86, 0.83), 0.0035],
	[9.2, Color(0.27, 0.51, 0.77), Color(0.8, 0.89, 0.92), Color(1, 0.96, 0.87), 1.6, 0.36, 0.55, 0.0, 1.4, 1.0, Color(0.88, 0.9, 0.89), 0.003],
	[15.5, Color(0.26, 0.5, 0.77), Color(0.81, 0.89, 0.91), Color(1, 0.95, 0.84), 1.6, 0.36, 0.55, 0.0, 1.0, 0.6, Color(0.88, 0.88, 0.84), 0.003],
	[17.8, Color(0.36, 0.52, 0.69), Color(0.96, 0.84, 0.66), Color(1, 0.79, 0.52), 1.2, 0.3, 0.46, 0.003, 1.0, 0.7, Color(0.88, 0.79, 0.66), 0.0035],
	[19.3, Color(0.4, 0.45, 0.57), Color(0.95, 0.76, 0.62), Color(1, 0.64, 0.4), 0.6, 0.24, 0.42, 0.04, 1.2, 0.5, Color(0.76, 0.67, 0.63), 0.004],
	[20.4, Color(0.17, 0.21, 0.3), Color(0.44, 0.39, 0.42), Color(1, 0.5, 0.35), 0.0, 0.15, 0.27, 0.055, 1.7, 0.35, Color(0.37, 0.38, 0.43), 0.005],
]

func _light() -> void:
	var i := 0
	while i < DAY.size() - 2 and hour > DAY[i + 1][0]:
		i += 1
	var t := clampf((hour - DAY[i][0]) / (DAY[i + 1][0] - DAY[i][0]), 0.0, 1.0)
	var now := []
	for k in DAY[i].size():
		now.append(lerp(DAY[i][k], DAY[i + 1][k], t))
	var top: Color = now[1]
	var edge: Color = now[2]
	var up := sin(clampf((hour - 5.0) / 15.4, 0.0, 1.0) * PI)
	sun.rotation = Vector3(-lerpf(0.07, 0.95, up), -(hour - 12.7) / 7.7 * 1.3 + 0.35, 0)
	sun.light_color = now[3]
	sun.light_energy = now[4]
	sun.visible = now[4] > 0.01
	fill.light_color = top.lerp(Color.WHITE, 0.45)
	fill.light_energy = now[5]
	env.ambient_light_color = top.lerp(Color(0.8, 0.8, 0.78), 0.55)
	env.ambient_light_energy = now[6]
	env.fog_light_color = edge.lerp(top, 0.3)
	env.fog_density = now[11]
	env.fog_sky_affect = 0.0
	env.volumetric_fog_enabled = now[7] > 0.0002
	mist.set_shader_parameter("thick", now[7])
	mist.set_shader_parameter("tall", now[8])
	mist.set_shader_parameter("banks", now[9])
	# The mist is lit by the shade colour, so work out what it must be made of to come out as the day says.
	var want: Color = now[10].srgb_to_linear()
	var shade: Color = env.ambient_light_color.srgb_to_linear() * env.ambient_light_energy
	var most := maxf(want.r / shade.r, maxf(want.g / shade.g, want.b / shade.b))
	env.volumetric_fog_ambient_inject = most
	mist.set_shader_parameter("tint", Vector3(want.r / shade.r, want.g / shade.g, want.b / shade.b) / most)
	sky_mat.set_shader_parameter("top", top)
	sky_mat.set_shader_parameter("horizon", edge)
	sky_mat.set_shader_parameter("sun_way", sun.basis.z)
	sky_mat.set_shader_parameter("sun_light", Color(now[3]) * clampf(now[4] + 0.2, 0.0, 1.0))
	RenderingServer.global_shader_parameter_set("sun_way", sun.basis.z)
	RenderingServer.global_shader_parameter_set("sun_light", Color(Color(now[3]) * minf(now[4], 1.0), now[4]))
	land.sky(top, edge, clampf(now[4] * 0.55 + now[5] + now[6], 0.15, 1.1))
