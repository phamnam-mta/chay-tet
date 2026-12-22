class_name RoamProps
extends RefCounted
## Hình cho mỗi cuộc gặp dọc đường. Gốc tọa độ là chỗ người gọi đứng, -Z hướng ra lòng đường, X dọc theo phố.

static func build(id: String, people: bool = true) -> ArrayMesh:
	## people = false: bỏ người và con mèo, cảnh diễn gần sẽ đặt nhân vật cử động được vào chỗ đó.
	var k := MeshKit.new()
	var r := RandomNumberGenerator.new()
	r.seed = hash(id)
	var t := Transform3D()
	match id:
		"vi_roi":
			k.boxp(Vector3(0.45, 0.02, -0.7), Vector3(0.22, 0.05, 0.13), Color("#6b3f22"), 0.4)
			k.boxp(Vector3(0.5, 0.055, -0.7), Vector3(0.16, 0.012, 0.08), Color("#6fa3c9"), 0.55)
			_bicycle(k, Vector3(1.6, 0, 0.3), 1.2, Color("#d65a8a"), true)
		"xe_tuot_xich":
			_bicycle(k, Vector3(1.1, 0, -0.1), 1.45, Color("#2f6f8f"), false)
			for i in 9:      # sợi xích nằm dưới đất
				var a := i * 0.7
				k.boxp(Vector3(0.75 + cos(a) * 0.16, 0.015, -0.65 + sin(a) * 0.1), Vector3(0.07, 0.02, 0.025), Color("#2a2622"), a)
			k.boxp(Vector3(1.9, 0.12, -0.5), Vector3(0.34, 0.24, 0.2), Color("#2c7bd6"))
		"ba_nuoc":
			k.cylinder(Vector3(1.0, 0.0, 0), 0.36, 0.5, Color("#8a6a3a"), 10)
			k.cylinder(Vector3(1.0, 0.5, 0), 0.2, 0.44, Color("#c3c9ce"), 14)
			k.cylinder(Vector3(1.0, 0.94, 0), 0.21, 0.04, Color("#9aa1a6"), 14)
			for i in 5:
				k.cylinder(Vector3(0.74 + i * 0.12, 0.5, -0.26), 0.035, 0.1, Color("#dfe8e4"), 7)
			k.boxp(Vector3(1.0, 0.25, -0.37), Vector3(0.6, 0.34, 0.02), Color("#f3ead2"))
			for i in 3:
				_stool(k, Vector3(1.75 + i * 0.5, 0, -0.35 + (i % 2) * 0.55), Color("#2c7bd6"))
		"co_tuong":
			k.boxp(Vector3(1.4, 0.36, 0), Vector3(0.7, 0.05, 0.7), Color("#c79a5b"))
			k.boxp(Vector3(1.4, 0.17, 0), Vector3(0.4, 0.34, 0.4), Color("#7b5a35"))
			for i in 9:
				k.boxp(Vector3(1.1 + i * 0.075, 0.388, 0), Vector3(0.006, 0.004, 0.6), Color("#3a2a1a"))
				k.boxp(Vector3(1.4, 0.388, -0.3 + i * 0.075), Vector3(0.6, 0.004, 0.006), Color("#3a2a1a"))
			for i in 16:
				k.cylinder(Vector3(1.1 + (i * 7 % 9) * 0.075, 0.388, -0.3 + (i * 5 % 9) * 0.075), 0.03, 0.022, Color("#b3202a") if i % 2 else Color("#f0e2c0"), 8)
			for i in 6:
				var a := TAU * i / 6.0
				var p := Vector3(1.4 + cos(a) * 1.05, 0, sin(a) * 1.05)
				if i % 3 == 0:
					_stool(k, p, Color("#d6342b"))
				if people: Props.person(k, p, atan2(-cos(a), -sin(a)) + (PI if i % 3 == 0 else 0.0), r, i % 3 == 0)
		"ong_do":
			k.boxp(Vector3(1.4, 0.02, 0), Vector3(2.0, 0.03, 1.4), Color("#c9a86a"))
			k.boxp(Vector3(1.4, 0.3, -0.1), Vector3(1.2, 0.05, 0.55), Color("#5a3420"))
			for x in [-0.52, 0.52]:
				k.boxp(Vector3(1.4 + x, 0.15, -0.1), Vector3(0.06, 0.28, 0.5), Color("#5a3420"))
			k.boxp(Vector3(1.35, 0.335, -0.1), Vector3(0.36, 0.01, 0.46), Color("#d1202a"))
			for i in 3:
				k.boxp(Vector3(1.3 + i * 0.05, 0.343, -0.2 + i * 0.09), Vector3(0.16, 0.005, 0.03), Color("#1a1512"), i * 0.7)
			k.cylinder(Vector3(1.85, 0.33, -0.05), 0.06, 0.05, Color("#2b2b2b"), 9)
			k.limb(t, Vector3(1.88, 0.37, -0.05), Vector3(1.98, 0.6, 0.0), 0.012, 0.016, Color("#8a5a2a"))
			for i in 4:      # chữ treo trên dây
				var x := 0.7 + i * 0.5
				k.boxp(Vector3(x, 1.5, 0.75), Vector3(0.34, 0.8, 0.012), Color("#d1202a"))
				for j in 3:
					k.boxp(Vector3(x, 1.75 - j * 0.24, 0.74), Vector3(0.16, 0.035, 0.012), Color("#f2c14e"), 0.0)
					k.boxp(Vector3(x + 0.03, 1.72 - j * 0.24, 0.74), Vector3(0.03, 0.15, 0.012), Color("#f2c14e"), 0.0)
			k.wire(Vector3(0.35, 1.93, 0.75), Vector3(2.55, 1.93, 0.75), 0.03, Color("#3a2a20"), 0.012, 4)
			for x in [0.35, 2.55]:
				k.cylinder(Vector3(x, 0, 0.75), 0.025, 1.95, Color("#8a6a3a"), 6)
		"xe_quat":
			var o := Vector3(1.9, 0, -0.5)
			k.boxp(o + Vector3(0, 0.55, 0), Vector3(1.9, 0.08, 1.0), Color("#6d5a40"))
			for x in [-0.6, 0.6]:
				for z in [-0.5, 0.5]:
					k.wheel(Transform3D(Basis(Vector3.UP, PI * 0.5), o), Vector3(z, 0.3, x), 0.3, 0.07, Color("#1c1c1e"), 12)
			k.cylinder(o + Vector3(0, 0.59, 0), 0.42, 0.5, Color("#9c4a2a"), 14)
			var c := o + Vector3(0, 1.95, 0)
			k.tag = 0.9
			for i in 3:
				k.sq(Transform3D(Basis(), c + Vector3(0, -0.35 + i * 0.5, 0)), Vector3(0.85 - i * 0.22, 0.42, 0.85 - i * 0.22), 1.0, Color("#3c7434"), 14, 7)
			k.tag = 0.0
			for i in 60:
				var a := r.randf() * TAU
				var h := r.randf_range(-0.6, 0.85)
				var rad := 0.88 - (h + 0.6) * 0.38
				k.sq(Transform3D(Basis(), c + Vector3(cos(a) * rad, h, sin(a) * rad)), Vector3.ONE * 0.06, 1.0, Color("#f58a1f") if i % 5 else Color("#e9b52a"), 6, 4)
			k.boxp(c + Vector3(0.1, 0.0, -0.9), Vector3(0.16, 0.3, 0.015), Color("#d1202a"))
			if people: Props.person(k, o + Vector3(1.45, 0, 0), -PI * 0.5, r)
		"ngo_tat":
			var chalk := [Color("#f4f1e6"), Color("#f2b6c6"), Color("#a9d3f0"), Color("#f3dd85")]
			for i in 22:     # bản đồ phấn trên vỉa hè
				k.boxp(Vector3(1.5 + r.randf_range(-0.9, 0.9), 0.008, r.randf_range(-0.7, 0.6)), Vector3(r.randf_range(0.2, 0.7), 0.004, 0.035), chalk[i % 4], (i % 4) * PI * 0.25)
			for i in (3 if people else 0):
				var a := i * 2.1 + 0.4
				Figure.add(k, Transform3D(Basis(Vector3.UP, atan2(-cos(a), -sin(a))).scaled(Vector3.ONE * 0.68), Vector3(1.5 + cos(a) * 1.15, 0, sin(a) * 1.0)), {"shirt": chalk[i + 1].darkened(0.25), "female": i == 1, "pose": "stand", "q": 7})
		"ngam_canh":
			for i in 3:
				var a := TAU * i / 3.0
				k.limb(t, Vector3(0.8, 1.2, -0.3), Vector3(0.8 + cos(a) * 0.42, 0, -0.3 + sin(a) * 0.42), 0.018, 0.014, Color("#26262a"))
			k.boxp(Vector3(0.8, 1.3, -0.3), Vector3(0.2, 0.15, 0.12), Color("#1b1b1e"))
			k.limb(t, Vector3(0.8, 1.3, -0.36), Vector3(0.8, 1.3, -0.58), 0.055, 0.06, Color("#2c2c30"), 12)
			k.boxp(Vector3(1.5, 0.18, 0.2), Vector3(0.42, 0.36, 0.26), Color("#5b6e58"))
		"hoi_duong":
			for i in (5 if people else 0):
				Figure.add(k, Transform3D(Basis(Vector3.UP, PI + r.randf_range(-0.4, 0.4)), Vector3(0.85 + i * 0.62, 0, 0.15 + (i % 2) * 0.55)), {"shirt": Color("#7d3c98"), "pants": Color("#f2f0ea"), "female": true, "hair": Color("#c9c5bd"), "pose": "stand", "q": 7})
				for z in [-0.12, 0.12]:      # tà áo dài
					k.boxp(Vector3(0.85 + i * 0.62, 0.66, 0.15 + (i % 2) * 0.55 + z), Vector3(0.27, 0.72, 0.02), Color("#7d3c98"))
			k.cylinder(Vector3(0.4, 0, -0.1), 0.014, 2.1, Color("#c9ccd0"), 6)
			k.boxp(Vector3(0.66, 1.95, -0.1), Vector3(0.5, 0.3, 0.015), Color("#e2b93b"))
		"day_xe_chet":
			var car := Models.car(Color("#e9e4d6"))
			k.add_arrays(car, Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(4.2, -0.13, -1.1)))
			k.box(Transform3D(Basis(Vector3(0, 0, 1), -0.95), Vector3(2.55, 1.25, -1.1)), Vector3(1.0, 0.05, 1.45), Color("#e9e4d6"))
			k.boxp(Vector3(4.3, 1.58, -1.1), Vector3(0.22, 0.18, 0.6), Color("#f2b41c"))
			k.boxp(Vector3(1.2, 0.13, -0.3), Vector3(0.4, 0.26, 0.24), Color("#a82a20"))
		"meo_cot":
			var a := Vector3(1.6, 2.35, 0.9)
			k.boxp(a, Vector3(0.95, 0.62, 0.4), Color("#dcdcd6"))      # cục nóng điều hòa
			k.boxp(a + Vector3(-0.12, 0, -0.205), Vector3(0.52, 0.52, 0.01), Color("#7a7d80"))
			for x in [-0.38, 0.38]:
				k.boxp(Vector3(1.6 + x, 1.0, 0.95), Vector3(0.07, 2.05, 0.07), Color("#6c6f73"))
			if people: _cat(k, a + Vector3(0.1, 0.31, -0.02), Color("#b9793a"))
			for i in (4 if people else 0):
				Props.person(k, Vector3(0.9 + i * 0.62, 0, -0.55 - (i % 2) * 0.35), 0.0, r)
		"quan_ngon":
			var o := Vector3(1.8, 0, 0.2)
			k.boxp(o + Vector3(0, 0.45, 0), Vector3(1.3, 0.9, 0.55), Color("#a9b0b4"))
			k.cylinder(o + Vector3(-0.3, 0.9, 0), 0.24, 0.32, Color("#c7ccd0"), 14)
			k.cylinder(o + Vector3(0.32, 0.9, 0), 0.2, 0.14, Color("#2b2b2b"), 12)
			for i in 3:      # hơi nóng
				k.sq(Transform3D(Basis(), o + Vector3(-0.3 + i * 0.04, 1.4 + i * 0.22, 0)), Vector3.ONE * (0.09 + i * 0.03), 1.0, Color("#f2f2ee"), 7, 5)
			for i in 2:
				var q := o + Vector3(1.6 + i * 1.3, 0, -0.1)
				k.boxp(q + Vector3(0, 0.42, 0), Vector3(0.6, 0.04, 0.6), Color("#d6342b"))
				k.boxp(q + Vector3(0, 0.2, 0), Vector3(0.5, 0.4, 0.5), Color("#b52a22"))
				k.cylinder(q + Vector3(0.1, 0.44, 0), 0.09, 0.07, Color("#f4f1ea"), 10)
				_stool(k, q + Vector3(0, 0, -0.55), Color("#2c7bd6"))
				if people: Props.person(k, q + Vector3(0, 0, -0.55), PI, r, true)
	return k.to_mesh()

