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
var wild: WildDirector
var lamps: StreetLamps
var stage: Stage
var homelife: HomeDirector
var feed: PhoneFeed

var playing := false
var board: RideBoard
var _last_node := -1
var _wrong_edge := -1
var _phase_money := 0
var hangouts: Hangouts
var roadside: Roadside
var _phase_rides := 0
var _last_result := {}
var _chat_active := false
var _shot := false
var _bot := false

var loader: Loader

func _ready() -> void:
	Sys.a_warm("narr00")
	if OS.has_feature("web"): JavaScriptBridge.get_interface("window").ctHide = func(_a): _go_away()
	loader = Loader.new()
	add_child(loader)
	map = CityMap.new()
	Story.map = map
	CityLink.fill(map)
	sky = DayNight.new()
	add_child(sky)
	city = CityBuilder.new()
	add_child(city)
	city.setup(map)
	bike = Bike.new()
	bike.map = map
	add_child(bike)
	_place_at("phongtro")
	cam = ChaseCamera.new()
	cam.target = bike
	add_child(cam)
	cam.current = true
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
	hud.minimap.pumps = Sys.pumps()
	hud.minimap.native = true
	hud.mirror.visible = false
	hud.speed_label.visible = false
	hud.unit_.visible = false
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
	add_child(Effects.new())
	stage = Stage.new()
	add_child(stage)
	screens = Screens.new()
	add_child(screens)
	board = RideBoard.new()
	board.m = self
	add_child(board)
	screens.board = board
	board.changed.connect(screens.refresh_ride)
	feed = PhoneFeed.new()
	add_child(feed)
	var wallet := Wallet.new()
	wallet.m = self
	add_child(wallet)
	hangouts = Hangouts.new()
	hangouts.m = self
	hangouts.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hangouts)
	roadside = Roadside.new()
	roadside.m = self
	roadside.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(roadside)
	homelife = HomeDirector.new()
	homelife.m = self
	screens.home = homelife
	add_child(homelife)
	wild = WildDirector.new()
	add_child(wild)
	wild.setup(self)
	streets = StreetDirector.new()
	add_child(streets)
	streets.setup(self)
	race = Race.new()
	add_child(race)
	race.setup(self)
	screens.race = race
	streets.log_on = "--log" in OS.get_cmdline_user_args()
	_connect()
	cam.snap()
	Sfx.start_loops()
	_apply_time()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--autoweek="):
			var bot: Node = autoweek.new()
			bot.m = self
			_bot = true
			seed(int(a.split("=")[1]))
			bot.rng.seed = int(a.split("=")[1])
			Story.rng.seed = int(a.split("=")[1])
			add_child(bot)
			var from := ""
			for b in OS.get_cmdline_user_args():
				if b.begins_with("--home="): from = b.split("=")[1]
			_on_new_game("Tùng", from)
			return
	stage.open("phong", {"time": "sang", "dao": true})
	screens.show_title(Game.has_save())
	_menu_pause(true)

func _load(text: String) -> void:
	## Dựng phố quanh xe sau màn "đang tải". Gọi bằng await, xong thì gọi loader.done().
	if _bot: return
	_menu_pause(true)
	await loader.begin(text)
	while Sys.city_ready() < 0.99:
		loader.progress(Sys.city_ready())
		await get_tree().process_frame

func _connect() -> void:
	bike.bumped.connect(func(s):
		director.on_bump(s)
		cam.shake(0.25 * s)
		Sfx.play("bump", -8.0))
	bike.crashed.connect(func(s):
		race.broke()
		director.on_crash(s)
		cam.shake(0.8 * s)
		Sfx.play("crash", -4.0))
	bike.hard_brake.connect(director.on_hard_brake)
	hud.skip_line.connect(director.skip_line)
	hud.chat_submitted.connect(_on_chat_submitted)
	hud.chat_cancelled.connect(_end_chat)
	director.ride_finished.connect(_on_ride_finished)
	director.state_changed.connect(func(_s): board.clear())
	screens.new_game_requested.connect(_on_new_game)
	screens.continue_requested.connect(_on_continue)
	screens.free_requested.connect(_on_free)
	screens.hour_requested.connect(func(h):
		# tua tới lần gần nhất đồng hồ chỉ giờ ấy; khách đang chở thì giờ hẹn dời theo
		var jump := fposmod(h * 60.0 - Game.s.clock, 1440.0)
		Game.s.clock += jump
		for k in ["deadline", "board_clock", "arrive_clock"]:
			if director.ride.has(k):
				director.ride[k] += jump
		_free_phase())
	screens.quit_requested.connect(func(): get_tree().reload_current_scene())
	screens.offer_chosen.connect(func(o):
		_accept(o))
	screens.result_closed.connect(_on_result_closed)
	screens.phase_continue.connect(_next_phase)
	screens.end_phase_requested.connect(_end_phase)
	bike.stuck.connect(func(): hud.toast("Đang gỡ kẹt: giữ ga và lái ra đường, hoặc nhấn R"))
	screens.closed.connect(func():
		if playing:
			_menu_pause(false))
	Story.crisis_support.connect(func():
		_end_chat()
		screens.show_crisis()
		_menu_pause(true))

