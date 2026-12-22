extends Node
## Chụp mặt đường đẹp, xấu và cảnh tắc: -- --wear-show=<thư mục>
var m: Node
var out := ""
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + n + ".png")
	print("[ảnh] ", n)
func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.s.clock = 8 * 60.0
	m.bike.input_enabled = false
	m.traffic.jam_on = false
	var n := [0, 0, 0]
	for e in m.map.edges.size():
		if m.map.edges[e].kind != CityMap.Kind.BRIDGE: n[m.city.road_grade(e)] += 1
	print("đoạn đẹp/thường/xấu: ", n, " ổ gà ", m.city.potholes.size(), " nắp cống ", m.city.covers.size())
	var want := {} if OS.get_environment("CHI_DIEN") != "" else {"o_ga": m.city.potholes, "nap_cong": m.city.covers, "va": m.city.patches.map(func(x): return x[0])}
	for k in want:
		var best := INF
		for e in m.map.edges.size():      # đường xấu, loại phố hai chiều có nhiều nhà
			var ed: Dictionary = m.map.edges[e]
			if ed.kind != CityMap.Kind.STREET or ed.len < 90.0 or m.city.road_grade(e) != 2: continue
			var d: Vector3 = m.map.edge_dir(e)
			for q in want[k]:
				var s: float = (q - m.map.nodes[ed.a]).dot(d)
				if best == INF and s > 30.0 and s < ed.len - 20.0 and absf((q - m.map.nodes[ed.a]).dot(d.cross(Vector3.UP))) < 4.0:
					best = 0.0
					await _at(e, (s - 7.0) / ed.len, -1.0)
					await snap(k)
	for e in m.map.edges.size():
		var ed: Dictionary = m.map.edges[e]
		if ed.kind == CityMap.Kind.MAIN and ed.oneway == 0 and ed.len > 110.0:
			await _at(e, 0.1)
			m.traffic.start_jam(e, ed.a)
			await _at(e, 1.0 - 62.0 / ed.len)
			await wait(1.0)
			await snap("tac")
			break
	m.hud.mirror.visible = true
	m.bike.set_passenger(true, Color("#c8506a"), true)
	m.hud.note("Điện thoại trong tay cô rung liên tục. Cô úp màn hình xuống đùi.")
	m.hud.mirror.female = true
	for c in ["phone", "laugh", "cry", "away", "sneeze", "sing"]:
		m.hud.mirror.act(c)
		await wait(0.4)
		await snap("guong_" + c)
	m.streets._open_crash(ContentStreet.CRASHES[0])
	for i in 14:
		await wait(1.0)
		await snap("va_%02d" % i)
		if i in [6, 8]:
			var ev := InputEventKey.new()
			ev.keycode = KEY_1
			ev.physical_keycode = KEY_1
			ev.pressed = true
			Input.parse_input_event(ev)
	get_tree().quit()

func _at(e: int, t: float, off: float = 2.0) -> void:
	var ed: Dictionary = m.map.edges[e]
	var d: Vector3 = m.map.edge_dir(e)
	m.bike.place(m.map.nodes[ed.a].lerp(m.map.nodes[ed.b], t) + d.cross(Vector3.UP) * off, d)
	m.city.build_all_near(m.bike.position)
	m.cam.snap()
	await wait(0.6)
