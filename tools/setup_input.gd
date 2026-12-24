extends SceneTree
## Writes the input map into project.godot:  godot --headless -s tools/setup_input.gd
func _init() -> void:
	var map := {
		"move_up": [KEY_W, KEY_UP], "move_down": [KEY_S, KEY_DOWN], "move_left": [KEY_A, KEY_LEFT], "move_right": [KEY_D, KEY_RIGHT],
		"run": [KEY_SHIFT], "switch_character": [KEY_TAB], "interact": [KEY_E], "pause": [KEY_ESCAPE],
		"album": [KEY_F], "calendar": [KEY_C],
	}
	var pads := {"move_up": [JOY_AXIS_LEFT_Y, -1.0], "move_down": [JOY_AXIS_LEFT_Y, 1.0], "move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0]}
	var buttons := {"interact": JOY_BUTTON_A, "switch_character": JOY_BUTTON_Y, "pause": JOY_BUTTON_START, "run": JOY_BUTTON_B}
	for action: String in map:
		var ev: Array = []
		for k: int in map[action]:
			var e := InputEventKey.new(); e.physical_keycode = k; ev.append(e)
		if pads.has(action):
			var m := InputEventJoypadMotion.new(); m.axis = pads[action][0]; m.axis_value = pads[action][1]; ev.append(m)
		if buttons.has(action):
			var b := InputEventJoypadButton.new(); b.button_index = buttons[action]; ev.append(b)
		ProjectSettings.set_setting("input/" + action, {"deadzone": 0.3, "events": ev})
	ProjectSettings.save()
	quit()
