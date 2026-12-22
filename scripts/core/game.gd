extends Node
## Trạng thái chung của một lượt chơi: ngày giờ, tiền, sức, sao, danh tiếng,
## lời hứa, quan hệ, cờ cốt truyện, sổ tay. Lưu vào user:// (trên web là IndexedDB).

signal changed
signal toast(text: String)
signal phase_changed(day: int, phase: String)
signal money_changed(delta: int, reason: String)
signal message_in(msg: Dictionary)
signal effect(text: String, good: bool)      # báo hậu quả lên màn hình

const DAY_LABELS := ["23 tháng Chạp", "24 tháng Chạp", "25 tháng Chạp", "26 tháng Chạp", "27 tháng Chạp",
	"28 tháng Chạp", "29 tháng Chạp", "30 Tết"]
const WEEKDAYS := ["Thứ Bảy", "Chủ nhật", "Thứ Hai", "Thứ Ba", "Thứ Tư", "Thứ Năm", "Thứ Sáu", "Thứ Bảy"]
const PHASES := {
	"sang": {"name": "Sáng", "start": 6 * 60 + 30, "end": 11 * 60 + 30},
	"chieu": {"name": "Chiều", "start": 13 * 60, "end": 17 * 60 + 30},
	"toi": {"name": "Tối", "start": 18 * 60 + 30, "end": 22 * 60 + 30},
	"dem": {"name": "Đêm", "start": 1 * 60 + 30, "end": 4 * 60 + 30},
}
const PHASE_ORDER := ["sang", "chieu", "toi"]
const GAME_MIN_PER_SEC := 0.75   # 1 giây thật = 45 giây trong game
const APP_FEE := 0.2
const SAVE_PATH := "user://chaytet_save.json"
const VERSION := 1

var s := {}   # toàn bộ trạng thái lưu được
var clock_running := false
var paused := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	new_game()

func new_game(name: String = "Tùng", home: String = "Nam Định", call_idx: int = -1) -> void:
	home = Hometowns.resolve(home)
	var call: Array = Hometowns.CALLS[call_idx if call_idx >= 0 else Hometowns.default_call(home)]
	s = {
		"version": VERSION,
		"name": name,
		"home": home,                 # tên tỉnh trong Hometowns.LIST
		"mom": call[0],
		"dad": call[1],
		"day": 0,
		"phase": "sang",
		"clock": 6 * 60 + 30,
		"money": 650000,
		"rent_debt": 700000,          # phần tiền nhà còn nợ chủ trọ
		"energy": 70.0,
		"bike_hp": 100.0,             # độ bền xe: va chạm thì giảm, sửa trong mục Mua sắm
		"stars_sum": 4.6 * 20.0,      # coi như đã có 20 cuốc trước đó, trung bình 4.6
		"stars_n": 20,
		"reputation": 0,
		"rides": 0,
		"helped": 0,
		"free_rides": 0,
		"fines": 0,
		"earned_total": 0,
		"promises": {"ve": false, "qua_bo": false, "ao_em": false, "lixi": false},
		"items": [],
		"known_alleys": {},
		"regulars": {},
		"rel": {"dat": 10, "son": 10, "khoa": 0, "me": 20, "chu": 10},
		"flags": {},
		"notebook": [],
		"messages": [],
		"encounters": {},             # số lần đã gặp từng nhân vật
		"drank": false,
		"ai_turns_day": 0,
		"seed": randi(),
		"roles": {},                  # xáo vai mỗi lượt chơi
		"history": [],                # nhật ký ngắn cho phần kết
	}
	var rng := RandomNumberGenerator.new()
	rng.seed = s.seed
	s.roles = {
		"t_link": "khoa" if rng.randf() < 0.6 else "son",  # người dính tới "T."
		"liar": "dat" if rng.randf() < 0.7 else "son",      # người nói dối trong phòng
	}
	changed.emit()

