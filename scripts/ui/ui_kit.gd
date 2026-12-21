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
static var font_bold: Font
static var theme: Theme

static func init_theme() -> Theme:
	if theme:
		return theme
	font_regular = load("res://assets/fonts/BeVietnamPro-Regular.ttf")
	font_bold = load("res://assets/fonts/BeVietnamPro-Bold.ttf")
	var sym: Font = load("res://assets/fonts/DejaVuSymbols.ttf")
	for f in [font_regular, font_bold]:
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
	theme.set_color("font_pressed_color", "Button", GOLD)
	theme.set_color("font_disabled_color", "Button", Color(1, 1, 1, 0.35))
	theme.set_stylebox("normal", "Button", box(Color(1, 1, 1, 0.08), 10, Color(1, 1, 1, 0.14)))
	theme.set_stylebox("hover", "Button", box(Color(0.82, 0.13, 0.16, 0.55), 10, GOLD))
	theme.set_stylebox("pressed", "Button", box(Color(0.82, 0.13, 0.16, 0.8), 10, GOLD))
	theme.set_stylebox("focus", "Button", box(Color(0.82, 0.13, 0.16, 0.45), 10, GOLD, 3))
	theme.set_stylebox("disabled", "Button", box(Color(1, 1, 1, 0.04), 10))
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

static func label(text: String, size: int = 22, col: Color = INK, bold: bool = false) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", col)
	if bold:
		l.add_theme_font_override("font", font_bold)
	# nhãn ngắn không tự xuống dòng (trong hàng ngang, xuống dòng làm chữ dựng đứng)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART if text.length() > 28 else TextServer.AUTOWRAP_OFF
	return l

static func button(text: String, cb: Callable, size: int = 22) -> Button:
	var b := Button.new()
	b.text = text
	b.add_theme_font_size_override("font_size", size)
	b.custom_minimum_size = Vector2(0, 52)
	b.pressed.connect(func():
		Sfx.play("tick", -12.0)
		cb.call())
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	if text.length() > 40:
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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
