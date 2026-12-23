#== CityLink
static func fill(map) -> void:
	for id in CityMap.LANDMARKS:
		var c = Sys.curb(id)
		if c != null: map.landmark_curb[id] = c
#== Loader
static func instant() -> bool: return false
#== GPS
func setup(m, t, b) -> void:
	map = m
	traffic = t
	bike = b
	b.assist_target = assist_point
func clear() -> void:
	active = false
	route = []
	next_turn_text = ""
	Sys.ribbon([])
func _rebuild_ribbon() -> void:
	if route.size() < 2:
		Sys.ribbon([])
		return
	var c := _closest_on_route(bike.position)
	var pts: Array[Vector3] = [c.q]
	var total := 0.0
	for i in range(c.i + 1, route.size()):
		total += pts[-1].distance_to(route[i])
		pts.append(route[i])
		if total > 380.0: break
	Sys.ribbon(_to_right_lane(pts))
#== Police
func _build(pos: Vector3, dir: Vector3):
	var kit := MeshKit.new()
	var at := Transform3D(Basis(Vector3.UP, atan2(dir.x, dir.z)), pos + Vector3.UP * 0.13)
	var b := Basis()
	pos = Vector3.ZERO
	var khaki := Color("#c9b45a")
	# bàn, ô che, hai người, cọc tiêu
	kit.box(Transform3D(b, pos + Vector3.UP * 0.4), Vector3(1.2, 0.8, 0.6), Color("#e8e2cf"))
	kit.cylinder(pos + b * Vector3(0.5, 0, 0), 0.04, 2.2, Color("#444444"))
	kit.cone(pos + b * Vector3(0.5, 2.1, 0), 1.3, 0.5, Color("#d8c86a"), 8)
	for k in 2:
		var pp: Vector3 = pos + b * Vector3(-0.9 - k * 0.8, 0, 0.6)
		Figure.add(kit, Transform3D(b, pp), {"shirt": khaki, "pants": Color("#8f7f3f"), "shoes": Color("#181818"), "wear": "somi", "cut": "dinh", "q": 9})
		kit.sq(Transform3D(b, pp + Vector3.UP * 1.66), Vector3(0.165, 0.045, 0.175), 0.9, Color("#e9e3c8"), 12, 5)
		kit.sq(Transform3D(b, pp + b * Vector3(0, 1.625, 0.145)), Vector3(0.11, 0.012, 0.07), 0.8, Color("#1c1c1c"), 9, 4)
		# gậy chỉ huy phát sáng
		kit.box(Transform3D(b, pp + b * Vector3(0.28, 0.78, 0.16)), Vector3(0.04, 0.45, 0.04), Color("#ff5a2a"), 1.0)
	for k in 4:
		var cp: Vector3 = pos + b * Vector3(-1.5, 0, -2.0 - k * 1.6)
		kit.cone(cp, 0.22, 0.6, Color("#ff6a1a"), 6)
	var n = Waypoint.new()
	n.parts = [[kit.to_mesh(), at]]
	add_child(n)
	n.set_process(false)
	return n
#== Minimap
func _process(_d: float) -> void: pass
#== Face
static func skin(k, hd: Transform3D, o: Dictionary) -> void:
	var fe: bool = o.get("female", false)
	var old: bool = o.get("older", false)
	var sk: Color = o.get("skin", Color("#e3b896"))
	var lip := Color("#d9666a").lerp(sk, 0.30) if fe and not old else sk.lerp(Color("#b8584e"), 0.42)
	Sys.m_face(k, hd, fe, old, int(o.get("face", 0)) % 4, sk, sk.lerp(Color("#e86f62"), 0.36 if fe else 0.20), lip, sk.lerp(Color("#7a3a2c"), 0.55), o.get("smile", false))
static func ribbon(k, hd, pts, w, th, col, tip, round_c = false) -> void: Sys.m_ribbon(k, hd, pts, w, th, col, tip, round_c)
#== RoomView
static func probe(t: String, _g = null): return t
func setup(t: String, layer: int):
	time = t
	var T: Dictionary = R.TIMES[t]
	_phong_ = {"mesh": "phong", "map": "phong_" + t, "max": T.max * T.gain, "key": T.key, "win": T.win, "win_z": -1.95, "win_box": Rect2(-0.34, 1.08, 0.94, 2.2), "bar": 1.0, "lamp": T.lamp, "lamp_pos": R.LAMP}
	_outside(T, layer)
	var on: float = {"sang": 0.0, "toi": 1.0, "dem": 0.45}[t]
	var k := MeshKit.new()
	var tint := [Color("#ffc56e"), Color("#ff9a5a"), Color("#ffd98f"), Color("#ff7f62")]
	var j := 0
	for p in R.fairy_bulbs():
		k.sq(Transform3D(Basis(), p + Vector3(0, -0.012, 0.004)), Vector3(0.012, 0.018, 0.012), 1.0, tint[j % 4] if on > 0.0 else Color("#e9d8b4"), 8, 5)
		j += 1
	_flat(k, 2.6 * on if on > 0.0 else 0.55, layer)
	k = MeshKit.new()
	k.sq(Transform3D(Basis(), R.LAMP), Vector3(0.042, 0.052, 0.042), 1.0, Color("#ffe3b0") if t == "toi" else Color("#e8e2d2"), 18, 10)
	_flat(k, 5.0 if t == "toi" else (0.7 if t == "sang" else 0.1), layer)
	if t == "sang": _beams(layer)
	return self
