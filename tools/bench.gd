extends Node
## Đo độ nặng của một mức đồ họa: xe đứng ở phố đông. -- --bench --gfx=N
## Thêm --detail: lần lượt tắt từng phần để biết phần nào nặng.
var m: Node

func measure(label: String) -> void:
	await get_tree().create_timer(0.6).timeout
	var n0 := Engine.get_frames_drawn()
	var t0 := Time.get_ticks_msec()
	var cpu := 0.0
	var k := 0
	while Time.get_ticks_msec() - t0 < 3000:
		await get_tree().process_frame
		cpu += Performance.get_monitor(Performance.TIME_PROCESS)
		k += 1
	print("ĐO mức %d %s: %.1f ms một hình (tính toán %.1f ms) · %d lệnh vẽ · %d nghìn tam giác" % [Gfx.level, label, (Time.get_ticks_msec() - t0) / float(maxi(1, Engine.get_frames_drawn() - n0)), cpu / k * 1000.0,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])

func run() -> void:
	Gfx._auto = false
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	m.bike.input_enabled = false
	m._place_at("hoguom")
	m.city.build_all_near(m.bike.position)
	Game.s.phase = "sang"
	Game.s.clock = 600.0
	for d in [1, 7]:       # đổi chặng Tết: dựng lại đồ trang trí, xem bước lâu nhất
		Game.s.day = d
		m.city.tet.stage = m.city.tet._want()
		m.city.tet._queue.assign(m.city.chunks.keys())
		var worst := 0.0
		var sum := 0.0
		while not (m.city.tet._queue.is_empty() and m.city.tet._job.is_empty()):
			var t1 := Time.get_ticks_usec()
			m.city.tet._step()
			var ms := (Time.get_ticks_usec() - t1) / 1000.0
			if ms > 15.0: print("ĐO chậm ", snappedf(ms, 0.1), " còn ", m.city.tet._job.get("todo", []).size(), " ", m.city.tet._job.get("parts", []).size(), " kit ", m.city.tet._job.kit.v.size() if m.city.tet._job.has("kit") else -1)
			worst = maxf(worst, ms)
			sum += ms
		print("ĐO phố Tết ngày %d: %d ô, cả thảy %.0f ms, bước lâu nhất %.1f ms" % [d, m.city.chunks.size(), sum, worst])
	await get_tree().create_timer(2.0).timeout
	await measure("đủ cả, sáng")
	if "--detail" in OS.get_cmdline_user_args():
		var tot := {}
		for c in m.city.chunks.values():
			var i := 0
			for x in c.get_children().filter(func(q): return q is MeshInstance3D):
				var key: String = "đồ nhỏ" if x.is_in_group("fine") else ("biển" if x.material_override == m.city.mat_sign else "nhà, cây")
				tot[key] = tot.get(key, 0) + x.mesh.surface_get_array_len(0) / 3
				i += 1
		print("ĐO số tam giác trong %d ô phố: %s" % [m.city.chunks.size(), tot])
		for x in [["không bảng số", m.hud], ["không bản đồ nhỏ", m.hud.minimap], ["không xe cộ", m.traffic], ["không người đi bộ", m.street], ["không nhà phố", m.city]]:
			x[1].visible = false
			await measure(x[0])
			x[1].visible = true
		get_viewport().disable_3d = true
		await measure("tắt hẳn 3D")
	else:
		Game.s.phase = "toi"
		Game.s.clock = 1200.0
		await measure("đủ cả, tối")
	get_tree().quit()
