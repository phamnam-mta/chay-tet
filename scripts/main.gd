extends Node3D
## Cảnh chính: dựng thành phố, xe, giao thông, GPS, giao diện, và điều phối một ngày chạy xe.

var map: CityMap
var city: CityBuilder
var bike: Bike
var cam: ChaseCamera
var sky: DayNight
var atlas: SignAtlas
var traffic: Traffic
var gps: GPS
var hud: HUD
var director: RideDirector
var screens: Screens
var waypoint: Waypoint
var police: Police
var street: StreetLife
var streets: StreetDirector

var playing := false
var offers: Array = []
var _offers_clock := -999.0
var _ping_t := 20.0
var _last_node := -1
var _wrong_edge := -1
var _phase_money := 0
var _phase_rides := 0
var _last_result := {}
var _chat_active := false
var _shot := false
var _bot := false
var _test_ts := 1.0

func _ready() -> void:
	var t0 := Time.get_ticks_msec()
	map = CityMap.new()
	print("map: nodes=%d edges=%d (%d ms)" % [map.nodes.size(), map.edges.size(), Time.get_ticks_msec() - t0])
	Story.map = map
	if "--check-story" in OS.get_cmdline_user_args():
		var chk: Node = load("res://tools/check_story.gd").new()
		add_child(chk)
		chk.run()
		return
	sky = DayNight.new()
	add_child(sky)
	city = CityBuilder.new()
	add_child(city)
	city.setup(map)
	if "--check-lots" in OS.get_cmdline_user_args():
		for id in city.lots:
			print("%-14s tỉ lệ %.2f, lệch %.0f m" % [id, city.lots[id].scale, map.landmark_pos(id).distance_to(city.lots[id].center)])
		get_tree().quit()
		return
	atlas = SignAtlas.new()
	add_child(atlas)
	if DisplayServer.get_name() != "headless":
		atlas.build()
		await atlas.built
		city.set_sign_texture(SignAtlas.texture)

	bike = Bike.new()
	bike.map = map
	bike.potholes = city.potholes
	add_child(bike)
	_place_at("phongtro")
	cam = ChaseCamera.new()
	cam.target = bike
	add_child(cam)
	sky.follow = bike

	traffic = Traffic.new()
	add_child(traffic)
	traffic.setup(map, city, bike)
	bike.traffic = traffic
	gps = GPS.new()
	add_child(gps)
	gps.setup(map, traffic, bike)
	bike.assist_target = _assist_point

	hud = HUD.new()
	hud.map = map
	hud.bike = bike
	hud.gps = gps
	hud.traffic = traffic
	add_child(hud)
	hud.minimap.map = map
	hud.minimap.bike = bike
	hud.minimap.gps = gps
	hud.minimap.traffic = traffic
	hud.mirror.visible = false

	director = RideDirector.new()
	director.map = map
	director.bike = bike
	director.gps = gps
	director.hud = hud
	director.traffic = traffic
	waypoint = Waypoint.new()
	waypoint.bike = bike
	add_child(waypoint)
	director.waypoint = waypoint
	hud.waypoint = waypoint
	add_child(director)
	police = Police.new()
	add_child(police)
	police.setup(map, city, bike)
	police.pulled_over.connect(_on_pulled_over)
	street = StreetLife.new()
	add_child(street)
	street.setup(map, city, bike, traffic)
	bike.street = street

	screens = Screens.new()
	add_child(screens)

	streets = StreetDirector.new()
	add_child(streets)
	streets.setup(self)
	streets.log_on = "--log" in OS.get_cmdline_user_args()
	_connect()
	_build_near()
	cam.snap()
	Sfx.start_loops()
	_apply_time()
	_parse_args()
	if "--street-test" in OS.get_cmdline_user_args():
		Game.new_game()
		_start_playing()
		var st: Node = load("res://tools/street_test.gd").new()
		st.m = self
		add_child(st)
		st.run()
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--street-show="):
			Game.new_game()
			_start_playing()
			var sh: Node = load("res://tools/street_show.gd").new()
			sh.m = self
			sh.out = a.split("=")[1]
			add_child(sh)
			sh.run()
			return
	if "--drive-test" in OS.get_cmdline_user_args():
		_start_playing()
		var dt: Node = load("res://tools/drive_test.gd").new()
		dt.m = self
		add_child(dt)
		dt.run()
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autoweek="):
			var bot: Node = load("res://tools/autoweek.gd").new()
			bot.m = self
			_bot = true
			seed(int(a.split("=")[1]))
			bot.rng.seed = int(a.split("=")[1])
			Story.rng.seed = int(a.split("=")[1])
			add_child(bot)
			var from := ""
			for b in OS.get_cmdline_user_args():
				if b.begins_with("--home="):
					from = b.split("=")[1]
			_on_new_game("Tùng", from)
			return
	if not _shot:
		screens.show_title(Game.has_save())
		_menu_pause(true)

