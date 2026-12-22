class_name Effects
extends CanvasLayer
## Dòng chữ nhỏ báo hậu quả: sức, tiền nhà, tình cảm. Hiện cả khi đang ở trong phòng hay cầm điện thoại.

var _box: VBoxContainer

func _ready() -> void:
	layer = 40
	process_mode = Node.PROCESS_MODE_ALWAYS
	_box = UIKit.vbox(6)
	_box.set_anchors_preset(Control.PRESET_TOP_WIDE)
	_box.offset_top = 26
	_box.theme = UIKit.init_theme()
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_box)
	Game.effect.connect(add)

func add(text: String, good: bool) -> void:
	if _box.get_child_count() > 3:
		_box.get_child(0).free()
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UIKit.box(Color(0.08, 0.05, 0.06, 0.92), 18, UIKit.GREEN if good else UIKit.RED, 2, 10))
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var l := UIKit.label(text, 19, UIKit.GREEN if good else Color("#ff9a8a"), true)
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	p.add_child(l)
	_box.add_child(p)
	p.modulate.a = 0.0
	var tw := p.create_tween()
	tw.tween_property(p, "modulate:a", 1.0, 0.25)
	tw.tween_interval(2.8)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)
