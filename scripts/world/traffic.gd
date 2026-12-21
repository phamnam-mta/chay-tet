class_name Traffic
extends Node3D
## Xe chạy theo làn trên đồ thị đường: xe máy, ô tô, xe buýt.
## Mỗi loại xe vẽ bằng một MultiMesh (một lệnh vẽ). Xe xa người chơi bị cất đi.
## Có đèn giao thông ở nút giao đường lớn, mật độ xe theo giờ và theo ngày.

const SPAWN_MIN := 70.0
const SPAWN_MAX := 290.0
const DESPAWN := 340.0
const LIGHT_CYCLE := 34.0
const GREEN := 14.0
const YELLOW := 3.0

var map: CityMap
var city: CityBuilder
var player: Node3D
var rng := RandomNumberGenerator.new()
var vehicles: Array[Dictionary] = []
var kinds := []            # [{mesh, mm, cap, len, radius, max_speed, weight, alley}]
var edge_load := {}        # cạnh -> số xe (để tô đỏ chỗ tắc)
var time := 0.0
var density_mult := 1.0
var light_nodes: Array[int] = []
var _light_offset := {}
var _heads := {}           # màu -> MultiMesh
var _head_slots := []      # [{node, axis, pos, yaw}]
var _last_phase_key := ""
var horn_cd := 0.0
var _mat: ShaderMaterial

func setup(m: CityMap, c: CityBuilder, p: Node3D) -> void:
	map = m
	city = c
	player = p
	rng.seed = 77
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/city.gdshader")
	_mat.set_shader_parameter("wall_tex_amount", 0.0)
	var bike_combos := [
		[Color("#1d1d1f"), Color("#2c6fbb"), Color("#f2f2f2")],
		[Color("#b3202a"), Color("#e67e22"), Color("#ffd24a")],
		[Color("#e8e6e0"), Color("#7f8c8d"), Color("#1d1d1f")],
		[Color("#2a4f9a"), Color("#c0392b"), Color("#e8e8e8")],
		[Color("#6d6f73"), Color("#16a085"), Color("#c0392b")],
		[Color("#8a1f3c"), Color("#f1c40f"), Color("#3b5998")],
	]
	for c2 in bike_combos:
		_add_kind(Models.scooter(c2[0], true, c2[1], c2[2], rng.randf() < 0.35, Color("#8e44ad")), 24, 1.8, 0.55, 11.5, 6.0, true)
	for col in [Color("#f4f4f2"), Color("#1f1f22"), Color("#a7adb3"), Color("#8b1e24")]:
		_add_kind(Models.car(col), 8, 4.4, 1.15, 12.5, 1.0, false)
	_add_kind(Models.bus_mesh(), 3, 10.8, 1.5, 10.0, 0.35, false)
	light_nodes = c.lights_nodes
	for n in light_nodes:
		_light_offset[n] = CityMap.hash01(n, 3, 9) * LIGHT_CYCLE
	_build_lights()

func _add_kind(mesh: Mesh, cap: int, length: float, radius: float, max_speed: float, weight: float, alley: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = cap
	mm.visible_instance_count = 0
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat
	add_child(mi)
	kinds.append({"mm": mm, "cap": cap, "len": length, "radius": radius, "max_speed": max_speed, "weight": weight, "alley": alley, "used": 0})

func set_night(f: float) -> void:
	_mat.set_shader_parameter("night", f)

# ------------------------------------------------------------------ đèn giao thông
func _build_lights() -> void:
	var kit := MeshKit.new()
	for n in light_nodes:
		var c: Vector3 = map.nodes[n]
		var r := city.node_radius(n)
		for e in map.adj[n]:
			var o := map.other(e, n)
			var d: Vector3 = (map.nodes[o] - c).normalized()
			var right := d.cross(Vector3.UP)
			# cột đèn ở góc bên phải của làn đi vào nút giao
			var base = c + d * (r + 0.8) - right * (CityMap.WIDTH[map.edges[e].kind] * 0.5 + 0.9)
			kit.boxp(base + Vector3.UP * 2.0, Vector3(0.16, 4.0, 0.16), Color("#3a3a3a"))
			kit.boxp(base + Vector3.UP * 4.0, Vector3(0.45, 1.25, 0.35), Color("#1b1b1b"), atan2(d.x, d.z))
			var axis := "ns" if abs(d.z) > abs(d.x) else "ew"
			_head_slots.append({"node": n, "axis": axis, "pos": base + Vector3.UP * 4.0 + d * 0.2, "yaw": atan2(d.x, d.z)})
	var mi := MeshInstance3D.new()
	mi.mesh = kit.to_mesh()
	mi.material_override = city.mat_city
	add_child(mi)
	for col in ["red", "yellow", "green"]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		var sm := SphereMesh.new()
		sm.radius = 0.16
		sm.height = 0.32
		sm.radial_segments = 8
		sm.rings = 4
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = {"red": Color(2.2, 0.15, 0.1), "yellow": Color(2.0, 1.4, 0.1), "green": Color(0.2, 2.0, 0.6)}[col]
		sm.material = m
		mm.mesh = sm
		mm.instance_count = _head_slots.size()
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mmi)
		_heads[col] = mm

