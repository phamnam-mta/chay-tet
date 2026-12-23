#== Race
extends Node
## Chạy tự do: luật đường thoải mái hay như thật, đua với ba tay lái khác, tự vẽ đường đua.
const CFG := "user://tu_do.cfg"
const TOURS := [
	{"id": "ho", "name": "Vòng Hồ Gươm", "by": ["hoguom", "hangma", "cholongbien", "hoguom"]},
	{"id": "pho", "name": "Phố cổ ra cầu", "by": ["chodem", "hangma", "cholongbien", "caulongbien"]},
	{"id": "xuyen", "name": "Xuyên thành phố", "by": ["mydinh", "duytan", "gahanoi", "hoguom"]},
	{"id": "nam", "name": "Vòng phía Nam", "by": ["trieukhuc", "benhvien", "giapbat", "trieukhuc"]},
	{"id": "quanh", "name": "Vòng quanh Hà Nội", "by": ["giapbat", "gahanoi", "hoguom", "chohoa", "mydinh", "trieukhuc"]}]
const RIDERS := ["Tí Tốc Độ", "Lan Lướt", "Cường Cua"]
const LEVELS := ["Vừa sức", "Khó", "Rất khó"]
const PACE := [15.0, 18.5, 22.0]

var m = null
var easy := true
var road := 0            # 0 vắng, 1 vừa, 2 đông
var level := 0
var best := {}           # id đường → giây
var mine := []           # đường tự vẽ: {"id", "name", "nodes"}
var stunt_best := 0
var state := ""          # "", "count", "run", "rec"
var tour := {}
var pts := []            # đường đua: các điểm
var at_d := []           # quãng đường tới từng điểm
var slow := []           # [quãng đường, tốc độ được phép] ở chỗ cua
var cps := []            # chỉ số điểm làm mốc
var ci := 0
var t := 0.0
var riders := []
var rec := []
var rec_len := 0.0
var combo := 0
var combo_t := 0.0
var points := 0
var _big: Label
var _line: Label
var _sub: Label
var _box: PanelContainer
var _shown := -1
var _pulled := false

func setup(main) -> void:
	m = main
	var c := ConfigFile.new()
	if c.load(CFG) == OK:
		var q = str_to_var(c.get_value("tu_do", "d", ""))
		if q is Dictionary:
			easy = q.get("easy", true)
			road = int(q.get("road", 0))
			level = int(q.get("level", 0))
			best = q.get("best", {})
			mine = q.get("mine", [])
			stunt_best = int(q.get("stunt", 0))
	_box = UIKit.panel(Color(0.08, 0.05, 0.06, 0.88), 14, 14)
	_box.anchor_left = 0.5
	_box.anchor_right = 0.5
	_box.offset_left = -260
	_box.offset_right = 260
	_box.offset_top = 18
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := UIKit.vbox(2)
	_line = UIKit.label("", 28, UIKit.GOLD, true)
	_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub = UIKit.label("", 18)
	_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_line)
	v.add_child(_sub)
	_box.add_child(v)
	_box.visible = false
	m.hud.root.add_child(_box)
	_big = UIKit.label("", 120, UIKit.GOLD, true)
	_big.anchor_left = 0.5
	_big.anchor_right = 0.5
	_big.offset_left = -500
	_big.offset_right = 500
	_big.offset_top = 300
	_big.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_big.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_big.visible = false
	m.hud.root.add_child(_big)

func save() -> void:
	var c := ConfigFile.new()
	c.set_value("tu_do", "d", var_to_str({"easy": easy, "road": road, "level": level, "best": best, "mine": mine, "stunt": stunt_best}))
	c.save(CFG)

func is_free() -> bool: return Game.s.get("free", false)
func racing() -> bool: return state == "count" or state == "run"

func apply() -> void:
	## Báo cho phần xe cộ biết phố đông cỡ nào, đèn có nháy vàng không. Gọi lại bao nhiêu lần cũng được.
	if not is_free():
		Sys.road(1.0, false, false)
		m.traffic.jam_on = true
		return
	Game.s.easy = easy
	Sys.road(0.25 if racing() else [0.3, 0.7, 1.1][road], easy, easy)
	m.traffic.jam_on = not racing() and road == 2
	if not m.traffic.jam_on and not m.traffic.jam.is_empty():
		m.traffic.jam = {}
		Sys.jam_end()
	if easy and not _pulled:
		_pulled = true
		m.police.clear_posts()
	elif not easy and _pulled:
		_pulled = false
		m.police.place_for_phase(Game.s.day, Game.s.phase)

func set_easy(on: bool) -> void:
	easy = on
	save()
	apply()

func set_road(i: int) -> void:
	road = i
	save()
	apply()

# ------------------------------------------------------------------ bảng chọn
func time_text(x: float) -> String:
	return "%d:%04.1f" % [int(x / 60.0), fmod(x, 60.0)]