func _connect() -> void:
	bike.bumped.connect(func(s):
		director.on_bump(s)
		cam.shake(0.25 * s)
		Sfx.play("bump", -8.0))
	bike.crashed.connect(func(s):
		director.on_crash(s)
		cam.shake(0.8 * s)
		Sfx.play("crash", -4.0))
	bike.hard_brake.connect(director.on_hard_brake)
	hud.skip_line.connect(director.skip_line)
	hud.chat_submitted.connect(_on_chat_submitted)
	hud.chat_cancelled.connect(_end_chat)
	director.ride_finished.connect(_on_ride_finished)
	director.state_changed.connect(func(_s): offers = [])
	screens.new_game_requested.connect(_on_new_game)
	screens.continue_requested.connect(_on_continue)
	screens.offer_chosen.connect(func(o):
		director.accept(o)
		offers = [])
	screens.result_closed.connect(_on_result_closed)
	screens.phase_continue.connect(_next_phase)
	screens.end_phase_requested.connect(_end_phase)
	screens.closed.connect(func():
		if playing:
			_menu_pause(false))
	Story.crisis_support.connect(func():
		_end_chat()
		screens.show_crisis()
		_menu_pause(true))

func _assist_point(p: Vector3, ahead: float) -> Vector3:
	if gps.active:
		return gps.assist_point(p, ahead)
	# không có tuyến: bám làn phải theo hướng đang đi
	var ne := map.nearest_edge(p, true)
	if ne.edge < 0:
		return p + bike.forward() * ahead
	var d := map.edge_dir(ne.edge)
	if d.dot(bike.forward()) < 0.0:
		d = -d
	var right := d.cross(Vector3.UP)
	var half: float = map.half_corridor(ne.edge)
	return ne.point + d * ahead + right * min(2.2, half * 0.4)

func _place_at(id: String) -> void:
	var home := map.curb_of(id)
	bike.place(home.road, map.edge_dir(home.edge))

func _parse_args() -> void:
	var argv := OS.get_cmdline_user_args()
	for a in argv:
		if a.begins_with("--hour="):
			Game.s.clock = float(a.split("=")[1]) * 60.0
		elif a.begins_with("--at="):
			_place_at(a.split("=")[1])
			_build_near()
			cam.snap()
		elif a.begins_with("--yaw="):
			bike.yaw += float(a.split("=")[1])
			cam.snap()
		elif a == "--autodrive":
			_shot = true
			bike.assist = true
			bike.autopilot_speed = 10.0
			bike.input_enabled = false
			playing = true
			_menu_pause(false)
			director.state_changed.connect(func(st): print("[state] ", st, " clock ", Game.clock_text()))
			director.ride_finished.connect(func(r): print("[result] stars=%d score=%.1f fare=%d tip=%d comment=%s comps=%s" % [r.stars, r.score, r.fare, r.tip, r.comment, str(r.components)]))
		elif a.begins_with("--timescale="):
			_test_ts = float(a.split("=")[1])
			Engine.max_physics_steps_per_frame = 40
		elif a.begins_with("--quit-after-sec="):
			var sec := float(a.split("=")[1])
			get_tree().create_timer(sec, true, false, true).timeout.connect(func():
				print("[quit] state=", director.state, " progress=", director.progress(), " remaining=", gps.remaining)
				get_tree().quit())
		elif a.begins_with("--shots="):
			_shots(a.split("=")[1])
		elif a.begins_with("--day="):
			Game.s.day = int(a.split("=")[1])
		elif a.begins_with("--back="):
			# lùi xe theo đường để thử cảnh tới đón khách
			bike.back_to_road()
			var ed: Dictionary = map.edges[bike.current_edge if bike.current_edge >= 0 else map.nearest_edge(bike.position).edge]
			var from: Vector3 = map.nodes[ed.a] if map.nodes[ed.a].distance_to(bike.position) > map.nodes[ed.b].distance_to(bike.position) else map.nodes[ed.b]
			var to_ride: Vector3 = (director.ride.pickup_pos - from).normalized()
			bike.position -= to_ride * min(float(a.split("=")[1]), from.distance_to(bike.position) - 12.0)
			bike.back_to_road(to_ride)
			gps.compute()
			_build_near()
			cam.snap()
		elif a.begins_with("--ride="):
			_debug_ride(a.split("=")[1])
	_apply_time()
	if "--shot" in argv:
		_shot = true
		playing = true
		_shot_later()
	if _shot:
		Game.clock_running = true
		Engine.time_scale = _test_ts