func light_state(n: int, approach_dir: Vector3) -> String:
	## Trạng thái đèn cho xe đi vào nút n theo hướng approach_dir.
	if not _light_offset.has(n):
		return "none"
	var t := fmod(time + _light_offset[n], LIGHT_CYCLE)
	var ns_phase := t < GREEN + YELLOW
	var axis_ns: bool = abs(approach_dir.z) > abs(approach_dir.x)
	var local := t if ns_phase else t - (GREEN + YELLOW)
	var mine := ns_phase == axis_ns
	if not mine:
		return "red"
	return "green" if local < GREEN else "yellow"

func _update_light_visuals() -> void:
	var key := str(int(time * 2.0))
	if key == _last_phase_key:
		return
	_last_phase_key = key
	var hidden := Transform3D(Basis().scaled(Vector3.ZERO), Vector3(0, -50, 0))
	for i in _head_slots.size():
		var h: Dictionary = _head_slots[i]
		# hướng đi vào nút = ngược hướng từ nút ra cột đèn
		var dir := Vector3(sin(h.yaw), 0, cos(h.yaw)) * -1.0
		var st := light_state(h.node, dir)
		for col in _heads:
			var y = {"red": 0.38, "yellow": 0.0, "green": -0.38}[col]
			var xf := Transform3D(Basis(), h.pos + Vector3.UP * y) if col == st else hidden
			_heads[col].set_instance_transform(i, xf)

# ------------------------------------------------------------------ xe
func target_count() -> int:
	var r: float = Game.rush_factor()
	return int(clamp(26.0 * r * density_mult, 10.0, 72.0))

func _pick_kind() -> int:
	var total := 0.0
	for k in kinds:
		if k.used < k.cap:
			total += k.weight
	var x := rng.randf() * total
	for i in kinds.size():
		var k: Dictionary = kinds[i]
		if k.used >= k.cap:
			continue
		x -= k.weight
		if x <= 0.0:
			return i
	return -1

func _spawn() -> void:
	var ki := _pick_kind()
	if ki < 0:
		return
	var kd: Dictionary = kinds[ki]
	for attempt in 8:
		var a := rng.randf() * TAU
		var d := rng.randf_range(SPAWN_MIN, SPAWN_MAX)
		var p := player.position + Vector3(cos(a) * d, 0, sin(a) * d)
		var ne := map.nearest_edge(p)
		if ne.edge < 0 or ne.dist > 40.0:
			continue
		var e: int = ne.edge
		var ed: Dictionary = map.edges[e]
		if ed.kind == CityMap.Kind.ALLEY and not kd.alley:
			continue
		var from: int = ed.a if rng.randf() < 0.5 else ed.b
		if not map.can_travel(e, from):
			from = map.other(e, from)
		var half: float = CityMap.WIDTH[ed.kind] * 0.5
		var lane: float
		if kd.alley:
			lane = rng.randf_range(0.2, 0.9) * half
		else:
			lane = half * (0.45 if ed.kind != CityMap.Kind.MAIN else rng.randf_range(0.3, 0.65))
		if ed.oneway != 0:
			lane = rng.randf_range(-0.8, 0.8) * half
		var v := {"kind": ki, "e": e, "from": from, "s": ne.t * ed.len if from == ed.a else (1.0 - ne.t) * ed.len,
			"lane": lane, "speed": 0.0, "vmax": kd.max_speed * rng.randf_range(0.8, 1.1), "len": kd.len,
			"radius": kd.radius, "yaw": 0.0, "pos": Vector3.ZERO, "blocked": 0.0, "stopline": false}
		_place(v)
		# tránh đè lên xe khác và người chơi
		if v.pos.distance_to(player.position) < 25.0:
			continue
		var clash := false
		for o in vehicles:
			if o.pos.distance_to(v.pos) < 4.0:
				clash = true
				break
		if clash:
			continue
		v.yaw = v.target_yaw
		vehicles.append(v)
		kd.used += 1
		return

