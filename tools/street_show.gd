extends Node
## Chụp các cảnh đường phố mới: -- --street-show=<thư mục>
var m: Node
var out := ""
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out + "/" + n + ".png")
	print("[ảnh] ", n)
func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var b: Bike = m.bike
	b.input_enabled = false
	b.autopilot_speed = 0.0
	Game.s.clock = 10 * 60.0
	# tìm ngã tư có đèn trên đường hai chiều
	var tr: Traffic = m.traffic
	var node := -1
	var edge := -1
	for n in tr.light_nodes:
		for e in m.map.adj[n]:
			var ed: Dictionary = m.map.edges[e]
			if ed.kind == CityMap.Kind.MAIN and ed.oneway == 0 and ed.len > 120.0:
				node = n
				edge = e
		if edge >= 0: break
	var dir: Vector3 = (m.map.nodes[node] - m.map.nodes[m.map.other(edge, node)]).normalized()
	var right := dir.cross(Vector3.UP)
	b.place(m.map.nodes[node] - dir * 40.0 + right * 2.5, dir)
	m.city.build_all_near(b.position)
	m.cam.snap()
	m.gps.set_destination(m.map.landmark_pos("hoguom") if CityMap.LANDMARKS.has("hoguom") else Vector3.ZERO, "thử")
	await wait(1.5)
	await snap("den")
	tr.vehicles.clear()
	m.street.clear()
	m.street._t = 999.0
	b.place(m.map.nodes[node] - dir * 90.0 + right * 2.5, dir)
	m.cam.snap()
	var p := b.position
	tr.process_mode = Node.PROCESS_MODE_DISABLED
	var x := -5.0
	for k in tr.kinds.size():
		if tr.kinds[k].tag in ["quat", "bagac"]:
			var mi := MeshInstance3D.new()
			mi.mesh = tr.kinds[k].mm.mesh if tr.kinds[k].has("mm") else tr.kinds[k].node.multimesh.mesh
			mi.material_override = m.street._mat
			m.add_child(mi)
			mi.position = p + dir * 9.0 + right * x
			mi.rotation.y = atan2(dir.x, dir.z) + 2.4
			x += 2.6
	x = -7.5
	for k in ["nguoi", "sinhvien", "bacu", "ganhhang", "cho", "oto"]:
		var q := p + dir * 15.0 + right * x
		var e: Dictionary = m.street.spawn(k, "park", q, q + (right if k != "oto" else dir) * 5.0, 0.0)
		if k == "sinhvien":
			m.street.knock(e)
		x += 2.6
	m.hud.bubble("Tôi bảy mươi rồi, đừng có dọa tôi!", p + dir * 15.0 - right * 2.3)
	await wait(0.6)
	await snap("dan_canh")
	m.streets._open_crash(ContentStreet.CRASHES[1])
	await wait(0.2)
	m.screens.finish_telling()
	await wait(0.3)
	await snap("bang")
	get_tree().quit()
