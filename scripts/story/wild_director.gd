class_name WildDirector
extends Node
## Thành phố phản ứng với người lái: tai tiếng tăng khi tông xe, nguội dần khi chạy tử tế;
## và những cuộc gặp dọc đường cho người thích chạy rông. Nội dung ở content_wild.gd.

const LEVELS := [20.0, 45.0, 75.0]
const LOCK_MIN := 300.0            # khóa tài khoản bao lâu (phút trong game)

var m: Node
var rng := RandomNumberGenerator.new()
var spot := {}                     # cuộc gặp đang chờ bên đường: {r, pos, called}
var _mark: Waypoint
var _roam_t := 14.0                # giây chạy rông còn lại tới cuộc gặp kế tiếp
var _hit_cd := 0.0
var _seen_cd := 0.0
var _cancel_t := -1.0
var _rider := ""

func setup(main: Node) -> void:
	m = main
	rng.randomize()
	_mark = Waypoint.new()
	_mark.bike = m.bike
	add_child(_mark)
	m.director.state_changed.connect(_on_state)
	m.hud.hint_pressed.connect(sit_down)

# ------------------------------------------------------------------ tai tiếng
static func score() -> float:
	return float(Game.s.get("wild", 0.0))

static func level() -> int:
	var w := score()
	return 3 if w >= LEVELS[2] else (2 if w >= LEVELS[1] else (1 if w >= LEVELS[0] else 0))

static func nick() -> String:
	## Biệt danh theo kiểu phá nhiều nhất, giữ nguyên từ lúc được đặt.
	return ContentWild.NICK.get(Game.s.get("nick", ""), "")

func add(v: float, kind: String = "") -> void:
	var was := level()
	Game.s.wild = clampf(score() + v, 0.0, 100.0)
	Game.s.wild_max = maxf(float(Game.s.get("wild_max", 0.0)), score())
	if kind != "":
		var by: Dictionary = Game.s.get("wild_by", {})
		by[kind] = float(by.get(kind, 0)) + v
		Game.s.wild_by = by
	var now := level()
	if now > was:
		_rise(now)
	elif now == 0 and score() < 10.0 and float(Game.s.get("wild_max", 0.0)) >= LEVELS[1] and _once("w_cool"):
		_msg(ContentWild.COOL[0], ContentWild.COOL[1])

func _once(k: String) -> bool:
	if Game.flag(k):
		return false
	Game.set_flag(k)
	return true

func _msg(from: String, text: String) -> void:
	m.homelife.later(3.0 + rng.randf() * 3.0, from, Story.fill(text).replace("{biet}", nick()))

func _rise(l: int) -> void:
	if not Game.s.has("nick"):
		var by: Dictionary = Game.s.get("wild_by", {})
		var best := "person"
		for k in by:
			if float(by[k]) > float(by.get(best, 0.0)): best = k
		Game.s.nick = best
	Game.effect.emit(["Có người nhận ra bạn trong một clip", "Cả phố biết mặt “%s”" % nick(), "Nhìn thấy xe bạn là người ta chạy"][l - 1], false)
	if Game.s.get("free", false):
		return
	for i in ContentWild.MSGS.size():
		var x: Array = ContentWild.MSGS[i]
		if x[0] <= l and _once("w_msg%d" % i):
			_msg(x[1], x[2])
	if l >= 2: Game.set_flag("w_mom")       # sáng hôm sau mẹ nhắn
	if l == 3 and not locked():
		Game.s.lock_until = _abs() + LOCK_MIN
		Game.s.wild = 50.0
		_msg(ContentWild.LOCK[0], ContentWild.LOCK[1])
		m.board.clear()

static func _abs() -> float:
	return float(Game.s.day) * 1440.0 + float(Game.s.clock)

static func locked() -> bool:
	return Game.s.has("lock_until")

## Gọi khi đụng mạnh. Trả về chuyện đặc biệt cần kể, {} nếu không có.
func hit(kind: String) -> void:
	if _hit_cd > 0.0:
		return
	_hit_cd = 3.0
	Game.inc("hits")
	add(7.0 if kind == "person" else 5.0, kind)
	if Game.flag("cam_ket") and Game.count("hits") > int(Game.s.get("cam_ket_at", 0)) and _once("w_camket"):
		_msg(ContentWild.CAM_KET[0], ContentWild.CAM_KET[1])