func _place(v: Dictionary) -> void:
	var ed: Dictionary = map.edges[v.e]
	var to := map.other(v.e, v.from)
	var a: Vector3 = map.nodes[v.from]
	var b: Vector3 = map.nodes[to]
	var dir := (b - a).normalized()
	var right := dir.cross(Vector3.UP)
	v.pos = a + dir * v.s + right * v.lane
	v.dir = dir
	v.to = to
	v.target_yaw = atan2(dir.x, dir.z)

func _choose_next(v: Dictionary) -> bool:
	var at: int = v.to
	var opts: Array = []
	var weights: Array = []
	var kd: Dictionary = kinds[v.kind]
	for e in map.adj[at]:
		if e == v.e and map.degree(at) > 1:
			continue
		var ed: Dictionary = map.edges[e]
		if ed.kind == CityMap.Kind.ALLEY and not kd.alley:
			continue
		if not map.can_travel(e, at):
			continue
		opts.append(e)
		weights.append(3.0 if ed.kind == CityMap.Kind.MAIN else (0.4 if ed.kind == CityMap.Kind.ALLEY else 1.0))
	if opts.is_empty():
		return false
	var total := 0.0
	for w in weights:
		total += w
	var x := rng.randf() * total
	var pick: int = opts[0]
	for i in opts.size():
		x -= weights[i]
		if x <= 0.0:
			pick = opts[i]
			break
	var old_half: float = CityMap.WIDTH[map.edges[v.e].kind] * 0.5
	var nh: float = CityMap.WIDTH[map.edges[pick].kind] * 0.5
	v.lane = clamp(v.lane / max(0.1, old_half) * nh, -nh * 0.9, nh * 0.9)
	if not kd.alley:
		v.lane = abs(v.lane) if map.edges[pick].oneway == 0 else v.lane
	v.e = pick
	v.from = at
	v.s = 0.0
	v.stopline = false
	return true

