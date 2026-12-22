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

func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	DirAccess.make_dir_recursive_absolute(out)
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
