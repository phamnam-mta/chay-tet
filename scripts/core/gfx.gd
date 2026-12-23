extends Node
## Mức đồ họa, tự nhận máy lần đầu, và tự hạ độ nét khi máy hụt hơi.
## Mức 3 dùng bộ dựng Forward+ (Vulkan / D3D12) nên phải mở lại game; ba mức kia dùng OpenGL.
## Dòng lệnh: -- --gfx=0..3 (các tệp chạy kèm bản cài dùng cách này).

signal changed

const CFG := "user://settings.cfg"
const NAMES := ["Nhẹ nhất (máy không card)", "Vừa", "Cao", "Đẹp nhất (cần card rời)"]
## near/fine: tới đâu thì đồ nhỏ vẽ đủ nét / còn vẽ. scale: độ nét tối đa; view: bán kính dựng phố; shadow: cỡ ảnh bóng (0 là tắt); lamps: số đèn đường chiếu sáng thật
const L := [
	{"scale": 0.75, "min_scale": 0.45, "msaa": 0, "shadow": 0, "shadow_dist": 0.0, "view": 300.0, "fog": 0.62, "fine": 80.0, "near": 40.0, "glow": false, "crowd": 0.6, "lamps": 0, "far": 420.0},
	{"scale": 1.0, "min_scale": 0.55, "msaa": 1, "shadow": 2048, "shadow_dist": 48.0, "view": 470.0, "fog": 1.0, "fine": 150.0, "near": 65.0, "glow": true, "crowd": 1.0, "lamps": 0, "far": 900.0},
	{"scale": 1.0, "min_scale": 0.7, "msaa": 2, "shadow": 4096, "shadow_dist": 80.0, "view": 520.0, "fog": 1.1, "fine": 220.0, "near": 100.0, "glow": true, "crowd": 1.25, "lamps": 6, "far": 1000.0},
	{"scale": 1.0, "min_scale": 0.7, "msaa": 2, "shadow": 4096, "shadow_dist": 100.0, "view": 560.0, "fog": 1.15, "fine": 260.0, "near": 130.0, "glow": true, "crowd": 1.4, "lamps": 16, "far": 1100.0},
]
const FPS_LOW := 38.0       # dưới mức này thì hạ độ nét
const FPS_OK := 56.0        # trên mức này thì nâng lại

var level := 1
var plus := false           # đang chạy Forward+
var note := ""              # báo cho người chơi biết lúc vào game
var _saved := -1
var _scale := 1.0
var _t := 0.0
var _frames := 0
var _low := 0
var _pinned := false        # mức do người chơi tự chọn
var _calm := 0
var _auto := true
var _shaders := {}

func _enter_tree() -> void:
	plus = RenderingServer.get_current_rendering_method() == "forward_plus"
	var c := ConfigFile.new()
	c.load(CFG)
	_saved = int(c.get_value("gfx", "level", -1))
	_pinned = bool(c.get_value("gfx", "pin", false))
	var want := _saved
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--gfx="):
			want = clampi(int(a.split("=")[1]), 0, 3)
			_put("level", want)
			_put("pin", true)
			_pinned = true
	if DisplayServer.get_name() == "headless":
		_auto = false
		level = 1
		return
	_auto = not OS.has_feature("editor") or "--gfx-auto" in OS.get_cmdline_user_args()
	if want < 0:
		want = guess()
	if plus:
		level = 3
		_put("vk_try", false)       # tới được đây nghĩa là Vulkan mở được
	elif want == 3 and not OS.has_feature("web"):
		level = 2
		if "--vk" in OS.get_cmdline_user_args() or c.get_value("gfx", "vk_try", false):
			# đã thử mà không lên được: ở lại mức Cao, lần sau khỏi thử
			_put("vk_try", false)
			_put("level", 2)
			note = "Máy này không chạy được mức Đẹp nhất, đã chuyển sang mức Cao"
		elif not OS.has_feature("editor"):
			_put("vk_try", true)
			_relaunch(true)
	else:
		level = clampi(want, 0, 2)
	_scale = L[level].scale

func desktop() -> bool:
	return not OS.has_feature("web") and not OS.has_feature("editor") and DisplayServer.get_name() != "headless"

func fullscreen() -> bool:
	return DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN

func set_fullscreen(on: bool) -> void:
	_put("full", on)
	if on:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	# cửa sổ vừa ba phần tư màn hình, đặt chính giữa
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	var scr := DisplayServer.screen_get_usable_rect()
	var h := int(minf(scr.size.y * 0.78, scr.size.x * 0.78 * 9.0 / 16.0))
	var sz := Vector2i(h * 16 / 9, h)
	DisplayServer.window_set_size(sz)
	DisplayServer.window_set_position(scr.position + (scr.size - sz) / 2)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if desktop():
		var c := ConfigFile.new()
		c.load(CFG)
		set_fullscreen(bool(c.get_value("gfx", "full", true)))
	apply_view()
	get_tree().root.size_changed.connect(_text_scale)
	_text_scale()
	print("GFX mức ", level, " · ", RenderingServer.get_current_rendering_method(), " · ", RenderingServer.get_video_adapter_name())

func _text_scale() -> void:
	## Cửa sổ nhỏ thì phóng chữ và nút lên cho dễ đọc.
	var h := float(get_tree().root.size.y)
	var f := 1.2 if h < 640.0 else (1.1 if h < 860.0 else 1.0)
	if get_tree().root.content_scale_factor != f:
		get_tree().root.content_scale_factor = f

