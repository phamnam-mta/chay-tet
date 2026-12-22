class_name RoomUI
extends Control
## Đi lại trong phòng: WASD hoặc phím mũi tên để đi, E hoặc Space để làm, bấm chuột vào nhãn cũng được.

signal picked(i: int)

const REACH := 0.8

var m: Node
var spots: Array = []            # [{text, p: chỗ đặt nhãn, at: chỗ đứng, yaw, cb}]
var busy := false                # đang diễn: không đi được
var _btns: Array = []
var _goal := -1
var _stuck := 0.0
var _near := -1
var _cap: PanelContainer
var _cap_l: Label
var _ty: Typer
var _skip := false
var _opts: VBoxContainer
var _bar: ProgressBar
var _info: Label
var _hint: Label

func setup(main: Node) -> RoomUI:
	m = main
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.clear(m.screens.root)
	m.screens.root.add_child(self)
	m.screens.current = "room"
	var p := UIKit.panel(Color(0.09, 0.055, 0.065, 0.78), 16, 16)
	p.position = Vector2(26, 22)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
	var v := UIKit.vbox(4)
	p.add_child(v)
	var t := UIKit.label("Phòng 204 · " + Game.day_label(), 20, UIKit.GOLD, true)
	t.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(t)
	_info = UIKit.label("", 17)
	_info.autowrap_mode = TextServer.AUTOWRAP_OFF
	v.add_child(_info)
	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(230, 10)
	_bar.show_percentage = false
	_bar.add_theme_stylebox_override("background", UIKit.box(Color(1, 1, 1, 0.12), 5, Color(0, 0, 0, 0), 0, 0))
	_bar.add_theme_stylebox_override("fill", UIKit.box(UIKit.GREEN, 5, Color(0, 0, 0, 0), 0, 0))
	v.add_child(_bar)
	_hint = UIKit.label("WASD hoặc mũi tên: đi lại   ·   E: làm   ·   hoặc bấm chuột vào nhãn", 16, UIKit.MUTED)
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_hint.offset_top = -42
	_hint.offset_bottom = -14
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(_hint)
	_cap = UIKit.panel(Color(0.09, 0.055, 0.065, 0.86), 18, 20)
	_cap.anchor_left = 0.5
	_cap.anchor_right = 0.5
	_cap.anchor_top = 1.0
	_cap.anchor_bottom = 1.0
	_cap.offset_left = -520
	_cap.offset_right = 520
	_cap.offset_top = -60
	_cap.offset_bottom = -60
	_cap.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_cap.visible = false
	add_child(_cap)
	var cv := UIKit.vbox(10)
	_cap.add_child(cv)
	_cap_l = UIKit.label("", 22)
	_cap_l.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING
	cv.add_child(_cap_l)
	_opts = UIKit.vbox(8)
	cv.add_child(_opts)
	return self

func set_spots(list: Array) -> void:
	for b in _btns:
		b.queue_free()
	_btns.clear()
	spots = list
	_goal = -1
	_near = -1
	for i in spots.size():
		var k := i
		var b := UIKit.button(spots[i].text, func(): _go(k), 21)
		b.focus_mode = Control.FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.autowrap_mode = TextServer.AUTOWRAP_OFF
		b.add_theme_stylebox_override("normal", UIKit.box(Color(0.08, 0.05, 0.06, 0.82), 20, Color(1, 1, 1, 0.25), 2, 9))
		b.add_theme_stylebox_override("hover", UIKit.box(Color(0.5, 0.1, 0.12, 0.95), 20, UIKit.GOLD, 2, 9))
		b.custom_minimum_size = Vector2.ZERO
		b.visible = false
		add_child(b)
		move_child(b, 0)
		_btns.append(b)

func _go(i: int) -> void:
	if busy:
		return
	_goal = i
	_stuck = 0.0

