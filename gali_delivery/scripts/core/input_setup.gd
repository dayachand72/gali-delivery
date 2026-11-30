class_name InputSetup
extends RefCounted
## Registers the driving actions at runtime. Touch controls in a later milestone
## can write to the same actions, so keyboard, touch and future tilt input all
## share one control surface.

const THROTTLE := "throttle"
const BRAKE_REVERSE := "brake_reverse"
const STEER_LEFT := "steer_left"
const STEER_RIGHT := "steer_right"
const HANDBRAKE := "handbrake"

const ACTIONS := {
	THROTTLE: [KEY_W, KEY_UP],
	BRAKE_REVERSE: [KEY_S, KEY_DOWN],
	STEER_LEFT: [KEY_A, KEY_LEFT],
	STEER_RIGHT: [KEY_D, KEY_RIGHT],
	HANDBRAKE: [KEY_SPACE],
}

static func ensure_driving_actions() -> void:
	for action in ACTIONS.keys():
		var action_name: String = action
		if not InputMap.has_action(action_name):
			InputMap.add_action(action_name)
		if not InputMap.action_get_events(action_name).is_empty():
			continue
		var keys: Array = ACTIONS[action_name]
		for key in keys:
			var event := InputEventKey.new()
			event.physical_keycode = int(key)
			InputMap.action_add_event(action_name, event)
