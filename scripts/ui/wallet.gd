class_name Wallet
extends CanvasLayer
## Ví tiền luôn hiện ở góc trên trái: ngoài đường, trong phòng, lúc đi chơi. Bấm vào ví hoặc phím V để xem chi tiết.

var m: Node
var _box: PanelContainer
var _amount: Label
var _more: PanelContainer
var _list: VBoxContainer
var _delta: Label
var _shown := 0.0
var _style: StyleBoxFlat
var _flash := 0.0
var _flash_c := UIKit.GREEN

func _ready() -> void:
	layer = 24
	process_mode = Node.PROCESS_MODE_ALWAYS
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = UIKit.init_theme()
	add_child(root)
	_style = UIKit.box(Color(0.10, 0.06, 0.05, 0.9), 16, UIKit.GOLD, 2, 12)
	_box = PanelContainer.new()
	_box.position = Vector2(22, 18)
	_box.add_theme_stylebox_override("panel", _style)
	_box.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_box.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			toggle())
	root.add_child(_box)
	var h := UIKit.hbox(12)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.add_child(h)
	var ic := Control.new()
	ic.custom_minimum_size = Vector2(38, 34)
	ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ic.draw.connect(func():
		ic.draw_style_box(UIKit.box(Color("#a8552f"), 6, Color("#6d331b"), 2, 0), Rect2(0, 6, 38, 26))
		ic.draw_rect(Rect2(5, 1, 26, 7), Color("#7fb98a"))
		ic.draw_style_box(UIKit.box(Color("#c97a45"), 6, Color("#6d331b"), 2, 0), Rect2(23, 13, 16, 12))
		ic.draw_circle(Vector2(30, 19), 2.6, UIKit.GOLD))
	h.add_child(ic)
	_amount = UIKit.label("", 32, UIKit.GOLD, true)
	_amount.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(_amount)
	var k := UIKit.label("[V]", 15, UIKit.MUTED)
	k.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(k)
	_delta = UIKit.label("", 26, UIKit.GREEN, true)
	_delta.autowrap_mode = TextServer.AUTOWRAP_OFF
	_delta.add_theme_constant_override("outline_size", 8)
	_delta.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
	_delta.modulate.a = 0.0
	root.add_child(_delta)
	_more = UIKit.panel(Color(0.10, 0.06, 0.05, 0.96), 16, 16)
	_more.position = Vector2(22, 96)
	_more.custom_minimum_size.x = 430
	_more.visible = false
	root.add_child(_more)
	_list = UIKit.vbox(6)
	_more.add_child(_list)
	Game.money_changed.connect(_changed)

func _changed(v: int, _why: String) -> void:
	_flash = 1.0
	_flash_c = UIKit.GREEN if v > 0 else UIKit.RED
	_delta.text = ("+" if v > 0 else "−") + Game.fmt_money(absi(v))
	_delta.add_theme_color_override("font_color", UIKit.GREEN if v > 0 else Color("#ff8a7a"))
	_delta.position = Vector2(40 + _box.size.x, 26)
	var tw := _delta.create_tween()
	_delta.modulate.a = 1.0
	tw.tween_property(_delta, "position:x", 60 + _box.size.x, 0.35)
	tw.tween_interval(1.8)
	tw.tween_property(_delta, "modulate:a", 0.0, 0.5)
	if _more.visible:
		_fill()

func toggle() -> void:
	_more.visible = not _more.visible
	if _more.visible:
		_fill()

func _fill() -> void:
	UIKit.clear(_list)
	if not Game.s.get("free", false):
		var g := Game.goal()
		for q in g.rows:
			_row(q[0], Game.fmt_money(q[1]), UIKit.GOLD)
		if g.need > 0:
			_row("Còn thiếu" if g.miss > 0 else "Trong ví", Game.fmt_money(g.miss) if g.miss > 0 else "đã đủ", Color("#ff8a7a") if g.miss > 0 else UIKit.GREEN)
		else:
			_row("Vé, tiền nhà, quà", "xong hết", UIKit.GREEN)
		_list.add_child(HSeparator.new())
	var tx: Array = Game.s.get("tx", []).slice(-6)
	tx.reverse()
	if tx.is_empty():
		_list.add_child(UIKit.label("Chưa có khoản thu chi nào.", 17, UIKit.MUTED))
	for t in tx:
		_row("%s  %s" % [t.clock, t.why], ("+" if t.v > 0 else "−") + Game.fmt_money(absi(int(t.v))), UIKit.GREEN if t.v > 0 else Color("#ff8a7a"))
	_more.reset_size.call_deferred()

func _row(a: String, b: String, c: Color) -> void:
	var h := UIKit.hbox(10)
	var l := UIKit.label(a, 17)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	l.clip_text = true
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	var r := UIKit.label(b, 18, c, true)
	r.autowrap_mode = TextServer.AUTOWRAP_OFF
	h.add_child(r)
	_list.add_child(h)

func _process(delta: float) -> void:
	visible = m.playing and not m.screens.current in ["title", "intro", "ending"]
	if not visible:
		_more.visible = false
		_shown = Game.s.get("money", 0)
		return
	var want: float = Game.s.money
	_shown = want if absf(want - _shown) < 500.0 else lerpf(_shown, want, minf(1.0, delta * 7.0))
	_amount.text = Game.fmt_money(int(want if _shown == want else roundf(_shown / 1000.0) * 1000.0))
	_amount.add_theme_color_override("font_color", UIKit.GOLD if want >= 0 else UIKit.RED)
	_flash = maxf(0.0, _flash - delta * 0.7)
	_style.bg_color = Color(0.10, 0.06, 0.05, 0.9).lerp(_flash_c.darkened(0.45), _flash)
	_box.reset_size()
	if _more.visible:
		_more.reset_size()

func _unhandled_input(e: InputEvent) -> void:
	if visible and e is InputEventKey and e.pressed and not e.echo and e.physical_keycode == KEY_V:
		toggle()
		get_viewport().set_input_as_handled()
