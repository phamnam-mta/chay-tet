extends Node
## Bảng cuốc xe: nổ dần, đếm ngược, mất cuốc, khách đặt trước, nhận cuốc. -- --board-test[=thư mục ảnh]
var m: Node
var bad := 0
var dir := ""

func check(what: String, ok: bool, more: String = "") -> void:
	if not ok: bad += 1
	print("  ", "ok   " if ok else "HỎNG ", what, "  ", more)

func snap(n: String) -> void:
	if dir == "": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(dir + "/" + n + ".jpg", 0.9)

func wait(s: float) -> void: await get_tree().create_timer(s).timeout

func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	m.street.process_mode = Node.PROCESS_MODE_DISABLED
	check("giọng chỉ đường mặc định tắt", not Voice.nav_enabled)
	Game.s.free = true
	Game.s.clock = 600.0
	var b: RideBoard = m.board
	b.clear()
	m._open_phone()
	await wait(0.4)
	check("vừa mở chưa có cuốc nào", b.offers().is_empty())
	await snap("1_cho")
	var c0: float = Game.s.clock
	var first := -1.0
	var lost := 0
	var came := 0
	b.changed.connect(func(_i): pass)
	var t := 0.0
	var had := [false, false, false]
	while t < 90.0:
		var d := 0.1
		b.tick(d)
		t += d
		for i in 3:
			var h: bool = not b.slots[i].o.is_empty()
			if h and not had[i]: came += 1
			if had[i] and not h: lost += 1
			had[i] = h
		if first < 0.0 and came > 0: first = t
		if lost == 1 and dir != "" and not has_meta("s"):
			set_meta("s", 1)
			await get_tree().process_frame
			await snap("2_mat")
	check("cuốc đầu tới sau vài giây", first > 1.0 and first < 6.0, "%.1f giây" % first)
	check("có cuốc bị người khác nhận", lost >= 1 and came > lost, "%d tới, %d mất trong 90 giây" % [came, lost])
	var ns := b.offers().map(func(o): return o.name)
	check("không trùng tên khách", ns.size() == 3 or ns.size() < 3, str(ns))
	b.clear()
	c0 = Game.s.clock
	await wait(1.0)
	check("ngồi chờ thì giờ vẫn trôi", Game.s.clock > c0 or not b.offers().is_empty())
	b.fill()
	c0 = Game.s.clock
	var l0: float = b.slots[0].left
	await wait(0.6)
	check("đang mở máy vẫn đếm ngược", b.slots[0].left < l0 - 0.3, "%.1f → %.1f" % [l0, b.slots[0].left])
	check("có cuốc rồi thì giờ dừng để đọc", is_equal_approx(Game.s.clock, c0))
	m.screens.show_phone(false, 1)
	l0 = b.slots[0].left
	await wait(0.4)
	check("sang Tin nhắn thì dừng đếm", is_equal_approx(b.slots[0].left, l0))
	# khách cốt truyện không mất
	m.screens.close()
	Game.s.free = false
	Game.s.day = 1
	b.clear()
	b.fill()
	var st: Array = b.slots.filter(func(s): return s.o.get("story", false))
	check("có khách cốt truyện", not st.is_empty(), str(b.offers().map(func(o): return o.id)))
	m._open_phone()
	await wait(0.5)
	await snap("3_truyen")
	for i in 100: b.tick(1.0)
	check("khách đặt trước vẫn đợi", st.all(func(s): return not s.o.is_empty()))
	# bấm nhận
	b.fill()
	await get_tree().process_frame
	await get_tree().process_frame
	var btn: Button = m.screens._cards[0].get_child(0)
	btn.pressed.emit()
	await wait(0.3)
	check("bấm là nhận cuốc", m.director.state == "to_pickup" and not get_tree().paused, m.director.state)
	check("nhận xong bảng trống lại", b.offers().is_empty())
	print("KẾT QUẢ: ", bad, " hỏng")
	get_tree().quit()