func on_wheelie(sec: float, dist: float, best: bool) -> void:
	if dist < 8.0: return
	race.wheelie(dist)
	hud.toast("Bốc đầu %d m, %.1f giây%s" % [roundi(dist), sec, " · kỷ lục mới!" if best and dist > 25.0 else ""])
	if director.state in ["riding", "detour"]: director.on_crash(0.25)
	if police.near_post(): police.pull("speed")

func _accept(o: Dictionary) -> void:
	## Lưu đúng lúc nhận cuốc. Tắt máy giữa đường thì lần sau đón lại khách này.
	director.accept(o)
	Sys.a_warm(Voice.voice_key(o.get("char", "guest"), o))
	board.clear()
	_note_place()
	Game.s.resume = var_to_str(o)
	Game.save()

func _note_place() -> void:
	Game.s.at = [bike.position.x, bike.position.z, bike.yaw]

func _safe_to_save() -> bool:
	return playing and director.state == "idle" and not get_tree().paused and not screens.is_open() and streets._pending.is_empty() and Game.s.get("scene", "") == ""

func _autosave() -> void:
	if _safe_to_save():
		_note_place()
		Game.save()

func _scene(k: String) -> void:
	## Đang ở cảnh nào giữa hai buổi: morning, start, end; rỗng là đang ngoài đường.
	Game.s.scene = k
	_note_place()
	Game.save()

func _go_away() -> void:
	## Tab bị ẩn, máy ngủ: lưu lại và tạm dừng.
	_autosave()
	if playing and not get_tree().paused and not screens.is_open() and not hud.chat_open():
		screens.show_pause()
		_menu_pause(true)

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

# ------------------------------------------------------------------ vào game
func _on_new_game(name: String, home: String, call_idx: int = -1) -> void:
	Game.new_game(name, home, call_idx)
	ContentLink.start_again()
	_place_at("phongtro")
	await _load("Xóm trọ Triều Khúc, " + Game.day_label())
	cam.snap()
	_start_playing()
	loader.done()
	_scene("morning")
	feed.clear()
	homelife.morning(func():
		_scene("")
		stage.close()
		cam.snap()
		screens.show_phase_end("Đầu ngõ trọ Triều Khúc", [Narr.FIXED.help1, Narr.FIXED.help2], "Nổ máy", false)
		_menu_pause(true))

func _on_free() -> void:
	## Chạy tự do: không ngày giờ, không truyện, không lưu. Lượt chơi đang lưu giữ nguyên.
	Game.new_game()
	Game.s.free = true
	Game.s.day = 5
	Game.s.clock = 8 * 60.0
	Game.s.messages = []
	Game.s.easy = race.easy
	_place_at("hoguom")
	await _load("Hồ Gươm, một sáng cuối năm")
	loader.done()
	stage.close()
	cam.snap()
	_start_playing()
	feed.clear()
	wild.new_phase()
	_menu_pause(false)
	hud.toast("Chạy tự do: đi đâu cũng được. K đua xe, P nhận khách, Esc chỉnh đường phố")

