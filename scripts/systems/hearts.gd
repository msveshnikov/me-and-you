class_name Hearts
extends Node2D
## Small pixel hearts: float up, sway, fade out. Drawn above everything, never block input.

var _items: Array[Dictionary] = []
var _heart: Texture2D = preload("res://assets/props/heart_small.png")
var _big: Texture2D = preload("res://assets/props/heart.png")
var _drop: Texture2D = preload("res://assets/props/drop.png")


func burst(at: Vector2, n: int) -> void:
	for i in n:
		_items.append({"p": at + Vector2(randf_range(-14, 14), randf_range(-3, 3)), "t": -i * 0.22, "life": randf_range(1.8, 2.6),
			"s": randf() * TAU, "v": randf_range(9, 15), "tex": _big if randf() < 0.3 else _heart})


func drop(at: Vector2) -> void:
	_items.append({"p": at, "t": -randf() * 0.4, "life": 0.8, "s": 0.0, "v": -14.0, "tex": _drop})


func _process(delta: float) -> void:
	if _items.is_empty():
		return
	for it in _items:
		it.t += delta
	_items = _items.filter(func(it: Dictionary) -> bool: return it.t < it.life)
	queue_redraw()


func _draw() -> void:
	for it in _items:
		if it.t < 0.0:
			continue
		var k: float = it.t / it.life
		var pos: Vector2 = it.p + Vector2(sin(it.t * 3.2 + it.s) * 3.0 if it.v > 0 else 0.0, -it.v * it.t)
		var tex: Texture2D = it.tex
		draw_texture(tex, (pos - tex.get_size() / 2.0).round(), Color(1, 1, 1, minf(k * 6.0, 1.0) * (1.0 - smoothstep(0.6, 1.0, k))))