static func _stool(k: MeshKit, p: Vector3, c: Color) -> void:
	k.boxp(p + Vector3(0, 0.25, 0), Vector3(0.28, 0.04, 0.28), c)
	for x in [-0.11, 0.11]:
		for z in [-0.11, 0.11]:
			k.boxp(p + Vector3(x, 0.12, z), Vector3(0.04, 0.24, 0.04), c.darkened(0.15))

static func _bicycle(k: MeshKit, p: Vector3, yaw: float, c: Color, basket: bool) -> void:
	var t := Transform3D(Basis(Vector3.UP, yaw), p)
	for z in [-0.52, 0.52]:
		k.wheel(t, Vector3(0, 0.33, z), 0.33, 0.035, Color("#1c1c1e"), 16)
	for s in [[Vector3(0, 0.33, -0.52), Vector3(0, 0.36, -0.08)], [Vector3(0, 0.36, -0.08), Vector3(0, 0.82, -0.2)], [Vector3(0, 0.36, -0.08), Vector3(0, 0.78, 0.36)],
			[Vector3(0, 0.76, -0.18), Vector3(0, 0.82, 0.35)], [Vector3(0, 0.33, 0.52), Vector3(0, 0.98, 0.34)], [Vector3(0, 0.33, -0.52), Vector3(0, 0.78, -0.18)]]:
		k.limb(t, s[0], s[1], 0.018, 0.018, c, 6)
	k.limb(t, Vector3(-0.26, 0.98, 0.3), Vector3(0.26, 0.98, 0.3), 0.014, 0.014, Color("#b9bcc0"), 6)
	k.sq(t * Transform3D(Basis(), Vector3(0, 0.86, -0.21)), Vector3(0.08, 0.04, 0.13), 0.9, Color("#221d1b"), 8, 4)
	if basket:
		k.box(t * Transform3D(Basis(), Vector3(0, 0.84, 0.56)), Vector3(0.34, 0.24, 0.26), Color("#d9dcde"))

