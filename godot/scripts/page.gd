extends SubViewport
## Your jobs as written on the map: a number where each one is, its words down the side, a stroke through what is done.
## paper.gdshader reads the colours: red is black ink, green is bare paper kept clear under the words, blue is red ink.

const ROMAN := preload("res://fonts/fell.woff2")
const SLANT := preload("res://fonts/fell-italic.woff2")
const TALL := 1180           # points down the page
const HAND := 34.0           # letters a second
const EDGE := 26.0
const BIG := 38
const SMALL := 30
const COLUMN := 0.3        # of the page's width, for the words
const INK := Color(1, 1, 0, 1)
const RED := Color(0, 1, 1, 1)
const CLEAR := Color(0, 1, 0, 1)

var jobs: Array = []         # as Jobs.numbered gives them, each with `uv`, where it is on the page, and `mine`, the one you chose
var kept := {}               # id -> how many letters are written, and how far it is struck out
var sheet: Control
var busy := false

func _init(shape: Vector2, kept_: Dictionary) -> void:
	kept = kept_
	size = Vector2i(roundi(TALL * shape.x / shape.y), TALL)
	disable_3d = true
	render_target_update_mode = SubViewport.UPDATE_ONCE
	sheet = Control.new()
	sheet.size = Vector2(size)
	sheet.draw.connect(_draw_all)
	add_child(sheet)

func show_jobs(now: Array) -> void:
	if now.hash() == jobs.hash():
		return
	jobs = now
	busy = true
	_again()

func _again() -> void:
	sheet.queue_redraw()
	render_target_update_mode = SubViewport.UPDATE_ONCE

## The pen goes on while you hold the map.
func write(dt: float) -> void:
	if not busy:
		return
	busy = false
	for j: Dictionary in jobs:
		var k: Dictionary = kept.get_or_add(j.id, {letters = 0.0, struck = 0.0})
		var all: float = j.what.length()
		if k.letters < all:
			k.letters = minf(all, k.letters + HAND * dt)
			busy = true
			break                      # one at a time: it is one hand
		if j.done and k.struck < 1.0:
			k.struck = minf(1.0, k.struck + dt * 1.6)
			busy = true
			break
		if not j.done:
			k.struck = 0.0
	_again()

static func _wrap(font: Font, words: String, points: int, wide: float) -> PackedStringArray:
	var out := PackedStringArray()
	var row := ""
	for w in words.split(" "):
		var next := w if row == "" else row + " " + w
		if row != "" and font.get_string_size(next, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > wide:
			out.append(row)
			row = w
		else:
			row = next
	out.append(row)
	return out

func _draw_all() -> void:
	sheet.draw_rect(Rect2(Vector2.ZERO, sheet.size), Color.BLACK)
	var wide := sheet.size.x * COLUMN
	var y := EDGE + 34.0
	var x := EDGE + 6.0
	var side := 0
	for j: Dictionary in jobs:
		var k: Dictionary = kept.get(j.id, {letters = 0.0, struck = 0.0})
		if k.letters <= 0.0:
			continue
		var what := _wrap(ROMAN, j.what, BIG, wide - 52.0)
		var how := _wrap(SLANT, j.how, SMALL, wide - 40.0) if j.mine and k.letters >= j.what.length() else PackedStringArray()
		var tall := what.size() * BIG * 1.03 + how.size() * SMALL * 1.06 + 17.0
		if y + tall > sheet.size.y - EDGE and side == 0:      # over to the other side of the page
			side = 1
			x = sheet.size.x - wide - EDGE
			y = EDGE + 34.0
		sheet.draw_rect(Rect2(x - 14.0, y - 32.0, wide + 18.0, tall + 2.0), CLEAR)
		var ink := RED if j.mine else INK
		_number(j.n, Vector2(x + 14.0, y - 11.0), 48, ink)
		var left := int(k.letters)
		var at := y
		for row in what:
			var part := row.left(left)
			left = maxi(0, left - row.length() - 1)
			sheet.draw_string(ROMAN, Vector2(x + 44.0, at), part, HORIZONTAL_ALIGNMENT_LEFT, -1, BIG, INK)
			if k.struck > 0.0:
				var long := ROMAN.get_string_size(row, HORIZONTAL_ALIGNMENT_LEFT, -1, BIG).x
				_stroke(Vector2(x + 38.0, at - 10.0), Vector2(x + 38.0 + (long + 10.0) * k.struck, at - 13.0), 3.6, INK)
			at += BIG * 1.03
		for row in how:
			sheet.draw_string(SLANT, Vector2(x + 34.0, at - 4.0), row, HORIZONTAL_ALIGNMENT_LEFT, -1, SMALL, INK)
			at += SMALL * 1.06
		y += tall
		var p: Vector2 = j.uv * sheet.size
		sheet.draw_circle(p, 27.0, CLEAR)
		_number(j.n, p, 46, ink)
		_ring(p, 24.0, ink, j.n)
		if k.struck > 0.0:
			_stroke(p + Vector2(-26, 18), p + Vector2(-26, 18) + Vector2(52, -36) * float(k.struck), 4.0, INK)

func _number(n: int, middle: Vector2, points: int, ink: Color) -> void:
	var s := str(n)
	var long := ROMAN.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x
	var up := 0.22 if n in [1, 2] else 0.3 if n in [6, 8] else 0.12      # old figures stand high, low or small
	sheet.draw_string(ROMAN, middle + Vector2(-long * 0.5, points * up), s, HORIZONTAL_ALIGNMENT_LEFT, -1, points, ink)

## A ring as a hand draws it, that does not quite meet itself.
func _ring(p: Vector2, r: float, ink: Color, seed_: int) -> void:
	var pts := PackedVector2Array()
	for i in 27:
		var a := seed_ * 1.7 + i * TAU / 24.0
		pts.append(p + Vector2(cos(a) * 1.08, sin(a) * 0.96) * (r + sin(a * 2.0 + seed_) * 1.6 + i * 0.13))
	sheet.draw_polyline(pts, ink, 2.6, true)

func _stroke(a: Vector2, b: Vector2, fat: float, ink: Color) -> void:
	var pts := PackedVector2Array()
	for i in 9:
		pts.append(a.lerp(b, i / 8.0) + Vector2(0, sin(i * 1.9) * 1.4))
	sheet.draw_polyline(pts, ink, fat, true)