func _free_phase() -> void:
	## Đồng hồ cứ chạy tiếp qua nửa đêm. Qua buổi thì báo, đổi chốt công an, đổi chuyện ngoài phố.
	var h: float = fmod(Game.s.clock / 60.0, 24.0)
	var part := "Sáng" if h >= 6.0 and h < 12.0 else ("Chiều" if h >= 12.0 and h < 18.0 else ("Tối" if h >= 18.0 and h < 23.0 else "Khuya"))
	Game.s.free_day = int(Game.s.clock / 1440.0) + 1
	if part == Game.s.get("free_part", ""):
		return
	var first: bool = not Game.s.has("free_part")
	Game.s.free_part = part
	if not first:
		hud.toast({"Sáng": "Trời sáng. Ngày thứ %d trên phố" % Game.s.free_day, "Chiều": "Trưa rồi, sang buổi chiều",
			"Tối": "Phố lên đèn, sang buổi tối", "Khuya": "Khuya rồi, đường vắng dần"}[part])
	if part == "Sáng":
		Game.s.drank_tonight = false
	var ph: String = {"Sáng": "sang", "Chiều": "chieu"}.get(part, "toi")
	if ph != Game.s.phase:
		Game.s.phase = ph
		police.place_for_phase(Game.s.day, ph)
		wild.new_phase()

var _save_t := 8.0
var race = null

func _on_continue() -> void:
	if not Game.load_save():
		Game.new_game()
	if director.state != "idle":
		var keep = Game.s.get("resume")
		director.cancel()
		if keep != null:
			Game.s.resume = keep
	_place_at("phongtro")
	var at = Game.s.get("at")
	if at is Array and at.size() == 3:
		bike.place(Vector3(at[0], 0, at[1]), Vector3(sin(at[2]), 0, cos(at[2])))
	await _load("Chơi tiếp: %s, %s" % [Game.day_label(), Game.phase_name().to_lower()])
	loader.done()
	cam.snap()
	_start_playing()
	_menu_pause(false)
	var from: Array = Game.s.get("phase_from", [Game.s.earned_total, Game.s.rides])
	_phase_money = int(from[0])
	_phase_rides = int(from[1])
	var sc: String = Game.s.get("scene", "morning" if Game.s.phase == "sang" and Game.s.clock < 6 * 60 + 40 else "")
	if Game.s.has("resume"):
		var o = str_to_var(Game.s.resume)
		Game.s.erase("resume")
		if o is Dictionary and o.has("pickup_pos"):
			_accept(o)
			hud.toast("Chơi tiếp: %s vẫn đang đợi bạn" % o.name)
	elif sc == "morning":
		homelife.morning(_start_events)
	elif sc == "start":
		_start_events()
	elif sc == "end":
		_end_phase()

func _start_playing() -> void:
	playing = true
	race.stop()
	race.apply()
	_phase_money = Game.s.earned_total
	_phase_rides = Game.s.rides
	board.clear()
	_apply_time()
	police.place_for_phase(Game.s.day, Game.s.phase)
	street.clear()
	Game.s.phase_from = [_phase_money, _phase_rides]

func _menu_pause(on: bool) -> void:
	Game.paused = on
	Game.clock_running = playing and not on
	get_tree().paused = on
	if on and hud.chat_open():      # có bảng hiện lên giữa lúc gõ chữ: cất ô chat, không thì phím lái bị khóa
		hud.close_chat()
		_end_chat()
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
	if (event.is_action_pressed("blink_right") or event.is_action_pressed("reply_ok")) and wild.sit_down():
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("phone"):
		_open_phone()
	elif Game.s.get("free", false) and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_K:
		race.show_menu()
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
		Sys.cam_mode()
	elif event.is_action_pressed("reset"):
		if bike.speed < 3.0:
			# có tuyến thì dựng xe quay luôn về hướng cần đi
			bike.back_to_road(gps.route_heading())
			cam.snap()
		else:
			hud.toast("Dừng lại rồi mới dựng xe được")

func _open_phone() -> void:
	if race.racing():
		hud.toast("Đua xong rồi hẵng nhận khách")
		return
	if director.state != "idle":
		hud.toast("Đang có cuốc: %s" % director.ride.get("name", ""))
		return
	screens.show_phone(not Game.s.get("free", false))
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

# ------------------------------------------------------------------ chat tự do
func _start_chat() -> void:
	if director.state != "riding" and director.state != "detour":
		hud.toast("Chỉ trò chuyện được khi đang chở khách")
		return
	if hud.choices_open() and not director._talk_open:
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
	Engine.time_scale = 1.0
	bike.forced_assist = false
	cam.cinematic = false

