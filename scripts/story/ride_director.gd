class_name RideDirector
extends Node
## Điều khiển một cuốc xe: đi đón, khách lên xe, chạy kịch bản thoại theo nhịp,
## câu trả lời nhanh có đếm giờ, chat tự do (AI hoặc câu viết sẵn), ghé dọc đường,
## chấm điểm hài lòng ngầm, trả tiền, tip, sao, khách quen.

signal ride_finished(result: Dictionary)
signal ride_started(ride: Dictionary)
signal state_changed(state: String)

var map: CityMap
var bike: Bike
var gps: GPS
var hud: HUD
var traffic: Traffic

var state := "idle"      # idle | to_pickup | riding | detour | done
var ride := {}
var _stack: Array = []   # [[beats, index], ...]
var _wait := {}          # điều kiện đang chờ
var _busy := false       # đang chờ người chơi chọn hoặc AI trả lời
var _pick_cb := Callable()
var _talk_open := false    # bảng đang mở là chuyện phiếm, không phải câu của kịch bản
var _follow := false       # vừa hỏi đáp xong, mời hỏi tiếp
var _quiet_t := 0.0        # đã im bao lâu
var _hold_t := 0.0
var _cur := ""             # câu khách đang nói
var _late := ""
var _late_t := 0.0
var _say_t := 0.0
var _stop_t := 0.0
var _chat_open := false
var _last_chat := ""
var _ai_waiting := false
var chat_locked := false
var _lock_reason := ""
var _detour_wait := 0.0
var _moved := 0.0
var _prev_pos := Vector3.ZERO
var _wrong_t := 0.0
var _in_node := -1
var waypoint: Waypoint
var _board_t := -1.0         # >= 0: khách đang bước ra xe
var _arrived := false        # đã dừng ở điểm trả, khách nói nốt rồi mới xuống
var _hint_t := 0.0

const STOP_R := 16.0         # dừng trong bán kính này là đón / trả được

const MOOD_WORD := {"kho_chiu": -8, "khó chịu": -8, "binh_thuong": 0, "bình thường": 0, "vui": 4, "rat_vui": 8, "rất vui": 8}

# ------------------------------------------------------------------ bắt đầu
func accept(offer: Dictionary) -> void:
	ride = offer.duplicate(true)
	ride.stats = {"bumps": 0, "hard": 0, "crash": 0.0, "red": 0, "wrong": 0.0, "kind": 0, "talk": 0, "chat_gain": 0,
		"speeding": 0.0, "detour_done": false, "silences": 0, "answers": 0}
	ride.flags_this = {}
	state = "to_pickup"
	gps.set_destination(ride.pickup_pos, ride.pickup_label)
	hud.minimap.markers = [{"pos": ride.pickup_pos, "color": UIKit.GOLD}, {"pos": ride.drop_pos, "color": Color(1, 1, 1, 0.35)}]
	_board_t = -1.0
	_arrived = false
	if waypoint:
		waypoint.show_pickup(ride.pickup_pos, _stand_pos(ride.pickup_pos), "%s đang vẫy" % ride.name, ride.shirt, ride.get("hat", ""), ride.get("older", false), is_woman(ride))
	hud.toast("Đã nhận cuốc: đón %s ở %s" % [ride.name, ride.pickup_label])
	hud.toast("Đi theo vạch xanh tới cột sáng vàng, rồi dừng cạnh khách")
	state_changed.emit(state)

func _stand_pos(road: Vector3) -> Vector3:
	# khách đứng trên mép vỉa hè, ngay cạnh chỗ xe tấp vào
	var ne := map.nearest_edge(road, false)
	if ne.edge < 0:
		return road
	var out: Vector3 = road - ne.point
	out.y = 0
	return road + out.normalized() * 2.0

func cancel() -> void:
	if state == "idle":
		return
	_board_t = -1.0
	_arrived = false
	bike.near_stop = false
	bike.input_enabled = not bike.bot
	if waypoint:
		waypoint.clear()
	gps.clear()
	hud.minimap.markers = []
	if state == "riding":
		bike.set_passenger(false)
		hud.mirror.visible = false
	state = "idle"
	ride = {}
	Game.s.erase("resume")
	_close_pick()
	state_changed.emit(state)

