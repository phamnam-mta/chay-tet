extends Node
## Chụp các sự kiện và kết của phần chiều sâu: -- --deep-show=<thư mục>
var m: Node
var out := ""
func snap(n: String) -> void:
	for i in 14:
		await get_tree().create_timer(0.05).timeout
		m.screens.finish_telling()
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out + "/" + n + ".jpg", 0.9)
func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Game.new_game()
	Game.s.roles = {"t_link": "khoa", "liar": "dat"}
	for f in ["medat_met", "mom_truth", "hung_wage", "son_dated", "ve_bought", "t_carry", "hung_sign", "bring_son", "bo_biet", "linh_told", "khoa_self", "dat_mom_true", "son_gf_true", "xuong_khong"]: Game.set_flag(f)
	Game.s.promises.ve = true
	m.playing = true
	for id in ["d1_xuong", "d6_boa", "d6_luong", "d6_congan"]:
		var ev: Dictionary = Week._all_events().filter(func(e): return e.id == id)[0]
		Game.s.day = int(ev.day); Game.s.phase = ev.phase
		m._play_events([ev], func(): pass)
		if id == "d6_boa":
			await get_tree().create_timer(1.0).timeout
			for b in m.screens.root.find_children("*", "Button", true, false):
				if b.is_visible_in_tree(): b.pressed.emit(); break
		await snap(id)
	m.stage.close(); m.screens.close()
	for x in ContentDeep.news(): Game.add_message(x[0], x[1])
	m.screens.show_phone([], false, 1)
	await snap("z_tin")
	m._show_ending()
	await snap("z_ket")
	print("[ảnh] xong")
	get_tree().quit()