# ------------------------------------------------------------------ kết quả
func _on_ride_finished(res: Dictionary) -> void:
	wild.good_ride(res)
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
		hud.narrate(Narr.FIXED.wait_hung, ["hung", "busstop"])
	elif r.get("id", "") == "linh_1" and Game.flag("linh_t"):
		Game.set_flag("linh_saw_man")
		hud.narrate(Narr.FIXED.wait_linh, ["linh", "T"])
	else:
		hud.narrate(Narr.FIXED.wait)

# ------------------------------------------------------------------ buổi trong ngày
func _end_phase() -> void:
	if director.state != "idle":
		director.cancel()
	_scene("end")
	var earned: int = Game.s.earned_total - _phase_money
	var rides: int = Game.s.rides - _phase_rides
	var lines: Array = ["Buổi %s: %d cuốc, kiếm được %s." % [Game.phase_name().to_lower(), rides, Game.fmt_money(earned)]]
	var out: Dictionary = Game.spent_since(Game.s.day, Game.PHASES[Game.s.phase].start)
	if out.all > 0:
		lines[0] += " Chi hết %s%s." % [Game.fmt_money(out.all), ", trong đó xăng %s" % Game.fmt_money(out.gas) if out.gas > 0 else ""]
	if Game.s.phase == "toi":
		lines.append(Game.goal_line())
	if rides == 0 and Game.s.clock >= Game.phase_end() - 30:
		var met: int = int(Game.s.get("phase_roam", 0))
		lines.append(ContentWild.IDLE_ROAM % met if met > 0 else ContentWild.IDLE)
		Game.inc("idle_phases")
	elif rides > 0:
		Game.s.flags.erase("idle_phases")
	match Game.s.phase:
		"sang":
			homelife.meal(lines, _next_phase)
			return
		"chieu":
			if Game.s.day >= 7:
				_show_ending()
				return
			homelife.meal(lines, _next_phase)
			return
		"toi":
			if Game.s.get("night_extended", false):
				lines.append(Narr.FIXED.four)
				screens.show_choice("Hết ca đêm", lines, ["Về phòng ngủ"], func(_i): _room_end())
			elif Game.s.get("drank_tonight", false):
				screens.show_choice("Hết buổi tối", lines, ["Về phòng trọ"], func(_i): _room_end())
			else:
				lines.append(Narr.FIXED.late)
				screens.show_choice("Hết buổi tối", lines, ["Về phòng trọ", "Chạy ca đêm tới 4 giờ sáng"], func(i):
					if i == 1:
						_start_night()
					else:
						_room_end())
			_menu_pause(true)

func _start_night() -> void:
	Game.s.night_extended = true
	Game.inc("nights")
	Game.s.clock = max(Game.s.clock, 24 * 60 + 15)
	_phase_money = Game.s.earned_total
	_phase_rides = Game.s.rides
	board.clear()
	Game.s.phase_from = [_phase_money, _phase_rides]
	_scene("")
	hud.toast("Ca đêm: giá cao hơn, tới 4 giờ sáng")

func _room_end() -> void:
	## Cuối ngày ở phòng trọ: góp tiền nhà, rồi các cảnh có lựa chọn, rồi đi ngủ.
	var share := 100000
	# chưa có vé thì để dành mua vé trước, dư ra mới góp tiền nhà
	var keep: int = 200000 + (0 if Game.s.promises.get("ve", false) else Game.ticket_price())
	if Game.s.money > keep and Game.s.rent_debt > 0:
		share = min(share, Game.s.rent_debt)
		Game.s.rent_debt -= share
		Game.add_money(-share, "Góp tiền nhà (còn nợ %s)" % Game.fmt_money(Game.s.rent_debt))
	_play_events(Week.events(Game.s.day, "toi", "end"), func(): homelife.sleep(_next_phase))

