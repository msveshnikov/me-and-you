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
