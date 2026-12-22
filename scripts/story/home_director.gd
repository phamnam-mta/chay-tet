class_name HomeDirector
extends Node
## Điều khiển phần ngoài cuốc xe: sáng ở phòng 204, bữa ăn, tối về phòng, đi ngủ.

const P := {"dt": Vector3(-0.38, 0.0, 0.62), "son": Vector3(-1.4, 0.14, -0.62), "bep": Vector3(1.5, 0.0, 0.2), "lich": Vector3(-0.45, 0.0, -1.2), "cua": Vector3(1.5, 0.0, 1.45)}

var m: Node
var ui: RoomUI
var typing := {}               # ai đang gõ trả lời, để hiện dấu ba chấm
var _pending: Array = []       # [giây còn lại, người gửi, lời]
var _ate := false
var _woke := false
var _looked := false
var _done: Callable

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.message_in.connect(func(_x): m.stage.buzz())

func _process(delta: float) -> void:
	for p in _pending.duplicate():
		p[0] -= delta
		if p[0] <= 0.0:
			_deliver(p)
	if m.playing and not get_tree().paused:
		_clock_msgs()
	if m.stage.is_open() and not m.screens.is_open():
		m.stage.close()
	m.feed.visible = m.screens.current != "phone" and not m.screens.scene_mode and not m.roadside.on      # đừng che các lựa chọn
	m.hud.visible = not (m.stage.is_open() or m.screens.scene_mode or m.screens.current in ["title", "intro"])

func _deliver(p: Array) -> void:
	_pending.erase(p)
	typing.erase(p[1])
	Game.add_message(p[1], p[2])
	m.screens.refresh_thread(p[1])

func flush() -> void:
	for p in _pending.duplicate():
		_deliver(p)

func later(sec: float, from: String, text: String) -> void:
	_pending.append([sec, from, text])

# ------------------------------------------------------------------ nhắn tin hai chiều
func _clock_msgs() -> void:
	## Tin hẹn giờ trong ngày (Sơn nhắn lúc đã đi làm hoặc đã trễ ca).
	var list: Array = Game.s.get("sched", [])
	for x in list.duplicate():
		if int(x.day) < Game.s.day or (int(x.day) == Game.s.day and Game.s.clock >= x.at):
			list.erase(x)
			Chats.topic(x.k, x.topic)
			Game.add_message(Chats.who(x.k), x.text)
			apply(x.k, x.fx)

func apply(k: String, fx: Dictionary) -> void:
	if fx.get("rel", 0) != 0:
		Game.add_rel(k, int(fx.rel))
	if fx.has("money"):
		Game.add_money(int(fx.money), fx.why)
	if fx.has("flag"):
		Game.set_flag(fx.flag)
	if fx.has("promise"):
		Game.s.rent_promise = fx.promise
	if fx.has("rent"):
		Game.s.rent_debt = maxi(0, int(Game.s.rent_debt) + int(fx.rent))
		Game.effect.emit("Tiền nhà còn nợ %s" % Game.fmt_money(Game.s.rent_debt), int(fx.rent) < 0)
	if fx.has("pay"):
		Game.s.rent_debt -= int(fx.pay)
		Game.add_money(-int(fx.pay), "Tiền nhà (còn nợ %s)" % Game.fmt_money(Game.s.rent_debt))
		if Game.s.rent_debt <= 0:
			Game.set_flag("nha_du")
			Game.s.flags.erase("cat_nuoc")
			Game.s.banh = 2          # cô chủ cho bánh chưng, đủ hai bữa sáng

func reply(k: String, o: Dictionary) -> void:
	## Bấm một câu trả lời có sẵn. Hậu quả cố định; lời đáp thì AI nói lại cho hợp mạch chuyện.
	if o.has("ai"):
		free_text(k, o.t)
		return
	var text := Story.fill(o.t)
	_sent(k, text)
	Chats.mark_talk(k, o)
	var st := Chats.state(k)
	st.topic = ""
	st.talk = Game.s.day
	apply(k, o.get("fx", {}))
	_ask_ai(k, text, Story.fill(o.a), Story.fill(o.a))