func _board() -> void:
	state = "riding"
	ride.board_clock = Game.s.clock
	var dist := _route_len_to(ride.drop_pos)
	ride.route_len = max(dist, 100.0)
	# thời gian khách cần: ước theo tốc độ trung bình 8 m/s, đổi sang phút trong game
	var est_min: float = ride.route_len / 8.0 * Game.GAME_MIN_PER_SEC
	ride.eta_min = est_min
	ride.deadline = Game.s.clock + est_min * ride.get("slack", 1.45) + 2.0
	var cargo: bool = ride.get("cargo", false)      # chở hàng: không ai ngồi sau
	var who: String = str(ride.get("name", ""))
	var woman := is_woman(ride)
	bike.set_passenger(not cargo, ride.shirt, woman)
	hud.mirror.female = woman
	hud.mirror.visible = not cargo
	hud.mirror.shirt = ride.shirt
	hud.mirror.hat = ride.get("hat", "helmet")
	hud.mirror.older = ride.get("older", false)
	hud.mirror.mood = 0.0
	gps.set_destination(ride.drop_pos, ride.drop_label)
	hud.minimap.markers = [{"pos": ride.drop_pos, "color": UIKit.TEAL}]
	if waypoint:
		waypoint.show_drop(ride.drop_pos, ride.drop_label)
	var again := ContentDeep.memory(ride.get("char", ""))      # khách nhớ chuyến trước
	_stack = [[([{"say": again}] if again != "" else []) + ride.beats, 0]]
	_wait = {}
	_busy = false
	_late = ""
	_follow = false
	_quiet_t = 0.0
	_say_t = 0.0
	_prev_pos = bike.position
	_moved = 0.0
	var key: String = ride.get("char", "")
	if key != "" and key != "guest":
		Game.s.encounters[key] = int(Game.s.encounters.get(key, 0)) + 1
	hud.toast(("Hàng đã buộc xong · cần đến trước %s" if cargo else "Khách đã lên xe · cần đến trước %s") % _fmt_clock(ride.deadline))
	ride_started.emit(ride)
	state_changed.emit(state)

func _fmt_clock(m: float) -> String:
	var mm := int(m) % (24 * 60)
	return "%02d:%02d" % [mm / 60, mm % 60]

func _route_len_to(p: Vector3) -> float:
	var a := map.nearest_node(bike.position)
	var b := map.nearest_node(p)
	var path := map.find_path(a, b, Game.known_alleys_dict())
	var l := 0.0
	for i in path.size() - 1:
		l += map.nodes[path[i]].distance_to(map.nodes[path[i + 1]])
	return l + bike.position.distance_to(map.nodes[a]) + p.distance_to(map.nodes[b])

func progress() -> float:
	if state != "riding" or not ride.has("route_len"):
		return 0.0
	var p0: float = ride.get("p0", 0.0)
	return clamp(p0 + (1.0 - p0) * (1.0 - gps.remaining / ride.route_len), 0.0, 1.0)

func _rebase() -> void:
	## Điểm đến vừa đổi hoặc vừa ghé dọc đường: giữ tiến độ thoại, tính lại quãng đường và giờ hẹn.
	ride.p0 = ride.get("p_last", 0.0)
	ride.route_len = max(_route_len_to(ride.drop_pos), 60.0)
	ride.deadline = max(ride.deadline, Game.s.clock + ride.route_len / 8.0 * Game.GAME_MIN_PER_SEC * ride.get("slack", 1.45) + 2.0)

func _near(p: Vector3) -> bool:
	return Vector2(bike.position.x - p.x, bike.position.z - p.z).length() < STOP_R

func _hint_stop(p: Vector3, text: String, rd: float) -> void:
	# tới gần mà chưa dừng: nhắc cách dừng, và để xe tự hãm nhẹ khi nhả ga
	bike.near_stop = _near(p)
	_hint_t -= rd
	if _hint_t <= 0.0 and bike.position.distance_to(p) < 40.0 and bike.speed > 1.6:
		_hint_t = 7.0
		hud.toast(text, UIKit.GOLD)

# ------------------------------------------------------------------ vòng lặp
func _process(delta: float) -> void:
	if state == "idle":
		return
	var rd = delta / max(0.05, Engine.time_scale)   # thời gian thật, không bị cảnh chậm ảnh hưởng
	match state:
		"to_pickup":
			_hint_stop(ride.pickup_pos, "Khách đứng ở vòng tròn vàng: nhả ga và phanh (S hoặc ↓) để dừng", rd)
			if _board_t >= 0.0:
				_board_t += rd
				bike.speed = move_toward(bike.speed, 0.0, 6.0 * delta)
				if _board_t > 1.8:
					_board_t = -1.0
					bike.input_enabled = not bike.bot
					bike.near_stop = false
					_board()
			elif _near(ride.pickup_pos) and bike.speed < 2.0:
				_board_t = 0.0
				bike.input_enabled = false
				if waypoint:
					waypoint.walk_to_bike()
		"riding":
			_track(delta)
			ride.p_last = max(ride.get("p_last", 0.0), progress())
			if state == "riding":
				_hint_stop(ride.drop_pos, "Sắp tới: dừng ở vòng tròn xanh để trả khách", rd)
			if not ride.get("detour_active", false):
				var here := _near(ride.drop_pos) and bike.speed < 1.6
				if here and not _arrived:
					_arrived = true
					if not ride.has("arrive_clock"):
						ride.arrive_clock = Game.s.clock
				elif not _near(ride.drop_pos):
					_arrived = false
			_run_beats(rd)
			if _arrived and state == "riding" and not _busy and not _ai_waiting and _stack.is_empty() and _say_t <= 0.0:
				_finish()
		"detour":
			_track(delta)
			var d: Dictionary = ride.detour
			_hint_stop(d.pos, "Dừng ở vòng tròn vàng để khách ghé vào", rd)
			if _near(d.pos) and bike.speed < 1.6:
				_detour_wait += rd
				if _detour_wait > 0.4 and not d.get("arrived", false):
					d.arrived = true
					if d.has("say"):
						_say(d.say)
					hud.toast("Chờ khách %s…" % d.get("label", ""))
				if _detour_wait > d.get("wait", 6.0):
					state = "riding"
					ride.detour_active = false
					ride.stats.detour_done = true
					ride.stats.kind += d.get("kind", 8)
					Game.advance(d.get("minutes", 15))
					gps.set_destination(ride.drop_pos, ride.drop_label)
					hud.minimap.markers = [{"pos": ride.drop_pos, "color": UIKit.TEAL}]
					if waypoint:
						waypoint.show_drop(ride.drop_pos, ride.drop_label)
					_rebase()
					if d.has("say_after"):
						_say(d.say_after)
	_update_lock()

