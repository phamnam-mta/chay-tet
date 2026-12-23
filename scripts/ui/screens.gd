class_name Screens
extends CanvasLayer
## Các màn phủ: màn tựa (18+), chọn quê, điện thoại nhận cuốc, kết quả cuốc,
## sổ tay, tạm dừng / cài đặt, hết buổi, hỗ trợ khủng hoảng.

signal new_game_requested(name: String, home: String, call_idx: int)
signal continue_requested
signal free_requested
signal quit_requested
signal hour_requested(h: float)
signal offer_chosen(offer: Dictionary)
signal phone_closed
signal result_closed(waited: bool)
signal phase_continue
signal end_phase_requested
signal closed

var root: Control
var current := ""
var board: RideBoard
var _tab := 0
var _cards: Array = []          # ba ô cuốc xe đang hiện
var _story: Array = []            # [nhãn, Typer] đang chờ hiện dần
var line_voice := ""                # giọng của người đang nói trong bảng kế tiếp (người va chạm, cảnh sát)
var _who := ""
var _story_after: Array = []      # nút chỉ hiện khi đã kể xong
var _story_scroll: ScrollContainer
var _story_hint: Label
var _lines: Array = []            # mọi nhãn của lượt kể đang chạy
var scene_mode := false           # khung lời nằm dưới, nhìn thấy cảnh phía sau
var cues: Array = []              # việc làm khi bắt đầu kể từng dòng (đổi cảnh, đổi góc máy)
var _cues: Array = []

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
	scene_mode = false
	closed.emit()

# ------------------------------------------------------------------ kể dần từng tiếng
func _tell(labels: Array, after: Array, scroll: ScrollContainer = null) -> void:
	_story = []
	_who = line_voice
	line_voice = ""
	_lines = labels.duplicate()
	_cues = cues
	cues = []
	for l in labels:
		if scene_mode:
			l.visible = false
		l.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
		l.visible_characters = 0
		_story.append([l, null])      # tới lượt mới tạo, cho khớp độ dài giọng đọc
	_story_after = after
	_story_scroll = scroll
	_story_hint = UIKit.label("Nhấn phím bất kỳ để hiện hết", 13 if scene_mode else 16, UIKit.MUTED)
	_story_hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_story_hint.offset_left = -300
	_story_hint.offset_right = 300
	_story_hint.offset_top = -25 if scene_mode else -44
	_story_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_story_hint)
	for n in after:
		n.modulate.a = 0.0
		n.visible = not scene_mode
		_set_buttons(n, true)
	if labels.is_empty():
		finish_telling()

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
	if not _story.is_empty():      # bấm bỏ qua: hiện lại đủ các dòng, nhảy tới cảnh cuối
		for l in _lines:
			if is_instance_valid(l):
				l.visible = true
				l.visible_characters = -1
				if l.has_meta("bubble"):
					l.get_meta("bubble").visible = true
		for i in range(_cues.size() - 1, -1, -1):
			if _cues[i] != null:
				_cues[i].call()
				break
	_cues = []
	_story = []
	for n in _story_after:
		if is_instance_valid(n):
			n.visible = true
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
		var idx := _lines.find(l)
		if scene_mode:
			l.visible = true
			if idx >= 2:            # như phụ đề: chỉ giữ dòng vừa nói và dòng đang nói
				_lines[idx - 2].visible = false
		if idx < _cues.size() and _cues[idx] != null:
			_cues[idx].call()
			_cues[idx] = null
		_story[0][1] = Typer.new(l.text, Voice.narrate(l.get_meta("say", l.text), _who))
	var ty: Typer = _story[0][1]
	l.visible_characters = ty.step(delta / maxf(0.05, Engine.time_scale))
	if l.has_meta("bubble"):       # bong bóng tin nhắn hiện nguyên câu
		l.visible_characters = -1
		if not l.get_meta("bubble").visible:
			l.get_meta("bubble").visible = true
			Sfx.play("tick", -10.0)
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
	if current == "phone" and (event.is_action_pressed("phone") or event.is_action_pressed("pause")):
		_put_phone_away()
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

func _scene_sheet(title: String, side: bool = false) -> VBoxContainer:
	## Khung lời ở đáy màn hình (hoặc bên phải khi gọi video), không che cảnh.
	UIKit.clear(root)
	scene_mode = true
	var fs := UIKit.fullscreen(Color(0, 0, 0, 0))
	root.add_child(fs)
	var p := UIKit.panel(Color(0.09, 0.055, 0.065, 0.86), 18, 24)
	p.anchor_top = 1.0
	p.anchor_bottom = 1.0
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_bottom = -26
	p.offset_top = -26
	p.anchor_left = 0.5
	p.anchor_right = 0.5
	p.offset_left = -580
	p.offset_right = 580
	if side:
		p.anchor_left = 0.52
		p.anchor_right = 0.97
		p.offset_left = 0
		p.offset_right = 0
		p.anchor_top = 0.5
		p.anchor_bottom = 0.5
		p.grow_vertical = Control.GROW_DIRECTION_BOTH
	fs.add_child(p)
	var v := UIKit.vbox(9)
	p.add_child(v)
	if title != "":
		v.add_child(UIKit.label(title, 21, UIKit.GOLD, true))
	return v

