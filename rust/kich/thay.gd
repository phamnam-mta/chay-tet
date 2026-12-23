#== Bike
extends Node3D
signal bumped(s)
signal crashed(s)
signal hard_brake
signal stuck
signal honked
signal hit_vehicle(v, rel)
signal hit_person(e, sp)
const MAX_SPEED := 17.5
var map = null
var traffic = null
var street = null
var potholes := []
var covers := []
var speed := 0.0
var yaw := 0.0
var assist := false
var forced_assist := false
var assist_target = null
var input_enabled := true
var bot := false
var autopilot_speed := -1.0
var has_passenger := false
var near_stop := false
var frozen := 0.0
var top_mult := 1.0
var wobble := 0.0
var current_edge := -1
var reversing := false
var rider_shirt := Color("#e8711a")
var pass_color := Color("#c0392b")
var pass_female := false
var parts := []
var _was := 0.0
var _hard := 0.0
func set_passenger(on: bool, shirt: Color = Color("#c0392b"), female: bool = false) -> void:
	has_passenger = on
	pass_color = shirt
	pass_female = female
	parts = []
	if not on: return
	var o: Dictionary = Waypoint.last if Waypoint.last.get("shirt") == shirt else Figure.dress(shirt, female)
	o = o.duplicate()
	o.merge({"pose": "back", "helmet": Color("#f0f0f0"), "non": false, "q": 10}, true)
	var k := MeshKit.new()
	Figure.add(k, Transform3D(), o)
	parts = [[k.to_mesh(), Transform3D()]]
func set_night(_f) -> void: pass
func forward() -> Vector3: return Vector3(sin(yaw), 0, cos(yaw))
func kmh() -> float: return absf(speed) * 3.6
func place(p: Vector3, heading: Vector3) -> void:
	position = Vector3(p.x, 0, p.z)
	yaw = atan2(heading.x, heading.z)
	speed = 0.0
	current_edge = map.nearest_edge(position).edge
	Sys.bike_place(position, yaw)
func back_to_road(heading: Vector3 = Vector3.ZERO) -> void:
	var ne: Dictionary = map.nearest_edge(position)
	if ne.edge < 0: return
	var ed: Dictionary = map.edges[ne.edge]
	var d: Vector3 = map.edge_dir(ne.edge)
	var want := heading if heading.length() > 0.1 else forward()
	if d.dot(want) < 0.0: d = -d
	if ed.oneway != 0 and map.is_wrong_way(ne.edge, d): d = -d
	var off := 0.0 if ed.kind == CityMap.Kind.ALLEY else CityMap.WIDTH[ed.kind] * 0.25
	place(ne.point + d.cross(Vector3.UP) * off, d)
func _process(d: float) -> void:
	frozen = maxf(0.0, frozen - d)
	_hard -= d
	if _was - speed > 8.0 * d and _was > 6.0 and Sys.braking() and _hard <= 0.0 and speed < 3.0:
		_hard = 3.0
		hard_brake.emit()
	_was = speed
#== Traffic
extends Node
signal shout(cat, pos)
signal jammed(name)
const LIGHT_CYCLE := 26.0
var map = null
var city = null
var player = null
var time := 0.0
var vehicles := []
var wrong_lane := false
var jam_on := true
var jam := {}
var route_hint = null
var rng := RandomNumberGenerator.new()
var _jam_cd := 90.0
var _horn := 0.0
func setup(m, c, p) -> void: map = m; city = c; player = p
func set_night(_f) -> void: pass
func light_state(n: int, d: Vector3) -> String: return Sys.light(n, d)
func light_left(n: int, d: Vector3) -> int: return Sys.light_left(n, d)
func right_on_red(n: int) -> bool: return Sys.light(n, Vector3(0, 0, 1)) != "none" and CityMap.hash01(n, 5, 7) < 0.82
func honk(p: Vector3, fwd: Vector3) -> String:
	var r: Array = Sys.honk(p, fwd)
	if r[0] == "red": shout.emit("coi_dendo", r[1])
	return r[0]
func stun(v: Dictionary, sec: float, down: bool) -> void: Sys.stun(v.id, sec, down)
func tag_of(v: Dictionary) -> String: return v.tag
func congestion(e: int) -> float:
	if not jam.is_empty() and jam.e == e: return 1.0
	var ed: Dictionary = map.edges[e]
	var base: float = clamp((Game.rush_factor() - 1.0) * 0.25, 0.0, 0.35) if ed.kind == CityMap.Kind.MAIN else 0.0
	return clamp(base + Sys.edge_load(e) / max(1.0, ed.len / 25.0) * 0.6, 0.0, 1.0)
