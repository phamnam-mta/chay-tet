class_name Screens
extends CanvasLayer
## Các màn phủ: màn tựa (18+), chọn quê, điện thoại nhận cuốc, kết quả cuốc,
## sổ tay, tạm dừng / cài đặt, hết buổi, hỗ trợ khủng hoảng.

signal new_game_requested(name: String, home: String, call_idx: int)
signal continue_requested
signal offer_chosen(offer: Dictionary)
signal phone_closed
signal result_closed(waited: bool)
signal phase_continue
signal end_phase_requested
signal closed

var root: Control
var current := ""
var _offers: Array = []
var _story: Array = []            # [nhãn, Typer] đang chờ hiện dần
var line_voice := ""                # giọng của người đang nói trong bảng kế tiếp (người va chạm, cảnh sát)
var _who := ""
var _story_after: Array = []      # nút chỉ hiện khi đã kể xong
var _story_scroll: ScrollContainer
var _story_hint: Label

func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UIKit.init_theme()
	add_child(root)

static func _ds(d) -> String:
	return "%d Chạp" % (23 + int(d)) if int(d) < 7 else "30 Tết"

func is_open() -> bool:
	return current != ""

func close() -> void:
	Voice.stop_narr()
	UIKit.clear(root)
	current = ""
	closed.emit()

# ------------------------------------------------------------------ kể dần từng tiếng
func _tell(labels: Array, after: Array, scroll: ScrollContainer = null) -> void:
	_story = []
	_who = line_voice
	line_voice = ""
	for l in labels:
		l.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		l.visible_characters = 0
		_story.append([l, null])      # tới lượt mới tạo, cho khớp độ dài giọng đọc
	_story_after = after
	_story_scroll = scroll
	_story_hint = UIKit.label("Nhấn phím bất kỳ để hiện hết", 16, UIKit.MUTED)
	_story_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_story_hint.offset_left = -300
	_story_hint.offset_right = 300
	_story_hint.offset_top = -44
	_story_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_story_hint)
	for n in after:
		n.modulate.a = 0.0
		_set_buttons(n, true)

func _set_buttons(n: Node, off: bool) -> void:
	if n is Button:
		n.disabled = off
	for c in n.get_children():
		_set_buttons(c, off)

func telling() -> bool:
	return not _story_after.is_empty()

func finish_telling() -> void:
	if is_instance_valid(_story_hint):
		_story_hint.queue_free()
	for s in _story:
		if is_instance_valid(s[0]):
			s[0].visible_characters = -1
	_story = []
	for n in _story_after:
		if is_instance_valid(n):
			n.modulate.a = 1.0
			_set_buttons(n, false)
	# chỉ có một nút thì chọn sẵn để Enter là đi tiếp; nhiều lựa chọn thì để người chơi tự chọn
	if _story_after.size() == 1 and is_instance_valid(_story_after[0]) and _story_after[0].is_inside_tree():
		_story_after[0].grab_focus()
	_story_after = []

func _process(delta: float) -> void:
	if not telling():
		return
	if not is_instance_valid(_story_after[0]) or _story_after[0].is_queued_for_deletion():
		_story = []
		_story_after = []
		return
	if _story.is_empty():
		finish_telling()
		return
	var l: Label = _story[0][0]
	if _story[0][1] == null:
		_story[0][1] = Typer.new(l.text, Voice.narrate(l.text, _who))
	var ty: Typer = _story[0][1]
	l.visible_characters = ty.step(delta / maxf(0.05, Engine.time_scale))
	if _story_scroll and is_instance_valid(_story_scroll):
		_story_scroll.ensure_control_visible(l)
	# nghỉ một nhịp giữa hai đoạn
	if ty.done() and (ty.t >= ty.duration + 0.25 or ty.duration == 0.0):
		_story.pop_front()

func _focus_first() -> void:
	# để dùng được phím mũi tên + Enter trong mọi bảng
	for b in root.find_children("*", "Button", true, false):
		if not b.is_queued_for_deletion() and b.is_visible_in_tree() and b.focus_mode == Control.FOCUS_ALL and not b.disabled:
			b.grab_focus()
			return

