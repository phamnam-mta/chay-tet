extends Node
## Chụp phố ở nhiều nơi, nhiều giờ: -- --view-show=<thư mục>
var m: Node
var out := ""
var kind := 0      # 0 phố, 1 đường lớn, 2 ngõ
var mk := false
func city_market(e: int) -> bool:
	return CityMap.hash01(e, 77, 3) < 0.07
func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	m.bike.input_enabled = false
	m.bike.autopilot_speed = 0.0
	var i := 0
	var part := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="): part = int(a.split("=")[1])
		if a.begins_with("--kind="): kind = int(a.split("=")[1])
		if a.begins_with("--tet-day="): Game.s.day = int(a.split("=")[1])
		if a == "--market": mk = true
	for q in [["phoco", 18.3], ["thanhxuan", 21.0], ["phoco", 16.8], ["caugiay", 14.0], ["tayho", 9.0], ["phoco", 20.0], ["tayho", 9.0], ["dongda", 16.0], ["badinh", 9.5], ["thanhxuan", 20.0]].slice(part * 2, part * 2 + 2):
		var p: Vector3 = Vector3.ZERO
		var best := -1
		for e in m.map.edges.size():
			var ed: Dictionary = m.map.edges[e]
			var c: Vector3 = (m.map.nodes[ed.a] + m.map.nodes[ed.b]) * 0.5
			if ed.kind == [CityMap.Kind.STREET, CityMap.Kind.MAIN, CityMap.Kind.ALLEY][kind] and ed.len > (45.0 if kind == 2 else 80.0) and best < 0 and (not mk or city_market(e)) and (m.map.district_at(Vector2(c.x, c.z)) == {"phongtro": "thanhxuan", "hoguom": "dongda"}.get(q[0], q[0])):
				best = e
				break
		if best < 0:
			print("[bỏ] ", q); continue
		var d: Vector3 = m.map.edge_dir(best)
		p = m.map.nodes[m.map.edges[best].a] + d * 25.0 + d.cross(Vector3.UP) * 1.8
		Game.s.phase = "sang" if q[1] < 11.5 else ("chieu" if q[1] < 17.5 else "toi")
		Game.s.clock = q[1] * 60.0
		m.bike.place(p, d)
		if "--rain" in OS.get_cmdline_user_args():
			Game.s.day = 4
			Game.s.phase = "toi"
			Game.s.clock = 20 * 60.0
			m.sky.wet = 1.0
		var n0: int = m.city.stats.chunks_built
		var t0 := Time.get_ticks_msec()
		m.city.build_all_near(p)
		var worst := 0.0
		var j: Dictionary = m.city._start_chunk(m.city.chunks.keys()[3])
		var nst := 0
		while true:
			var t1 := Time.get_ticks_usec()
			var fin: bool = m.city._step_chunk(j)
			nst += 1
			worst = maxf(worst, (Time.get_ticks_usec() - t1) / 1000.0)
			if fin: break
		print("[dựng] ", nst, " bước, bước lâu nhất ", worst, " ms; ", (Time.get_ticks_msec() - t0) / maxf(1.0, m.city.stats.chunks_built - n0), " ms mỗi ô")
		m.cam.snap()
		await get_tree().create_timer(1.2).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(out + "/%d%d_%s.jpg" % [part, i, q[0]], 0.92)
		print("[ảnh] ", q, " lệnh vẽ ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tam giác ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		if "--bong" in OS.get_cmdline_user_args():      # xuất bản đồ bóng nhà để soi
			m.city.shade._march.get_texture().get_image().save_png(out + "/bong%d%d.png" % [part, i])
			m.city.shade._high.get_texture().get_image().save_png(out + "/cao%d%d.png" % [part, i])
			print("[bóng] tâm ", m.city.shade._at, " xe ", m.bike.position, " nắng ", m.sky.sun.basis.z, " số lần tính ", m.city.shade.updates, " hướng xe ", d)
		if "--budget" in OS.get_cmdline_user_args(): await budget()
		i += 1
	get_tree().quit()

func _prims() -> int:
	for k in 3: await RenderingServer.frame_post_draw
	return RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)

func budget() -> void:
	## Mỗi loại tốn bao nhiêu tam giác: tắt từng loại rồi trừ ra. Dòng cuối là phần của lượt vẽ bóng.
	get_tree().paused = true
	var all: int = await _prims()
	var groups := {}
	for c in m.city.chunks.values():
		for k in c.get_child_count():
			var ch: Node = c.get_child(k)
			var g := "ô %s" % (ch.get_meta("loai", "?") if ch is GeometryInstance3D else ch.get_class() + str(ch.name).rstrip("0123456789"))
			if not groups.has(g): groups[g] = []
			groups[g].append(c.get_child(k))
	for n in m.city.get_children() + m.get_children():
		if n is Node3D and not n.name.begins_with("Chunk_") and n != m.city and n.visible: groups["%s %s" % [n.name, n.get_script().resource_path.get_file() if n.get_script() else ""]] = [n]
	for g in groups:
		var on: Array = groups[g].filter(func(n): return n.visible)
		for n in on: n.visible = false
		var d: int = all - await _prims()
		for n in on: n.visible = true
		if d > 4000: print("[tốn] ", g, ": ", d)
	for l in m.find_children("*", "DirectionalLight3D", true, false):
		if l.shadow_enabled:
			l.shadow_enabled = false
			print("[tốn] lượt bóng: ", all - await _prims(), " / ", all)
			l.shadow_enabled = true
	get_tree().paused = false
