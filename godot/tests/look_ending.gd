extends SceneTree
## Pictures of the end: your door, the page, the last line, Juno on her grass, and the morning after. look_ending.gd -- <folder>

var m: Node3D
var talker: Node3D
var out := ""

func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	talker = m.get_node("Talker")
	m.swap("")
	out = OS.get_cmdline_user_args()[0]
	var manor: Node3D = m.get_node("Manor")
	var end: Node3D = talker.get_node("Ending")
	manor._yes()
	manor.lines = []
	manor.after = Callable()
	for who: String in ["joan", "perry", "ann", "will", "bram"]:
		talker.talk.ended[who] = "well"
	talker.talk.tones.bram = {kind = 3, dry = 0, rude = 0}
	m.tale.tell("finished", {jam = 4})
	manor.stage = "work"
	manor.kept.closed = m.tale.day
	m.hour = 19.4
	m.tale.tell("given", {what = "cottage"})
	m.get_node("Guide").go("cottage")
	await create_timer(3.0).timeout
	await _shoot("1-door")
	end.t = end.SIT
	await create_timer(1.0).timeout
	end._to("names")
	end.night.color.a = 1.0
	end.t = 60.0 * 0.0 + 2.0 + end.lines.size() * end.LINE + 1.5
	await create_timer(0.6).timeout
	await _shoot("2-names")
	end._to("last")
	end.t = 5.0
	await create_timer(1.5).timeout
	await _shoot("3-last")
	end._wake()
	await create_timer(0.8).timeout
	end.t = 3.55
	await create_timer(1.0).timeout
	m.hour = 9.0
	await _by_her("4-grass")
	m.tale.day += 1
	m.tale.tell("day", {day = m.tale.day})
	m.hour = 8.0
	await create_timer(0.5).timeout
	m.get_node("Guide").go("bram")
	await create_timer(2.5).timeout
	await _shoot("5-gate")
	talker.get_node("Juno").waiting = false
	talker.get_node("Juno").way.clear()
	talker.get_node("Juno")._stand(m.place.bram, Vector2(240.6, 284.2), Vector2(243, 283))
	await _by_her("6-collar")
	quit()

func _by_her(name_: String) -> void:
	var g: Vector2 = talker.get_node("Juno").GRASS
	var from := g + Vector2(-6.0, 5.0)
	m.arrive(Vector3(from.x, m.land.height(from.x, from.y) + 0.05, from.y), Vector3(g.x, m.land.height(g.x, g.y) + 1.0, g.y))
	await create_timer(2.0).timeout
	await _shoot(name_)

func _shoot(name_: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name_ + ".jpg"), 0.88)