func _input(event: InputEvent) -> void:
	# đang kể: phím hoặc chuột bất kỳ thì hiện hết, chưa bấm trúng nút nào
	if telling():
		var key: bool = event is InputEventKey and event.pressed and not event.echo
		var click: bool = event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT
		var pad: bool = event is InputEventJoypadButton and event.pressed
		if key or click or pad:
			Voice.stop_narr()
			finish_telling()
			get_viewport().set_input_as_handled()
			return
	if current == "" or root.get_viewport().gui_get_focus_owner() != null:
		return
	for a in ["ui_down", "ui_up", "ui_left", "ui_right"]:
		if event.is_action_pressed(a):
			_focus_first()
			get_viewport().set_input_as_handled()
			return

func _unhandled_input(event: InputEvent) -> void:
	if current == "phone" and event.is_action_pressed("phone"):
		close()
		phone_closed.emit()
	elif current == "notebook" and event.is_action_pressed("notebook"):
		close()
	elif current == "pause" and event.is_action_pressed("pause"):
		close()
	elif current == "result" and event.is_action_pressed("reply_ok"):
		close()
		result_closed.emit(false)
	else:
		return
	get_viewport().set_input_as_handled()

func _sheet(title: String, width: float = 900.0, bg: Color = UIKit.BG) -> VBoxContainer:
	UIKit.clear(root)
	var fs := UIKit.fullscreen(bg)
	root.add_child(fs)
	var p := UIKit.panel(UIKit.PANEL, 18, 28)
	var v := UIKit.vbox(14)
	p.add_child(v)
	fs.add_child(UIKit.center(p, width))
	if title != "":
		v.add_child(UIKit.label(title, 34, UIKit.GOLD, true))
	return v

# ------------------------------------------------------------------ màn tựa
func show_title(has_save: bool) -> void:
	current = "title"
	var v := _sheet("", 860, Color("#140c0e"))
	var t := UIKit.label("CHẠY TẾT", 86, UIKit.RED, true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var st := UIKit.label("Bảy ngày cuối năm. Một chiếc xe máy. Những người lạ ngồi sau lưng.", 22, UIKit.INK)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)
	var warn := UIKit.panel(Color(0.3, 0.05, 0.07, 0.8), 12, 16)
	warn.add_child(UIKit.label("Trò chơi dành cho người từ 18 tuổi. Có nói về rượu bia, nợ nần, bệnh tật, bạo lực gia đình và mất mát. Không có nội dung tình dục.\nMọi tên doanh nghiệp, ứng dụng, bệnh viện trong game đều là tên bịa.", 17, UIKit.INK))
	v.add_child(warn)
	if has_save:
		v.add_child(UIKit.button("Chơi tiếp", func():
			close()
			continue_requested.emit(), 26))
	v.add_child(UIKit.button("Tôi đã đủ 18 tuổi, vào game mới", func(): show_intro(), 26))
	var ai := UIKit.label("Chế độ hội thoại: " + {"artifact": "AI qua trang web", "proxy": "AI qua máy chủ", "offline": "câu viết sẵn (không có AI)"}.get(AI.mode, AI.mode), 15, UIKit.MUTED)
	v.add_child(ai)
	v.add_child(UIKit.label("Lái bằng WASD hoặc phím mũi tên · 1 2 3 chọn câu trả lời · T trò chuyện · P điện thoại · H còi · Tay cầm cũng dùng được.", 15, UIKit.MUTED))

