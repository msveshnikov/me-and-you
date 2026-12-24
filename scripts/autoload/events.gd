extends Node
## Calendar events: the fixed important dates and the player's own notes.
## Notes have their own file: they survive a new game.

signal changed

const PATH := "user://calendar.json"
const FIXED := [
	{"d": 1, "m": 1, "title": "Новый год", "kind": "newyear"},
	{"d": 1, "m": 4, "title": "День рождения Стёпы", "kind": "birthday"},
	{"d": 3, "m": 5, "title": "День рождения Лизы", "kind": "birthday"},
	{"d": 25, "m": 5, "title": "День начала отношений", "kind": "love"},
	{"d": 5, "m": 7, "title": "День рождения Ричарда", "kind": "birthday"},
	{"d": 9, "m": 11, "title": "День рождения Юны", "kind": "birthday"},
]

var custom: Array = []     # {d, m, y (0 = every year), title}


func _ready() -> void:
	if FileAccess.file_exists(PATH):
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if j is Array:
			for e: Variant in j:
				if e is Dictionary and e.has_all(["d", "m", "title"]):
					custom.append({"d": int(e.d), "m": int(e.m), "y": int(e.get("y", 0)), "title": str(e.title)})


func on(d: int, m: int, y: int) -> Array:
	var out: Array = FIXED.filter(func(e: Dictionary) -> bool: return e.d == d and e.m == m)
	return out + custom.filter(func(e: Dictionary) -> bool: return e.d == d and e.m == m and (e.y == 0 or e.y == y))


func today() -> Array:
	return on(Clock.day, Clock.month, Clock.year)


## Kind of today's holiday: "", "newyear", "birthday" or "love"
func today_kind() -> String:
	for e: Dictionary in today():
		if e.has("kind"):
			return e.kind
	return ""


func add(d: int, m: int, y: int, title: String) -> void:
	title = title.strip_edges().left(60)
	if title.is_empty():
		return
	custom.append({"d": d, "m": m, "y": y, "title": title})
	_save()


func remove(e: Dictionary) -> void:
	custom.erase(e)
	_save()


func _save() -> void:
	var f := FileAccess.open(PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(custom))
	changed.emit()
