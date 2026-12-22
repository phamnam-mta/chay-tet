extends "res://tools/street_test.gd"
## Thử tai tiếng, khóa tài khoản, việc lặt vặt, gặp dọc đường, chạy tự do, hai kết riêng:
## godot --headless --fixed-fps 60 -- --wild-test

func fresh() -> void:
	Game.new_game()
	Game.s.day = 3
	Game.s.phase = "chieu"
	Game.s.clock = 13 * 60.0
	Game.s.money = 500000
	m.wild.new_phase()
	m.wild._hit_cd = 0.0

func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	b = m.bike
	seed(5)
	m.traffic.process_mode = Node.PROCESS_MODE_DISABLED
	m.police.posts.clear()
	for e in m.map.edges.size():
		var ed: Dictionary = m.map.edges[e]
		if ed.kind == CityMap.Kind.MAIN and ed.oneway == 0 and ed.len > 130.0:
			edge = e
			break
	dir = m.map.edge_dir(edge)
	right = dir.cross(Vector3.UP)
	m.wild._roam_t = 9999.0

	# 1. tông nhiều thì nổi tiếng dần, rồi bị khóa, rồi được mở
	fresh()
	var lv := [WildDirector.level()]
	for i in 12:
		m.wild._hit_cd = 0.0
		m.wild.hit("vehicle" if i % 4 else "person")
		if WildDirector.level() != lv[-1]: lv.append(WildDirector.level())
	check("tai tiếng tăng từng nấc", 1 in lv and 2 in lv, str(lv))
	check("biệt danh theo kiểu phá", WildDirector.nick() == "Búa Tạ Triều Khúc", WildDirector.nick())
	while not WildDirector.locked() and Game.count("hits") < 40:
		m.wild._hit_cd = 0.0
		m.wild.hit("vehicle")
	check("quá tay thì khóa tài khoản", WildDirector.locked(), "sau %d vụ" % Game.count("hits"))
	var of: Array = Story.make_offers(b.position, 3)
	check("bị khóa vẫn có việc lặt vặt", of.size() == 3 and of[0].cargo, str(of.map(func(x): return x.id)))
	Game.s.lock_until = WildDirector._abs() - 1.0
	m.wild.tick(0.016)
	check("hết giờ thì mở khóa", not WildDirector.locked())
	check("mở khóa có khách lại", Story.make_offers(b.position, 3).size() >= 3)
	await wait(8.0)
	check("bạn cùng phòng nhắn về cái clip", Game.s.messages.any(func(x): return "clip" in str(x)))
	var w := WildDirector.score()
	m.wild.night()
	check("qua đêm thì nguội bớt", WildDirector.score() < w)

	# 2. hết tiền: có việc chở hàng
	fresh()
	Game.s.money = 10000
	of = Story.make_offers(b.position, 3)
	check("hết tiền có việc chở hàng", of.any(func(x): return x.get("cargo", false)))

	# 3. chuyện lớn dần thay cho bảng va chạm thường, rồi trả tiền nhanh
	fresh()
	for i in 4:
		m.wild._hit_cd = 0.0
		m.wild.hit("vehicle")
	reset(3.0, 0.0)
	no_spawn()
	m.streets._begin("bike")
	await wait(2.6)
	check("chuyện người quay clip", m.screens.is_open() and Game.flag("w_clip"))
	await answer(1)
	check("đi tiếp được", not get_tree().paused and not m.screens.is_open())
	Game.s.phase_modals = StreetDirector.MODALS
	var mon: int = Game.s.money
	m.streets._begin("bike")
	await wait(2.6)
	check("đụng quá nhiều: trả nhanh, không bảng", not m.screens.is_open() and Game.s.money < mon, "%d -> %d %s %s" % [mon, Game.s.money, m.screens.current, m.screens.find_children("*", "Label", true, false).map(func(x): return x.text.left(60))])

	# 4. mọi cuộc gặp, mọi lựa chọn
	var fails := 0
	for r in ContentWild.ROAM:
		for i in r.options.size():
			fresh()
			reset(3.0, 0.0)
			no_spawn()
			m.streets._pending = {}
			m.wild.place_spot(r, b.position + dir * 3.0)
			await wait(0.4)
			if not m.screens.is_open():
				fails += 1; print("   không mở: ", r.id); continue
			await answer(i)
			if get_tree().paused or m.screens.is_open():
				fails += 1; print("   kẹt: ", r.id, " ", i)
			if r.options[i].fx.has("ride"):
				if m.director.state != "riding" and m.director.state != "to_pickup": fails += 1; print("   chuyến không mở ", m.director.state)
				m.director.cancel()
	check("mọi cuộc gặp dọc đường", fails == 0, "%d hỏng" % fails)
	var ok_spot := 0
	for i in 30:
		m.wild.clear_spot()
		m.wild._try_spot()
		if not m.wild.spot.is_empty(): ok_spot += 1
	check("tự tìm được chỗ đặt cuộc gặp", ok_spot > 12, "%d/30" % ok_spot)
	m.wild.clear_spot()

	# 4b. quán trà đá ven đường: tìm thấy quán, dừng lại, bấm E, uống, đứng dậy
	fresh()
	m.wild._roam_t = 9999.0
	var seen := 0
	var st := {}
	for k in m.city.stalls:
		for s in m.city.stalls[k]:
			seen += 1
			if st.is_empty() and m.map.is_drivable(s.road, 0.3): st = s
	check("phố có quán trà đá ngồi được", seen > 3, "%d quán quanh đây" % seen)
	if not st.is_empty():
		m._menu_pause(false)
		b.place(st.road, m.map.edge_dir(m.map.nearest_edge(st.road).edge))
		await wait(0.8)
		check("tới gần quán thì có lời nhắc", not m.wild.stall.is_empty() and m.hud._hint_b.visible)
		var e0: float = Game.s.energy
		var m0: int = Game.s.money
		check("bấm E là vào ngồi", m.wild.sit_down())
		await answer(0)
		check("uống xong thì khỏe hơn, trả tiền, lên xe được", Game.s.energy > e0 and Game.s.money < m0 and not get_tree().paused and not m.stage.is_open(), "%s %s %s" % [Game.s.energy - e0, Game.s.money - m0, m.screens.current])

	# 5. hai kết
	fresh()
	Game.set_flag("hoi_bi_tong")
	check("kết đội trưởng đội né", Week.ending().title == "Đội trưởng đội né", Week.ending().title)
	fresh()
	for i in 9: Game.inc("roam_n")
	check("kết người biết mọi con ngõ", Week.ending().title == "Người biết mọi con ngõ", Week.ending().title)
	Game.s.promises.ve = true
	check("có vé thì vẫn về nhà", Week.ending().title != "Người biết mọi con ngõ", Week.ending().title)

	# 6. chạy tự do không đụng lượt đang lưu
	fresh()
	Game.s.money = 777000
	Game.save()
	m._on_free()
	await wait(1.0)
	await answer(0)
	Game.save()
	check("chạy tự do bắt đầu", Game.s.get("free", false) and not get_tree().paused)
	Game.s.clock = 1439.0
	await wait(4.0)
	check("giờ quay vòng, không hết buổi", Game.s.clock < 1440.0 and not m.screens.is_open(), Game.clock_text())
	check("không có khách cốt truyện", Story.make_offers(b.position, 4).all(func(x): return x.char == "guest"))
	Game.load_save()
	check("lượt đang lưu còn nguyên", Game.s.money == 777000 and not Game.s.get("free", false), str(Game.s.money))
	print("KẾT QUẢ: %d hỏng" % bad)
	get_tree().quit()
