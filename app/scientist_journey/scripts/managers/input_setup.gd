extends RefCounted
## Keyboard controls for testing on a computer. Added at run time, so project settings stay untouched.

const KEYS := {
	"sj_left": [KEY_A, KEY_LEFT], "sj_right": [KEY_D, KEY_RIGHT],
	"sj_up": [KEY_W, KEY_UP], "sj_down": [KEY_S, KEY_DOWN],
	"sj_explore": [KEY_E], "sj_pulse": [KEY_SPACE], "sj_dash": [KEY_SHIFT], "sj_science": [KEY_J],
}


static func ensure() -> void:
	for action in KEYS:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action, 0.2)
		for k in KEYS[action]:
			var e := InputEventKey.new()
			e.physical_keycode = k
			InputMap.action_add_event(action, e)
