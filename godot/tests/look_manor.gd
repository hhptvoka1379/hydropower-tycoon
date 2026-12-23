extends SceneTree
## Pictures of the neighbours, in the real game. Run: look_manor.gd -- <folder> [<view> ...]

const VIEWS := ["begin", "noticed", "offer", "joan", "perry", "thomas", "bog", "close", "evening"]
var m: Node3D
var manor: Node3D
var out := ""

func _initialize() -> void:
	m = load("res://main.tscn").instantiate()
	root.add_child(m)
	await process_frame
	manor = m.get_node("Manor")
	m.swap("")
	var a := OS.get_cmdline_user_args()
	out = a[0]
	for v: String in VIEWS if a.size() < 2 else a.slice(1):
		await call(v)
	quit()

func wait(s: float) -> void:
	await create_timer(s).timeout

func shoot(name_: String, from: Vector2, at: Vector2, hour: float, up := 1.2) -> void:
	m.hour = hour
	m.pos = Vector3(from.x, m.land.height(from.x, from.y) + 0.05, from.y)
	var d: Vector3 = Vector3(at.x, m.land.height(at.x, at.y) + up, at.y) - (m.pos + Vector3(0, m.player.eye, 0))
	m.yaw = atan2(-d.x, -d.z)
	m.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await wait(1.2)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg(out.path_join(name_ + ".jpg"), 0.88)

func edge() -> Vector2:
	return manor._crossing() + manor.EDGE

func begin() -> void:
	await wait(3.0)
	await shoot("begin", edge(), edge() - Vector2(5, 0), 6.3)

func noticed() -> void:
	manor.begun = true
	manor.wait = 0.0
	manor._notice()
	await wait(1.0)
	await shoot("noticed", edge(), edge() - Vector2(5, 0), 6.4)

func offer() -> void:
	manor.stage = "offer"
	manor.offered = true
	manor._tell(manor.Talk.OFFER.slice(1))
	await shoot("offer", edge(), manor._at("edgar"), 6.5, 1.5)

func at_home(who: String, from: Vector2, hour: float) -> void:
	if manor.stage != "work":
		manor._yes()
	manor.lines = []
	manor.after = Callable()
	manor.hail = 100.0
	manor._go_home(who, false)
	manor.say(who, manor.talk.remark(who, m.tale), 9.0)
	await shoot(who, manor.home[who] + from, manor.home[who], hour)

func joan() -> void: await at_home("joan", Vector2(-1.5, -4.5), 9.0)
func perry() -> void: await at_home("perry", Vector2(3.5, 2.5), 10.0)
func thomas() -> void: await at_home("thomas", Vector2(4.0, 1.5), 11.0)

func bog() -> void:
	await thomas()
	var b: Vector2 = manor._bog()
	manor._snap("thomas", b, b + Vector2(-8, -12))
	manor.say("thomas", manor.Talk.BOG[0], 9.0)
	manor.next_bog = 1e9
	await wait(1.5)
	await shoot("bog", b + Vector2(3.0, 4.0), b, 11.0)

func close() -> void:
	m.tale.tell("finished", {jam = 4})
	await wait(1.0)
	manor._close()
	await wait(1.0)
	await shoot("close", edge() + Vector2(1.5, 0), edge() - Vector2(5, 0), 15.0)

func evening() -> void:
	manor.lines = []
	manor.wait = 0.0
	await wait(1.0)
	await shoot("evening", edge() + Vector2(1.5, 0), edge() - Vector2(5, 0), 19.3)