func _shots(dir: String) -> void:
	for i in 40:
		await get_tree().create_timer(3.0, true, false, true).timeout
		get_viewport().get_texture().get_image().save_png("%s/s%02d.png" % [dir, i])

func _shot_later() -> void:
	await get_tree().create_timer(1.5).timeout
	var img := get_viewport().get_texture().get_image()
	img.save_png("/tmp/claude-0/s/307181380528/scratchpad/shot.png")
	print("shot saved")
	get_tree().quit()

func _debug_ride(id: String) -> void:
	var e: Dictionary = Story.encounter(id)
	if not e.is_empty():
		var o: Dictionary = Story._offer_from_encounter(e)
		bike.place(o.pickup_pos, Vector3(0, 0, 1))
		director.accept(o)

# ------------------------------------------------------------------ vào game
func _on_new_game(name: String, home: String, call_idx: int = -1) -> void:
	Game.new_game(name, home, call_idx)
	_place_at("phongtro")
	_build_near()
	cam.snap()
	Game.add_message(Game.s.mom.capitalize(), "Con ơi, Tết này con về được không? Em nó hỏi mãi. %s con dạo này ho nhiều." % Game.s.dad.capitalize())
	Game.add_message("Chủ trọ", "Phòng 204 còn thiếu 700 nghìn tiền nhà tháng này nhé, trước 30 Tết gửi cô.")
	Game.add_message("Đạt", "Tối nay ai nấu cơm? Tao về muộn.")
	_start_playing()
	screens.show_phase_end("23 tháng Chạp", [
		"Sáng sớm. Khu trọ Triều Khúc còn ướt sương. Đạt đã đi làm, Sơn còn ngủ, chân thò ra khỏi chăn.",
		"Bạn có bảy ngày. Tiền nhà còn nợ %s. Vé xe về %s bây giờ là %s." % [Game.fmt_money(Game.s.rent_debt), Game.s.home, Game.fmt_money(Game.ticket_price())],
		"Lái bằng WASD hoặc phím mũi tên. Nhận cuốc xong, đi theo vạch xanh tới cột sáng vàng: khách đứng đó vẫy tay. Dừng trong vòng tròn là khách tự lên xe.",
		"Nhấn P để mở điện thoại nhận cuốc. Khách ngồi sau sẽ nói chuyện với bạn: bấm 1 2 3 hoặc chuột để chọn câu trả lời, hoặc nhấn T để tự nói.",
	], "Dắt xe ra ngõ", false)
	_menu_pause(true)

func _on_continue() -> void:
	if not Game.load_save():
		Game.new_game()
	_place_at("phongtro")
	_build_near()
	cam.snap()
	_start_playing()

func _start_playing() -> void:
	playing = true
	_phase_money = Game.s.earned_total
	_phase_rides = Game.s.rides
	offers = []
	_apply_time()
	police.place_for_phase(Game.s.day, Game.s.phase)
	street.clear()

func _menu_pause(on: bool) -> void:
	Game.paused = on
	Game.clock_running = playing and not on
	get_tree().paused = on
	if on:
		Engine.time_scale = 1.0

