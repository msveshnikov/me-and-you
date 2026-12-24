extends Node
## One save slot. Written to a temporary file first and swapped in, the previous one stays as a backup:
## a crash in the middle of saving cannot destroy the progress.

const PATH := "user://save.json"
const BACKUP := "user://save.bak.json"
const VERSION := 1

var pending := {}        # state for the game scene to restore; empty = new game
var game: Node = null    # the running game scene registers itself here


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		store()
		get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		store()


func exists() -> bool:
	return not _read().is_empty()


func store() -> bool:
	if game == null or not game.has_method("capture"):
		return false
	var data := {"version": VERSION, "clock": Clock.to_dict(), "weather": Weather.to_dict(), "game": game.capture()}
	var tmp := PATH + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(data))
	f.close()
	var dir := DirAccess.open("user://")
	if FileAccess.file_exists(PATH):
		dir.copy(PATH, BACKUP)
	return dir.rename(tmp, PATH) == OK


func _read() -> Dictionary:
	for p in [PATH, BACKUP]:
		if FileAccess.file_exists(p):
			var json := JSON.new()
			if json.parse(FileAccess.get_file_as_string(p)) == OK and json.data is Dictionary and json.data.has_all(["clock", "game"]):
				return json.data
	return {}


func prepare_new() -> void:
	pending = {}
	Clock.start_new()
	Weather.kind = Weather.Kind.SUN
	Weather.roll()


func prepare_continue() -> bool:
	var d := _read()
	if d.is_empty():
		return false
	Clock.from_dict(d.clock)
	Weather.from_dict(d.get("weather", {}))
	pending = d.game
	return true
