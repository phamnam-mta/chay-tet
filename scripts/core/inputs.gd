extends Node
## Đăng ký phím bấm và tay cầm khi game khởi động.
## Mỗi mục: "k" = phím, "b" = nút tay cầm, "a" = trục tay cầm [trục, hướng].

const MAP := {
	"throttle": [["k", KEY_W], ["a", JOY_AXIS_TRIGGER_RIGHT, 1.0]],
	"brake": [["k", KEY_S], ["a", JOY_AXIS_TRIGGER_LEFT, 1.0]],
	"steer_left": [["k", KEY_A], ["a", JOY_AXIS_LEFT_X, -1.0]],
	"steer_right": [["k", KEY_D], ["a", JOY_AXIS_LEFT_X, 1.0]],
	"horn": [["k", KEY_H], ["b", JOY_BUTTON_LEFT_STICK]],
	"blink_left": [["k", KEY_Q], ["b", JOY_BUTTON_LEFT_SHOULDER]],
	"blink_right": [["k", KEY_E], ["b", JOY_BUTTON_RIGHT_SHOULDER]],
	"reply_prev": [["k", KEY_UP], ["b", JOY_BUTTON_DPAD_UP]],
	"reply_next": [["k", KEY_DOWN], ["b", JOY_BUTTON_DPAD_DOWN]],
	"reply_1": [["k", KEY_LEFT], ["b", JOY_BUTTON_DPAD_LEFT]],
	"reply_3": [["k", KEY_RIGHT], ["b", JOY_BUTTON_DPAD_RIGHT]],
	"arrow_up": [["k", KEY_UP]],
	"arrow_down": [["k", KEY_DOWN]],
	"arrow_left": [["k", KEY_LEFT]],
	"arrow_right": [["k", KEY_RIGHT]],
	"pick_1": [["k", KEY_1], ["k", KEY_KP_1]],
	"pick_2": [["k", KEY_2], ["k", KEY_KP_2]],
	"pick_3": [["k", KEY_3], ["k", KEY_KP_3]],
	"pick_4": [["k", KEY_4], ["k", KEY_KP_4]],
	"reset": [["k", KEY_R]],
	"reply_ok": [["k", KEY_SPACE], ["k", KEY_ENTER], ["b", JOY_BUTTON_A]],
	"chat": [["k", KEY_T], ["b", JOY_BUTTON_Y]],
	"phone": [["k", KEY_P], ["k", KEY_TAB], ["b", JOY_BUTTON_BACK]],
	"map": [["k", KEY_M]],
	"notebook": [["k", KEY_J]],
	"pin": [["k", KEY_N], ["b", JOY_BUTTON_X]],
	"wait": [["k", KEY_F], ["b", JOY_BUTTON_B]],
	"pause": [["k", KEY_ESCAPE], ["b", JOY_BUTTON_START]],
	"assist": [["k", KEY_G]],
	"camera": [["k", KEY_C], ["b", JOY_BUTTON_RIGHT_STICK]],
	"debug": [["k", KEY_F3]],
}

## Phím mũi tên cũng lái xe. Khi có câu trả lời hiện ra:
## - đang lái bằng mũi tên: mũi tên vẫn lái, chọn câu bằng 1 2 3 hoặc chuột;
## - đang lái bằng WASD: mũi tên dùng để chọn câu.
var arrows_mode := false
var choice_open := false
var typing := false

var _held := 0.0

func _process(d: float) -> void:
	if typing:
		return
	if choice_open:
		# giữ mũi tên lên hoặc xuống lâu là đang muốn lái, không phải đang chọn câu
		_held = _held + d if Input.is_action_pressed("arrow_up") or Input.is_action_pressed("arrow_down") else 0.0
		if _held > 0.4:
			arrows_mode = true
		return
	_held = 0.0
	for a in ["arrow_up", "arrow_down", "arrow_left", "arrow_right"]:
		if Input.is_action_pressed(a):
			arrows_mode = true
			return
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		if Input.is_physical_key_pressed(k):
			arrows_mode = false

func arrows_drive() -> bool:
	return arrows_mode or not choice_open

func drive(action: String) -> float:
	## Lực ga / phanh / lái, gộp WASD, mũi tên và tay cầm. Đang gõ chữ thì không lái.
	if typing:
		return 0.0
	var v := Input.get_action_strength(action)
	if arrows_drive():
		var ar: String = {"throttle": "arrow_up", "brake": "arrow_down", "steer_left": "arrow_left", "steer_right": "arrow_right"}[action]
		v = max(v, Input.get_action_strength(ar))
	return v

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for action in MAP:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.25)
		for e in MAP[action]:
			var ev: InputEvent
			match e[0]:
				"k":
					var k := InputEventKey.new()
					k.physical_keycode = e[1]
					ev = k
				"b":
					var b := InputEventJoypadButton.new()
					b.button_index = e[1]
					ev = b
				"a":
					var m := InputEventJoypadMotion.new()
					m.axis = e[1]
					m.axis_value = e[2]
					ev = m
			InputMap.action_add_event(action, ev)