# ------------------------------------------------------------------ nhập liệu
func _unhandled_input(event: InputEvent) -> void:
	if not playing or screens.is_open():
		return
	if hud.chat_open():
		if event.is_action_pressed("pause"):
			hud.close_chat()
			_end_chat()
		return
	if event.is_action_pressed("phone"):
		_open_phone()
	elif event.is_action_pressed("map"):
		_toggle_big_map()
	elif event.is_action_pressed("notebook"):
		screens.show_notebook()
		_menu_pause(true)
	elif event.is_action_pressed("pause"):
		if hud.minimap.big:
			_toggle_big_map()
		else:
			screens.show_pause()
			_menu_pause(true)
	elif event.is_action_pressed("pin"):
		var ll: Dictionary = hud.last_line
		if ll.text != "":
			Game.pin(ll.text, ll.who, ll.tags)
	elif event.is_action_pressed("chat"):
		_start_chat()
	elif event.is_action_pressed("assist"):
		bike.assist = not bike.assist
		hud.toast("Hỗ trợ giữ làn: " + ("bật" if bike.assist else "tắt"))
	elif event.is_action_pressed("camera"):
		cam.mode = 1 - cam.mode
	elif event.is_action_pressed("reset"):
		if bike.speed < 3.0:
			# có tuyến thì dựng xe quay luôn về hướng cần đi
			bike.back_to_road(gps.route_heading())
			cam.snap()
		else:
			hud.toast("Dừng lại rồi mới dựng xe được")
	elif event.is_action_pressed("debug"):
		hud.debug_label.visible = not hud.debug_label.visible
	elif event is InputEventKey and event.pressed and event.keycode == KEY_F9:
		_report_line()

func _open_phone() -> void:
	if director.state != "idle":
		hud.toast("Đang có cuốc: %s" % director.ride.get("name", ""))
		return
	if offers.is_empty() or Game.s.clock - _offers_clock > 25.0:
		offers = Story.make_offers(bike.position, 3)
		_offers_clock = Game.s.clock
	screens.show_phone(offers, true)
	_menu_pause(true)

func _toggle_big_map() -> void:
	var mm := hud.minimap
	mm.big = not mm.big
	if mm.big:
		mm.anchor_left = 0.5
		mm.anchor_right = 0.5
		mm.anchor_top = 0.5
		mm.anchor_bottom = 0.5
		mm.offset_left = -500
		mm.offset_right = 500
		mm.offset_top = -480
		mm.offset_bottom = 480
	else:
		mm.anchor_left = 1.0
		mm.anchor_right = 1.0
		mm.anchor_top = 0.0
		mm.anchor_bottom = 0.0
		mm.offset_left = -300
		mm.offset_right = -24
		mm.offset_top = 24
		mm.offset_bottom = 300
	mm.queue_redraw()

func _report_line() -> void:
	var f := FileAccess.open("user://bao_loi_thoai.txt", FileAccess.READ_WRITE if FileAccess.file_exists("user://bao_loi_thoai.txt") else FileAccess.WRITE)
	if f:
		f.seek_end()
		f.store_line("%s %s | %s: %s" % [Game.day_label(), Game.clock_text(), hud.last_line.who, hud.last_line.text])
		f.close()
	hud.toast("Đã đánh dấu câu thoại để báo lỗi")

# ------------------------------------------------------------------ chat tự do
func _start_chat() -> void:
	if director.state != "riding" and director.state != "detour":
		hud.toast("Chỉ trò chuyện được khi đang chở khách")
		return
	if hud.choices_open():
		return
	if director.try_open_chat():
		_chat_active = true
		Engine.time_scale = 0.35
		bike.forced_assist = true
		cam.cinematic = true

func _on_chat_submitted(text: String) -> void:
	text = text.strip_edges()
	hud.close_chat()
	_end_chat()
	if text != "":
		director.submit_chat(text)

func _end_chat() -> void:
	_chat_active = false
	Engine.time_scale = _test_ts
	bike.forced_assist = false
	cam.cinematic = false

# ------------------------------------------------------------------ kết quả
func _on_ride_finished(res: Dictionary) -> void:
	_end_chat()
	_last_result = res
	Sfx.play("coin", -6.0)
	screens.show_result(res)
	_menu_pause(true)

