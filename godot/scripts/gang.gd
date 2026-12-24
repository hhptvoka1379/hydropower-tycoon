extends Node
## Who comes over the hill to the great jam, and the three stages of it: the near side, the great trunks in the
## middle, the far side by the ferry. Whichever third of the river is clear first, everyone rests, then goes on.

const Name := preload("res://logic/name.gd")
const Juno := preload("res://logic/juno.gd")
const REST := 45.0           # how long they sit, in seconds. Shout them to work sooner if you like. Trial number
## Trial lines. East to west; who says it, and what.
const LINES := [
	[["lad0", "That’s the near side. Sit down before you fall down."], ["lad1", "Mam sent a loaf. It was a whole one when I set out."]],
	[["lad0", "That’s the heart out of her. I’ll be telling this till I’m old."], ["lad1", "You’ll be telling it by supper."]],
	[["lad1", "That’s the far side. The ferryman can have his river back."], ["lad0", "He never said thank you. He said mind the bank."]],
]

var m: Node3D
var site: Node3D
var clear := [false, false, false]
var rest := 0.0
var idle: Array[int] = []    # who was at work when the rest began
var _seen := -1

func _ready() -> void:
	site = m.place.sites[0]
	_come()

## The two lads come for anyone; Thomas and the pedlar only for somebody they have cause to.
func _come() -> void:
	for lad: Node3D in m.place.lads:
		lad.wade = false
	for who: Array in [["thomas", m.place.tomas], ["pike", m.place.pike]]:
		if owes(m.tale, who[0]):
			m.crew.join(who[1])
			who[1].speed = 2.1
	for i in m.crew.lads.size():
		var f: Node3D = m.crew.lads[i].who
		var p: Vector2 = m.crew._clear(0, i)
		f.position = Vector3(p.x, m.land.height(p.x, p.y), p.y)

## You have helped them, or they think well of you.
static func owes(tale: RefCounted, who: String) -> bool:
	return tale.has("helped", {who = who}) or Name.of(tale).to(who) > 0

## Bram brings Juno for nothing, as long as she still works.
static func brings_juno(tale: RefCounted) -> bool:
	return owes(tale, "bram") and not Juno.done(tale)

func _process(dt: float) -> void:
	if site.jam.logs.size() != _seen or (site.opened and false in clear):
		var first := _seen < 0           # come back to it half done: no rest for what was cleared before
		_seen = site.jam.logs.size()
		var now := -1
		for k in 3:
			if not clear[k] and (site.opened or site.jam.gone(2 - k, 3)):      # once the river runs no part of it is shut
				clear[k] = true
				if not first:
					now = k
					m.tale.tell("rested", {jam = 4, stage = k + 1})
		if now >= 0:
			_rest(now)
	if rest > 0.0:
		rest -= dt
		if idle.any(func(i: int) -> bool: return m.crew.lads[i].work):
			rest = 0.0                   # you have shouted them back to it
		elif rest <= 0.0:
			for i in idle:
				m.crew.to_work(i)

func _rest(k: int) -> void:
	if rest <= 0.0:
		idle.assign(range(m.crew.lads.size()).filter(func(i: int) -> bool: return m.crew.lads[i].work))
	rest = REST
	for i in m.crew.lads.size():
		m.crew.stand_clear(i)
	for n in LINES[k].size():
		var line: Array = LINES[k][n]
		get_tree().create_timer(2.0 + n * 5.0).timeout.connect(func() -> void: m.place.lads[int(line[0].right(1))].say(line[1], 5.0))
