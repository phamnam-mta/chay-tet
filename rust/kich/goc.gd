#== RefCounted
#== Resource
var path := ""
#== Font
extends Resource
var id := 0
var fallbacks := []
#== FontFile
extends Font
#== Node
signal tree_exited
signal ready
const PROCESS_MODE_INHERIT := 0
const PROCESS_MODE_PAUSABLE := 1
const PROCESS_MODE_WHEN_PAUSED := 2
const PROCESS_MODE_ALWAYS := 3
const PROCESS_MODE_DISABLED := 4
var name := ""
var process_mode := 0
var _up = null
var _ch := []
var _in := false
var _q := false
func get_parent(): return _up
func get_children() -> Array: return _ch.filter(func(c): return not c._q) if _ch.any(func(c): return c._q) else _ch.duplicate()
func get_child(i): return _ch[i]
func get_child_count() -> int: return _ch.size()
func get_index() -> int: return _up._ch.find(self) if _up else 0
func add_child(c) -> void:
	c._up = self
	_ch.append(c)
	if _in: c._enter_()
func _enter_() -> void:
	if _in: return
	_in = true
	for c in _ch.duplicate(): c._enter_()
	if has_method("_ready"): call("_ready")
func remove_child(c) -> void:
	_ch.erase(c)
	c._up = null
	c._leave_()
func _leave_() -> void:
	_in = false
	for c in _ch: c._leave_()
func move_child(c, i: int) -> void:
	_ch.erase(c)
	_ch.insert(i if i >= 0 else _ch.size(), c)
func queue_free() -> void:
	if _q: return
	_q = true
	SceneTree._dead.append(self)
func free() -> void:
	_q = true
	if _up: _up._ch.erase(self)
	_drop_()
func _drop_() -> void:
	for c in _ch: c._drop_()
	_in = false
	kill()
func is_queued_for_deletion() -> bool: return _q
func is_inside_tree() -> bool: return _in
func get_tree(): return SceneTree
func get_viewport(): return Viewport
func get_viewport_rect(): return Viewport.get_visible_rect()
func get_process_delta_time() -> float: return SceneTree.dt
func create_tween():
	var t := Tween.new()
	t._own = self
	SceneTree._tweens.append(t)
	return t
func add_to_group(_g, _p = false) -> void: pass
func get_node_or_null(n):
	var p := str(n)
	for c in _ch:
		if c.name == p: return c
	return null
func get_node(n): return get_node_or_null(n)
func find_children(_pat: String, type: String = "", _r := true, _o := true) -> Array:
	var out := []
	for c in _ch:
		if type == "" or c.is_class(type): out.append(c)
		out.append_array(c.find_children(_pat, type))
	return out
func set_process(_b) -> void: pass
func set_process_unhandled_input(_b) -> void: pass
#== SceneTree_
signal process_frame
var paused := false
var root = null
var dt := 0.016
var _dead := []
var _tweens := []
var _timers := []
var reload := false
func create_timer(sec: float, always: bool = true, _phys: bool = false, real: bool = false):
	var t := Timer_.new()
	t.left = sec
	t.always = always
	t.real = real
	_timers.append(t)
	return t
func quit() -> void: Sys.quit()
func reload_current_scene() -> void: reload = true
func get_nodes_in_group(_g) -> Array: return []
func _reap() -> void:
	while not _dead.is_empty():
		var l := _dead
		_dead = []
		for n in l:
			if n._up: n._up._ch.erase(n)
			n._drop_()
func _late(d: float, real: float) -> void:
	for t in _timers.duplicate():
		if paused and not t.always: continue
		t.left -= real if t.real else d
		if t.left <= 0.0:
			_timers.erase(t)
			t.timeout.emit()
	for t in _tweens.duplicate():
		if not t.valid or not is_instance_valid(t._own) or not t._own._in:
			_tweens.erase(t)
			continue
		if paused and not t._own._can_(): continue
		if not t._step(d): _tweens.erase(t)
	_reap()
#== Timer_
signal timeout
var left := 0.0
var time_left := 0.0
var always := true
var real := false
#== Tween
signal finished
const TRANS_LINEAR := 0
const TRANS_SINE := 1
const TRANS_QUINT := 2
const TRANS_QUART := 3
const TRANS_QUAD := 4
const TRANS_EXPO := 5
const TRANS_ELASTIC := 6
const TRANS_CUBIC := 7
const TRANS_CIRC := 8
const TRANS_BOUNCE := 9
const TRANS_BACK := 10
const EASE_IN := 0
const EASE_OUT := 1
const EASE_IN_OUT := 2
var valid := true
var _own = null
var _st := []
var _i := 0
var _par := false
var _all := false
var _loops := 1
var _tr := 0
var _es := 2
func _add(o):
	if _st.is_empty() or not (_par or _all): _st.append([o])
	else: _st[-1].append(o)
	_par = false
	return o