func ladder() -> Dictionary:
	for c in ContentWild.LADDER:
		if Game.count("hits") >= c.at and not Game.flag("w_" + c.id):
			return c
	return {}

func good_ride(res: Dictionary) -> void:
	if res.stars >= 4 and float(res.ride.stats.crash) <= 0.0 and score() > 0.0:
		add(-6.0)

func night() -> void:
	## Qua một đêm: người ta quên bớt.
	add(-15.0)
	if Game.flag("w_mom") and _once("w_mom_sent"):
		m.homelife.later(9.0, Game.s.mom.capitalize(), Story.fill(ContentWild.MOM))

func new_phase() -> void:
	Game.s.phase_tea = 0
	_posts_on = false
	Game.s.phase_modals = 0
	Game.s.phase_roam = 0
	clear_spot()

# ------------------------------------------------------------------ khách hủy cuốc
func _on_state(st: String) -> void:
	_cancel_t = -1.0
	if st != "idle":
		clear_spot()
	if st == "to_pickup" and level() > 0:
		var r: Dictionary = m.director.ride
		if r.get("char", "") == "guest" and not r.get("cargo", false) and not r.get("wild", 0) and rng.randf() < 0.14 * level():
			_cancel_t = rng.randf_range(4.0, 7.0)

# ------------------------------------------------------------------ gặp dọc đường
func clear_spot() -> void:
	spot = {}
	if _mark:
		_mark.clear()
	if m.director.state == "idle":
		_marks()

var _posts_on := false             # chủ quán nước đã mách chỗ chốt buổi này

func show_posts() -> void:
	_posts_on = true
	_marks()

func _marks() -> void:
	var l: Array = []
	if not spot.is_empty(): l.append({"pos": spot.pos, "color": Color("#ff7fb0")})
	if _posts_on:
		for p in m.police.posts: l.append({"pos": p.pos, "color": UIKit.RED})
	m.hud.minimap.markers = l

# ------------------------------------------------------------------ quán trà đá ven đường
var stall := {}                    # quán ngay cạnh xe, bấm E là vào ngồi
var _signs: Array[Label3D] = []
var _sign_t := 0.0

func _stalls(delta: float) -> void:
	## Treo chữ trên các quán gần để từ xa đã thấy, và nhận ra quán ngay cạnh xe.
	_sign_t -= delta
	if _sign_t <= 0.0:
		_sign_t = 0.5
		var near: Array = []
		for k in m.city.stalls:
			for s in m.city.stalls[k]:
				if s.pos.distance_to(m.bike.position) < 60.0: near.append(s.pos)
		near.sort_custom(func(a, b): return a.distance_squared_to(m.bike.position) < b.distance_squared_to(m.bike.position))
		while _signs.size() < 4:
			var l := Label3D.new()
			l.text = "Trà đá"
			l.font = UIKit.font_bold
			l.font_size = 56
			l.pixel_size = 0.0085
			l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
			l.modulate = Color("#ffe08a")
			l.outline_modulate = Color("#8a1218")
			l.outline_size = 22
			add_child(l)
			_signs.append(l)
		for i in _signs.size():
			_signs[i].visible = i < near.size()
			if i < near.size(): _signs[i].position = near[i] + Vector3.UP * 2.35
	var was := stall
	stall = m.city.stall_near(m.bike.position, 6.5) if m.bike.speed < 9.0 and spot_far() else {}
	if stall.is_empty() != was.is_empty():
		m.hud.hint("" if stall.is_empty() else "Dừng lại, bấm E để ngồi uống nước")

func spot_far() -> bool:
	return spot.is_empty() or m.bike.position.distance_to(spot.pos) > 14.0

func sit_down() -> bool:
	## Bấm E cạnh quán nước khi xe đã dừng.
	if stall.is_empty() or m.director.state != "idle" or absf(m.bike.speed) > 1.6 or not m.streets.can_open():
		return false
	m.hud.hint("")
	var s := stall
	stall = {}
	m.roadside.tea(s.pos)
	return true

func _pick() -> Dictionary:
	var seen: Array = Game.s.get("roam_seen", [])
	var pool: Array = ContentWild.ROAM.filter(func(r): return not (r.id in seen))
	if pool.is_empty():
		Game.s.roam_seen = seen.slice(-3)       # hết thì quay vòng, tránh ba cảnh vừa gặp
		pool = ContentWild.ROAM.filter(func(r): return not (r.id in Game.s.roam_seen))
	return pool[rng.randi() % pool.size()]

