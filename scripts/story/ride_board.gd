class_name RideBoard
extends Node
## Bảng cuốc xe: ba chỗ, cuốc nổ dần từng cái, có đếm ngược, để lâu thì tài xế khác nhận mất.
## Khách cốt truyện đặt trước nên không mất. Chỉ tính giờ khi đang rảnh ngoài đường hoặc đang mở trang Cuốc xe.

signal changed(i: int)        # chỗ thứ i vừa đổi: có cuốc mới, mất cuốc, trống

const SLOTS := 3
const FIRST := [[2.0, 5.0], [8.0, 15.0], [16.0, 28.0]]      # giây chờ sau khi vừa rảnh
const PING_GAP := 30.0
const TAKEN := ["Tài xế khác vừa nhận", "Tài xế khác vừa nhận", "Khách hủy, đi xe nhà"]

var m: Node
var slots: Array[Dictionary] = []      # {o, left, life, wait, gone}
var rng := RandomNumberGenerator.new()
var idle_for := 0.0                    # đã chờ bao lâu mà chưa có cuốc nào
var _ping := 0.0

func _init() -> void:
	rng.randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	clear()

func clear() -> void:
	slots.clear()
	for i in SLOTS:
		slots.append({"o": {}, "left": 0.0, "life": 0.0, "gone": "", "wait": rng.randf_range(FIRST[i][0], FIRST[i][1]) * pace()})
	idle_for = 0.0
	_ping = 0.0

func offers() -> Array:
	return slots.filter(func(s): return not s.o.is_empty()).map(func(s): return s.o)

static func pace() -> float:
	## Giờ cao điểm cuốc nổ dồn dập, đêm khuya thì vắng.
	if Game.s.is_empty():
		return 1.0
	var h: float = fmod(Game.s.clock / 60.0, 24.0)
	if h >= 22.5 or h < 6.0:
		return 1.6
	return 0.65 if Game.rush_factor() >= 1.5 else 1.0

func fill() -> void:
	## Cho đầy bảng ngay (dùng khi kiểm tra và chụp hình).
	for i in SLOTS:
		if slots[i].o.is_empty():
			_arrive(i)

func hurry() -> void:
	## Có người mách khách sắp đông: các ô đang trống có cuốc sớm.
	for s in slots:
		if s.o.is_empty(): s.wait = minf(s.wait, 1.5)

func _process(delta: float) -> void:
	# ngoài đường thì main gọi tick; ở đây chỉ lo lúc đang mở trang Cuốc xe
	if m.playing and get_tree().paused and m.screens.on_rides() and m.director.state == "idle":
		tick(delta)
		if offers().is_empty():
			Game.advance(delta * Game.GAME_MIN_PER_SEC)      # ngồi chờ thì giờ vẫn trôi
		m.screens.tick_rides()

func tick(delta: float) -> void:
	_ping -= delta
	idle_for = idle_for + delta if offers().is_empty() else 0.0
	for i in SLOTS:
		var s := slots[i]
		if s.o.is_empty():
			s.wait -= delta
			if s.wait <= 0.0:
				_arrive(i)
		elif s.life > 0.0:
			s.left -= delta
			if s.left <= 0.0:
				s.o = {}
				s.gone = TAKEN[rng.randi() % TAKEN.size()]
				s.wait = rng.randf_range(5.0, 13.0) * pace()
				changed.emit(i)

func _arrive(i: int) -> void:
	var o := Story.next_offer(m.bike.position, offers())
	var s := slots[i]
	s.gone = ""
	if o.is_empty():
		s.wait = 8.0
		return
	s.o = o
	s.life = 0.0 if o.get("story", false) else rng.randf_range(35.0, 65.0)
	s.left = s.life
	changed.emit(i)
	if get_tree().paused:
		Sfx.play("ding", -12.0)
	elif _ping <= 0.0:
		_ping = PING_GAP
		m.feed.push("cuoc", "XeNhanh · cuốc mới", "%s, cách %d m, %s → %s. Nhấn P để nhận" % [
			"miễn phí" if o.get("free_ride", false) else Game.fmt_money(o.fare), away(o), o.pickup_label, o.drop_label])

func away(o: Dictionary) -> int:
	return int(round(o.pickup_pos.distance_to(m.bike.position) * 1.3 / 10.0)) * 10
