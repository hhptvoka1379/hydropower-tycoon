extends Node3D
## The line you type on, low in front of you, after \ or /. What may be typed is in logic/commands.gd.

const Shape := preload("res://scripts/shape.gd")
const Commands := preload("res://logic/commands.gd")

const LEFT := -0.4
const LOW := -0.262
const AWAY := -0.62
const TALL := 0.037           # a letter
const FAST := 2.6            # how much quicker you are after \fast
const FAINT := 0.5

var m: Node3D
var open := false
var text := ""
var stem := ""               # what you had typed when you first pressed Tab
var ends: Array[String] = []
var pick := -1
var past: Array = []         # what you have entered, oldest first
var back := 0
var typed: Label3D
var ghost: Label3D           # how it might go on
var others: Label3D          # and what else it might be
var reply: Label3D
var nib: MeshInstance3D      # where the next letter goes
var slip: MeshInstance3D     # a scrap of paper behind a long answer, so that nobody else's words show through it
var hang := 0.0
var t := 0.0

func _ready() -> void:
	past = m.tale.kept.get_or_add("said", [])
	typed = _label(Vector3(LEFT, LOW, AWAY), TALL, Color(0.97, 0.93, 0.82))
	ghost = _label(Vector3(LEFT, LOW, AWAY), TALL, Color(0.97, 0.93, 0.82, FAINT))
	others = _label(Vector3(LEFT, LOW - 0.036, AWAY), TALL * 0.66, Color(0.97, 0.93, 0.82, 0.75))
	reply = _label(Vector3(LEFT, LOW + 0.03, AWAY), TALL * 0.74, Color(0.97, 0.93, 0.82))
	reply.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	reply.width = 0.84 / reply.pixel_size
	reply.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	slip = MeshInstance3D.new()
	slip.mesh = QuadMesh.new()
	var paper := ShaderMaterial.new()
	paper.shader = Shader.new()
	paper.shader.code = """shader_type spatial;
render_mode unshaded, depth_test_disabled, fog_disabled;
uniform sampler2D paper : source_color, repeat_enable;
uniform vec2 size = vec2(1.0);
uniform float there = 1.0;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9, 78.2))) * 43758.5); }
float noise(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void fragment() {
	vec2 p = UV * size;
	vec2 e = min(p, size - p);
	float edge = min(e.x, e.y) - noise(p * 90.0) * 0.007 - noise(p * 23.0) * 0.006;      // torn off something larger
	float fold = smoothstep(0.004, 0.0, abs(UV.y - 0.5) * size.y);
	ALBEDO = texture(paper, p * 1.6).rgb * 0.72 * mix(0.7, 1.0, smoothstep(0.0, 0.03, edge)) * (1.0 - 0.12 * fold);
	ALPHA = smoothstep(0.0, 0.0015, edge) * there;
}"""
	paper.set_shader_parameter("paper", load("res://art/paper.png"))
	paper.render_priority = 38
	slip.material_override = paper
	slip.visible = false
	m.cam.add_child(slip)
	nib = MeshInstance3D.new()
	nib.mesh = QuadMesh.new()
	nib.mesh.size = Vector2(0.0022, TALL * 0.8)
	var ink := StandardMaterial3D.new()
	ink.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ink.albedo_color = Color(0.97, 0.93, 0.82)
	ink.no_depth_test = true
	ink.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ink.render_priority = 41
	nib.material_override = ink
	nib.visible = false
	m.cam.add_child(nib)

func _label(at: Vector3, tall: float, c: Color) -> Label3D:
	var l := Shape.words(m.cam, "", tall, c, at)
	l.outline_modulate = Color(0.08, 0.06, 0.045, 0.95 * minf(1.0, c.a + 0.2))
	l.outline_size = 44
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	l.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	l.no_depth_test = true
	l.render_priority = 40
	l.outline_render_priority = 39
	l.visible = false
	return l

func _exit_tree() -> void:
	if past.size() > 40:
		m.tale.kept.said = past.slice(-40)

# ---- typing ----

## Everything you press while it is open comes here, and nowhere else. True if it was for the line.
func key(e: InputEventKey) -> bool:
	if not e.pressed:
		return open
	if not open:
		if hang > 0.0 and e.physical_keycode == KEY_ESCAPE:      # read: away with it
			hang = 0.0
			return true
		if e.unicode != 92 and e.unicode != 47:      # \ and /
			return false
		begin()
		return true
	match e.keycode if e.keycode else e.physical_keycode:
		KEY_ESCAPE: shut()
		KEY_ENTER, KEY_KP_ENTER: _enter()
		KEY_TAB: _tab()
		KEY_BACKSPACE:
			if text.length() <= 1:
				shut()
			else:
				_type(text.left(-1))
		KEY_UP: _back(-1)
		KEY_DOWN: _back(1)
		_:
			if e.unicode >= 32 and not (e.unicode in [92, 47] and text == "\\") and text.length() < 60:
				_type(text + char(e.unicode))
	return true

func begin() -> void:
	open = true
	back = past.size()
	hang = 0.0
	if m.mode not in ["", "map"]:
		m.swap("")
	_type("\\")

func shut() -> void:
	open = false
	text = ""

func _known() -> Dictionary:
	var guide := m.get_node_or_null("Guide")
	return {"go": guide.known() if guide else [], "how": Commands.HOW.keys()}

func _type(to: String) -> void:
	text = to
	stem = to
	pick = -1
	ends = Commands.ends(text, _known())
	_write()

func _tab() -> void:
	if ends.size() == 1 and pick == 0:            # nothing else it could be: on to what follows it
		_type(text)
	if ends.is_empty():
		return
	pick = (pick + 1) % ends.size()
	text = ends[pick]
	_write()