func show_intro() -> void:
	current = "intro"
	var v := _sheet("Bạn là ai?", 1120)
	var intro := UIKit.label(Narr.INTRO, 20)
	v.add_child(intro)
	var after: Array = []
	var row := UIKit.hbox(12)
	row.add_child(UIKit.label("Tên:", 22))
	var name_edit := LineEdit.new()
	name_edit.text = "Tùng"
	name_edit.max_length = 16
	name_edit.custom_minimum_size = Vector2(320, 50)
	row.add_child(name_edit)
	v.add_child(row)
	after.append(row)
	var ask := UIKit.label("Quê bạn ở đâu?", 22)
	v.add_child(ask)
	after.append(ask)
	# chọn vùng, rồi chọn tỉnh
	var pick := {"home": "Nam Định", "call": -1}
	var regions := UIKit.hbox(10)
	var grid := GridContainer.new()
	grid.columns = 6
	grid.custom_minimum_size = Vector2(0, 230)
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var info := UIKit.label("", 19, UIKit.GOLD)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var calls := OptionButton.new()
	for c in Hometowns.CALLS:
		calls.add_item("%s, %s" % [c[0], c[1]])
	calls.item_selected.connect(func(k): pick.call = k)
	var choose := func(home: String) -> void:
		pick.home = home
		pick.call = Hometowns.default_call(home)
		calls.selected = pick.call
		info.text = "%s: xe khách khoảng %d giờ, vé hôm nay %s." % [home, Hometowns.hours(home), Game.fmt_money(int(round(42.0 * Hometowns.ticket_mult(home))) * 10000)]
		if Hometowns.eve_on_road(home):
			info.text += " Xa thế này thì giao thừa sẽ ở trên xe."
		for b in grid.get_children():
			b.set_pressed_no_signal(b.text == home)
	var fill_region := func(r: int) -> void:
		for b in grid.get_children():
			grid.remove_child(b)
			b.queue_free()
		for k in regions.get_child_count():
			regions.get_child(k).set_pressed_no_signal(k == r)
		for home in Hometowns.LIST:
			if Hometowns.region(home) == r:
				var pb := UIKit.button(home, func(): choose.call(home), 16)
				pb.toggle_mode = true
				pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				pb.set_pressed_no_signal(home == pick.home)
				grid.add_child(pb)
	for r in Hometowns.REGIONS.size():
		var rb := UIKit.button(Hometowns.REGIONS[r], func(): fill_region.call(r), 19)
		rb.toggle_mode = true
		regions.add_child(rb)
	v.add_child(regions)
	v.add_child(grid)
	v.add_child(info)
	var last := UIKit.hbox(12)
	last.add_child(UIKit.label("Gọi mẹ, bố là:", 20))
	last.add_child(calls)
	v.add_child(last)
	var go := UIKit.button("Bắt đầu", func():
		var n := name_edit.text.strip_edges()
		if n == "" or Filters.check(n) != "ok":
			n = "Tùng"
		close()
		new_game_requested.emit(n, pick.home, pick.call), 24)
	v.add_child(go)
	fill_region.call(0)
	choose.call(pick.home)
	after.append_array([regions, grid, info, last, go])
	_tell([intro], after)

# ------------------------------------------------------------------ điện thoại
func show_phone(offers: Array, can_end: bool, tab: int = 0) -> void:
	current = "phone"
	_offers = offers
	var v := _sheet("Điện thoại", 980)
	var top := UIKit.hbox(20)
	top.add_child(UIKit.label("%s · %s" % [Game.day_label(), Game.clock_text()], 20, UIKit.MUTED))
	top.add_child(UIKit.label("Ví: " + Game.fmt_money(Game.s.money), 20, UIKit.GREEN))
	top.add_child(UIKit.label("Nợ tiền nhà: " + Game.fmt_money(Game.s.rent_debt), 20, UIKit.GOLD))
	top.add_child(UIKit.label("Vé về quê: " + Game.fmt_money(Game.ticket_price()), 20, UIKit.MUTED))
	v.add_child(top)
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(0, 470)
	v.add_child(tabs)
	# tab cuốc xe
	var rides := UIKit.vbox(10)
	rides.name = "Cuốc xe (XeNhanh)"
	tabs.add_child(rides)
	var sg := Game.surge()
	if sg > 1.05:
		rides.add_child(UIKit.label("Giá đang tăng ×%.1f vì đông khách" % sg, 17, UIKit.GOLD))
	for o in offers:
		var ob: Dictionary = o
		var d: float = ob.pickup_pos.distance_to(ob.drop_pos) * 1.3
		var txt := "%s%s  ·  %s → %s  ·  %.1f km  ·  %s" % [
			ob.name, "  ★ khách quen" if Game.s.regulars.has(ob.get("char", "")) else "",
			ob.pickup_label, ob.drop_label, d * 2.2 / 1000.0,
			"miễn phí" if ob.get("free_ride", false) else Game.fmt_money(ob.fare)]
		var box := UIKit.vbox(4)
		var b := UIKit.button(txt, func():
			close()
			offer_chosen.emit(ob), 19)
		box.add_child(b)
		if ob.get("message", "") != "":
			box.add_child(UIKit.label("   " + ob.message, 16, UIKit.MUTED))
		rides.add_child(box)
	# tab tin nhắn
	var msgs := ScrollContainer.new()
	msgs.name = "Tin nhắn"
	var mv := UIKit.vbox(8)
	mv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	msgs.add_child(mv)
	tabs.add_child(msgs)
	var arr: Array = Game.s.messages.duplicate()
	arr.reverse()
	if arr.is_empty():
		mv.add_child(UIKit.label("Chưa có tin nhắn.", 18, UIKit.MUTED))
	for m in arr.slice(0, 30):
		mv.add_child(UIKit.label("[%s %s] %s: %s" % [_ds(m.day), m.clock, m.from, m.text], 18, UIKit.INK if m.read else UIKit.GOLD))
		m.read = true
	# tab ví
	var wallet := UIKit.vbox(8)
	wallet.name = "Ví & lời hứa"
	tabs.add_child(wallet)
	wallet.add_child(UIKit.label("Đã kiếm được: " + Game.fmt_money(Game.s.earned_total), 19))
	wallet.add_child(UIKit.label("Số cuốc: %d · Sao trung bình: %.2f · Khách quen: %d" % [Game.s.rides, Game.stars(), Game.s.regulars.size()], 19))
	var pr: Dictionary = Game.s.promises
	wallet.add_child(UIKit.label("Lời hứa với nhà:", 19, UIKit.GOLD))
	for k in [["ve", "Mua vé xe về quê"], ["qua_bo", "Quà cho %s" % Game.s.dad], ["ao_em", "Áo mới cho em"], ["lixi", "Tiền lì xì"]]:
		wallet.add_child(UIKit.label(("☑ " if pr.get(k[0], false) else "☐ ") + k[1], 18))
	tabs.add_child(_shop_tab(offers, can_end))
	tabs.current_tab = tab
	var bot := UIKit.hbox(12)
	bot.add_child(UIKit.button("Đóng (P)", func():
		close()
		phone_closed.emit(), 20))
	if can_end:
		bot.add_child(UIKit.button("Nghỉ, kết thúc buổi này", func():
			close()
			end_phase_requested.emit(), 20))
	v.add_child(bot)