# ------------------------------------------------------------------ thời gian
func day_label() -> String:
	return DAY_LABELS[clamp(s.day, 0, 7)]

func weekday() -> String:
	return WEEKDAYS[clamp(s.day, 0, 7)]

func clock_text() -> String:
	var m := int(s.clock) % (24 * 60)
	return "%02d:%02d" % [m / 60, m % 60]

func phase_name() -> String:
	return "Đêm" if s.get("night_extended", false) else PHASES[s.phase].name

func phase_end() -> int:
	var e: int = PHASES[s.phase].end
	if s.get("night_extended", false) and s.phase == "toi":
		e = 24 * 60 + 4 * 60
	return e

func minutes_left_in_phase() -> int:
	return int(phase_end() - s.clock)

func advance(minutes: float) -> void:
	s.clock += minutes
	# nhịn ăn sáng thì buổi sáng mệt nhanh hơn
	var hungry: bool = s.phase == "sang" and not s.get("ate", true)
	var was: float = s.energy
	s.energy = maxf(0.0, was - minutes * (0.085 if hungry else 0.055))
	if was >= 30.0 and s.energy < 30.0:
		effect.emit("Bạn bắt đầu mệt. Dưới 20 sức là tay lái chao, nhớ ăn hoặc nghỉ", false)
	changed.emit()

func _process(delta: float) -> void:
	if clock_running and not paused:
		advance(delta * GAME_MIN_PER_SEC)

func rush_factor() -> float:
	## 1.0 bình thường, đến ~2.2 giờ cao điểm; càng gần Tết càng đông.
	var m := int(s.clock) % (24 * 60)
	var h := m / 60.0
	var r := 1.0
	if h >= 7.0 and h < 9.0:
		r = 2.0
	elif h >= 17.0 and h < 19.0:
		r = 2.2
	elif h >= 11.0 and h < 13.0:
		r = 1.3
	elif h >= 22.0 or h < 5.0:
		r = 0.35
	return r * (1.0 + s.day * 0.06)

func is_night() -> bool:
	var h := (int(s.clock) % (24 * 60)) / 60.0
	return h >= 18.0 or h < 6.0

# ------------------------------------------------------------------ tiền
func add_money(v: int, reason: String) -> void:
	s.money += v
	if v > 0:
		s.earned_total += v
	s.tx = s.get("tx", [])
	s.tx.append({"v": v, "why": reason, "day": s.day, "clock": clock_text(), "left": s.money})
	if s.tx.size() > 40:
		s.tx.pop_front()
	money_changed.emit(v, reason)
	changed.emit()

func fmt_money(v: int) -> String:
	var neg := v < 0
	var t := str(abs(v))
	var out := ""
	var c := 0
	for i in range(t.length() - 1, -1, -1):
		out = t[i] + out
		c += 1
		if c % 3 == 0 and i > 0:
			out = "." + out
	return ("-" if neg else "") + out + "đ"

func ticket_price() -> int:
	var base: int = [420000, 450000, 480000, 520000, 580000, 650000, 750000, 0][clamp(s.day, 0, 7)]
	return int(round(base * Hometowns.ticket_mult(s.get("home", "")) / 10000.0)) * 10000

func surge() -> float:
	return 1.0 + s.day * 0.08 + (0.35 if s.get("night_extended", false) else 0.0)

# ------------------------------------------------------------------ sao, danh tiếng
func stars() -> float:
	return s.stars_sum / max(1, s.stars_n)

func add_rating(st: int) -> void:
	s.stars_sum += st
	s.stars_n += 1
	changed.emit()

func add_rep(v: int) -> void:
	s.reputation = clamp(s.reputation + v, -100, 100)

const REL_NAMES := {"dat": "Đạt", "son": "Sơn", "chu": "Cô chủ trọ"}

