class_name Stage
extends Node3D
## Các cảnh ngoài cuốc xe: phòng 204, quán cơm bụi, quán phở, trà đá, tất niên, bếp ở quê, giao thừa…
## Dựng riêng xa thành phố, có camera, ánh sáng và môi trường riêng (chỉ thấy lớp hình số 2).

const L := StageActor.LAYER
const ME := Color("#e8711a")
const DAT := Color("#3f7d52")
const SON := Color("#3a6fb5")

var cam: Camera3D
var env: Environment
var current := ""
var _set: Node3D
var _fade: ColorRect
var _shots: Array = []            # [vị trí, điểm nhìn, góc mở]
var _shot := 0
var _t := 0.0
var _plan: Array = []             # [giây, số góc máy]
var tilt := 0.0                   # độ cúi máy, để chừa chỗ cho khung lời phía dưới
var _ticks: Array[Callable] = []  # cử động nhỏ của cảnh
var _phone: Node3D
var me: StageActor               # nhân vật của mình trong phòng
var son: StageActor
var cast := {}                    # ai đang có mặt trong cảnh, để cho họ cử động: {"dat": StageActor}
var bounds := Rect2()             # chỗ được đi lại (x, z) khi cảnh cho đi
var _ball_n: Node3D
var _me_o := {}
var walking := false              # vừa di chuyển ở khung hình này
var _buzz := 0.0
var _prev_cam: Camera3D
var rng := RandomNumberGenerator.new()

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	position = Vector3(0, -500, 0)
	cam = Camera3D.new()
	cam.near = 0.05
	cam.far = 120.0
	cam.cull_mask = L
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.45
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 1.15
	cam.environment = env
	add_child(cam)
	var cl := CanvasLayer.new()
	cl.layer = 15
	add_child(cl)
	_fade = ColorRect.new()
	_fade.color = Color("#0b0708")
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade.modulate.a = 0.0
	cl.add_child(_fade)

func is_open() -> bool:
	return current != ""

func open(name: String, o: Dictionary = {}) -> void:
	## Mở (hoặc đổi) cảnh. Cùng cảnh, cùng tùy chọn thì giữ nguyên.
	var key := name + str(o)
	if key == current:
		return
	if _set:
		_set.queue_free()
	else:
		_prev_cam = get_viewport().get_camera_3d()
	current = key
	_set = Node3D.new()
	add_child(_set)
	_ticks.clear()
	_shots.clear()
	_phone = null
	_tmp.clear()
	me = null
	son = null
	cast.clear()
	me_look = {}
	props = null
	cat = null
	bounds = Rect2()
	_ball_n = null
	cam.h_offset = 0.0
	rng.seed = hash(name)
	call("_" + name, o)
	_shot = 0
	_t = 0.0
	_plan.clear()
	tilt = 0.0 if o.get("call", false) else 0.13
	_aim(1.0)
	cam.current = true
	_fade.modulate.a = 1.0
	create_tween().tween_property(_fade, "modulate:a", 0.0, 0.45)

func close() -> void:
	if current == "":
		return
	current = ""
	_set.queue_free()
	_set = null
	_ticks.clear()
	if is_instance_valid(_prev_cam):
		_prev_cam.current = true
	_fade.modulate.a = 1.0
	create_tween().tween_property(_fade, "modulate:a", 0.0, 0.4)

func shot(i: int) -> void:
	_plan.clear()
	_shot = clampi(i, 0, _shots.size() - 1)

func cut(i: int) -> void:
	## Đổi góc máy ngay, không lia.
	shot(i)
	_aim(1.0)

func pan(plan: Array) -> void:
	_plan = plan

func buzz() -> void:
	## Điện thoại trong cảnh rung lên.
	_buzz = 1.1

func _aim(k: float) -> void:
	var s: Array = _shots[_shot]
	# máy quay trôi nhẹ như cầm tay
	var d := Vector3(sin(_t * 0.31) * 0.05, sin(_t * 0.43) * 0.025, 0)
	var want := Transform3D(Basis(), position + s[0] + d).looking_at(position + s[1], Vector3.UP).rotated_local(Vector3.RIGHT, -deg_to_rad(s[2]) * tilt)
	cam.global_transform = cam.global_transform.interpolate_with(want, k)
	cam.fov = lerpf(cam.fov, s[2], k)

func _process(delta: float) -> void:
	if current == "":
		return
	_t += delta
	while not _plan.is_empty() and _t >= _plan[0][0]:
		_shot = clampi(_plan.pop_front()[1], 0, _shots.size() - 1)
	_aim(1.0 - exp(-delta * 2.2))
	for c in _ticks:
		c.call(_t, delta)
	if _phone and _buzz > 0.0:
		_buzz -= delta
		_phone.rotation.y = 0.5 + (sin(_t * 90.0) * 0.05 if _buzz > 0.0 else 0.0)

# ------------------------------------------------------------------ dụng cụ dựng
func _box(p: Vector3, s: Vector3, c: Color, glow: float = 0.0, par: Node3D = null) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = s
	return StageActor.mesh(par if par else _set, m, c, p, glow)

static var _soft_cache := {}

func _soft(p: Vector3, size: Vector3, c: Color) -> MeshInstance3D:
	## Hộp bo góc: đệm, gối, áo phơi, giỏ hàng.
	if not _soft_cache.has(size):
		var k := MeshKit.new()
		k.sq(Transform3D(), size * 0.5, 0.28, Color.WHITE, 28, 12)
		_soft_cache[size] = k.to_mesh()
	return StageActor.mesh(_set, _soft_cache[size], c, p)

func _cyl(p: Vector3, r: float, h: float, c: Color, glow: float = 0.0, r2: float = -1.0) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = r if r2 < 0.0 else r2
	m.height = h
	m.radial_segments = 20
	return StageActor.mesh(_set, m, c, p, glow)

func _ball(p: Vector3, r: float, c: Color, sc: Vector3 = Vector3.ONE, glow: float = 0.0) -> MeshInstance3D:
	return StageActor.ball(_set, r, c, p, sc, glow)

func _actor(o: Dictionary) -> StageActor:
	var a := StageActor.new()
	_set.add_child(a)
	return a.build(o)

func _me(o: Dictionary) -> StageActor:
	return _actor({"shirt": ME, "pants": Color("#2f3a4c")}.merged(o, true))

func _join(who: String, a: StageActor) -> void:
	## Ghi tên vào cảnh, nhớ cử động gốc.
	a.set_meta("base", a.anim)
	if who == "me":
		me = a
	cast[who] = a

func set_me(o: Dictionary) -> void:
	## Đổi tư thế của mình (đứng, ngồi, xổm…), giữ chỗ đang đứng nếu không nói khác.
	if me:
		if not o.has("at"): o.at = Vector3(me.position.x, _floor_y(me.position), me.position.z)
		if not o.has("yaw"): o.yaw = me.rotation.y
		me.queue_free()
	me = _me((me_look if not me_look.is_empty() else {"shirt": Color("#efe9da"), "shorts": true, "long_sleeve": false}).merged(o, true))
	me.set_meta("pose", o.get("pose", "stand"))

func set_son(o: Dictionary) -> void:
	if son:
		son.queue_free()
	son = _actor({"shirt": SON, "hair": Color("#5b3a22"), "shorts": true}.merged(o, true))

func sitting() -> bool:
	return me.get_meta("pose", "stand") != "stand"

var me_look := {}                # đang ở ngoài đường thì mặc áo khoác, không phải đồ ở nhà
var props: Node3D                # đồ vật của cuộc gặp, đẩy đi được
var cat: Node3D

func _ven_duong(o: Dictionary) -> void:
	RoadsideSet.ven_duong(self, o)

func _quan_nuoc(o: Dictionary) -> void:
	RoadsideSet.quan_nuoc(self, o)

var _tmp: Array = []             # đồ chỉ có lúc nấu, lúc ăn

func cook(on: bool) -> void:
	_clear_tmp()
	if not on:
		return
	set_me({"pose": "crouch", "anim": "cook", "at": Vector3(1.55, 0, 0.2), "yaw": PI * 0.5})
	me.hold(1.0, "sticks")
	var n := _set.get_child_count()
	for k in 7:      # lửa xanh quanh kiềng
		var a := TAU * k / 7.0
		_ball(Vector3(2.12 + cos(a) * 0.075, 0.525, 0.2 + sin(a) * 0.075), 0.018, Color("#5aa8ff"), Vector3(0.8, 1.6, 0.8), 3.0)
	_omni(Vector3(2.0, 0.75, 0.2), Color("#8ec5ff"), 0.6, 1.2)
	_steam(Vector3(2.12, 0.78, 0.2), 1.3)
	_tmp = _set.get_children().slice(n)

func eat(together: bool, banh: bool) -> void:
	_clear_tmp()
	set_me({"pose": "floor", "anim": "eat", "at": Vector3(0.55, 0, 0.35), "yaw": 0.9})
	me.hold(-1.0, "bowl")
	me.hold(1.0, "sticks")
	var n := _set.get_child_count()
	_cyl(Vector3(1.05, 0.07, 0.75), 0.15, 0.14, Color("#b9bec2"))
	_ball(Vector3(1.05, 0.135, 0.75), 0.135, Color("#4f7f3c") if banh else Color("#e8c35a"), Vector3(1, 0.22, 1))
	_steam(Vector3(1.05, 0.22, 0.75), 0.9)
	_tmp = _set.get_children().slice(n)
	if together:
		set_son({"pose": "floor", "anim": "eat", "at": Vector3(1.5, 0, 0.35), "yaw": -0.75})
		son.hold(-1.0, "bowl")
		son.hold(1.0, "sticks")

func done_eating() -> void:
	_clear_tmp()
	set_me({"pose": "stand", "anim": "stand"})
	if son and son.position.x > 1.0:
		set_son({"pose": "stand", "anim": "stand", "at": Vector3(0.05, 0, -1.25), "yaw": 0.5})

func _clear_tmp() -> void:
	for q in _tmp:
		if is_instance_valid(q):
			q.queue_free()
	_tmp.clear()

func hide_phone(on: bool) -> void:
	if _phone:
		_phone.visible = not on

func _floor_y(p: Vector3) -> float:
	# đứng trên đệm thì cao hơn sàn
	return 0.14 if absf(p.x) > 0.48 and p.z < (0.38 if p.x < 0.0 else -0.75) else 0.0

func move_me(dir: Vector3, delta: float) -> void:
	## dir theo hướng nhìn của máy quay: x phải, z về phía máy.
	walking = dir.length() > 0.1
	me.anim = "walk" if walking else "stand"
	if not walking:
		return
	var p := me.position + dir.limit_length(1.0) * 1.9 * delta
	if bounds.has_area():
		p.x = clampf(p.x, bounds.position.x, bounds.end.x)
		p.z = clampf(p.z, bounds.position.y, bounds.end.y)
		for k in cast:         # không đi xuyên người
			var c: StageActor = cast[k]
			var off := Vector3(p.x - c.position.x, 0, p.z - c.position.z)
			if c != me and off.length() < 0.42:
				p += off.normalized() * (0.42 - off.length())
		me.position = p
		me.rotation.y = lerp_angle(me.rotation.y, atan2(dir.x, dir.z), minf(1.0, delta * 11.0))
		return
	p.x = clampf(p.x, -2.0, 1.55 if p.z > -0.6 else 2.0)
	p.z = clampf(p.z, -1.45, 1.75)
	p.y = lerpf(me.position.y, _floor_y(p), minf(1.0, delta * 14.0))
	me.position = p
	me.rotation.y = lerp_angle(me.rotation.y, atan2(dir.x, dir.z), minf(1.0, delta * 11.0))

