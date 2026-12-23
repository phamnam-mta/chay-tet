class_name RoadsideSet
extends RefCounted
## Bối cảnh vỉa hè nhìn gần cho các cuộc gặp dọc đường và quán trà đá. Máy quay đứng dưới lòng đường nhìn vào nhà.
## Đồ vật dùng lại RoamProps nhưng xoay nửa vòng: x đổi dấu, phía lòng đường là +Z.

const ME := {"shirt": Color("#e8711a"), "pants": Color("#2f3a4c"), "long_sleeve": true, "shoes": Color("#2a2320")}

## Ai có mặt trong cuộc gặp: khóa -> kiểu người. "npc" là người đang nói chuyện với mình.
const PEOPLE := {
	"vi_roi": {"npc": {"shirt": "#f4f1ea", "pants": "#27406b", "female": true, "long_hair": true, "size": 0.86, "at": [-0.35, 0.05], "yaw": 0.5}},
	"xe_tuot_xich": {"npc": {"shirt": "#3f8f6b", "pose": "crouch", "anim": "cook", "at": [-1.05, 0.85], "yaw": 3.0}},
	"ba_nuoc": {"npc": {"shirt": "#6b5a78", "female": true, "non": true, "hair": "#c9c5bd", "pose": "stool", "at": [-1.0, -0.62], "yaw": 0.2}},
	"co_tuong": {"npc": {"shirt": "#5b6e58", "hair": "#c9c5bd", "pose": "stool", "at": [-0.35, 0.0], "yaw": -1.57, "anim": "idle"},
		"b": {"shirt": "#6d6f73", "hair": "#d8d4cc", "bald": true, "pose": "stool", "at": [-2.45, 0.0], "yaw": 1.57},
		"c": {"shirt": "#7a4a2c", "hair": "#c9c5bd", "at": [-1.9, -0.95], "yaw": 0.3}, "d": {"shirt": "#2c6fbb", "hair": "#a9a49b", "at": [-0.85, -0.98], "yaw": -0.3}},
	"ong_do": {"npc": {"shirt": "#8e2f2f", "pants": "#f2f0ea", "pose": "floor", "at": [-1.4, -0.42], "yaw": 0.0, "anim": "write"}},
	"xe_quat": {"npc": {"shirt": "#16a085", "female": true, "at": [-0.62, 0.62], "yaw": -1.57, "anim": "push"}, "b": {"shirt": "#6d5a40", "at": [-0.62, 0.05], "yaw": -1.57, "anim": "push"}},
	"ngo_tat": {"npc": {"shirt": "#f1c40f", "size": 0.66, "at": [-0.7, -0.25], "yaw": -0.6}, "b": {"shirt": "#d65a8a", "female": true, "long_hair": true, "size": 0.62, "at": [-1.5, -0.95], "yaw": 0.1},
		"c": {"shirt": "#2c7bd6", "size": 0.58, "at": [-2.45, -0.3], "yaw": 0.9}, "d": {"shirt": "#5fae5f", "size": 0.64, "pose": "crouch", "at": [-2.0, 0.55], "yaw": 2.4}},
	"ngam_canh": {"npc": {"shirt": "#5b6e58", "hair": "#a9a49b", "at": [-0.85, -0.22], "yaw": 0.25}},
	"hoi_duong": {"npc": {"shirt": "#7d3c98", "pants": "#f2f0ea", "female": true, "hair": "#c9c5bd", "at": [-0.55, -0.05], "yaw": 0.5, "ao_dai": true},
		"b": {"shirt": "#7d3c98", "pants": "#f2f0ea", "female": true, "hair": "#d8d4cc", "at": [-1.25, -0.3], "yaw": 0.3, "ao_dai": true},
		"c": {"shirt": "#7d3c98", "pants": "#f2f0ea", "female": true, "hair": "#a9a49b", "at": [-1.95, -0.1], "yaw": 0.5, "ao_dai": true},
		"d": {"shirt": "#7d3c98", "pants": "#f2f0ea", "female": true, "hair": "#c9c5bd", "at": [-2.6, -0.45], "yaw": 0.6, "ao_dai": true},
		"e": {"shirt": "#7d3c98", "pants": "#f2f0ea", "female": true, "hair": "#b9b4ab", "at": [-3.25, -0.15], "yaw": 0.7, "ao_dai": true}},
	"day_xe_chet": {"npc": {"shirt": "#c0392b", "at": [-1.05, 0.25], "yaw": 0.6}},
	"meo_cot": {"npc": {"shirt": "#d35400", "female": true, "at": [-0.55, 0.0], "yaw": -2.3, "anim": "look_up"}, "b": {"shirt": "#2c6fbb", "at": [-2.6, 0.1], "yaw": 2.4, "anim": "look_up"},
		"c": {"shirt": "#5fae5f", "female": true, "long_hair": true, "size": 0.7, "at": [-3.2, -0.3], "yaw": 2.0, "anim": "look_up"}},
	"quan_ngon": {"npc": {"shirt": "#a2487a", "female": true, "scarf": true, "at": [-1.8, -0.85], "yaw": 0.1, "anim": "cook"}, "b": {"shirt": "#4a5a6a", "hair": "#c9c5bd", "at": [-0.45, -0.55], "yaw": 0.6},
		"c": {"shirt": "#3c6e4f", "pose": "stool", "at": [-3.4, 0.45], "yaw": 3.14, "anim": "eat"}},
}