# ------------------------------------------------------------------ kết quả cuốc
func show_result(res: Dictionary) -> void:
	current = "result"
	var r: Dictionary = res.ride
	var v := _sheet("Cuốc xe hoàn thành" if not res.kicked else "Khách xuống giữa đường", 760)
	var stars := ""
	for i in 5:
		stars += "★" if i < res.stars else "☆"
	var sl := UIKit.label(stars, 52, UIKit.GOLD)
	sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sl)
	v.add_child(UIKit.label("%s: “%s”" % [r.name, res.comment], 21))
	var money := "Cước %s · Phí app −%s · Tip %s" % [Game.fmt_money(res.fare), Game.fmt_money(res.fee), Game.fmt_money(res.tip)]
	if r.get("direct", false):
		money += " · Khách gọi thẳng, không mất phí"
	v.add_child(UIKit.label(money, 19, UIKit.GREEN))
	if res.regular:
		v.add_child(UIKit.label("%s lưu số bạn. Lần sau có thể gọi thẳng." % r.name, 19, UIKit.TEAL))
	var row := UIKit.hbox(12)
	row.add_child(UIKit.button("Tiếp tục (Space)", func():
		close()
		result_closed.emit(false), 22))
	# nút kín đáo: chờ thêm một phút — chỉ người để ý mới bấm
	var wait := UIKit.button("chờ thêm một phút", func():
		close()
		result_closed.emit(true), 15)
	wait.modulate = Color(1, 1, 1, 0.45)
	wait.custom_minimum_size = Vector2(0, 40)
	row.add_child(wait)
	v.add_child(row)

# ------------------------------------------------------------------ sổ tay
func show_notebook() -> void:
	current = "notebook"
	var v := _sheet("Sổ tay", 900)
	v.add_child(UIKit.label("Nhấn N (hoặc X trên tay cầm) khi đang nghe để ghi lại câu vừa rồi. Những chi tiết nhỏ có thể mở ra chuyện khác.", 17, UIKit.MUTED))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 520)
	var lv := UIKit.vbox(8)
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(lv)
	v.add_child(sc)
	if Game.s.notebook.is_empty():
		lv.add_child(UIKit.label("Chưa ghi gì.", 18, UIKit.MUTED))
	for n in Game.s.notebook:
		lv.add_child(UIKit.label("• [%s %s] %s%s" % [_ds(n.day), n.clock, (n.who + ": ") if n.who != "" else "", n.text], 18))
	if not Game.s.history.is_empty():
		lv.add_child(UIKit.label("Nhật ký", 22, UIKit.GOLD, true))
		for h in Game.s.history:
			lv.add_child(UIKit.label("– " + h.text, 17, UIKit.MUTED))
	v.add_child(UIKit.button("Đóng (J)", close, 20))

