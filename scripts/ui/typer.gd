class_name Typer
extends RefCounted
## Chữ hiện dần từng tiếng, theo nhịp người nói: nghỉ ngắn ở dấu phẩy, nghỉ dài hơn ở cuối câu.
## Dùng chung cho phụ đề trong cuốc và các bảng dẫn chuyện.

const SPEEDS := [["Chậm", 0.7], ["Vừa (theo nhịp nói)", 1.0], ["Nhanh", 1.8], ["Hiện ngay cả câu", 0.0]]
const PER_WORD := 0.2             # giây cho một tiếng
const CFG := "user://settings.cfg"

static var speed_idx := -1

static func speed() -> float:
	if speed_idx < 0:
		speed_idx = 1
		var c := ConfigFile.new()
		if c.load(CFG) == OK:
			speed_idx = clampi(int(c.get_value("ui", "text_speed", 1)), 0, SPEEDS.size() - 1)
	return SPEEDS[speed_idx][1]

static func set_speed(i: int) -> void:
	speed_idx = i
	var c := ConfigFile.new()
	c.load(CFG)
	c.set_value("ui", "text_speed", i)
	c.save(CFG)

var ends: PackedInt32Array = []       # số ký tự hiện ra sau mỗi tiếng
var times: PackedFloat32Array = []    # lúc hiện tiếng đó
var duration := 0.0                   # tổng thời gian, kể cả tiếng cuối
var t := 0.0
var _i := 0

func _init(text: String, fit: float = 0.0) -> void:
	## fit > 0: co giãn cho khớp độ dài tệp giọng đã thu.
	var sp := speed()
	var at := 0.0
	var n := text.length()
	var i := 0
	while i < n:
		while i < n and text[i] in " \n\t":
			i += 1
		if i >= n:
			break
		var start := i
		while i < n and not (text[i] in " \n\t"):
			i += 1
		ends.append(i)
		times.append(at)
		at += PER_WORD + 0.012 * (i - start)
		var last := text[i - 1]
		if last in "”\"’)" and i - 2 >= start:
			last = text[i - 2]
		if last in ".!?…":
			at += 0.38
		elif last in ",;:":
			at += 0.17
	duration = at
	var k := 0.0
	if sp > 0.0:
		k = fit / at if fit > 0.0 and at > 0.0 else 1.0 / sp
	for j in times.size():
		times[j] *= k
	duration *= k

func step(delta: float) -> int:
	## Trả về số ký tự đang hiện, -1 khi đã hiện hết.
	t += delta
	while _i < times.size() and times[_i] <= t:
		_i += 1
	if _i >= times.size():
		return -1
	return ends[_i - 1] if _i > 0 else 0

func done() -> bool:
	return _i >= times.size()

func finish() -> void:
	t = duration
	_i = times.size()