func _process(delta: float) -> void:
	if map == null:
		return
	time += delta
	_update_light_visuals()
	horn_cd -= delta
	# sinh và cất xe
	var want := target_count()
	var spawned := 0
	while vehicles.size() < want and spawned < 3:
		_spawn()
		spawned += 1
	var keep: Array[Dictionary] = []
	for v in vehicles:
		if v.pos.distance_to(player.position) > DESPAWN:
			kinds[v.kind].used -= 1
		else:
			keep.append(v)
	vehicles = keep
	# nhóm xe theo (cạnh, hướng) để tìm xe phía trước
	var groups := {}
	edge_load.clear()
	for v in vehicles:
		var key: int = v.e * 2 + (0 if v.from == map.edges[v.e].a else 1)
		if not groups.has(key):
			groups[key] = []
		groups[key].append(v)
		edge_load[v.e] = edge_load.get(v.e, 0) + 1
	var rush: float = Game.rush_factor()
	var slow: float = clamp(1.25 - rush * 0.28, 0.45, 1.0)
	for v in vehicles:
		var ed: Dictionary = map.edges[v.e]
		var len: float = ed.len
		var desired: float = v.vmax * (slow if ed.kind == CityMap.Kind.MAIN else 0.85)
		if ed.kind == CityMap.Kind.ALLEY:
			desired = min(desired, 5.5)
		# đèn đỏ
		var stop_at := INF
		var r := city.node_radius(v.to)
		var st := light_state(v.to, v.dir)
		if st == "red" or (st == "yellow" and len - v.s > r + 6.0):
			stop_at = len - r - 1.5
		# xe phía trước cùng chiều
		var key: int = v.e * 2 + (0 if v.from == ed.a else 1)
		for o in groups.get(key, []):
			if o == v:
				continue
			var gap: float = o.s - v.s
			if gap > 0.0 and gap < 18.0 and abs(o.lane - v.lane) < (o.radius + v.radius + 0.25):
				stop_at = min(stop_at, v.s + gap - (o.len + v.len) * 0.5 - 1.2)
		# người chơi phía trước
		var to_p: Vector3 = player.position - v.pos
		var fwd_d := to_p.dot(v.dir)
		var lat_d: float = abs(to_p.dot(v.dir.cross(Vector3.UP)))
		if fwd_d > 0.0 and fwd_d < 14.0 and lat_d < v.radius + 0.9:
			stop_at = min(stop_at, v.s + fwd_d - v.len * 0.5 - 1.6)
			v.blocked += delta
			if v.blocked > 1.6 and horn_cd <= 0.0 and fwd_d < 9.0:
				horn_cd = 4.0
				v.blocked = 0.0
				Sfx.play("horn", -16.0 - fwd_d, rng.randf_range(0.8, 1.2))
		else:
			v.blocked = 0.0
		var target_v := desired
		if stop_at != INF:
			var dist_to_stop: float = stop_at - v.s
			target_v = min(target_v, max(0.0, sqrt(max(0.0, 2.0 * 4.5 * dist_to_stop))))
			if dist_to_stop < 0.3:
				target_v = 0.0
		v.speed = move_toward(v.speed, target_v, (3.0 if target_v > v.speed else 7.0) * delta)
		v.s += v.speed * delta
		if v.s >= len:
			var over: float = v.s - len
			if _choose_next(v):
				v.s = over
			else:
				v.s = len
				v.speed = 0.0
		_place(v)
		v.yaw = lerp_angle(v.yaw, v.target_yaw, 1.0 - exp(-delta * 7.0))
	# cập nhật MultiMesh
	var counts := []
	counts.resize(kinds.size())
	counts.fill(0)
	for v in vehicles:
		var kd: Dictionary = kinds[v.kind]
		var i: int = counts[v.kind]
		counts[v.kind] = i + 1
		kd.mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, v.yaw), v.pos))
	for i in kinds.size():
		kinds[i].mm.visible_instance_count = counts[i]

func push_player(p: Vector3, fwd: Vector3, speed: float) -> Dictionary:
	## Va chạm đơn giản giữa xe người chơi (hình tròn) và xe khác (hình viên thuốc).
	var res := {"hit": false, "pos": p}
	for v in vehicles:
		var d: Vector3 = p - v.pos
		if d.length_squared() > 64.0:
			continue
		var along: float = clamp(d.dot(v.dir), -v.len * 0.5 + v.radius, v.len * 0.5 - v.radius)
		var closest: Vector3 = v.pos + v.dir * along
		var off: Vector3 = p - closest
		off.y = 0
		var min_d: float = v.radius + 0.42
		if off.length() < min_d:
			var n := off.normalized() if off.length() > 0.01 else -fwd
			p = closest + n * min_d
			res.hit = true
			res.pos = p
	return res

func congestion(e: int) -> float:
	## 0..1: mức đông của cạnh, dùng để tô bản đồ và tính tuyến tránh tắc.
	var ed: Dictionary = map.edges[e]
	var base: float = clamp((Game.rush_factor() - 1.0) * 0.45, 0.0, 0.7) if ed.kind == CityMap.Kind.MAIN else 0.0
	var load: float = edge_load.get(e, 0) / max(1.0, ed.len / 25.0)
	return clamp(base + load * 0.6, 0.0, 1.0)

func vehicles_near(p: Vector3, r: float) -> int:
	var c := 0
	for v in vehicles:
		if v.pos.distance_to(p) < r:
			c += 1
	return c