# ------------------------------------------------------------------ tạm dừng
func show_pause() -> void:
	current = "pause"
	var v := _sheet("Tạm dừng", 820)
	v.add_child(UIKit.button("Chơi tiếp (Esc)", close, 22))
	var vol := HSlider.new()
	vol.min_value = -30
	vol.max_value = 6
	vol.value = AudioServer.get_bus_volume_db(0)
	vol.value_changed.connect(func(x): AudioServer.set_bus_volume_db(0, x))
	var vr := UIKit.hbox(12)
	vr.add_child(UIKit.label("Âm lượng", 19))
	vol.custom_minimum_size = Vector2(360, 30)
	vr.add_child(vol)
	v.add_child(vr)
	var mr := UIKit.hbox(12)
	mr.add_child(UIKit.label("Nhạc nền", 19))
	var mus := HSlider.new()
	mus.min_value = 0.0
	mus.max_value = 1.0
	mus.step = 0.05
	mus.value = Sfx.music_volume
	mus.custom_minimum_size = Vector2(360, 30)
	mus.value_changed.connect(func(x): Sfx.music_volume = x)
	mr.add_child(mus)
	v.add_child(mr)
	var voice_cb := CheckButton.new()
	voice_cb.text = "Giọng đọc (khách và chỉ đường)"
	voice_cb.button_pressed = Voice.npc_enabled
	voice_cb.toggled.connect(func(on):
		Voice.npc_enabled = on
		Voice.nav_enabled = on)
	v.add_child(voice_cb)
	var narr_cb := CheckButton.new()
	narr_cb.text = "Giọng dẫn chuyện"
	narr_cb.button_pressed = Voice.narr_enabled
	narr_cb.toggled.connect(func(on): Voice.narr_enabled = on)
	v.add_child(narr_cb)
	var tr := UIKit.hbox(12)
	tr.add_child(UIKit.label("Tốc độ chữ", 19))
	var ts := OptionButton.new()
	for sp in Typer.SPEEDS:
		ts.add_item(sp[0])
	Typer.speed()
	ts.selected = Typer.speed_idx
	ts.item_selected.connect(func(i): Typer.set_speed(i))
	tr.add_child(ts)
	v.add_child(tr)
	var assist_cb := CheckButton.new()
	assist_cb.text = "Hỗ trợ giữ làn (G)"
	assist_cb.button_pressed = Game.s.get("assist", false)
	assist_cb.toggled.connect(func(on): Game.s.assist = on)
	v.add_child(assist_cb)
	v.add_child(UIKit.label("Mã lưu game (chép ra để chơi tiếp ở máy khác):", 18, UIKit.MUTED))
	var code := TextEdit.new()
	code.custom_minimum_size = Vector2(0, 90)
	code.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	v.add_child(code)
	var cr := UIKit.hbox(12)
	cr.add_child(UIKit.button("Tạo mã", func():
		code.text = Game.export_code()
		DisplayServer.clipboard_set(code.text), 18))
	cr.add_child(UIKit.button("Nạp từ mã", func():
		if Game.import_code(code.text.strip_edges()):
			Game.toast.emit("Đã nạp mã lưu")
			close()
			continue_requested.emit()
		else:
			Game.toast.emit("Mã không hợp lệ"), 18))
	v.add_child(cr)
	v.add_child(UIKit.label("Gặp câu thoại không ổn? Nhấn F9 khi đang chơi để đánh dấu câu vừa hiện; câu đó được lưu vào tệp báo lỗi trong máy (không gửi đi đâu).", 15, UIKit.MUTED))

# ------------------------------------------------------------------ hết buổi
func show_phase_end(title: String, lines: Array, btn: String = "Tiếp", advance: bool = true) -> void:
	current = "phase" if advance else "story"
	var v := _sheet(title, 820)
	var told := _story_labels(v, lines)
	var nb := UIKit.button(btn, func():
		close()
		if advance:
			phase_continue.emit(), 24)
	v.add_child(nb)
	_tell(told, [nb])