func _play_events(list: Array, done: Callable) -> void:
	if list.is_empty():
		done.call()
		return
	var ev: Dictionary = list.pop_front()
	Game.set_flag("ev_" + ev.id)
	var opts: Array = ev.options.filter(func(o): return not o.has("if") or Story.cond(o["if"]))
	if opts.is_empty():
		opts = ev.options      # không bao giờ để bảng trống nút
	var title: String = Story.fill(ev.title)
	var sc: Dictionary = HomeLife.scene(ev)
	var lines: Array = Story.fill_list(ev.lines)
	if sc.get("at", [""])[0] == "phong" and Game.s.phase == "toi" and ev.id in ["d0_room", "d1_room", "d3_room", "d5_medat", "d6_room"]:
		var rl := ContentDeep.room_line()
		if rl != "":
			lines.append(rl)
	var texts: Array = Story.fill_list(opts.map(func(o): return o.t))
	var caller: String = {"d2_video": Game.s.mom.capitalize(), "d5_video": "Em gái"}.get(ev.id, Game.s.dad.capitalize()) if sc.get("view", "") == "call" else ""
	var picked := func(i: int) -> void:
		var o: Dictionary = opts[i]
		var fx: Dictionary = o.get("fx", {})
		_week_fx(fx)
		var go := _show_ending if fx.has("end") else func(): _play_events(list, done)
		if not o.has("after"):
			go.call()
			return
		var next = null
		if sc.has("after"):
			var k: int = ev.options.find(o)
			next = sc.after[k] if k < sc.after.size() else null
		if next != null:
			stage.open(next[0], next[1])
		var btns: Array = ["Về phòng nghỉ luôn", "Vẫn dắt xe đi chạy"] if fx.has("drank") else ["Tiếp"]
		if o.has("hang"):      # cảnh có việc để làm trước rồi mới kể tiếp
			hangouts.run(o.hang, Story.fill_list(o.get("open", [])), func():
				screens.show_choice(title, Story.fill_list(o.after), btns, func(k):
					if fx.has("drank") and k == 0:
						_room_end()
					else:
						_play_events(list, done))
				_menu_pause(true))
			return
		screens.show_choice("" if caller != "" or sc.get("view", "") == "chat" else title, Story.fill_list(o.after), btns, func(k):
			if fx.has("drank") and k == 0:
				_room_end()
			else:
				_play_events(list, done), caller)
		_menu_pause(true)
	if sc.has("at") and caller == "":
		stage.open(sc.at[0], sc.at[1])
	if sc.has("shots"):
		screens.cues = sc.shots.map(func(k): return func(): stage.shot(k))
	if caller != "":
		screens.show_incoming(caller, func():
			stage.open(sc.at[0], sc.at[1])
			screens.show_choice("", lines, texts, picked, caller)
			_menu_pause(true))
	elif sc.get("view", "") == "chat":
		# tin nhắn thật trên màn hình điện thoại
		var msgs: Array = []
		for l in lines:
			var sm: Array = HomeLife.split_msg(l)
			msgs.append([sm[0], sm[1], l])
			if sm[0] == "": continue
			Game.s.messages.append({"from": sm[0] if not title.contains("“") else "Nhóm " + title.get_slice("“", 1).trim_suffix("”"), "text": sm[1] if not title.contains("“") or sm[0] == "" else "%s: %s" % sm, "day": Game.s.day, "clock": Game.clock_text(), "app": "tin_nha", "read": true})
		screens.show_chat(title.trim_prefix("Tin nhắn ").trim_prefix("từ ").capitalize() if not title.contains("“") else title.trim_prefix("Tin nhắn ").replace("nhóm", "Nhóm"), msgs, texts, picked)
	else:
		screens.show_choice(title, lines, texts, picked)
	_menu_pause(true)

