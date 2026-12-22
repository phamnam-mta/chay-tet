class_name StreetDirector
extends Node
## Luật đường và chuyện ngoài đường: lấn làn, vỉa hè, quá tốc độ, va chạm, nhường đường,
## cãi nhau với cảnh sát, tiếng người đi đường buông vào.

var m: Node                      # cảnh chính
var enabled := true              # tắt bảng va chạm khi xe tự lái để kiểm thử
var log_on := false
var rng := RandomNumberGenerator.new()
var _lane_t := 0.0
var _walk_t := 0.0
var _fast_t := 0.0
var _warn_cd := 0.0
var _crash_cd := 0.0
var _shout_cd := 0.0
var _used := {}                  # câu vừa dùng, để không lặp
var _seen := []                  # vụ va chạm đã gặp
var _honks: Array[float] = []
var _clock := 0.0
var _pending := {}

func setup(main: Node) -> void:
	m = main
	rng.randomize()
	m.bike.hit_vehicle.connect(_on_hit_vehicle)
	m.bike.hit_person.connect(_on_hit_person)
	m.bike.honked.connect(_on_honk)
	m.street.shout.connect(shout)
	m.traffic.shout.connect(shout)
	m.street.yielded.connect(_on_yielded)

func _log(t: String) -> void:
	if log_on:
		print("[đường] ", t)

# ------------------------------------------------------------------ người đi đường nói
const VOICE_OF := {"bacu": ["pho_nu"], "ganhhang": ["pho_nu"], "sinhvien": ["pho_tre"], "nguoi": ["pho_nam", "pho_gia"]}

func shout(cat: String, pos: Vector3, kind: String = "") -> void:
	if _shout_cd > 0.0 or not ContentStreet.SHOUTS.has(cat) or m.screens.is_open():
		return
	# giọng phải hợp với người đang đứng đó
	var fit: Array = ContentStreet.SHOUTS[cat].filter(func(x): return not VOICE_OF.has(kind) or x[0] in VOICE_OF[kind])
	if fit.is_empty():
		return
	var pool: Array = fit.filter(func(x): return not _used.has(x[1]))
	if pool.is_empty():
		for x in fit:
			_used.erase(x[1])
		pool = fit
	var pick: Array = pool[rng.randi() % pool.size()]
	_used[pick[1]] = true
	_shout_cd = 4.5
	_log("%s: %s" % [cat, pick[1]])
	m.hud.bubble(pick[1], pos)
	Voice.street(pick[0], pick[1], pos.distance_to(m.bike.position))

func _on_yielded(_e: Dictionary) -> void:
	_kind(2)
	Game.add_rep(1)
	shout("cam_on", _e.pos, _e.kind)
	_log("nhường đường")

func _on_honk() -> void:
	_honks.append(_clock)
	_honks = _honks.filter(func(t): return _clock - t < 9.0)
	m.street.honk(m.bike.position, m.bike.forward())
	var r: String = m.traffic.honk(m.bike.position, m.bike.forward())
	_log("còi: " + r)
	if _honks.size() >= 5:
		_honks.clear()
		_kind(-1)
		shout("coi_nhieu", m.bike.position + m.bike.forward() * 6.0)

func _kind(v: int) -> void:
	if m.director.ride.has("stats") and m.director.state in ["riding", "detour"]:
		m.director.ride.stats.kind += v

# ------------------------------------------------------------------ va chạm
func _can_stop_story() -> bool:
	return enabled and _pending.is_empty() and _crash_cd <= 0.0 and m.playing and not m.screens.is_open() \
		and not m.hud.choices_open() and not m.hud.chat_open() and not m._chat_active

func _damage(rel: float) -> void:
	var before: float = Game.s.get("bike_hp", 100.0)
	Game.s.bike_hp = clamp(before - rel * 1.6, 62.0 if Game.s.get("free", false) else 5.0, 100.0)
	for lim in [60.0, 30.0]:
		if before >= lim and Game.s.bike_hp < lim:
			m.hud.toast("Xe kêu lạ rồi, chạy yếu hẳn. Sửa trong điện thoại, mục Mua sắm.", UIKit.RED)

