extends Node
## Gọi AI đóng vai hành khách.
## - Trên trang artifact: lớp JS hỏi Claude bằng tính năng có sẵn của trang (không cần khóa).
## - Bản cài / itch.io: gọi máy chủ trung gian (khóa API chỉ nằm ở máy chủ).
## - Không có mạng hoặc hết lượt: trả về null để câu thoại viết sẵn thay thế.

signal status_changed(text: String)

const DAILY_TURNS := 60       # giới hạn lượt AI mỗi ngày trong game, phía người chơi
var proxy_url := ""
var mode := "offline"         # artifact | proxy | offline
var _web := false
var _pending := {}
var _next_id := 1
var _js_cb = null
var player_id := ""
var last_ok := true          # lượt hỏi gần nhất có được AI trả lời không
var _ever := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_web = OS.has_feature("web")
	var cfg := ConfigFile.new()
	if cfg.load("res://config/ai.cfg") == OK:
		proxy_url = cfg.get_value("ai", "proxy_url", "")
	var ucfg := ConfigFile.new()
	if ucfg.load("user://settings.cfg") == OK:
		proxy_url = ucfg.get_value("ai", "proxy_url", proxy_url)
		player_id = ucfg.get_value("ai", "player_id", "")
	if player_id == "":
		player_id = "p%08x%08x" % [randi(), randi()]
		ucfg.set_value("ai", "player_id", player_id)
		ucfg.save("user://settings.cfg")
	if _web:
		_js_cb = JavaScriptBridge.create_callback(_on_js_reply)
		var w = JavaScriptBridge.get_interface("window")
		if w:
			w.ctAIReply = _js_cb
		_detect_web_mode()
	elif proxy_url != "":
		mode = "proxy"

func _detect_web_mode() -> void:
	var m = JavaScriptBridge.eval("window.ctAI ? window.ctAI.mode() : 'offline'", true)
	if typeof(m) == TYPE_STRING:
		mode = m
	if mode == "offline" and proxy_url != "":
		mode = "proxy"
	status_changed.emit(mode)

func available() -> bool:
	if _web:
		_detect_web_mode()
	return mode != "offline" and int(Game.s.get("ai_turns_day", 0)) < DAILY_TURNS

func why_not() -> String:
	## Lý do câu trả lời đang là câu soạn sẵn; rỗng nếu AI đang chạy tốt.
	if int(Game.s.get("ai_turns_day", 0)) >= DAILY_TURNS:
		return "Hết lượt AI của hôm nay"
	if available() and last_ok:
		return ""
	var w = JavaScriptBridge.eval("window.ctAI ? window.ctAI.why() : ''", true) if _web else ""
	if w is String and w != "":
		return w
	return "AI chưa trả lời kịp" if available() else "Không có AI ở bản này"

static func clean(res) -> Dictionary:
	## Lọc lời AI trước khi hiện: {line, suggest}; rỗng nếu không dùng được.
	if not res is Dictionary:
		return {}
	var line := str(res.get("line", "")).strip_edges().left(280)
	if line == "" or Filters.check(line.left(200)) in ["sexual", "harass", "insult"]:
		return {}
	var sug: Array = []
	if res.get("suggest") is Array:
		sug = res.suggest.filter(func(x): return x is String and x.length() <= 70 and Filters.check(x) == "ok").slice(0, 2)
	return {"line": line, "suggest": sug}

func ask(payload: Dictionary, cb: Callable) -> void:
	## payload: {character, encounter, beat, mood, history, player_text, allowed, facts, secrets_allowed}
	if not available():
		cb.call(null)
		return
	Game.s.ai_turns_day = int(Game.s.get("ai_turns_day", 0)) + 1
	var id := _next_id
	_next_id += 1
	_pending[id] = cb
	payload["player_id"] = player_id
	if _web and mode == "artifact":
		var js := "window.ctAI.ask(%d, %s)" % [id, JSON.stringify(JSON.stringify(payload))]
		JavaScriptBridge.eval(js, true)
	elif mode == "proxy":
		_ask_proxy(id, payload)
	else:
		_finish(id, null)
	# hết giờ chờ thì dùng câu viết sẵn
	# (lượt đầu trên trang web có thể hiện hộp xin phép, nên chờ lâu hơn)
	get_tree().create_timer(18.0 if _ever or mode != "artifact" else 60.0, true).timeout.connect(func(): _finish(id, null))

func _ask_proxy(id: int, payload: Dictionary) -> void:
	if _web:
		var js := "window.ctAI.askProxy(%d, %s, %s)" % [id, JSON.stringify(proxy_url), JSON.stringify(JSON.stringify(payload))]
		JavaScriptBridge.eval(js, true)
		return
	var http := HTTPRequest.new()
	http.timeout = 12.0
	add_child(http)
	http.request_completed.connect(func(result, code, _h, body):
		http.queue_free()
		if result == HTTPRequest.RESULT_SUCCESS and code == 200:
			_finish(id, JSON.parse_string(body.get_string_from_utf8()))
		else:
			_finish(id, null))
	http.request(proxy_url.trim_suffix("/") + "/v1/turn", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(payload))

func _on_js_reply(args: Array) -> void:
	if args.size() < 2:
		return
	var id := int(args[0])
	var data = null
	if typeof(args[1]) == TYPE_STRING and args[1] != "":
		data = JSON.parse_string(args[1])
	_finish(id, data)

func _finish(id: int, data) -> void:
	if not _pending.has(id):
		return
	var cb: Callable = _pending[id]
	_pending.erase(id)
	if typeof(data) != TYPE_DICTIONARY or not data.has("line"):
		data = null
	last_ok = data != null
	_ever = _ever or last_ok
	cb.call(data)