static func _look(d: Dictionary) -> Dictionary:
	var o := {}
	for k in d:
		var v = d[k]
		if v is String and v.begins_with("#"): v = Color(v)
		o[k] = Vector3(v[0], 0, v[1]) if k == "at" else v
	return o

static func _kit(st: Stage, mesh: Mesh, p: Vector3, yaw: float = 0.0, par: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := ShaderMaterial.new()
	m.shader = Gfx.shader("res://shaders/city.gdshader")
	m.set_shader_parameter("in_street", 0.0)
	m.set_shader_parameter("wall_tex_amount", 0.0)
	mi.material_override = m
	mi.position = p
	mi.rotation.y = yaw
	mi.layers = Stage.L
	(par if par else st._set).add_child(mi)
	return mi

static func _street(st: Stage, light: String, close_houses: bool) -> void:
	## Vỉa hè, dãy nhà phía sau, đồ Tết và ánh sáng theo buổi. light: ngay | chieu | dem
	var night := light == "dem"
	st._ground(Color("#8f877c") if not night else Color("#6f6a68"))
	st._box(Vector3(0, 0.03, 1.72), Vector3(30, 0.16, 0.18), Color("#99958b"))
	st._box(Vector3(0, -0.02, 5.8), Vector3(30, 0.05, 8.0), Color("#45444a"))
	for i in 16:      # mạch gạch vỉa hè
		st._box(Vector3(-7.5 + i, 0.003, -0.8), Vector3(0.02, 0.004, 5.0), Color("#7b746a"))
	for z in [-2.0, -1.0, 0.0, 1.0]:
		st._box(Vector3(0, 0.003, z), Vector3(16, 0.004, 0.02), Color("#7b746a"))
	_row(st, -3.4 if close_houses else -8.5, 0.0, night)
	var z := -2.75 if close_houses else -4.5
	st._dao(Vector3(1.9, 0, z), 1.7)
	st._quat(Vector3(-4.6, 0, z), 1.3)
	for x in [-3.0, 0.2, 3.4]:
		st._ball(Vector3(x, 3.0, z - 0.2), 0.19, Color("#d8262e"), Vector3(1, 0.8, 1), 1.6 if night else 0.4)
	match light:
		"dem":
			st._air(Color("#141a30"), Color("#5f6b9a"), 0.55)
			st._spot(Vector3(1.6, 4.2, 2.6), Vector3(-0.6, 0.4, 0.0), Color("#ffbe70"), 9.0, 9.0, 46.0)
			st._omni(Vector3(-2.2, 2.4, 0.6), Color("#ffb765"), 1.1, 4.5)
		"chieu":
			st._air(Color("#e9c9a2"), Color("#d9c3b4"), 0.62)
			st._spot(Vector3(6, 3.6, 5), Vector3(-0.8, 0.4, -0.4), Color("#ffbf80"), 11.0, 15.0, 40.0)
		_:
			st._air(Color("#dcd8cc"), Color("#e6e4de"), 0.66)
			st._spot(Vector3(3.5, 5.5, 5), Vector3(-0.8, 0.4, -0.4), Color("#fff0d8"), 9.5, 14.0, 42.0)

static func _row(st: Stage, z: float, yaw: float, night: bool, half: float = 9.5) -> void:
	## Dãy nhà ống thật của thành phố (cùng cách dựng, cùng biển hiệu), quay mặt ra phía máy quay.
	var city: CityBuilder = st.get_parent().city
	var kits := [MeshKit.new(), MeshKit.new(), MeshKit.new()]
	var turn := Basis(Vector3.UP, yaw)
	var x := -half
	while x < half - 0.5:
		var w := st.rng.randf_range(3.4, 4.8)
		Houses.build(kits[0], kits[2], Transform3D(turn * Basis(Vector3.UP, PI), turn * Vector3(x + w * 0.5, 0, z)), w, 5.0, "phoco", st.rng, CityMap.Kind.STREET, CityBuilder.PALETTE.phoco, kits[1])
		x += w
	for i in 3:
		if kits[i].is_empty(): continue
		var mi := MeshInstance3D.new()
		mi.mesh = kits[i].to_mesh()
		var m: ShaderMaterial = (city.mat_sign if i == 2 else city.mat_city).duplicate()
		m.set_shader_parameter("night", 1.0 if night else 0.3)
		m.set_shader_parameter("wet", 0.0)
		m.set_shader_parameter("in_street", 0.0)
		mi.material_override = m
		mi.layers = Stage.L
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		st._set.add_child(mi)

static func _person(st: Stage, k: String, d: Dictionary) -> StageActor:
	var o := _look(d)
	if not o.has("shoes"): o.shoes = Color("#3a302a")
	var a := st._actor(o)
	st._join(k, a)
	if o.get("ao_dai", false):
		for s in [-1.0, 1.0]:
			st._box(Vector3(0, -0.22, 0.12 * s), Vector3(0.27, 0.66, 0.02), o.shirt, 0.0, a.torso)
	return a

static func ven_duong(st: Stage, o: Dictionary) -> void:
	## Cuộc gặp dọc đường. o.id: tên cuộc gặp, hoặc "va" (vụ va chạm, o.xe là thứ bị đâm, o.look là người).
	var id: String = o.id
	st.me_look = ME.duplicate()
	_street(st, o.get("light", "ngay"), id != "va")
	st._join("me", st._me(ME.merged({"at": Vector3(2.35, 0, 0.75), "yaw": -1.9, "anim": "stand"})))
	st.me.set_meta("pose", "stand")
	if id == "meo_cot":
		st._bike(Vector3(-1.5, 0, 0.35), 1.5)
	else:
		st._bike(Vector3(2.9, 0, 1.25), -1.35)
	if id == "va":
		_crash(st, o)
	else:
		st.props = _kit(st, RoamProps.build(id, false), Vector3.ZERO, PI)
		for k in PEOPLE[id]:
			_person(st, k, PEOPLE[id][k])
		match id:
			"meo_cot":
				st.cat = _kit(st, RoamProps.cat(), Vector3(-1.7, 2.66, -0.88), PI)
			"quan_ngon":
				st._steam(Vector3(-1.5, 1.4, -0.2), 2.0)
				st._table(Vector3(0.25, 0, 0.75), Vector2(0.6, 0.5), 0.5, Color("#d6342b"))
				st._stool(Vector3(0.25, 0, 0.15), Color("#2c7bd6"))
			"ba_nuoc":
				for i in 2:
					st._box(Vector3(1.75, 0.1 + i * 0.2, -0.75), Vector3(0.5, 0.19, 0.24), Color(0.8, 0.92, 0.97, 0.75))
	st._shots = [[Vector3(0.35, 1.55, 4.2), Vector3(-0.35, 0.85, 0.0), 46.0],
		[Vector3(0.5, 1.4, 2.9), Vector3(-0.55, 0.85, 0.0), 44.0],
		[Vector3(-0.2, 1.35, 3.5), Vector3(-1.5, 0.95, -0.1), 48.0]]
	if id in ["day_xe_chet", "hoi_duong"]:
		st._shots[2] = [Vector3(-0.4, 1.7, 5.4), Vector3(-1.9, 0.8, 0.0), 50.0]
	if id in ["xe_quat", "hoi_duong"]:
		st._shots[0] = [Vector3(-0.1, 1.75, 5.2), Vector3(-1.3, 1.1, 0.0), 47.0]
		st._shots[1] = [Vector3(0.1, 1.7, 4.6), Vector3(-1.1, 0.95, 0.0), 46.0]
	if id == "meo_cot":
		st._shots[2] = [Vector3(-0.3, 1.5, 4.4), Vector3(-1.5, 1.5, -0.4), 50.0]

static func _crash(st: Stage, o: Dictionary) -> void:
	var xe: String = o.get("xe", "bike")
	match xe:
		"bike", "shipper":
			st._bike(Vector3(-1.75, 0.22, 0.65), 0.9)
			(st._set.get_child(st._set.get_child_count() - 1) as Node3D).rotate_object_local(Vector3(0, 0, 1), 1.35)
		"car":
			_kit(st, Models.car(Color("#c9ccd0")), Vector3(-3.2, 0, 0.6), PI * 0.5)
		"bus":
			var k := MeshKit.new()
			Props.bus(k, Vector3.ZERO, 0.0, st.rng)
			_kit(st, k.to_mesh(), Vector3(-4.6, 0, -2.2), PI * 0.5)
		"bagac":
			var k := MeshKit.new()
			k.boxp(Vector3(0, 0.55, 0), Vector3(1.7, 0.08, 1.0), Color("#6d5a40"))
			for x in [-0.55, 0.55]:
				for z in [-0.5, 0.5]:
					k.wheel(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3.ZERO), Vector3(z, 0.3, x), 0.3, 0.07, Color("#1c1c1e"), 12)
			for i in 6:
				k.boxp(Vector3(-0.5 + (i % 3) * 0.5, 0.72 + (i / 3) * 0.28, 0.0), Vector3(0.46, 0.26, 0.7), Color("#b98a52"))
			_kit(st, k.to_mesh(), Vector3(-2.0, 0, -0.2), 0.15)
		"quat":
			st._quat(Vector3(-1.7, 0, 0.1), 1.3)
			for i in 9:
				st._ball(Vector3(-1.4 + st.rng.randf_range(-0.8, 0.8), 0.03, 0.9 + st.rng.randf_range(-0.3, 0.4)), 0.035, Color("#f59a1b"))
		"ganhhang":
			for x in [-1.3, -2.3]:
				st._cyl(Vector3(x, 0.16, 0.45), 0.27, 0.3, Color("#b08a4a"))
				st._ball(Vector3(x, 0.34, 0.45), 0.22, Color("#e9c46a"), Vector3(1, 0.5, 1))
	_person(st, "npc", {"at": [-0.75, 0.1], "yaw": 0.95}.merged(o.get("look", {})))