func _on_hit_vehicle(v: Dictionary, rel: float) -> void:
	_log("đâm %s, %.1f m/s" % [m.traffic.tag_of(v), rel])
	if rel < 2.5:
		shout("va_nhe", v.pos)
		return
	_damage(rel)
	if rel >= 5.0:
		m.wild.hit("vehicle")
	if rel < 5.0 or not _can_stop_story():
		m.traffic.stun(v, 2.0, false)
		shout("va_nhe", v.pos)
		return
	m.traffic.stun(v, 6.0, true)
	_begin(m.traffic.tag_of(v))

func _on_hit_person(e: Dictionary, at_speed: float) -> void:
	_log("đụng %s, %.1f m/s" % [e.kind, at_speed])
	if e.kind == "oto":
		_damage(at_speed)
		if at_speed >= 5.0:
			m.wild.hit("vehicle")
		if at_speed >= 5.0 and _can_stop_story():
			_begin("car")
		else:
			shout("va_nhe", e.pos)
		return
	if at_speed < 3.2:
		shout("suyt", e.pos, e.kind)
		return
	m.street.knock(e)
	_kind(-4)
	m.wild.hit("person")
	if _can_stop_story():
		_begin(e.kind)
	else:
		shout("suyt", e.pos, e.kind)

func _begin(tag: String) -> void:
	var lad: Dictionary = m.wild.ladder()
	if not lad.is_empty():
		Game.set_flag("w_" + lad.id)
		_crash_cd = 30.0
		m.bike.frozen = 2.2
		_pending = {"c": lad, "t": 1.9}
		return
	# đụng quá nhiều trong một buổi: không ai buồn đứng lại nói chuyện nữa
	if int(Game.s.get("phase_modals", 0)) >= MODALS:
		_quick()
		return
	Game.s.phase_modals = int(Game.s.get("phase_modals", 0)) + 1
	var pool: Array = ContentStreet.CRASHES.filter(func(c): return tag in c.xe and not (c.id in _seen))
	if pool.is_empty():
		_seen = _seen.filter(func(id): return not (id in ContentStreet.CRASHES.filter(func(c): return tag in c.xe).map(func(c): return c.id)))
		pool = ContentStreet.CRASHES.filter(func(c): return tag in c.xe)
	if pool.is_empty():
		return
	var c: Dictionary = pool[rng.randi() % pool.size()]
	_seen.append(c.id)
	_crash_cd = 45.0
	m.bike.frozen = 2.2
	# chờ khách kêu xong rồi người kia mới lên tiếng
	_pending = {"c": c, "t": 1.9}

const MODALS := 4                # số lần dừng lại kể chuyện va chạm mỗi buổi
const QUICK_COST := 40000

func _quick() -> void:
	_crash_cd = 8.0
	m.bike.frozen = 0.9
	_shout_cd = 0.0
	shout("tong_nua", m.bike.position + m.bike.forward() * 3.0)
	var pay: int = clampi(Game.s.money, 0, QUICK_COST)
	if pay > 0:
		Game.add_money(-pay, "Đền dọc đường")
	Game.add_rep(-1)

func can_open() -> bool:
	return _pending.is_empty() and m.playing and not m.screens.is_open() and not get_tree().paused

func open_scene(c: Dictionary, done: Callable) -> void:
	## Một cuộc gặp dọc đường: dẫn, lời nói, lựa chọn, kết quả, rồi gọi done(lựa chọn).
	m.hud.cancel_choices()
	Voice.stop()
	m.screens.line_voice = c.voice
	var opts: Array = c.options.filter(func(o): return not o.has("if") or Story.cond(o["if"]))
	m.screens.show_choice(c.title, [Story.fill(c.narr), "“" + c.open + "”"], opts.map(func(o): return _label(o)), func(i):
		Voice.stop()
		_apply(opts[i])
		m.screens.show_choice(c.title, Story.fill_list(opts[i].after), ["Đi tiếp"], func(_k): done.call(opts[i]))
		m._menu_pause(true))
	m._menu_pause(true)