func _story_labels(v: Control, lines: Array, size: int = 20) -> Array:
	var out: Array = []
	for l in lines:
		var lb := UIKit.label(str(l), size)
		v.add_child(lb)
		out.append(lb)
	return out

## Bảng kể chuyện có lựa chọn; cb nhận số thứ tự câu được chọn.
func show_choice(title: String, lines: Array, options: Array, cb: Callable) -> void:
	current = "choice"
	var v := _sheet(title, 860)
	var told := _story_labels(v, lines)
	v.add_child(HSeparator.new())
	var after: Array = []
	for i in options.size():
		var idx: int = i
		var ob := UIKit.button(str(options[i]), func():
			close()
			cb.call(idx), 21)
		v.add_child(ob)
		after.append(ob)
	_tell(told, after)

func show_ending(e: Dictionary, cb: Callable) -> void:
	current = "ending"
	var v := _sheet(e.title, 980, Color("#140c0e"))
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 660)
	var lv := UIKit.vbox(12)
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(lv)
	v.add_child(sc)
	var told := _story_labels(lv, e.lines, 21)
	if not e.epilogue.is_empty():
		var hd := UIKit.label("Những người bạn đã chở", 25, UIKit.GOLD, true)
		lv.add_child(hd)
		told.append(hd)
		told.append_array(_story_labels(lv, e.epilogue, 19))
	var sm := UIKit.label(e.summary, 18, UIKit.MUTED)
	lv.add_child(sm)
	told.append(sm)
	var eb := UIKit.button("Chúc mừng năm mới. Về màn chính", func():
		close()
		cb.call(), 23)
	v.add_child(eb)
	_tell(told, [eb], sc)

func _shop_tab(offers: Array, can_end: bool) -> Control:
	var box := UIKit.vbox(8)
	box.name = "Mua sắm"
	var again := func(): show_phone(offers, can_end, 3)
	for it in Week.SHOP:
		var item: Dictionary = it
		var price: int = Game.ticket_price() if item.id == "ve" else int(item.price)
		var owned: bool = item.id in Game.s.items
		var sold: bool = item.id == "ve" and price == 0
		var nm: String = Story.fill(item.name)
		var b := UIKit.button("%s  ·  %s" % [nm, "đã mua" if owned else ("hết vé" if sold else Game.fmt_money(price))], func():
			Game.add_money(-price, nm)
			Game.s.items.append(item.id)
			if item.has("promise"):
				Game.s.promises[item.promise] = true
			Game.set_flag(item.id + "_bought")
			again.call(), 19)
		b.disabled = owned or sold or Game.s.money < price
		box.add_child(b)
	var worn: float = 100.0 - Game.s.get("bike_hp", 100.0)
	if worn >= 5.0:
		var fix: int = int(ceil(worn * 0.4)) * 10000
		var fb := UIKit.button("Sửa xe (còn %d%%)  ·  %s" % [int(100.0 - worn), Game.fmt_money(fix)], func():
			Game.add_money(-fix, "Sửa xe")
			Game.s.bike_hp = 100.0
			again.call(), 19)
		fb.disabled = Game.s.money < fix
		box.add_child(fb)
	if Game.s.rent_debt > 0:
		var debt: int = Game.s.rent_debt
		var rb := UIKit.button("Trả hết tiền nhà  ·  %s" % Game.fmt_money(debt), func():
			Game.add_money(-debt, "Tiền nhà")
			Game.s.rent_debt = 0
			again.call(), 19)
		rb.disabled = Game.s.money < debt
		box.add_child(rb)
	box.add_child(UIKit.label("Vé về quê đắt dần mỗi ngày, và hết vé vào sáng 30 Tết.", 16, UIKit.MUTED))
	return box

# ------------------------------------------------------------------ hỗ trợ
func show_crisis() -> void:
	current = "crisis"
	var v := _sheet("Nếu bạn đang thấy không ổn", 780)
	v.add_child(UIKit.label("Đây chỉ là một trò chơi, nhưng cảm giác của bạn là thật. Nếu bạn hoặc ai đó đang gặp nguy hiểm, hãy gọi cấp cứu 115 hoặc nói chuyện với một người bạn tin tưởng ngay bây giờ.", 20))
	v.add_child(UIKit.button("Quay lại game", close, 22))
