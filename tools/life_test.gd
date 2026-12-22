extends Node
## Kiểm tra hậu quả đời thường: nhắn tin, tiền nhà, ăn sáng, gọi Sơn dậy. Chạy: -- --life-test
var m: Node
var bad := 0

func ok(name: String, cond: bool) -> void:
	print("[%s] %s" % ["đạt" if cond else "HỎNG", name])
	if not cond: bad += 1

func fresh(liar: String = "dat") -> void:
	Game.new_game("Tùng", "Nam Định")
	Game.s.roles.liar = liar
	m.homelife._pending.clear()
	m.homelife.typing.clear()

func dawn(d: int) -> Array:
	Game.s.day = d
	var out := Chats.daily()
	for x in out: Chats.topic(x[0], x[1])
	return out

func pick(k: String, part: String) -> void:
	for o in Chats.options(k):
		if o.t.contains(part):
			m.homelife.reply(k, o)
			return
	ok("có câu “%s”" % part, false)

func son(woke: bool) -> void:
	var t := Chats.son_text(woke)
	Chats.topic("son", t[0])
	m.homelife.apply("son", t[2])

func run() -> void:
	var h: HomeDirector = m.homelife
	fresh()
	dawn(0)
	var debt: int = Game.s.rent_debt
	var money: int = Game.s.money
	pick("chu", "Cháu gửi cô")
	ok("trả bớt tiền nhà qua tin nhắn", Game.s.rent_debt == debt - 200000 and Game.s.money == money - 200000)
	ok("cô chủ đang gõ trả lời", h.typing.has("Chủ trọ"))
	h.flush()
	ok("cô chủ đáp lại", not Game.s.messages[-1].get("me", false) and Game.s.messages[-1].from == "Chủ trọ")
	Game.s.money = 2000000
	pick("chu", "trả nốt")
	ok("trả đủ thì hết nợ, có bánh chưng", Game.s.rent_debt == 0 and Game.s.banh == 2)
	fresh()
	dawn(0)
	pick("chu", "khất")
	ok("khất được tới 28", Game.s.rent_promise == 5)
	var r0: int = Game.s.rel.chu
	var x6 := dawn(6)
	ok("lỡ hẹn thì bị tắt nước nóng", Game.flag("cat_nuoc") and Game.s.rel.chu < r0 and x6.any(func(x): return x[2].contains("nóng lạnh")))
	Game.s.money = 5000000
	pick("chu", "trả nốt")
	ok("trả đủ thì bật lại", not Game.flag("cat_nuoc"))
	fresh()
	dawn(0)
	var me0: int = Game.s.rel.me
	var d1 := dawn(1)
	ok("lờ tin mẹ thì mẹ lo", Game.s.rel.me < me0 and d1.any(func(x): return x[1] == "lo"))
	pick("me", "xin lỗi")
	h.flush()
	ok("mẹ đáp", Game.s.messages[-1].from == Game.s.mom.capitalize())
	dawn(3)
	pick("me", "đi khám")
	ok("giục khám dẫn tới bố đi khám", dawn(5).any(func(x): return x[1] == "kham") and Game.flag("bo_kham"))
	fresh()
	for i in 3: son(true)
	ok("gọi Sơn ba lần: bớt 100 nghìn tiền nhà", Game.s.rent_debt == 600000)
	fresh()
	for i in 3: son(false)
	ok("bỏ mặc Sơn ba lần: gánh thêm 100 nghìn", Game.s.rent_debt == 800000 and Game.flag("son_cat_ca"))
	fresh("son")
	for i in 3: son(true)
	ok("Sơn giấu chuyện: gọi nhiều thì nó hẹn kể", Game.flag("liar_asked"))
	fresh()
	var e0: float = Game.s.energy
	Game.s.ate = false
	Game.advance(240)
	var a: float = e0 - Game.s.energy
	Game.s.energy = e0
	Game.s.ate = true
	Game.advance(240)
	ok("nhịn sáng mệt nhanh hơn (%.0f so với %.0f)" % [a, e0 - Game.s.energy], a > e0 - Game.s.energy)
	for w in ["Mẹ ơi con nhớ mẹ", "tiền nhà mai cháu gửi", "ăn gì chưa"]:
		for k in ["me", "chu", "son", "dat"]:
			ok("tự gõ có đáp: %s" % Chats.free_reply(k, w), not Chats.free_reply(k, w).contains("{"))
	fresh()
	var s0: int = Game.s.rel.son
	h.free_text("son", "đồ ngu")
	h.flush()
	ok("chửi bạn thì bạn giận", Game.s.rel.son < s0)
	# hết sạch tiền vẫn phải có nút để đi tiếp
	for ph in ["sang", "chieu"]:
		fresh()
		Game.s.phase = ph
		Game.s.money = 0
		m.homelife.meal([], func(): pass)
		m.screens.finish_telling()
		var bs: Array = m.screens.root.find_children("*", "Button", true, false).filter(func(b): return not b.is_queued_for_deletion() and not b.disabled and b.is_visible_in_tree())
		ok("ví 0 đồng, bữa %s vẫn có món (%d nút)" % [ph, bs.size()], bs.size() > 0)
		m.screens.close()
	# lưu rồi mở lại
	fresh()
	m._start_playing()
	m._scene("")
	m._menu_pause(false)
	Game.s.clock = 9 * 60.0
	Game.s.money = 123000
	m.bike.position += Vector3(40, 0, 0)
	m.bike.back_to_road()
	m._autosave()
	var p0: Vector3 = m.bike.position
	Game.new_game()
	m._on_continue()
	ok("mở lại giữa buổi: đúng chỗ, đúng ví, đúng giờ", m.bike.position.distance_to(p0) < 0.5 and Game.s.money == 123000 and absf(Game.s.clock - 540.0) < 1.0 and not m.screens.is_open())
	var o: Dictionary = Story.make_offers(p0, 3)[0]
	m._accept(o)
	Game.s.money = 5
	m.director._board()
	Game.new_game()
	m._on_continue()
	ok("mở lại giữa cuốc: vẫn đón đúng khách đó", m.director.state == "to_pickup" and m.director.ride.id == o.id and m.director.ride.pickup_pos == o.pickup_pos and Game.s.money == 123000 and not m.bike.has_passenger)
	m.director.cancel()
	Game.s.day = 2
	Game.s.phase = "chieu"
	m._start_events()
	ok("sự kiện đang mở", m.screens.is_open())
	Game.new_game()
	m.screens.close()
	m._on_continue()
	ok("mở lại giữa sự kiện: sự kiện hiện lại", m.screens.is_open() and Game.s.day == 2)
	m.screens.close()
	Game.s.day = 0
	Game.s.phase = "sang"
	Game.s.flags.erase("ev_d2_video")
	m._end_phase()
	Game.new_game()
	m.screens.close()
	m._on_continue()
	ok("mở lại giữa bữa trưa: bữa trưa hiện lại", m.screens.current == "choice" and m.stage.is_open())
	m.screens.close()
	m._on_new_game("An", "Nam Định")
	ok("lượt mới được lưu ngay", Game.has_save() and Game.save_label().begins_with("An"))
	Game.clear_save()
	print("[đời thường] hỏng ", bad)
	get_tree().quit(1 if bad else 0)