func show_menu() -> void:
	if racing():
		m.hud.toast("Đang đua. Esc rồi chọn Bỏ cuộc đua để thôi")
		return
	if state == "rec":
		_rec_done()
		return
	if m.director.state != "idle":
		m.hud.toast("Trả khách xong rồi hẵng đua")
		return
	var all: Array = TOURS + mine
	var opts := []
	for q in all:
		build(_nodes_of(q))
		opts.append("%s · %.1f km%s" % [q.name, at_d[-1] / 1000.0, "  ·  kỷ lục %s" % time_text(best[q.id]) if best.has(q.id) else ""])
	opts.append("Tự vẽ đường đua mới")
	opts.append("Đối thủ: %s (bấm để đổi)" % LEVELS[level])
	if not mine.is_empty():
		opts.append("Xóa đường vẽ gần nhất: %s" % mine[-1].name)
	opts.append("Thôi")
	m.screens.show_choice("Đua xe", ["Ba tay lái khác chờ sẵn ở vạch. Qua đủ các mốc sáng, về đích trước là thắng. Giữa hai mốc đi đường nào cũng được."], opts, func(i):
		if i < all.size():
			start(all[i])
		elif i == all.size():
			_rec_start()
		elif i == all.size() + 1:
			level = (level + 1) % LEVELS.size()
			save()
			show_menu()
		elif i == all.size() + 2 and not mine.is_empty():
			best.erase(mine[-1].id)
			mine.pop_back()
			save()
			show_menu())
	m._menu_pause(true)

# ------------------------------------------------------------------ dựng đường
func _nodes_of(q: Dictionary) -> Array:
	if q.has("nodes"):
		return q.nodes
	var out := []
	var cost := func(e: int) -> float: return 1.0 if m.map.edges[e].kind == CityMap.Kind.MAIN else 1.35
	for i in q.by.size() - 1:
		var a: int = out[-1] if not out.is_empty() else m.map.nearest_node(m.map.curb_of(q.by[i]).road)
		var b: int = m.map.nearest_node(m.map.curb_of(q.by[i + 1]).road)
		var p: Array = m.map.find_path(a, b, {}, cost)
		for k in p.size():
			if k > 0 or out.is_empty():
				# đi tới rồi quay ngược lại đúng đoạn vừa đi thì bỏ đoạn thừa
				if out.size() > 1 and out[-2] == p[k]:
					out.pop_back()
				else:
					out.append(p[k])
	return out

func build(nodes: Array) -> bool:
	pts = []
	for n in nodes:
		pts.append(m.map.nodes[n])
	if pts.size() < 3:
		return false
	at_d = [0.0]
	for i in range(1, pts.size()):
		at_d.append(at_d[-1] + pts[i].distance_to(pts[i - 1]))
	slow = []
	cps = []
	var last := 0.0
	for i in range(1, pts.size() - 1):
		var a: Vector3 = (pts[i] - pts[i - 1]).normalized()
		var b: Vector3 = (pts[i + 1] - pts[i]).normalized()
		var ang := acos(clampf(a.dot(b), -1.0, 1.0))
		if ang > 0.35:
			slow.append([at_d[i], lerpf(16.0, 7.5, clampf((ang - 0.35) / 1.2, 0.0, 1.0))])
		if at_d[-1] - at_d[i] > 60.0 and (ang > 0.6 and at_d[i] - last > 60.0 or at_d[i] - last > 260.0):
			cps.append(i)
			last = at_d[i]
	cps.append(pts.size() - 1)
	return true

func _sample(d: float) -> Vector3:
	if d <= 0.0:
		return pts[0] + (pts[1] - pts[0]).normalized() * d
	for i in range(1, pts.size()):
		if d <= at_d[i]:
			return pts[i - 1].lerp(pts[i], (d - at_d[i - 1]) / maxf(0.01, at_d[i] - at_d[i - 1]))
	return pts[-1] + (pts[-1] - pts[-2]).normalized() * (d - at_d[-1])

func _spot(d: float, lat: float) -> Array:
	## Chỗ của một tay đua ở quãng đường d: bo tròn góc cua, chạy lệch phải lat mét.
	var p := (_sample(d - 7.0) + _sample(d) * 2.0 + _sample(d + 7.0)) * 0.25
	var f := _sample(d + 6.0) - _sample(d - 6.0)
	f.y = 0.0
	f = f.normalized()
	return [p + f.cross(Vector3.UP) * lat, atan2(f.x, f.z)]