func tween_property(o, path, to, dur: float): return _add(_mk(0, o, path, to, dur))
func tween_method(f, from, to, dur: float):
	var t = _mk(1, f, "", to, dur)
	t.a = from
	return _add(t)
func tween_interval(dur: float): return _add(_mk(2, null, "", null, dur))
func tween_callback(f): return _add(_mk(3, f, "", null, 0.0))
func _mk(k: int, o, path, to, dur: float):
	var t := Tweener.new()
	t.k = k; t.o = o; t.p = str(path); t.b = to; t.dur = dur; t.tr = _tr; t.es = _es
	return t
func parallel():
	_par = true
	return self
func chain(): return self
func set_parallel(b := true):
	_all = b
	return self
func set_loops(n := 0):
	_loops = n if n > 0 else 1 << 30
	return self
func set_trans(t):
	_tr = t
	return self
func set_ease(t):
	_es = t
	return self
func set_ignore_time_scale(_b := true): return self
func set_pause_mode(_m): return self
func set_process_mode(_m): return self
func kill() -> void: valid = false
func is_valid() -> bool: return valid
func is_running() -> bool: return valid
func custom_step(d: float): return _step(d)
func _step(d: float) -> bool:
	if not valid: return false
	while _i < _st.size():
		var busy := false
		var over := d
		for t in _st[_i]:
			var r: float = t.step(d)
			if not valid: return false
			if r < 0.0: busy = true
			else: over = minf(over, r)
		if busy: return true
		_i += 1
		d = over
		if _i >= _st.size() and _loops > 1:
			_loops -= 1
			_i = 0
			for g in _st:
				for t in g: t.reset()
			if d <= 0.0: return true
	valid = false
	finished.emit()
	return false
#== Tweener
var k := 0
var o = null
var p := ""
var a = null
var b = null
var dur := 0.0
var dl := 0.0
var t := 0.0
var tr := 0
var es := 2
var on := false
var fin := false
var rel := false
func set_trans(x):
	tr = x
	return self
func set_ease(x):
	es = x
	return self
func set_delay(x: float):
	dl = x
	return self
func from(x):
	a = x
	return self
func as_relative():
	rel = true
	return self
func reset() -> void:
	t = 0.0
	fin = false
	on = false
	if k == 0: a = null
func step(d: float) -> float:
	if fin: return d
	t += d
	if t < dl: return -1.0
	if k == 3:
		fin = true
		o.call()
		return t - dl
	if k == 0 and (o == null or not is_instance_valid(o)):
		fin = true
		return d
	if not on:
		on = true
		if k == 0:
			if a == null: a = o.get_indexed(p)
			if rel: b = a + b
	var u := 1.0 if dur <= 0.0 else clampf((t - dl) / dur, 0.0, 1.0)
	if k != 2:
		var v = Sys.mix(a, b, Sys.ease(u, tr, es))
		if k == 0: o.set_indexed(p, v)
		else: o.call(v)
	if u >= 1.0:
		fin = true
		return maxf(0.0, t - dl - dur)
	return -1.0
#== Viewport_
var size := Vector2(1920, 1080)
var cam = null
var focus = null
var handled := false
var disable_3d := false
var mouse := Vector2.ZERO
func get_visible_rect(): return Rect2(Vector2.ZERO, size)
func get_camera_3d(): return cam
func set_input_as_handled() -> void: handled = true
func gui_get_focus_owner(): return focus if focus and is_instance_valid(focus) and focus._in else null
func gui_release_focus() -> void: focus = null
func get_mouse_position(): return mouse
#== CanvasLayer
extends Node
var layer := 1
var visible := true
var offset := Vector2.ZERO
func hide() -> void: visible = false
func show() -> void: visible = true
#== CanvasItem
extends Node
signal draw
signal visibility_changed
var visible := true
var modulate := Color(1, 1, 1, 1)
var self_modulate := Color(1, 1, 1, 1)
var z_index := 0
var rotation := 0.0
var scale := Vector2(1, 1)
func hide() -> void: visible = false
func show() -> void: visible = true
var _rd := true
func queue_redraw() -> void: _rd = true
func is_visible_in_tree() -> bool:
	var n = self
	while n:
		if (n is CanvasItem or n is CanvasLayer) and not n.visible: return false
		n = n._up
	return _in