func _ask_ai(k: String, text: String, fallback: String, must: String = "") -> void:
	if not AI.available():
		_answer(k, fallback)
		return
	typing[Chats.who(k)] = true
	AI.ask(payload(k, text, "sms", must), func(res):
		var c: Dictionary = AI.clean(res)
		Chats.state(k).suggest = c.get("suggest", [])
		later(0.8, Chats.who(k), c.get("line", fallback)))

func payload(k: String, text: String, channel: String, must: String = "") -> Dictionary:
	var hist: Array = Game.s.messages.filter(func(x): return x.from == Chats.who(k)).slice(-9, -1).map(func(x): return {"who": "player" if x.get("me", false) else "npc", "text": x.text})
	return {"character": "sms_" + k, "channel": channel, "name": Chats.who(k), "encounter": "tin_nhan", "day": Game.s.day, "time": Game.clock_text(), "mood": clampi(55 + int(Game.s.rel.get(k, 0)), 0, 100),
		"player_name": Game.s.name, "history": hist, "player_text": text, "facts": Chats.facts(k), "must_say": must, "allowed_outcomes": ["none"], "secrets_allowed": [], "clues": []}

func _sent(k: String, text: String) -> void:
	Game.s.messages.append({"from": Chats.who(k), "me": true, "text": text, "day": Game.s.day, "clock": Game.clock_text(), "app": "tin_nha", "read": true})
	Sfx.play("tick", -8.0)

func _answer(k: String, text: String) -> void:
	typing[Chats.who(k)] = true
	later(1.6 + text.length() * 0.03, Chats.who(k), text)

func free_text(k: String, text: String) -> void:
	## Người chơi tự gõ: qua bộ lọc, rồi AI đóng vai, không có AI thì đáp câu soạn sẵn.
	var cat := Filters.check(text)
	if cat == "crisis":
		Story.crisis_support.emit()
		return
	if cat == "too_long":
		text = text.left(200)
		cat = Filters.check(text)
	_sent(k, text)
	var st := Chats.state(k)
	if cat in ["sexual", "harass", "insult"]:
		apply(k, {"rel": -6})
		_answer(k, Story.fill({"me": "Con nói năng kiểu gì thế? {Me} buồn đấy.", "chu": "Cháu ăn nói với cô thế à?"}.get(k, "Mày bị sao đấy?")))
		return
	if cat == "danger":
		_answer(k, Story.fill({"me": "Con đừng dính vào mấy chuyện đấy, {me} lo lắm.", "chu": "Cô không nói chuyện đấy đâu nhé."}.get(k, "Thôi, đừng dính vào mấy trò đấy.")))
		return
	if int(st.talk) < Game.s.day:
		apply(k, {"rel": 1})
	st.topic = ""
	st.talk = Game.s.day
	Chats.mark_talk(k, {})
	_ask_ai(k, text, Chats.free_reply(k, text))

# ------------------------------------------------------------------ buổi sáng trong phòng, đi lại được
func morning(done: Callable) -> void:
	_pending.clear()
	typing.clear()
	_ate = false
	_woke = false
	_looked = false
	_done = done
	Game.s.ate = false
	var at := 2.4
	for x in Chats.daily():
		Chats.topic(x[0], x[1])
		later(at, Chats.who(x[0]), Story.fill(x[2]))
		at += 3.2
	for x in ContentDeep.news():
		later(at, x[0], Story.fill(x[1]))
		at += 3.2
	m.stage.open("phong", {"time": "sang", "dao": Game.s.items.has("dao")})
	m.stage.pan([[0.0, 0], [4.2, 2], [8.5, 0]])
	_enter()
	ui.busy = true
	var mine := ui
	await ui.say(Narr.FIXED.dawn if Game.s.day == 0 else HomeLife.MORNING[Game.s.day])
	if not is_instance_valid(mine) or not mine.is_inside_tree():
		return
	if Game.flag("cat_nuoc"):
		Game.add_energy(-10.0)
		await ui.note(HomeLife.COLD)
	_free()

