class_name Sheet
extends RefCounted
## Named frames of a sprite sheet described in JSON.

var texture: Texture2D
var size := Vector2i.ZERO
var _cols := 1
var _index := {}


func _init(tex: Texture2D, meta: Dictionary) -> void:
	texture = tex
	size = Vector2i(int(meta.size[0]), int(meta.size[1]))
	_cols = int(meta.cols)
	for i in (meta.frames as Array).size():
		_index[meta.frames[i]] = i


func has(frame: String) -> bool:
	return _index.has(frame)


func rect(frame: String) -> Rect2:
	var i: int = _index.get(frame, 0)
	return Rect2(Vector2(Vector2i(i % _cols, i / _cols) * size), Vector2(size))


static func people(id: String) -> Sheet:
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/characters.json"))
	return Sheet.new(load("res://assets/characters/%s.png" % id), meta[id])
