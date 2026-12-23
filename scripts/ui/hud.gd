class_name HUD
extends CanvasLayer
## Màn hình khi lái xe.

signal choice_made(index: int)
signal chat_submitted(text: String)
signal chat_cancelled

var map: CityMap
var bike: Bike
var gps: GPS
var traffic: Traffic

var root: Control
var minimap: Minimap
var info_day: Label
var info_clock: Label
var info_stars: Label
var energy_bar: ProgressBar
var energy_word: Label
var turn_panel: PanelContainer
var turn_arrow: Label
var turn_text: Label
var speed_label: Label
var unit_: Label
var sub_panel: PanelContainer
var sub_name: Label
var sub_text: RichTextLabel
var sub_pin_hint: Label
var choices_box: VBoxContainer
var choices_panel: PanelContainer
var choice_timer: ProgressBar
var choice_hint: Label
var waypoint: Waypoint
var way_label: Label
var chat_panel: PanelContainer
var chat_edit: LineEdit
var chat_sugg: HBoxContainer
var chat_lock_label: Label
var mirror: MirrorFace
var toast_box: VBoxContainer
var hints: Label
var status_label: Label
var debug_label: Label

var _choices: Array = []
var _choice_sel := 0
var _choice_time := 0.0
var _choice_total := 0.0
var _choice_active := false
var _typer: Typer
var _bubble: PanelContainer
var _bubble_label: Label
var _bubble_pos := Vector3.ZERO
var _bubble_t := 0.0
signal skip_line                      # Space khi câu đã hiện hết: sang câu tiếp
var _sub_hide_t := 0.0
var last_line := {"text": "", "who": "", "tags": []}

func _ready() -> void:
	layer = 5
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UIKit.init_theme()
	add_child(root)
	_build_info()
	_build_minimap()
	_build_turn()
	_build_speed()
	_build_subtitles()
	_build_choices()
	_build_chat()
	_build_mirror()
	_build_toasts()
	hints = UIKit.label("P điện thoại · V ví tiền · H còi · M bản đồ · J sổ tay · T trò chuyện · N ghi câu vừa nghe · G hỗ trợ lái · R dựng lại xe khi kẹt · Esc tạm dừng", 15, Color(1, 1, 1, 0.55))
	hints.position = Vector2(24, 0)
	hints.anchor_top = 1.0
	hints.anchor_bottom = 1.0
	hints.offset_top = -36
	hints.offset_left = 24
	hints.offset_right = 1300
	root.add_child(hints)
	way_label = UIKit.label("", 24, Color.WHITE, true)
	way_label.add_theme_constant_override("outline_size", 8)
	way_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	way_label.visible = false
	root.add_child(way_label)
	debug_label = UIKit.label("", 14, Color(0.7, 1, 0.7))
	debug_label.position = Vector2(24, 330)
	debug_label.visible = false
	root.add_child(debug_label)
	Game.toast.connect(toast)
	_hint_b = UIKit.button("", func(): hint_pressed.emit(), 22)
	_hint_b.focus_mode = Control.FOCUS_NONE
	_hint_b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_b.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_b.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_hint_b.offset_top = -190
	_hint_b.offset_bottom = -134
	_hint_b.add_theme_stylebox_override("normal", UIKit.box(Color(0.08, 0.05, 0.06, 0.85), 26, UIKit.GOLD, 2, 22))
	_hint_b.visible = false
	root.add_child(_hint_b)