func _process(delta: float) -> void:
	if m.stage.me == null:
		return
	_info.text = "%s   ·   %s" % [Game.fmt_money(Game.s.money), "Sức %d (%s)" % [int(Game.s.energy), Game.energy_word()]]
	_bar.value = Game.s.energy
	(_bar.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = Game.energy_color()
	if _ty:
		_cap_l.visible_characters = _ty.step(delta / maxf(0.05, Engine.time_scale))
	_hint.visible = not busy
	for i in _btns.size():
		var b: Button = _btns[i]
		b.visible = not busy
		if busy:
			continue
		var q: Vector2 = m.stage.screen_pos(spots[i].p) * get_viewport_rect().size / Vector2(get_viewport().get_visible_rect().size)
		b.reset_size()
		b.position = Vector2(clampf(q.x - b.size.x * 0.5, 12, size.x - b.size.x - 12), clampf(q.y - b.size.y * 0.5, 12, size.y - b.size.y - 60))
		b.modulate = UIKit.GOLD.lerp(Color.WHITE, 0.45) if i == _near else Color.WHITE
		b.text = ("[E]  " if i == _near else "") + spots[i].text
	if busy:
		return
	var me: StageActor = m.stage.me
	var dir := Vector3(Input.get_axis("steer_left", "steer_right") + Input.get_axis("arrow_left", "arrow_right"), 0, Input.get_axis("throttle", "brake") + Input.get_axis("arrow_up", "arrow_down"))
	if dir.length() > 0.2:
		_goal = -1
	elif _goal >= 0:
		dir = spots[_goal].at - me.position
		dir.y = 0.0
		_stuck += delta
		if dir.length() < 0.12 or _stuck > 3.5:
			_act(_goal)
			return
		dir = dir.normalized()
	if dir.length() > 0.2 and m.stage.sitting():
		m.stage.set_me({"pose": "stand", "anim": "stand"})
		me = m.stage.me
	if not m.stage.sitting():
		m.stage.move_me(dir, delta)
	_near = -1
	var best := REACH
	for i in spots.size():
		var d := Vector2(spots[i].at.x - me.position.x, spots[i].at.z - me.position.z).length()
		if d < best:
			best = d
			_near = i

func _act(i: int) -> void:
	_goal = -1
	busy = true
	var s: Dictionary = spots[i]
	if m.stage.sitting():
		m.stage.set_me({"pose": "stand", "anim": "stand"})
	m.stage.me.anim = "stand"
	if s.has("yaw"):
		m.stage.me.rotation.y = s.yaw
	s.cb.call()

func _unhandled_input(event: InputEvent) -> void:
	var hit: bool = event.is_action_pressed("reply_ok") or event.is_action_pressed("blink_right") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if not hit:
		return
	if busy:
		_skip = true
	elif _near >= 0 and not event is InputEventMouseButton:
		_act(_near)
	else:
		return
	get_viewport().set_input_as_handled()

# ------------------------------------------------------------------ diễn: gọi bằng await
func say(text: String, who: String = "") -> void:
	_cap_l.text = text
	_cap_l.visible_characters = 0
	_cap.visible = true
	_ty = Typer.new(text, Voice.narrate(text, who))
	_skip = false
	var left := _ty.duration + 0.7
	while left > 0.0 and not _skip and is_inside_tree():
		await get_tree().process_frame
		left -= get_process_delta_time() / maxf(0.05, Engine.time_scale)
	if _skip:
		Voice.stop_narr()
	_ty = null
	_cap_l.visible_characters = -1

func quiet() -> void:
	_cap.visible = false

func ask(text: String, options: Array) -> int:
	await say(text)
	for i in options.size():
		var k := i
		var b := UIKit.button(options[i], func(): picked.emit(k), 20)
		_opts.add_child(b)
	_cap.visible = true
	if _opts.get_child_count() > 0:
		_opts.get_child(0).grab_focus()
	var r: int = await picked
	for b in _opts.get_children():
		b.queue_free()
	_cap.visible = false
	return r

func wait(sec: float) -> void:
	_skip = false
	while sec > 0.0 and not _skip and is_inside_tree():
		await get_tree().process_frame
		sec -= get_process_delta_time()
