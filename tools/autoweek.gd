extends Node
## Người chơi máy: chơi trọn 7 ngày với lựa chọn ngẫu nhiên (xe được "bế" theo tuyến), để bắt lỗi kịch bản.
## godot ... -- --autoweek=<seed>
var m: Node
var t := 0.0
var rng := RandomNumberGenerator.new()
var done := {}
var stuck := 0.0
var last := ""
var human := false     # thêm --human: xe chạy bằng tốc độ người lái thật (~7,5 m/s cả dừng đỗ), không bỏ dở buổi
var keen := false      # thêm chữ keen vào dòng lệnh: người chơi để ý chi tiết

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	keen = "keen" in OS.get_cmdline_user_args()
	human = "--human" in OS.get_cmdline_user_args()
	saver = "--saver" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--pace="): pace = float(a.split("=")[1])
		if a.begins_with("--pick="): wish = a.split("=")[1].split(";")
		if a.begins_with("--flags="):
			for f in a.split("=")[1].split(","): (func(): Game.set_flag(f)).call_deferred()
	m.set_meta("so", [])
	Game.money_changed.connect(func(v, r): m.get_meta("so").append([v, str(r).split(" (")[0]]))
	m.director.ride_finished.connect(func(r): done[r.ride.id] = r.stars; print("  cuốc ", r.ride.id, " cước ", r.fare, " tip ", r.tip, " đi ", int(Game.s.get("bot_m", 0.0)), "m giờ ", Game.s.day, Game.s.phase, " sao ", r.stars, " điểm ", int(r.score), " trễ? ", int(r.components.ontime)))

