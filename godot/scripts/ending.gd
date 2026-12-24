extends Node3D
## The end: the evening after the last gathering, at your own door. It goes dark, the names stand on Edgar's page, and
## then it is morning and you can go on. The words are DOOR and PAGE in logic/words.gd.

const Words := preload("res://logic/words.gd")
const Name := preload("res://logic/name.gd")

const DOOR := Vector3(-2.7, 0, 0.4)    # in the cottage's own measure
const NEAR := 11.0
const SIT := 18.0                      # how long the evening is yours
const NIGHT := 20.25                   # the hour it has got to by then
const FADE := 4.0
const LINE := 1.1                      # from one name to the next
const INK := Color(0.12, 0.095, 0.075)
## The same worn sheet as paper.gdshader makes, seen flat and by one candle.
const SHEET := """shader_type canvas_item;
uniform vec2 size;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * size;
	vec2 e = min(p, size - p);
	float edge = min(e.x, e.y);
	float torn = noise(p * 60.0) * 0.006 + noise(p * 14.0) * 0.006;
	vec3 c = texture(TEXTURE, p * 0.9).rgb * vec3(0.86, 0.79, 0.67);
	c *= mix(0.62, 1.0, smoothstep(0.0, 0.075, edge + noise(p * 18.0) * 0.02));
	c *= 1.0 - 0.13 * smoothstep(0.0035, 0.0, abs(p.y - size.y * 0.5));
	c *= 1.08 - 0.62 * smoothstep(0.2, 0.95, distance(p, size * vec2(0.42, 0.36)));
	COLOR = vec4(c, COLOR.a * smoothstep(0.0, 0.0015, edge - torn));
}"""

var m: Node3D
var talker: Node3D
var tale: RefCounted
var stage := ""                        # "", door, dark, names, last, morning
var t := 0.0
var from := 0.0
var spoke := false
var cover: CanvasLayer
var night: ColorRect
var page: Control
var lines: Array[Control] = []         # in the order they come
var last: Label
var water: AudioStreamPlayer

func _ready() -> void:
	tale = m.tale
	tale.told.connect(func(what: String, about: Dictionary) -> void:
		if what == "given" and about.get("what") == "cottage" and talker.talk.ended.get("ann", "") == "well":
			m.get_node("Cottage")._burn(true))      # somebody has been in and lit your fire

func _process(dt: float) -> void:
	if stage == "" and (tale.beyond or tale.kept.has("ended") or not tale.has("given", {what = "cottage"})):
		return
	t += dt
	if stage in ["dark", "names", "last"]:
		m.hour = minf(m.hour, NIGHT)       # the night waits for the page
	match stage:
		"": _coming_home()
		"door": _evening()
		"dark":
			night.color.a = smoothstep(0.0, 1.0, t / FADE)
			if t > FADE + 1.2:
				_to("names")
		"names":
			page.modulate.a = smoothstep(0.0, 2.5, t)
			for i in lines.size():
				lines[i].modulate.a = smoothstep(0.0, 1.2, t - 2.0 - i * LINE)
			if t > 2.0 + lines.size() * LINE + 7.0:
				_to("last")
		"last":
			for l in lines:
				l.modulate.a = move_toward(l.modulate.a, 0.0, dt * 0.7)
			last.modulate.a = smoothstep(2.0, 3.6, t)
			page.modulate.a = 1.0 - smoothstep(9.0, 11.5, t)
			if t > 12.5:
				_wake()
		"morning":
			night.color.a = 1.0 - smoothstep(0.4, 3.5, t)
			if t > 3.6:
				cover.queue_free()
				cover = null
				stage = "over"
				set_process(false)

func _to(next: String) -> void:
	stage = next
	t = 0.0

func _house() -> Node3D:
	return m.get_node("Cottage").house

func _off() -> float:
	var d: Vector3 = _house().to_global(DOOR)
	return Vector2(d.x - m.pos.x, d.z - m.pos.z).length()

## Not before they have finished with you. Go over the hill first, and it is the first evening you are home.
func _due() -> bool:
	var manor := m.get_node("Manor")
	return not tale.beyond and manor.stage == "work" and manor.kept.has("closed") and not tale.kept.has("ended")

## cottage.gd asks when you go to bed: this once, that is the end too.
func to_bed() -> bool:
	if stage not in ["", "door"] or not _due():
		return false
	_dark()
	return true

func _coming_home() -> void:
	if _due() and m.hour > 19.0 and m.mode == "" and not m.typing() and _off() < NEAR:
		from = m.hour
		_to("door")

## The light goes. You may walk about, or stand; go right off again and it waits for you.
func _evening() -> void:
	talker.quiet = maxf(talker.quiet, 30.0)
	if _off() > NEAR + 12.0 or m.hour < from - 1.0:      # or it is another day
		stage = ""
		return
	if not spoke and t > 2.0:
		spoke = true
		talker._yours(Words.DOOR.whole if m.get_node("Cottage").days.whole() else Words.DOOR.poor, _house())
	m.hour = maxf(minf(m.hour, NIGHT), lerpf(from, NIGHT, clampf(t / SIT, 0.0, 1.0)))
	if t > SIT and m.mode == "" and not m.typing():
		_dark()