func _track(delta: float) -> void:
	_moved += bike.position.distance_to(_prev_pos)
	_prev_pos = bike.position
	if abs(bike.speed) < 0.5:
		_stop_t += delta
	else:
		_stop_t = 0.0
	# chạy quá nhanh trong ngõ / khu đông
	if bike.current_edge >= 0:
		var ed: Dictionary = map.edges[bike.current_edge]
		var lim := 8.5 if ed.kind == CityMap.Kind.ALLEY else 14.5
		if abs(bike.speed) > lim:
			ride.stats.speeding += delta
	# tâm trạng hiện trên gương
	var sc := score_now()
	hud.mirror.mood = clamp((sc - 60.0) / 35.0, -1.0, 1.0)

# ------------------------------------------------------------------ sự kiện lái
func on_bump(strength: float) -> void:
	if state != "riding" and state != "detour":
		return
	ride.stats.bumps += 1
	if ride.get("cargo", false):
		return
	hud.mirror.react(0.8 * strength)
	if ride.stats.bumps == 2:
		_remark(ride.get("line_bump", "Ối! Xóc quá."))

func on_crash(strength: float) -> void:
	if state != "riding" and state != "detour":
		return
	ride.stats.crash += strength
	if ride.get("cargo", false):
		hud.toast("Hàng sau xe vừa kêu một tiếng", UIKit.RED)
		return
	hud.mirror.react(1.0)
	var n: int = ride.stats.get("crash_n", 0)
	ride.stats.crash_n = n + 1
	var more: Array = ContentStreet.PASS_CRASH
	if _say_t > 1.2 and _cur != "" and not _busy:
		_unwait()
		_stack.append([[{"say": _cur}], 0])      # đang nói dở thì hết hoảng khách nói lại từ đầu câu
	_say(ride.get("line_crash", "Trời ơi! Cẩn thận chứ!") if n == 0 else more[(n - 1 + int(Game.s.rides)) % more.size()])
	_cur = ""

func on_hard_brake() -> void:
	if state != "riding" and state != "detour":
		return
	ride.stats.hard += 1
	hud.mirror.react(0.5)

func on_red_light() -> void:
	if state == "riding" or state == "detour":
		ride.stats.red += 1
		if ride.stats.red == 1 and not ride.get("cargo", false):
			_remark(ride.get("line_red", "Ơ, đèn đỏ mà…"))

func on_wrong_way(delta: float) -> void:
	if state == "riding" or state == "detour":
		ride.stats.wrong += delta

func _remark(text: String) -> void:
	## Lời buột miệng về chuyện đường sá: không cắt ngang câu đang nói, đợi chỗ hở mới nói, đợi lâu quá thì thôi.
	_late = text
	_late_t = 5.0

# ------------------------------------------------------------------ kịch bản
func _say(text: String, tags: Array = [], interrupt: bool = false) -> void:
	var raw := text
	text = Story.fill(text)
	if ride.has("stats"):
		var log: Array = ride.get("chat_log", [])
		log.append({"who": "npc", "text": text})
		if log.size() > 16:
			log = log.slice(log.size() - 16)
		ride.chat_log = log
	Voice.speak(text, "npc", ride.get("char", "guest"), raw, ride)
	hud.say(ride.get("name", ""), text, tags, 0.0, Voice.clip_length())
	_cur = raw
	_quiet_t = 0.0
	if not interrupt:
		_say_t = maxf(2.2 + text.length() * 0.052, hud.typing_time())

func skip_line() -> void:
	## Space khi câu đã hiện hết: khỏi chờ, sang câu tiếp.
	if state in ["riding", "detour"] and not _busy and not _ai_waiting and _say_t > 0.0:
		_say_t = 0.0

func _run_beats(rd: float) -> void:
	_late_t -= rd
	if _talk_open and _arrived:
		_close_pick()
	if _busy or _ai_waiting:
		return
	if _say_t > 0.0:
		_say_t -= rd
		return
	if _late != "":
		var l := _late
		_late = ""
		if _late_t > 0.0:
			_say(l)
			_cur = ""
			return
	if _stack.is_empty():
		_small_talk(rd)
		return
	if not _wait.is_empty():
		if not _wait_done(rd):
			_small_talk(rd)
			return
		_wait = {}
	var top: Array = _stack[_stack.size() - 1]
	var list: Array = top[0]
	var i: int = top[1]
	if i >= list.size():
		_stack.pop_back()
		return
	var b: Dictionary = list[i]
	# đang qua ngã tư, sắp rẽ thì khoan bắt người lái chọn câu trả lời
	if b.has("choice") and chat_locked and not _arrived and _hold_t < 7.0:
		_hold_t += rd
		return
	_hold_t = 0.0
	top[1] = i + 1
	_exec(b)