# ------------------------------------------------------------------ dựng
func _build_info() -> void:
	var p := UIKit.panel(Color(0.08, 0.05, 0.06, 0.72), 14, 14)
	p.position = Vector2(22, 92)
	root.add_child(p)
	var v := UIKit.vbox(2)
	p.add_child(v)
	info_day = UIKit.label("", 17, UIKit.MUTED)
	info_day.custom_minimum_size = Vector2(250, 0)
	info_day.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_clock = UIKit.label("", 34, UIKit.INK, true)
	info_stars = UIKit.label("", 17, UIKit.INK)
	v.add_child(info_day)
	v.add_child(info_clock)
	v.add_child(info_stars)
	var eh := UIKit.hbox(6)
	var sl := UIKit.label("Sức", 15, UIKit.MUTED)
	sl.autowrap_mode = TextServer.AUTOWRAP_OFF
	eh.add_child(sl)
	energy_bar = ProgressBar.new()
	energy_bar.custom_minimum_size = Vector2(150, 10)
	energy_bar.show_percentage = false
	energy_bar.add_theme_stylebox_override("background", UIKit.box(Color(1, 1, 1, 0.12), 5, Color(0, 0, 0, 0), 0, 0))
	energy_bar.add_theme_stylebox_override("fill", UIKit.box(UIKit.GREEN, 5, Color(0, 0, 0, 0), 0, 0))
	energy_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	eh.add_child(energy_bar)
	energy_word = UIKit.label("", 15, UIKit.MUTED)
	energy_word.autowrap_mode = TextServer.AUTOWRAP_OFF
	eh.add_child(energy_word)
	v.add_child(eh)
	status_label = UIKit.label("", 14, UIKit.MUTED)
	status_label.custom_minimum_size = Vector2(250, 0)
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(status_label)

func _build_minimap() -> void:
	minimap = Minimap.new()
	minimap.anchor_left = 1.0
	minimap.anchor_right = 1.0
	minimap.offset_left = -300
	minimap.offset_right = -24
	minimap.offset_top = 24
	minimap.offset_bottom = 300
	root.add_child(minimap)

func _build_turn() -> void:
	turn_panel = UIKit.panel(Color(0.05, 0.25, 0.3, 0.85), 14, 14)
	turn_panel.anchor_left = 1.0
	turn_panel.anchor_right = 1.0
	turn_panel.offset_left = -640
	turn_panel.offset_right = -320
	turn_panel.offset_top = 24
	root.add_child(turn_panel)
	var h := UIKit.hbox(12)
	turn_panel.add_child(h)
	turn_arrow = UIKit.label("↑", 44, Color.WHITE, true)
	turn_arrow.autowrap_mode = TextServer.AUTOWRAP_OFF
	turn_arrow.custom_minimum_size = Vector2(44, 0)
	h.add_child(turn_arrow)
	turn_text = UIKit.label("", 18, Color.WHITE)
	turn_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	turn_text.custom_minimum_size = Vector2(220, 0)
	h.add_child(turn_text)
	turn_panel.visible = false

func _build_speed() -> void:
	speed_label = UIKit.label("0", 54, UIKit.INK, true)
	speed_label.anchor_left = 1.0
	speed_label.anchor_right = 1.0
	speed_label.anchor_top = 1.0
	speed_label.anchor_bottom = 1.0
	speed_label.offset_left = -320
	speed_label.offset_right = -30
	speed_label.offset_top = -110
	speed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(speed_label)
	var unit := UIKit.label("km/h", 16, UIKit.MUTED)
	unit_ = unit
	unit.anchor_left = 1.0
	unit.anchor_right = 1.0
	unit.anchor_top = 1.0
	unit.anchor_bottom = 1.0
	unit.offset_left = -200
	unit.offset_right = -32
	unit.offset_top = -48
	unit.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	root.add_child(unit)

func _build_subtitles() -> void:
	sub_panel = UIKit.panel(Color(0.06, 0.04, 0.05, 0.82), 16, 18)
	sub_panel.anchor_left = 0.5
	sub_panel.anchor_right = 0.5
	sub_panel.anchor_top = 1.0
	sub_panel.anchor_bottom = 1.0
	sub_panel.offset_left = -520
	sub_panel.offset_right = 520
	sub_panel.offset_top = -170
	sub_panel.offset_bottom = -60
	sub_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	root.add_child(sub_panel)
	var v := UIKit.vbox(4)
	sub_panel.add_child(v)
	var h := UIKit.hbox()
	sub_name = UIKit.label("", 18, UIKit.GOLD, true)
	sub_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(sub_name)
	sub_pin_hint = UIKit.label("Space: hiện nhanh  ·  N: ghi vào sổ tay", 14, Color(1, 1, 1, 0.4))
	sub_pin_hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(sub_pin_hint)
	v.add_child(h)
	sub_text = RichTextLabel.new()
	sub_text.fit_content = true
	sub_text.bbcode_enabled = false
	sub_text.add_theme_font_size_override("normal_font_size", 25)
	sub_text.scroll_active = false
	sub_text.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING   # chữ không nhảy dòng khi đang hiện
	sub_text.custom_minimum_size = Vector2(1000, 0)
	v.add_child(sub_text)
	sub_panel.visible = false

