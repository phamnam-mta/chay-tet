extends Node
## Chụp phần chạy rông và tai tiếng: xvfb-run ... godot -- --wild-show=<thư mục>
var m: Node
var out := ""
var n := 0

func snap(name: String) -> void:
	for i in 4: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [out, n, name])
	n += 1

func wait(s: float) -> void: await get_tree().create_timer(s).timeout

func roam() -> void:
	## Từng cuộc gặp, máy quay đứng giữa đường nhìn vào vỉa hè. --half=0..2 chia ba cho nhanh.
	m._on_free()
	m.screens.close()
	Game.s.clock = 9.5 * 60.0
	m.bike.input_enabled = false
	m.hud.visible = false
	var half := 0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--half="): half = int(a.split("=")[1])
	m.cam.set_process(false)
	for r in ContentWild.ROAM.slice(half * 4, half * 4 + 4):
		var road: Vector3 = m.map.curb_point(m.map.nearest_edge(m.bike.position + m.bike.forward() * 20.0, false).point).road
		m.wild.place_spot(r, road)
		m.wild._mark._beam.visible = false
		var st: Vector3 = m.director._stand_pos(road)
		var out_: Vector3 = (st - road).normalized()
		var x := Vector3.UP.cross(out_)
		var c: Vector3 = st + x * 1.4
		m.cam.global_position = c - out_ * 5.2 + Vector3.UP * 2.1
		m.cam.look_at(c + Vector3.UP * 0.9)
		await wait(0.4)
		await snap(r.id)

func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(out)
	if "--roam" in OS.get_cmdline_user_args():
		await roam()
		get_tree().quit()
		return
	m.screens.show_title(true)
	await wait(0.6)
	await snap("tieu_de")
	m.screens.close()
	m._on_free()
	await wait(0.6)
	m.bike.input_enabled = false
	var f: Vector3 = m.bike.forward()
	m.wild.place_spot(ContentWild.ROAM[2], m.map.curb_point(m.map.nearest_edge(m.bike.position + f * 24.0, false).point).road)
	await wait(1.2)
	await snap("vong_hong")
	m.wild.open_spot()
	m.screens.finish_telling()
	await wait(0.4)
	await snap("gap_ba_nuoc")
	m.screens.close()
	m._menu_pause(false)
	m.screens.show_pause()
	await wait(0.4)
	await snap("dung_tu_do")
	m.screens.close()
	m._menu_pause(false)
	Game.s.free = false
	Game.s.clock = 9 * 60.0
	for i in 14:
		m.wild._hit_cd = 0.0
		m.wild.hit("person")
	m.offers = Story.make_offers(m.bike.position, 3)
	m._open_phone()
	await wait(0.6)
	await snap("bi_khoa")
	m.screens.close()
	m._menu_pause(false)
	m.streets.open_scene(ContentWild.LADDER[2], func(_o): pass)
	m.screens.finish_telling()
	await wait(0.4)
	await snap("ba_cu")
	get_tree().quit()
