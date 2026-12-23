extends Node
## Chụp mọi cảnh ngoài cuốc: -- --stage-show=<thư mục>
var m: Node
var out := ""
func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	m.hud.visible = false
	m.homelife.set_process(false)
	get_tree().paused = true
	var all := [["phong", {"time": "sang"}, 0], ["phong", {"time": "sang"}, 1], ["phong", {"time": "sang"}, 2], ["phong", {"time": "sang"}, 3], ["phong", {"act": "mi"}, 0], ["phong", {"time": "dem", "act": "xem"}, 0],
		["phong", {"act": "tet", "dao": true}, 0], ["com", {"act": "menu"}, 0], ["com", {"act": "com"}, 0], ["pho", {"act": "menu"}, 0], ["pho", {"act": "pho"}, 0], ["lau", {}, 0], ["tra_da", {}, 0], ["ban_cong", {}, 0],
		["que", {"who": "me"}, 0], ["que", {"who": "em"}, 0], ["que", {"who": "ve"}, 0], ["san_bong", {}, 0], ["cho_hoa", {}, 0], ["xe_khach", {}, 0], ["phao_hoa", {}, 0], ["vien", {}, 0], ["phuong", {}, 0], ["phuong", {"cua": true}, 0], ["bai_giua", {"viet": true}, 0], ["phong", {"act": "mi", "bac": true, "son_anim": "eat"}, 0], ["que", {"who": "bo"}, 0]]
	if "--phong" in OS.get_cmdline_user_args():      # riêng phòng trọ, đủ góc máy
		all = []
		for i in 7: all.append(["phong", {"time": "sang", "dao": i == 6}, i])
		all.append_array([["phong", {"act": "mi"}, 0], ["phong", {"act": "tet", "dao": true}, 0], ["phong", {"act": "do"}, 1], ["phong", {"time": "dem", "act": "xem"}, 0], ["phong", {"time": "dem"}, 0]])
	for a in OS.get_cmdline_user_args():      # chỉ vài cảnh: --canh=com,pho,que
		if a.begins_with("--canh="):
			var want := a.substr(7).split(",")
			all = all.filter(func(q): return q[0] in want)
	for q in all.slice(-6 if "--moi" in OS.get_cmdline_user_args() else 0):
		m.stage.open(q[0], q[1])
		m.stage.shot(q[2])
		m.stage._t = 2.3
		m.stage._aim(1.0)
		m.stage._fade.modulate.a = 0.0
		for k in 5: await get_tree().process_frame
		m.stage._fade.modulate.a = 0.0
		await RenderingServer.frame_post_draw
		if true: print("[tải] ", q[1], " lệnh vẽ ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " tam giác ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		get_viewport().get_texture().get_image().save_jpg("%s/%02d_%s.jpg" % [out, get_index() * 0 + _n, q[0]], 0.9)
		_n += 1
	print("[ảnh] ", _n)
	get_tree().quit()
var _n := 0