func draw_line(a, b, c, w = 1.0, _aa = false) -> void: Sys.g_line(a, b, c, w)
func draw_rect(r, c, filled = true, w = 1.0) -> void: Sys.g_rect(r, c, filled, w)
func draw_circle(p, r, c, _f = true, _w = -1.0, _a = false) -> void: Sys.g_circle(p, r, c)
func draw_arc(p, r, a, b, n, c, w = 1.0, _aa = false) -> void: Sys.g_arc(p, r, a, b, n, c, w)
func draw_colored_polygon(pts, c) -> void: Sys.g_poly(pts, c)
func draw_polyline(pts, c, w = 1.0, _aa = false) -> void: Sys.g_pline(pts, c, w)
func draw_string(f, p, t, al = 0, w = -1.0, s = 16, c = Color(1, 1, 1, 1)) -> void: Sys.g_text(f, p, t, al, w, s, c)
func draw_string_outline(f, p, t, al = 0, w = -1.0, s = 16, o = 1, c = Color(1, 1, 1, 1)) -> void: Sys.g_textline(f, p, t, al, w, s, o, c)
func draw_style_box(b, r) -> void: Sys.g_box(b, r)
#== Node2D
extends CanvasItem
var position := Vector2.ZERO
#== Control
extends CanvasItem
signal resized
signal gui_input(e)
signal mouse_entered
signal mouse_exited
signal focus_entered
signal focus_exited
signal minimum_size_changed
const PRESET_TOP_LEFT := 0
const PRESET_TOP_RIGHT := 1
const PRESET_BOTTOM_LEFT := 2
const PRESET_BOTTOM_RIGHT := 3
const PRESET_CENTER_LEFT := 4
const PRESET_CENTER_TOP := 5
const PRESET_CENTER_RIGHT := 6
const PRESET_CENTER_BOTTOM := 7
const PRESET_CENTER := 8
const PRESET_LEFT_WIDE := 9
const PRESET_TOP_WIDE := 10
const PRESET_RIGHT_WIDE := 11
const PRESET_BOTTOM_WIDE := 12
const PRESET_VCENTER_WIDE := 13
const PRESET_HCENTER_WIDE := 14
const PRESET_FULL_RECT := 15
const MOUSE_FILTER_STOP := 0
const MOUSE_FILTER_PASS := 1
const MOUSE_FILTER_IGNORE := 2
const GROW_DIRECTION_BEGIN := 0
const GROW_DIRECTION_END := 1
const GROW_DIRECTION_BOTH := 2
const FOCUS_NONE := 0
const FOCUS_CLICK := 1
const FOCUS_ALL := 2
const SIZE_SHRINK_BEGIN := 0
const SIZE_FILL := 1
const SIZE_EXPAND := 2
const SIZE_EXPAND_FILL := 3
const SIZE_SHRINK_CENTER := 4
const SIZE_SHRINK_END := 8
const CURSOR_POINTING_HAND := 2
var _p := Vector2.ZERO
var _s := Vector2.ZERO
var _g := Vector2.ZERO
var _th := {}
var _hov := false
var anchor_left := 0.0
var anchor_top := 0.0
var anchor_right := 0.0
var anchor_bottom := 0.0
var offset_left := 0.0
var offset_top := 0.0
var offset_right := 0.0
var offset_bottom := 0.0
var custom_minimum_size := Vector2.ZERO
var size_flags_horizontal := 1
var size_flags_vertical := 1
var size_flags_stretch_ratio := 1.0
var grow_horizontal := 1
var grow_vertical := 1
var mouse_filter := 0
var focus_mode := 0
var clip_contents := false
var pivot_offset := Vector2.ZERO
var theme = null
var tooltip_text := ""
var mouse_default_cursor_shape := 0
func set_anchors_preset(p: int, _k := false) -> void:
	var a: Array = [[0, 0, 0, 0], [1, 0, 1, 0], [0, 1, 0, 1], [1, 1, 1, 1], [0, 0.5, 0, 0.5], [0.5, 0, 0.5, 0], [1, 0.5, 1, 0.5], [0.5, 1, 0.5, 1], [0.5, 0.5, 0.5, 0.5], [0, 0, 0, 1], [0, 0, 1, 0], [1, 0, 1, 1], [0, 1, 1, 1], [0.5, 0, 0.5, 1], [0, 0.5, 1, 0.5], [0, 0, 1, 1]][p]
	anchor_left = float(a[0]); anchor_top = float(a[1]); anchor_right = float(a[2]); anchor_bottom = float(a[3])
func set_anchors_and_offsets_preset(p: int, _k := 0, m := 0) -> void:
	set_anchors_preset(p)
	offset_left = m; offset_top = m; offset_right = -m; offset_bottom = -m