func _dark() -> void:
	m._let_go()
	m._stow()
	m.mode = "end"                     # nothing you press does anything but turn the page
	talker._end()
	cover = CanvasLayer.new()
	cover.layer = 50
	add_child(cover)
	night = ColorRect.new()
	night.color = Color(0.02, 0.02, 0.03, 0.0)
	night.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.add_child(night)
	_page()
	water = AudioStreamPlayer.new()    # the stream, all the while
	water.stream = m.sound.stream.stream
	water.volume_db = -20.0
	add_child(water)
	water.play()
	_to("dark")

func _wake() -> void:
	var cottage := m.get_node("Cottage")
	var h := _house()
	tale.kept.ended = tale.day
	cottage.slept = true
	m.hour = 20.4                      # main.gd turns the day over
	var bed: Vector3 = h.to_global(Vector3(-0.2, 0, 1.3))
	m.arrive(Vector3(bed.x, m.land.height(bed.x, bed.z) + 0.1, bed.z), h.to_global(DOOR + Vector3(0, 1.3, 0)))
	m.mode = ""
	page.visible = false
	water.queue_free()
	_to("morning")

func _input(e: InputEvent) -> void:
	if stage not in ["dark", "names", "last"]:
		return
	get_viewport().set_input_as_handled()
	if not (e.is_pressed() and not e.is_echo() and (e is InputEventKey or e is InputEventMouseButton)):
		return
	match stage:
		"names":                       # the rest of the names at once, and then on
			var all := 2.0 + lines.size() * LINE + 1.2
			if t < all:
				t = all
			else:
				_to("last")
		"last": t = maxf(t, 9.0) if t > 3.6 else t

# ---- the page ----

## What stands on it: [name, what comes after], from how their stories ended.
static func written(ended: Dictionary, name_: int) -> Array:
	var out := []
	for n: Array in Words.PAGE.names:
		var who: String = n[0].to_lower().trim_prefix("the ")
		out.append([n[0], n[1][ended.get(who, "")] if n[1] is Dictionary else n[1]])
	out.append(Words.PAGE.you[["ill", "", "well"][name_ + 1]])
	return out

func _page() -> void:
	page = Control.new()
	page.set_anchors_preset(Control.PRESET_FULL_RECT)
	page.modulate.a = 0.0
	cover.add_child(page)
	var view := get_viewport().get_visible_rect().size
	var high := view.y * 0.94
	var wide := minf(high * 0.8, view.x * 0.94)
	var u := minf(high, wide / 0.8) / 1000.0      # everything on it is measured in thousandths of its height
	var paper := TextureRect.new()
	paper.texture = load("res://art/paper.png")
	paper.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paper.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var worn := ShaderMaterial.new()
	worn.shader = Shader.new()
	worn.shader.code = SHEET
	worn.set_shader_parameter("size", Vector2(wide / high, 1.0))
	paper.material = worn
	paper.size = Vector2(wide, high)
	paper.position = (view - paper.size) * 0.5
	page.add_child(paper)
	var body := Control.new()
	body.position = paper.position
	page.add_child(body)
	var y := 62.0 * u
	lines = [_text(body, Words.PAGE.head, false, 46 * u, Vector2(0, y), wide, HORIZONTAL_ALIGNMENT_CENTER)]
	y += 66 * u
	lines.append(_text(body, Words.PAGE.under, true, 26 * u, Vector2(0, y), wide, HORIZONTAL_ALIGNMENT_CENTER))
	y += 50 * u
	for k in 2:
		var rule := ColorRect.new()
		rule.color = INK
		rule.size = Vector2(wide - 120 * u, maxf(1.0, 2.0 * u))
		rule.position = Vector2(60 * u, y + k * 6 * u)
		lines[1].add_child(rule)
		rule.position -= lines[1].position
	y += 34 * u
	for n: Array in written(talker.talk.ended, talker.name_.to("edgar")):
		var row := Control.new()
		body.add_child(row)
		_text(row, n[0], false, 34 * u, Vector2(66 * u, y), 246 * u, HORIZONTAL_ALIGNMENT_RIGHT)
		_text(row, n[1], true, 30 * u, Vector2(334 * u, y + 4 * u), wide - 380 * u, HORIZONTAL_ALIGNMENT_LEFT)
		lines.append(row)
		y += 55 * u
	last = _text(body, Words.PAGE.last, true, 44 * u, Vector2(0, high * 0.41), wide, HORIZONTAL_ALIGNMENT_CENTER)
	for l: Control in lines + [last]:
		l.modulate.a = 0.0

func _text(parent: Node, words: String, italic: bool, tall: float, at: Vector2, wide: float, side: HorizontalAlignment) -> Label:
	var l := Label.new()
	l.text = words
	l.add_theme_font_override("font", load("res://fonts/fell-italic.woff2" if italic else "res://fonts/fell.woff2"))
	l.add_theme_font_size_override("font_size", maxi(8, roundi(tall)))
	l.add_theme_color_override("font_color", INK)
	l.horizontal_alignment = side
	l.position = at
	l.size = Vector2(wide, tall * 1.3)
	parent.add_child(l)
	return l
