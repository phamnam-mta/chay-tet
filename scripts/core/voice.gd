extends Node
## Giọng nói: chỉ đường và lời khách. Trên web gọi lớp JS (giọng Claude khi chạy trong
## trang artifact, hoặc giọng tiếng Việt của trình duyệt); bản cài dùng TTS của hệ điều hành.

var nav_enabled := true
var npc_enabled := true
var _vi_voice := ""
var _web := false
var _last_nav := ""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_web = OS.has_feature("web")
	if not _web and DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var vs := DisplayServer.tts_get_voices_for_language("vi")
		if vs.size() > 0:
			_vi_voice = vs[0]

func speak(text: String, kind: String = "npc", who: String = "") -> void:
	if kind == "nav" and not nav_enabled:
		return
	if kind == "npc" and not npc_enabled:
		return
	if kind == "nav":
		if text == _last_nav:
			return
		_last_nav = text
	if _web:
		var js := "window.ctVoice && window.ctVoice.speak(%s, %s, %s)" % [JSON.stringify(text), JSON.stringify(kind), JSON.stringify(who)]
		JavaScriptBridge.eval(js, true)
	elif _vi_voice != "":
		if kind == "nav":
			DisplayServer.tts_stop()
		DisplayServer.tts_speak(text, _vi_voice, 60, 1.0, 1.05 if kind == "nav" else 1.0)

func stop() -> void:
	if _web:
		JavaScriptBridge.eval("window.ctVoice && window.ctVoice.stop()", true)
	elif _vi_voice != "":
		DisplayServer.tts_stop()