func add_theme_font_size_override(n, v) -> void: _th[n] = v
func add_theme_color_override(n, v) -> void: _th[n] = v
func add_theme_font_override(n, v) -> void: _th[n] = v
func add_theme_constant_override(n, v) -> void: _th[n] = v
func add_theme_stylebox_override(n, v) -> void: _th[n] = v
func remove_theme_font_size_override(n) -> void: _th.erase(n)
func remove_theme_color_override(n) -> void: _th.erase(n)
func get_theme_stylebox(n):
	if _th.has(n): return _th[n]
	return UIKit.init_theme().find(n, self)
func grab_focus() -> void:
	var f = Viewport.focus
	if f == self: return
	Viewport.focus = self
	if f and is_instance_valid(f): f.focus_exited.emit()
	focus_entered.emit()
func release_focus() -> void:
	if Viewport.focus == self: Viewport.focus = null
func has_focus() -> bool: return Viewport.focus == self
func get_minimum_size(): return Sys.min_size(self)
func get_combined_minimum_size(): return Sys.min_size(self)
func reset_size() -> void: set("size", Vector2.ZERO)
func get_global_rect(): return Rect2(_g, _s)
func get_rect(): return Rect2(_p, _s)
func get_local_mouse_position(): return Viewport.mouse - _g
#== ColorRect
extends Control
var color := Color(1, 1, 1, 1)
#== TextureRect
extends Control
var texture = null
var expand_mode := 0
var stretch_mode := 0
#== Label
extends Control
var text := ""
var autowrap_mode := 0
var horizontal_alignment := 0
var vertical_alignment := 0
var visible_characters := -1
var visible_ratio := 1.0
var visible_characters_behavior := 0
var clip_text := false
var text_overrun_behavior := 0
var max_lines_visible := -1
var uppercase := false
var _i_ = _set0()
func _set0(): mouse_filter = 2; size_flags_vertical = 4; return null
#== RichTextLabel
extends Label
var bbcode_enabled := false
var fit_content := false
var scroll_active := true
var _i2 = _set1()
func _set1(): autowrap_mode = 3; return null
#== BaseButton
extends Control
signal pressed
signal toggled(on)
signal button_down
signal button_up
var disabled := false
var toggle_mode := false
var button_pressed := false
var button_group = null
var _dn := false
var _i_ = _set0()
func _set0(): focus_mode = 2; return null
func set_pressed_no_signal(b: bool) -> void: button_pressed = b
func _click_() -> void:
	if disabled: return
	if toggle_mode or self is CheckButton:
		button_pressed = not button_pressed
		toggled.emit(button_pressed)
	pressed.emit()
#== Button
extends BaseButton
var text := ""
var alignment := 1
var autowrap_mode := 0
var clip_text := false
var icon = null
var flat := false
var text_overrun_behavior := 0
#== CheckButton
extends Button
var _i3 = _set2()
func _set2(): alignment = 0; return null
#== OptionButton
extends Button
signal item_selected(i)
var _items := []
var selected := -1
var _open := false
func add_item(t: String, _id := -1) -> void:
	_items.append(t)
	if selected < 0: select(0)
func select(i: int) -> void:
	selected = i
	text = _items[i] if i >= 0 and i < _items.size() else ""
func set_item_disabled(_i, _b) -> void: pass
func get_item_text(i): return _items[i]
func get_item_count() -> int: return _items.size()
var item_count := 0
func clear() -> void: _items.clear(); selected = -1; text = ""
func _click_() -> void: _open = not _open
func _choose_(i: int) -> void:
	_open = false
	select(i)
	item_selected.emit(i)