func _open_crash(c: Dictionary) -> void:
	if c.has("narr"):
		Game.inc("crashes")
		open_scene(c, func(_o): Game.s.cam_ket_at = Game.count("hits"))
		return
	_log("chuyện: " + c.id)
	Game.inc("crashes")
	m.hud.cancel_choices()
	Voice.stop()
	m.screens.line_voice = c.voice
	var opts: Array = c.options
	m.screens.show_choice(c.title, ["“" + c.open + "”"], opts.map(func(o): return _label(o)), func(i):
		Voice.stop()
		var o: Dictionary = opts[i]
		_apply(o)
		var lines: Array = o.after.duplicate()
		var fined: bool = o.get("run", false) and m.police.near_post()
		m.screens.show_choice(c.title, lines, ["Đi tiếp"], func(_k):
			if fined:
				m.police.pull("hit_run"))
		m._menu_pause(true))
	m._menu_pause(true)

func _label(o: Dictionary) -> String:
	var mon: int = o.fx.get("money", 0)
	return o.t if mon == 0 else "%s  (%s)" % [o.t, Game.fmt_money(mon)]

func _apply(o: Dictionary) -> void:
	var fx: Dictionary = o.fx
	if fx.has("reason"):
		Game.add_money(fx.money, fx.reason)
		Game.s.earned_total -= maxi(0, fx.money)
	elif fx.get("money", 0) + int(o.get("back", 0)) != 0:
		Game.add_money(fx.money + int(o.get("back", 0)), "Va chạm trên đường")
	if fx.has("wild"):
		m.wild.add(fx.wild)
	m._week_fx({"energy": fx.energy} if fx.has("energy") else {})
	for k in ["rel", "alleys", "helped"]:
		if fx.has(k):
			m._week_fx({k: fx[k]})
	if o.has("extra"):
		Game.add_money(o.extra, "Va chạm trên đường")
	_kind(fx.get("kind", 0))
	Game.add_rep(fx.get("rep", 0))
	if fx.has("minutes"):
		Game.advance(float(fx.minutes))
	if fx.has("flag"):
		Game.set_flag(fx.flag)
	if fx.has("item") and not (fx.item in Game.s.items):
		Game.s.items.append(fx.item)

# ------------------------------------------------------------------ cảnh sát
func police_scene(reason: String, fine: int, lines: Array, done: Callable) -> void:
	## Nói chuyện với cảnh sát: nhận lỗi, giải thích hoặc năn nỉ.
	var talk: Array = ContentStreet.POLICE_TALK
	Voice.stop()
	m.screens.line_voice = "congan"
	m.screens.show_choice("Cảnh sát giao thông", lines, talk.map(func(o): return o.t), func(i):
		Voice.stop()
		var o: Dictionary = talk[i]
		var p: float = o.p
		# chở người đang gấp thật sự (cấp cứu, đi đẻ) thì giải thích dễ được nghe hơn
		if o.has("p_hurry") and m.director.state == "riding" and (m.director.ride.get("char", "") == "tamnga" or m.director.ride.get("archetype", "") == "meconbenhvien"):
			p = o.p_hurry
		# càng bị phạt nhiều lần càng khó xin
		p *= pow(0.6, Game.s.fines)
		if reason == "hit_run":
			p = 0.0
		var ok := rng.randf() < p
		_log("công an %s: %s" % [reason, "nhắc nhở" if ok else "phạt"])
		var after: Array = (o.ok if ok else o.no).duplicate()
		if not ok:
			after.append("Biên bản: phạt %s." % Game.fmt_money(fine))
			Game.add_money(-fine, "Nộp phạt")
			Game.s.fines += 1
		Game.advance(4.0 if ok else 8.0)
		m.screens.show_choice("Cảnh sát giao thông", after, ["Đi tiếp"] if ok else ["Nộp phạt"], func(_k): done.call())
		m._menu_pause(true))
	m._menu_pause(true)