func _on_result_closed(waited: bool) -> void:
	if not waited:
		return
	Game.advance(1.0)
	var r: Dictionary = _last_result.get("ride", {})
	if r.get("id", "") == "hung_1" and Game.flag("hung_phone"):
		Game.set_flag("hung_busstop")
		Game.log_history("Ông Hưng không vào nhà. Ông ra bến xe buýt bên kia đường, ngồi một mình, mở cái điện thoại cũ.")
		hud.narrate("Ông Hưng không đi vào ngõ nào. Ông băng qua đường, ngồi xuống ghế chờ xe buýt, mở cái điện thoại cũ ra nhìn rất lâu.", ["hung", "busstop"])
	elif r.get("id", "") == "linh_1" and Game.flag("linh_t"):
		Game.set_flag("linh_saw_man")
		hud.narrate("Linh chưa vào quán. Một người đàn ông đội mũ lưỡi trai đứng chờ cô ở cửa, nói gì đó rất ngắn. Cô cúi đầu.", ["linh", "T"])
	else:
		hud.narrate("Bạn đứng chờ một phút. Phố vẫn ồn như thế.")

# ------------------------------------------------------------------ buổi trong ngày
func _end_phase() -> void:
	if director.state != "idle":
		director.cancel()
	var earned: int = Game.s.earned_total - _phase_money
	var rides: int = Game.s.rides - _phase_rides
	var lines: Array = ["Buổi %s: %d cuốc, kiếm được %s." % [Game.phase_name().to_lower(), rides, Game.fmt_money(earned)]]
	match Game.s.phase:
		"sang":
			Game.add_money(-30000, "Cơm trưa")
			lines.append("Cơm bụi trưa: 30.000đ. Bạn ngồi nghỉ dưới gầm cầu vượt, xem lại tin nhắn.")
		"chieu":
			if Game.s.day >= 7:
				_show_ending()
				return
			Game.add_money(-35000, "Cơm tối")
			lines.append("Bát phở vội: 35.000đ. Trời tối nhanh, đèn đường bật lên.")
		"toi":
			if Game.s.get("night_extended", false):
				lines.append("Bốn giờ sáng. Bạn dắt xe vào ngõ, cả khu trọ đang ngủ.")
				screens.show_choice("Hết ca đêm", lines, ["Về phòng ngủ"], func(_i): _room_end())
			elif Game.s.get("drank_tonight", false):
				screens.show_choice("Hết buổi tối", lines, ["Về phòng trọ"], func(_i): _room_end())
			else:
				lines.append("Đêm vắng, giá cao hơn, nhưng sáng mai sẽ mệt. Nghe nói chợ Long Biên họp từ một giờ sáng.")
				screens.show_choice("Hết buổi tối", lines, ["Về phòng trọ", "Chạy ca đêm tới 4 giờ sáng"], func(i):
					if i == 1:
						_start_night()
					else:
						_room_end())
			_menu_pause(true)
			return
	screens.show_phase_end("Hết buổi " + Game.phase_name().to_lower(), lines, "Đi tiếp")
	_menu_pause(true)

func _start_night() -> void:
	Game.s.night_extended = true
	Game.s.clock = max(Game.s.clock, 24 * 60 + 15)
	_phase_money = Game.s.earned_total
	_phase_rides = Game.s.rides
	offers = []
	Game.save()
	hud.toast("Ca đêm: giá cao hơn, tới 4 giờ sáng")

func _room_end() -> void:
	## Cuối ngày ở phòng trọ: góp tiền nhà, rồi các cảnh có lựa chọn, rồi đi ngủ.
	var share := 100000
	if Game.s.money > 300000 and Game.s.rent_debt > 0:
		share = min(share, Game.s.rent_debt)
		Game.add_money(-share, "Góp tiền nhà")
		Game.s.rent_debt -= share
		hud.toast("Góp %s tiền nhà, còn nợ %s" % [Game.fmt_money(share), Game.fmt_money(Game.s.rent_debt)])
	_play_events(Week.events(Game.s.day, "toi", "end"), _next_phase)

