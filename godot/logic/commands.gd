extends RefCounted
## What you can type after \ and how a half-typed word is made out. Nothing drawn: line.gd shows it and does it.

## name, what comes after it, and what it does in a few words. `range` is [least, most] for a number.
const ALL := [
	{name = "help", plain = "all of these"},
	{name = "skip", plain = "past the gathering, or whatever they are saying"},
	{name = "go", after = "place or person", plain = "and you are there"},
	{name = "jobs", plain = "what there is to do"},
	{name = "next", plain = "straight to the next job"},
	{name = "how", after = "binding, horse, roof", plain = "how a thing is done"},
	{name = "hob", plain = "call the little man"},
	{name = "time", after = "14", range = [5, 20], likely = [6, 9, 12, 15, 17, 19], plain = "make it that hour"},
	{name = "day", after = "4", range = [1, 60], likely = [2, 4, 6, 10], plain = "make it that day"},
	{name = "pence", after = "20", range = [0, 240], likely = [8, 20, 60, 240], plain = "what is in your purse"},
	{name = "fast", plain = "run like a hare; again to stop"},
	{name = "clear", plain = "the jam you are at is done"},
	{name = "where", plain = "where you are"},
	{name = "credits", plain = "who recorded what you hear"},
]

static func names() -> Array:
	return ALL.map(func(c: Dictionary) -> String: return c.name)

static func find(name_: String) -> Dictionary:
	for c: Dictionary in ALL:
		if c.name == name_:
			return c
	return {}

static func plain(text: String) -> String:
	return text.strip_edges().to_lower().replace("’", "'").replace("'", "")

## [the word, what follows it]. The stroke before it may be there or not.
static func split(text: String) -> Array:
	var t := text.strip_edges(true, false).lstrip("\\/").strip_edges(true, false).to_lower()
	var i := t.find(" ")
	return [t, ""] if i < 0 else [t.left(i), t.substr(i + 1).strip_edges()]

## Whole lines this could become, likeliest first. `known` is command -> the names that may follow it.
static func ends(text: String, known: Dictionary) -> Array[String]:
	var t := text.strip_edges(true, false).lstrip("\\/").strip_edges(true, false).to_lower()
	var out: Array[String] = []
	if not " " in t:
		for c: Dictionary in ALL:
			if c.name.begins_with(t):
				out.append("\\" + c.name + (" " if c.has("after") else ""))
		return out
	var got := split(text)
	var c := find(got[0])
	if c.has("range"):
		for n: int in c.likely:
			if str(n).begins_with(got[1]):
				out.append("\\%s %d" % [c.name, n])
		return out
	for n: String in matches(got[1], known.get(got[0], [])):
		out.append("\\%s %s" % [got[0], n])
	return out

## Names with this in them: those that are it, then begin with it, then have a word that does, then hold it anywhere.
static func matches(part: String, among: Array) -> Array:
	var p := plain(part)
	var ranks := [[], [], [], []]
	for n: String in among:
		var q := plain(n)
		if q == p:
			ranks[0].append(n)
		elif q.begins_with(p):
			ranks[1].append(n)
		elif (" " + q).contains(" " + p):
			ranks[2].append(n)
		elif p.length() > 1 and q.contains(p):
			ranks[3].append(n)
	return ranks[0] + ranks[1] + ranks[2] + ranks[3]

## The one it is nearest to in spelling.
static func nearest(word: String, among: Array) -> String:
	var best := ""
	var least := INF
	for n: String in among:
		var d := float(_apart(plain(word), plain(n))) / maxf(1.0, maxf(word.length(), n.length()))
		if d < least:
			least = d
			best = n
	return best

## How many letters must change, two swapped counting as one.
static func _apart(a: String, b: String) -> int:
	var rows := []
	for i in a.length() + 1:
		var row := []
		row.resize(b.length() + 1)
		row.fill(i)
		rows.append(row)
	for j in b.length() + 1:
		rows[0][j] = j
	for i in range(1, a.length() + 1):
		for j in range(1, b.length() + 1):
			var same := a[i - 1] == b[j - 1]
			rows[i][j] = mini(mini(rows[i - 1][j], rows[i][j - 1]) + 1, rows[i - 1][j - 1] + (0 if same else 1))
			if i > 1 and j > 1 and a[i - 1] == b[j - 2] and a[i - 2] == b[j - 1]:
				rows[i][j] = mini(rows[i][j], rows[i - 2][j - 2] + 1)
	return rows[-1][-1]

## A number in the range, or what to say about it.
static func number(c: Dictionary, said: String) -> Variant:
	if not said.is_valid_int():
		return "\\%s wants a number, %d to %d. \\%s %s" % [c.name, c.range[0], c.range[1], c.name, c.after]
	var n := said.to_int()
	if n < c.range[0] or n > c.range[1]:
		return "Between %d and %d, for \\%s." % [c.range[0], c.range[1], c.name]
	return n

static func help(but := []) -> String:
	var out := PackedStringArray()
	for c: Dictionary in ALL:
		if c.name in but:
			continue
		out.append("\\%s%s   %s" % [c.name, " " + c.after if c.has("after") else "", c.plain])
	return "\n".join(out) + "\nTab finishes a word. Up brings back the last. Escape leaves."

## Those whose recordings may be used if they are named. audio/CREDITS.md has every sound, its page and its licence.
const CREDITS := """Sounds under CC BY 3.0, cut and changed for this game (creativecommons.org/licenses/by/3.0):
Super Foley Pack, by dklon
Green Lane, Malton, robin song, by david m
Stream Sounds, by kurt
Water splashes, by Michel Baradari
Water Step Splashes (Yo Frankie!), by the Blender Foundation
Footsteps on different surfaces, by EminYILDIRIM and swuing
Knife sharpening slice 2, by the Berklee College of Music
The others gave theirs freely. All are listed in audio/CREDITS.md."""

# ---- how things are done ----

const HOW := {
	"binding": "Bring three logs to lie side by side, near enough to step across. Press O till you hold the rope. Click one of them, and that’s a bunch.",
	"horse": "Click Bram: eightpence the day. Rope in hand (O), click a great log or a bunch, and it’s tied. Then U, turn the wheel to “Pull!”, and click.",
	"timber": "Click a loose log to take its end, and walk. Click again to let it lie. What you can’t drag, the lever shifts, or the horse.",
	"jam": "O for the rod, and click low down at the foot: the pool bleeds away slowly. Billhook for brush. Then lever the logs out, top ones first.",
	"tools": "O takes up the next: rod, billhook, lever, rope. Click uses it on what is before you.",
	"talk": "Face somebody. 1 is kind, 2 is dry, 3 is rude. Click if it’s business. It all gets about.",
	"shout": "U brings up the wheel. Scroll or up and down to your words, and click. Those in earshot will heed you.",
	"map": "P unfolds it. The numbers are your jobs. Press a number while you hold it, and you are there.",
	"lads": "Click a lad for his price, and again to pay it. Shout “To work!” by a jam, and “Stand clear!” before the horse pulls.",
	"roof": "Click the straw by Ann in the village and carry it home. Billhook on the hazel by your door for pegs. Click a hole in the roof to set the ladder, again to go up. Then click the hole: straw, peg, straw, peg.",
	"wage": "Eightpence for a day with work in the stream, from half past five. It’s on your windowsill, or click Edgar.",
	"sleep": "Click your bed at the cottage, any time after five. \\go cottage if it’s far.",
	"channels": "The spade hangs on Thomas’s gate by the third jam. Click it, then click the silted grips, the foot by the stream first.",
	"walking": "W A S D, and Shift to run. \\go and a name if you’d sooner not.",
}