func _back(by: int) -> void:
	back = clampi(back + by, 0, past.size())
	_type(past[back] if back < past.size() else "\\")

func _enter() -> void:
	var said := text
	shut()
	if said.strip_edges().length() > 1:
		if past.is_empty() or past[-1] != said.strip_edges():
			past.append(said.strip_edges())
		answer(run(said))

func answer(words: String) -> void:
	reply.text = words
	var size := reply.font.get_multiline_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, reply.width, reply.font_size) * reply.pixel_size
	var on_paper := size.y > TALL * 2.6          # three lines and more
	reply.modulate = Color(0.1, 0.07, 0.05) if on_paper else Color(0.97, 0.93, 0.82)
	reply.outline_size = 0 if on_paper else 44
	slip.mesh.size = Vector2(size.x + 0.08, size.y + 0.07)
	slip.material_override.set_shader_parameter("size", slip.mesh.size)
	slip.position = Vector3(LEFT + size.x * 0.5, LOW + 0.03 + size.y * 0.5, AWAY)
	slip.set_meta("on", on_paper)
	hang = clampf(1.5 + words.length() * 0.055, 3.0, 40.0)

func _write() -> void:
	typed.text = text
	var to: String = ends[maxi(pick, 0)] if ends else ""
	ghost.text = to.substr(stem.length() if pick < 0 else text.length()) if to.to_lower().begins_with(text.to_lower()) else ""
	var c := Commands.find(Commands.split(text)[0])
	if c.has("range") and " " in text and ghost.text == "":
		ghost.text = "" if text.right(1) != " " else str(c.range[0])
	ghost.position.x = LEFT + typed.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, typed.font_size).x * typed.pixel_size
	nib.position = ghost.position + Vector3(0.002, TALL * 0.52, 0)
	var more := PackedStringArray()
	if c.has("range") and " " in text:
		more.append("from %d to %d" % [c.range[0], c.range[1]])
	elif text.strip_edges() != "\\" or pick >= 0:
		for i in mini(ends.size() - 1, 7):
			more.append(ends[(maxi(pick, 0) + 1 + i) % ends.size()].trim_prefix("\\" + c.get("name", "") + " " if " " in stem else ""))
		if ends.size() == 1 and not c.is_empty():
			more.append(c.plain)
	else:
		more.append("\\help lists them all")
	others.text = "      ".join(more)

func _process(dt: float) -> void:
	t += dt
	hang -= dt
	for l: Label3D in [typed, ghost, others]:
		l.visible = open
	nib.visible = open and fmod(t, 1.0) < 0.6
	reply.visible = hang > 0.0 and not open
	slip.visible = reply.visible and slip.get_meta("on", false)
	slip.material_override.set_shader_parameter("there", clampf(hang * 1.5, 0.0, 1.0))
	reply.modulate.a = clampf(hang * 1.5, 0.0, 1.0)
	reply.outline_modulate.a = reply.modulate.a * 0.95

# ---- doing it ----

## Does what a line says, and gives the answer.
func run(said: String) -> String:
	var got := Commands.split(said)
	var word: String = got[0]
	var rest: String = got[1]
	var c := Commands.find(word)
	if c.is_empty():
		var may := Commands.names().filter(func(n: String) -> bool: return n.begins_with(word))
		if may.size() == 1:
			c = Commands.find(may[0])
		else:
			var near := Commands.nearest(word, Commands.names())
			return "There’s no \\%s. \\%s, was it?" % [word, near]
	var guide: Node3D = m.get_node("Guide")
	match c.name:
		"help": return Commands.help(["hob"] if not m.has_node("Hob") else [])
		"credits": return Commands.CREDITS
		"go": return guide.go(rest)
		"jobs": return guide.list()
		"next": return guide.next()
		"how":
			var n := Commands.matches(rest, Commands.HOW.keys())
			if rest == "":
				return "\\how " + ", ".join(PackedStringArray(Commands.HOW.keys()))
			if n.is_empty():
				return "Nobody knows how to do “%s”. \\how %s, was it?" % [rest, Commands.nearest(rest, Commands.HOW.keys())]
			return Commands.HOW[n[0]]
		"hob":
			var hob := m.get_node_or_null("Hob")
			if hob == null:
				return "He’s not about."
			hob.call_him()
			return ""
		"fast":
			m.brisk = 1.0 if m.brisk > 1.0 else FAST
			return "Off you go, then. \\fast again to stop." if m.brisk > 1.0 else "And breathe."
		"clear": return guide.clear()
		"where": return guide.where()
		"skip":
			var manor := m.get_node_or_null("Manor")
			return manor.skip() if manor else "Nobody’s talking."
	var n: Variant = Commands.number(c, rest)
	if n is String:
		return n
	match c.name:
		"time":
			m.hour = float(n)
			return "%s o’clock." % ["Twelve", "One", "Two", "Three", "Four", "Five", "Six", "Seven", "Eight", "Nine", "Ten", "Eleven"][n % 12]
		"day":
			_to_day(n)
			return "Day %d." % n
		"pence":
			m.pockets.pence = n
			return "%s in your purse." % m.pockets.spoken(n).capitalize()
	return ""

## Every morning between comes and goes as it would, so that nothing due on one of them is lost.
func _to_day(n: int) -> void:
	var cottage := m.get_node_or_null("Cottage")
	if n <= m.tale.day:
		m.tale.day = n - 1
	while m.tale.day < n:
		if cottage:
			cottage.slept = true
		m.hour = 6.3
		m.crew.day_over()
		m.tale.day += 1
		m.tale.tell("day", {day = m.tale.day})