func _build_choices() -> void:
	choices_panel = UIKit.panel(Color(0.08, 0.05, 0.06, 0.88), 14, 14)
	choices_panel.anchor_left = 1.0
	choices_panel.anchor_right = 1.0
	choices_panel.anchor_top = 0.5
	choices_panel.anchor_bottom = 0.5
	choices_panel.offset_left = -520
	choices_panel.offset_right = -24
	choices_panel.offset_top = -60
	choices_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(choices_panel)
	var v := UIKit.vbox(8)
	choices_panel.add_child(v)
	choice_hint = UIKit.label("Trả lời: phím 1 2 3, hoặc bấm chuột", 14, UIKit.MUTED)
	v.add_child(choice_hint)
	choices_box = UIKit.vbox(6)
	v.add_child(choices_box)
	choice_timer = ProgressBar.new()
	choice_timer.show_percentage = false
	choice_timer.custom_minimum_size = Vector2(0, 6)
	choice_timer.add_theme_stylebox_override("background", UIKit.box(Color(1, 1, 1, 0.1), 3, Color(0, 0, 0, 0), 0, 0))
	choice_timer.add_theme_stylebox_override("fill", UIKit.box(UIKit.GOLD, 3, Color(0, 0, 0, 0), 0, 0))
	v.add_child(choice_timer)
	v.add_child(UIKit.label("Hết giờ là im lặng. Im lặng cũng là một câu trả lời.", 13, Color(1, 1, 1, 0.4)))
	choices_panel.visible = false

func _build_chat() -> void:
	chat_panel = UIKit.panel(Color(0.06, 0.04, 0.05, 0.92), 16, 16)
	chat_panel.anchor_left = 0.5
	chat_panel.anchor_right = 0.5
	chat_panel.anchor_top = 1.0
	chat_panel.anchor_bottom = 1.0
	chat_panel.offset_left = -520
	chat_panel.offset_right = 520
	chat_panel.offset_top = -380
	chat_panel.offset_bottom = -230
	chat_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(chat_panel)
	var v := UIKit.vbox(8)
	chat_panel.add_child(v)
	v.add_child(UIKit.label("Nói với khách (Enter gửi, Esc thôi). Xe đang tự giữ làn và chạy chậm.", 14, UIKit.MUTED))
	chat_edit = LineEdit.new()
	chat_edit.placeholder_text = "Gõ câu của bạn…"
	chat_edit.max_length = 160
	chat_edit.add_theme_font_size_override("font_size", 22)
	chat_edit.custom_minimum_size = Vector2(0, 48)
	chat_edit.text_submitted.connect(func(t):
		if t.strip_edges() != "":
			chat_submitted.emit(t.strip_edges()))
	v.add_child(chat_edit)
	chat_sugg = UIKit.hbox(8)
	v.add_child(chat_sugg)
	chat_panel.visible = false
	chat_lock_label = UIKit.label("", 16, Color(1, 0.8, 0.6))
	chat_lock_label.anchor_left = 0.5
	chat_lock_label.anchor_right = 0.5
	chat_lock_label.anchor_top = 1.0
	chat_lock_label.anchor_bottom = 1.0
	chat_lock_label.offset_left = -300
	chat_lock_label.offset_right = 300
	chat_lock_label.offset_top = -250
	chat_lock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(chat_lock_label)

func _build_mirror() -> void:
	mirror = MirrorFace.new()
	mirror.anchor_left = 0.5
	mirror.anchor_right = 0.5
	mirror.offset_left = -110
	mirror.offset_right = 110
	mirror.offset_top = 18
	mirror.offset_bottom = 118
	mirror.visible = false
	root.add_child(mirror)

