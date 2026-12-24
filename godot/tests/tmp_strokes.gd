extends "res://tests/jam.gd"
## Temporary: how many logs need more than four strokes of 6 effort, worked from the top down.
func _init() -> void:
	for far: bool in [false, true]:
		land = Land.new("res://far.json" if far else "res://layout.json")
		which = 0
		var how: Dictionary = land.layout.sites[0] if far else {layout = 0}
		var j := Jam.new()
		var up: float = land.fall(land.layout.jam[1] if not land.layout.has("jams") else land.layout.jams[0][1])
		var z: float = land.layout.jam[1] if not land.layout.has("jams") else land.layout.jams[0][1]
		j.tune(how.get("rules", {}))
		j.setup(land.height, land.cx(z), z, up)
		j.build(Jam.FIRST if not far else int(how.layout))
		j.level = up - 0.6
		var n := [0, 0, 0]
		while not j.logs.is_empty():
			var l: Array = j.logs.duplicate()
			l.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p.a.y + p.b.y > q.a.y + q.b.y)
			var e: float = j.effort(l[0])
			n[0 if e <= 24.0 else 1 if e <= 28.0 else 2] += 1
			j.logs.erase(l[0])
		print("far " if far else "first ", "within 24, 24 to 28, over: ", n)
		land.free()
	quit()