func add_rel(who: String, v: int) -> void:
	s.rel[who] = clamp(s.rel.get(who, 0) + v, -100, 100)
	if v != 0 and (REL_NAMES.has(who) or who == "me"):
		var n: String = REL_NAMES.get(who, str(s.mom).capitalize())
		effect.emit(n + ((" vui hơn" if who in ["me", "chu"] else " quý bạn hơn") if v > 0 else " không vui"), v > 0)

func add_energy(v: float) -> void:
	s.energy = clampf(s.energy + v, 0.0, 100.0)
	effect.emit("Sức %+d  (còn %d, %s)" % [int(v), int(s.energy), energy_word()], v > 0)
	changed.emit()

func energy_word() -> String:
	var e: float = s.energy
	return "khỏe" if e >= 55.0 else ("ổn" if e >= 30.0 else ("mệt" if e >= 20.0 else "kiệt sức"))

func energy_color() -> Color:
	return UIKit.GREEN if s.energy >= 55.0 else (UIKit.GOLD if s.energy >= 30.0 else UIKit.RED)

# ------------------------------------------------------------------ cờ, sổ tay
func flag(k: String) -> bool:
	return s.flags.get(k, false)

func set_flag(k: String, v = true) -> void:
	s.flags[k] = v
	changed.emit()

func count(k: String) -> int:
	return int(s.flags.get(k, 0))

func inc(k: String, by: int = 1) -> void:
	s.flags[k] = count(k) + by

func pin(text: String, who: String, tags: Array = []) -> bool:
	for n in s.notebook:
		if n.text == text:
			return false
	s.notebook.append({"text": text, "who": who, "day": s.day, "clock": clock_text(), "tags": tags})
	toast.emit("Đã ghi vào sổ tay")
	changed.emit()
	return true

func pinned_tags() -> Dictionary:
	var d := {}
	for n in s.notebook:
		for t in n.tags:
			d[t] = d.get(t, 0) + 1
	return d

func add_message(from: String, text: String, app: String = "tin_nha") -> void:
	s.messages.append({"from": from, "text": text, "day": s.day, "clock": clock_text(), "app": app, "read": false})
	message_in.emit(s.messages[-1])
	changed.emit()

func log_history(text: String) -> void:
	s.history.append({"day": s.day, "text": text})

func know_alley(e: int) -> bool:
	if s.known_alleys.has(str(e)):
		return false
	s.known_alleys[str(e)] = true
	changed.emit()
	return true

func known_alleys_dict() -> Dictionary:
	var d := {}
	for k in s.known_alleys:
		d[int(k)] = true
	return d

# ------------------------------------------------------------------ lưu
func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(s))

func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH)

func clear_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))

func load_save() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return false
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY or int(d.get("version", 0)) != VERSION:
		return false
	_fix_types(d)
	s = d
	changed.emit()
	return true

func export_code() -> String:
	var raw := JSON.stringify(s).to_utf8_buffer()
	var z := raw.compress(FileAccess.COMPRESSION_DEFLATE)
	return "CT1." + str(raw.size()) + "." + Marshalls.raw_to_base64(z)

func import_code(code: String) -> bool:
	var parts := code.strip_edges().split(".")
	if parts.size() != 3 or parts[0] != "CT1":
		return false
	var z := Marshalls.base64_to_raw(parts[2])
	var raw := z.decompress(int(parts[1]), FileAccess.COMPRESSION_DEFLATE)
	var d = JSON.parse_string(raw.get_string_from_utf8())
	if typeof(d) != TYPE_DICTIONARY:
		return false
	_fix_types(d)
	s = d
	save()
	changed.emit()
	return true

func _fix_types(d: Dictionary) -> void:
	# JSON đọc số nguyên thành số thực: đổi lại các trường cần là số nguyên
	for k in ["day", "money", "rent_debt", "stars_n", "reputation", "rides", "helped", "free_rides", "fines", "earned_total", "son_woken", "son_late", "banh", "rent_promise", "ai_turns_day", "seed"]:
		if d.has(k):
			d[k] = int(d[k])
	for k in d.get("rel", {}):
		d.rel[k] = int(d.rel[k])
