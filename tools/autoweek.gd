extends Node
## Người chơi máy: chơi trọn 7 ngày với lựa chọn ngẫu nhiên (xe được "bế" theo tuyến), để bắt lỗi kịch bản.
## godot ... -- --autoweek=<seed>
var m: Node
var t := 0.0
var rng := RandomNumberGenerator.new()
var done := {}
var stuck := 0.0
var last := ""
var keen := false      # thêm chữ keen vào dòng lệnh: người chơi để ý chi tiết

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	keen = "keen" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--flags="):
			for f in a.split("=")[1].split(","): (func(): Game.set_flag(f)).call_deferred()
	m.director.ride_finished.connect(func(r): done[r.ride.id] = r.stars; print("  cuốc ", r.ride.id, " sao ", r.stars, " điểm ", int(r.score), " trễ? ", int(r.components.ontime)))

var resumes := 0
func _process(d: float) -> void:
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
	m.director._say_t = 0.0
	if m.screens.current == "ending":
		if resumes > 0: print("mở lại ", resumes, " lần")
		print("HẾT: ", Week.ending().title, " | ", Week.ending().summary, " | ví ", Game.s.money, " nợ ", Game.s.rent_debt, " phạt ", Game.s.fines)
		for l in Week.ending().epilogue: print("   - ", l)
		get_tree().quit(); return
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
		if m.screens.current == "phone" and m.screens._on_thread == "" and not m.screens.phone_back.is_valid(): bs = bs.slice(0, 1) if rng.randf() < 0.75 else [bs[-1]]
		if keen and m.screens.current == "result": bs = [bs[-1]]
		if keen and m.screens.current == "choice" and bs.size() == 3 and Game.s.day in [1, 4]: bs = [bs[-1]] if Game.s.day == 1 else [bs[0]]
		if not bs.is_empty(): bs[rng.randi() % bs.size()].pressed.emit()
		return
	if "--resume" in OS.get_cmdline_user_args() and rng.randf() < 0.02 and not m.screens.current in ["room", "ending"]:
		resumes += 1
		m.screens.close()
		m.stage.close()
		m._on_continue()
		return
	if m.hud.choices_open():
		m.hud._pick(rng.randi() % m.hud._choices.size() if rng.randf() < 0.9 else -1); return
	match m.director.state:
		"idle":
			m._open_phone()
		"to_pickup":
			m.bike.place(m.director.ride.pickup_pos, m.bike.forward()); 
		_:
			Game.advance(0.12)
			if m.gps.route.size() > 1 and m.gps.remaining > 14.0:
				var p: Vector3 = m.gps.assist_point(m.bike.position, 25.0)
				m.bike.place(p, (p - m.bike.position).normalized() if p.distance_to(m.bike.position) > 0.1 else m.bike.forward())
			else:
				m.bike.place(m.gps.dest, m.bike.forward())