#== LineEdit
extends Control
signal text_submitted(t)
signal text_changed(t)
var text := ""
var placeholder_text := ""
var max_length := 0
var editable := true
var caret_column := 0
var alignment := 0
var secret := false
var clear_button_enabled := false
var _i_ = _set0()
func _set0(): focus_mode = 2; return null
func clear() -> void: text = ""
func select_all() -> void: pass
#== TextEdit
extends LineEdit
const LINE_WRAPPING_BOUNDARY := 1
var wrap_mode := 0
#== Range
extends Control
signal value_changed(v)
var min_value := 0.0
var max_value := 100.0
var step := 1.0
var value := 0.0
func set_value_no_signal(v) -> void: value = v
#== ProgressBar
extends Range
var show_percentage := true
#== HSlider
extends Range
var _i_ = _set0()
func _set0(): focus_mode = 2; return null
#== Container
extends Control
#== PanelContainer
extends Container
#== Panel
extends Control
#== MarginContainer
extends Container
#== CenterContainer
extends Container
#== BoxContainer
extends Container
const ALIGNMENT_BEGIN := 0
const ALIGNMENT_CENTER := 1
const ALIGNMENT_END := 2
var alignment := 0
#== VBoxContainer
extends BoxContainer
#== HBoxContainer
extends BoxContainer
#== GridContainer
extends Container
var columns := 1
#== ScrollContainer
extends Container
const SCROLL_MODE_DISABLED := 0
const SCROLL_MODE_AUTO := 1
var scroll_vertical := 0
var scroll_horizontal := 0
var horizontal_scroll_mode := 1
var vertical_scroll_mode := 1
var follow_focus := false
var _max := 0.0
func ensure_control_visible(c) -> void: Sys.scroll_to(self, c)
#== HSeparator
extends Control
#== VSeparator
extends Control
#== StyleBox
var content_margin_left := -1.0
var content_margin_right := -1.0
var content_margin_top := -1.0
var content_margin_bottom := -1.0
#== StyleBoxEmpty
extends StyleBox
#== StyleBoxFlat
extends StyleBox
var bg_color := Color(0.6, 0.6, 0.6, 1)
var border_color := Color(0.8, 0.8, 0.8, 1)
var draw_center := true
var shadow_color := Color(0, 0, 0, 0.6)
var shadow_size := 0
var shadow_offset := Vector2.ZERO
var anti_aliasing := true
var _r := 0
var _b := 0
func set_corner_radius_all(r) -> void: _r = r
func set_border_width_all(b) -> void: _b = b
func set_content_margin_all(b) -> void: content_margin_left = b; content_margin_right = b; content_margin_top = b; content_margin_bottom = b
#== Theme
var default_font = null
var default_font_size := 16
var _c := {}
func set_color(n, t, v) -> void: _c[t + "/" + n] = v
func set_stylebox(n, t, v) -> void: _c[t + "/" + n] = v
func set_constant(n, t, v) -> void: _c[t + "/" + n] = v
func set_font(n, t, v) -> void: _c[t + "/" + n] = v
func set_font_size(n, t, v) -> void: _c[t + "/" + n] = v
func find(n, o):
	for t in ["OptionButton", "CheckButton", "Button", "TextEdit", "LineEdit", "PanelContainer", "RichTextLabel", "Label"]:
		if o.is_class(t) and _c.has(t + "/" + n): return _c[t + "/" + n]
	return null
#== TextServer
const AUTOWRAP_OFF := 0
const AUTOWRAP_ARBITRARY := 1
const AUTOWRAP_WORD := 2
const AUTOWRAP_WORD_SMART := 3
const OVERRUN_TRIM_ELLIPSIS := 3
const VC_CHARS_AFTER_SHAPING := 1
#== InputEvent
func is_action_pressed(a: String, _echo := false) -> bool: return false
func is_action_released(_a) -> bool: return false
#== InputEventKey
extends InputEvent
var keycode := 0
var physical_keycode := 0
var unicode := 0
var pressed := false
var echo := false
func is_action_pressed(a: String, _echo := false) -> bool: return pressed and not echo and Input.has_key(a, physical_keycode)
#== InputEventMouse
extends InputEvent
var position := Vector2.ZERO
#== InputEventMouseButton
extends InputEventMouse
var button_index := 0
var pressed := false
var double_click := false
#== InputEventMouseMotion
extends InputEventMouse
var relative := Vector2.ZERO
#== InputEventJoypadButton
extends InputEvent
var button_index := 0
var pressed := false
#== InputEventJoypadMotion
extends InputEvent
var axis := 0
var axis_value := 0.0
#== Input_
var keys := {}
var map := {}
func has_key(a: String, k: int) -> bool: return map.has(a) and k in map[a]
func is_action_pressed(a: String) -> bool:
	for k in map.get(a, []):
		if keys.has(k): return true
	return false
func is_physical_key_pressed(k: int) -> bool: return keys.has(k)
func is_key_pressed(k: int) -> bool: return keys.has(k)
func get_action_strength(a: String) -> float: return 1.0 if is_action_pressed(a) else 0.0
func get_axis(a: String, b: String) -> float: return get_action_strength(b) - get_action_strength(a)
func is_mouse_button_pressed(_b) -> bool: return false
#== InputMap_
func has_action(a) -> bool: return Input.map.has(a)
func add_action(a, _d := 0.2) -> void: Input.map[a] = []
func action_add_event(a, e) -> void:
	if e is InputEventKey: Input.map[a].append(e.physical_keycode)
#== Engine_
var time_scale := 1.0
var max_physics_steps_per_frame := 8
var fps := 60
var frames := 0
func get_frames_per_second() -> int: return fps
func get_process_frames() -> int: return frames
#== OS_
func get_cmdline_user_args() -> Array: return Sys.args()
func has_feature(f: String) -> bool: return Sys.feature(f)
func get_name() -> String: return "Linux"
func shell_open(u) -> void: Sys.open_url(u)
#== Geometry2D
static func intersect_polygons(a, b) -> Array:
	var r = Sys.clip_poly(a, b)
	return [r] if r.size() > 2 else []
