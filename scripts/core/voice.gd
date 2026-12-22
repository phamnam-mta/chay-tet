extends Node
## Giọng nói: chỉ đường và lời khách. Ưu tiên tệp thu sẵn trong assets/voice
## (tạo bằng tools/make_voices.py). Câu không có tệp (lời AI tự nghĩ) thì trên web gọi lớp JS (giọng Claude khi chạy trong
## trang artifact, hoặc giọng tiếng Việt của trình duyệt); bản cài dùng TTS của hệ điều hành.

const CFG := "user://settings.cfg"

var nav_enabled := false         # chỉ đường: mặc định chỉ hiện mũi tên, ai cần thì bật trong Tạm dừng
var npc_enabled := true
var _vi_voice := ""
var _web := false
var _last_nav := ""
var _player: AudioStreamPlayer
var _nav_player: AudioStreamPlayer
var _street_player: AudioStreamPlayer
var _narr_player: AudioStreamPlayer
var narr_enabled := true

static func voice_key(who: String, ride: Dictionary) -> String:
	## Nhân vật chính có giọng riêng; khách vãng lai theo kiểu khách và giới tính.
	if who != "guest":
		return who
	return "%s_%s" % [ride.get("archetype", "guest"), "f" if ride.get("female", false) else "m"]

static func clip_path(key: String, raw: String) -> String:
	return "res://assets/voice/%s.mp3" % (key + "|" + raw).md5_text()

func _play_clip(p: AudioStreamPlayer, path: String) -> bool:
	if not ResourceLoader.exists(path):
		return false
	p.stream = load(path)
	if "--log" in OS.get_cmdline_user_args():
		print("[giọng thu] ", path.get_file(), " %.1f s" % p.stream.get_length())
	p.play()
	return true

func set_on(what: String, on: bool) -> void:
	## Bật tắt một loại giọng và nhớ cho lần mở sau.
	set(what, on)
	if not on and what == "nav_enabled":
		_nav_player.stop()
	var c := ConfigFile.new()
	c.load(CFG)
	c.set_value("voice", what, on)
	c.save(CFG)

func _ready() -> void:
	var c := ConfigFile.new()
	if c.load(CFG) == OK:
		for k in ["nav_enabled", "npc_enabled", "narr_enabled"]:
			set(k, bool(c.get_value("voice", k, get(k))))
	process_mode = Node.PROCESS_MODE_ALWAYS
	_player = AudioStreamPlayer.new()
	_player.volume_db = 3.0
	add_child(_player)
	_nav_player = AudioStreamPlayer.new()
	add_child(_nav_player)
	_street_player = AudioStreamPlayer.new()
	add_child(_street_player)
	_narr_player = AudioStreamPlayer.new()
	_narr_player.volume_db = 2.0
	add_child(_narr_player)
	_web = OS.has_feature("web")
	if not _web and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var vs := DisplayServer.tts_get_voices_for_language("vi")
		if vs.size() > 0:
			_vi_voice = vs[0]

func speak(text: String, kind: String = "npc", who: String = "", raw: String = "", ride: Dictionary = {}) -> void:
	if text.replace("…", "").replace(".", "").strip_edges() == "":
		stop()        # khách im lặng
		return
	if kind == "nav" and not nav_enabled:
		return
	if kind == "npc" and not npc_enabled:
		return
	if kind == "nav":
		if text == _last_nav:
			return
		_last_nav = text
	if kind == "nav":
		if _player.playing or _narr_player.playing or _play_clip(_nav_player, clip_path("nav", raw)):
			return        # đang nghe khách nói thì chỉ hiện mũi tên trên màn hình
	else:
		stop()
		if _play_clip(_player, clip_path(voice_key(who, ride), raw if raw != "" else text)):
			return
		who = who if who != "guest" else ("guest_f" if ride.get("female", false) else "guest_m")
	if _web:
		var js := "window.ctVoice && window.ctVoice.speak(%s, %s, %s)" % [JSON.stringify(text), JSON.stringify(kind), JSON.stringify(who)]
		JavaScriptBridge.eval(js, true)
	elif _vi_voice != "":
		if kind == "nav":
			DisplayServer.tts_stop()
		DisplayServer.tts_speak(text, _vi_voice, 60, 1.0, 1.05 if kind == "nav" else 1.0)

func street(key: String, text: String, dist: float) -> void:
	## Người đi đường nói với vào; nhường cho khách nếu khách đang nói. Chỉ dùng tệp thu sẵn.
	if not npc_enabled or _player.playing or _narr_player.playing:
		return
	_street_player.volume_db = clampf(1.0 - dist * 0.5, -14.0, 1.0)
	_play_clip(_street_player, clip_path(key, text))

func narrate(text: String, who: String = "") -> float:
	## Đọc một đoạn dẫn chuyện; trả về độ dài tệp, 0 nếu không có. `who`: câu trong ngoặc kép của
	## người này thì dùng giọng của chính họ nếu đã thu.
	_narr_player.stop()
	if not narr_enabled:
		return 0.0
	if who != "" and text.begins_with("“") and _play_clip(_narr_player, clip_path(who, text.trim_prefix("“").trim_suffix("”"))):
		return _narr_player.stream.get_length()
	if _play_clip(_narr_player, clip_path(Narr.KEY, Narr.spoken(text))):
		return _narr_player.stream.get_length()
	return 0.0

func stop_narr() -> void:
	_narr_player.stop()

func talking() -> bool:
	return _narr_player.playing or _player.playing or _nav_player.playing or _street_player.playing

func clip_length() -> float:
	## Độ dài tệp giọng đang phát, để chữ chạy khớp với tiếng; 0 nếu không có tệp.
	return _player.stream.get_length() if _player.playing and _player.stream else 0.0

func stop() -> void:
	_player.stop()
	_narr_player.stop()
	if _web:
		JavaScriptBridge.eval("window.ctVoice && window.ctVoice.stop()", true)
	elif _vi_voice != "":
		DisplayServer.tts_stop()