func _wait_done(rd: float) -> bool:
	if _arrived:
		return true       # tới nơi rồi: nói nốt phần còn lại
	match _wait.type:
		"progress":
			return progress() >= _wait.v
		"stop":
			_wait.t = _wait.get("t", 0.0) + rd
			return _stop_t > 1.2 or _wait.t > _wait.get("max", 40.0)
		"time":
			_wait.t = _wait.get("t", 0.0) + rd
			return _wait.t >= _wait.v
	return true

func _exec(b: Dictionary) -> void:
	_cur = ""
	if b.has("say"):
		_say(b.say, b.get("tags", []))
		if b.has("face"):
			hud.mirror.react(0.0)
	elif b.has("me"):
		hud.say("Bạn", Story.fill(b.me))
		_say_t = maxf(1.4 + b.me.length() * 0.04, hud.typing_time())
	elif b.has("narr"):
		var cue := Acting.pick(Acting.CUES, b.narr)
		hud.mirror.act(cue)
		if cue in ["ring", "buzz"]:
			Sfx.play(cue, -6.0)
		if _stop_t <= 0.0 and not "“" in b.narr:
			# tả người, tả cử chỉ: gương chiếu hậu diễn, chữ nhỏ đi kèm, không đọc
			hud.note(Story.fill(b.narr), b.get("tags", []))
			_say_t = 1.2 + b.narr.length() * 0.032
		else:
			hud.narrate(Story.fill(b.narr), b.get("tags", []))
			_say_t = maxf(2.5 + b.narr.length() * 0.05, hud.typing_time())
	elif b.has("wait"):
		_wait = {"type": b.wait, "v": b.get("v", 0.0), "max": b.get("max", 40.0)}
	elif b.has("choice"):
		_busy = true
		var opts: Array = []
		for o in b.choice:
			if o.has("if") and not cond(o["if"]):
				continue
			opts.append(o)
		var texts: Array = []
		for o in opts:
			texts.append(Story.fill(o.t))
		_ask(texts, maxf(12.0, b.get("timeout", 9.0)), func(idx: int) -> void:
			_busy = false
			if idx < 0:
				ride.stats.silences += 1
				var sil: Dictionary = b.get("silent", {})
				var tp: float = ride.get("talk_pref", 0.0)
				ride.stats.talk += sil.get("fx", {}).get("mood", 2 if tp < 0.0 else -1)
				_apply(sil.get("fx", {}))
				if sil.has("then"):
					_stack.append([sil.then, 0])
				return
			ride.stats.answers += 1
			var o: Dictionary = opts[idx]
			hud.say("Bạn", Story.fill(o.t))
			_say_t = maxf(1.0 + o.t.length() * 0.035, hud.typing_time())
			_apply(o.get("fx", {}))
			if o.has("then"):
				_stack.append([o.then, 0]))
	elif b.has("if"):
		if cond(b["if"]):
			_stack.append([b.get("then", []), 0])
		elif b.has("else"):
			_stack.append([b["else"], 0])
	elif b.has("fx"):
		_apply(b.fx)
	elif b.has("detour"):
		var d: Dictionary = b.detour.duplicate()
		d.pos = _resolve_pos(d.to)
		ride.detour = d
		ride.detour_active = true
		state = "detour"
		_detour_wait = 0.0
		gps.set_destination(d.pos, d.get("label", ""))
		if waypoint:
			waypoint.show_stop(d.pos, d.get("label", "Ghé một chút"))
		hud.minimap.markers = [{"pos": d.pos, "color": UIKit.GOLD}, {"pos": ride.drop_pos, "color": Color(1, 1, 1, 0.35)}]
	elif b.has("alley_hint"):
		_alley_hint(b.alley_hint)

func _ask(texts: Array, timeout: float, cb: Callable) -> void:
	_busy = true
	_pick_cb = cb
	if not hud.choice_made.is_connected(_on_pick):
		hud.choice_made.connect(_on_pick)
	hud.show_choices(texts, timeout)

func _on_pick(idx: int) -> void:
	var cb := _pick_cb
	_pick_cb = Callable()
	_talk_open = false
	if cb.is_valid():
		cb.call(idx)

func _close_pick() -> void:
	## Cất bảng trả lời mà không tính là đã chọn.
	hud.cancel_choices()
	_pick_cb = Callable()
	_talk_open = false
	_busy = false

func _small_talk(rd: float) -> void:
	## Khoảng trống giữa hai đoạn chuyện: vừa hỏi đáp xong thì mời hỏi tiếp, im lâu thì gợi vài câu.
	## Không chọn gì cũng không sao. Khách ít nói thì chỉ hỏi khi người chơi tự mở lời.
	_quiet_t += rd
	if ride.get("cargo", false) or chat_locked or _arrived or state != "riding" or hud.chat_open():
		return
	var follow: bool = _follow and _quiet_t > 0.4
	var idle: bool = _quiet_t > 8.0 and ride.get("talk_pref", 0.0) > -0.25 and int(ride.get("talk_n", 0)) < 3 and progress() < 0.92
	if not (follow or idle):
		return
	_follow = false
	_quiet_t = 0.0
	if not follow:
		ride.talk_n = int(ride.get("talk_n", 0)) + 1
	offer_talk()