#== Time_
func get_ticks_msec() -> int: return Sys.msec()
func get_ticks_usec() -> int: return Sys.msec() * 1000
func get_unix_time_from_system() -> float: return Sys.unix()
#== DisplayServer_
const FEATURE_TEXT_TO_SPEECH := 5
func get_name() -> String: return "rust"
func has_feature(_f) -> bool: return false
func clipboard_set(t: String) -> void: Sys.clip(t)
func clipboard_get() -> String: return Sys.clip_get()
func tts_stop() -> void: pass
#== ProjectSettings_
func globalize_path(p): return p
func get_setting(_p, d = null): return d
#== FileAccess
const READ := 1
const WRITE := 2
const READ_WRITE := 3
const COMPRESSION_DEFLATE := 1
var _path := ""
var _buf := ""
static func file_exists(p: String) -> bool: return Sys.f_has(p)
static func get_file_as_string(p: String) -> String: return Sys.f_get(p)
static func open(p: String, m: int):
	var f = FileAccess.new()
	f._path = p
	if m == READ_WRITE: f._buf = Sys.f_get(p)
	elif m == READ:
		if not Sys.f_has(p): return null
		f._buf = Sys.f_get(p)
	return f
func store_string(t: String) -> void: _buf += t; Sys.f_put(_path, _buf)
func store_line(t: String) -> void: store_string(t + "\n")
func get_as_text() -> String: return _buf
func seek_end(_n := 0) -> void: pass
func close() -> void: pass
#== DirAccess
static func remove_absolute(p: String) -> void: Sys.f_del(p)
#== ConfigFile
var _d := {}
func load(p: String) -> int:
	if not Sys.f_has(p): return 7
	var j = JSON.parse_string(Sys.f_get(p))
	if j is Dictionary: _d = j
	return 0
func save(p: String) -> int:
	Sys.f_put(p, JSON.stringify(_d))
	return 0
func get_value(s: String, k: String, d = null): return _d.get(s, {}).get(k, d)
func set_value(s: String, k: String, v) -> void:
	if not _d.has(s): _d[s] = {}
	_d[s][k] = v
func has_section_key(s, k) -> bool: return _d.has(s) and _d[s].has(k)
#== JavaScriptBridge_
func eval(c: String, _g := false): return Sys.js(c)
func create_callback(f): return f
var win = null
func get_interface(_n):
	if win == null: win = JsWin.new()
	return win
func poll() -> void:
	## Việc trang web gửi vào: ["ai", số, chữ] hoặc ["hide"].
	while true:
		var e = Sys.web_ev()
		if e == null: return
		if win == null: continue
		if e[0] == "ai" and win.ctAIReply != null: win.ctAIReply.call([e[1], e[2]])
		elif e[0] == "hide" and win.ctHide != null: win.ctHide.call([null])
#== JsWin
var ctAIReply = null
var ctHide = null
#== JSON_
var data = null
func parse(t: String) -> int:
	data = JSON.parse_string(t)
	return OK if data != null else 43
#== RegEx_
var pat := ""
func _init(p := "") -> void: pat = p
func search(t: String):
	var r = Sys.rx(pat, t)
	if r == null: return null
	var m = RegExMatch.new()
	m.g = r
	return m
func sub(t: String, by: String, all := false) -> String: return Sys.rx_sub(pat, t, by, all)
#== RegExMatch
var g := []
func get_string(i := 0) -> String: return g[i] if i < g.size() else ""
#== RandomNumberGenerator
var _s := 88172645463325252
var seed := 0
var state := 0
var _last := 0
func _init() -> void: _s = randi() * 7919 + 13
func _n() -> float:
	if seed != _last:
		_last = seed
		_s = seed * 2654435761 + 1013904223
	_s = Sys.rng(_s)
	return Sys.rng01(_s)
func randomize() -> void: _s = randi() * 7919 + randi(); _last = seed
func randf() -> float: return _n()
func randf_range(a: float, b: float) -> float: return a + (b - a) * _n()
func randi() -> int: return int(_n() * 2147483647.0)
func randi_range(a: int, b: int) -> int: return a + int(_n() * float(b - a + 1))
func randfn(m := 0.0, d := 1.0) -> float: return m + d * sqrt(-2.0 * log(maxf(1e-9, _n()))) * cos(TAU * _n())
#== AudioStream
extends Resource
var len := 0.0
func get_length() -> float: return len
#== AudioStreamPlayer
extends Node
signal finished
var stream = null
var volume_db := 0.0
var pitch_scale := 1.0
var bus := "Master"
var playing := false
var _id := 0
var _t := 0.0
func play(_from := 0.0) -> void:
	if stream == null: return
	stop()
	playing = true
	_t = stream.get_length() / maxf(0.01, pitch_scale)
	_id = Sys.a_play(stream.path, volume_db, pitch_scale)