func _process(d: float) -> void:
	time += d
	_horn -= d
	if not jam.is_empty():
		jam.t -= d
		var mid: Vector3 = (map.nodes[map.edges[jam.e].a] + map.nodes[map.edges[jam.e].b]) * 0.5
		if jam.t <= 0.0 or mid.distance_to(player.position) > 340.0:
			jam = {}
			Sys.jam_end()
		elif _horn <= 0.0 and mid.distance_to(player.position) < 70.0:
			_horn = rng.randf_range(1.2, 4.0)
			Sfx.play("horn", -20.0, rng.randf_range(0.75, 1.25))
		return
	_jam_cd -= d
	if not jam_on or _jam_cd > 0.0: return
	var rush: float = Game.rush_factor()
	_jam_cd = rng.randf_range(170.0, 300.0) / clampf(rush, 0.7, 1.5)
	if rng.randf() < clampf((rush - 0.9) * 0.45, 0.0, 0.6):
		var pick := _jam_spot()
		if not pick.is_empty(): start_jam(pick[0], pick[1])
func _jam_spot() -> Array:
	var out: Array = []
	var r: Array = route_hint.call() if route_hint else []
	for i in r.size() - 1:
		for e in map.adj[r[i]]:
			if map.other(e, r[i]) == r[i + 1] and _jam_ok(e, r[i]):
				out.append([e, r[i]])
	if not out.is_empty():
		return out[rng.randi() % mini(out.size(), 3)]
	for e in map.edges.size():
		var from: int = map.edges[e].a if rng.randf() < 0.5 else map.edges[e].b
		if _jam_ok(e, from):
			out.append([e, from])
	return out[rng.randi() % out.size()] if not out.is_empty() else []
func _jam_ok(e: int, from: int) -> bool:
	var ed: Dictionary = map.edges[e]
	if ed.hidden or not ed.kind in [CityMap.Kind.MAIN, CityMap.Kind.STREET] or ed.len < 70.0 or not map.can_travel(e, from):
		return false
	var a := map.project(player.position, e)
	return a.dist > 75.0 and map.nodes[from].distance_to(player.position) < 260.0
func start_jam(e: int, from: int) -> void:
	jam = {"e": e, "from": from, "t": rng.randf_range(35.0, 60.0)}
	Sys.jam(e, from)
	jammed.emit(map.edges[e].name)
#== StreetLife
extends Node
signal shout(cat, pos, kind)
signal yielded(e)
var map = null
var city = null
var bike = null
var traffic = null
var keep_clear := []
var fear := 0
var calm := false
var ents := []
func setup(m, c, b, t) -> void: map = m; city = c; bike = b; traffic = t
func set_night(_f) -> void: pass
func clear() -> void: pass
func honk(p: Vector3, fwd: Vector3) -> void: Sys.honk_people(p, fwd)
func knock(e: Dictionary) -> void: Sys.knock(e.id)
#== CityBuilder
extends Node3D
var map = null
var stalls := {}
var potholes := []
var covers := []
var load_r := 300.0
var _near := []
var _near_t := 0
func setup(m) -> void: map = m
func node_radius(n: int) -> float: return Sys.node_r(n)
func stall_near(p: Vector3, r: float) -> Dictionary:
	var best := {}
	var bd := r
	for k in stalls:
		for s in stalls[k]:
			var d: float = Vector2(s.pos.x - p.x, s.pos.z - p.z).length()
			if d < bd:
				bd = d
				best = s
	return best
#== ChaseCamera
extends Camera3D
var target = null
var mode := 0
var cinematic := false
func shake(a: float) -> void: Sys.shake(a)
func snap() -> void: Sys.cam_snap()
#== DayNight
extends Node
var night := 0.0
var wet := 0.0
var rain_amount := 0.0
var drizzle_today := false
const DRIZZLE := [[1, "chieu"], [4, "toi"], [5, "sang"]]
func weather(day: int, phase: String) -> void: drizzle_today = [day, phase] in DRIZZLE
func update_time(minutes: float, _day: int) -> void:
	night = Sys.night(fmod(minutes / 60.0, 24.0))
	rain_amount = move_toward(rain_amount, 1.0 if drizzle_today else 0.0, SceneTree.dt * 0.2)
	wet = maxf(night * 0.5, rain_amount)