func _play_events(list: Array, done: Callable) -> void:
	if list.is_empty():
		done.call()
		return
	var ev: Dictionary = list.pop_front()
	Game.set_flag("ev_" + ev.id)
	var opts: Array = ev.options.filter(func(o): return not o.has("if") or Story.cond(o["if"]))
	var title: String = Story.fill(ev.title)
	screens.show_choice(title, Story.fill_list(ev.lines), Story.fill_list(opts.map(func(o): return o.t)), func(i):
		var o: Dictionary = opts[i]
		var fx: Dictionary = o.get("fx", {})
		_week_fx(fx)
		if o.has("after"):
			var btns: Array = ["Về phòng nghỉ luôn", "Vẫn dắt xe đi chạy"] if fx.has("drank") else ["Tiếp"]
			screens.show_choice(title, Story.fill_list(o.after), btns, func(k):
				if fx.has("drank") and k == 0:
					_room_end()
				else:
					_play_events(list, done))
			_menu_pause(true)
		else:
			_play_events(list, done))
	_menu_pause(true)

func _week_fx(fx: Dictionary) -> void:
	if fx.has("money"):
		Game.add_money(fx.money, fx.get("reason", "Chi tiêu"))
	for k in fx.get("rel", {}):
		Game.add_rel(k, fx.rel[k])
	if fx.has("flag"):
		for f in (fx.flag if fx.flag is Array else [fx.flag]):
			Game.set_flag(f)
	if fx.has("energy"):
		Game.s.energy = clamp(Game.s.energy + fx.energy, 0.0, 100.0)
	if fx.has("skip_to"):
		Game.s.clock = max(Game.s.clock, float(fx.skip_to))
	if fx.has("drank"):
		Game.s.drank_tonight = true
	if fx.has("item") and not (fx.item in Game.s.items):
		Game.s.items.append(fx.item)
	if fx.has("rent"):
		Game.add_money(-Game.s.rent_debt + 50000, "Tiền nhà")
		Game.s.rent_debt = 0
	if fx.has("history"):
		Game.log_history(Story.fill(fx.history))
	if fx.has("alleys"):
		var left: int = fx.alleys
		var order := range(map.edges.size())
		order.shuffle()
		for e in order:
			if left > 0 and map.edges[e].hidden and Game.know_alley(e):
				left -= 1

func _next_phase() -> void:
	if not playing:
		return
	match Game.s.phase:
		"sang":
			Game.s.phase = "chieu"
			Game.s.clock = 13 * 60
		"chieu":
			Game.s.phase = "toi"
			Game.s.clock = 18 * 60 + 30
		"toi":
			var night: bool = Game.s.get("night_extended", false)
			Game.s.night_extended = false
			Game.s.drank_tonight = false
			Game.s.day += 1
			Game.s.phase = "sang"
			Game.s.clock = 6 * 60 + 30
			Game.s.energy = 50.0 if night else 85.0
			Game.s.ai_turns_day = 0
			if Week.MOM_MSGS.has(Game.s.day):
				Game.add_message(Game.s.mom.capitalize(), Story.fill(Week.MOM_MSGS[Game.s.day]))
			_place_at("phongtro")
			_build_near()
			cam.snap()
	_phase_money = Game.s.earned_total
	_phase_rides = Game.s.rides
	offers = []
	police.place_for_phase(Game.s.day, Game.s.phase)
	street.clear()
	Game.phase_changed.emit(Game.s.day, Game.s.phase)
	hud.toast("%s · %s" % [Game.day_label(), Game.phase_name()])
	_menu_pause(false)
	_play_events(Week.events(Game.s.day, Game.s.phase, "start"), func(): Game.save())

func _on_pulled_over(reason: String, fine: int, lines: Array) -> void:
	Sfx.play("whistle", -4.0)
	bike.speed = 0.0
	if fine > 0 and reason != "alcohol":
		streets.police_scene(reason, fine, lines, func(): pass)
		return
	if fine > 0:
		Game.add_money(-fine, "Nộp phạt")
		Game.s.fines += 1
		Game.advance(8.0)
	else:
		Game.advance(1.0)
	screens.show_choice("Cảnh sát giao thông", lines, ["Nộp phạt" if fine > 0 else "Đi tiếp"], func(_i):
		if reason == "alcohol":
			director.cancel()
			_room_end())
	_menu_pause(true)

func _show_ending() -> void:
	playing = false
	Game.clear_save()
	screens.show_ending(Week.ending(), func(): get_tree().reload_current_scene())
	get_tree().paused = true

# ------------------------------------------------------------------ mỗi khung hình
func _build_near() -> void:
	if not _bot:
		city.build_all_near(bike.position)

