extends Node
## Chụp các cảnh đi chơi, ví và tin nhắn để xem bố cục: -- --hang-show=<thư mục>
var m: Node
var dir := ""
var n := 0

func shot(sec: float = 1.6) -> void:
	await get_tree().create_timer(sec).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/h%02d.png" % [dir, n])
	n += 1

func press(part: String) -> void:
	for b in m.screens.root.find_children("*", "Button", true, false):
		if b.text.contains(part) and not b.is_queued_for_deletion():
			b.pressed.emit()
			return
	print("không thấy nút ", part)

func skip(sec: float) -> void:
	var t := 0.0
	while t < sec:
		if m.homelife.ui: m.homelife.ui._skip = true
		await get_tree().process_frame
		t += get_process_delta_time()

func hang(id: String, sc: String, o: Dictionary) -> void:
	m.screens.close()
	m.stage.open(sc, o)
	m.hangouts.queue_free()
	m.hangouts = Hangouts.new()
	m.hangouts.m = m
	m.hangouts.process_mode = Node.PROCESS_MODE_ALWAYS
	m.add_child(m.hangouts)
	m.hangouts.run(id, [], func(): pass)
	await skip(1.0)

func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.s.roles.liar = "son"
	m._menu_pause(true)
	await hang("lau_bia", "lau", {"beer": true, "act": "choi"})
	await shot(2.5)
	press("Sơn")
	await skip(0.6)
	await shot()
	press("Hát karaoke")
	await shot(1.2)
	await hang("bong", "san_bong", {})
	await shot(1.0)
	press("Sút góc trái")
	await shot(0.5)
	m.homelife.ui._skip = true
	await shot(0.95)
	await hang("hoa", "cho_hoa", {"act": "chon"})
	await shot(1.5)
	press("Cành nhiều nụ")
	await skip(3.5)
	press("Mặc cả")
	await skip(3.0)
	await shot(0.5)
	press("Lấy với giá")
	await shot(1.2)
	await hang("tra", "tra_da", {"who": "son"})
	await shot(1.5)
	m.screens.close()
	Chats.topic("son", "tre")
	Game.add_message("Sơn", "Sao không gọi tao? Trễ ca, bị trừ 50 nghìn rồi.")
	m.screens._thread = "Sơn"
	m.screens.show_phone([], false, 1)
	Game.add_money(-15000, "Vỉ trứng")
	await shot(0.7)
	m.screens.close()
	m._menu_pause(false)
	for c in m.get_children():
		if c is Wallet: c.toggle()
	Game.add_money(82000, "Cuốc xe")
	await shot(0.8)
	get_tree().quit()