#== gfx
extends Node
signal changed
const NAMES := ["Nhẹ nhất (máy không card)", "Vừa", "Đẹp", "Đẹp nhất (cần card rời)"]
const CFG := "user://settings.cfg"
var level := 1
var note := ""
func desktop() -> bool: return not OS.has_feature("web")
func fullscreen() -> bool: return Sys.full()
func set_fullscreen(on: bool) -> void: Sys.set_full(on)
func can_plus() -> bool: return true
func pin() -> void: Sys.gfx_pin()
func scale_pct() -> int: return Sys.gfx_scale()
func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(CFG) == OK and c.has_section_key("gfx", "bac"):
		level = int(c.get_value("gfx", "bac", 1))
		Sys.gfx(level)
		Sys.gfx_pin()
func set_level(l: int) -> bool:
	level = l
	Sys.gfx(l)
	var c := ConfigFile.new()
	c.load(CFG)
	c.set_value("gfx", "bac", l)
	c.save(CFG)
	return true
func q(_k): return 1.0
var _sh := {}
func shader(p: String):
	if not _sh.has(p):
		_sh[p] = Resource.new()
		_sh[p].path = p
	return _sh[p]
#== TetDecor
extends Node
#== VatPho
extends Node3D
var parts := []
#== Waypoint
extends Node3D
static var last := {}
var title := ""
var bike = null
var kind := ""
var col := Color("#ffae00")
var parts := []
var look := {}
var person := false
var at := Vector3.ZERO
var props = null
var props_at := Transform3D()
var _walking := false
var _t := 0.0
var _frames := {}
var _arm = null
func _ready() -> void: visible = false
func _put(k: String, p: Vector3, c: Color, text: String) -> void:
	kind = k
	position = Vector3(p.x, 0, p.z)
	title = text
	col = c
	visible = true
func show_pickup(road: Vector3, stand: Vector3, name_: String, shirt: Color, hat: String, older: bool, female: bool = false) -> void:
	_put("pickup", road, Color("#ffae00"), name_)
	look = Figure.dress(shirt, hat == "non" or female, older)
	look.merge({"non": hat == "non", "q": 10}, true)
	Waypoint.last = look
	_frames = {}
	_arm = _armof(shirt)
	person = true
	at = Vector3(stand.x, 0.13, stand.z)
	_walking = false
func _armof(shirt: Color):
	var ak := MeshKit.new()
	var th := 0.82 if look.female else 1.0
	var t := Transform3D()
	ak.limb(t, Vector3.ZERO, Vector3(0.03, -0.24, 0), 0.062 * th, 0.05 * th, shirt, 10)
	ak.limb(t, Vector3(0.03, -0.24, 0), Vector3(0.0, -0.46, 0.03), 0.047 * th, 0.036 * th, shirt, 10)
	ak.sq(Transform3D(Basis(), Vector3(0, -0.51, 0.03)), Vector3(0.042, 0.055, 0.03), 1.0, look.skin, 10, 5)
	return ak.to_mesh()
func _frame(i: int):
	if not _frames.has(i):
		var kit := MeshKit.new()
		var o: Dictionary = look.duplicate()
		o.merge({"pose": "stand", "wave": true} if i < 0 else {"pose": "walk", "step": i / 8.0}, true)
		Figure.add(kit, Transform3D(), o)
		_frames[i] = kit.to_mesh()
	return _frames[i]
func show_props(mesh, stand: Vector3) -> void:
	props = mesh
	var o := (stand - position) * Vector3(1, 0, 1)
	var p := stand + o.normalized() * 0.5
	props_at = Transform3D(Basis(Vector3.UP, atan2(o.x, o.z)), Vector3(p.x, 0.16, p.z))
func tint(c: Color) -> void: col = c
func show_drop(road: Vector3, text: String) -> void:
	_put("drop", road, UIKit.TEAL, text)
	person = false
func show_stop(road: Vector3, text: String) -> void:
	_put("stop", road, UIKit.GOLD, text)
	person = false
func clear() -> void:
	props = null
	visible = false
	kind = ""
func walk_to_bike() -> void: _walking = true
func set_night(_f) -> void: pass
func _process(d: float) -> void:
	parts = []
	if not visible: return
	_t += d
	if props != null: parts.append([props, props_at])
	if not person or bike == null: return
	var to: Vector3 = bike.position - at
	to.y = 0
	var t := Transform3D(Basis(Vector3.UP, atan2(to.x, to.z)), at)
	if _walking:
		if to.length() > 0.7: at += to.normalized() * minf(3.2 * d, to.length())
		parts.append([_frame(int(_t * 10.0) % 8), t])
	else:
		parts.append([_frame(-1), t])
		parts.append([_arm, t * Transform3D(Basis.from_euler(Vector3(-0.1, 0, PI - 0.55 + 0.35 * sin(_t * 7.0))), Vector3(0.18, 1.27, 0))])
