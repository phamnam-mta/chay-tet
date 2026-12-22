class_name UIKit
extends RefCounted
## Công cụ dựng giao diện bằng code với một phong cách chung.

const BG := Color(0.09, 0.06, 0.07, 0.86)
const BG_SOLID := Color("#1a1214")
const PANEL := Color(0.14, 0.09, 0.1, 0.92)
const INK := Color("#fbf3e4")
const MUTED := Color("#c9b9a6")
const RED := Color("#d1202a")
const GOLD := Color("#f2b41c")
const TEAL := Color("#38c6d9")
const GREEN := Color("#5fd17a")

static var font_regular: Font
static var font_semi: Font
static var font_bold: Font
static var theme: Theme

static func init_theme() -> Theme:
	if theme:
		return theme
	font_regular = load("res://assets/fonts/BeVietnamPro-Regular.ttf")
	font_semi = load("res://assets/fonts/BeVietnamPro-SemiBold.ttf")
	font_bold = load("res://assets/fonts/BeVietnamPro-Bold.ttf")
	var sym: Font = load("res://assets/fonts/DejaVuSymbols.ttf")
	for f in [font_regular, font_semi, font_bold]:
		if f is FontFile and not (sym in f.fallbacks):
			var fb: Array[Font] = f.fallbacks.duplicate()
			fb.append(sym)
			f.fallbacks = fb
	theme = Theme.new()
	theme.default_font = font_regular
	theme.default_font_size = 22
	theme.set_color("font_color", "Label", INK)
	theme.set_color("font_color", "Button", INK)
	theme.set_color("font_hover_color", "Button", Color.WHITE)
	theme.set_color("font_focus_color", "Button", Color.WHITE)
	theme.set_color("font_pressed_color", "Button", Color.WHITE)
	theme.set_color("font_hover_pressed_color", "Button", Color.WHITE)
	theme.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.35))
	theme.set_stylebox("normal", "Button", box(Color(1, 1, 1, 0.08), 10, Color(1, 1, 1, 0.14)))
	theme.set_stylebox("hover", "Button", box(Color(0.82, 0.13, 0.16, 0.55), 10, GOLD))
	theme.set_stylebox("pressed", "Button", box(Color(0.82, 0.13, 0.16, 0.8), 10, GOLD))
	theme.set_stylebox("focus", "Button", box(Color(0.82, 0.13, 0.16, 0.45), 10, GOLD, 3))
	theme.set_stylebox("disabled", "Button", box(Color(1, 1, 1, 0.04), 10))
	theme.set_stylebox("hover_pressed", "Button", box(Color(0.82, 0.13, 0.16, 0.9), 10, GOLD))
	# hàng bật tắt: chỉ cái gạt đổi màu, nền giữ nguyên cho đỡ rối
	for st in ["normal", "pressed"]:
		theme.set_stylebox(st, "CheckButton", box(Color(1, 1, 1, 0.06), 10, Color(1, 1, 1, 0.12)))
	for st in ["hover", "hover_pressed"]:
		theme.set_stylebox(st, "CheckButton", box(Color(1, 1, 1, 0.12), 10, Color(1, 1, 1, 0.3)))
	theme.set_stylebox("normal", "LineEdit", box(Color(1, 1, 1, 0.1), 10, Color(1, 1, 1, 0.3)))
	theme.set_stylebox("focus", "LineEdit", box(Color(1, 1, 1, 0.14), 10, GOLD, 2))
	theme.set_color("font_color", "LineEdit", INK)
	theme.set_color("font_placeholder_color", "LineEdit", Color(1, 1, 1, 0.4))
	theme.set_color("caret_color", "LineEdit", GOLD)
	theme.set_stylebox("panel", "PanelContainer", box(PANEL, 14))
	theme.set_constant("separation", "VBoxContainer", 10)
	theme.set_constant("separation", "HBoxContainer", 10)
	theme.set_stylebox("scroll", "VScrollBar", box(Color(1, 1, 1, 0.05), 4))
	theme.set_stylebox("grabber", "VScrollBar", box(Color(1, 1, 1, 0.3), 4))
	theme.set_color("default_color", "RichTextLabel", INK)
	theme.set_font("bold_font", "RichTextLabel", font_bold)
	return theme

static func box(c: Color, r: int = 12, border: Color = Color(0, 0, 0, 0), bw: int = 2, pad: int = 14) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(r)
	if border.a > 0.0:
		s.border_color = border
		s.set_border_width_all(bw)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad * 0.7
	s.content_margin_bottom = pad * 0.7
	s.anti_aliasing = true
	return s

## Thang cỡ chữ dùng chung: chú thích 17, phụ 19, thường 22, nổi 26, tựa 34. Cỡ lẻ nào cũng về một trong các bậc này.
static func step(size: int) -> int:
	if size <= 16: return 17
	if size <= 19: return 19
	if size <= 23: return 22
	return 26 if size <= 28 else size

static func label(text: String, size: int = 22, col: Color = INK, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", step(size))
	l.add_theme_color_override("font_color", col)
	if bold:
		l.add_theme_font_override("font", font_bold)
	# nhãn ngắn không tự xuống dòng (trong hàng ngang, xuống dòng làm chữ dựng đứng)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if text.length() > 28 else TextServer.AUTOWRAP_OFF
	return l

static func button(text: String, cb: Callable, size: int = 22) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", step(size))
	b.custom_minimum_size = Vector2(0, 52)
	b.pressed.connect(func():
		Sfx.play("tick", -12.0)
		cb.call())
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if text.length() > 40:
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return b

static func primary(text: String, cb: Callable) -> Button:
	## Nút chính của một màn: đỏ, chữ đậm, ở giữa.
	var b := button(text, cb, 26)
	b.add_theme_font_override("font", font_semi)
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size.y = 64
	for st in [["normal", 0.82, Color(1, 1, 1, 0.0)], ["hover", 1.0, GOLD], ["focus", 1.0, GOLD], ["pressed", 0.7, GOLD]]:
		b.add_theme_stylebox_override(st[0], box(Color(RED, st[1]), 12, st[2]))
	return b

static func menu(text: String, sub: String, cb: Callable) -> Button:
	## Mục lớn ở màn tựa: tên việc và một dòng nói thêm.
	var b := button("", cb)
	b.custom_minimum_size.y = 78
	var v := vbox(0)
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 22
	v.offset_right = -22
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var t := label(text, 26)
	t.add_theme_font_override("font", font_semi)
	v.add_child(t)
	if sub != "":
		var s := label(sub, 19, MUTED)
		s.autowrap_mode = TextServer.AUTOWRAP_OFF
		s.clip_text = true
		v.add_child(s)
	return b

static func chip(text: String, cb: Callable) -> Button:
	## Ô chọn nhỏ, chữ ở giữa.
	var b := button(text, cb, 19)
	b.toggle_mode = true
	b.alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size.y = 46
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return b

static func panel(c: Color = PANEL, r: int = 14, pad: int = 18) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(c, r, Color(0, 0, 0, 0), 2, pad))
	return p

static func vbox(sep: int = 10) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v

static func hbox(sep: int = 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h

static func fullscreen(c: Color = BG) -> Control:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var bg := ColorRect.new()
	bg.color = c
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(bg)
	return root

static func center(child: Control, width: float = 900.0) -> CenterContainer:
	var cc := CenterContainer.new()
	cc.set_anchors_preset(Control.PRESET_FULL_RECT)
	child.custom_minimum_size.x = width
	cc.add_child(child)
	return cc

static func clear(n: Node) -> void:
	for c in n.get_children():
		c.queue_free()
