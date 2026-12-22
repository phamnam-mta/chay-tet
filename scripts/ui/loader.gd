class_name Loader
extends CanvasLayer
## Màn "đang tải": hiện ngay khi bấm, có thanh chạy, dựng phố từng ít một nên máy không đứng hình.
## Chạy kiểm thử không màn hình thì dựng thẳng một lượt, không chờ khung hình nào.

const TIPS := ["Dừng trong vòng sáng là khách tự lên xe.", "Mệt thì tấp vào quán trà đá ven đường, ngồi một lát là khỏe lại.",
	"Giữ S hoặc mũi tên xuống khi xe đã đứng yên để lùi.", "Nhấn N khi khách đang nói để ghi câu ấy vào sổ tay.",
	"Chạy êm vài cuốc là phố quên những lần va quệt.", "Vòng hồng bên đường là có người đang gọi bạn.", "Nhấn M để xem bản đồ lớn."]
static var _tip := -1

var busy := false
static var force := false      # để đo thử cả khi không có màn hình
var _root: Control
var _text: Label
var _tip_l: Label
var _bar: ProgressBar

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root = Control.new()
	_root.theme = UIKit.init_theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_STOP
	_root.visible = false
	add_child(_root)
	var bg := ColorRect.new()
	bg.color = Color("#150e10")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(bg)
	var v := UIKit.vbox(14)
	_root.add_child(UIKit.center(v, 520))
	var t := UIKit.label("CHẠY TẾT", 60, Color("#ff4b3e"), true)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	_text = UIKit.label("", 22)
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_text)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.max_value = 1.0
	_bar.step = 0.001
	_bar.custom_minimum_size = Vector2(520, 10)
	_bar.add_theme_stylebox_override("background", UIKit.box(Color(1, 1, 1, 0.12), 5, Color(0, 0, 0, 0), 0, 0))
	_bar.add_theme_stylebox_override("fill", UIKit.box(UIKit.GOLD, 5, Color(0, 0, 0, 0), 0, 0))
	v.add_child(_bar)
	_tip_l = UIKit.label("", 19, UIKit.MUTED)
	_tip_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_l.custom_minimum_size = Vector2(520, 60)
	_tip_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(_tip_l)

static func instant() -> bool:
	return DisplayServer.get_name() == "headless" and not force

func _input(_e: InputEvent) -> void:
	if busy:
		get_viewport().set_input_as_handled()

func begin(text: String) -> void:
	busy = true
	_tip = (_tip + 1) % TIPS.size() if _tip >= 0 else randi() % TIPS.size()
	_tip_l.text = TIPS[_tip]
	_text.text = text
	_bar.value = 0.0
	_root.modulate.a = 1.0
	_root.visible = true
	get_viewport().disable_3d = true      # cảnh phía sau đang bị che: khỏi vẽ, dành máy cho việc dựng
	for i in 2:      # chờ cho màn này hiện lên thật rồi mới làm việc nặng
		await get_tree().process_frame

func progress(v: float) -> void:
	_bar.value = maxf(_bar.value, v)

func done() -> void:
	## Cho khung cảnh mới vẽ vài hình ở phía sau (lúc này card mới nạp hình khối) rồi mới mở màn.
	progress(1.0)
	get_viewport().disable_3d = false
	for i in 3:
		await get_tree().process_frame
	busy = false
	var tw := create_tween()
	tw.tween_property(_root, "modulate:a", 0.0, 0.35)
	tw.tween_callback(func(): _root.visible = busy)

func city(c: CityBuilder, tet: TetDecor, at: Vector3, from: float = 0.0) -> void:
	## Dựng các ô phố quanh `at`, mỗi khung hình một phần.
	c.update_stream(at)
	var total := maxi(1, c.pending_count())
	# ô ở xa nhất để dành dựng nốt lúc đã vào chơi
	while c.busy_within(at, c.load_r * 0.82):
		c.build_next(40.0)
		progress(lerpf(from, 0.97, 1.0 - float(c.pending_count()) / total))
		await get_tree().process_frame
	tet.flush()
