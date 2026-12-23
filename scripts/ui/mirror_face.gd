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
var female := false
var hat := ""            # "" | "non" | "helmet"
var label_text := ""
var _cue := ""           # cử chỉ đang diễn: phone, ring, buzz, laugh, cry, away, nod, sing, sneeze
var _cue_t := 0.0

func _process(delta: float) -> void:
	_shown = lerp(_shown, mood, 1.0 - exp(-delta * 3.0))
	wince = move_toward(wince, 0.0, delta * 1.5)
	_cue_t = maxf(0.0, _cue_t - delta)
	queue_redraw()

func act(cue: String) -> void:
	_cue = cue
	_cue_t = 0.0 if cue == "" else (1.4 if cue == "sneeze" else 4.0)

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
	var cue := _cue if _cue_t > 0.0 else ""
	var k := minf(1.0, _cue_t * 2.0)
	var tm := Time.get_ticks_msec() * 0.001
	var look := Vector2.ZERO          # mắt và mặt hướng về đâu
	match cue:
		"phone", "ring", "buzz": look = Vector2(0.25, 0.5) * k
		"away": look = Vector2(-0.9, 0.05) * k
		"laugh": c.y += sin(tm * 22.0) * 2.0 * k
		"cry":
			look = Vector2(-0.3, 0.55) * k
			c.y += sin(tm * 15.0) * 1.2 * k
		"nod": c.y += sin(tm * 8.0) * 4.0 * k
		"sing":
			c.x += sin(tm * 3.0) * 5.0 * k
		"sneeze": c.y += (6.0 if _cue_t < 0.7 else -4.0) * k
	c += look * Vector2(h * 0.09, h * 0.07)
	# vai áo
	var floor_y := h - 10.0
	var body := PackedVector2Array()
	for i in 17:
		var a := PI + PI * i / 16.0
		body.append(Vector2(c.x + cos(a) * h * 0.52, minf(floor_y, c.y + h * 0.56 + sin(a) * h * 0.36)))
	draw_colored_polygon(body, shirt)
	# đầu
	var r := h * 0.25
	if female:      # tóc dài buông hai bên
		draw_rect(Rect2(c + Vector2(-r * 1.12, -r * 0.3), Vector2(r * 2.24, minf(r * 1.7, floor_y - c.y + r * 0.3))), hair)
	draw_circle(c, r, skin)
	if hat == "helmet":
		# mũ bảo hiểm: vòm trên trán, vành mũ, hai quai
		var dome := PackedVector2Array()
		for i in 17:
			var a := PI + PI * i / 16.0
			dome.append(c + Vector2(cos(a) * r * 1.16, -r * 0.30 + sin(a) * r * 1.02))
		draw_colored_polygon(dome, Color("#efefef"))
		draw_line(c + Vector2(-r * 0.6, -r * 0.95), c + Vector2(r * 0.6, -r * 0.95), Color("#c8322b"), r * 0.14)
		draw_line(c + Vector2(-r * 1.16, -r * 0.34), c + Vector2(r * 1.16, -r * 0.34), Color("#c9ccd0"), r * 0.13)
		for s in [-1.0, 1.0]:
			draw_line(c + Vector2(s * r * 0.95, -r * 0.3), c + Vector2(s * r * 0.45, r * 0.92), Color("#2a2a2e"), 2.5)
	elif hat == "non":
		draw_colored_polygon(PackedVector2Array([c + Vector2(-r * 1.9, -r * 0.5), c + Vector2(r * 1.9, -r * 0.5), c + Vector2(0, -r * 1.8)]), Color("#e7d9a8"))
	else:
		draw_circle(c + Vector2(0, -r * 0.45), r * 0.92, hair)
		draw_circle(c, r * 0.86, skin)
	var m := lerpf(_shown, {"laugh": 1.0, "cry": -0.8, "sing": 0.5}.get(cue, _shown), k)
	var fc := look * r * 0.3
	var ey := c.y - r * 0.12 + fc.y
	var sq := 0.35 if wince > 0.2 or cue in ["laugh", "sneeze"] else 1.0
	for s in [-1.0, 1.0]:
		var ex = c.x + s * r * 0.38 + fc.x
		if cue == "cry":
			draw_circle(Vector2(ex, ey + r * (0.2 + fmod(tm + s, 1.0) * 0.45)), 2.2, Color(0.75, 0.88, 1.0, 0.8))
		draw_line(Vector2(ex - r * 0.16, ey), Vector2(ex + r * 0.16, ey), Color("#201812"), 3.0 * sq + 1.0)
		# lông mày: nhíu khi khó chịu
		var brow := 0.7 if cue == "cry" else minf(m, 0.0)      # bực thì nhíu vào trong, khóc thì xếch lên
		var tilt = -brow * 0.18 * s + (wince * 0.2 * s)
		draw_line(Vector2(ex - r * 0.2, ey - r * 0.26 + tilt * r), Vector2(ex + r * 0.2, ey - r * 0.26 - tilt * r), Color("#2a211b"), 2.5)
	# miệng
	var my := c.y + r * 0.42
	var pts := PackedVector2Array()
	for i in 9:
		var t := (i / 8.0) * 2.0 - 1.0
		pts.append(Vector2(c.x + fc.x + t * r * 0.36, my + fc.y + (1.0 - t * t) * m * r * 0.22 + wince * 2.0))
	draw_polyline(pts, Color("#6a2a22"), 3.0, true)
	if cue in ["laugh", "sing"]:
		draw_circle(Vector2(c.x + fc.x, my + r * 0.08), r * (0.12 + 0.06 * sin(tm * 12.0)), Color("#6a2a22"))
	if cue in ["phone", "ring", "buzz"]:
		var ph := Vector2(w * 0.5 + r * 1.35, h * 0.72 + (sin(tm * 60.0) * 1.5 if cue != "phone" else 0.0))
		draw_circle(ph, r * 0.8, Color(0.6, 0.8, 1.0, 0.16 * k))
		draw_circle(ph + Vector2(0, r * 0.55), r * 0.3, skin)
		draw_rect(Rect2(ph - Vector2(r * 0.24, r * 0.42), Vector2(r * 0.48, r * 0.84)), Color("#15161a"))
		draw_rect(Rect2(ph - Vector2(r * 0.18, r * 0.34), Vector2(r * 0.36, r * 0.66)), Color("#9cc9ff"))
	if older:
		draw_line(c + Vector2(-r * 0.5, r * 0.2), c + Vector2(-r * 0.3, r * 0.3), Color(0, 0, 0, 0.25), 1.5)
		draw_line(c + Vector2(r * 0.5, r * 0.2), c + Vector2(r * 0.3, r * 0.3), Color(0, 0, 0, 0.25), 1.5)
	draw_rect(Rect2(Vector2(4, 4), Vector2(w - 8, h - 8)), Color("#2a2a2e"), false, 5.0)