static func rank(gpu: String) -> int:
	## Đoán mức theo tên card. Chỉ là điểm xuất phát: độ nét còn tự chỉnh khi chạy.
	var g := gpu.to_lower()
	for k in ["llvmpipe", "softpipe", "swiftshader", "basic render", "svga3d", "virgl"]:
		if k in g: return 0
	for k in ["rtx", "gtx 1", "radeon rx", "radeon pro", "arc(tm) a", "arc(tm) b", "arc a7", "arc b5", "apple m"]:
		if k in g: return 2
	if "intel" in g:
		return 1 if ("iris" in g and "xe" in g) or "arc" in g else 0
	for k in ["geforce", "nvidia", "quadro", "radeon", "amd"]:
		if k in g: return 1
	return 0 if "microsoft" in g or g == "" else 1

func guess() -> int:
	if OS.has_feature("web"):
		return 1
	return rank(RenderingServer.get_video_adapter_name())

func q(key: String):
	return L[level][key]

func _put(k: String, v) -> void:
	var c := ConfigFile.new()
	c.load(CFG)
	c.set_value("gfx", k, v)
	c.save(CFG)

func _relaunch(vulkan: bool) -> void:
	var args: PackedStringArray = []
	if vulkan:
		args.append_array(["--rendering-method", "forward_plus"])
	args.append("--")
	args.append("--vk" if vulkan else "--gl")
	if OS.create_process(OS.get_executable_path(), args) > 0:
		get_tree().quit.call_deferred()

func can_plus() -> bool:
	return not OS.has_feature("web")

func pin() -> void:
	_pinned = true
	_put("pin", true)

func set_level(l: int) -> bool:
	## Trả về true nếu game sẽ mở lại để đổi bộ dựng hình.
	_put("level", l)
	if (l == 3) != plus:
		if OS.has_feature("editor"):
			return false
		_put("vk_try", l == 3)
		_relaunch(l == 3)
		return true
	level = l
	_scale = L[l].scale
	_low = 0
	apply_view()
	changed.emit()
	return false

func apply_view() -> void:
	var vp := get_viewport()
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_2X, Viewport.MSAA_4X][q("msaa")]
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if plus and _scale < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = _scale
	if q("shadow") > 0:
		RenderingServer.directional_shadow_atlas_set_size(q("shadow"), true)
		RenderingServer.directional_soft_shadow_filter_set_quality([0, 2, 3, 4][level] as RenderingServer.ShadowQuality)

func scale_pct() -> int:
	return int(round(_scale * 100.0))

func shader(path: String) -> Shader:
	## Cùng một tệp shader, thêm cờ LITE hoặc PLUS theo mức. Vật liệu giữ nguyên, chỉ thay ruột.
	if not _shaders.has(path):
		_shaders[path] = Shader.new()
		_fill(path)
	return _shaders[path]

func _fill(path: String) -> void:
	var src: String = load(path).code
	var flag := "#define LITE\n" if level == 0 else ("#define PLUS\n" if level >= 2 else "") + ("#define RAY\n" if plus else "")
	_shaders[path].code = src.replace("shader_type spatial;", "shader_type spatial;\n" + flag)

func refill() -> void:
	for p in _shaders:
		_fill(p)

var _hud: Label

func _unhandled_key_input(ev: InputEvent) -> void:
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F11 and desktop():
		set_fullscreen(not fullscreen())
	# F3: hiện số hình mỗi giây, mức đồ họa và tên card để báo lỗi cho dễ
	if ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode == KEY_F3:
		if _hud == null:
			var cl := CanvasLayer.new()
			cl.layer = 120
			add_child(cl)
			_hud = Label.new()
			_hud.position = Vector2(24, 262)
			_hud.add_theme_font_size_override("font_size", 22)
			_hud.add_theme_constant_override("outline_size", 6)
			_hud.add_theme_color_override("font_outline_color", Color.BLACK)
			cl.add_child(_hud)
			_hud.hide()
		_hud.visible = not _hud.visible

func _process(delta: float) -> void:
	if _hud and _hud.visible and Engine.get_process_frames() % 15 == 0:
		_hud.text = "%d hình/giây · %s · độ nét %d%% · %s" % [Engine.get_frames_per_second(), NAMES[level], scale_pct(), RenderingServer.get_video_adapter_name()]
	if not _auto or delta > 0.4 or not DisplayServer.window_is_focused():
		return
	_t += delta
	_frames += 1
	if _t < 2.0:
		return
	var fps := _frames / _t
	_t = 0.0
	_frames = 0
	if Time.get_ticks_msec() < 9000:       # lúc mới mở còn đang dựng phố
		return
	_step(fps)

func _step(fps: float) -> void:
	var was := _scale
	if fps < FPS_LOW:
		_calm = 0
		if _scale > float(q("min_scale")) + 0.01:
			_scale = maxf(q("min_scale"), _scale - (0.15 if fps < 25.0 else 0.08))
		elif level > 0 and level < 3:
			_low += 1
			if _pinned:                # người chơi tự chọn mức này: chỉ nhắc một lần, không tự đổi
				if _low == 3:
					note = "Máy hơi đuối ở mức “%s”. Vào Esc chọn mức nhẹ hơn sẽ mượt hơn" % NAMES[level]
			elif _low >= 3:            # hết đường hạ nét mà vẫn chậm: xuống một mức
				set_level(level - 1)
				note = "Máy hơi đuối, đã chuyển sang đồ họa mức “%s”. Đổi lại trong Esc" % NAMES[level]
				return
	elif fps > FPS_OK and _scale < float(q("scale")):
		_low = 0
		_calm += 1
		if _calm >= 6:                 # mượt đều 12 giây mới nâng lại, tránh nhấp nhô
			_calm = 0
			_scale = minf(q("scale"), _scale + 0.05)
	if was != _scale:
		apply_view()