func stop() -> void:
	if playing: Sys.a_stop(_id)
	playing = false
func _process(_d: float) -> void:
	if not playing: return
	_t -= Sys.real_dt()
	Sys.a_vol(_id, volume_db)
	if _t <= 0.0:
		playing = false
		finished.emit()
#== AudioServer_
func get_bus_volume_db(_b) -> float: return Sys.a_bus()
func set_bus_volume_db(_b, v: float) -> void: Sys.a_setbus(v)
func get_bus_index(_n) -> int: return 0
#== HTTPClient
const METHOD_POST := 2
#== HTTPRequest
extends Node
signal request_completed(r, code, h, body)
const RESULT_SUCCESS := 0
var timeout := 0.0
var _id := 0
var _t := 0.0
func request(url: String, _h, _m, body: String) -> int:
	_id = Sys.http(url, body)
	return 0
func _process(_d: float) -> void:
	if _id == 0: return
	_t += Sys.real_dt()
	var r = Sys.http_get(_id)
	if r == null and _t < maxf(timeout, 20.0): return
	_id = 0
	request_completed.emit(0 if r != null else 1, 200 if r != null else 0, [], Bytes.new(r if r != null else ""))
#== Bytes
var s := ""
func _init(t := "") -> void: s = t
func get_string_from_utf8() -> String: return s
#== Marshalls_
func raw_to_base64(b) -> String: return Sys.b64(b)
func base64_to_raw(t): return Sys.unb64(t)
#== ResourceLoader_
func exists(p: String) -> bool: return Sys.res_has(p)
#== RenderingServer_
func get_video_adapter_name() -> String: return Sys.gpu()
#== Node3D
extends Node
var position := Vector3.ZERO
var rotation := Vector3.ZERO
var scale := Vector3(1, 1, 1)
var visible := true
func hide() -> void: visible = false
func show() -> void: visible = true
func rotate_y(a: float) -> void: rotation.y += a
func look_at_from_position(p, at, up = Vector3(0, 1, 0)) -> void:
	set("global_transform", Transform3D(Basis(), p).looking_at(at, up))
func look_at(at, up = Vector3(0, 1, 0)) -> void:
	look_at_from_position(get("global_position"), at, up)
