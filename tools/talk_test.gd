extends Node
## Đèn đỏ rẽ phải và chuyện trò với khách: godot --headless --fixed-fps 60 -- --talk-test
var m: Node
var bad := 0
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func check(n: String, ok: bool, more: String = "") -> void:
	if not ok: bad += 1
	print("ĐẠT  " if ok else "HỎNG ", n, "  ", more)

func ride_of(id: String) -> void:
	m.director.cancel()
	var g: Dictionary = Story.guests().filter(func(x): return x.id == id)[0]
	m.director.accept(Story.make_from(g, m.bike.position, m.bike.position))
	m.director._board()

func drive(n: int, e: int, turn: int) -> int:
	## Cho xe đi vào nút n từ đường e lúc đèn đỏ rồi thẳng (0), phải (1), trái (-1). Trả về số lần bị tính vượt đèn.
	var c: Vector3 = m.map.nodes[n]
	var d: Vector3 = (c - m.map.nodes[m.map.other(e, n)]).normalized()
	var r := d.cross(Vector3.UP)
	for k in 4000:
		if m.traffic.light_state(n, d) == "red" and m.traffic.light_left(n, d) > 8: break
		m.traffic.time += 0.25
	m._last_node = -1
	m._red = {}
	var R: float = m.city.node_radius(n)
	var before: int = m.director.ride.stats.red
	var pts: Array = []
	var end: Vector3 = {0: d * (R + 5) + r * 2.5, 1: r * (R + 5) - d * 2.5, -1: -r * (R + 5) + d * 2.5}[turn]
	var mid: Vector3 = {0: r * 2.5, 1: r * 2.5 - d * 2.5, -1: r * 2.5 + d * 2.5}[turn]
	for i in 21: pts.append((-d * (R + 5) + r * 2.5).lerp(mid, i / 20.0))
	for i in range(1, 21): pts.append(mid.lerp(end, i / 20.0))
	for i in pts.size() - 1:
		m.bike.place(c + pts[i + 1], (pts[i + 1] - pts[i]).normalized())
		m.bike.current_edge = e if i < 20 else -1
		m.bike.speed = 6.0
		m._check_road_rules(0.02)
	return m.director.ride.stats.red - before

func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	m.police.posts.clear()
	m.bike.input_enabled = false
	seed(3)
	ride_of("cogiao")
	m.set_process(false)
	var seen := {}
	var allow := 0
	for n in m.traffic.light_nodes:
		var ok: bool = m.traffic.right_on_red(n)
		allow += int(ok)
		if seen.has(ok): continue
		for e in m.map.adj[n]:
			var d: Vector3 = (m.map.nodes[n] - m.map.nodes[m.map.other(e, n)]).normalized()
			if absf(d.x) < 0.985 and absf(d.z) < 0.985: continue
			seen[ok] = true
			check("rẽ phải khi đỏ, %s mũi tên" % ("có" if ok else "không có"), drive(n, e, 1) == (0 if ok else 1))
			check("đi thẳng khi đỏ", drive(n, e, 0) == 1)
			check("rẽ trái khi đỏ", drive(n, e, -1) == 1)
			break
	check("đủ hai loại nút", seen.size() == 2, "%d/%d nút có mũi tên" % [allow, m.traffic.light_nodes.size()])
	# đứng ở đâu thì điểm trả cũng phải cách xa, kể cả ngoài rìa bản đồ
	var near := 0
	var least := 1e9
	for e in m.map.edges:
		var p: Vector3 = (m.map.nodes[e.a] + m.map.nodes[e.b]) * 0.5
		for k in 30:
			var dd: float = Story._random_curb_near(p, 500.0, 1300.0).distance_to(p)
			least = minf(least, dd)
			near += int(dd < 300.0)
	check("điểm trả không trùng điểm đón", near == 0, "%d/%d lần quá gần, gần nhất %.0f m" % [near, m.map.edges.size() * 30, least])
	if "--diem-tra" in OS.get_cmdline_user_args():
		get_tree().quit()
		return
	m.set_process(true)

	# trò chuyện: chỉ bấm chọn, đứng yên một chỗ, đếm xem đi được mấy lượt và câu nào cũng có lời đáp
	var ids := ["xemboi", "sinhvien", "tatnien"]
	for x in OS.get_cmdline_user_args():      # --khach=tatnien: chỉ chạy một khách, để chia ra chạy song song
		if x.begins_with("--khach="): ids = [x.trim_prefix("--khach=")]
	for id in ids:
		m.bike.place(m.map.nodes[m.map.edges[0].a].lerp(m.map.nodes[m.map.edges[0].b], 0.5), m.map.edge_dir(0))
		ride_of(id)
		var dr: Node = m.director
		m.bike.speed = 0.0
		m.gps.remaining = dr.ride.route_len
		var turns := 0
		var gap := 0.0
		var worst := 0.0
		for k in 700:
			await wait(0.1)
			if m.hud.choices_open():
				if dr._talk_open: turns += 1
				m.hud._pick(0)
				gap = 0.0
			elif dr._say_t <= 0.0: gap += 0.1
			else: gap = 0.0
			if turns < 3: worst = maxf(worst, gap)
		if not dr.ride.has("chat_log"):      # cuốc đứt giữa chừng: báo rõ lúc nào, đừng treo
			check(id + ": cuốc còn nguyên", false, "trạng thái %s, ngày %s, giai đoạn %s, giờ %s, mở bảng %s, lượt %d, cuốc %s" % [dr.state, Game.s.day, Game.s.phase, Game.s.get("hour", "?"), m.screens.visible, turns, dr.ride.keys()])
			continue
		var log: Array = dr.ride.chat_log
		var cut := 0
		for i in log.size() - 1:
			if log[i].who == "player" and log[i + 1].who != "npc": cut += 1
		check(id + ": nói chuyện liền mạch", turns >= 3 and cut == 0 and worst < 9.5, "%d lượt hỏi đáp, im lâu nhất %.1f giây, %d câu bị bỏ lửng" % [turns, worst, cut])
		# ổ gà giữa câu không cắt lời
		dr._say("Câu này đang nói dở thì xe sập ổ gà một cái.")
		dr.on_bump(1.0); dr.on_bump(1.0)
		await wait(0.3)
		check(id + ": ổ gà không cắt lời", "đang nói dở" in m.hud.last_line.text)
		dr.ride.stats.crash = 0.0
		var c: Dictionary = dr.components()
		check(id + ": đi tử tế thì năm sao", dr.score_now() >= 84.0, "%.0f điểm %s" % [dr.score_now(), c])
		# tới nơi thì kịch bản vẫn nói hết và trả khách được
		dr._arrived = true
		m.bike.place(dr.ride.drop_pos, m.map.edge_dir(0))
		m.bike.speed = 0.0
		var done := [false]
		var got := [0]
		if id == "tatnien": dr.ride.stats.crash = 0.35
		dr.ride.stats.red = 0
		dr.ride_finished.connect(func(r):
			done[0] = true
			got[0] = r.stars, CONNECT_ONE_SHOT)
		for k in 900:
			await wait(0.1)
			if done[0]: break
			if m.hud.choices_open(): m.hud._pick(0)
		check(id + ": trả khách được", done[0])
		check(id + ": số sao", got[0] == (4 if id == "tatnien" else 5), "%d sao" % got[0])
		m.screens.close()
		get_tree().paused = false
		m._menu_pause(false)
		await wait(0.2)
	print("KẾT QUẢ: %d hỏng" % bad)
	get_tree().quit(1 if bad > 0 else 0)