var pace := 7.5        # --pace=5: người chơi chậm, hay lạc
var saver := false     # --saver: biết để dành
var wish: PackedStringArray = []
var resumes := 0
func _process(d: float) -> void:
	if "--log" in OS.get_cmdline_user_args() and Engine.get_process_frames() % 600 == 0:
		print("[%d] ngày %d %s %s %s mở lại %d %s" % [Time.get_ticks_msec() / 1000, Game.s.day, Game.s.phase, Game.clock_text(), m.screens.current, resumes, m.director.state])
	var key := "%s %s %s %s" % [Game.s.day, Game.s.phase, m.director.state, str(m.screens.current, m.homelife.ui.busy if m.screens.current == "room" else "", m.homelife._ate, m.homelife._woke, m.homelife._looked)]
	stuck = 0.0 if key != last else stuck + d
	last = key
	if stuck > 30.0:
		print("KẸT: ", key, " ", m.director.ride.get("id", ""), " stack ", m.director._stack.size(), " busy ", m.director._busy, " wait ", m.director._wait, " còn ", m.gps.remaining, " vui ", m.director._arrived, " tốc độ ", m.bike.speed, " pos ", m.bike.position, " dest ", m.gps.dest, " d ", m.director.ride.get("detour", {}), " dw ", m.director._detour_wait, " route ", m.gps.route.slice(0, 5), " seg ", m.gps._seg, " paused ", get_tree().paused, " ts ", Engine.time_scale)
		for c in m.screens.root.find_children("*", "", true, false):
			if c is Button or c is Label:
				print("   màn hình: ", c.get_class(), " ", c.text.left(70), " hiện ", c.is_visible_in_tree(), " khóa ", c.disabled if c is Button else false, " sắp xóa ", c.is_queued_for_deletion())
		print("   kể ", m.screens._story.size(), " sau ", m.screens._story_after.size(), " giây ", stuck)
		get_tree().quit(1); return
	t -= d
	if t > 0.0: return
	t = 0.03
	m.bike.input_enabled = false
	m.bike.autopilot_speed = -1.0
	# --wild: người chơi phá phách, cứ đi một lúc lại tông một cái
	if "--wild" in OS.get_cmdline_user_args(): 
		m.streets.enabled = true
		m.streets._crash_cd = 0.0
	if "--wild" in OS.get_cmdline_user_args() and rng.randf() < 0.3 and m.streets._can_stop_story():
		m.wild._hit_cd = 0.0
		m.wild.hit("person" if rng.randf() < 0.5 else "vehicle")
		m.streets._begin("bike")
	m.director._say_t = 0.0
	if m.screens.current == "ending":
		if resumes > 0: print("mở lại ", resumes, " lần")
		var by := {}
		for x in m.get_meta("so", []): by[x[1]] = by.get(x[1], 0) + x[0]
		print("SỔ: ", by)
		if "--wild" in OS.get_cmdline_user_args(): print("PHÁ: ", Game.count("hits"), " vụ, cao nhất ", Game.s.get("wild_max", 0), ", gặp ", Game.count("roam_n"), " ", Game.s.flags.keys().filter(func(k): return str(k).begins_with("w_")))
		print("HẾT: ", Week.ending().title, " | ", Week.ending().summary, " | ví ", Game.s.money, " nợ ", Game.s.rent_debt, " phạt ", Game.s.fines)
		for l in Week.ending().lines: print("   + ", l)
		for l in Week.ending().epilogue: print("   - ", l)
		get_tree().quit(); return
	if saver: _save_up()
	if rng.seed != 0 and keen:
		if not m.hud.last_line.tags.is_empty(): Game.pin(m.hud.last_line.text, m.hud.last_line.who, m.hud.last_line.tags)
		if Game.s.day >= 5 and not ("ve" in Game.s.items) and Game.ticket_price() > 0 and Game.s.money > Game.ticket_price():
			Game.add_money(-Game.ticket_price(), "vé"); Game.s.items.append("ve"); Game.s.promises.ve = true; Game.set_flag("ve_bought")
	if "--resume" in OS.get_cmdline_user_args() and m.screens.current == "choice" and rng.randf() < 0.1:
		resumes += 1
		m.screens.close()
		m._on_continue()
		return
	if m.screens.is_open():
		m.screens.finish_telling()
		var bs: Array = m.screens.root.find_children("*", "Button", true, false).filter(func(b): return not b.is_queued_for_deletion() and not b.disabled and b.is_visible_in_tree())
		if m.screens.current == "room":
			m.homelife.ui._skip = true
			if m.homelife.ui._goal >= 0: return
		if m.screens.current == "phone" and m.screens._on_thread == "" and not m.screens.phone_back.is_valid(): bs = bs.slice(0, 1) if rng.randf() < 0.75 or (human and Game.minutes_left_in_phase() > 45) else [bs[-1]]
		for w in wish:      # --pick="câu;câu": gặp nút có chữ này thì bấm
			for b in bs:
				if b.text.contains(w): b.pressed.emit(); return
		if keen and m.screens.current == "result": bs = [bs[-1]]
		if keen and m.screens.current == "choice" and bs.size() == 3 and Game.s.day in [1, 4]: bs = [bs[-1]] if Game.s.day == 1 else [bs[0]]
		if not bs.is_empty(): bs[rng.randi() % bs.size()].pressed.emit()
		return
	if "--resume" in OS.get_cmdline_user_args() and rng.randf() < 0.004 and not m.screens.current in ["room", "ending"]:
		resumes += 1
		m.screens.close()
		m.stage.close()
		m._on_continue()
		return
	if m.hud.choices_open():
		m.hud._pick(rng.randi() % m.hud._choices.size() if rng.randf() < 0.9 else -1); return
	match m.director.state:
		"idle":
			m.board.fill()
			m._open_phone()
		"to_pickup":
			if human and not m.director.ride.has("_went"):
				m.director.ride["_went"] = true
				_spend(m.director._route_len_to(m.director.ride.pickup_pos))
			m.bike.place(m.director.ride.pickup_pos, m.bike.forward())
		_:
			Game.advance(0.12)
			if m.gps.route.size() > 1 and m.gps.remaining > 14.0:
				var p: Vector3 = m.gps.assist_point(m.bike.position, 25.0)
				if human: _spend(p.distance_to(m.bike.position))
				m.bike.place(p, (p - m.bike.position).normalized() if p.distance_to(m.bike.position) > 0.1 else m.bike.forward())
			else:
				m.bike.place(m.gps.dest, m.bike.forward())

func _spend(dist: float) -> void:
	Game.s["bot_m"] = Game.s.get("bot_m", 0.0) + dist
	Game.advance(dist / pace * Game.GAME_MIN_PER_SEC)

func _save_up() -> void:
	## Người biết lo: để dành trả tiền nhà, mua vé, rồi mới tới quà.
	var spare: int = Game.s.money - 120000
	var tk: int = Game.ticket_price()
	if not ("ve" in Game.s.items):
		if tk > 0 and spare >= tk:
			Game.add_money(-tk, "Vé về quê"); Game.s.items.append("ve"); Game.s.promises.ve = true; Game.set_flag("ve_bought"); print("  NGÀY ", Game.s.day, " mua vé ", tk)
		return
	if Game.s.rent_debt > 0:
		if spare >= Game.s.rent_debt:
			Game.add_money(-Game.s.rent_debt, "Tiền nhà"); Game.s.rent_debt = 0; print("  NGÀY ", Game.s.day, " trả hết tiền nhà")
		return
	for it in Week.SHOP:
		if it.id != "ve" and not (it.id in Game.s.items) and spare >= int(it.price):
			Game.add_money(-int(it.price), "Quà Tết"); Game.s.items.append(it.id); print("  NGÀY ", Game.s.day, " mua ", it.id)
			if it.has("promise"): Game.s.promises[it.promise] = true
			Game.set_flag(it.id + "_bought")
			return