func _week_fx(fx: Dictionary) -> void:
	if fx.has("money"):
		Game.add_money(fx.money, fx.get("reason", "Chi tiêu"))
		Game.s.earned_total -= maxi(0, fx.money)      # không phải tiền chạy xe
	for k in fx.get("rel", {}):
		Game.add_rel(k, fx.rel[k])
	if fx.has("flag"):
		for f in (fx.flag if fx.flag is Array else [fx.flag]):
			Game.set_flag(f)
	if fx.has("energy"):
		Game.add_energy(fx.energy)
	if fx.has("skip_to"):
		Game.s.clock = max(Game.s.clock, float(fx.skip_to))
	if fx.has("drank"):
		Game.s.drank_tonight = true
	if fx.has("helped"):
		Game.s.helped += 1
	if fx.has("refund"):
		Game.add_money(-3500000 if Game.flag("t_carry2") else -1500000, "Nộp lại tiền của T.")
	if fx.has("rent_cut"):
		var cut: int = mini(fx.rent_cut, Game.s.rent_debt)
		Game.s.rent_debt -= cut
		if fx.rent_cut > cut:
			Game.add_money(fx.rent_cut - cut, "Bạn cùng phòng góp bù tiền nhà")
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
			Game.s.energy = 45.0 if night else 70.0
			Game.s.ai_turns_day = 0
			wild.night()
			if night and Game.count("nights") == 3:
				Game.add_message("Đạt", "Ba đêm rồi mày không ngủ. Thêm đêm nữa là ngã đấy, tao nói thật.")
			var gas: int = clampi(int(Game.s.get("bot_m", 0.0) * 3.8), 0, maxi(0, Game.s.money))
			Game.s.bot_m = 0.0
			if gas > 0 and _bot:
				Game.add_money(-gas, "Đổ xăng")
			_place_at("phongtro")
			await _load(Game.day_label())
			loader.done()
			cam.snap()
	_phase_money = Game.s.earned_total
	_phase_rides = Game.s.rides
	board.clear()
	wild.new_phase()
	if Game.count("idle_phases") >= 2:      # mải rong chơi: có người đang tìm mình
		var wait_ := Story.available_encounters()
		if not wait_.is_empty():
			Game.s.flags.erase("idle_phases")
			homelife.later(12.0, ContentWild.IDLE_MSG[0], ContentWild.IDLE_MSG[1].replace("{khach}", Story.chars()[wait_[0].char].name))
	police.place_for_phase(Game.s.day, Game.s.phase)
	street.clear()
	Game.phase_changed.emit(Game.s.day, Game.s.phase)
	hud.toast("%s · %s" % [Game.day_label(), Game.phase_name()])
	_menu_pause(false)
	Game.s.phase_from = [_phase_money, _phase_rides]
	if Game.s.phase == "sang":
		_scene("morning")
		homelife.morning(_start_events)
	else:
		_start_events()

func _start_events() -> void:
	_scene("start")
	_play_events(Week.events(Game.s.day, Game.s.phase, "start"), func(): _scene(""))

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
	var e := Week.ending()
	ContentLink.remember(e.title)
	screens.cues = e.scenes.map(func(q): return null if q == null else func(): stage.open(q[0], q[1]))
	screens.show_ending(e, func():
		Game.clear_save()
		get_tree().reload_current_scene())
	get_tree().paused = true

# ------------------------------------------------------------------ mỗi khung hình
func _apply_time() -> void:
	sky.weather(Game.s.day, Game.s.phase if playing and not Game.s.get("free", false) else "")
	sky.update_time(Game.s.clock, Game.s.day)
	Sfx.set_rain(sky.rain_amount)

func _process(delta: float) -> void:
	JavaScriptBridge.poll()
	if bike == null or hud == null:
		return
	_apply_time()
	Sfx.set_engine(clamp(abs(bike.speed) / Bike.MAX_SPEED, 0.0, 1.0), Inputs.drive("throttle"), playing)
	if not playing or get_tree().paused:
		return
	bike.wobble = 0.0 if Game.s.energy > 20.0 else (20.0 - Game.s.energy) / 20.0
	_save_t -= delta
	if _save_t <= 0.0:
		_save_t = 8.0
		_autosave()
	streets.enabled = bike.input_enabled
	streets.tick(delta)
	if get_tree().paused:
		return
	if streets.enabled and race.state == "":
		wild.tick(delta)
		if get_tree().paused:
			return
	if Game.s.get("free", false):
		_free_phase()
	_check_road_rules(delta)
	if get_tree().paused:
		return
	_update_status()
	if Game.s.clock >= Game.phase_end() and director.state == "idle" and not screens.is_open():
		_end_phase()
		return
	if director.state == "idle" and race.state == "":
		board.tick(delta)

var _red := {}      # đang qua nút lúc đèn của mình đỏ: {n, dir}, xem rẽ đi đâu rồi mới kết luận

var _hint_node := -1