func offer_talk() -> bool:
	var q := ContentTalk.next(ride)
	if q.is_empty() or _busy:
		return false
	_ask(q, 9.0, func(idx: int) -> void:
		_busy = false
		if idx >= 0 and state != "idle":
			talk_about(q[idx]))
	_talk_open = true
	return true

func talk_about(q: String) -> void:
	## Hỏi một câu có sẵn: khách đáp ngay bằng lời của mình, không phải chờ máy chủ.
	var a := ContentTalk.answer(ride, q)
	if a.is_empty():
		for r in ride.get("free_rules", []) + Story.generic_free():
			if Filters.has_any(q, r.k):
				a = {"line": r.line, "mood": r.get("mood", 0)}
				break
	if a.is_empty():
		submit_chat(q)
		return
	ContentTalk.mark(ride, q)
	var log: Array = ride.get("chat_log", [])
	log.append({"who": "player", "text": q})
	ride.chat_log = log
	ride.stats.answers += 1
	hud.say("Bạn", Story.fill(q))
	_say_t = maxf(0.9 + q.length() * 0.03, hud.typing_time())
	_cur = ""
	_unwait()
	_gain_talk(int(a.mood), false)
	_follow = true
	for r in ride.get("free_rules", []):
		if r.has("clue") and Filters.has_any(q, r.k):
			_trigger_clue(r.clue)
	for cl in ride.get("clues", []):
		if Filters.has_any(q, cl.k):
			_trigger_clue(cl.id)
	_stack.append([[{"say": a.line}], 0])      # đáp câu vừa hỏi trước, rồi mới tới chuyện nó khơi ra

func _unwait() -> void:
	## Đoạn kịch bản đang chờ (tới giữa đường, lúc dừng xe) thì lùi lại một nhịp, để chen lời khác vào rồi chờ tiếp.
	if not _wait.is_empty() and not _stack.is_empty():
		_stack[-1][1] -= 1
	_wait = {}

func _resolve_pos(to) -> Vector3:
	if to is String and CityMap.LANDMARKS.has(to):
		return map.curb_of(to).road
	if to is Vector2:
		return map.curb_point(Vector3(to.x, 0, to.y)).road
	return ride.drop_pos

func _alley_hint(text: String) -> void:
	## Khách chỉ ngõ tắt: tìm một ngõ ẩn làm tuyến ngắn hơn.
	var a := map.nearest_node(bike.position)
	var b := map.nearest_node(ride.drop_pos)
	var all := {}
	for e in map.edges.size():
		if map.edges[e].hidden:
			all[e] = true
	var p_all := map.find_path(a, b, all)
	for i in p_all.size() - 1:
		var e := map.edge_between(p_all[i], p_all[i + 1])
		if e >= 0 and map.edges[e].hidden and not Game.s.known_alleys.has(str(e)):
			gps.hint_alley = e
			gps.compute()
			_say(text)
			hud.toast("Khách chỉ đường tắt: " + map.edges[e].name)
			return

func cond(expr: String) -> bool:
	## "flag", "!flag", "rel.dat>=20", "met.hung>=2", "stars>=4.7", "talk>=5", "day>=3", "role.t_link=khoa"
	expr = expr.strip_edges()
	if expr.contains("&&"):
		for part in expr.split("&&"):
			if not cond(part):
				return false
		return true
	if expr.contains("||"):
		for part in expr.split("||"):
			if cond(part):
				return true
		return false
	if expr.begins_with("!"):
		return not cond(expr.substr(1))
	if expr.begins_with("role."):
		var kv := expr.substr(5).split("=")
		return Game.s.roles.get(kv[0], "") == kv[1]
	for op in [">=", "<=", ">", "<", "=="]:
		if expr.contains(op):
			var parts := expr.split(op)
			var lhs := _value(parts[0].strip_edges())
			var r := parts[1].strip_edges()
			var rhs: float = float(r) if r.is_valid_float() else _value(r)
			match op:
				">=": return lhs >= rhs
				"<=": return lhs <= rhs
				">": return lhs > rhs
				"<": return lhs < rhs
				"==": return is_equal_approx(lhs, rhs)
	return Game.flag(expr) or ride.get("flags_this", {}).has(expr)

func _value(k: String) -> float:
	if k.begins_with("rel."):
		return float(Game.s.rel.get(k.substr(4), 0))
	if k.begins_with("met."):
		return float(Game.s.encounters.get(k.substr(4), 0))
	if k.begins_with("pin."):
		return float(Game.pinned_tags().get(k.substr(4), 0))
	if k.begins_with("count."):
		return float(Game.count(k.substr(6)))
	match k:
		"stars": return Game.stars()
		"talk": return float(ride.get("stats", {}).get("talk", 0))
		"day": return float(Game.s.day)
		"money": return float(Game.s.money)
		"rent": return float(Game.s.rent_debt)
		"hour": return fmod(Game.s.clock, 1440.0) / 60.0
		"left": return float(ride.get("deadline", 0.0)) - Game.s.clock      # còn mấy phút tới giờ hẹn
		"wild": return WildDirector.score()
		"rep": return float(Game.s.reputation)
		"energy": return float(Game.s.energy)
		"fines": return float(Game.s.fines)
		"answers": return float(ride.get("stats", {}).get("answers", 0))
	return float(Game.count(k))