func _enter() -> void:
	ui = RoomUI.new().setup(m)
	m.stage.tilt = 0.0
	m._menu_pause(true)

func _free() -> void:
	## Trả quyền đi lại cho người chơi, kèm các việc còn làm được.
	ui.quiet()
	m.stage.shot(0)
	var list: Array = []
	var unread: int = _pending.size() + Game.s.messages.filter(func(x): return not x.read).size()
	list.append({"text": "Điện thoại" + (" (%d tin mới)" % unread if unread > 0 else ""), "p": Vector3(-0.38, 0.12, 0.35), "at": P.dt, "yaw": PI, "cb": _phone})
	if not _ate:
		list.append({"text": "Nấu ăn sáng (thêm sức)", "p": Vector3(2.0, 0.98, 0.2), "at": P.bep, "yaw": PI * 0.5, "cb": _cook})
	if not _woke:
		list.append({"text": "Gọi Sơn dậy" + (" (8 giờ nó vào ca)" if Game.s.day < 7 else ""), "p": Vector3(-1.5, 0.78, -1.25), "at": P.son, "yaw": PI, "cb": _wake})
	if not _looked:
		list.append({"text": "Xem lịch", "p": Vector3(-1.12, 2.12, -1.8), "at": P.lich, "yaw": -2.6, "cb": _calendar})
	list.append({"text": "Dắt xe ra ngõ", "p": Vector3(2.2, 0.62, 1.35), "at": P.cua, "yaw": PI * 0.5, "cb": _leave})
	ui.set_spots(list)
	ui.busy = false

func _phone() -> void:
	flush()
	m.feed.clear()
	m.stage.hide_phone(true)
	m.stage.shot(0)
	m.stage.set_me({"pose": "stand", "anim": "phone"})
	m.stage.me.hold(1.0, "phone")
	await ui.wait(0.7)
	m.screens.phone_back = func():
		m.stage.hide_phone(false)
		m.stage.set_me({"pose": "stand", "anim": "stand"})
		_enter()
		_free()
	m.screens.show_phone(false, 1)
	m._menu_pause(true)

func _cook() -> void:
	var opts: Array = []
	var acts: Array = []
	if Game.s.get("banh", 0) > 0:
		opts.append("Bánh chưng cô chủ cho (miễn phí, sức +20)")
		acts.append("banh")
	opts.append("Nấu một gói mì (5.000đ, sức +14)")
	acts.append("mi")
	if _woke and Game.s.money >= 10000:
		opts.append("Nấu hai gói, ăn cùng Sơn (10.000đ, sức +14)")
		acts.append("chung")
	opts.append("Thôi, để bụng đi luôn")
	m.stage.shot(4)
	var k: int = await ui.ask(HomeLife.HUNGRY, opts)
	if k >= acts.size():
		_free()
		return
	var a: String = acts[k]
	m.stage.cook(true)
	await ui.wait(3.4)
	m.stage.cook(false)
	m.stage.eat(a == "chung", a == "banh")
	m.stage.shot(5)
	await ui.wait(0.6)
	await ui.note({"banh": HomeLife.BANH, "mi": HomeLife.NOODLE, "chung": HomeLife.SHARE}[a])
	await ui.wait(1.2)
	_ate = true
	Game.s.ate = true
	if a == "banh":
		Game.s.banh -= 1
	else:
		Game.add_money(-10000 if a == "chung" else -5000, "Mì gói")
	Game.add_energy(20.0 if a == "banh" else 14.0)
	if a == "chung":
		Game.add_rel("son", 3)
	m.stage.done_eating()
	_free()