static func cat() -> ArrayMesh:
	var k := MeshKit.new()
	_cat(k, Vector3.ZERO, Color("#b9793a"))
	return k.to_mesh()

static func _cat(k: MeshKit, p: Vector3, c: Color) -> void:
	var t := Transform3D(Basis(Vector3.UP, PI), p)
	k.sq(t * Transform3D(Basis(), Vector3(0, 0.14, 0)), Vector3(0.09, 0.15, 0.12), 0.95, c, 10, 6)
	k.sq(t * Transform3D(Basis(), Vector3(0, 0.33, 0.06)), Vector3(0.08, 0.07, 0.075), 0.95, c, 10, 6)
	for x in [-0.045, 0.045]:
		k.limb(t, Vector3(x, 0.38, 0.05), Vector3(x * 1.3, 0.45, 0.045), 0.026, 0.004, c.darkened(0.25), 5)
		k.sq(t * Transform3D(Basis(), Vector3(x * 0.7, 0.34, 0.13)), Vector3.ONE * 0.013, 1.0, Color("#d8e04a"), 6, 4)
		k.limb(t, Vector3(x, 0.14, 0.09), Vector3(x, 0.0, 0.12), 0.028, 0.026, c, 6)
	k.limb(t, Vector3(0.02, 0.04, -0.1), Vector3(0.24, 0.02, -0.02), 0.026, 0.02, c.darkened(0.2), 6)
	k.limb(t, Vector3(0.24, 0.02, -0.02), Vector3(0.3, -0.16, 0.04), 0.02, 0.014, c.darkened(0.2), 6)
