class_name Overlay
extends Control
## Base of every window over the game: opens with a sound, closes with Esc, pauses the life below.

signal closed

var pauses := true


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Audio.play("open")
	if pauses:
		get_tree().paused = true
	build()


func build() -> void:
	pass


## The on-screen keyboard must not cover the line being typed
func _process(_delta: float) -> void:
	var lift := 0.0
	var edit := get_viewport().gui_get_focus_owner() as LineEdit
	if edit and is_ancestor_of(edit) and DisplayServer.has_feature(DisplayServer.FEATURE_VIRTUAL_KEYBOARD):
		var keyboard := DisplayServer.virtual_keyboard_get_height() * size.y / maxf(1.0, DisplayServer.window_get_size().y)
		if keyboard > 0.0:
			lift = maxf(0.0, edit.global_position.y - position.y + edit.size.y + 24.0 - (size.y - keyboard))
	position.y = -lift


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	Audio.play("close")
	if pauses:
		get_tree().paused = false
	closed.emit()
	queue_free()