func _build_toasts() -> void:
	toast_box = UIKit.vbox(6)
	toast_box.anchor_left = 0.5
	toast_box.anchor_right = 0.5
	toast_box.offset_left = -330
	toast_box.offset_right = 330
	toast_box.offset_top = 140
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(toast_box)

# ------------------------------------------------------------------ cập nhật
func _process(delta: float) -> void:
	if bike == null:
		return
	var s := Game.s
	info_day.text = "Tự do · Ngày %d · %s" % [s.get("free_day", 1), s.get("free_part", Game.phase_name())] if Game.s.get("free", false) else "%s · %s · %s" % [Game.weekday(), Game.day_label(), Game.phase_name()]
	info_clock.text = Game.clock_text()
	info_stars.text = "★ %.2f · %d cuốc" % [Game.stars(), s.rides]
	energy_bar.value = s.energy
	(energy_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Game.energy_color()
	energy_word.text = Game.energy_word()
	speed_label.text = ("lùi  " if bike.reversing else "") + str(int(abs(bike.kmh())))
	speed_label.modulate = Color("#ff6a5a") if bike.kmh() > 50.0 else Color.WHITE
	_update_bubble(delta)
	# chỉ dẫn rẽ
	if gps and gps.active and gps.next_turn_text != "":
		turn_panel.visible = true
		turn_arrow.text = "↓" if gps.next_turn_dir == 2 else "↱" if gps.next_turn_dir > 0 else ("↰" if gps.next_turn_dir < 0 else "↑")
		turn_text.text = gps.next_turn_text if gps.next_turn_dir == 2 else "%s\n%s" % [_dist_text(gps.next_turn_dist), gps.next_turn_text]
	else:
		turn_panel.visible = false
	_update_way()
	# phụ đề chạy chữ
	if sub_panel.visible:
		if _typer:
			# nhịp chữ theo giờ thật, không chậm lại khi quay chậm
			sub_text.visible_characters = _typer.step(delta / max(0.05, Engine.time_scale))
		if _sub_hide_t > 0.0:
			_sub_hide_t -= delta
			if _sub_hide_t <= 0.0:
				sub_panel.visible = false
	# câu trả lời nhanh
	if _choice_active:
		var hd := delta / maxf(0.05, Engine.time_scale)
		if choice_hold and _held < 10.0:
			_held += hd
			hd = 0.0
		_choice_time -= hd
		choice_timer.value = 100.0 * _choice_time / _choice_total
		if _choice_time <= 0.0:
			_pick(-1)

signal hint_pressed
var choice_hold := false
var _held := 0.0
var _hint_b: Button

func hint(text: String) -> void:
	## Lời nhắc bấm phím ở giữa dưới màn hình, bấm chuột cũng được. Rỗng là cất đi.
	_hint_b.text = text
	_hint_b.visible = text != ""

func bubble(text: String, pos: Vector3) -> void:
	## Bong bóng lời của người đi đường, bám theo chỗ người đó đứng.
	if _bubble == null:
		_bubble = UIKit.panel(Color(0.98, 0.95, 0.88, 0.94), 14, 10)
		_bubble_label = UIKit.label("", 19, Color("#2a1a16"), true)
		_bubble.add_child(_bubble_label)
		root.add_child(_bubble)
	_bubble_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	_bubble_label.text = text
	_bubble.size = Vector2.ZERO
	_bubble_pos = pos + Vector3.UP * 2.2
	_bubble_t = 2.2 + text.length() * 0.045

func _update_bubble(delta: float) -> void:
	if _bubble == null:
		return
	_bubble_t -= delta
	_bubble.visible = _bubble_t > 0.0
	if not _bubble.visible:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var vs := root.size
	var w := _bubble.get_minimum_size()
	var sp := cam.unproject_position(_bubble_pos) * (vs / Vector2(get_viewport().get_visible_rect().size))
	if cam.is_position_behind(_bubble_pos):
		sp = Vector2(vs.x * 0.5, vs.y * 0.62)      # người nói đã ở sau lưng
	_bubble.position = Vector2(clamp(sp.x - w.x * 0.5, 30.0, vs.x - w.x - 30.0), clamp(sp.y - w.y, 210.0, vs.y - 320.0))
	_bubble.modulate.a = clamp(_bubble_t * 3.0, 0.0, 1.0)

func _update_way() -> void:
	## Mũi tên ở mép màn hình chỉ về phía khách / điểm đến khi chỗ đó nằm ngoài khung nhìn.
	way_label.visible = false
	if waypoint == null or not waypoint.visible:
		return
	var d := bike.position.distance_to(waypoint.position)
	if d < 5.0:
		return
	way_label.modulate = UIKit.TEAL if waypoint.kind == "drop" else UIKit.GOLD
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var p := waypoint.position + Vector3.UP * 2.7
	var vs := root.size
	var sp := cam.unproject_position(p) * (vs / Vector2(get_viewport().get_visible_rect().size))
	var behind := cam.is_position_behind(p)
	if not behind and sp.x > 60.0 and sp.x < vs.x - 60.0:
		way_label.text = "%s · %s" % [waypoint.title, _dist_text(d)]
		way_label.size = Vector2.ZERO
		way_label.position = Vector2(clamp(sp.x - way_label.get_minimum_size().x * 0.5, 20.0, vs.x - 340.0), clamp(sp.y - 44.0, 150.0, vs.y - 330.0))
		way_label.visible = true
		return
	if d > 140.0:
		return
	var rel := cam.global_transform.basis.inverse() * (p - cam.global_position)
	var right := rel.x > 0.0
	var what := "Khách" if waypoint.kind == "pickup" else "Điểm dừng"
	way_label.text = ("%s %s →" if right else "← %s %s") % [what, _dist_text(d)]
	way_label.visible = true
	way_label.position = Vector2(vs.x - 330.0 if right else 40.0, vs.y * 0.42)

func _dist_text(d: float) -> String:
	if d >= 1000.0:
		return "%.1f km" % (d / 1000.0)
	return "%d m" % int(round(d / 10.0) * 10)

func _unhandled_input(event: InputEvent) -> void:
	if _choice_active and not chat_panel.visible:
		for k in _choices.size():
			if k < 4 and event.is_action_pressed("pick_%d" % (k + 1)):
				_pick(k)
				return
		if Inputs.arrows_mode and event is InputEventKey and not event.is_action_pressed("reply_ok"):
			return    # mũi tên đang dùng để lái
		if event.is_action_pressed("reply_prev"):
			_choice_sel = (_choice_sel - 1 + _choices.size()) % _choices.size()
			_highlight()
		elif event.is_action_pressed("reply_next"):
			_choice_sel = (_choice_sel + 1) % _choices.size()
			_highlight()
		elif event.is_action_pressed("reply_ok"):
			_pick(_choice_sel)
		elif event.is_action_pressed("reply_1"):
			_pick(0)
		elif event.is_action_pressed("reply_3") and _choices.size() >= 2:
			_pick(_choices.size() - 1)
	elif sub_panel.visible and not chat_panel.visible and event.is_action_pressed("reply_ok"):
		if _typer and not _typer.done():
			_typer.finish()
		else:
			skip_line.emit()

# ------------------------------------------------------------------ phụ đề
func say(who: String, text: String, tags: Array = [], hold: float = 0.0, clip_len: float = 0.0) -> void:
	sub_panel.visible = true
	sub_text.remove_theme_font_size_override("font_size")
	sub_text.modulate = Color.WHITE
	sub_name.text = who
	sub_text.text = text
	_typer = Typer.new(text, clip_len)
	sub_text.visible_characters = _typer.step(0.0)
	_sub_hide_t = maxf(hold if hold > 0.0 else 4.0 + text.length() * 0.055, _typer.duration + 3.0)
	last_line = {"text": text, "who": who, "tags": tags}
	if "--log" in OS.get_cmdline_user_args():
		print("[say] %s: %s" % [who, text])

func narrate(text: String, tags: Array = []) -> void:
	Voice.stop()
	say("", text, tags, 3.5 + text.length() * 0.05, Voice.narrate(text))
	sub_name.text = "…"

func note(text: String, tags: Array = []) -> void:
	## Lời tả trong lúc chạy xe: chữ nhỏ, mờ hơn, hiện ngay, không đọc.
	Voice.stop()
	say("", text, tags, 2.6 + text.length() * 0.045)
	_typer = null
	sub_text.visible_characters = -1
	sub_text.add_theme_font_size_override("font_size", 19)
	sub_text.modulate = Color(1, 0.94, 0.84, 0.82)

func typing_time() -> float:
	## Thời gian để câu hiện hết và người chơi kịp đọc nốt vài chữ cuối.
	return _typer.duration + 0.9 if _typer else 0.0

func hide_sub() -> void:
	sub_panel.visible = false

# ------------------------------------------------------------------ lựa chọn
func show_choices(options: Array, timeout: float) -> void:
	UIKit.clear(choices_box)
	_choices = options
	_choice_sel = 0
	for i in options.size():
		var idx := i
		var b := UIKit.button("%d. %s" % [i + 1, options[i]], func(): _pick(idx), 19)
		b.focus_mode = Control.FOCUS_NONE
		choices_box.add_child(b)
	_choice_total = timeout
	_choice_time = timeout
	_choice_active = true
	_held = 0.0
	Inputs.choice_open = true
	choice_hint.text = "Trả lời: phím 1 2 3, hoặc bấm chuột" if Inputs.arrows_mode else "Trả lời: phím 1 2 3, hoặc ↑ ↓ rồi Space, hoặc bấm chuột"
	choices_panel.visible = true
	if "--log" in OS.get_cmdline_user_args():
		print("[choices] ", options)
	_highlight()

func _highlight() -> void:
	for i in choices_box.get_child_count():
		var b: Button = choices_box.get_child(i)
		b.add_theme_stylebox_override("normal", UIKit.box(Color(0.82, 0.13, 0.16, 0.6) if i == _choice_sel else Color(1, 1, 1, 0.08), 10, UIKit.GOLD if i == _choice_sel else Color(1, 1, 1, 0.14)))

func _pick(i: int) -> void:
	if not _choice_active:
		return
	_choice_active = false
	Inputs.choice_open = false
	choices_panel.visible = false
	choice_made.emit(i)

func cancel_choices() -> void:
	_choice_active = false
	Inputs.choice_open = false
	choices_panel.visible = false

func choices_open() -> bool:
	return _choice_active

# ------------------------------------------------------------------ chat
func open_chat(suggestions: Array) -> void:
	chat_panel.visible = true
	Inputs.typing = true
	chat_edit.text = ""
	chat_edit.grab_focus()
	UIKit.clear(chat_sugg)
	for sgt in suggestions:
		var t: String = sgt
		var b := UIKit.button(t, func(): chat_submitted.emit(t), 16)
		b.custom_minimum_size = Vector2(0, 40)
		b.focus_mode = Control.FOCUS_NONE
		chat_sugg.add_child(b)

func close_chat() -> void:
	chat_panel.visible = false
	Inputs.typing = false
	chat_edit.release_focus()

func chat_open() -> bool:
	return chat_panel.visible

func flash_lock(text: String) -> void:
	chat_lock_label.text = text
	var tw := create_tween()
	chat_lock_label.modulate.a = 1.0
	tw.tween_interval(2.0)
	tw.tween_property(chat_lock_label, "modulate:a", 0.0, 0.6)

# ------------------------------------------------------------------ thông báo
func toast(text: String, col: Color = UIKit.INK) -> void:
	var p := UIKit.panel(Color(0.08, 0.05, 0.06, 0.85), 12, 12)
	var l := UIKit.label(text, 19, col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	toast_box.add_child(p)
	var tw := create_tween()
	tw.tween_interval(3.2)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)
	while toast_box.get_child_count() > 4:
		toast_box.get_child(0).queue_free()
		break
