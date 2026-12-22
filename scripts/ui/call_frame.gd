class_name CallFrame
extends Control
## Khung điện thoại trong cuộc gọi video: che kín xung quanh, chừa màn hình nhìn thấy cảnh ở nhà.

const SIZE := Vector2(560, 900)
var t := 0.0
var time_label: Label

func _init(who: String) -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nm := UIKit.label(who, 28, Color.WHITE, true)
	time_label = UIKit.label("00:00", 18, Color(1, 1, 1, 0.8))
	for l in [nm, time_label]:
		l.add_theme_constant_override("outline_size", 6)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
		add_child(l)
	nm.name = "who"

func rect() -> Rect2:
	var h: float = minf(SIZE.y, size.y - 60.0)
	return Rect2(Vector2(size.x * 0.345 - SIZE.x * 0.5, (size.y - h) * 0.5), Vector2(SIZE.x, h))

func _process(delta: float) -> void:
	t += delta
	time_label.text = "%02d:%02d" % [int(t) / 60, int(t) % 60]
	var r := rect()
	get_node("who").position = r.position + Vector2(40, 34)
	time_label.position = r.position + Vector2(40, 72)
	queue_redraw()

func _draw() -> void:
	var r := rect()
	var bg := Color("#120d10")
	var i := r.grow(-14.0)
	draw_rect(Rect2(0, 0, size.x, i.position.y), bg)
	draw_rect(Rect2(0, i.end.y, size.x, size.y - i.end.y), bg)
	draw_rect(Rect2(0, i.position.y, i.position.x, i.size.y), bg)
	draw_rect(Rect2(i.end.x, i.position.y, size.x - i.end.x, i.size.y), bg)
	var st := UIKit.box(Color(0, 0, 0, 0), 46, Color("#2b2f38"), 18, 0)
	st.draw_center = false
	draw_style_box(st, r)
	# nút tắt máy, mic, máy quay
	var c := Vector2(r.get_center().x, r.end.y - 84.0)
	for q in [[-110.0, Color(1, 1, 1, 0.25)], [0.0, Color("#d1202a")], [110.0, Color(1, 1, 1, 0.25)]]:
		draw_circle(c + Vector2(q[0], 0), 34.0, q[1])
	draw_arc(c + Vector2(0, 8), 15.0, PI * 1.15, PI * 1.85, 12, Color.WHITE, 7.0)
	draw_rect(Rect2(c + Vector2(-116, -13), Vector2(12, 20)), Color.WHITE)
	draw_rect(Rect2(c + Vector2(97, -9), Vector2(18, 18)), Color.WHITE)
	draw_colored_polygon([c + Vector2(116, 0), c + Vector2(126, -8), c + Vector2(126, 8)], Color.WHITE)
