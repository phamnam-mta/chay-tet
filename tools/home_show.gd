extends Node
## Đi qua luồng phòng trọ, tin nhắn, bữa ăn, gọi video, kết và chụp: -- --home-show=<thư mục>
var m: Node
var out := ""
var n := 0
var part := 1

func _shot(name: String, wait: int = 14) -> void:
	for i in wait: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%02d_%s.jpg" % [out, n, name], 0.9)
	n += 1

func _press(i: int) -> void:
	m.screens.finish_telling()
	var bs: Array = m.screens.root.find_children("*", "Button", true, false).filter(func(b): return not b.is_queued_for_deletion() and not b.disabled and b.is_visible_in_tree())
	bs[i].pressed.emit()
	m.stage._fade.modulate.a = 0.0

func _ev(id: String) -> void:
	m._play_events(Week._all_events().filter(func(e): return e.id == id), func(): pass)

func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--part="): part = int(a.split("=")[1])
	m._on_new_game("Tùng", "Nam Định")
	if part == 1:
		await _one()
	elif part == 5:
		await _five()
	elif part == 4:
		await _four()
	elif part == 2:
		await _two()
	else:
		await _three()
	print("[ảnh] ", n)
	get_tree().quit()

func _one_old() -> void:
	await _shot("mo_man", 24)
	m.homelife.flush()
	await _shot("rung", 20)
	m.screens.finish_telling()
	await _shot("phong_chon")
	_press(0)
	await _shot("doc_tin_1", 30)
	m.screens.finish_telling()
	await _shot("doc_tin_2")
	_press(0)
	await _shot("tra_loi")
	_press(-1)
	await _shot("dau_ngo", 20)
	_press(0)
	await _shot("ngoai_duong", 20)
	Game.add_money(45000, "Cuốc xe")
	m._ping_t = 0.0
	await _shot("tien_vao", 30)

func _two() -> void:
	n = 20
	m.homelife.flush()
	m.screens.close()
	m.offers = Story.make_offers(m.bike.position, 3)
	for t in 4:
		m.screens.show_phone(m.offers, true, t)
		m._menu_pause(true)
		await _shot("dt%d" % t)
	m.screens.close()
	Game.s.phase = "sang"
	m._end_phase()
	m.screens.finish_telling()
	await _shot("trua", 20)
	_press(0)
	await _shot("an", 20)
	m.screens.close()
	_ev("d2_invite")
	m.screens.finish_telling()
	await _shot("nhom")
	_press(0)
	await _shot("lau", 20)
	m.screens.close()

func _three() -> void:
	n = 40
	m.screens.close()
	_ev("d2_video")
	await _shot("goi_den")
	_press(0)
	await _shot("goi_video", 24)
	m.screens.finish_telling()
	await _shot("goi_video_chon")
	m.screens.close()
	_ev("d1_room")
	m.screens.finish_telling()
	await _shot("phong_toi")
	m.screens.close()
	Game.s.promises.ve = true
	m._show_ending()
	await _shot("ket1", 24)
	m.screens.finish_telling()
	await _shot("ket2", 24)

func _room(text: String) -> void:
	for i in m.homelife.ui.spots.size():
		if m.homelife.ui.spots[i].text.contains(text):
			m.homelife.ui._go(i)

func _wait_free() -> void:
	while m.screens.current == "room" and m.homelife.ui.busy: await get_tree().process_frame

func _skip() -> void:
	m.homelife.ui._skip = true

func _one() -> void:
	m.stage._fade.modulate.a = 0.0
	await _shot("sang", 20)
	_skip()
	await _wait_free()
	m.stage._fade.modulate.a = 0.0
	await _shot("tu_do", 25)
	_room("Sơn")
	await _shot("di", 12)
	await _shot("lay_son", 45)
	while m.homelife.ui._opts.get_child_count() == 0:
		_skip()
		await get_tree().process_frame
	await _shot("hoi")
	_press(0)
	await _shot("son_day", 40)
	_skip()
	await _wait_free()

func _four() -> void:
	n = 60
	m.homelife._woke = true
	_skip()
	await _wait_free()
	m.stage.set_son({"pose": "floor", "anim": "phone", "at": Vector3(-1.3, 0.14, -1.1), "yaw": 0.35})
	_room("Nấu")
	for i in 40: await get_tree().process_frame
	while m.homelife.ui._opts.get_child_count() == 0:
		_skip()
		await get_tree().process_frame
	_press(1)
	await _shot("nau", 5)
	_skip()
	await _shot("an", 50)
	while m.homelife.ui.busy:
		_skip()
		await get_tree().process_frame
	await _shot("suc", 8)

func _five() -> void:
	n = 70
	_skip()
	await _wait_free()
	_room("Điện thoại")
	while m.screens.current != "phone": await get_tree().process_frame
	await _shot("dt")
	for w in ["Chủ trọ", Game.s.mom.capitalize()]:
		m.screens._thread = w
		m.screens.show_phone([], false, 1)
		await _shot("chat")
		var k: String = Chats.key(w)
		m.homelife.reply(k, Chats.options(k)[0])
		m.screens.refresh_thread(w)
		await _shot("chat_go")
		m.homelife.flush()
		await _shot("chat_dap")