func _apply_time() -> void:
	sky.update_time(Game.s.clock, Game.s.day)
	city.set_night(sky.night, sky.wet)
	bike.set_night(sky.night)
	waypoint.set_night(sky.night)
	street.set_night(sky.night)
	Sfx.set_rain(sky.rain_amount)

func _process(delta: float) -> void:
	if bike == null or hud == null:
		return
	if not _bot:
		city.update_stream(bike.position)
		city.build_next(5.0)
	_apply_time()
	Sfx.set_engine(clamp(abs(bike.speed) / Bike.MAX_SPEED, 0.0, 1.0), Inputs.drive("throttle"), playing)
	if not playing or get_tree().paused:
		return
	bike.wobble = 0.0 if Game.s.energy > 20.0 else (20.0 - Game.s.energy) / 20.0
	if not bike.input_enabled:
		# chế độ tự lái để kiểm thử: dừng hẳn khi tới điểm đón / trả
		var tgt: Vector3 = director.ride.get("pickup_pos", Vector3.ZERO) if director.state == "to_pickup" else director.ride.get("drop_pos", Vector3.ZERO)
		bike.autopilot_speed = 0.0 if (director.state != "idle" and bike.position.distance_to(tgt) < 9.0) else 10.0
	streets.enabled = bike.input_enabled
	streets.tick(delta)
	if get_tree().paused:
		return
	_check_road_rules(delta)
	if get_tree().paused:
		return
	_update_status()
	# hết giờ buổi
	if Game.s.clock >= Game.phase_end() and director.state == "idle" and not screens.is_open():
		_end_phase()
		return
	# điện thoại kêu khi có cuốc mới
	if director.state == "idle":
		_ping_t -= delta
		if _ping_t <= 0.0:
			_ping_t = 35.0
			Sfx.play("msg", -10.0)
			hud.toast("Có cuốc mới · nhấn P")
	if hud.debug_label.visible:
		hud.debug_label.text = "fps %d · xe %d · khối %d · điểm %.0f · %s" % [Engine.get_frames_per_second(), traffic.vehicles.size(), city.chunks.size(), director.score_now(), str(director.components())]

func _check_road_rules(delta: float) -> void:
	var p := bike.position
	var n := map.nearest_node(p)
	if n >= 0:
		var r := city.node_radius(n) + 1.0
		var inside := map.nodes[n].distance_to(p) < r
		if inside and n != _last_node:
			_last_node = n
			if abs(bike.speed) > 3.0 and traffic.light_state(n, bike.forward()) == "red":
				director.on_red_light()
				if police.on_red_light():
					return
				hud.toast("Vượt đèn đỏ!", UIKit.RED)
				streets.shout("vuot_den", p + bike.forward() * 6.0)
				Sfx.play("whistle", -14.0)
		elif not inside and n == _last_node and map.nodes[n].distance_to(p) > r + 6.0:
			_last_node = -1
	var e := bike.current_edge
	if e >= 0:
		if map.is_wrong_way(e, bike.forward()) and abs(bike.speed) > 2.0:
			director.on_wrong_way(delta)
			if _wrong_edge != e:
				_wrong_edge = e
				if police.on_wrong_way():
					return
				hud.toast("Đường một chiều: bạn đang đi ngược chiều", UIKit.RED)
		elif _wrong_edge == e and not map.is_wrong_way(e, bike.forward()):
			_wrong_edge = -1
		if map.edges[e].hidden and Game.know_alley(e):
			hud.toast("Bạn vừa đi qua một ngõ tắt: %s" % map.edges[e].name, UIKit.TEAL)
			Sfx.play("ding", -8.0)
			if gps.active:
				gps.compute()

func _update_status() -> void:
	var t := ""
	match director.state:
		"idle":
			t = "Đang rảnh · nhấn P để nhận cuốc"
		"to_pickup":
			t = "Đi đón %s · %s · còn %d m" % [director.ride.name, director.ride.pickup_label, int(gps.remaining)]
		"riding":
			t = "Đang chở %s → %s" % [director.ride.name, director.ride.drop_label]
		"detour":
			t = "Ghé %s" % director.ride.get("detour", {}).get("label", "")
	if director.chat_locked:
		t += " · chưa nói chuyện được"
	hud.status_label.text = t
