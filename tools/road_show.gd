extends "res://tools/hang_show.gd"
## Chụp các cảnh dừng xe ven đường: -- --road-show=<thư mục> --half=0..3

func snap(name: String) -> void:
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.save_png("%s/%02d_%s.png" % [dir, n, name])
	n += 1

func wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout

func until_ask() -> void:
	for i in 400:
		var u: RoomUI = m.homelife.ui
		if u and is_instance_valid(u):
			u._skip = true
			if u._opts.get_child_count() > 0 or not u.busy and not u.spots.is_empty(): return
		await get_tree().process_frame

func meet(c: Dictionary, k: int, xe: String = "") -> void:
	m.roadside.meet(c, m.streets._apply, func(_o): pass, xe)
	await until_ask()
	await wait(0.7)
	await snap(c.id + "_hoi")
	m.homelife.ui.picked.emit(k)
	for i in 12:
		await wait(0.55)
		var u: RoomUI = m.homelife.ui
		if u == null or not is_instance_valid(u) or u._cap.visible: break
		if i in [1, 3, 5]: await snap("%s_%d_%d" % [c.id, k, i])
	if m.homelife.ui: await snap("%s_%d_ket" % [c.id, k])
	while m.screens.is_open():
		if m.homelife.ui and is_instance_valid(m.homelife.ui): m.homelife.ui._skip = true
		await get_tree().process_frame

func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	n = 0
	Game.s.money = 500000
	m._menu_pause(true)
	if "--half=5" in OS.get_cmdline_user_args():      # nhìn từ trên xe: quán ven đường và lời nhắc
		m._menu_pause(false)
		m.wild._roam_t = 9999.0
		var c := 0
		for k in m.city.stalls:
			for s in m.city.stalls[k]:
				if c >= 3 or not m.map.is_drivable(s.road, 0.3): continue
				var d: Vector3 = m.map.edge_dir(m.map.nearest_edge(s.road).edge)
				for back in [14.0, 0.0]:
					m.bike.place(s.road - d * back, d)
					m.cam.global_position = m.bike.position - d * 6.0 + Vector3.UP * 3.0
					await wait(1.5)
					await snap("quan_%d" % back)
				c += 1
		get_tree().quit()
		return
	if "--half=6" in OS.get_cmdline_user_args() or "--half=7" in OS.get_cmdline_user_args():      # ảnh giới thiệu
		var night := "--half=7" in OS.get_cmdline_user_args()
		n = 70 if night else 60
		await m._on_free()
		m.screens.close()
		m._menu_pause(false)
		m.wild._roam_t = 9999.0
		Game.s.clock = (19.2 if night else 9.0) * 60.0
		m._apply_time()
		await wait(6.0)
		await snap("pho")
		m.hud.visible = false
		m.hud.root.modulate.a = 0.0
		m.feed.visible = false
		m.cam.set_process(false)
		m.cam.set_physics_process(false)
		var f: Vector3 = m.bike.forward()
		var r := f.cross(Vector3.UP)
		for v in [[3.6, 1.0, -1.6, 0.0], [3.0, 0.8, 1.7, 0.0], [4.2, 1.3, -1.0, 0.0]]:
			m.cam.global_position = m.bike.position + f * v[0] + Vector3.UP * v[1] + r * v[2]
			m.cam.look_at(m.bike.position + Vector3.UP * 1.75 + r * v[3])
			await wait(0.8)
			await snap("bia")
		get_tree().quit()
		return
	var half := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--half="): half = int(a.split("=")[1])
	n = half * 20
	if half < 3:
		for r in ContentWild.ROAM.slice(half * 4, half * 4 + 4):
			await meet(r, 0)
	elif half == 3:
		for t in [[1, 9.5], [3, 20.0]]:
			Game.s.clock = t[1] * 60.0
			m._apply_time()
			var p := Vector3.ZERO
			while ContentQuan.owner_at(p) != t[0]: p.x += 1.0
			m.roadside.tea(p)
			await until_ask()
			await wait(0.8)
			await snap("quan")
			press("Trà đá")
			await wait(2.0)
			await snap("quan_uong")
			if t[0] != 0:
				await until_ask()
				press("ngắm phố")
				await wait(1.3)
				await snap("quan_ngam")
			await until_ask()
			press("Đứng dậy")
			var f := 0
			while m.screens.is_open():
				var u: RoomUI = m.homelife.ui
				if u and is_instance_valid(u): u._skip = true
				f += 1
				if f % 100 == 0: print("chờ ", f, " màn ", m.screens.current, " bận ", u.busy if u else null, " đích ", u._goal if u else null, " nhãn ", u.spots.map(func(x): return x.text) if u else null)
				if f > 500: break
				await get_tree().process_frame
	else:
		for id in ["shipper", "quat", "bacu"]:
			var c: Dictionary = ContentStreet.CRASHES.filter(func(x): return x.id == id)[0]
			await meet(c, 0, {"shipper": "bike", "quat": "quat", "bacu": "nguoi"}[id])
	get_tree().quit()