#== MeshKit
var _k = Sys.m_kit()
var tag := 0.0
var detail := 1.0
var khuon := false
var dark = null
var solid = null
var near = null
var mid = null
var leaf = null
var foot = null
func clear() -> void: _k = Sys.m_kit()
func is_empty() -> bool: return Sys.m_size(_k) == 0
func tri(a, b, d, col, glow = 0.0) -> void: Sys.m_tri(self, a, b, d, col, glow)
func quad(a, b, c, d, col, glow = 0.0) -> void: Sys.m_quad(self, a, b, c, d, col, glow)
func box(xf, size, col, glow = 0.0, top = true, bottom = false, col_top = Color(0, 0, 0, 0)) -> void: Sys.m_box(self, xf, size, col, glow, top, bottom, col_top)
func boxp(c, size, col, yaw = 0.0, glow = 0.0) -> void: Sys.m_box(self, Transform3D(Basis(Vector3.UP, yaw), c), size, col, glow, true, false, Color(0, 0, 0, 0))
func prism_roof(xf, size, col) -> void:
	var h: Vector3 = size * 0.5
	var a: Vector3 = xf * Vector3(-h.x, 0, -h.z)
	var b: Vector3 = xf * Vector3(h.x, 0, -h.z)
	var cc: Vector3 = xf * Vector3(h.x, 0, h.z)
	var d: Vector3 = xf * Vector3(-h.x, 0, h.z)
	var r1: Vector3 = xf * Vector3(0, size.y, -h.z)
	var r2: Vector3 = xf * Vector3(0, size.y, h.z)
	quad(a, d, r2, r1, col)
	quad(cc, b, r1, r2, col)
	tri(b, a, r1, col.darkened(0.1))
	tri(d, cc, r2, col.darkened(0.1))
func cylinder(base, r, h, col, seg = 6, glow = 0.0) -> void: Sys.m_cylinder(self, base, r, h, col, seg, glow)
func cone(base, r, h, col, seg = 7) -> void: Sys.m_cone(self, base, r, h, col, seg)
func blob(c, r, col, glow = 0.0) -> void: sq(Transform3D(Basis(), c), Vector3(r, r, r), 1.0, col, 9 if r > 0.2 else 6, 6 if r > 0.2 else 4, glow)
func wire(a, b, sag, col, thick = 0.04, seg = 5) -> void:
	var prev: Vector3 = a
	for k in range(1, seg + 1):
		var t := float(k) / seg
		var p: Vector3 = a.lerp(b, t) - Vector3.UP * sag * 4.0 * t * (1.0 - t)
		var side: Vector3 = (p - prev).cross(Vector3.UP).normalized() * thick
		quad(prev - side, p - side, p + side, prev + side, col)
		quad(prev, p, p + Vector3.UP * thick * 1.5, prev + Vector3.UP * thick * 1.5, col)
		prev = p
func packed(): return Sys.m_copy(_k)
func low(part: String):
	var k = get(part)
	return k if k else self
func to_mesh(existing = null):
	var m = existing if existing else ArrayMesh.new()
	if not is_empty(): m.add_surface_from_arrays(3, Sys.m_copy(_k))
	return m
func quad_to(a, b, c, d, want, col, glow = 0.0) -> void:
	if (b - a).cross(d - a).dot(want) >= 0.0: quad(a, b, c, d, col, glow)
	else: quad(d, c, b, a, col, glow)