func _apply(fx: Dictionary) -> void:
	if fx.is_empty():
		return
	if fx.has("mood"):
		ride.stats.talk += fx.mood
	if fx.has("kind"):
		ride.stats.kind += fx.kind
	if fx.has("flag"):
		var fl = fx.flag
		if fl is String:
			fl = [fl]
		for f in fl:
			Game.set_flag(f)
			ride.flags_this[f] = true
	if fx.has("unflag"):
		Game.s.flags.erase(fx.unflag)
	if fx.has("inc"):
		Game.inc(fx.inc)
	if fx.has("rel"):
		for k in fx.rel:
			Game.add_rel(k, fx.rel[k])
	if fx.has("rep"):
		Game.add_rep(fx.rep)
	if fx.has("money"):
		Game.add_money(fx.money, fx.get("money_reason", "Chi tiêu"))
	if fx.has("tip"):
		ride.tip_bonus = ride.get("tip_bonus", 0) + fx.tip
	if fx.has("free_ride"):
		ride.free_ride = true
	if fx.has("regular"):
		ride.make_regular = true
	if fx.has("drop"):
		ride.drop_pos = _resolve_pos(fx.drop)
		ride.drop_label = CityMap.LANDMARKS.get(fx.drop, {}).get("name", ride.drop_label)
		gps.set_destination(ride.drop_pos, ride.drop_label)
		hud.minimap.markers = [{"pos": ride.drop_pos, "color": UIKit.TEAL}]
		if waypoint:
			waypoint.show_drop(ride.drop_pos, ride.drop_label)
		_arrived = false
		ride.erase("arrive_clock")
		_rebase()
	if fx.has("deadline"):
		ride.deadline += fx.deadline
	if fx.has("energy"):
		Game.add_energy(fx.energy)
	if fx.has("msg"):
		Game.add_message(fx.msg.from, Story.fill(fx.msg.text))
	if fx.has("helped"):
		Game.s.helped += 1
	if fx.has("history"):
		Game.log_history(Story.fill(fx.history))
	if fx.has("toast"):
		hud.toast(Story.fill(fx.toast))
	if fx.has("story"):
		Story.on_ride_effect(fx.story, ride)

# ------------------------------------------------------------------ chat tự do
func _update_lock() -> void:
	chat_locked = false
	hud.choice_hold = false
	_lock_reason = ""
	if state != "riding" and state != "detour":
		return
	if bike.speed < 3.0:
		return
	var n := map.nearest_node(bike.position)
	if n >= 0 and map.degree(n) >= 3 and map.nodes[n].distance_to(bike.position) < 18.0 and map.node_has_main(n):
		chat_locked = true
		_lock_reason = "Ngã tư đông"
	elif gps.active and gps.next_turn_dist < 22.0 and gps.next_turn_dir != 0:
		chat_locked = true
		_lock_reason = "Sắp rẽ"
	hud.choice_hold = chat_locked      # đang qua chỗ khó thì đồng hồ trả lời đứng lại

func can_chat() -> bool:
	return (state == "riding" or state == "detour") and not _ai_waiting and not ride.get("cargo", false)

func try_open_chat() -> bool:
	if not can_chat():
		return false
	if _talk_open:
		_close_pick()
	if chat_locked:
		# đường đang cần để ý: không mở ô gõ chữ, chỉ đưa vài câu bấm số cho nhanh
		if not offer_talk():
			hud.flash_lock("Chưa nói được: %s" % _lock_reason.to_lower())
		return false
	var sug: Array = ContentTalk.next(ride, 3)
	if sug.is_empty():
		sug = ride.get("suggest", [])
	# mới lên xe thì hỏi han một câu đã, rồi mới tới chuyện riêng
	var hi := Story.greeting(ride)
	if hi != "" and ride.get("chat_log", []).is_empty():
		sug = [hi] + sug.slice(0, 2)
	hud.open_chat(Story.fill_list(sug))
	return true