# ------------------------------------------------------------------ mỗi khung hình
func _near_target() -> bool:
	var r: Dictionary = m.director.ride
	for k in ["pickup_pos", "drop_pos"]:
		if r.has(k) and m.bike.position.distance_to(r[k]) < 45.0:
			return true
	if r.has("detour") and r.detour is Dictionary and r.detour.has("pos") and m.bike.position.distance_to(r.detour.pos) < 45.0:
		return true
	return false

func tick(delta: float) -> void:
	_clock += delta
	_warn_cd -= delta
	_crash_cd -= delta
	_shout_cd -= delta
	if not _pending.is_empty():
		_pending.t -= delta / max(0.05, Engine.time_scale)
		if _pending.t <= 0.0:
			var c: Dictionary = _pending.c
			_pending = {}
			_open_crash(c)
			return
	var hp: float = Game.s.get("bike_hp", 100.0)
	m.bike.top_mult = 1.0 if hp >= 60.0 else (0.82 if hp >= 30.0 else 0.6)
	m.street.calm = m._chat_active or not _pending.is_empty()
	m.street.keep_clear.clear()
	for k in ["pickup_pos", "drop_pos"]:
		if m.director.ride.has(k):
			m.street.keep_clear.append(m.director.ride[k])
	_rules(delta)

func _rules(delta: float) -> void:
	var b: Bike = m.bike
	var ne: Dictionary = m.map.nearest_edge(b.position)
	m.traffic.wrong_lane = false
	if ne.edge < 0:
		return
	var ed: Dictionary = m.map.edges[ne.edge]
	var dir: Vector3 = m.map.edge_dir(ne.edge)
	var al: float = dir.dot(b.forward())
	var end_d: float = min(ne.t, 1.0 - ne.t) * ed.len
	var straight: bool = absf(al) > 0.75 and end_d > 20.0 and ed.kind != CityMap.Kind.ALLEY
	var lat: float = (b.position - ne.point).dot((dir if al > 0.0 else -dir).cross(Vector3.UP))
	var half: float = CityMap.WIDTH[ed.kind] * 0.5
	var ok_here := _near_target()
	# làn ngược chiều (đường hai chiều)
	if straight and ed.oneway == 0 and lat < -1.0 and b.speed > 3.0 and not ok_here:
		_lane_t += delta
	else:
		_lane_t = max(0.0, _lane_t - delta * 2.0)
	if _lane_t > 1.2:
		m.traffic.wrong_lane = true
	if _lane_t > 2.4:
		m.director.on_wrong_way(delta * 0.6)
		if _warn_cd <= 0.0:
			_warn_cd = 6.0
			_log("lấn làn")
			if m.police.pull("lane"):
				_lane_t = 0.0
				return
			m.wild.add(1.0, "red")
			m.hud.toast("Bạn đang ở làn ngược chiều: đi về bên phải", UIKit.RED)
			Sfx.play("horn", -14.0, 0.9)
			shout("nguoc_lan", b.position + b.forward() * 12.0)
	# vỉa hè
	if absf(lat) > half + 0.7 and b.speed > 3.5 and end_d > 14.0 and not ok_here and ed.kind != CityMap.Kind.ALLEY:
		_walk_t += delta
	else:
		_walk_t = max(0.0, _walk_t - delta * 2.0)
	if _walk_t > 1.4 and _warn_cd <= 0.0:
		_warn_cd = 6.0
		_log("vỉa hè")
		_kind(-1)
		if m.police.pull("sidewalk"):
			_walk_t = 0.0
			return
		m.wild.add(1.5, "walk")
		m.hud.toast("Vỉa hè dành cho người đi bộ", UIKit.RED)
		shout("via_he", b.position + b.forward() * 5.0)
	# tốc độ: chỉ bị phạt trong tầm nhìn của chốt
	_fast_t = _fast_t + delta if b.kmh() > 51.0 else 0.0
	if _fast_t > 1.0 and _warn_cd <= 0.0 and m.police.near_post():
		_warn_cd = 6.0
		m.police.pull("speed")