func rotate_object_local(ax, a: float) -> void: set("basis", get("basis") * Basis(ax, a))
#== VisualInstance3D
extends Node3D
var layers := 1
#== GeometryInstance3D
extends VisualInstance3D
const SHADOW_CASTING_SETTING_OFF := 0
const SHADOW_CASTING_SETTING_ON := 1
const SHADOW_CASTING_SETTING_DOUBLE_SIDED := 2
const VISIBILITY_RANGE_FADE_SELF := 1
var material_override = null
var cast_shadow := 1
var visibility_range_end := 0.0
#== MeshInstance3D
extends GeometryInstance3D
var mesh = null
var _so := {}
func set_surface_override_material(i, m) -> void: _so[i] = m
#== Label3D
extends GeometryInstance3D
signal _x
var text := ""
var font = null
var font_size := 32
var pixel_size := 0.005
var modulate := Color(1, 1, 1, 1)
var outline_size := 12
var outline_modulate := Color(0, 0, 0, 1)
var billboard := 0
var no_depth_test := false
var fixed_size := false
var shaded := false
var horizontal_alignment := 1
var vertical_alignment := 1
var double_sided := true
var render_priority := 0
#== Light3D
extends VisualInstance3D
var light_color := Color(1, 1, 1, 1)
var light_energy := 1.0
var light_cull_mask := 0
var shadow_enabled := false
var shadow_blur := 1.0
var shadow_normal_bias := 2.0
#== OmniLight3D
extends Light3D
var omni_range := 5.0
var omni_attenuation := 1.0
#== SpotLight3D
extends Light3D
var spot_range := 5.0
var spot_angle := 45.0
var spot_attenuation := 1.0
#== Camera3D
extends Node3D
var fov := 75.0
var near := 0.05
var far := 4000.0
var cull_mask := 1
var environment = null
var h_offset := 0.0
var v_offset := 0.0
func unproject_position(p): return Sys.unproject(self, p)
func is_position_behind(p) -> bool: return Sys.behind(self, p)
#== CPUParticles3D
extends GeometryInstance3D
const EMISSION_SHAPE_POINT := 0
const EMISSION_SHAPE_SPHERE := 1
const EMISSION_SHAPE_BOX := 3
var amount := 8
var lifetime := 1.0
var preprocess := 0.0
var one_shot := false
var explosiveness := 0.0
var emitting := true
var direction := Vector3(1, 0, 0)
var spread := 45.0
var gravity := Vector3(0, -9.8, 0)
var initial_velocity_min := 0.0
var initial_velocity_max := 0.0
var damping_min := 0.0
var damping_max := 0.0
var emission_shape := 0
var emission_sphere_radius := 1.0
var emission_box_extents := Vector3(1, 1, 1)
var scale_amount_min := 1.0
var scale_amount_max := 1.0
var scale_amount_curve = null
var color := Color(1, 1, 1, 1)
var mesh = null
var _t0 := -1.0
func restart() -> void: _t0 = -1.0; emitting = true
#== Environment
const BG_COLOR := 1
const AMBIENT_SOURCE_COLOR := 2
const TONE_MAPPER_AGX := 4
var background_mode := 0
var background_color := Color(0, 0, 0, 1)
var ambient_light_source := 0
var ambient_light_color := Color(0, 0, 0, 1)
var ambient_light_energy := 1.0
var tonemap_mode := 0
var tonemap_exposure := 1.0
var glow_enabled := false
var glow_intensity := 0.8
var glow_hdr_threshold := 1.0
#== Material
var _u := 0
#== BaseMaterial3D
extends Material
const SHADING_MODE_UNSHADED := 0
const SHADING_MODE_PER_PIXEL := 1
const TRANSPARENCY_ALPHA := 1
const TRANSPARENCY_ALPHA_SCISSOR := 2
const BLEND_MODE_ADD := 1
const CULL_DISABLED := 2
const BILLBOARD_ENABLED := 1
const BILLBOARD_FIXED_Y := 2
#== StandardMaterial3D
extends BaseMaterial3D
var albedo_color := Color(1, 1, 1, 1)
var albedo_texture = null
var roughness := 1.0
var metallic := 0.0
var transparency := 0
var emission_enabled := false
var emission := Color(0, 0, 0, 1)
var emission_energy_multiplier := 1.0
var emission_texture = null
var shading_mode := 1
var blend_mode := 0
var cull_mode := 0
var billboard_mode := 0
var no_depth_test := false
var disable_fog := false
var vertex_color_use_as_albedo := false
var normal_enabled := false
var normal_texture = null
var normal_scale := 1.0
var uv1_triplanar := false
var uv1_scale := Vector3(1, 1, 1)
#== ShaderMaterial
extends Material
var shader = null
var _pr := {}
func set_shader_parameter(n, v) -> void: _pr[n] = v
func get_shader_parameter(n): return _pr.get(n)
#== Mesh
const PRIMITIVE_TRIANGLES := 3
const ARRAY_VERTEX := 0
const ARRAY_NORMAL := 1
const ARRAY_COLOR := 3
const ARRAY_TEX_UV := 4
const ARRAY_MAX := 13
var _h := 0
#== PrimitiveMesh
extends Mesh
var material = null
#== BoxMesh
extends PrimitiveMesh
var size := Vector3(1, 1, 1)
#== SphereMesh
extends PrimitiveMesh
var radius := 0.5
var height := 1.0
var radial_segments := 64
var rings := 32
#== CylinderMesh
extends PrimitiveMesh
var top_radius := 0.5
var bottom_radius := 0.5
var height := 2.0
var radial_segments := 64
var rings := 4
var cap_top := true
var cap_bottom := true
#== CapsuleMesh
extends PrimitiveMesh
var radius := 0.5
var height := 2.0
var radial_segments := 64
var rings := 8
#== TorusMesh
extends PrimitiveMesh
var inner_radius := 0.5
var outer_radius := 1.0
var rings := 64
var ring_segments := 32
#== QuadMesh
extends PrimitiveMesh
var size := Vector2(1, 1)
#== PlaneMesh
extends PrimitiveMesh
var size := Vector2(2, 2)
#== ArrayMesh
extends Mesh
var _s := []
var _res := ""
func add_surface_from_arrays(_p, a) -> void: _s.append(a)
func surface_get_arrays(i): return _s[i]
func get_surface_count() -> int: return _s.size()
func get_aabb_():
	return Sys.m_aabb(_s[0])
#== Curve
var pts := []
func add_point(p, _a = 0.0, _b = 0.0) -> void: pts.append(p)
#== Gradient
var colors := []
var offsets := [0.0, 1.0]
#== GradientTexture2D
const FILL_LINEAR := 0
const FILL_RADIAL := 1
var gradient = null
var fill := 0
var fill_from := Vector2.ZERO
var fill_to := Vector2.ZERO
var width := 64
var height := 64
#== ImageTexture3D
var name := ""
#== TextureAtlas_