func _phone_frame(who: String = "", w: float = 640.0) -> VBoxContainer:
	## Điện thoại giữa màn hình; trả về phần nội dung bên trong.
	UIKit.clear(root)
	var fs := UIKit.fullscreen(Color(0.03, 0.02, 0.03, 0.55))
	root.add_child(fs)
	var p := PanelContainer.new()
	var st := UIKit.box(Color("#191416"), 48, Color("#07080a"), 14, 26)
	st.shadow_color = Color(0, 0, 0, 0.5)
	st.shadow_size = 22
	p.add_theme_stylebox_override("panel", st)
	p.custom_minimum_size.y = 900
	var cc := UIKit.center(p, w)
	fs.add_child(cc)
	p.resized.connect(_fit.bind(cc, p))
	cc.resized.connect(_fit.bind(cc, p))
	var v := UIKit.vbox(12)
	p.add_child(v)
	var bar := UIKit.hbox(8)
	bar.add_child(UIKit.label(Game.clock_text(), 18, UIKit.INK, true))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.add_child(gap)
	bar.add_child(UIKit.label("4G   %d%%" % clampi(100 - int(fmod(Game.s.clock, 1440.0) / 17.0), 9, 100), 16, UIKit.MUTED))
	v.add_child(bar)
	if who != "":
		v.add_child(UIKit.label(who, 25, UIKit.GOLD, true))
	return v

