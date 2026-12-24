extends Node
## Player settings (volumes, window). Stored apart from the save, so a new game never resets them.

signal changed

const PATH := "user://settings.cfg"

var music := 0.7
var sfx := 0.8
var fullscreen := false


func _ready() -> void:
	for bus in ["Music", "Sfx"]:
		AudioServer.add_bus()
		AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	var c := ConfigFile.new()
	if c.load(PATH) == OK:
		music = clampf(c.get_value("audio", "music", music), 0.0, 1.0)
		sfx = clampf(c.get_value("audio", "sfx", sfx), 0.0, 1.0)
		fullscreen = c.get_value("window", "fullscreen", false)
	apply()
	if fullscreen and not OS.has_feature("web") and not OS.has_feature("mobile"):
		_apply_window()


## The Back button of Android does what Esc does
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		for down in [true, false]:
			var e := InputEventAction.new()
			e.action = "pause"
			e.pressed = down
			Input.parse_input_event(e)


func set_music(v: float) -> void:
	music = clampf(v, 0.0, 1.0)
	apply(); save()


func set_sfx(v: float) -> void:
	sfx = clampf(v, 0.0, 1.0)
	apply(); save()


func set_fullscreen(on: bool) -> void:
	fullscreen = on
	_apply_window(); save()


func apply() -> void:
	for pair: Array in [["Music", music], ["Sfx", sfx]]:
		var i := AudioServer.get_bus_index(pair[0])
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(pair[1], 0.0001)))
		AudioServer.set_bus_mute(i, pair[1] <= 0.001)
	changed.emit()


func save() -> void:
	var c := ConfigFile.new()
	c.set_value("audio", "music", music)
	c.set_value("audio", "sfx", sfx)
	c.set_value("window", "fullscreen", fullscreen)
	c.save(PATH)


func _apply_window() -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