func _smooth(p0, p1, p2, n0, n1, n2, col, glow) -> void: Sys.m_smooth(self, p0, p1, p2, n0, n1, n2, col, glow)
func sq(xf, r, e, col, seg = 10, rings = 6, glow = 0.0) -> void: Sys.m_sq(self, xf, r, e, col, seg, rings, glow)
static func _pw(x: float, e: float) -> float: return signf(x) * pow(absf(x), e) if absf(x) > 1e-6 else 0.0
func limb(xf, a, b, ra, rb, col, seg = 7) -> void: Sys.m_limb(self, xf, a, b, ra, rb, col, seg)
func tube(xf, pts, rad, col, seg = 14, sub = 4, open_end = false) -> void: Sys.m_tube(self, xf, pts, rad, col, seg, sub, open_end)
func loft(xf, prof, col, seg = 12, gap = 0.0, e = 0.9, inside = false) -> void: Sys.m_loft(self, xf, prof, col, seg, gap, e, inside)
func fade(_a, _b, _c, _d, _n, _f = 0.0) -> void: pass
func pool(_p, _r, _a, _s = 1.0, _y = 0.0) -> void: pass
func cap(xf, r, line, col, seg = 12, rings = 5) -> void:
	seg = maxi(8, roundi(seg * detail))
	rings = maxi(3, roundi(rings * detail))
	var w := []
	for i in seg + 1:
		var an := TAU * i / seg - PI
		w.append(line.call(absf(an), signf(an)))
	Sys.m_cap(self, xf, r, w, col, seg, rings)
func wheel(xf, o, r, w, col, seg = 14, hub = Color("#b9bcc0")) -> void: Sys.m_wheel(self, xf, o, r, w, col, seg, hub)
func add_arrays(m, xf = Transform3D(), surf = 0) -> void:
	if surf < m._s.size(): Sys.m_add(self, m._s[surf], xf)
func push(p, n, c, u) -> void: Sys.m_push(self, p, n, c, u)
static var _den := {}
func lantern(p, r, col) -> void:
	var key: String = col.to_html() + str(detail)
	if not _den.has(key):
		var k := MeshKit.new()
		var seg := 16 if detail >= 1.0 else 10
		var pr := [[-0.78, 0.42], [-0.6, 0.78], [-0.25, 1.0], [0.25, 1.0], [0.6, 0.78], [0.78, 0.42]]
		for j in pr.size() - 1:
			for i in seg:
				var q := []
				for w in [[j, i], [j, i + 1], [j + 1, i + 1], [j + 1, i]]:
					var an: float = TAU * w[1] / seg
					var rr: float = pr[w[0]][1] * (1.0 if int(w[1]) % 2 == 0 else 0.93)
					var o := Vector3(cos(an), 0, sin(an))
					q.append([o * rr + Vector3.UP * pr[w[0]][0], (o + Vector3.UP * pr[w[0]][0]).normalized()])
				var sh: Color = col.darkened(0.14) if i % 2 == 0 else col
				k._smooth(q[0][0], q[1][0], q[2][0], q[0][1], q[1][1], q[2][1], sh, 0.9)
				k._smooth(q[0][0], q[2][0], q[3][0], q[0][1], q[2][1], q[3][1], sh, 0.9)
		var gold := Color("#d9a63a")
		k.cylinder(Vector3(0, 0.76, 0), 0.42, 0.14, gold, 8)
		k.cylinder(Vector3(0, -0.92, 0), 0.4, 0.16, gold, 8)
		k.cylinder(Vector3(0, -1.75, 0), 0.09, 0.85, Color("#c3202a"), 4)
		_den[key] = k.to_mesh()
	add_arrays(_den[key], Transform3D(Basis(Vector3.UP, p.x * 3.0).scaled(Vector3.ONE * r), p))
func card(pp, d, sz, h, r, tint, mid_y, g) -> void:
	var face: Vector3 = (d + Vector3(g.randf_range(-0.8, 0.8), g.randf_range(-0.3, 0.6), g.randf_range(-0.8, 0.8))).normalized()
	var ax := face.cross(Vector3(g.randfn(), g.randfn(), g.randfn())).normalized()
	var ay := face.cross(ax)
	var nn: Vector3 = (d + (pp - Vector3(0, mid_y - 0.12, 0)).normalized() * 0.7).normalized()
	var lc := Color(tint.lerp(Color("#a3ac58"), g.randf() * 0.4).lightened(maxf(0.0, g.randf_range(-0.1, 0.08))), clampf(0.66 + d.y * 0.32 + (pp.y - mid_y) * 1.2, 0.28, 1.0))
	var s := Vector3(1.0, r / h, 1.0)
	var u := Vector2(g.randi() % 2, g.randi() % 2) * 0.5
	var q := [pp - (ax + ay) * sz * s, pp + (ax - ay) * sz * s, pp + (ax + ay) * sz * s, pp + (ay - ax) * sz * s]
	var w := [Vector2(0.01, 0.01), Vector2(0.49, 0.01), Vector2(0.49, 0.49), Vector2(0.01, 0.49)]
	for i in [0, 1, 2, 0, 2, 3]: Sys.m_push(self, q[i], nn, lc, u + w[i])
