extends Node
## Chụp các màn hình giao diện để soát chữ. -- --ui-show=<thư mục>
var m: Node
var dir := ""

func shot(n: String, sec: float = 0.5) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout
	m.screens.finish_telling()
	await get_tree().create_timer(0.25, true, false, true).timeout
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [dir, n])
	print("[ảnh] ", n)

func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	m.screens._adult_ok = false
	m.screens.show_title(false)
	await shot("1_tuoi", 1.0)
	m.screens._adult_ok = true
	m.screens.show_title(true)
	await shot("2_tieude")
	m.screens.show_intro()
	await shot("3_ban_la_ai")
	Game.new_game()
	m.screens.show_pause()
	await shot("4_dung")
	m.board.fill()
	m.screens.show_phone(true, 0)
	await shot("5_dt")
	m.screens.show_phone(true, 3)
	await shot("6_mua")
	m.screens.show_choice("Cái ví giữa đường", [ContentWild.ROAM[0].narr, "“" + ContentWild.ROAM[0].open + "”"], ContentWild.ROAM[0].options.map(func(o): return o.t), func(_i): pass)
	await shot("7_chon")
	m.screens.show_notebook()
	await shot("8_so")
	get_tree().quit()
