class_name HomeDirector
extends Node
## Điều khiển phần ngoài cuốc xe: sáng ở phòng 204, bữa ăn, tối về phòng, đi ngủ.

var m: Node
var _pending: Array = []       # [giây còn lại, người gửi, lời]
var _ate := false
var _woke := false
var _looked := false
var _replied := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.message_in.connect(func(_x): m.stage.buzz())

func _process(delta: float) -> void:
	for p in _pending.duplicate():
		p[0] -= delta
		if p[0] <= 0.0:
			_deliver(p)
	if m.stage.is_open() and not m.screens.is_open():
		m.stage.close()
	m.hud.visible = not (m.stage.is_open() or m.screens.scene_mode)

func _deliver(p: Array) -> void:
	_pending.erase(p)
	Game.add_message(p[1], p[2])

func flush() -> void:
	for p in _pending.duplicate():
		_deliver(p)

func later(sec: float, from: String, text: String) -> void:
	_pending.append([sec, from, text])

# ------------------------------------------------------------------ buổi sáng
func morning(done: Callable) -> void:
	_pending.clear()
	_ate = false
	_woke = false
	_looked = false
	_replied = false
	var d: int = Game.s.day
	var mom: String = Game.s.mom.capitalize()
	if d == 0:
		later(2.4, mom, "Con ơi, Tết này con về được không? Em nó hỏi mãi. %s con dạo này ho nhiều." % Game.s.dad.capitalize())
		later(5.6, "Chủ trọ", "Phòng 204 còn thiếu 700 nghìn tiền nhà tháng này nhé, trước 30 Tết gửi cô.")
		later(8.6, "Đạt", "Tối nay ai nấu cơm? Tao về muộn.")
	elif Week.MOM_MSGS.has(d):
		later(2.4, mom, Story.fill(Week.MOM_MSGS[d]))
	_stage(0)
	m.stage.pan([[0.0, 0], [4.2, 2], [8.5, 0]])
	_menu([Narr.FIXED.dawn if d == 0 else HomeLife.MORNING[d]], done)

func _stage(i: int) -> void:
	m.stage.open("phong", {"time": "sang", "dao": Game.s.items.has("dao")})
	m.stage.shot(i)

func _menu(lines: Array, done: Callable) -> void:
	## Trong phòng: chọn việc để làm, tới khi dắt xe ra ngõ.
	var opts: Array = []
	var unread: int = _pending.size() + Game.s.messages.filter(func(x): return not x.read).size()
	if unread > 0:
		opts.append(["Cầm điện thoại lên xem", func(): _read(done)])
	if not _ate:
		opts.append(["Nấu gói mì ăn sáng (5.000đ)", func():
			_ate = true
			Game.add_money(-5000, "Mì gói")
			Game.s.energy = minf(100.0, Game.s.energy + 6.0)
			m.stage.shot(4)
			_menu([HomeLife.NOODLE], done)])
	if not _woke:
		opts.append(["Gọi Sơn dậy", func():
			_woke = true
			m.stage.shot(2)
			_menu([HomeLife.SON_WAKE], done)])
	if not _looked and Game.s.day == 0:
		opts.append(["Nhìn tờ lịch", func():
			_looked = true
			m.stage.shot(3)
			_menu([HomeLife.CALENDAR, _debts()], done)])
	opts.append(["Dắt xe ra ngõ", func():
		flush()
		done.call()])
	m.screens.show_choice("Phòng 204 · %s" % Game.day_label(), lines, opts.map(func(o): return o[0]), func(i): opts[i][1].call())
	m._menu_pause(true)

func _debts() -> String:
	return "Bạn có bảy ngày. Tiền nhà còn nợ %s. Vé xe về %s bây giờ là %s." % [Game.fmt_money(Game.s.rent_debt), Game.s.home, Game.fmt_money(Game.ticket_price())]

func _read(done: Callable) -> void:
	flush()
	m.feed.clear()
	m.stage.shot(1)
	var mom: String = Game.s.mom.capitalize()
	var list: Array = []
	var from_mom := false
	for x in Game.s.messages:
		if not x.read:
			x.read = true
			list.append([x.from, x.text])
			from_mom = from_mom or x.from == mom
	var rep: Array = HomeLife.REPLIES[clampi(Game.s.day, 0, 7)] if from_mom and not _replied else []
	var opts: Array = rep.map(func(r): return Story.fill(r[0]))
	opts.append("(Để điện thoại xuống.)")
	m.screens.show_chat("Tin nhắn mới", list, opts, func(i):
		if i < rep.size():
			_replied = true
			Game.add_rel("me", 1)
			Game.s.messages.append({"from": mom, "me": true, "text": Story.fill(rep[i][0]), "day": Game.s.day, "clock": Game.clock_text(), "app": "tin_nha", "read": true})
			later(4.5, mom, Story.fill(rep[i][1]))
		m.stage.shot(0)
		_menu([], done))
	m._menu_pause(true)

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
			Game.s.energy = clampf(Game.s.energy + o.energy, 0.0, 100.0)
			m.stage.open(meal_d.scene, {"act": o.act})
			m.screens.show_choice(meal_d.title, [o.get("text", Narr.FIXED.noon if meal_d.scene == "com" else Narr.FIXED.dusk)], ["Đứng dậy, đi tiếp"], func(_k): done.call())
			m._menu_pause(true))
	m._menu_pause(true)

# ------------------------------------------------------------------ đi ngủ
func sleep(done: Callable) -> void:
	m.stage.open("phong", {"time": "dem", "act": "ngu", "dao": Game.s.items.has("dao")})
	m.screens.show_choice("Phòng 204, khuya", [HomeLife.SLEEP[int(Game.s.day) % 2]], ["Ngủ"], func(_i): done.call())
	m._menu_pause(true)