func place_spot(r: Dictionary, road: Vector3) -> void:
	clear_spot()
	spot = {"r": r, "pos": road, "called": false}
	_mark.show_pickup(road, m.director._stand_pos(road), r.label, Color(r.shirt), "non" if r.voice == "pho_gia_nu" else "", r.voice.begins_with("pho_gia"), r.voice.ends_with("nu"))
	_mark.show_props(RoamProps.build(r.id), m.director._stand_pos(road))
	_mark.tint(Color("#ff7fb0"))
	_marks()
	m.hud.toast("%s ở phía trước: dừng ở vòng hồng nếu muốn ghé" % r.label, Color("#ff9fc2"))

func _try_spot() -> void:
	for i in 8:
		var a: float = m.bike.yaw + rng.randf_range(-0.6, 0.6)
		var p: Vector3 = m.bike.position + Vector3(sin(a), 0, cos(a)) * rng.randf_range(90.0, 170.0)
		var ne: Dictionary = m.map.nearest_edge(p, false)
		if ne.edge < 0 or ne.dist > 40.0:
			continue
		var ed: Dictionary = m.map.edges[ne.edge]
		if ed.kind in [CityMap.Kind.BRIDGE, CityMap.Kind.ALLEY] or ed.len < 60.0:
			continue
		var road: Vector3 = m.map.curb_point(ne.point).road
		var d: float = road.distance_to(m.bike.position)
		if d < 70.0 or d > 210.0:
			continue
		place_spot(_pick(), road)
		return

func open_spot() -> void:
	var r: Dictionary = spot.r
	spot = {}                 # người gặp vẫn đứng đó tới khi nói chuyện xong
	Game.s.roam_seen = Game.s.get("roam_seen", []) + [r.id]
	Game.inc("roam_n")
	Game.s.phase_roam = int(Game.s.get("phase_roam", 0)) + 1
	m.streets.open_scene(r, func(o):
		clear_spot()
		if o.fx.has("ride"):
			m._accept(Story.make_from(ContentWild.RIDES[o.fx.ride], m.bike.position, m.bike.position)))

# ------------------------------------------------------------------ mỗi khung hình
func tick(delta: float) -> void:
	_hit_cd -= delta
	_seen_cd -= delta
	m.street.fear = level()
	if locked() and _abs() >= float(Game.s.lock_until):
		Game.s.erase("lock_until")
		m.board.clear()
		Game.add_message(ContentWild.UNLOCK[0], ContentWild.UNLOCK[1])
	# khách nhận ra tên thì hủy
	if _cancel_t > 0.0 and m.director.state == "to_pickup":
		_cancel_t -= delta
		if _cancel_t <= 0.0 and m.director._board_t < 0.0:
			var who: String = m.director.ride.name
			m.director.cancel()
			m.feed.push("cuoc", "XeNhanh · khách đã hủy", "%s hủy cuốc. Lý do: “Tôi xem clip rồi.”" % who.capitalize())
			return
	if level() > 0 and _seen_cd <= 0.0 and m.bike.speed > 2.0:
		for e in m.street.ents:
			if e.kind in ["cho", "oto"] or e.state == "fallen": continue
			if e.pos.distance_to(m.bike.position) < 15.0:
				_seen_cd = rng.randf_range(16.0, 30.0)
				m.streets.shout("nhan_ra", e.pos, e.kind)
				break
	if m.director.state != "idle":
		if not stall.is_empty():
			stall = {}
			m.hud.hint("")
		return
	_stalls(delta)
	if spot.is_empty():
		if m.bike.speed > 3.0:
			_roam_t -= delta
		if _roam_t <= 0.0:
			_roam_t = 6.0
			_try_spot()
		return
	var d: float = m.bike.position.distance_to(spot.pos)
	if not spot.called and d < 42.0:
		spot.called = true
		m.hud.bubble(spot.r.call[1], spot.pos)
		Voice.street(spot.r.call[0], spot.r.call[1], d)
	m.bike.near_stop = d < 12.0
	if d < 12.0 and m.bike.speed < 1.6 and m.streets.can_open():
		m.bike.near_stop = false
		_roam_t = 32.0
		open_spot()
	elif d > 240.0:
		_roam_t = 10.0
		clear_spot()