func submit_chat(text: String) -> void:
	if not ContentTalk.answer(ride, text).is_empty():
		talk_about(text)
		return
	var cat := Filters.check(text)
	hud.say("Bạn", text)
	match cat:
		"sexual", "harass":
			_say(ride.get("line_harass", "Thôi, cho tôi xuống đây. Tôi không đi với người như cậu."), [], true)
			Game.add_rep(-12)
			ride.stats.talk -= 60
			ride.kicked_out = true
			var cur := ride      # hết 2,5 giây mà đã sang cuốc khác thì thôi
			get_tree().create_timer(2.5, true).timeout.connect(func():
				if is_same(cur, ride): _finish(true))
			return
		"insult":
			_say(ride.get("line_insult", "Ăn nói thế à? Tôi không muốn nghe nữa."), [], true)
			ride.stats.talk -= 15
			Game.add_rep(-4)
			return
		"crisis":
			Story.crisis_support.emit()
			return
		"danger":
			_say("Thôi, mấy chuyện đó đừng dính vào thì hơn.", [], true)
			return
		"too_long":
			_say("Nói từ từ thôi, gió to nghe không kịp.", [], true)
			return
	var log: Array = ride.get("chat_log", [])
	log.append({"who": "player", "text": text})
	ride.chat_log = log
	var norm := Filters.normalize(text)
	var repeat := norm == _last_chat
	_last_chat = norm
	# manh mối chạm tới bằng lời gõ tự do (không cần AI)
	var clue_hit := ""
	for cl in ride.get("clues", []):
		if Filters.has_any(text, cl.k):
			clue_hit = cl.id
			break
	_ai_waiting = true
	hud.say(ride.name, "…")
	var payload := {
		"character": ride.get("char", "guest"),
		"archetype": ride.get("archetype", ""),
		"name": ride.name,
		"encounter": ride.get("id", ""),
		"day": Game.s.day,
		"time": Game.clock_text(),
		"mood": score_now(),
		"player_name": Game.s.name,
		"history": hud_history(),
		"player_text": text,
		"allowed_outcomes": ride.get("outcomes", ["none", "tip_small", "talk_more", "go_quiet"]),
		"secrets_allowed": Story.secrets_allowed(ride),
		"clues": ride.get("clues", []).map(func(c): return c.id),
		"facts": ContentDeep.facts(ride.get("char", "")),
	}
	AI.ask(payload, func(res):
		_ai_waiting = false
		if res == null:
			_fallback_reply(text, repeat, clue_hit)
			return
		var line: String = str(res.get("line", ""))
		if line.length() > 280:
			line = line.substr(0, 280)
		_say(line)
		_follow = true
		var d: int = MOOD_WORD.get(str(res.get("mood", "binh_thuong")), 0)
		_gain_talk(d, repeat)
		var c: String = str(res.get("clue", ""))
		if c == "" and clue_hit != "":
			c = clue_hit
		if c != "":
			_trigger_clue(c)
		_outcome(str(res.get("outcome", "none"))))

func _gain_talk(d: int, repeat: bool) -> void:
	if repeat and d > 0:
		d = 0
	if d > 0:
		var room: int = 18 - int(ride.stats.chat_gain)
		d = clamp(d, 0, max(0, room))
		ride.stats.chat_gain += d
	ride.stats.talk += d

func _fallback_reply(text: String, repeat: bool, clue_hit: String) -> void:
	for r in ride.get("free_rules", []) + Story.generic_free():
		if Filters.has_any(text, r.k):
			_say(r.line)
			_follow = true
			_gain_talk(int(r.get("mood", 0)), repeat)
			if r.has("clue"):
				_trigger_clue(r.clue)
			elif clue_hit != "":
				_trigger_clue(clue_hit)
			return
	var tp: float = ride.get("talk_pref", 0.0)
	var pool: Array = ride.get("deflect", [])
	if pool.is_empty():
		pool = ["Ừ…", "Thế à.", "Ừ, nói cũng phải.", "Chắc thế.", "Để nghĩ đã." if tp < 0 else "Ừ, mà Tết năm nay lạnh nhỉ."]
	_say(pool[randi() % pool.size()])
	_follow = true
	_gain_talk(1 if tp >= 0.0 else -2, repeat)
	if clue_hit != "":
		_trigger_clue(clue_hit)

func _trigger_clue(id: String) -> void:
	for cl in ride.get("clues", []):
		if cl.id == id and not ride.flags_this.has("clue_" + id):
			ride.flags_this["clue_" + id] = true
			if cl.has("then"):
				_unwait()
				_stack.append([cl.then, 0])
			if cl.has("fx"):
				_apply(cl.fx)
			return

func _outcome(o: String) -> void:
	match o:
		"tip_small":
			ride.tip_bonus = ride.get("tip_bonus", 0) + 10000
		"go_quiet":
			ride.talk_pref = -1.0
		"talk_more":
			ride.stats.talk += 1

func hud_history() -> Array:
	return ride.get("chat_log", [])

# ------------------------------------------------------------------ điểm hài lòng
func components() -> Dictionary:
	if ride.is_empty() or not ride.has("stats"):
		return {}
	var st: Dictionary = ride.stats
	var smooth: float = clamp(100.0 - maxf(0.0, st.bumps - 1) * 5.0 - maxf(0.0, st.hard - 1) * 4.0 - st.crash * 30.0 - st.speeding * 1.2, 0.0, 100.0)
	var late := 0.0
	if ride.has("deadline"):
		late = max(0.0, ride.get("arrive_clock", Game.s.clock) - ride.deadline)
	var ontime: float = clamp(100.0 - late * 3.5, 0.0, 100.0)
	var safe: float = clamp(100.0 - st.red * 30.0 - st.wrong * 4.0, 0.0, 100.0)
	var tp: float = ride.get("talk_pref", 0.0)
	var talk: float = clamp(65.0 + st.talk * 3.0 + (8.0 if tp < 0.0 and st.answers == 0 and st.silences > 0 else 0.0), 0.0, 100.0)
	var kind: float = clamp(65.0 + st.kind * 3.0, 0.0, 100.0)
	return {"smooth": smooth, "ontime": ontime, "safe": safe, "talk": talk, "kind": kind}