func screen_pos(p: Vector3) -> Vector2:
	return cam.unproject_position(position + p)

func _omni(p: Vector3, c: Color, e: float, r: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = p
	l.light_color = c
	l.light_energy = e * 0.6
	l.omni_range = r
	l.light_cull_mask = L
	l.layers = L
	_set.add_child(l)
	return l

func _spot(p: Vector3, at: Vector3, c: Color, e: float, r: float, ang: float) -> SpotLight3D:
	var l := SpotLight3D.new()
	l.light_color = c
	l.light_energy = e * 0.42
	l.shadow_normal_bias = 3.0
	l.spot_range = r
	l.spot_angle = ang
	l.shadow_enabled = true
	l.shadow_blur = 1.5
	l.light_cull_mask = L
	l.layers = L
	_set.add_child(l)
	l.look_at_from_position(position + p, position + at, Vector3.UP if absf((at - p).normalized().y) < 0.98 else Vector3.RIGHT)
	return l

func _air(bg: Color, amb: Color, e: float) -> void:
	env.background_color = bg
	env.ambient_light_color = amb
	env.ambient_light_energy = e

func _text(p: Vector3, t: String, size: int, c: Color, yaw: float = 0.0) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = UIKit.font_bold
	l.font_size = size
	l.pixel_size = 0.004
	l.modulate = c
	l.outline_size = 0
	l.position = p
	l.rotation.y = yaw
	l.layers = L
	_set.add_child(l)
	return l

func _steam(p: Vector3, s: float = 1.0) -> void:
	var c := CPUParticles3D.new()
	c.amount = 14
	c.lifetime = 2.2
	c.preprocess = 2.0
	c.position = p
	c.direction = Vector3.UP
	c.spread = 12.0
	c.gravity = Vector3(0, 0.08, 0)
	c.initial_velocity_min = 0.18 * s
	c.initial_velocity_max = 0.32 * s
	c.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	c.emission_sphere_radius = 0.06 * s
	var m := QuadMesh.new()
	m.size = Vector2.ONE * 0.34 * s
	var mt := StandardMaterial3D.new()
	mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mt.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	var gr := Gradient.new()
	gr.colors = [Color(1, 1, 1, 0.16), Color(1, 1, 1, 0.0)]
	var gt := GradientTexture2D.new()
	gt.gradient = gr
	gt.fill = GradientTexture2D.FILL_RADIAL
	gt.fill_from = Vector2(0.5, 0.5)
	gt.fill_to = Vector2(0.5, 0.0)
	mt.albedo_texture = gt
	m.material = mt
	c.mesh = m
	c.layers = L
	_set.add_child(c)

func _bowl(p: Vector3, food: Color, r: float = 0.11) -> void:
	_cyl(p + Vector3.UP * r * 0.35, r * 0.5, r * 0.7, Color("#f3efe6"), 0.0, r)
	_ball(p + Vector3.UP * r * 0.68, r * 0.88, food, Vector3(1, 0.22, 1))

func _stool(p: Vector3, c: Color) -> void:
	_cyl(p + Vector3.UP * 0.155, 0.17, 0.31, c, 0.0, 0.135)
	_cyl(p + Vector3.UP * 0.32, 0.15, 0.03, c.lightened(0.1))

func _table(p: Vector3, s: Vector2, h: float, c: Color) -> void:
	_box(p + Vector3.UP * h, Vector3(s.x, 0.035, s.y), c)
	for x in [-1.0, 1.0]:
		for z in [-1.0, 1.0]:
			_cyl(p + Vector3(x * (s.x * 0.5 - 0.06), h * 0.5, z * (s.y * 0.5 - 0.06)), 0.018, h, Color("#9aa0a6"))

func _bike(p: Vector3, yaw: float) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = Models.scooter(Color("#c83a2c"), false)
	var m := ShaderMaterial.new()
	m.shader = Gfx.shader("res://shaders/city.gdshader")
	m.set_shader_parameter("wall_tex_amount", 0.0)
	mi.material_override = m
	mi.position = p
	mi.rotation.y = yaw
	mi.layers = L
	_set.add_child(mi)

func _dao(p: Vector3, h: float, n: int = 26) -> void:
	## Cành đào: thân nâu, hoa hồng.
	StageActor.limb(_set, p, p + Vector3(0.03, h * 0.55, 0), 0.014 * h + 0.006, Color("#4b3426"))
	for i in 7:
		var a := rng.randf() * TAU
		var from := p + Vector3(0.02, h * rng.randf_range(0.25, 0.55), 0)
		var to := from + Vector3(cos(a) * h * 0.28, h * rng.randf_range(0.2, 0.42), sin(a) * h * 0.28)
		StageActor.limb(_set, from, to, 0.008 * h + 0.003, Color("#4b3426"))
		for k in n / 7 + 1:
			_ball(from.lerp(to, rng.randf_range(0.35, 1.05)) + Vector3(rng.randf_range(-0.05, 0.05), rng.randf_range(-0.03, 0.05), rng.randf_range(-0.05, 0.05)) * h, 0.032 * h + 0.008, Color("#f7a1bd").lerp(Color("#e8618f"), rng.randf()))

func _quat(p: Vector3, h: float) -> void:
	_cyl(p + Vector3.UP * h * 0.12, h * 0.16, h * 0.24, Color("#8a4a2a"), 0.0, h * 0.2)
	_ball(p + Vector3.UP * h * 0.62, h * 0.36, Color("#356b33"), Vector3(1, 1.15, 1))
	for i in 22:
		var a := rng.randf() * TAU
		var y := rng.randf_range(-0.8, 0.9)
		var r := sqrt(1.0 - y * y) * h * 0.37
		_ball(p + Vector3(cos(a) * r, h * 0.62 + y * h * 0.4, sin(a) * r), h * 0.035, Color("#f59a1b"))

func _bulb(p: Vector3, c: Color = Color("#ffd9a0")) -> void:
	StageActor.limb(_set, p, p + Vector3.UP * 0.8, 0.006, Color("#222222"))
	_ball(p, 0.05, c, Vector3.ONE, 4.0)

func _houses(z: float, night: bool, w: float = 22.0) -> void:
	## Dãy nhà ống làm nền phía xa.
	var x := -w * 0.5
	while x < w * 0.5:
		var hw := rng.randf_range(2.2, 3.2)
		var hh := rng.randf_range(5.5, 10.0)
		var c: Color = [Color("#e3cf9d"), Color("#c9d3cf"), Color("#d8a98a"), Color("#b9c7a4"), Color("#d9d4c6")][rng.randi() % 5]
		StageActor.tex = "vua"
		_box(Vector3(x + hw * 0.5, hh * 0.5, z), Vector3(hw - 0.05, hh, 1.0), c.darkened(0.55 if night else 0.05))
		StageActor.tex = ""
		var y := 1.6
		_box(Vector3(x + hw * 0.5, 1.2, z + 0.52), Vector3(hw * 0.8, 2.2, 0.05), Color("#7a4a2c") if rng.randf() < 0.6 else Color("#54616b"))
		_box(Vector3(x + hw * 0.5, 2.6, z + 0.6), Vector3(hw * 0.86, 0.42, 0.08), [Color("#c4242c"), Color("#1f5fae"), Color("#e0a21c"), Color("#1f7f52")][rng.randi() % 4], 0.7 if night else 0.0)
		y = 3.9
		while y < hh - 0.8:
			var lit := night and rng.randf() < 0.55
			_box(Vector3(x + hw * 0.5, y, z + 0.52), Vector3(hw * 0.5, 0.95, 0.05), Color("#ffce7a") if lit else Color("#3c4a56"), 1.3 if lit else 0.0)
			y += 1.9
		x += hw

func _ground(c: Color, s: float = 40.0) -> void:
	StageActor.tex = "vua"
	_box(Vector3(0, -0.05, 0), Vector3(s, 0.1, s), c)
	StageActor.tex = ""

# ------------------------------------------------------------------ phòng 204
func _phong(o: Dictionary) -> void:
	## o: time = sang | toi | dem; act = mi | noi | nghi | xem | tet; dat, son = có mặt; dao = có cành đào
	var time: String = o.get("time", "toi")
	var act: String = o.get("act", "noi")
	var tet: bool = o.get("dao", false)
	var wall := Color("#cfd8c6")
	var W := 2.5
	var D := 1.8
	StageActor.tex = "gach"
	_box(Vector3(0, -0.05, 0.6), Vector3(W * 2, 0.1, D * 2 + 1.4), Color("#c9785c"))
	StageActor.tex = "vua"
	_box(Vector3(0, 1.4, -D - 0.05), Vector3(W * 2, 2.8, 0.1), wall)
	_box(Vector3(-W - 0.05, 1.4, 0.6), Vector3(0.1, 2.8, D * 2 + 1.4), wall.darkened(0.06))
	_box(Vector3(W + 0.05, 1.4, 0.6), Vector3(0.1, 2.8, D * 2 + 1.4), wall.darkened(0.06))
	_box(Vector3(0, 2.85, 0.6), Vector3(W * 2, 0.1, D * 2 + 1.4), Color("#dcdcd2"))
	_box(Vector3(0, 0.45, -D + 0.005), Vector3(W * 2, 0.9, 0.012), Color("#8fb3a3"))     # sơn chân tường
	for sx in [-1.0, 1.0]:
		_box(Vector3((W - 0.005) * sx, 0.45, 0.6), Vector3(0.012, 0.9, D * 2 + 1.4), Color("#86a898"))
	StageActor.tex = ""
	for x in [-1.0, 1.0]:      # len chân tường
		_box(Vector3((W - 0.02) * x, 0.05, 0.6), Vector3(0.03, 0.1, D * 2 + 1.4), Color("#7a4636"))
	_box(Vector3(0, 0.05, -D + 0.02), Vector3(W * 2, 0.1, 0.03), Color("#7a4636"))
	# cửa ra vào ở vách phải, công tắc, ổ điện, bình nước, nồi cơm, sách, áo mưa
	StageActor.tex = "go"
	_box(Vector3(W - 0.01, 1.03, 1.5), Vector3(0.05, 2.06, 0.98), Color("#5e4a38"))
	_box(Vector3(W - 0.045, 1.0, 1.5), Vector3(0.04, 1.96, 0.84), Color("#8fa7a0"))
	StageActor.tex = ""
	_ball(Vector3(W - 0.09, 0.98, 1.17), 0.032, Color("#c9b26a"))
	_box(Vector3(W - 0.01, 1.28, 0.86), Vector3(0.02, 0.12, 0.08), Color("#f1f0ea"))
	_box(Vector3(W - 0.01, 0.62, 0.62), Vector3(0.02, 0.09, 0.14), Color("#f1f0ea"))
	StageActor.limb(_set, Vector3(W - 0.03, 0.6, 0.6), Vector3(W - 0.06, 0.1, 0.5), 0.007, Color("#22201f"))
	_cyl(Vector3(2.24, 0.17, -0.78), 0.14, 0.34, Color(0.55, 0.75, 0.92, 0.75))
	_cyl(Vector3(2.24, 0.38, -0.78), 0.05, 0.08, Color("#3f86c9"))
	_cyl(Vector3(0.52, 0.11, -1.62), 0.15, 0.2, Color("#e9e4da"))
	_ball(Vector3(0.52, 0.21, -1.62), 0.15, Color("#d9d2c4"), Vector3(1, 0.35, 1))
	for k in 5:
		_box(Vector3(-0.2 + (k % 2) * 0.015, 0.02 + k * 0.035, -1.62), Vector3(0.2, 0.032, 0.27), [Color("#b5532a"), Color("#2c6fbb"), Color("#e9e4d6"), Color("#3f7d52"), Color("#c43a2e")][k]).rotation.y = 0.12 * (k % 3)
	_box(Vector3(-1.75, 1.72, -D + 0.012), Vector3(0.52, 0.72, 0.012), Color("#e9ddc0"))      # áp phích đội bóng
	_box(Vector3(-1.75, 1.77, -D + 0.02), Vector3(0.46, 0.5, 0.008), Color("#c4242c"))
	_ball(Vector3(-1.75, 1.77, -D + 0.026), 0.13, Color("#f2c21c"), Vector3(1, 1, 0.06))
	# vết ẩm
	_ball(Vector3(1.9, 2.4, -D), 0.42, Color("#b3bda6"), Vector3(1.3, 0.8, 0.02))
	# cửa sổ
	var sky: Color = {"sang": Color("#ffe2b8"), "toi": Color("#2a3558"), "dem": Color("#1c2440")}[time]
	_box(Vector3(0.25, 1.62, -D + 0.01), Vector3(1.06, 1.0, 0.03), Color("#4a3628"))
	_box(Vector3(0.25, 1.62, -D + 0.03), Vector3(0.94, 0.88, 0.02), sky, 1.5 if time == "sang" else 0.5)
	for k in 5:
		_cyl(Vector3(-0.12 + k * 0.185, 1.62, -D + 0.06), 0.009, 0.9, Color("#3a3f44"))
	_box(Vector3(-0.34, 1.66, -D + 0.09), Vector3(0.3, 1.14, 0.03), Color("#c98b4e"))
	# lịch bloc
	_box(Vector3(-1.12, 1.72, -D + 0.02), Vector3(0.34, 0.5, 0.02), Color("#fbf8ef"))
	_box(Vector3(-1.12, 1.93, -D + 0.035), Vector3(0.34, 0.1, 0.02), Color("#c4242c"))
	_text(Vector3(-1.12, 1.71, -D + 0.05), str(30 if Game.s.day >= 7 else 23 + int(Game.s.day)), 60, Color("#c4242c"))
	_text(Vector3(-1.12, 1.54, -D + 0.05), "tháng Chạp", 14, Color("#3a2c28"))
	# quạt treo tường
	_box(Vector3(-W + 0.1, 2.15, -0.7), Vector3(0.2, 0.08, 0.08), Color("#dfe4e6"))
	var fan := _cyl(Vector3(-W + 0.26, 2.15, -0.7), 0.24, 0.05, Color(0.75, 0.82, 0.86, 0.5))
	fan.rotation.z = PI * 0.5
	# dây phơi quần áo
	StageActor.limb(_set, Vector3(1.0, 2.3, -D + 0.22), Vector3(W, 2.36, -D + 0.22), 0.006, Color("#4d6fa8"))
	var cols := [ME, Color("#e9e4d6"), SON, Color("#454f5c")]
	for k in 4:
		var cx := 1.2 + k * 0.33
		StageActor.tex = "vai"
		_soft(Vector3(cx, 2.02, -D + 0.22), Vector3(0.27, 0.54, 0.05), cols[k])
		for sx in [-1.0, 1.0]:
			_soft(Vector3(cx + 0.15 * sx, 2.12, -D + 0.22), Vector3(0.11, 0.3, 0.045), cols[k]).rotation.z = 0.25 * sx
		StageActor.tex = ""
	# đệm
	var mats := [[Vector3(-1.45, 0.07, -1.18), Color("#6f86a8")], [Vector3(-1.45, 0.07, -0.05), Color("#a8705f")], [Vector3(1.4, 0.07, -1.18), Color("#6d8f73")]]
	for q in mats:
		StageActor.tex = "vai"
		_soft(q[0], Vector3(1.95, 0.15, 0.88), q[1])
		_soft(q[0] + Vector3(-0.76 if q[0].x < 0.0 else 0.76, 0.12, 0), Vector3(0.34, 0.14, 0.56), Color("#efe9da"))
		StageActor.tex = ""
	# bếp ga mini, nồi, bát, chai nước mắm
	StageActor.tex = "go"
	_box(Vector3(2.12, 0.385, 0.05), Vector3(0.64, 0.03, 0.92), Color("#b98a5c"))
	for q in [Vector3(1.85, 0.18, -0.36), Vector3(1.85, 0.18, 0.46), Vector3(2.38, 0.18, -0.36), Vector3(2.38, 0.18, 0.46)]:
		_box(q, Vector3(0.045, 0.37, 0.045), Color("#a0744a"))
	_box(Vector3(2.12, 0.12, 0.05), Vector3(0.58, 0.02, 0.86), Color("#a0744a"))
	StageActor.tex = ""
	_box(Vector3(2.12, 0.21, 0.24), Vector3(0.34, 0.16, 0.26), Color("#d9b25a"))      # thùng mì
	_cyl(Vector3(2.15, 0.22, -0.2), 0.1, 0.2, Color("#3f86c9"))
	_soft(Vector3(2.12, 0.45, 0.2), Vector3(0.38, 0.1, 0.32), Color("#c43a2e"))
	_cyl(Vector3(1.925, 0.45, 0.26), 0.022, 0.03, Color("#22201f")).rotation.z = PI * 0.5
	for k in 4:
		_box(Vector3(2.12, 0.51, 0.2), Vector3(0.24, 0.012, 0.012), Color("#2a2a2c")).rotation.y = k * PI / 4.0
	_cyl(Vector3(2.12, 0.7, 0.2), 0.155, 0.012, Color("#cfd3d6"))
	_ball(Vector3(2.12, 0.715, 0.2), 0.02, Color("#22201f"))
	for sz in [-1.0, 1.0]:
		StageActor.limb(_set, Vector3(2.07, 0.645, 0.2 + 0.17 * sz), Vector3(2.17, 0.645, 0.2 + 0.17 * sz), 0.012, Color("#22201f"))
	_cyl(Vector3(2.12, 0.6, 0.2), 0.15, 0.17, Color("#b9bec2"))
	_cyl(Vector3(2.1, 0.5, -0.16), 0.035, 0.2, Color("#7a3a18"))
	for k in 3:
		_cyl(Vector3(2.28, 0.43 + k * 0.035, -0.24), 0.05, 0.035, Color("#f3efe6"), 0.0, 0.09)
	# giỏ giao hàng của Sơn, mũ bảo hiểm, giày
	_soft(Vector3(-2.18, 0.21, 0.85), Vector3(0.46, 0.42, 0.46), Color("#1f8a5a"))
	_box(Vector3(-2.18, 0.3, 1.083), Vector3(0.36, 0.05, 0.01), Color("#e9e6da"))
	_ball(Vector3(0.55, 0.13, -1.45), 0.15, Color("#ff8a1d"), Vector3(1, 0.85, 1.1))
	for k in [0.0, 0.17]:
		_ball(Vector3(1.72 + k, 0.05, 1.25), 0.075, Color("#6b5a48"), Vector3(0.75, 0.6, 1.6))
	if tet:
		_cyl(Vector3(0.62, 0.17, -1.2), 0.06, 0.34, Color("#3f7a4a"), 0.0, 0.03)
		_dao(Vector3(0.62, 0.3, -1.2), 1.0, 40)
	# đèn tuýp
	_box(Vector3(0, 2.72, -D + 0.12), Vector3(1.2, 0.05, 0.06), Color("#f4fbff"), 3.0 if time == "toi" else 0.0)
	match time:
		"sang":
			_air(Color("#d9c7a8"), Color("#cfd6e4"), 0.55)
			_spot(Vector3(0.9, 2.7, -1.2), Vector3(-0.9, 0.0, 0.7), Color("#ffcf8e"), 5.0, 6.0, 38.0)
			_omni(Vector3(0.3, 1.7, -1.1), Color("#ffdca8"), 1.0, 3.6)
			_omni(Vector3(0.4, 2.2, 2.2), Color("#cfe0ff"), 0.7, 4.5)
		"toi":
			_air(Color("#14121a"), Color("#8d93ad"), 0.42)
			_spot(Vector3(0.1, 2.7, 0.3), Vector3(0, 0, -0.1), Color("#f2f6ff"), 5.5, 5.5, 68.0)
			_omni(Vector3(0, 2.3, -0.8), Color("#e8f1ff"), 1.1, 4.5)
			_omni(Vector3(0.6, 1.9, 2.3), Color("#ffe6c4"), 0.6, 4.0)
		"dem":
			_air(Color("#0a0b12"), Color("#56628f"), 0.42)
			_spot(Vector3(0.7, 2.6, -1.4), Vector3(-0.8, 0.0, 0.4), Color("#7f9be0"), 3.2, 6.0, 40.0)
	# người
	var wide := [Vector3(0.6, 1.75, 3.6), Vector3(0.12, 0.72, -0.6), 57.0] if time == "sang" else [Vector3(0.75, 1.75, 3.35), Vector3(-0.15, 0.62, -0.6), 52.0]
	if time == "dem":
		_sleeper(Vector3(-1.45, 0.13, -0.05), ME, Color("#8c4a4a"))
		if o.get("son", true):
			_sleeper(Vector3(-1.45, 0.13, -1.18), SON, Color("#4f6b9c"))
		if o.get("dat", true):
			_sleeper(Vector3(1.4, 0.13, -1.18), DAT, Color("#5b7a5f"), true)
		_shots = [wide, [Vector3(-0.2, 0.75, 0.6), Vector3(-1.5, 0.2, -1.1), 44.0]]
		if act == "xem":
			_handset(Vector3(-0.38, 0.145, -1.12))
			_omni(Vector3(-0.38, 0.35, -1.1), Color("#a9d4ff"), 1.4, 1.5)
			_shot = 1
			_shots.reverse()
		return
	if time == "sang":
		set_me({"pose": "floor", "anim": "idle", "at": Vector3(-1.25, 0.14, -0.02), "yaw": 0.75})
		_handset(Vector3(-0.38, 0.02, 0.35))
		if o.get("son", true):
			son = _sleeper(Vector3(-1.45, 0.14, -1.18), SON, Color("#4f6b9c"))
		_shots = [wide,
			[Vector3(0.5, 0.75, 1.35), Vector3(-0.75, 0.32, 0.05), 42.0],      # 1: mình và điện thoại
			[Vector3(0.55, 0.62, -0.55), Vector3(-0.9, 0.14, -1.18), 40.0],     # 2: chân Sơn
			[Vector3(-0.75, 1.62, -0.25), Vector3(-1.12, 1.68, -1.8), 42.0],     # 3: tờ lịch
			[Vector3(0.55, 1.45, 1.75), Vector3(1.8, 0.5, 0.1), 46.0],           # 4: bếp
			[Vector3(1.75, 0.95, 2.35), Vector3(0.95, 0.42, 0.35), 44.0],        # 5: ngồi ăn
			[Vector3(0.55, 1.5, 1.45), Vector3(-1.3, 0.55, -0.95), 46.0]]       # 6: gọi Sơn
		return
	# buổi tối: ba đứa ngồi quanh giữa phòng
	var eat := act == "mi" or act == "tet"
	var me := _me({"pose": "floor", "anim": "eat" if eat else "idle", "at": Vector3(-0.35, 0.0, 0.62), "yaw": 2.5, "shirt": Color("#efe9da"), "long_sleeve": false})
	if eat:
		me.hold(-1.0, "bowl")
		me.hold(1.0, "sticks")
		_cyl(Vector3(0.1, 0.09, -0.12), 0.2, 0.18, Color("#b9bec2"))
		_ball(Vector3(0.1, 0.17, -0.12), 0.18, Color("#e8c35a") if act == "mi" else Color("#4f7f3c"), Vector3(1, 0.25, 1))
		_steam(Vector3(0.1, 0.3, -0.12), 1.2)
	if o.get("dat", true):
		var d := _actor({"shirt": DAT, "pose": "floor", "anim": "eat" if eat else o.get("dat_anim", "talk"), "at": Vector3(0.85, 0, -0.3), "yaw": -1.1})
		if eat:
			d.hold(-1.0, "bowl")
			d.hold(1.0, "sticks")
	if o.get("bac", false):
		var b := _actor({"shirt": Color("#5b6e58"), "pants": Color("#2a2426"), "female": true, "hair": Color("#8a847c"), "scarf": true, "smile": true, "pose": "floor", "anim": "talk", "at": Vector3(0.22, 0, -0.95), "yaw": 0.1})
		b.hold(1.0, "sticks")
		for k in 3:
			_ball(Vector3(-0.28 + k * 0.1, 0.03, 0.2), 0.045, Color("#f3d79a"), Vector3(1, 1.2, 1))
	if o.get("son", true):
		var s := _actor({"shirt": SON, "pose": "floor", "anim": o.get("son_anim", "phone"), "at": Vector3(-0.55, 0.0, -0.62), "yaw": 0.45, "hair": Color("#5b3a22")})
		if s.anim == "phone":
			s.hold(1.0, "phone")
	_shots = [[Vector3(1.15, 1.5, 2.9), Vector3(0.05, 0.45, -0.35), 47.0],
		[Vector3(1.15, 0.9, 0.95), Vector3(1.8, 0.05, 1.25), 44.0]]
	if act == "do":
		var shoe: bool = o.get("look", "giay") == "giay"
		_shots[1] = [Vector3(1.0, 0.75, 2.1), Vector3(1.8, 0.05, 1.2), 40.0] if shoe else [Vector3(-1.1, 0.95, 2.0), Vector3(-2.15, 0.2, 0.85), 42.0]
	if act == "tet":
		for k in 3:
			_box(Vector3(0.45 + k * 0.17, 0.05, 0.42), Vector3(0.15, 0.07, 0.15), Color("#3f7a35"))
			_box(Vector3(0.45 + k * 0.17, 0.05, 0.42), Vector3(0.155, 0.072, 0.02), Color("#e6d9a4"))
		_omni(Vector3(0.6, 0.9, -0.9), Color("#ffb0a0"), 0.7, 2.0)

func _sleeper(p: Vector3, shirt: Color, blanket: Color, flip: bool = false) -> StageActor:
	## Nằm trên đệm, chân thò khỏi chăn.
	var a := _actor({"hair": Color("#5b3a22") if shirt == SON else Color("#1d1917"), "shirt": shirt, "pants": blanket, "pose": "sleep", "shorts": true, "at": p, "size": 0.98})
	# đầu ở phía gối: xoay để thân nằm dọc theo trục X
	a.rotation.y = -PI * 0.5 if flip else PI * 0.5
	a.position.x += -0.86 * (1.0 if flip else -1.0)
	StageActor.tex = "vai"
	a.blanket = _soft(Vector3.ZERO, Vector3(0.84, 0.4, 1.16), blanket)
	a.blanket.reparent(a, false)
	a.blanket.position = Vector3(0, 0.17, -0.68)
	StageActor.tex = ""
	return a

func _handset(p: Vector3) -> void:
	_phone = Node3D.new()
	_phone.position = p
	_phone.rotation.y = 0.5
	_set.add_child(_phone)
	_box(Vector3.ZERO, Vector3(0.13, 0.018, 0.27), Color("#17181c"), 0.0, _phone)
	_box(Vector3(0, 0.011, 0), Vector3(0.115, 0.004, 0.25), Color("#9fd0ff"), 1.8, _phone)

# ------------------------------------------------------------------ ăn uống
func _com(o: Dictionary) -> void:
	## Quán cơm bụi dưới gầm cầu vượt. o.act: menu | com | mi (bánh mì) | nhin
	var act: String = o.get("act", "menu")
	_ground(Color("#8d8a84"))
	_box(Vector3(0, 0.01, -6.0), Vector3(40, 0.03, 6.0), Color("#4d4a4b"))
	_houses(-11.0, false)
	_box(Vector3(0, 5.2, -1.5), Vector3(40, 0.9, 7.0), Color("#a8a59d"))
	_box(Vector3(0, 5.75, 2.0), Vector3(40, 0.5, 0.25), Color("#b9b6ad"))
	for x in [-5.2, 4.6]:
		_cyl(Vector3(x, 2.4, -2.6), 0.62, 4.9, Color("#b1aea6"))
	# quầy cơm
	_box(Vector3(1.7, 0.45, -1.5), Vector3(1.9, 0.9, 0.7), Color("#3f6e9a"))
	_box(Vector3(1.7, 0.92, -1.5), Vector3(2.0, 0.04, 0.8), Color("#c3c8cc"))
	var foods := [Color("#b5532a"), Color("#4f8a35"), Color("#e8c35a"), Color("#c43a2e"), Color("#8a5a2c"), Color("#f0e8d0")]
	for k in 6:
		var q := Vector3(1.05 + (k % 3) * 0.62, 0.96, -1.66 + (k / 3) * 0.34)
		_box(q, Vector3(0.52, 0.06, 0.28), Color("#dfe3e6"))
		_ball(q + Vector3.UP * 0.03, 0.2, foods[k], Vector3(1.1, 0.3, 0.6))
	_box(Vector3(1.7, 1.95, -1.85), Vector3(2.0, 0.42, 0.05), Color("#c4242c"))
	_text(Vector3(1.7, 1.95, -1.81), "CƠM BỤI CÔ TẤM", 58, Color("#ffe9a8"))
	for x in [0.72, 2.68]:
		_cyl(Vector3(x, 1.05, -1.85), 0.025, 2.1, Color("#7d858c"))
	_actor({"shirt": Color("#a2487a"), "female": true, "at": Vector3(1.75, 0, -2.15), "anim": "cook", "hair": Color("#241c1a")})
	# bàn của mình
	_table(Vector3(-0.35, 0, 0.35), Vector2(0.9, 0.6), 0.56, Color("#2c7bd6"))
	_stool(Vector3(-0.35, 0, -0.3), Color("#d6342b"))
	_stool(Vector3(0.55, 0, 0.35), Color("#d6342b"))
	var eat := act in ["com", "mi"]
	var me := _me({"pose": "stool", "anim": "eat" if act == "com" else ("drink" if act == "nhin" or act == "mi" else "phone"), "at": Vector3(-0.35, 0, -0.3)})
	if act == "com":
		me.hold(-1.0, "bowl")
		me.hold(1.0, "sticks")
	elif act == "menu":
		me.hold(1.0, "phone")
	elif act == "mi":
		StageActor.limb(me.fore[1.0], Vector3(-0.09, -0.29, 0.05), Vector3(0.09, -0.29, 0.05), 0.035, Color("#d89a4a"))
	else:
		me.hold(1.0, "cup")
	if act == "com":
		_bowl(Vector3(-0.5, 0.58, 0.42), Color("#b5532a"))
		_bowl(Vector3(-0.2, 0.58, 0.45), Color("#4f8a35"))
		_bowl(Vector3(-0.05, 0.58, 0.22), Color("#c9d98a"), 0.12)
		_steam(Vector3(-0.05, 0.7, 0.22), 0.7)
	_cyl(Vector3(-0.7, 0.64, 0.3), 0.035, 0.12, Color(0.80, 0.62, 0.25, 0.8))
	# bác tài bàn bên
	_table(Vector3(-2.0, 0, -0.3), Vector2(0.8, 0.55), 0.56, Color("#2c7bd6"))
	var bac := _actor({"shirt": Color("#2b7a6b"), "pose": "stool", "anim": "eat", "hair": Color("#8c8780"), "at": Vector3(-2.0, 0, -0.95), "yaw": 0.25})
	_stool(Vector3(-2.0, 0, -0.95), Color("#2c7bd6"))
	bac.hold(-1.0, "bowl")
	bac.hold(1.0, "sticks")
	_bowl(Vector3(-2.1, 0.58, -0.3), Color("#e8c35a"))
	_bike(Vector3(-3.4, 0, -2.0), 1.9)
	_passing(-5.2)
	_air(Color("#d5dbd8"), Color("#dfe6ee"), 0.62)
	_spot(Vector3(3.5, 5.0, 4.5), Vector3(-0.3, 0.3, -0.5), Color("#fff0d8"), 9.0, 12.0, 34.0)
	_omni(Vector3(-0.5, 2.4, 2.4), Color("#fff3e0"), 0.5, 5.0)
	_shots = [[Vector3(1.05, 1.42, 2.35), Vector3(-0.25, 0.72, -0.45), 46.0]] if not eat else [[Vector3(0.45, 1.12, 1.65), Vector3(-0.4, 0.78, -0.2), 44.0]]

func _passing(z: float) -> void:
	## Vài xe chạy qua phía sau.
	for k in 4:
		var mi := MeshInstance3D.new()
		mi.mesh = Models.scooter([Color("#2a4f9a"), Color("#e8e6e0"), Color("#1d1d1f"), Color("#8a1f3c")][k], true, [Color("#16a085"), Color("#c0392b"), Color("#f1c40f"), Color("#8e44ad")][k])
		var m := ShaderMaterial.new()
		m.shader = Gfx.shader("res://shaders/city.gdshader")
		m.set_shader_parameter("wall_tex_amount", 0.0)
		mi.material_override = m
		mi.layers = L
		_set.add_child(mi)
		var dir := 1.0 if k % 2 == 0 else -1.0
		mi.rotation.y = PI * 0.5 * dir
		_ticks.append(func(t, _d): mi.position = Vector3(dir * (fmod(t * 5.5 + k * 7.0, 28.0) - 14.0), 0, z - 0.9 * (k % 2)))

func _pho(o: Dictionary) -> void:
	## Quán phở vỉa hè chập tối. o.act: menu | pho | mi | nhin
	var act: String = o.get("act", "menu")
	_ground(Color("#6f6a68"))
	_box(Vector3(0, 0.02, -6.5), Vector3(40, 0.03, 6.0), Color("#35343a"))
	_houses(-11.5, true)
	_box(Vector3(1.75, 1.6, -2.3), Vector3(3.6, 3.2, 0.12), Color("#d9c08a"))
	_box(Vector3(1.75, 2.75, -2.2), Vector3(3.2, 0.6, 0.08), Color("#c4242c"), 0.9)
	_text(Vector3(1.75, 2.75, -2.13), "PHỞ BÒ BÀ LỢI", 92, Color("#ffe9a8"))
	_box(Vector3(1.9, 0.45, -1.35), Vector3(1.8, 0.9, 0.7), Color("#b9bec2"))
	_cyl(Vector3(1.45, 1.12, -1.35), 0.3, 0.46, Color("#c9cdd0"))
	_steam(Vector3(1.45, 1.45, -1.35), 2.4)
	for k in 3:
		_cyl(Vector3(2.2 + k * 0.17, 0.98, -1.25), 0.06, 0.05, Color("#f3efe6"), 0.0, 0.11)
	_actor({"shirt": Color("#8e44ad"), "female": true, "scarf": true, "at": Vector3(1.75, 0, -1.95), "anim": "cook"})
	_table(Vector3(-0.4, 0, 0.3), Vector2(0.9, 0.6), 0.56, Color("#c3c8cc"))
	_stool(Vector3(-0.4, 0, -0.35), Color("#2c7bd6"))
	var me := _me({"pose": "stool", "anim": {"pho": "eat", "mi": "eat", "nhin": "drink"}.get(act, "phone"), "at": Vector3(-0.4, 0, -0.35)})
	match act:
		"pho", "mi":
			me.hold(1.0, "sticks")
			_bowl(Vector3(-0.4, 0.58, 0.24), Color("#d9b36a") if act == "pho" else Color("#e8c35a"), 0.17)
			_steam(Vector3(-0.4, 0.75, 0.24), 1.1)
			if act == "pho":
				_bowl(Vector3(-0.08, 0.58, 0.42), Color("#4f8a35"), 0.09)
				_ball(Vector3(-0.68, 0.62, 0.42), 0.035, Color("#c43a2e"))
		"nhin":
			me.hold(1.0, "cup")
		_:
			me.hold(1.0, "phone")
	_table(Vector3(-2.1, 0, -0.5), Vector2(0.8, 0.55), 0.56, Color("#c3c8cc"))
	for q in [[-2.1, -1.1, Color("#3c6e4f"), false], [-2.75, -0.45, Color("#d98a3d"), true]]:
		_stool(Vector3(q[0], 0, q[1]), Color("#d6342b"))
		var g := _actor({"shirt": q[2], "pose": "stool", "female": q[3], "long_hair": q[3], "anim": "eat", "at": Vector3(q[0], 0, q[1]), "yaw": 0.2 if not q[3] else 1.4})
		g.hold(1.0, "sticks")
	_bike(Vector3(-3.6, 0, -2.4), 1.8)
	_passing(-5.6)
	_bulb(Vector3(0.6, 2.35, -0.9))
	_bulb(Vector3(-1.4, 2.45, -0.7))
	_air(Color("#1d2036"), Color("#7079a8"), 0.5)
	_spot(Vector3(0.9, 2.9, 1.2), Vector3(-0.4, 0.5, -0.3), Color("#ffc983"), 6.0, 7.0, 48.0)
	_omni(Vector3(0.6, 2.2, -0.8), Color("#ffb765"), 1.6, 4.5)
	_omni(Vector3(-1.6, 2.2, -0.2), Color("#ffc27a"), 0.9, 4.0)
	_shots = [[Vector3(1.0, 1.42, 2.3), Vector3(-0.2, 0.75, -0.5), 46.0]] if act == "menu" else [[Vector3(0.4, 1.12, 1.6), Vector3(-0.42, 0.78, -0.25), 44.0]]

func _lau(o: Dictionary) -> void:
	## Tất niên ở quán lẩu dê.
	_ground(Color("#7a6f68"))
	_box(Vector3(0, 1.8, -2.6), Vector3(9, 3.6, 0.1), Color("#c98a4e"))
	_box(Vector3(0, 2.85, -2.5), Vector3(4.4, 0.62, 0.08), Color("#1f7f52"), 0.7)
	_text(Vector3(0, 2.85, -2.44), "LẨU DÊ ĐẦU NGÕ", 92, Color("#fff1c4"))
	_table(Vector3(0, 0, 0), Vector2(1.15, 1.0), 0.5, Color("#c3c8cc"))
	_cyl(Vector3(0, 0.56, 0), 0.2, 0.08, Color("#4a4f54"))
	_cyl(Vector3(0, 0.65, 0), 0.23, 0.13, Color("#d5d9dc"))
	_ball(Vector3(0, 0.71, 0), 0.21, Color("#c4622c"), Vector3(1, 0.2, 1))
	for k in 7:
		_ball(Vector3(cos(k * 0.9) * 0.13, 0.735, sin(k * 0.9) * 0.13), 0.035, [Color("#4f8a35"), Color("#8a4a2c"), Color("#e8c35a")][k % 3])
	_steam(Vector3(0, 0.85, 0), 2.0)
	var beer: bool = o.get("beer", true)
	for q in [[Vector3(-0.95, 0, -0.1), 1.45, ME, "me"], [Vector3(0.0, 0, -0.95), 0.0, DAT, "dat"], [Vector3(0.95, 0, -0.1), -1.45, SON, "son"]]:
		_stool(q[0], Color("#d6342b"))
		var a := _actor({"shirt": q[2], "pose": "stool", "anim": "cheers", "smile": true, "at": q[0], "yaw": q[1], "hair": Color("#5b3a22") if q[3] == "son" else Color("#1d1917")})
		a.play("cheers" if o.get("act", "") == "" else "idle")
		a.hold(1.0, "beer" if beer or q[3] != "me" else "cup")
		_join(q[3], a)
		_bowl(q[0] * 0.42 + Vector3(0, 0.52, 0), Color("#b5532a"), 0.08)
	_actor({"shirt": Color("#d98a3d"), "at": Vector3(-2.2, 0, -1.9), "yaw": 0.6, "anim": "idle"})
	_bulb(Vector3(-0.8, 2.3, -0.6))
	_bulb(Vector3(1.0, 2.35, -0.8))
	_quat(Vector3(2.4, 0, -1.9), 1.4)
	_air(Color("#1a1722"), Color("#8a7f98"), 0.45)
	_spot(Vector3(0.4, 3.0, 1.0), Vector3(0, 0.4, -0.2), Color("#ffc27a"), 6.5, 6.0, 55.0)
	_omni(Vector3(0, 1.9, -1.2), Color("#ffb765"), 1.5, 4.5)
	_shots = [[Vector3(0.75, 1.65, 2.35), Vector3(0, 0.75, -0.25), 48.0], [Vector3(-0.35, 1.45, 1.15), Vector3(0.0, 0.85, -0.95), 44.0],
		[Vector3(-0.55, 1.4, 1.25), Vector3(0.85, 0.82, -0.15), 44.0], [Vector3(0.35, 1.55, 1.1), Vector3(0, 0.6, -0.1), 46.0]]

func _tra_da(o: Dictionary) -> void:
	## Quán trà đá đầu ngõ, đêm. o.who = dat | son
	_ground(Color("#6f6a68"))
	_box(Vector3(0, 0.02, -6.5), Vector3(40, 0.03, 6.0), Color("#35343a"))
	_houses(-10.5, true)
	_table(Vector3(0, 0, 0), Vector2(0.55, 0.45), 0.36, Color("#8a6a4a"))
	_cyl(Vector3(0.12, 0.5, -0.06), 0.09, 0.24, Color("#3a7f8c"))
	for x in [-0.12, 0.0]:
		_cyl(Vector3(x, 0.43, 0.08), 0.03, 0.1, Color(0.80, 0.62, 0.25, 0.8), 0.0, 0.038)
	_cyl(Vector3(0.95, 0.35, -1.0), 0.2, 0.7, Color("#d6342b"))
	_text(Vector3(0.95, 0.42, -0.78), "TRÀ ĐÁ", 30, Color("#fff1c4"))
	_actor({"shirt": Color("#6b5a78"), "female": true, "scarf": true, "pose": "crouch", "at": Vector3(1.5, 0.05, -1.05), "yaw": -0.5, "anim": "doze", "hair": Color("#9b958c")})
	_stool(Vector3(-0.62, 0, -0.12), Color("#2c7bd6"))
	_stool(Vector3(0.62, 0, -0.12), Color("#2c7bd6"))
	_join("me", _me({"pose": "stool", "at": Vector3(-0.62, 0, -0.12), "yaw": 0.95, "anim": "drink"}))
	me.hold(1.0, "cup")
	_join(o.get("who", "dat"), _actor({"shirt": DAT if o.get("who", "dat") == "dat" else SON, "pose": "stool", "at": Vector3(0.62, 0, -0.12), "yaw": -0.8, "anim": "talk", "hair": Color("#1d1917") if o.get("who", "dat") == "dat" else Color("#5b3a22")}))
	_cyl(Vector3(-2.2, 2.0, -2.0), 0.06, 4.0, Color("#6b7278"))
	_ball(Vector3(-1.9, 3.9, -2.0), 0.12, Color("#ffcf8e"), Vector3(1.6, 0.6, 1), 5.0)
	_bike(Vector3(-2.7, 0, -1.2), 0.9)
	_passing(-5.6)
	_air(Color("#141a30"), Color("#5f6b9a"), 0.5)
	_spot(Vector3(-1.9, 3.8, 0.6), Vector3(0.1, 0.3, -0.1), Color("#ffbe70"), 8.0, 8.0, 42.0)
	_omni(Vector3(1.0, 1.5, 0.8), Color("#ffb765"), 0.7, 3.2)
	_shots = [[Vector3(0.35, 1.2, 2.2), Vector3(0, 0.62, -0.25), 45.0]]

func _ban_cong(_o: Dictionary) -> void:
	_box(Vector3(0, -0.05, 0), Vector3(3.4, 0.1, 1.6), Color("#8d8a84"))
	_box(Vector3(-1.75, 1.4, -0.4), Vector3(0.1, 2.8, 2.6), Color("#aeb8a6"))
	for k in 18:
		_cyl(Vector3(-1.6 + k * 0.19, 0.5, -0.75), 0.012, 1.0, Color("#3a3f44"))
	_box(Vector3(0, 1.02, -0.75), Vector3(3.4, 0.05, 0.07), Color("#3a3f44"))
	for k in 26:
		var h := rng.randf_range(3.0, 11.0)
		var x := rng.randf_range(-16, 16)
		var z := rng.randf_range(-22, -8)
		_box(Vector3(x, h * 0.5 - 6.0, z), Vector3(2.4, h, 2.0), Color("#262b3f").lightened(rng.randf() * 0.08))
		for w in 3:
			if rng.randf() < 0.6:
				_box(Vector3(x + rng.randf_range(-0.8, 0.8), h - 6.7 - w * 1.2, z + 1.02), Vector3(0.45, 0.6, 0.04), Color("#ffce7a"), 1.4)
	var s := _actor({"shirt": SON, "at": Vector3(0.42, 0, -0.42), "yaw": -0.5, "anim": "smoke", "hair": Color("#5b3a22")})
	s.hold(1.0, "cig")
	_me({"at": Vector3(-0.5, 0, -0.38), "yaw": 0.75, "shirt": Color("#efe9da")})
	_cyl(Vector3(-1.35, 0.15, -0.4), 0.13, 0.3, Color("#8a4a2a"))
	_ball(Vector3(-1.35, 0.5, -0.4), 0.24, Color("#3e6b3a"))
	_air(Color("#1a2140"), Color("#6c78b0"), 0.55)
	_spot(Vector3(-1.2, 2.7, 1.4), Vector3(0.2, 0.9, -0.4), Color("#ffd6a0"), 4.0, 6.0, 40.0)
	_omni(Vector3(1.6, 1.8, 0.4), Color("#8fb0ff"), 0.8, 3.5)
	_shots = [[Vector3(0.1, 1.5, 2.1), Vector3(0, 1.12, -0.6), 48.0]]

# ------------------------------------------------------------------ gọi về nhà
func _que(o: Dictionary) -> void:
	## Bếp củi ở quê. o.who = me | em; o.call = đang gọi video (lệch khung cho màn hình điện thoại)
	var south: bool = Hometowns.region(Game.s.get("home", "")) == 2
	_ground(Color("#7d5f45"), 12.0)
	_box(Vector3(0, 1.5, -1.9), Vector3(6, 3.0, 0.1), Color("#b98d5c"))
	for k in 9:
		_box(Vector3(-2.7 + k * 0.68, 1.5, -1.83), Vector3(0.05, 3.0, 0.05), Color("#8a6238"))
	for k in 3:
		_cyl(Vector3(0.95 + cos(k * 2.1) * 0.24, 0.1, -1.0 + sin(k * 2.1) * 0.24), 0.07, 0.2, Color("#6b4632"))
	_cyl(Vector3(0.95, 0.42, -1.0), 0.33, 0.46, Color("#2e2b2a"))
	_cyl(Vector3(0.95, 0.67, -1.0), 0.34, 0.04, Color("#4a4644"))
	_steam(Vector3(0.95, 0.85, -1.0), 2.4)
	var fire: Array[MeshInstance3D] = []
	for k in 5:
		fire.append(_cyl(Vector3(0.95 + (k - 2) * 0.09, 0.12, -0.78), 0.05, 0.22, Color("#ff9a2e"), 3.0, 0.0))
	var fl := _omni(Vector3(0.9, 0.4, -0.55), Color("#ff9440"), 2.0, 3.2)
	_ticks.append(func(t, _d):
		for i in fire.size(): fire[i].scale.y = 0.8 + 0.4 * absf(sin(t * 7.0 + i * 1.9))
		fl.light_energy = 1.9 + sin(t * 9.0) * 0.25 + sin(t * 23.0) * 0.12)
	for k in 5:      # bánh treo / xếp
		_box(Vector3(-1.3 + (k % 3) * 0.22, 0.12 + (k / 3) * 0.17, -1.4), Vector3(0.2, 0.15, 0.2), Color("#3f7a35"))
	if south:
		for k in 4:
			var b := _cyl(Vector3(-1.6 + k * 0.17, 1.9, -1.65), 0.055, 0.42, Color("#3f7a35"))
			b.rotation.z = 0.05 * (k - 1.5)
	var mom := {"shirt": Color("#7a4a6a"), "pants": Color("#2a2426"), "female": true, "long_hair": true, "smile": true, "hair": Color("#3a3230")}
	var kid := {"shirt": Color("#e8607a"), "female": true, "long_hair": true, "smile": true, "size": 0.8}
	if o.get("who", "me") == "me":
		_actor({"at": Vector3(0, 0.0, 0.0), "pose": "stool", "anim": "talk", "yaw": 0.06}.merged(mom))
		_stool(Vector3(0, 0, 0), Color("#8a6a4a"))
		_shots = [[Vector3(0.05, 1.08, 1.45), Vector3(0.0, 0.92, 0.0), 48.0]]
	elif o.who == "em":
		var a := _actor({"at": Vector3(0, 0, 0.1), "anim": "show"}.merged(kid))
		a.hold(1.0, "paper")
		_actor({"at": Vector3(-0.72, 0, -1.0), "pose": "stool", "anim": "cough", "shirt": Color("#54616b"), "hair": Color("#8c8780"), "yaw": 0.4})
		_stool(Vector3(-0.72, 0, -1.0), Color("#8a6a4a"))
		_shots = [[Vector3(0.0, 1.12, 1.75), Vector3(0.0, 0.92, 0.0), 48.0]]
	elif o.who == "bo":
		_actor({"at": Vector3(0, 0.0, 0.0), "pose": "stool", "anim": "talk", "yaw": 0.08, "shirt": Color("#cfc8b8") if south else Color("#54616b"), "pants": Color("#2a2426"), "hair": Color("#8c8780")})
		_stool(Vector3(0, 0, 0), Color("#8a6a4a"))
		_shots = [[Vector3(0.05, 1.12, 1.35), Vector3(0.0, 0.95, 0.0), 46.0]]
	else:
		# về tới nhà
		_actor({"at": Vector3(-0.15, 0, -0.45), "anim": "wave", "yaw": 0.1}.merged(mom))
		_actor({"at": Vector3(-0.72, 0, 0.0), "anim": "wave", "yaw": 0.35}.merged(kid))
		_actor({"at": Vector3(0.42, 0, -0.35), "shirt": Color("#cfc8b8") if south else Color("#54616b"), "hair": Color("#8c8780"), "yaw": -0.2})
		_me({"at": Vector3(0.62, 0, 0.95), "yaw": PI + 0.35, "anim": "idle"})
		_box(Vector3(0.62, 0.95, 1.18), Vector3(0.36, 0.46, 0.2), Color("#2c4a78"))
		_dao(Vector3(-1.7, 0, -0.9), 1.6, 60)
		if Game.flag("bring_son"):
			_actor({"at": Vector3(1.25, 0, 0.55), "yaw": PI + 0.75, "shirt": SON, "hair": Color("#5b3a22"), "anim": "wave"})
		_shots = [[Vector3(-0.3, 1.6, 2.6), Vector3(0, 0.95, -0.3), 50.0]]
	_air(Color("#2a1c14"), Color("#c9a888"), 0.5)
	_spot(Vector3(-1.2, 2.6, 1.8), Vector3(0, 0.8, 0), Color("#ffe2b8"), 4.5, 6.0, 42.0)
	if o.get("call", false):
		cam.h_offset = 0.37

# ------------------------------------------------------------------ đi chơi, đi chợ, giao thừa
func _san_bong(o: Dictionary) -> void:
	_ground(Color("#4f8a3f"), 60.0)
	for z in [-9.0, 1.5]:
		_box(Vector3(0, 0.01, z), Vector3(24, 0.02, 0.1), Color("#f1f4ec"))
	_box(Vector3(0, 0.01, -4.0), Vector3(0.1, 0.02, 11.0), Color("#f1f4ec"))
	for x in [-1.8, 1.8]:
		_cyl(Vector3(x, 1.0, -9.2), 0.05, 2.0, Color("#f4f4f2"))
	_box(Vector3(0, 2.0, -9.2), Vector3(3.7, 0.09, 0.09), Color("#f4f4f2"))
	_houses(-16.0, false, 30.0)
	if o.get("act", "") == "sut":
		_san_sut(o)
		return
	var ball := _ball(Vector3.ZERO, 0.12, Color("#f7f7f4"))
	_ticks.append(func(t, _d): ball.position = Vector3(sin(t * 0.9) * 2.2, 0.12 + absf(sin(t * 2.7)) * 0.5, -2.0 + cos(t * 0.7) * 1.4))
	for k in 7:
		var c := ME if k == 0 else (Color("#e8711a") if k < 4 else Color("#f4f4f2"))
		var a := _actor({"shirt": c, "pants": Color("#1e3799"), "shorts": true, "long_sleeve": false, "anim": "run"})
		_ticks.append(func(t, _d):
			var p := Vector3(sin(t * 0.9 - 0.35 - k * 0.5) * (1.6 + k * 0.45), 0, -2.0 + cos(t * 0.7 - k * 0.9) * (1.0 + k * 0.4))
			var v := p - a.position
			a.position = p
			if v.length() > 0.001: a.rotation.y = lerp_angle(a.rotation.y, atan2(v.x, v.z), 0.15))
	_air(Color("#cfe0e6"), Color("#dfe8ee"), 0.7)
	_spot(Vector3(5, 9, 5), Vector3(0, 0, -2), Color("#fff0d0"), 14.0, 20.0, 40.0)
	_shots = [[Vector3(1.0, 1.9, 4.6), Vector3(0, 0.7, -2.2), 52.0]]

func _san_sut(o: Dictionary) -> void:
	## Một tình huống trước khung thành: mình ở gần máy, anh Cường bên phải, thủ môn trong gôn.
	for k in 10:      # lưới
		_cyl(Vector3(-1.8 + k * 0.4, 1.0, -9.75), 0.008, 2.0, Color("#e8ece8"))
		_box(Vector3(0, 0.1 + k * 0.21, -9.75), Vector3(3.6, 0.012, 0.012), Color("#e8ece8"))
	_ball_n = _ball(Vector3(0.0, 0.13, -4.7), 0.13, Color("#f7f7f4"))
	var kit := {"pants": Color("#1e3799"), "shorts": true, "long_sleeve": false}
	_join("me", _actor(kit.merged({"shirt": ME, "at": Vector3(0.62, 0, -4.0), "yaw": PI + 0.5, "anim": "idle"})))
	_join("cuong", _actor(kit.merged({"shirt": Color("#e8711a"), "at": Vector3(2.3, 0, -5.6), "yaw": -2.4, "anim": "run", "hair": Color("#6b655e")})))
	_join("gon", _actor(kit.merged({"shirt": Color("#e8c52a"), "at": Vector3(0, 0, -9.0), "yaw": 0.0, "anim": "idle"})))
	var i: int = o.get("luot", 0)
	for q in [[Vector3(-1.5 + i * 0.3, 0, -6.6), 0.4], [Vector3(1.5 - i * 0.4, 0, -7.4), -0.3], [Vector3(-2.6, 0, -4.8), 1.0]]:
		_actor(kit.merged({"shirt": Color("#f4f4f2"), "at": q[0], "yaw": q[1], "anim": "run"}))
	_air(Color("#cfe0e6"), Color("#dfe8ee"), 0.7)
	_spot(Vector3(5, 9, 0), Vector3(0, 0, -6), Color("#fff0d0"), 14.0, 22.0, 45.0)
	_shots = [[Vector3(-0.35, 2.0, -0.9), Vector3(0.12, 0.45, -8.0), 46.0], [Vector3(-2.2, 1.5, -6.2), Vector3(0.6, 0.8, -9.0), 55.0]]

func shoot(dir: int, keeper: int, how: String) -> void:
	## Bóng bay về góc dir; how: vao, do (thủ môn bắt), ra (vọt xà).
	var g: StageActor = cast.gon
	await get_tree().create_timer(0.18, true, false, true).timeout
	Sfx.play("thud", 0.0, 1.5)
	g.set_meta("side", float(keeper if how != "do" else dir))
	g.play("dive")
	var to := Vector3(dir * 1.35, 0.55, -9.6)
	if how == "do":
		to = Vector3(dir * 0.95, 0.75, -8.75)
	elif how == "ra":
		to = Vector3(dir * 2.2 + 0.4, 4.2, -14.0)
	var tw := create_tween()
	tw.tween_property(_ball_n, "position", to, 0.55)
	await tw.finished
	await get_tree().create_timer(0.7, true, false, true).timeout

func pass_ball(into: bool) -> void:
	## Chuyền cho anh Cường, anh ấy sút.
	var c: StageActor = cast.cuong
	Sfx.play("thud", -4.0, 1.7)
	var tw := create_tween()
	tw.tween_property(_ball_n, "position", c.position + Vector3(-0.15, 0.12, -0.5), 0.6)
	await tw.finished
	c.rotation.y = PI + 0.3
	c.play("kick")
	if into:
		await shoot(-1, 1, "vao")
	else:
		var t2 := create_tween()
		t2.tween_property(c, "rotation:y", c.rotation.y + TAU, 0.7)
		await t2.finished
	c.play("idle")
	c.set_meta("base", "idle")

func _cho_hoa(o: Dictionary) -> void:
	var picking: bool = o.get("act", "") == "chon"
	_ground(Color("#8d8078"))
	_houses(-9.0, false)
	for k in 9:
		if k % 2 == 0:
			_dao(Vector3(-4.0 + k, 0, -2.4 - (k % 3) * 0.4), 1.9, 48)
		else:
			_quat(Vector3(-4.0 + k, 0, -2.2), 1.5)
	_dao(Vector3(-2.3, 0, 0.1), 1.6, 48)
	_quat(Vector3(2.3, 0, 0.0), 1.3)
	_join("chohoa", _actor({"shirt": Color("#6b5a78"), "female": true, "non": true, "at": Vector3(1.25, 0, -1.2), "yaw": -0.5, "anim": "idle"}))
	var s := _actor({"smile": true, "shirt": SON, "at": Vector3(0.0, 0, -0.35), "yaw": 0.25, "hair": Color("#5b3a22"), "anim": "idle" if picking else "still"})
	_join("son", s)
	if not picking:
		s._set_arm(1.0, 48.0, -14.0, 62.0)
		s._set_arm(-1.0, 48.0, -14.0, 62.0)
		var big: float = {"be": 0.95, "nu": 1.1, "the": 1.6}.get(o.get("canh", "be"), 0.95)
		_dao(Vector3(0.08, 0.72, 0.0), big, int(34 * big))
	_join("dat", _actor({"shirt": DAT, "at": Vector3(-0.82, 0, -0.5), "yaw": 0.8, "anim": "idle"}))
	_join("me", _me({"at": Vector3(0.72, 0, 0.0), "yaw": -0.9, "anim": "stand" if o.has("act") else "idle"}))
	me.set_meta("pose", "stand")
	bounds = Rect2(-2.0, -1.35, 4.1, 2.4)
	for x in [-3.0, 0.0, 3.0]:
		_ball(Vector3(x, 2.9, -1.4), 0.2, Color("#d8262e"), Vector3(1, 0.8, 1), 0.5)
	_air(Color("#dcd8cc"), Color("#e6e4de"), 0.65)
	_spot(Vector3(3, 5, 4), Vector3(0, 0.4, -0.6), Color("#fff0d8"), 9.0, 12.0, 38.0)
	_shots = [[Vector3(0.4, 1.6, 3.1), Vector3(0, 0.95, -0.6), 50.0]]

func _xe_khach(_o: Dictionary) -> void:
	## Ghế cạnh cửa kính, đèn đường trôi qua.
	_box(Vector3(0, -0.05, 0), Vector3(4, 0.1, 6), Color("#3a3f48"))
	_box(Vector3(-1.05, 0.45, 0), Vector3(0.08, 0.9, 6), Color("#8f3a3a"))
	_box(Vector3(-1.05, 2.15, 0), Vector3(0.08, 0.7, 6), Color("#c9c3b6"))
	for k in 4:
		_box(Vector3(-1.05, 1.35, -2.4 + k * 1.6), Vector3(0.1, 0.95, 0.1), Color("#c9c3b6"))
	_box(Vector3(-1.03, 1.35, 0), Vector3(0.01, 0.95, 6), Color(0.45, 0.6, 0.8, 0.18))
	for z in [-1.8, -0.62, 0.55]:
		for x in [-0.55, 0.05]:
			_box(Vector3(x, 0.42, z + 0.05), Vector3(0.52, 0.16, 0.52), Color("#2c4a78"))
			_box(Vector3(x, 0.86, z - 0.24), Vector3(0.52, 0.85, 0.14), Color("#35588e"))
			_box(Vector3(x, 1.3, z - 0.22), Vector3(0.42, 0.16, 0.12), Color("#f0ece0"))
	var me := _me({"pose": "stool", "at": Vector3(-0.58, 0.1, 0.6), "anim": "doze"})
	me.head.rotation.z = 0.3
	me._set_arm(1.0, 30.0, -20.0, 70.0)
	me._set_arm(-1.0, 30.0, -20.0, 70.0)
	_ball(Vector3(-0.56, 0.72, 0.92), 0.15, Color("#ff8a1d"), Vector3(1, 0.85, 1.1))
	_actor({"pose": "stool", "at": Vector3(0.05, 0.1, -0.57), "anim": "doze", "shirt": Color("#6b5a78"), "female": true, "scarf": true})
	var lamps: Array = []
	for k in 7:
		lamps.append(_ball(Vector3(-5, 2.6, 0), 0.12, [Color("#ffce7a"), Color("#ff8a5a"), Color("#ffe9c0")][k % 3], Vector3.ONE, 5.0))
	var pass_l := _omni(Vector3(-1.8, 1.8, 0), Color("#ffce7a"), 1.4, 3.5)
	_ticks.append(func(t, _d):
		for i in lamps.size(): lamps[i].position = Vector3(-4.0 - (i % 3) * 2.0, 1.6 + (i % 2) * 0.8, 9.0 - fmod(t * 7.0 + i * 2.6, 18.0))
		pass_l.position.z = 4.0 - fmod(t * 5.0, 8.0))
	_air(Color("#101628"), Color("#7484b8"), 0.42)
	_spot(Vector3(0.8, 2.6, 2.0), Vector3(-0.4, 0.8, 0.5), Color("#cfdcff"), 2.6, 5.0, 40.0)
	_shots = [[Vector3(0.75, 1.32, 2.35), Vector3(-0.62, 0.92, 0.4), 46.0]]

func _phao_hoa(_o: Dictionary) -> void:
	## Dừng xe bên hồ, pháo hoa.
	_box(Vector3(0, -0.05, 2.0), Vector3(40, 0.1, 6), Color("#5d5a5c"))
	_box(Vector3(0, 0.12, -1.0), Vector3(40, 0.3, 0.2), Color("#8d8a84"))
	_box(Vector3(0, -0.3, -20), Vector3(80, 0.1, 38), Color("#131c38"))
	for k in 24:
		_box(Vector3(-24 + k * 2.1, rng.randf_range(0.8, 2.2), -34), Vector3(1.9, rng.randf_range(2.5, 6.0), 1), Color("#1e2338"))
	_box(Vector3(5.0, 0.6, -18), Vector3(1.6, 1.8, 1.6), Color("#8a8372"))
	_box(Vector3(5.0, 1.9, -18), Vector3(1.0, 1.0, 1.0), Color("#8a8372"), 0.25)
	_cyl(Vector3(5.0, 2.7, -18), 0.75, 0.7, Color("#6f695b"), 0.0, 0.0)
	_bike(Vector3(-0.9, 0, 0.55), -1.9)
	_me({"at": Vector3(0.05, 0, 0.2), "yaw": PI - 0.25, "anim": "still"}).hold(1.0, "phone")
	for q in [[-2.6, Color("#c0392b"), false], [-3.1, Color("#8e44ad"), true], [2.4, Color("#16a085"), true], [3.0, Color("#34495e"), false]]:
		_actor({"at": Vector3(q[0], 0, 0.0), "shirt": q[1], "female": q[2], "long_hair": q[2], "yaw": PI, "anim": "still"})
	var glow := _omni(Vector3(0, 6, -3), Color.WHITE, 0.0, 16.0)
	var cols := [Color("#ff5a4a"), Color("#ffd24a"), Color("#5ad7ff"), Color("#ff7ad1"), Color("#8dff7a")]
	for k in 5:
		var fw := CPUParticles3D.new()
		fw.amount = 90
		fw.lifetime = 1.9
		fw.one_shot = true
		fw.emitting = false
		fw.explosiveness = 0.97
		fw.spread = 180.0
		fw.gravity = Vector3(0, -2.2, 0)
		fw.initial_velocity_min = 4.5
		fw.initial_velocity_max = 6.5
		fw.damping_min = 1.6
		fw.damping_max = 2.2
		fw.scale_amount_curve = _fall_curve()
		var m := SphereMesh.new()
		m.radius = 0.09
		m.height = 0.18
		m.radial_segments = 6
		m.rings = 3
		m.material = StageActor.mat(cols[k], 4.0)
		fw.mesh = m
		fw.layers = L
		_set.add_child(fw)
		var st := {"next": 0.4 + k * 0.75}
		_ticks.append(func(t, d):
			glow.light_energy = maxf(0.0, glow.light_energy - d * 1.2)
			if t > st.next:
				st.next = t + 3.4 + randf()
				fw.position = Vector3(randf_range(-9, 9), randf_range(8, 12), -22)
				fw.restart()
				glow.light_color = cols[k]
				glow.light_energy = 1.8
				Sfx.play("bump", -16.0, 0.7))
	_air(Color("#0c1024"), Color("#6a76ac"), 0.5)
	_omni(Vector3(2.2, 2.6, 2.4), Color("#ffce8a"), 1.1, 5.0)
	_shots = [[Vector3(0.7, 1.5, 3.6), Vector3(0.1, 2.5, -4.0), 58.0]]

func _fall_curve() -> Curve:
	var c := Curve.new()
	c.add_point(Vector2(0, 1))
	c.add_point(Vector2(0.6, 0.8))
	c.add_point(Vector2(1, 0))
	return c

# ------------------------------------------------------------------ các kết riêng
func _vien(_o: Dictionary) -> void:
	## Phòng bệnh: mình nằm giường, bạn cùng phòng ngồi cạnh.
	StageActor.tex = "gach"
	_box(Vector3(0, -0.05, 0.4), Vector3(5.6, 0.1, 5.0), Color("#c8d2cf"))
	StageActor.tex = "vua"
	_box(Vector3(0, 1.4, -1.9), Vector3(5.6, 2.8, 0.1), Color("#dfe8e2"))
	_box(Vector3(-2.8, 1.4, 0.4), Vector3(0.1, 2.8, 5.0), Color("#d3ded8"))
	_box(Vector3(2.8, 1.4, 0.4), Vector3(0.1, 2.8, 5.0), Color("#d3ded8"))
	StageActor.tex = ""
	_box(Vector3(0, 0.5, -1.84), Vector3(5.6, 1.0, 0.02), Color("#8fbcae"))
	_box(Vector3(1.5, 1.75, -1.83), Vector3(1.1, 0.95, 0.03), Color("#2a3558"), 0.5)
	for x in [-1.3, 1.45]:      # hai giường
		_box(Vector3(x, 0.42, -0.7), Vector3(0.95, 0.08, 2.05), Color("#e6ebee"))
		_soft(Vector3(x, 0.52, -0.7), Vector3(0.9, 0.14, 2.0), Color("#f4f6f6"))
		_box(Vector3(x, 0.72, -1.72), Vector3(0.95, 0.65, 0.05), Color("#b8c4ca"))
		for q in [Vector3(-0.42, 0.2, -0.95), Vector3(0.42, 0.2, -0.95), Vector3(-0.42, 0.2, 0.95), Vector3(0.42, 0.2, 0.95)]:
			_cyl(Vector3(x, 0, -0.7) + q, 0.022, 0.4, Color("#9aa6ad"))
	var a := _sleeper(Vector3(0, 0.6, 0), Color("#a9c6d8"), Color("#e9efe9"))
	a.position = Vector3(-1.3, 0.58, 0.16)
	a.rotation.y = 0.0
	_cyl(Vector3(-0.65, 1.0, -1.3), 0.015, 2.0, Color("#9aa6ad"))      # cọc truyền
	_soft(Vector3(-0.65, 1.85, -1.3), Vector3(0.14, 0.24, 0.06), Color("#dff0f7"))
	StageActor.limb(_set, Vector3(-0.65, 1.72, -1.3), Vector3(-1.0, 0.72, -1.0), 0.006, Color("#cfe4ee"))
	_table(Vector3(-0.35, 0, -0.55), Vector2(0.42, 0.42), 0.62, Color("#cfd6d8"))
	_cyl(Vector3(-0.35, 0.75, -0.55), 0.08, 0.2, Color("#d6553a"))
	_dao(Vector3(0.1, 0.0, -1.55), 1.1, 34)
	for q in [["dat", DAT, Vector3(-0.1, 0, -0.05), -1.35, Color("#1d1917")], ["son", SON, Vector3(-0.35, 0, 0.75), -2.2, Color("#5b3a22")]]:
		_stool(q[2], Color("#2c7bd6"))
		_join(q[0], _actor({"shirt": q[1], "pose": "stool", "at": q[2], "yaw": q[3], "anim": "talk" if q[0] == "dat" else "idle", "hair": q[4]}))
	_air(Color("#1a2230"), Color("#b9c8d6"), 0.5)
	_spot(Vector3(-0.2, 2.7, 0.6), Vector3(-0.8, 0.4, -0.6), Color("#f1f7ff"), 4.6, 6.0, 62.0)
	_omni(Vector3(1.2, 2.0, 1.2), Color("#dfeaff"), 0.8, 4.5)
	_shots = [[Vector3(1.0, 1.95, 1.9), Vector3(-0.85, 0.65, -0.65), 47.0]]

func _phuong(o: Dictionary) -> void:
	## Phòng trực công an phường; o.cua: hai anh công an đứng ngoài hành lang khu trọ.
	var blue := Color("#3b5a3c")      # sắc phục
	if o.get("cua", false):
		_box(Vector3(0, -0.05, 0), Vector3(7, 0.1, 3.4), Color("#8d8a84"))
		StageActor.tex = "vua"
		_box(Vector3(0, 1.4, -1.5), Vector3(7, 2.8, 0.1), Color("#c3ccb8"))
		StageActor.tex = "go"
		for x in [-2.4, 0.5, 2.9]:
			_box(Vector3(x, 1.02, -1.43), Vector3(0.9, 2.04, 0.06), Color("#5e4a38"))
		StageActor.tex = ""
		_text(Vector3(0.5, 1.7, -1.38), "204", 26, Color("#f4efe0"))
		for q in [Vector3(-0.35, 0, 0.0), Vector3(-1.05, 0, 0.12)]:
			var c := _actor({"shirt": blue, "pants": blue.darkened(0.15), "at": q, "yaw": 1.35, "anim": "talk" if q.x > -0.5 else "idle"})
			_ball(c.head.global_position - global_position + Vector3(0, 0.3, 0), 0.17, blue.darkened(0.2), Vector3(1, 0.32, 1.05))
		_me({"at": Vector3(0.62, 0, -0.35), "yaw": -1.2, "shirt": Color("#efe9da"), "long_sleeve": false})
		_air(Color("#0d1120"), Color("#6c78a0"), 0.45)
		_spot(Vector3(0.0, 2.7, 0.8), Vector3(0, 0.8, -0.3), Color("#ffe2b0"), 5.0, 6.0, 52.0)
		_shots = [[Vector3(0.2, 1.55, 2.9), Vector3(-0.1, 1.0, -0.2), 46.0]]
		return
	StageActor.tex = "gach"
	_box(Vector3(0, -0.05, 0.4), Vector3(5.0, 0.1, 4.6), Color("#b9a98e"))
	StageActor.tex = "vua"
	_box(Vector3(0, 1.4, -1.8), Vector3(5.0, 2.8, 0.1), Color("#ece3c8"))
	_box(Vector3(-2.5, 1.4, 0.4), Vector3(0.1, 2.8, 4.6), Color("#e2d8bb"))
	_box(Vector3(2.5, 1.4, 0.4), Vector3(0.1, 2.8, 4.6), Color("#e2d8bb"))
	StageActor.tex = ""
	_box(Vector3(1.35, 1.7, -1.73), Vector3(0.95, 1.0, 0.03), Color("#2a3558"), 0.5)
	_box(Vector3(-0.4, 1.8, -1.73), Vector3(1.5, 0.3, 0.02), Color("#b3272d"))
	_text(Vector3(-0.4, 1.8, -1.71), "PHÒNG TRỰC BAN", 24, Color("#ffe08a"))
	_table(Vector3(0, 0, -0.35), Vector2(1.5, 0.7), 0.74, Color("#8a6238"))
	_box(Vector3(-0.35, 0.76, -0.3), Vector3(0.22, 0.012, 0.3), Color("#f7f4ea"))
	_box(Vector3(0.42, 0.79, -0.3), Vector3(0.17, 0.07, 0.17), Color("#3f7a35"))
	_box(Vector3(0.42, 0.79, -0.3), Vector3(0.175, 0.072, 0.02), Color("#e6d9a4"))
	_cyl(Vector3(0.12, 0.82, -0.45), 0.035, 0.1, Color("#e9e4d6"))
	_stool(Vector3(0, 0, -1.05), Color("#6b5a48"))
	_join("ca", _actor({"shirt": blue, "pants": blue.darkened(0.15), "pose": "stool", "at": Vector3(0, 0.08, -1.05), "anim": "talk"}))
	_stool(Vector3(-0.35, 0, 0.45), Color("#6b5a48"))
	_join("me", _me({"pose": "stool", "at": Vector3(-0.35, 0.08, 0.45), "yaw": PI - 0.35, "anim": "idle"}))
	_dao(Vector3(2.0, 0, -1.3), 1.4, 46)
	_air(Color("#1a1620"), Color("#c9bfa8"), 0.45)
	_spot(Vector3(0, 2.7, 0.4), Vector3(0, 0.6, -0.5), Color("#fff1d0"), 5.0, 6.0, 60.0)
	_shots = [[Vector3(1.5, 1.6, 2.2), Vector3(-0.05, 0.9, -0.5), 46.0]]

func _bai_giua(o: Dictionary) -> void:
	## Nhà nổi bà Lựu ở bãi giữa, dưới bóng cầu Long Biên, đêm giao thừa.
	_box(Vector3(0, -0.45, -16), Vector3(90, 0.1, 40), Color("#16223c"))
	StageActor.tex = "go"
	_box(Vector3(0, -0.05, 0.3), Vector3(5.2, 0.12, 4.2), Color("#8a6a48"))
	for x in [-2.4, 2.4]:
		_cyl(Vector3(x, 1.15, -1.5), 0.05, 2.4, Color("#6b4e34"))
	_box(Vector3(0, 2.4, -0.7), Vector3(5.4, 0.08, 2.2), Color("#75593c"))
	StageActor.tex = ""
	for k in 13:      # cầu Long Biên phía xa
		var x := -30.0 + k * 5.0
		_box(Vector3(x, 4.2, -26), Vector3(5.0, 0.28, 0.5), Color("#2c3246"))
		StageActor.limb(_set, Vector3(x - 2.5, 4.3, -26), Vector3(x, 7.4 if k % 3 == 1 else 5.8, -26), 0.12, Color("#2c3246"))
		StageActor.limb(_set, Vector3(x, 7.4 if k % 3 == 1 else 5.8, -26), Vector3(x + 2.5, 4.3, -26), 0.12, Color("#2c3246"))
		_ball(Vector3(x, 4.7, -25.6), 0.09, Color("#ffce7a"), Vector3.ONE, 4.0)
		if k % 3 == 0:
			_box(Vector3(x, 1.8, -26), Vector3(1.0, 4.8, 1.2), Color("#262b3c"))
	_table(Vector3(0, 0, 0), Vector2(1.0, 0.75), 0.32, Color("#9a734c"))
	_cyl(Vector3(0, 0.42, -0.02), 0.19, 0.18, Color("#8d9498"))
	_ball(Vector3(0, 0.5, -0.02), 0.17, Color("#6f8f3a"), Vector3(1, 0.22, 1))
	_steam(Vector3(0, 0.6, -0.02), 1.6)
	for q in [Vector3(-0.32, 0.36, 0.18), Vector3(0.32, 0.36, 0.18), Vector3(0.34, 0.36, -0.22)]:
		_bowl(q, Color("#7d9a44"), 0.085)
	_join("lua", _actor({"shirt": Color("#6b4f3a"), "pants": Color("#2a2426"), "female": true, "scarf": true, "smile": true, "hair": Color("#d5d1c8"), "pose": "floor", "at": Vector3(0.05, 0.02, -0.8), "anim": "talk", "size": 0.94}))
	var m := _me({"pose": "floor", "at": Vector3(-0.85, 0.02, 0.15), "yaw": 1.25, "anim": "eat"})
	m.hold(-1.0, "bowl")
	m.hold(1.0, "sticks")
	_join("me", m)
	if o.get("viet", false):
		var v := _actor({"shirt": Color("#1f3d5c"), "hair": Color("#6e6862"), "pose": "floor", "at": Vector3(0.88, 0.02, 0.0), "yaw": -1.25, "anim": "eat"})
		v.hold(-1.0, "bowl")
		_join("viet", v)
	_ball(Vector3(0.9, 2.0, -0.9), 0.09, Color("#ffcf8e"), Vector3.ONE, 5.0)
	var glow := _omni(Vector3(0, 6, -8), Color.WHITE, 0.0, 18.0)
	var bursts: Array = []
	for k in 3:
		var c: Color = [Color("#ff5a4a"), Color("#ffd24a"), Color("#5ad7ff")][k]
		var dots: Array = []
		for i in 26:
			dots.append(_ball(Vector3(0, -50, 0), 0.13, c, Vector3.ONE, 5.0))
		bursts.append({"dots": dots, "c": c, "at": Vector3(-9 + k * 8.0, 12.0 + k % 2 * 2.5, -30)})
	_ticks.append(func(t, _d):
		glow.light_energy *= 0.96
		for k in 3:
			var u := fmod(t + k * 1.3, 3.9)
			var b: Dictionary = bursts[k]
			if u < 0.05:
				glow.light_color = b.c
				glow.light_energy = 1.6
			for i in 26:
				var n: MeshInstance3D = b.dots[i]
				var a := i * 2.399
				var y := 1.0 - 2.0 * (i + 0.5) / 26.0
				var rr := sqrt(1.0 - y * y)
				n.visible = u < 1.8
				n.position = b.at + Vector3(cos(a) * rr, y, sin(a) * rr) * 4.2 * (1.0 - exp(-u * 2.6)) - Vector3(0, u * u * 0.7, 0)
				n.scale = Vector3.ONE * maxf(0.05, 1.0 - u / 1.8))
	_air(Color("#0c1226"), Color("#6a78aa"), 0.5)
	_spot(Vector3(1.0, 2.3, 0.4), Vector3(0, 0.3, -0.1), Color("#ffc57a"), 6.0, 5.0, 60.0)
	_shots = [[Vector3(0.55, 1.35, 3.0), Vector3(0, 0.95, -1.2), 50.0]]