func _bubble(text: String, from: String, mine: bool, size: int = 19) -> Array:
	## Trả về [khung, nhãn chữ].
	var row := UIKit.vbox(2)
	if from != "" and not mine:
		row.add_child(UIKit.label(from, 15, UIKit.MUTED))
	var h := UIKit.hbox(0)
	row.add_child(h)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UIKit.box(Color("#2b6fd6") if mine else Color("#3a3033"), 18, Color(0, 0, 0, 0), 0, 14))
	var l := UIKit.label(text, size, Color.WHITE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if text.length() > 34 else TextServer.AUTOWRAP_OFF
	if text.length() > 34:
		l.custom_minimum_size.x = 400
	p.add_child(l)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for n in ([gap, p] if mine else [p, gap]):
		h.add_child(n)
	return [row, l]

## Tin nhắn tới từng cái một rồi mới có câu trả lời. msgs: [[người gửi, lời, câu đọc]].
func show_chat(title: String, msgs: Array, options: Array, cb: Callable) -> void:
	current = "choice"
	var v := _phone_frame(title)
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var lv := UIKit.vbox(12)
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(lv)
	v.add_child(sc)
	var told: Array = []
	for x in msgs:
		var b := _bubble(x[1], x[0], false, 20)
		if x[0] == "":      # lời dẫn, không phải tin nhắn
			b[1].get_parent().add_theme_stylebox_override("panel", UIKit.box(Color(0, 0, 0, 0), 0, Color(0, 0, 0, 0), 0, 8))
			b[1].add_theme_color_override("font_color", UIKit.GOLD.lerp(UIKit.MUTED, 0.6))
			b[1].custom_minimum_size.x = 470
		lv.add_child(b[0])
		b[0].visible = false
		b[1].set_meta("bubble", b[0])
		b[1].set_meta("say", x[2] if x.size() > 2 else x[1])
		told.append(b[1])
	var after: Array = []
	for i in options.size():
		var idx: int = i
		var ob := UIKit.button(str(options[i]), func():
			close()
			cb.call(idx), 19)
		v.add_child(ob)
		after.append(ob)
	_tell(told, after, sc)
	for l in told:
		l.get_meta("bubble").visible = false

func show_incoming(who: String, cb: Callable) -> void:
	## Có người gọi video tới: chuông reo cho tới khi nghe máy.
	current = "choice"
	var v := _phone_frame("", 520.0)
	var top := Control.new()
	top.custom_minimum_size.y = 90
	v.add_child(top)
	var av := UIKit.label(who.left(1), 110, Color.WHITE, true)
	av.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	av.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var ap := PanelContainer.new()
	ap.add_theme_stylebox_override("panel", UIKit.box(Color("#a2487a"), 110, Color(0, 0, 0, 0), 0, 0))
	ap.custom_minimum_size = Vector2(220, 220)
	ap.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	ap.add_child(av)
	v.add_child(ap)
	for q in [[who, 38, UIKit.INK], ["đang gọi video…", 21, UIKit.MUTED]]:
		var l := UIKit.label(q[0], q[1], q[2], q[1] > 30)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var gap := Control.new()
	gap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(gap)
	var b := UIKit.button("Nghe máy", func():
		close()
		cb.call(), 25)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size.y = 74
	b.add_theme_stylebox_override("normal", UIKit.box(Color("#2f9e5b"), 37))
	v.add_child(b)
	var tw := ap.create_tween().set_loops()
	tw.tween_callback(func():
		Sfx.play("ring", -7.0)
		Sfx.play("buzz", -10.0))
	tw.tween_property(ap, "modulate", Color(1.35, 1.35, 1.35), 0.35)
	tw.tween_property(ap, "modulate", Color.WHITE, 0.35)
	tw.tween_interval(1.1)
	b.grab_focus.call_deferred()

func _sheet(title: String, width: float = 900.0, bg: Color = UIKit.BG) -> VBoxContainer:
	UIKit.clear(root)
	var fs := UIKit.fullscreen(bg)
	root.add_child(fs)
	var p := UIKit.panel(UIKit.PANEL, 18, 28)
	var v := UIKit.vbox(14)
	p.add_child(v)
	var cc := UIKit.center(p, width)
	fs.add_child(cc)
	p.resized.connect(_fit.bind(cc, p))
	cc.resized.connect(_fit.bind(cc, p))
	if title != "":
		v.add_child(UIKit.label(title, 34, UIKit.GOLD, true))
	return v

func _fit(cc: Control, p: Control) -> void:
	## Bảng cao hơn cửa sổ thì thu lại vừa khít, không để mất nút ở mép dưới.
	if not is_instance_valid(cc) or not cc.is_inside_tree():
		return
	var room := cc.get_viewport_rect().size - Vector2(40, 32)
	cc.pivot_offset = cc.get_viewport_rect().size * 0.5
	cc.scale = Vector2.ONE * minf(1.0, minf(room.y / maxf(1.0, p.size.y), room.x / maxf(1.0, p.size.x)))

# ------------------------------------------------------------------ màn tựa
var _adult_ok := false

func _adult() -> bool:
	if not _adult_ok:
		var c := ConfigFile.new()
		if c.load(Gfx.CFG) == OK:
			_adult_ok = bool(c.get_value("game", "adult", false))
	return _adult_ok

func _center_label(text: String, size: int, col: Color = UIKit.INK, bold: bool = false) -> Label:
	var l := UIKit.label(text, size, col, bold)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func show_title(has_save: bool) -> void:
	current = "title"
	var v := _sheet("", 800, Color(0.08, 0.05, 0.055, 0.55))
	var head := UIKit.vbox(2)
	head.add_child(_center_label("CHẠY TẾT", 92, Color("#ff4b3e"), true))
	head.add_child(_center_label("Bảy ngày cuối năm. Một chiếc xe máy.\nNhững người lạ ngồi sau lưng.", 22))
	v.add_child(head)
	v.add_child(_gap(6))
	if not _adult():
		# hỏi một lần cho mọi chế độ: chạy tự do cũng có tai nạn, công an và lời thoại người lớn
		var warn := UIKit.panel(Color(0.3, 0.05, 0.07, 0.8), 12, 20)
		var wt := UIKit.label("Trò chơi dành cho người từ 18 tuổi. Có nói về rượu bia, nợ nần, bệnh tật, bạo lực gia đình và mất mát. Không có nội dung tình dục.\n\nMọi tên doanh nghiệp, ứng dụng, bệnh viện trong game đều là tên bịa.", 19)
		warn.add_child(wt)
		v.add_child(warn)
		v.add_child(UIKit.primary("Tôi đã đủ 18 tuổi", func():
			var c := ConfigFile.new()
			c.load(Gfx.CFG)
			c.set_value("game", "adult", true)
			c.save(Gfx.CFG)
			_adult_ok = true
			show_title(has_save)))
		var no := UIKit.button("Tôi chưa đủ 18 tuổi", func():
			wt.text = "Cảm ơn bạn đã nói thật. Hẹn bạn vài cái Tết nữa nhé.")
		no.alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(no)
		return
	if has_save:
		v.add_child(UIKit.menu("Chơi tiếp", Game.save_label(), func():
			close()
			continue_requested.emit()))
	v.add_child(UIKit.menu("Vào game mới", "Thay lượt đang chơi" if has_save else "Bảy ngày, tám người khách, nhiều cái kết", func(): show_intro()))
	v.add_child(UIKit.menu("Chạy tự do", "Không cốt truyện, ngày đêm tự trôi, chỉ có xe và phố", func():
		close()
		free_requested.emit()))
	if ContentLink.runs() > 0:
		v.add_child(_center_label("Những cái Tết đã qua: %d/%d kết\n%s" % [ContentLink.seen().size(), ContentLink.ENDINGS.size(), ", ".join(ContentLink.seen())], 19, UIKit.GOLD))
	v.add_child(HSeparator.new())
	v.add_child(gfx_row())
	if Gfx.desktop():
		var q := UIKit.button("Thoát game", func(): get_tree().quit())
		q.alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(q)
	v.add_child(_center_label("Lái: WASD hoặc phím mũi tên   ·   Trả lời khách: 1 2 3   ·   Điện thoại: P   ·   Còi: H\nHội thoại: %s   ·   Trò chơi dành cho người từ 18 tuổi" % {"artifact": "AI qua trang web", "proxy": "AI qua máy chủ", "offline": "câu viết sẵn, không có AI"}.get(AI.mode, AI.mode), 17, UIKit.MUTED))

func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c

func show_intro() -> void:
	current = "intro"
	var v := _sheet("", 1240, Color(0.08, 0.05, 0.055, 0.55))
	var cols := UIKit.hbox(36)
	v.add_child(cols)
	# trái: mình là ai
	var left := UIKit.vbox(14)
	left.custom_minimum_size.x = 420
	cols.add_child(left)
	left.add_child(UIKit.label("Bạn là ai?", 34, UIKit.GOLD, true))
	var intro := UIKit.label(Narr.INTRO, 22)
	intro.custom_minimum_size.x = 420
	left.add_child(intro)
	var after: Array = []
	var fill := _gap(0)
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(fill)
	var form := UIKit.vbox(6)
	left.add_child(form)
	form.add_child(UIKit.label("Tên bạn", 19, UIKit.MUTED))
	var name_edit := LineEdit.new()
	name_edit.text = "Tùng"
	name_edit.max_length = 16
	name_edit.custom_minimum_size.y = 52
	form.add_child(name_edit)
	form.add_child(_gap(4))
	form.add_child(UIKit.label("Ở nhà bạn gọi mẹ và bố là", 19, UIKit.MUTED))
	var calls := OptionButton.new()
	calls.custom_minimum_size.y = 52
	form.add_child(calls)
	cols.add_child(VSeparator.new())
	# phải: quê ở đâu
	var right := UIKit.vbox(12)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	right.add_child(UIKit.label("Quê bạn ở đâu?", 26, UIKit.INK, true))
	var pick := {"home": "Nam Định", "call": -1}
	var regions := UIKit.hbox(8)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.custom_minimum_size.y = 316
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	var info := UIKit.label("", 19, UIKit.GOLD)
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.custom_minimum_size.y = 58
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
				var pb := UIKit.chip(home, func(): choose.call(home))
				pb.set_pressed_no_signal(home == pick.home)
				grid.add_child(pb)
	for r in Hometowns.REGIONS.size():
		regions.add_child(UIKit.chip(Hometowns.REGIONS[r], func(): fill_region.call(r)))
	for c in [regions, grid, info]:
		right.add_child(c)
	var last := UIKit.hbox(12)
	var back := UIKit.button("Quay lại", func(): show_title(Game.has_save()))
	back.custom_minimum_size = Vector2(150, 64)
	back.alignment = HORIZONTAL_ALIGNMENT_CENTER
	last.add_child(back)
	var go := UIKit.primary("Bắt đầu", func():
		var n := name_edit.text.strip_edges()
		if n == "" or Filters.check(n) != "ok":
			n = "Tùng"
		close()
		new_game_requested.emit(n, pick.home, pick.call))
	go.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	last.add_child(go)
	right.add_child(last)
	fill_region.call(0)
	choose.call(pick.home)
	after.append_array([form, right])
	_tell([intro], after)

# ------------------------------------------------------------------ điện thoại
func show_phone(can_end: bool, tab: int = 0) -> void:
	current = "phone"
	_tab = tab
	_can_end = can_end
	if tab != 1:
		_on_thread = ""
	var v := _phone_frame(["XeNhanh Tài xế", "Tin nhắn", "Ví Nhanh", "Mua sắm"][tab])
	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(sc)
	var page: Control = [_app_rides, _app_msgs, _app_wallet, _shop_tab][tab].call(can_end)
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(page)
	if _on_thread != "":      # cuộn xuống tin mới nhất
		await_scroll(sc)
	# thanh ứng dụng
	var unread: int = Game.s.messages.filter(func(m): return not m.read).size()
	var nav := UIKit.hbox(8)
	var names := ["Cuốc xe", "Tin nhắn" + (" (%d)" % unread if unread > 0 else ""), "Ví", "Mua sắm"]
	for i in 4:
		var k: int = i
		if k in [0, 3] and phone_back.is_valid():
			continue
		var nb := UIKit.button(names[i], func(): show_phone(can_end, k), 17)
		nb.alignment = HORIZONTAL_ALIGNMENT_CENTER
		nb.toggle_mode = true
		nb.set_pressed_no_signal(i == tab)
		nb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nav.add_child(nb)
	v.add_child(nav)
	var bot := UIKit.hbox(8)
	bot.add_child(UIKit.button("Cất điện thoại (P)", _put_phone_away, 18))
	if can_end:
		bot.add_child(UIKit.button("Nghỉ, kết thúc buổi này", func():
			close()
			end_phase_requested.emit(), 18))
	for b in bot.get_children():
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(bot)

func await_scroll(sc: ScrollContainer) -> void:
	for i in 2:
		await get_tree().process_frame
	if is_instance_valid(sc):
		sc.scroll_vertical = 100000

func _app_rides(_can_end: bool) -> Control:
	var rides := UIKit.vbox(12)
	var sg := Game.surge()
	if sg > 1.05:
		rides.add_child(UIKit.label("Giá đang tăng ×%.1f vì đông khách" % sg, 17, UIKit.GOLD))
	if WildDirector.nick() != "" and WildDirector.level() > 0:
		rides.add_child(UIKit.label("Biệt danh trên mạng: “%s” · chạy êm vài cuốc là người ta quên" % WildDirector.nick(), 17, UIKit.MUTED))
	if WildDirector.locked():
		rides.add_child(UIKit.label("Tài khoản XeNhanh đang tạm khóa. Vẫn có việc chở hàng trả tiền mặt%s." % (" và khách quen gọi thẳng" if not Game.s.regulars.is_empty() else ""), 18, UIKit.RED))
	_cards = []
	for i in RideBoard.SLOTS:
		var c := UIKit.vbox(4)
		_cards.append(c)
		rides.add_child(c)
		refresh_ride(i)
	return rides

func on_rides() -> bool:
	return current == "phone" and _tab == 0 and is_open()

func refresh_ride(i: int) -> void:
	## Vẽ lại một ô cuốc xe; các ô khác đứng yên nên không bấm nhầm.
	if not on_rides() or i >= _cards.size() or not is_instance_valid(_cards[i]):
		return
	var c: VBoxContainer = _cards[i]
	for x in c.get_children():
		c.remove_child(x)
		x.queue_free()
	var s: Dictionary = board.slots[i]
	if s.o.is_empty():
		var w := UIKit.label("", 17, UIKit.MUTED)
		w.name = "cho"
		w.custom_minimum_size = Vector2(0, 52)
		w.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		c.add_child(w)
		tick_rides()
		return
	var ob: Dictionary = s.o
	var d: float = ob.pickup_pos.distance_to(ob.drop_pos) * 1.3
	var txt := "%s%s  ·  %s  ·  cách bạn %d m\n%s → %s  ·  %.1f km" % [
		ob.name, "  ★ khách quen" if Game.s.regulars.has(ob.get("char", "")) else "",
		"miễn phí" if ob.get("free_ride", false) else Game.fmt_money(ob.fare), board.away(ob),
		ob.pickup_label, ob.drop_label, d * 2.2 / 1000.0]
	if ob.get("message", "") != "":
		txt += "\n" + ob.message
	c.add_child(UIKit.button(txt, func():
		if s.o != ob:      # vừa bị người khác nhận mất
			return
		close()
		offer_chosen.emit(ob), 19))
	if s.life > 0.0:
		var h := UIKit.hbox(10)
		h.name = "dem"
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.max_value = s.life
		bar.custom_minimum_size = Vector2(0, 8)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(bar)
		h.add_child(UIKit.label("", 15, UIKit.MUTED))
		c.add_child(h)
	else:
		c.add_child(UIKit.label("Khách đặt trước, đang đợi bạn", 15, UIKit.GOLD))
	tick_rides()

func tick_rides() -> void:
	## Chạy đồng hồ đếm ngược trên các ô.
	for i in _cards.size():
		var c: Control = _cards[i]
		if not is_instance_valid(c):
			continue
		var s: Dictionary = board.slots[i]
		var w: Label = c.get_node_or_null("cho")
		if w:
			var dots := ".".repeat(1 + int(Time.get_ticks_msec() / 500.0) % 3)
			w.text = s.gone if s.gone != "" and s.wait > 3.0 else ("Đang tìm khách quanh đây" + dots if i == 0 or board.idle_for == 0.0 else "")
		var h: Control = c.get_node_or_null("dem")
		if h:
			h.get_child(0).value = s.left
			h.get_child(1).text = "còn %d giây" % ceili(s.left)

var _thread := ""                  # cuộc trò chuyện đang mở trong mục Tin nhắn
var _on_thread := ""               # đang hiện trên màn hình
var _draft := ""
var _can_end := true
var phone_back := Callable()       # cất điện thoại xong quay lại đâu (trong phòng trọ)
var home: HomeDirector

func _put_phone_away() -> void:
	close()
	_on_thread = ""
	_draft = ""
	if phone_back.is_valid():
		var cb := phone_back
		phone_back = Callable()
		cb.call()
	else:
		phone_closed.emit()

func refresh_thread(who: String) -> void:
	## Có tin mới đúng lúc đang mở cuộc trò chuyện đó thì vẽ lại.
	if current == "phone" and _on_thread == who:
		_thread = who
		show_phone(_can_end, 1)

func _app_thread(box: VBoxContainer, who: String) -> void:
	_on_thread = who
	var key := Chats.key(who)
	var h := UIKit.hbox(10)
	h.add_child(UIKit.button("←", func():
		_on_thread = ""
		show_phone(_can_end, 1), 20))
	var hv := UIKit.vbox(0)
	hv.add_child(UIKit.label(who, 22, UIKit.INK, true))
	if key != "":
		hv.add_child(UIKit.label(Chats.bond(key) + ("  ·  còn nợ %s" % Game.fmt_money(Game.s.rent_debt) if key == "chu" else ""), 15, UIKit.GOLD))
	hv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(hv)
	box.add_child(h)
	var stamp := ""
	for m in Game.s.messages.filter(func(x): return x.from == who).slice(-12):
		var st2 := "%s  %s" % [_ds(m.day), m.clock]
		if st2 != stamp:
			stamp = st2
			var sl := UIKit.label(st2, 13, UIKit.MUTED)
			sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(sl)
		box.add_child(_bubble(m.text, "", m.get("me", false))[0])
		m.read = true
	if key == "":
		return
	if home.typing.has(who):
		box.add_child(_bubble("●  ●  ●", "", false, 14)[0])
	else:
		box.add_child(HSeparator.new())
		for o in Chats.options(key):
			var op: Dictionary = o
			var note := ""
			if op.fx.has("money"):
				note = "   (−%s)" % Game.fmt_money(-op.fx.money)
			var b := UIKit.button(Story.fill(op.t) + note, func():
				home.reply(key, op)
				refresh_thread(who), 18)
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(b)
	var row := UIKit.hbox(8)
	var e := LineEdit.new()
	e.placeholder_text = "Tự gõ tin nhắn…"
	e.max_length = 200
	e.text = _draft
	e.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e.add_theme_font_size_override("font_size", 19)
	e.text_changed.connect(func(t): _draft = t)
	var send := func():
		var t := e.text.strip_edges()
		if t == "" or home.typing.has(who):
			return
		_draft = ""
		home.free_text(key, t)
		refresh_thread(who)
	e.text_submitted.connect(func(_t): send.call())
	row.add_child(e)
	row.add_child(UIKit.button("Gửi", send, 19))
	box.add_child(row)
	var why := AI.why_not()
	box.add_child(UIKit.label("%s trả lời bằng AI" % who if why == "" else "%s: đang dùng câu soạn sẵn" % why, 14, UIKit.MUTED))

func _app_msgs(can_end: bool) -> Control:
	var box := UIKit.vbox(10)
	var names: Array = []          # mới nhất lên đầu
	var last := {}
	var unread := {}
	for m in Game.s.messages:
		names.erase(m.from)
		names.push_front(m.from)
		last[m.from] = m
		if not m.read:
			unread[m.from] = unread.get(m.from, 0) + 1
	if names.is_empty():
		box.add_child(UIKit.label("Chưa có tin nhắn.", 18, UIKit.MUTED))
	if _thread != "" and _thread in names:
		var who := _thread
		_thread = ""
		_app_thread(box, who)
		return box
	_on_thread = ""
	for k in ["chu", "dat", "son", "me"]:       # danh bạ: nhắn trước cũng được
		if not Chats.who(k) in names:
			names.append(Chats.who(k))
	for n in names:
		var who: String = n
		var m: Dictionary = last.get(n, {"clock": "", "text": "Chưa nhắn gì"})
		var b := UIKit.button("%s%s   %s\n%s%s" % [n, "  ● %d mới" % unread[n] if unread.has(n) else "", m.clock, "Bạn: " if m.get("me", false) else "", m.text.left(52) + ("…" if m.text.length() > 52 else "")], func():
			_thread = who
			show_phone(can_end, 1), 18)
		if unread.has(n):
			b.add_theme_color_override("font_color", UIKit.GOLD)
		box.add_child(b)
	return box

func _app_wallet(_can_end: bool) -> Control:
	var w := UIKit.vbox(8)
	w.add_child(UIKit.label("Số dư", 16, UIKit.MUTED))
	w.add_child(UIKit.label(Game.fmt_money(Game.s.money), 44, UIKit.GREEN if Game.s.money >= 0 else UIKit.RED, true))
	if not Game.s.get("free", false):
		var parts: Array = Game.goal().rows.map(func(r): return "%s %s" % [r[0], Game.fmt_money(r[1])])
		if not parts.is_empty():
			w.add_child(UIKit.label("  ·  ".join(parts), 17, UIKit.GOLD))
		w.add_child(UIKit.label(Game.goal_line(), 17))
	w.add_child(UIKit.label("%d cuốc  ·  ★ %.2f  ·  %d khách quen  ·  đã kiếm %s" % [Game.s.rides, Game.stars(), Game.s.regulars.size(), Game.fmt_money(Game.s.earned_total)], 16, UIKit.MUTED))
	w.add_child(UIKit.label("Lời hứa với nhà", 19, UIKit.GOLD, true))
	for k in [["ve", "Mua vé xe về quê"], ["qua_bo", "Quà cho %s" % Game.s.dad], ["ao_em", "Áo mới cho em"], ["lixi", "Tiền lì xì"]]:
		w.add_child(UIKit.label(("☑ " if Game.s.promises.get(k[0], false) else "☐ ") + k[1], 18))
	w.add_child(UIKit.label("Giao dịch gần đây", 19, UIKit.GOLD, true))
	var tx: Array = Game.s.get("tx", []).duplicate()
	tx.reverse()
	if tx.is_empty():
		w.add_child(UIKit.label("Chưa có giao dịch.", 17, UIKit.MUTED))
	for t in tx.slice(0, 15):
		var h := UIKit.hbox(8)
		var a := UIKit.label("%s %s  %s" % [_ds(t.day), t.clock, t.why], 17)
		a.autowrap_mode = TextServer.AUTOWRAP_OFF
		a.clip_text = true
		a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(a)
		h.add_child(UIKit.label(("+" if t.v > 0 else "−") + Game.fmt_money(absi(int(t.v))), 17, UIKit.GREEN if t.v > 0 else Color("#ff8a7a")))
		w.add_child(h)
	return w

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
	var why: Array = res.get("notes", [[], []])
	if not why[0].is_empty():
		v.add_child(UIKit.label("Được khen: " + ", ".join(why[0]), 18, UIKit.TEAL))
	if not why[1].is_empty():
		v.add_child(UIKit.label("Mất điểm: " + ", ".join(why[1]), 18, UIKit.GOLD))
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
func _row_name(t: String) -> Label:
	var l := UIKit.label(t, 22)
	l.custom_minimum_size.x = 130
	return l

func gfx_row() -> Control:
	var gr := UIKit.hbox(12)
	gr.add_child(_row_name("Đồ họa"))
	var op := OptionButton.new()
	for i in Gfx.NAMES.size():
		if i < 3 or Gfx.can_plus():
			op.add_item(Gfx.NAMES[i])
	op.selected = Gfx.level
	op.item_selected.connect(func(i):
		# sang hoặc rời mức 3 thì game tự mở lại. Không lưu ở đây: ở màn hình tiêu đề
		# lượt đang nằm trong bộ nhớ là lượt trống, lưu là đè mất lượt thật.
		Gfx.pin()
		Gfx.set_level(i))
	gr.add_child(op)
	var lb := UIKit.label("Độ nét %d%%, tự chỉnh" % Gfx.scale_pct(), 17, UIKit.MUTED)
	lb.autowrap_mode = TextServer.AUTOWRAP_OFF
	gr.add_child(lb)
	if Gfx.desktop():
		var fb := CheckButton.new()
		fb.text = "Toàn màn hình (F11)"
		fb.button_pressed = Gfx.fullscreen()
		fb.toggled.connect(func(on): Gfx.set_fullscreen(on))
		gr.add_child(fb)
	return gr

var race = null            # đua xe và luật đường của chế độ tự do (chỉ bản Rust có)

func _free_rows(v: Container) -> void:
	var a := UIKit.hbox(12)
	a.add_child(_row_name("Đường phố"))
	for i in 3:
		a.add_child(UIKit.button(["Vắng", "Vừa", "Đông"][i] + ("  ✓" if race.road == i else ""), func():
			race.set_road(i)
			show_pause(), 18))
	v.add_child(a)
	var b := UIKit.hbox(12)
	b.add_child(_row_name("Luật đường"))
	for on in [true, false]:
		b.add_child(UIKit.button(("Thoải mái" if on else "Như thật") + ("  ✓" if race.easy == on else ""), func():
			race.set_easy(on)
			show_pause(), 18))
	v.add_child(b)
	v.add_child(UIKit.label("Thoải mái: đèn chỉ nháy vàng, không công an, không phạt, ít hao xăng.", 16, UIKit.MUTED))
	if race.racing():
		v.add_child(UIKit.button("Bỏ cuộc đua", func():
			race.stop("Đã bỏ cuộc đua")
			close(), 20))
	else:
		v.add_child(UIKit.button("Đua xe, tự vẽ đường đua (K)", func():
			close()
			race.show_menu(), 20))

func show_pause() -> void:
	current = "pause"
	var v := _sheet("Tạm dừng", 820)
	v.add_child(UIKit.button("Chơi tiếp (Esc)", close, 22))
	var free: bool = Game.s.get("free", false)
	if free:
		var hr := UIKit.hbox(12)
		hr.add_child(UIKit.label("Đổi giờ", 19))
		for h in [["Sáng", 8.0], ["Trưa", 12.5], ["Chiều tà", 17.2], ["Tối", 20.0], ["Khuya", 1.0]]:
			hr.add_child(UIKit.button(h[0], func():
				hour_requested.emit(h[1])
				close(), 18))
		v.add_child(hr)
		if race:
			_free_rows(v)
		v.add_child(UIKit.button("Về màn hình chính", func(): quit_requested.emit(), 20))
	var vol := HSlider.new()
	vol.min_value = -30
	vol.max_value = 6
	vol.value = AudioServer.get_bus_volume_db(0)
	vol.value_changed.connect(func(x): AudioServer.set_bus_volume_db(0, x))
	var vr := UIKit.hbox(12)
	vr.add_child(_row_name("Âm lượng"))
	vol.custom_minimum_size = Vector2(360, 30)
	vr.add_child(vol)
	v.add_child(vr)
	var mr := UIKit.hbox(12)
	mr.add_child(_row_name("Nhạc nền"))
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
	voice_cb.text = "Giọng khách và người trên phố"
	voice_cb.button_pressed = Voice.npc_enabled
	voice_cb.toggled.connect(func(on): Voice.set_on("npc_enabled", on))
	v.add_child(voice_cb)
	var nav_cb := CheckButton.new()
	nav_cb.text = "Giọng chỉ đường (rẽ trái, rẽ phải)"
	nav_cb.button_pressed = Voice.nav_enabled
	nav_cb.toggled.connect(func(on): Voice.set_on("nav_enabled", on))
	v.add_child(nav_cb)
	var narr_cb := CheckButton.new()
	narr_cb.text = "Giọng dẫn chuyện"
	narr_cb.button_pressed = Voice.narr_enabled
	narr_cb.toggled.connect(func(on): Voice.set_on("narr_enabled", on))
	v.add_child(narr_cb)
	var tr := UIKit.hbox(12)
	tr.add_child(_row_name("Tốc độ chữ"))
	var ts := OptionButton.new()
	for sp in Typer.SPEEDS:
		ts.add_item(sp[0])
	Typer.speed()
	ts.selected = Typer.speed_idx
	ts.item_selected.connect(func(i): Typer.set_speed(i))
	tr.add_child(ts)
	v.add_child(tr)
	v.add_child(gfx_row())
	if Gfx.desktop():
		v.add_child(UIKit.button("Thoát game (lần sau chọn Chơi tiếp)" if not free else "Thoát game", func(): get_tree().quit(), 20))
	var assist_cb := CheckButton.new()
	assist_cb.text = "Hỗ trợ giữ làn (G)"
	assist_cb.button_pressed = Game.s.get("assist", false)
	assist_cb.toggled.connect(func(on): Game.s.assist = on)
	v.add_child(assist_cb)
	if free:
		return
	v.add_child(UIKit.label(("Game tự lưu trên máy này. " if Gfx.desktop() else "Game tự lưu trên trình duyệt này. ") + "Tắt máy lúc nào cũng được, mở lại chọn Chơi tiếp. Đang chở khách dở thì đón lại khách đó từ đầu cuốc.", 15, UIKit.MUTED))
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
	var v := _scene_sheet(title)
	var told := _story_labels(v, lines)
	var nb := UIKit.button(btn, func():
		close()
		if advance:
			phase_continue.emit(), 24)
	v.add_child(nb)
	_tell(told, [nb])

func _story_labels(v: Control, lines: Array, size: int = 22) -> Array:
	var out: Array = []
	for l in lines:
		var lb := UIKit.label(str(l), size)
		v.add_child(lb)
		out.append(lb)
	return out

## Bảng kể chuyện có lựa chọn; cb nhận số thứ tự câu được chọn.
func show_choice(title: String, lines: Array, options: Array, cb: Callable, call_from: String = "") -> void:
	current = "choice"
	var v := _scene_sheet(title if call_from == "" else "", call_from != "")
	if call_from != "":
		var cf := CallFrame.new(call_from)
		root.get_child(root.get_child_count() - 1).add_child(cf)
		cf.get_parent().move_child(cf, 0)
	var told := _story_labels(v, lines)
	var after: Array = []
	var box: Container = v
	if options.size() > 3:         # nhiều việc để chọn thì xếp hai cột cho đỡ che cảnh
		box = GridContainer.new()
		(box as GridContainer).columns = 2
		v.add_child(box)
	for i in options.size():
		var idx: int = i
		var ob := UIKit.button(str(options[i]), func():
			close()
			cb.call(idx), 21)
		ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(ob)
		after.append(ob)
	_tell(told, after)

func show_ending(e: Dictionary, cb: Callable) -> void:
	current = "ending"
	var v := _scene_sheet(e.title)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size = Vector2(0, 250)
	var lv := UIKit.vbox(12)
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(lv)
	v.add_child(sc)
	var told := _story_labels(lv, e.lines, 22)
	if not e.epilogue.is_empty():
		var hd := UIKit.label("Những người bạn đã chở", 25, UIKit.GOLD, true)
		lv.add_child(hd)
		told.append(hd)
		told.append_array(_story_labels(lv, e.epilogue, 20))
	var sm := UIKit.label(e.summary, 18, UIKit.MUTED)
	lv.add_child(sm)
	told.append(sm)
	var nx := UIKit.label("Bạn đã đi tới %d trong %d kết. Lượt sau, bí mật trong phòng 204 sẽ nằm ở người khác, và có vài người khách cứ thấy bạn quen quen." % [ContentLink.seen().size(), ContentLink.ENDINGS.size()], 18, UIKit.GOLD)
	lv.add_child(nx)
	told.append(nx)
	var eb := UIKit.button("Chúc mừng năm mới. Về màn chính", func():
		close()
		cb.call(), 23)
	v.add_child(eb)
	_tell(told, [eb], sc)

func _shop_tab(can_end: bool) -> Control:
	var box := UIKit.vbox(8)
	box.name = "Mua sắm"
	var again := func(): show_phone(can_end, 3)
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