func score_now() -> float:
	var c := components()
	if c.is_empty():
		return 60.0
	var w: Dictionary = ride.get("weights", {"smooth": 0.25, "ontime": 0.25, "safe": 0.15, "talk": 0.25, "kind": 0.1})
	if w.is_empty():
		w = {"smooth": 0.25, "ontime": 0.25, "safe": 0.15, "talk": 0.25, "kind": 0.1}
	var tot := 0.0
	var ws := 0.0
	for k in w:
		tot += c[k] * w[k]
		ws += w[k]
	# khỏe thì lái êm, tỉnh táo; mệt thì khách cũng thấy
	var tired := 3.0 if Game.s.energy >= 55.0 else (0.0 if Game.s.energy >= 30.0 else -5.0)
	return clampf(tot / max(0.001, ws) + tired, 0.0, 100.0)

func _notes() -> Array:
	## [điều được khen, điều mất điểm]: để người chơi biết vì sao được chừng ấy sao.
	var st: Dictionary = ride.stats
	var c := components()
	var good: Array = []
	var bad: Array = []
	if st.crash > 0.0: bad.append("có va chạm")
	if st.red > 0: bad.append("vượt đèn đỏ")
	if st.wrong > 2.0: bad.append("đi ngược chiều")
	if c.ontime < 90.0: bad.append("tới trễ")
	if st.bumps > 1: bad.append("sập ổ gà %d lần" % st.bumps)
	if st.hard > 1: bad.append("phanh gấp %d lần" % st.hard)
	if st.speeding > 4.0: bad.append("chạy nhanh quá")
	if c.smooth >= 92.0: good.append("đi êm")
	if c.ontime >= 100.0: good.append("đúng giờ")
	if not ride.get("cargo", false):
		if c.talk >= 80.0: good.append("nói chuyện hợp")
		elif c.talk < 65.0: bad.append("trò chuyện chưa hợp ý khách")
		if c.kind >= 80.0: good.append("tử tế")
	return [good, bad]

func _finish(kicked: bool = false) -> void:
	if state == "idle" or state == "done":
		return
	_close_pick()
	hud.close_chat()
	Engine.time_scale = 1.0
	bike.forced_assist = false
	var sc := score_now()
	if kicked:
		sc = 0.0
	var stars := 1
	if sc >= 84.0:
		stars = 5
	elif sc >= 68.0:
		stars = 4
	elif sc >= 50.0:
		stars = 3
	elif sc >= 32.0:
		stars = 2
	if stars == 5 and (ride.stats.crash >= 0.3 or ride.stats.red > 0):
		stars = 4      # đi hay nói khéo mấy thì tông xe, vượt đèn cũng không được trọn năm sao
	var fare: int = 0 if (ride.get("free_ride", false) or kicked) else int(ride.fare)
	var regular_direct: bool = ride.get("direct", false)
	var fee: int = 0 if regular_direct else int(fare * Game.APP_FEE)
	var tip: int = 0
	if not kicked:
		tip = int(fare * clamp((sc - 62.0) / 70.0, 0.0, 0.5) / 1000.0) * 1000 + int(ride.get("tip_bonus", 0))
		if sc >= 80.0:
			tip += int(ride.get("big_tip", 0))
	var comment := ""
	var cm: Dictionary = ride.get("comments", {})
	if sc >= 75.0:
		comment = cm.get("high", "Cảm ơn em, đi êm lắm.")
	elif sc >= 50.0:
		comment = cm.get("mid", "Ừ, cảm ơn em.")
	else:
		comment = cm.get("low", "Lần sau đi cẩn thận hơn nhé.")
	if kicked:
		comment = "Khách xuống giữa đường và báo cáo tài khoản của bạn."
	Game.add_money(fare - fee + tip, "Cuốc xe")
	if not ride.get("cargo", false):
		Game.add_rating(stars)
		Game.s.rides += 1
	var became_regular := false
	var key: String = ride.get("char", "guest")
	if not kicked and (sc >= 80.0 or ride.get("make_regular", false)) and key != "guest" and not Game.s.regulars.has(key):
		Game.s.regulars[key] = true
		became_regular = true
	if sc < 35.0 and key != "guest":
		Game.set_flag("angry_" + key)
	if ride.get("free_ride", false):
		Game.s.free_rides += 1
	Game.add_rep(1 if sc >= 70.0 else (-1 if sc < 40.0 else 0))
	var res := {"ride": ride, "score": sc, "stars": stars, "fare": fare, "fee": fee, "tip": tip, "comment": Story.fill(comment),
		"regular": became_regular, "components": components(), "kicked": kicked, "notes": _notes()}
	if key != "guest":
		Game.s.last = Game.s.get("last", {})
		Game.s.last[key] = {"crash": float(ride.stats.crash) > 0.0, "late": components().ontime < 85.0, "good": stars >= 4}
	if ride.has("after"):
		_apply(ride.after)
	bike.near_stop = false
	_arrived = false
	if waypoint:
		waypoint.clear()
	gps.clear()
	hud.minimap.markers = []
	bike.set_passenger(false)
	hud.mirror.visible = false
	state = "done"
	state_changed.emit(state)
	ride_finished.emit(res)
	state = "idle"
	ride = {}
	Game.s.erase("resume")
	Game.s.at = [bike.position.x, bike.position.z, bike.yaw]
	Game.save()

static func is_woman(r: Dictionary) -> bool:
	return r.get("female", ["Bà", "Cô", "Chị", "Mẹ", "Linh"].any(func(w): return String(r.get("name", "")).begins_with(w)))
