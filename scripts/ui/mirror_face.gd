class_name MirrorFace
extends Control
## Gương chiếu hậu: nét mặt khách đổi theo tâm trạng (người chơi không thấy con số).

var mood := 0.0          # -1 khó chịu .. 1 rất vui
var _shown := 0.0
var wince := 0.0         # nhăn mặt khi xóc
var skin := Color("#d39f78")
var hair := Color("#1d1a19")
var shirt := Color("#c0392b")
var older := false
var hat := ""            # "" | "non" | "helmet"
var label_text := ""

func _process(delta: float) -> void:
	_shown = lerp(_shown, mood, 1.0 - exp(-delta * 3.0))
	wince = move_toward(wince, 0.0, delta * 1.5)
	queue_redraw()

func react(amount: float) -> void:
	wince = clamp(wince + amount, 0.0, 1.0)

func _draw() -> void:
	var w := size.x
	var h := size.y
	# khung gương
	draw_rect(Rect2(Vector2(4, 4), Vector2(w - 8, h - 8)), Color("#101012"), true)
	var inner := Rect2(Vector2(10, 10), Vector2(w - 20, h - 20))
	draw_rect(inner, Color("#7f97a8").lerp(Color("#30353b"), 0.4), true)
	# vệt phản chiếu
	draw_line(Vector2(w * 0.08, h * 0.9), Vector2(w * 0.22, h * 0.15), Color(1, 1, 1, 0.12), 6)
	var c := Vector2(w * 0.5, h * 0.58)
	# vai áo
	draw_circle(c + Vector2(0, h * 0.62), h * 0.5, shirt)
	# đầu
	var r := h * 0.25
	draw_circle(c, r, skin)
	if hat == "helmet":
		draw_circle(c + Vector2(0, -r * 0.35), r * 1.05, Color("#efefef"))
		draw_rect(Rect2(c + Vector2(-r * 1.05, -r * 0.35), Vector2(r * 2.1, r * 0.35)), Color("#efefef"))
	elif hat == "non":
		draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 1.9, -r * 0.5), c + Vector2(r * 1.9, -r * 0.5), c + Vector2(0, -r * 1.8)]), Color("#e7d9a8"))
	else:
		draw_circle(c + Vector2(0, -r * 0.45), r * 0.92, hair)
		draw_circle(c, r * 0.86, skin)
	var m := _shown
	var ey := c.y - r * 0.12
	var sq := 0.35 if wince > 0.2 else 1.0
	for s in [-1.0, 1.0]:
		var ex = c.x + s * r * 0.38
		draw_line(Vector2(ex - r * 0.16, ey), Vector2(ex + r * 0.16, ey), Color("#201812"), 3.0 * sq + 1.0)
		# lông mày: nhíu khi khó chịu
		var tilt = -m * 0.18 * s + (wince * 0.2 * s)
		draw_line(Vector2(ex - r * 0.2, ey - r * 0.26 + tilt * r), Vector2(ex + r * 0.2, ey - r * 0.26 - tilt * r), Color("#2a211b"), 2.5)
	# miệng
	var my := c.y + r * 0.42
	var pts := PackedVector2Array()
	for i in 9:
		var t := (i / 8.0) * 2.0 - 1.0
		pts.append(Vector2(c.x + t * r * 0.36, my - (1.0 - t * t) * m * r * 0.22 + wince * 2.0))
	draw_polyline(pts, Color("#6a2a22"), 3.0, true)
	if older:
		draw_line(c + Vector2(-r * 0.5, r * 0.2), c + Vector2(-r * 0.3, r * 0.3), Color(0, 0, 0, 0.25), 1.5)
		draw_line(c + Vector2(r * 0.5, r * 0.2), c + Vector2(r * 0.3, r * 0.3), Color(0, 0, 0, 0.25), 1.5)
	draw_rect(Rect2(Vector2(4, 4), Vector2(w - 8, h - 8)), Color("#2a2a2e"), false, 5.0)