func _beams(layer: int) -> void:
	var d: Vector3 = R.SUN.normalized()
	var k := MeshKit.new()
	for i in 9:
		var x := -0.28 + i * 0.1275
		var a := Vector3(x, 1.12, -1.86)
		var b := Vector3(x, 2.14, -1.86)
		var q := [a, b, b + d * ((b.y - 0.05) / -d.y), a + d * ((a.y - 0.05) / -d.y)]
		for z in [0, 1, 2, 0, 2, 3]: k.push(q[z], Vector3.RIGHT, Color(1, 0.86, 0.6, 0.03 if z < 2 else 0.0), Vector2.ZERO)
	var m := StandardMaterial3D.new()
	m.shading_mode = 0
	m.blend_mode = 1
	m.vertex_color_use_as_albedo = true
	var mi := MeshInstance3D.new()
	mi.mesh = k.to_mesh()
	mi.material_override = m
	mi.layers = layer
	add_child(mi)
	var p := CPUParticles3D.new()
	p.amount = 46
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.position = Vector3(0.0, 0.95, -0.6)
	p.emission_shape = 3
	p.emission_box_extents = Vector3(0.7, 0.7, 0.8)
	p.gravity = Vector3(0, -0.002, 0)
	p.direction = Vector3(0.3, 1, 0.2)
	p.spread = 180.0
	p.initial_velocity_min = 0.01
	p.initial_velocity_max = 0.03
	var qm := QuadMesh.new()
	qm.size = Vector2(0.0045, 0.0045)
	var dm := StandardMaterial3D.new()
	dm.shading_mode = 0
	dm.blend_mode = 1
	dm.albedo_color = Color(1, 0.88, 0.62, 0.3)
	qm.material = dm
	p.mesh = qm
	p.layers = layer
	add_child(p)
var _phong_ := {}
var balls_ := []
func _process(_delta: float) -> void:
	var s := []
	var back: Transform3D = global_transform.affine_inverse()
	for a in get_parent().get_children():
		if a is StageActor and a.visible and not a.is_queued_for_deletion() and s.size() <= 23: a.balls(back, s)
	balls_ = s
#== SetView
static func light(ten: String, at: Vector3) -> Dictionary:
	var d: Dictionary = Sets.SETS[ten]
	return {"probe": ten + "_a", "g0": d.G0, "g1": d.G1, "gn": Vector3(d.GN), "origin": at, "key": ten}
func open_set(ten: String, layer: int):
	var d: Dictionary = Sets.SETS[ten]
	var lamp: Array = d.den[0] if not d.den.is_empty() else []
	_phong_ = {"mesh": "canh_" + ten, "map": "canh_%s_a" % ten, "max": d.max * d.gain, "key": d.key, "win": d.get("soi", Vector3.ZERO), "win_z": d.get("soi_z", -9.0), "win_box": Rect2(-9, 0.5, 9, 6), "bar": 0.0,
		"lamp": Vector3(9.0, 6.4, 3.4) if not lamp.is_empty() else Vector3.ZERO, "lamp_pos": lamp[0] if not lamp.is_empty() else Vector3.UP}
	for q in d.den:
		var k := MeshKit.new()
		k.sq(Transform3D(Basis(), q[0]), Vector3(1, 1.2, 1) * q[1], 1.0, q[2], 16, 9)
		_flat(k, q[3], layer)
	return self
#== RoadsideSet
static func _row(st, z: float, _yaw: float, night: bool, half: float = 9.5) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = ArrayMesh.new()
	mi.mesh._res = "nha"
	mi.set_meta("half", half)
	mi.set_meta("night", night)
	mi.set_meta("seed", st.rng.randi() % 1000)
	mi.position = Vector3(0, 0, z)
	mi.layers = 2
	st._set.add_child(mi)
#== Models
static func tet_bike(_dao: bool): return scooter(Color("#6d6f73"), true, Color("#7f5a3a"), Color("#d8c27a"))
static func tricycle(): return scooter(Color("#2a4f9a"), true, Color("#5b6b4a"), Color("#e8e8e8"))
#== Stage
func _leaf_mat():
	var m := ShaderMaterial.new()
	m.shader = Gfx.shader("res://shaders/room_la.gdshader")
	if not StageActor.room.is_empty():
		for q in ["probe", "g0", "g1", "gn", "origin"]: m.set_shader_parameter(q, StageActor.room[q])
	return m
#== sfx
func _loop(path: String): return _tieng("sfx:" + path.get_file())
func _tieng(p: String):
	var s := AudioStream.new()
	s.path = p
	s.len = Sys.a_len(p)
	return s
func _make_noise(a, _b = 0, _c = 0, l = false, _e = false): return _tieng("sfx:mua" if l else "sfx:xoang")
func _make_horn(): return _tieng("sfx:coi")
func _make_thud(a, f = 0.0, _c = 0.0): return _tieng("sfx:thich" if f < 500.0 else "sfx:tich")
func _make_ding(f): return _tieng("sfx:chuong," + ",".join(f.map(func(x): return str(int(x)))))
func _make_buzz(): return _tieng("sfx:rung")
func _make_whistle(): return _tieng("sfx:huyt")
func _make_bark(): return _tieng("sfx:sua")
