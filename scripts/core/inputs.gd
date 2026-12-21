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
	"reply_ok": [["k", KEY_SPACE], ["b", JOY_BUTTON_A]],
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