# ------------------------------------------------------------------ đua
func start(q: Dictionary) -> void:
	if not build(_nodes_of(q)):
		m.hud.toast("Đường này ngắn quá, vẽ lại dài hơn nhé")
		return
	tour = q
	state = "count"
	combo = 0
	points = 0
	m.wild.stall = {}
	m.hud.hint("")
	apply()
	var f: Vector3 = (pts[1] - pts[0]).normalized()
	Game.s.fuel = 4.0
	Game.s.bike_hp = 100.0
	m.bike.place(pts[0] + f * 14.0 + f.cross(Vector3.UP) * 1.0, f)
	m.bike.frozen = 60.0
	riders = []
	for i in RIDERS.size():
		riders.append({"name": RIDERS[i], "d": 17.0 - i * 3.2, "v": 0.0, "lat": [3.0, -0.8, 2.6][i], "pace": PACE[level] * [1.0, 0.95, 1.05][i], "done": -1.0, "yaw": atan2(f.x, f.z), "lean": 0.0})
	ci = 0
	t = -3.6
	_shown = -1
	_target()
	await m._load("%s · %.1f km" % [q.name, at_d[-1] / 1000.0])
	m.loader.done()
	m.cam.snap()
	m._menu_pause(false)
	_draw_riders()

func _target() -> void:
	var i: int = cps[ci]
	m.gps.tail = pts.slice(i + 1)
	m.gps.set_destination(pts[i], "Mốc %d" % (ci + 1))
	m.hud.minimap.markers = [{"pos": pts[i], "color": UIKit.GOLD}]
	if m.waypoint:
		m.waypoint.show_drop(pts[i], "Đích" if ci == cps.size() - 1 else "Mốc %d" % (ci + 1))

func stop(say: String = "") -> void:
	if state == "":
		return
	var was := racing()
	state = ""
	riders = []
	Sys.racers([])
	_box.visible = false
	_big.visible = false
	if was:
		m.bike.frozen = 0.0
		m.gps.tail = []
		m.gps.clear()
		m.hud.minimap.markers = []
		m.waypoint.clear()
	if is_free():
		apply()
	if say != "":
		m.hud.toast(say)

func progress() -> float:
	## Quãng đường người chơi đã đi trên đường đua.
	var i: int = cps[ci]
	var from: float = at_d[cps[ci - 1]] if ci > 0 else 0.0
	return clampf(at_d[i] - m.bike.position.distance_to(pts[i]), from, at_d[i])

func place_now() -> int:
	var mine_d := progress()
	var n := 1
	for r in riders:
		if r.done >= 0.0 or r.d > mine_d:
			n += 1
	return n

func _move(r: Dictionary, delta: float, me: float) -> void:
	var want: float = r.pace * (1.0 + clampf((me - r.d) / 500.0, -0.14, 0.16))
	for c in slow:
		var left: float = c[0] - r.d
		if left > -8.0 and left < 90.0:
			want = minf(want, sqrt(c[1] * c[1] + 2.0 * 6.0 * maxf(0.0, left - 6.0)))
	r.v += clampf(want - r.v, -8.0 * delta, 4.6 * delta)
	r.d += r.v * delta
	if r.done < 0.0 and r.d >= at_d[-1]:
		r.done = t

func _draw_riders() -> void:
	var out := []
	for i in riders.size():
		var r: Dictionary = riders[i]
		if r.d > at_d[-1] + 60.0:
			continue
		var s := _spot(r.d, r.lat)
		var dy := wrapf(s[1] - r.yaw, -PI, PI)
		r.yaw = s[1]
		r.lean = lerpf(r.lean, clampf(-dy * r.v * 1.6, -0.5, 0.5), 0.15)
		out.append([s[0], s[1], r.lean, [0, 2, 5][i]])
	Sys.racers(out)

func _process(delta: float) -> void:
	if m == null or not m.playing:
		return
	if combo_t > 0.0:
		combo_t -= delta
		if combo_t <= 0.0:
			if points > stunt_best:
				stunt_best = points
				save()
				m.hud.toast("Kỷ lục quậy mới: %d điểm" % points, UIKit.GOLD)
			combo = 0
			points = 0
			if state == "":
				_box.visible = false
	if state == "rec":
		_rec_step()
		return
	if not racing():
		return
	t += delta
	if state == "count":
		var n := int(ceil(-t))
		if n != _shown and n <= 3:
			_shown = n
			_big.visible = true
			_big.text = str(n) if n > 0 else "CHẠY!"
			Sfx.play("ding" if n > 0 else "whistle", -8.0)
		if t >= 0.0:
			state = "run"
			m.bike.frozen = 0.0
		else:
			_draw_riders()
			_panel(4)
			return
	if t > 1.0:
		_big.visible = false
	var me := progress()
	for r in riders:
		_move(r, delta, me)
	_draw_riders()
	_panel(place_now())
	if m.bike.position.distance_to(pts[cps[ci]]) < 17.0:
		if ci == cps.size() - 1:
			_finish()
		else:
			ci += 1
			Sfx.play("ding", -6.0)
			_target()

