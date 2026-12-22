extends "res://tools/hang_show.gd"
## Quay hình cho video giới thiệu, lưu từng khung JPG 30 hình/giây:
## godot --fixed-fps 30 --resolution 1920x1080 -- --gfx=2 --trailer=<thư mục> --clip=<tên,tên>
var clean := true            # giấu hết chữ, đồng hồ, bản đồ

func _ready() -> void:
	RenderingServer.frame_pre_draw.connect(func():
		for l in m.find_children("*", "CanvasLayer", true, false):
			if m.stage.is_ancestor_of(l): continue
			if clean: l.visible = false
			elif l != m.screens and l != m.loader: l.visible = true)

func ticks(k: int) -> void:
	for i in k: await get_tree().process_frame

func rec(name: String, sec: float, each: Callable = Callable()) -> void:
	DirAccess.make_dir_recursive_absolute(dir + "/" + name)
	get_viewport().disable_3d = false      # chỉ dựng hình lúc quay, lúc chuẩn bị thì tắt cho nhanh
	var step := 20 if "--preview" in OS.get_cmdline_user_args() else 1      # xem trước: vài khung là đủ
	for i in int(sec * 30.0):
		if each.is_valid(): each.call(i / 30.0)
		get_viewport().disable_3d = i % step != 0
		if i % step != 0:
			await get_tree().process_frame
			continue
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg("%s/%s/%04d.jpg" % [dir, name, i], 0.93)
		await get_tree().process_frame
	get_viewport().disable_3d = true

func street(hour: float) -> void:
	await m._on_free()
	m.screens.close()
	m._menu_pause(false)
	m.wild._roam_t = 9999.0
	m.streets.enabled = false
	Game.s.clock = hour * 60.0
	m._apply_time()
	m.bike.back_to_road()
	m.bike.speed = 8.5
	m.bike.autopilot_speed = 9.0
	await ticks(75)

func side(a: Vector3, b: Vector3, sec: float) -> Callable:
	## Máy quay chạy cùng xe, vòng từ a sang b: x góc (0 trước mặt, 90 bên phải, 180 sau lưng), y cao, z xa.
	m.cam.set_process(false)
	return func(t: float):
		var f: Vector3 = m.bike.forward()
		var r := f.cross(Vector3.UP)
		var v := a.lerp(b, smoothstep(0.0, 1.0, t / sec))
		var g := deg_to_rad(v.x)
		m.cam.fov = 58.0
		m.cam.global_position = m.bike.position + (f * cos(g) + r * sin(g)) * v.z + Vector3.UP * v.y
		m.cam.look_at(m.bike.position + Vector3.UP * 1.3)

func scene(name: String, sc: String, o: Dictionary, sec: float, lead: int = 20) -> void:
	m.homelife.set_process(false)      # không có bảng nào mở thì nó tự đóng cảnh
	m.stage.open(sc, o)
	await ticks(lead)
	await rec(name, sec)
	m.stage.close()
	m.homelife.set_process(true)

func finish() -> void:
	while m.screens.is_open():
		if m.homelife.ui and is_instance_valid(m.homelife.ui): m.homelife.ui._skip = true
		await get_tree().process_frame

func meet(name: String, id: String, k: int, lead: int, sec: float) -> void:
	var c: Dictionary = ContentWild.ROAM.filter(func(x): return x.id == id)[0]
	m.roadside.meet(c, m.streets._apply, func(_o): pass)
	for i in 600:
		var u: RoomUI = m.homelife.ui
		if u and is_instance_valid(u):
			u._skip = true
			if u._opts.get_child_count() > 0: break
		await get_tree().process_frame
	await ticks(20)
	m.homelife.ui.picked.emit(k)
	await ticks(lead)
	await rec(name, sec)
	await finish()

func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.s.money = 500000
	get_viewport().disable_3d = true
	await ticks(60)
	while m.loader.busy: await get_tree().process_frame
	var list: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--clip="): list = a.split("=")[1].split(",")
	for c in list:
		var t0 := Time.get_ticks_msec()
		clean = true
		m.cam.set_process(true)
		get_viewport().disable_3d = true
		match c:
			"phong": await scene(c, "phong", {"time": "sang", "act": "noi", "son": true}, 3.6)
			"ngay":
				await street(9.0)
				await rec(c, 4.0)
			"mat":
				await street(9.0)
				m.bike.set_passenger(true, Color("#2c6fbb"))
				await rec(c, 3.6, side(Vector3(-26, 1.0, 4.8), Vector3(28, 1.5, 4.1), 3.6))
			"dem":
				await street(19.3)
				m.bike.set_passenger(true, Color("#c0392b"))
				await rec(c, 4.2, side(Vector3(-158, 1.3, 5.0), Vector3(-24, 1.2, 4.3), 4.2))
			"dem2":
				await street(18.2)
				await rec(c, 3.4)
			"khach":
				m.screens.close()
				m._menu_pause(false)
				m.streets.enabled = false
				m._accept(Story.make_guest(m.bike.position))
				m.bike.place(m.director.ride.pickup_pos, m.bike.forward())
				for i in 1500:
					if m.director.state == "riding":
						m.bike.forced_assist = true
						m.bike.autopilot_speed = 8.0
						if m.hud.choices_panel.visible: break
					await get_tree().process_frame
				clean = false
				await ticks(12)
				await rec(c, 4.5)
			"quan":
				m.roadside.tea(Vector3(1, 0, 0))
				for i in 600:
					var u: RoomUI = m.homelife.ui
					if u and is_instance_valid(u):
						u._skip = true
						if not u.busy and not u.spots.is_empty(): break
					await get_tree().process_frame
				press("Trà đá")
				await ticks(20)
				await rec(c, 3.2)
				await ticks(5)
				for i in 600:
					var u: RoomUI = m.homelife.ui
					if u == null or not is_instance_valid(u): break
					u._skip = true
					if not u.busy and not u.spots.is_empty(): press("Đứng dậy")
					await get_tree().process_frame
			"ong_do": await meet(c, "ong_do", 0, 50, 2.6)
			"xe_quat": await meet(c, "xe_quat", 0, 30, 3.0)
			"meo": await meet(c, "meo_cot", 0, 92, 3.2)
			"co_tuong": await meet(c, "co_tuong", 0, 20, 2.6)
			"cho_hoa": await scene(c, "cho_hoa", {}, 2.8)
			"que": await scene(c, "que", {"who": "me"}, 3.2)
			"phao_hoa": await scene(c, "phao_hoa", {}, 7.5, 60)
		print("QUAY ", c, " ", (Time.get_ticks_msec() - t0) / 1000.0, " s")
	get_tree().quit()