static func quan_nuoc(st: Stage, o: Dictionary) -> void:
	## Quán trà đá vỉa hè. o.who: thứ tự chủ quán trong ContentQuan, o.light
	st.me_look = ME.duplicate()
	var light: String = o.get("light", "ngay")
	_street(st, light, true)
	var w: Dictionary = ContentQuan.OWNERS[o.get("who", 0)]
	st._bike(Vector3(2.7, 0, 0.9), -1.3)
	# bàn nước: ấm, cốc, lọ kẹo lạc, thùng đá
	st._table(Vector3(-0.35, 0, 0.0), Vector2(0.95, 0.55), 0.4, Color("#8a6a4a"))
	st._cyl(Vector3(-0.62, 0.55, -0.1), 0.1, 0.25, Color("#3a7f8c"))
	st._cyl(Vector3(-0.62, 0.7, -0.1), 0.045, 0.05, Color("#2b5f6a"))
	for i in 4:
		st._cyl(Vector3(-0.38 + i * 0.1, 0.475, 0.12), 0.03, 0.1, Color(0.80, 0.62, 0.25, 0.8), 0.0, 0.038)
	st._cyl(Vector3(0.0, 0.53, -0.12), 0.085, 0.2, Color(0.82, 0.9, 0.9, 0.35))
	st._cyl(Vector3(0.0, 0.5, -0.12), 0.075, 0.13, Color("#c98a45"))
	st._cyl(Vector3(0.0, 0.645, -0.12), 0.088, 0.03, Color("#c4242c"))
	st._cyl(Vector3(-1.45, 0.35, -0.45), 0.21, 0.7, Color("#d6342b"))
	st._text(Vector3(-1.45, 0.42, -0.235), "TRÀ ĐÁ", 30, Color("#fff1c4"))
	st._steam(Vector3(-0.62, 0.78, -0.1), 0.7)
	# ô che
	st._cyl(Vector3(-0.95, 1.2, -0.75), 0.025, 2.4, Color("#9aa0a6"))
	st._cyl(Vector3(-0.95, 2.45, -0.75), 1.5, 0.42, Color("#c4242c") if o.get("who", 0) % 2 == 0 else Color("#2c5f9e"), 0.0, 0.06)
	_person(st, "npc", {"pose": "stool", "at": [-0.55, -0.72], "yaw": 0.35, "anim": "idle"}.merged(w.look))
	st._stool(Vector3(-0.55, 0, -0.72), Color("#d6342b"))
	st._stool(Vector3(0.62, 0, 0.12), Color("#2c7bd6"))
	st._stool(Vector3(-1.55, 0, 0.55), Color("#2c7bd6"))
	_person(st, "khach", {"pose": "stool", "at": [-1.55, 0.55], "yaw": 1.2, "shirt": ["#3c6e4f", "#d98a3d", "#6d6f73", "#8a1f3c"][o.get("who", 0)], "female": o.get("who", 0) == 3, "long_hair": o.get("who", 0) == 3, "anim": "drink"})
	st.cast.khach.hold(1.0, "cup")
	st._join("me", st._me(ME.merged({"at": Vector3(2.0, 0, 0.6), "yaw": -1.7, "anim": "stand"})))
	st.me.set_meta("pose", "stand")
	if light == "dem":
		st._bulb(Vector3(-0.3, 2.05, -0.5))
		st._omni(Vector3(-0.2, 1.9, 0.2), Color("#ffb765"), 1.3, 3.6)
	# phía bên kia đường, cho lúc ngồi ngắm phố
	_row(st, -11.0, PI, light == "dem")
	st._passing(5.4)
	st._shots = [[Vector3(0.55, 1.35, 3.0), Vector3(-0.2, 0.75, -0.1), 46.0], [Vector3(0.0, 1.15, 2.1), Vector3(-0.35, 0.8, -0.4), 42.0], [Vector3(-0.75, 1.3, -1.5), Vector3(1.3, 0.95, 3.5), 54.0]]
