extends Node
## Saves pictures of set views. Run: godot --path godot -- --look <folder> <view> [<view> ...]

const VIEWS := {   # hour, x, z, look at, tool, mode
	"dawn": [6.3, 9.6, 8.5, Vector3(0, 0.7, -3), "rod", ""],
	"day": [12.0, 9.6, 8.5, Vector3(0, 0.7, -3), "billhook", ""],
	"dusk": [18.9, 9.6, 8.5, Vector3(0, 0.9, -3), "lever", ""],
	"pool-dawn": [6.6, 9.6, -9.5, Vector3(0, 0.4, -24), "rope", ""],
	"pool-dusk": [19.1, 9.6, -9.5, Vector3(0, 0.6, -24), "rope", ""],
	"sheet": [8.4, 9.6, 8.5, Vector3(0, 0.9, -3), "rod", "sheet"],
	"map": [10.5, 10.0, 4.0, Vector3(0, 0.9, -3), "rod", "map"],
	"pouch": [10.5, 9.6, 8.5, Vector3(0, 0.9, -3), "rod", "pockets"],
	"satchel": [15.0, 14.6, 11.8, Vector3(18, 1.2, 13.4), "rod", "pockets"],
	"wheel": [9.0, 9.6, 8.5, Vector3(0, 0.9, -3), "rod", "wheel"],
	"stall": [11.0, 14.6, 11.8, Vector3(18, 1.5, 13.2), "billhook", ""],
	"horse": [14.0, 11.6, 5.5, Vector3(13.3, 1.3, -1.5), "rope", ""],
	"mill": [9.6, 4.4, 21.0, Vector3(-9, 2.4, 35), "rod", ""],
	"jam": [11.0, 0.8, 4.2, Vector3(0.2, -0.3, -2), "lever", ""],
	"rash": [11.0, 0.8, 4.2, Vector3(0.2, -0.5, -2), "lever", ""],
	"top": [9.0, 3.0, -1.6, Vector3(-2, -1.0, 12), "lever", ""],
	"log": [10.0, 9.0, 1.4, Vector3(5.5, 0.3, -1.2), "billhook", ""],
}

func _ready() -> void:
	_go.call_deferred()

func _go() -> void:
	var m := get_parent()
	var a := OS.get_cmdline_user_args()
	var at := a.find("--look")
	var jpg := "--jpg" in a
	for name_ in VIEWS.keys() if a[at + 2] == "all" else a.slice(at + 2):
		if not VIEWS.has(name_):
			continue
		var v: Array = VIEWS[name_]
		m.set_process(false)
		m.hour = v[0]
		m.set_physics_process(false)
		m.pos = Vector3(v[1], m.land.height(v[1], v[2]) + (1.7 if name_ == "top" else 0.0), v[2])
		var d: Vector3 = v[3] - (m.pos + Vector3(0, m.player.eye, 0))
		m.yaw = atan2(-d.x, -d.z)
		m.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		m.mode = v[5] if v[5] else "x"
		m.swap(v[5])
		if v[5]:
			m.mode = v[5]
			m.pockets.open = v[5] == "pockets"
			m.wheel.show_wheel(v[5] == "wheel")
		m.hands.tool = m.hands.TOOLS.find(v[4])
		m.pockets.satchel = name_ == "satchel"
		if name_ == "map":
			for p in [[17, 5], [21, -8], [27, -8], [19, 20], [9, 28], [9, -20], [10, 4]]:
				m.paper.walk(Vector3(p[0], 0, p[1]))
		if name_ == "rash":     # keep tearing out the lowest log you can shift until it goes
			for pulls in 8:
				if m.place.jam.floods > 0:
					break
				var can: Array = m.place.jam.logs.filter(func(p: Dictionary) -> bool: return m.place.jam.effort(p) < 26.0)
				var low: Dictionary = can.reduce(func(p: Dictionary, q: Dictionary) -> Dictionary: return q if q.a.y + q.b.y < p.a.y + p.b.y else p)
				var out: Dictionary = m.place.take(low.id)
				m._follow(out)
				print("rash: pull ", pulls + 1, "  fell ", out.fell.size(), "  swept ", out.swept.size(), "  water %.2f" % out.drop, "  flood ", out.flood, "  hours lost ", m.lost)
			for i in 45:
				await get_tree().process_frame
				m._process(0.03)
		for i in 26:           # settle without waiting on the slow drawing
			m._process(0.06)
			m.hour = v[0]
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		if jpg:
			im.save_jpg(a[at + 1].path_join(name_ + ".jpg"), 0.88)
		else:
			im.save_png(a[at + 1].path_join(name_ + ".png"))
	get_tree().quit()
