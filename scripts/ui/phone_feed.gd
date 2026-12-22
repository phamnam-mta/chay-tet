class_name PhoneFeed
extends CanvasLayer
## Điện thoại gắn trên xe: tin nhắn, tiền ra vào ví, cuốc mới tới lúc nào thì trồi lên và rung lúc đó.

const W := 336.0
const H := 470.0
const COLORS := {"tin": Color("#2f9e5b"), "vi": Color("#1f7ac2"), "cuoc": Color("#e8711a")}
const LETTER := {"tin": "✉", "vi": "₫", "cuoc": "X"}

var _root: Control
var _body: PanelContainer
var _cards: VBoxContainer
var _clock: Label
var _queue: Array = []
var _gap := 0.0
var _hold := 0.0
var _shake := 0.0
var _y := 40.0           # độ trồi lên hiện tại
var shown := 0           # đếm thông báo, cho bài kiểm tra

func _ready() -> void:
	layer = 25
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UIKit.init_theme()
	add_child(_root)
	_body = PanelContainer.new()
	var st := UIKit.box(Color("#1c2230"), 40, Color("#08090c"), 9, 18)
	st.shadow_color = Color(0, 0, 0, 0.45)
	st.shadow_size = 14
	_body.add_theme_stylebox_override("panel", st)
	_body.custom_minimum_size = Vector2(W, H)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.anchor_top = 1.0
	_body.anchor_bottom = 1.0
	_root.add_child(_body)
	var v := UIKit.vbox(6)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body.add_child(v)
	_clock = UIKit.label("06:30", 26, Color.WHITE, true)
	_clock.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_clock)
	_cards = UIKit.vbox(7)
	_cards.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_cards)
	Game.message_in.connect(func(x): push("tin", x.from, x.text))
	Game.money_changed.connect(func(v2, why): push("vi", ("+" if v2 > 0 else "−") + Game.fmt_money(absi(v2)), "%s. Số dư ví: %s" % [why, Game.fmt_money(Game.s.money)]))
	_body.visible = false

func push(kind: String, title: String, text: String) -> void:
	_queue.append([kind, title, text])

func clear() -> void:
	_queue.clear()
	_hold = 0.0

func _card(kind: String, title: String, text: String) -> void:
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UIKit.box(Color(0.97, 0.96, 0.94, 0.95), 16, Color(0, 0, 0, 0), 0, 10))
	var h := UIKit.hbox(9)
	p.add_child(h)
	var ic := PanelContainer.new()
	ic.add_theme_stylebox_override("panel", UIKit.box(COLORS[kind], 10, Color(0, 0, 0, 0), 0, 0))
	ic.custom_minimum_size = Vector2(36, 36)
	ic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var il := UIKit.label(LETTER[kind], 20, Color.WHITE, true)
	il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	il.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ic.add_child(il)
	h.add_child(ic)
	var v := UIKit.vbox(0)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var col := Color("#1d1a1a")
	if kind == "vi":
		col = Color("#1a7f43") if title.begins_with("+") else Color("#b3261e")
	var tl := UIKit.label(title, 17, col, true)
	tl.autowrap_mode = TextServer.AUTOWRAP_OFF
	tl.clip_text = true
	v.add_child(tl)
	var b := UIKit.label(text, 15, Color("#3b3535"))
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.max_lines_visible = 3
	b.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	v.add_child(b)
	_cards.add_child(p)
	_cards.move_child(p, 0)
	p.modulate.a = 0.0
	create_tween().tween_property(p, "modulate:a", 1.0, 0.25)
	while _cards.get_child_count() > 3:
		var old := _cards.get_child(_cards.get_child_count() - 1)
		_cards.remove_child(old)
		old.queue_free()

func _process(delta: float) -> void:
	delta /= maxf(0.05, Engine.time_scale)
	_gap -= delta
	_hold -= delta
	_shake = maxf(0.0, _shake - delta)
	if _gap <= 0.0 and not _queue.is_empty():
		var q: Array = _queue.pop_front()
		if _hold <= -0.5:
			UIKit.clear(_cards)
		_card(q[0], q[1], q[2])
		shown += 1
		_gap = 1.3
		_hold = 5.5
		_shake = 0.45
		_clock.text = Game.clock_text()
		Sfx.play("buzz", -9.0)
		Sfx.play("coin" if q[0] == "vi" and q[1].begins_with("+") else "msg", -11.0)
	var up := clampf(_cards.get_combined_minimum_size().y + 84.0, 180.0, H - 26.0) if _hold > 0.0 else -40.0
	_y = lerpf(_y, up, 1.0 - exp(-delta * 7.0))
	_body.visible = _y > -20.0
	var sh := sin(Time.get_ticks_msec() * 0.09) * 5.0 if _shake > 0.0 else 0.0
	_body.offset_left = 26.0 + sh
	_body.offset_right = 26.0 + W + sh
	_body.offset_top = -_y
	_body.offset_bottom = -_y + H