func _panel(n: int) -> void:
	_box.visible = true
	_line.text = "Hạng %d/4   ·   %s" % [n, time_text(maxf(0.0, t))]
	_sub.text = "Mốc %d/%d · còn %d m%s" % [ci + 1, cps.size(), int(maxf(0.0, at_d[-1] - progress())), "   ·   quậy ×%d, %d điểm" % [combo, points] if combo > 0 else ""]

func _finish() -> void:
	var n := 1
	for r in riders:
		if r.done >= 0.0:
			n += 1
	var mine_t := t
	var old: float = best.get(tour.id, INF)
	var lines := ["Về thứ %d, hết %s." % [n, time_text(mine_t)]]
	if mine_t < old:
		best[tour.id] = snappedf(mine_t, 0.1)
		save()
		lines.append("Kỷ lục mới của đường này." if old < INF else "Đây là lần đầu bạn chạy hết đường này, lấy luôn làm kỷ lục.")
	else:
		lines.append("Kỷ lục vẫn là %s." % time_text(old))
	lines.append(["“Hôm nay chịu. Mai chạy lại nhé.”", "“Suýt nữa thì vượt được tôi.”", "“Khúc cua cuối bạn vào hơi rộng đấy.”", "“Đường này tôi chạy suốt. Làm thêm vòng nữa không?”"][n - 1])
	var q := tour
	Sfx.play("ding", -4.0)
	stop()
	m.screens.show_choice(["Về nhất!", "Về nhì", "Về ba", "Về cuối"][n - 1], lines, ["Đua lại", "Chọn đường khác", "Chạy chơi tiếp"], func(i):
		if i == 0:
			start(q)
		elif i == 1:
			show_menu())
	m._menu_pause(true)

# ------------------------------------------------------------------ tự vẽ đường đua
func _rec_start() -> void:
	state = "rec"
	rec = []
	rec_len = 0.0
	m.hud.toast("Cứ chạy theo đường bạn thích, qua ngã tư nào ghi ngã tư ấy. Nhấn K để chốt", UIKit.TEAL)

func _rec_step() -> void:
	var p: Vector3 = m.bike.position
	var n: int = m.map.nearest_node(p)
	if n >= 0 and m.map.nodes[n].distance_to(p) < 13.0 and (rec.is_empty() or rec[-1] != n):
		if rec.size() > 1 and rec[-2] == n:
			rec_len -= m.map.nodes[rec[-1]].distance_to(m.map.nodes[n])
			rec.pop_back()       # quay lại: bỏ đoạn vừa đi
		else:
			if not rec.is_empty():
				rec_len += m.map.nodes[rec[-1]].distance_to(m.map.nodes[n])
			rec.append(n)
			Sfx.play("ding", -14.0)
	_box.visible = true
	_line.text = "Đang vẽ đường đua"
	_sub.text = "%d ngã tư · %.1f km · nhấn K để chốt" % [rec.size(), rec_len / 1000.0]

func _rec_done() -> void:
	var nodes := rec.duplicate()
	state = ""
	_box.visible = false
	if nodes.size() < 4:
		m.hud.toast("Chưa đủ dài: cần qua ít nhất 4 ngã tư. Đường chưa được lưu", UIKit.GOLD)
		return
	var k := 1
	for q in mine:
		k = maxi(k, int(q.id.substr(2)) + 1)
	var ne: Dictionary = m.map.nearest_edge(m.map.nodes[nodes[0]])
	var q := {"id": "m_%d" % k, "name": "Đường của bạn %d · từ %s" % [k, m.map.edges[ne.edge].name], "nodes": nodes}
	mine.append(q)
	save()
	m.screens.show_choice("Xong đường đua", ["%s: %d ngã tư, %.1f km." % [q.name, nodes.size(), rec_len / 1000.0]], ["Đua luôn", "Để sau"], func(i):
		if i == 0:
			start(q))
	m._menu_pause(true)

# ------------------------------------------------------------------ quậy
func near(rel: float) -> void:
	## Lách sát một xe khác lúc chạy nhanh.
	if not is_free() or m.director.state != "idle":
		return
	_stunt("Lách sát", 10 + int(rel * 2.0))

func wheelie(dist: float) -> void:
	if is_free() and m.director.state == "idle":
		_stunt("Bốc đầu %d m" % int(dist), int(dist * 3.0))

func broke() -> void:
	combo = 0
	points = 0
	combo_t = 0.0
	if state == "":
		_box.visible = false

func _stunt(what: String, p: int) -> void:
	combo += 1
	combo_t = 4.0
	points += p * mini(combo, 8)
	if state == "":
		_box.visible = true
		_line.text = "%s   ×%d" % [what, mini(combo, 8)]
		_sub.text = "%d điểm · kỷ lục %d" % [points, stunt_best]