func _hint_right(n: int, p: Vector3) -> void:
	## Sắp rẽ phải mà gặp đèn đỏ: nhắc nút này có được rẽ không, mỗi lần tới nút nhắc một lần.
	var d := map.nodes[n].distance_to(p)
	if d > 60.0:
		_hint_node = -1
	if n == _hint_node or d > 38.0 or not gps.active or gps.next_turn_dir != 1 or gps.next_turn_dist > 45.0:
		return
	if traffic.light_state(n, bike.forward()) == "red" and (map.nodes[n] - p).dot(bike.forward()) > 0.0:
		_hint_node = n
		if traffic.right_on_red(n):
			hud.toast("Có mũi tên xanh: đèn đỏ vẫn được rẽ phải, nhường người đi ngang", UIKit.TEAL)
		else:
			hud.toast("Nút này không có mũi tên xanh: chờ đèn xanh mới rẽ phải", UIKit.GOLD)

func _red_verdict(p: Vector3, inside: bool) -> String:
	## "" chưa biết, "ok" đèn đã xanh hoặc chưa đi, "right" rẽ phải đúng luật, "red" vượt đèn đỏ.
	var dir: Vector3 = _red.dir
	if traffic.light_state(_red.n, dir) != "red":
		return "ok"
	var turn := bike.forward().dot(dir.cross(Vector3.UP))      # 1 là đã quay hẳn sang phải
	var along: float = (p - map.nodes[_red.n]).dot(dir)
	if not inside:
		if bike.forward().dot(dir) > 0.5 and along < 0.0 or bike.speed < 0.0:
			return "ok"      # lùi lại sau vạch
		return "right" if turn > 0.6 and traffic.right_on_red(_red.n) else "red"
	if along > 1.5 and turn < 0.6 or turn < -0.6:
		return "red"      # đi thẳng qua giữa nút, hoặc rẽ trái
	return ""

func _check_road_rules(delta: float) -> void:
	var p := bike.position
	var n := map.nearest_node(p)
	if n >= 0:
		var r := city.node_radius(n) + 1.0
		_hint_right(n, p)
		var inside := map.nodes[n].distance_to(p) < r
		if inside and n != _last_node:
			_last_node = n
			_red = {}
			var ce := bike.current_edge
			var dir := bike.forward()
			if ce >= 0:      # lấy hướng của con đường, xe có đang chéo thì vẫn đúng đèn của mình
				var ed := map.edge_dir(ce)
				if absf(ed.dot(dir)) > 0.5:
					dir = ed * signf(ed.dot(dir))
			if bike.speed > 0.0 and (map.nodes[n] - p).dot(dir) > 0.0 and traffic.light_state(n, dir) == "red":
				_red = {"n": n, "dir": dir}
		if not _red.is_empty() and _red.n == n:
			var what := _red_verdict(p, inside)
			var rd: Vector3 = _red.dir
			if what == "right":
				_red = {}
				hud.toast("Rẽ phải khi đèn đỏ: có mũi tên xanh, đúng luật", UIKit.TEAL)
			elif what == "ok":
				_red = {}
			elif what == "red":
				_red = {}
				director.on_red_light()
				if police.on_red_light():
					return
				wild.add(1.5, "red")
				hud.toast("Nút này không có mũi tên xanh: đèn đỏ không được rẽ phải" if bike.forward().dot(rd.cross(Vector3.UP)) > 0.6 else "Vượt đèn đỏ!", UIKit.RED)
				streets.shout("vuot_den", p + bike.forward() * 6.0)
				Sfx.play("whistle", -14.0)
		if not inside and n == _last_node and map.nodes[n].distance_to(p) > r + 6.0:
			_last_node = -1
	var e := bike.current_edge
	if e >= 0:
		if not Game.relaxed() and map.is_wrong_way(e, bike.forward()) and abs(bike.speed) > 2.0:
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
			t = "Đang đua: %s" % race.tour.get("name", "") if race.racing() else ("K đua xe · P nhận khách" if Game.s.get("free", false) else "Đang rảnh · nhấn P để nhận cuốc")
			if WildDirector.locked():
				t = "Tài khoản bị khóa · P xem việc lặt vặt"
		"to_pickup":
			t = "Đi đón %s · %s · còn %d m" % [director.ride.name, director.ride.pickup_label, int(gps.remaining)]
		"riding":
			t = "Đang chở %s → %s" % [director.ride.name, director.ride.drop_label]
		"detour":
			t = "Ghé %s" % director.ride.get("detour", {}).get("label", "")
	if director.chat_locked:
		t += " · chưa nói chuyện được"
	hud.status_label.text = t
