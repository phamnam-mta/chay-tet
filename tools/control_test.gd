extends Node
## Sau mọi chuyện (đón khách, tông người, tông xe, bị phạt, hết cuốc) phím lái có còn ăn không:
## godot --headless --fixed-fps 60 -- --control-test
var m: Node
var bad := 0
func key(k: int, on: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k; e.keycode = k; e.pressed = on
	Input.parse_input_event(e)
func wait(s: float) -> void: await get_tree().create_timer(s).timeout

func drives(name: String) -> void:
	## Đặt xe giữa đường trống, giữ ga và lái: phải đi được, bằng cả WASD lẫn mũi tên.
	var res: Array = []
	for ks in [[KEY_W, KEY_A], [KEY_UP, KEY_RIGHT]]:
		m.street.clear()
		m.bike.speed = 0.0
		m.bike.back_to_road()
		var p: Vector3 = m.bike.position
		var y: float = m.bike.yaw
		key(ks[0], true)
		await wait(1.0)
		key(ks[1], true)
		await wait(0.5)
		key(ks[0], false); key(ks[1], false)
		var info := "đi %.1f m, xoay %.2f, tốc %.1f, đơ %.1f, cuốc %s, bảng %s, chọn %s, đỗ %s" % [m.bike.position.distance_to(p), m.bike.yaw - y, m.bike.speed, m.bike.frozen, m.director.state, m.screens.current, m.hud.choices_open(), str(map_at())]
		if not (m.bike.position.distance_to(p) > 1.0 and absf(m.bike.yaw - y) > 0.1): print("   ", name, " phím ", ks, ": ", info)
		res.append(m.bike.position.distance_to(p) > 1.0 and absf(m.bike.yaw - y) > 0.1)
		await wait(0.2)
	var good: bool = res[0] and res[1]
	if not good: bad += 1
	print("[%s] %s  (WASD %s, mũi tên %s; khóa lái %s, tự lái %s, đang gõ %s, tạm dừng %s)" % ["đạt" if good else "HỎNG", name, res[0], res[1], not m.bike.input_enabled, m.bike.autopilot_speed, Inputs.typing, get_tree().paused])

func map_at() -> String:
	var ne: Dictionary = m.map.nearest_edge(m.bike.position, false)
	return "%s cách tim %.1f, tông %s" % [m.map.edges[ne.edge].name, ne.dist, str(m.streets._crash_cd)]

func through_panels() -> void:
	## Bấm qua mọi bảng đang mở như người chơi.
	for i in 200:
		await wait(0.1)
		if not m.screens.is_open():
			if i >= 40: return
			continue
		if m.screens.current == "room" and m.homelife.ui: m.homelife.ui._skip = true
		m.screens.finish_telling()
		var bs: Array = m.screens.root.find_children("*", "Button", true, false).filter(func(b): return not b.is_queued_for_deletion() and not b.disabled and b.is_visible_in_tree())
		if not bs.is_empty(): bs[0].pressed.emit()

func reset() -> void:
	m.hud.cancel_choices()
	m.director.cancel()
	m.bike.frozen = 0.0
	m.bike.autopilot_speed = -1.0
	m.bike.input_enabled = true
	m.streets._crash_cd = 0.0
	m.streets._pending = {}
	Inputs.typing = false

func ride() -> void:
	m._accept(Story.make_guest(m.bike.position))
	m.bike.place(m.director.ride.pickup_pos, m.bike.forward())
	await wait(3.0)

func hit() -> void:
	m.bike.back_to_road()
	m.bike.speed = 9.0
	m.streets.enabled = true
	m.streets._crash_cd = 0.0
	var p: Vector3 = m.bike.position + m.bike.forward() * 2.0
	m.street.spawn("nguoi", "cross", p, p + Vector3(5, 0, 0), 0.0)

func run() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	m.traffic.process_mode = Node.PROCESS_MODE_DISABLED
	m.bike.traffic = null
	m._menu_pause(false)
	await wait(0.5)
	await drives("mới vào")
	await ride()
	await drives("vừa đón khách (%s)" % m.director.state)
	reset()
	hit()
	await wait(3.0)
	print("   bảng: ", m.screens.current)
	await through_panels()
	await drives("tông người, xem hết bảng")
	reset()
	await ride()
	reset_keep()
	hit()
	await wait(0.6)
	m.hud.cancel_choices()
	m._start_chat()
	await wait(2.6)
	print("   ô chat lúc tông: ", m.hud.chat_open(), ", bảng ", m.screens.current)
	await through_panels()
	await drives("tông người rồi mở ô chat ngay")
	reset()
	await ride()
	reset_keep()
	m.hud.cancel_choices()
	m.director.chat_locked = false
	m._start_chat()
	await wait(0.2)
	m.director._finish()
	await through_panels()
	await drives("hết cuốc khi ô chat đang mở")
	reset()
	m._on_pulled_over("lane", 300000, ["Thử"])
	await through_panels()
	await drives("bị phạt")
	reset()
	m._accept(Story.make_guest(m.bike.position))
	m.bike.place(m.director.ride.pickup_pos, m.bike.forward())
	await wait(0.8)
	m.streets._begin("nguoi")
	await wait(2.2)
	await through_panels()
	await wait(2.0)
	await drives("tông người đúng lúc khách đang lên xe (%s)" % m.director.state)
	reset()
	m.bike.back_to_road()
	for a in [0.0, 0.5, -0.5]:      # ba người đứng im chắn ngay trước đầu xe
		var q: Vector3 = m.bike.position + m.bike.forward() * 0.85 + m.bike.forward().cross(Vector3.UP) * a * 1.4
		m.street.spawn("nguoi", "park", q, q + Vector3(5, 0, 0), 0.0)
	var p1: Vector3 = m.bike.position
	key(KEY_W, true)
	await wait(4.0)
	key(KEY_W, false)
	var far: bool = m.bike.position.distance_to(p1) > 3.0
	if not far: bad += 1
	print("[%s] bị người vây trước đầu xe, chỉ giữ ga vẫn thoát (đi %.1f m)" % ["đạt" if far else "HỎNG", m.bike.position.distance_to(p1)])
	reset()
	m.street.clear()
	for k in [KEY_S, KEY_DOWN]:      # đứng yên, bấm phanh: phải lùi được, thả ra thì đứng lại
		m.bike.back_to_road()
		await wait(0.3)
		var q: Vector3 = m.bike.position
		var f: Vector3 = m.bike.forward()
		key(k, true)
		await wait(2.0)
		key(k, false)
		await wait(0.8)
		var back: float = -(m.bike.position - q).dot(f)
		var good: bool = back > 2.0 and absf(m.bike.speed) < 0.1
		if not good: bad += 1
		print("[%s] lùi bằng %s: %.1f m" % ["đạt" if good else "HỎNG", OS.get_keycode_string(k), back])
	m.bike.back_to_road()
	m.bike.speed = 8.0
	m.bike.near_stop = true
	var q2: Vector3 = m.bike.position
	key(KEY_S, true)
	await wait(1.6)
	var ok2: bool = m.bike.speed > -0.05
	key(KEY_S, false)
	if not ok2: bad += 1
	print("[%s] phanh để đón khách không tự lùi" % ["đạt" if ok2 else "HỎNG"])
	print("KẾT QUẢ LÁI: %d hỏng" % bad)
	get_tree().quit(1 if bad else 0)

func reset_keep() -> void:
	m.bike.autopilot_speed = -1.0
	m.bike.input_enabled = true