func _wake() -> void:
	m.stage.shot(6)
	m.stage.set_me({"pose": "crouch", "anim": "shake"})
	await ui.wait(1.5)
	var k: int = await ui.ask(HomeLife.SON_WAKE, ["Giật chăn, lôi nó dậy", "Thôi, cho nó ngủ"])
	m.stage.set_me({"pose": "stand", "anim": "stand"})
	if k == 1:
		await ui.note(HomeLife.SON_LET)
		_free()
		return
	_woke = true
	Sfx.play("tick", -4.0)
	m.stage.set_son({"pose": "floor", "anim": "stretch", "at": Vector3(-1.3, 0.14, -1.1), "yaw": 0.35})
	var n: int = int(Game.s.get("son_woken", 0)) + 1
	var clue: bool = n == 2 and Game.s.roles.get("liar", "dat") == "son"
	await Acting.perform(ui, m.stage.cast.get("son"), [HomeLife.SON_UP[2] if clue else HomeLife.SON_UP[clampi(n - 1, 0, 1) if n < 3 else 3]], "son", "Sơn")
	if clue:
		Game.set_flag("liar_noticed")
	Game.add_rel("son", 1)
	m.stage.son.anim = "phone"
	m.stage.son.hold(1.0, "phone")
	_free()

func _calendar() -> void:
	_looked = true
	m.stage.shot(3)
	if Game.s.day == 0:
		await ui.note(HomeLife.CALENDAR)
	await ui.say(_debts())
	_free()

func _debts() -> String:
	var left: int = 7 - int(Game.s.day)
	return "%s Tiền nhà còn nợ %s. Vé xe về %s bây giờ là %s." % ["Còn %d ngày nữa là 30 Tết." % left if left > 0 else "Hôm nay là 30 Tết.", Game.fmt_money(Game.s.rent_debt), Game.s.home, Game.fmt_money(Game.ticket_price())]

func _leave() -> void:
	flush()
	if Game.s.day < 7:
		var st: Array = Chats.son_text(_woke)
		var sched: Array = Game.s.get("sched", [])
		sched.append({"day": Game.s.day, "at": 8 * 60 + 20 if _woke else 9 * 60 + 10, "k": "son", "topic": st[0], "text": st[1], "fx": st[2]})
		Game.s.sched = sched
	m.screens.close()
	_done.call()

# ------------------------------------------------------------------ bữa ăn
func meal(lines: Array, done: Callable) -> void:
	var meal_d: Dictionary = HomeLife.MEALS[Game.s.phase]
	var opts: Array = meal_d.opts.filter(func(o): return o.cost == 0 or Game.s.money >= o.cost)
	m.stage.open(meal_d.scene, {"act": "menu"})
	m.screens.show_choice(meal_d.title, lines + [meal_d.ask],
		opts.map(func(o): return "%s · %s (sức %+d)" % [o.t, Game.fmt_money(o.cost) if o.cost > 0 else "miễn phí", o.energy]), func(i):
			var o: Dictionary = opts[i]
			if o.cost > 0:
				Game.add_money(-o.cost, o.t)
			Game.add_energy(o.energy)
			m.stage.open(meal_d.scene, {"act": o.act})
			m.screens.show_choice(meal_d.title, [o.get("text", Narr.FIXED.noon if meal_d.scene == "com" else Narr.FIXED.dusk)], ["Đứng dậy, đi tiếp"], func(_k): done.call())
			m._menu_pause(true))
	m._menu_pause(true)

# ------------------------------------------------------------------ đi ngủ
func sleep(done: Callable) -> void:
	m.stage.open("phong", {"time": "dem", "act": "ngu", "dao": Game.s.items.has("dao")})
	m.screens.show_choice("Phòng 204, khuya", [HomeLife.SLEEP[int(Game.s.day) % 2]], ["Ngủ"], func(_i): done.call())
	m._menu_pause(true)
