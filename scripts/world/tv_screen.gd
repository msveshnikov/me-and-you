class_name TvScreen
extends Node2D
## The picture on the TV: simple moving colour scenes inside the slanted screen.

const QUAD := [Vector2(511.5, 159.5), Vector2(522, 152), Vector2(522, 205.5), Vector2(511.5, 214)]
const SCENES := [[Color("7fb4d8"), Color("8fc07c"), Color("f4dfae")], [Color("e9a7a0"), Color("6d6aa8"), Color("fff0c9")],
	[Color("31415f"), Color("5d7fb0"), Color("d7e4ff")], [Color("f0c480"), Color("b26a52"), Color("fff7dd")]]

var on := false:
	set(v):
		on = v
		visible = v
var glow := Color.WHITE
var _t := 0.0
var _scene := 0


func _ready() -> void:
	visible = false


func _process(delta: float) -> void:
	if not on:
		return
	_t += delta
	var s := int(_t / 3.7) % SCENES.size()
	if s != _scene:
		_scene = s
	glow = SCENES[_scene][0].lerp(SCENES[_scene][2], 0.4)
	queue_redraw()


func _p(u: float, v: float) -> Vector2:
	return (QUAD[0] as Vector2).lerp(QUAD[1], u).lerp((QUAD[3] as Vector2).lerp(QUAD[2], u), v)


func _draw() -> void:
	var c: Array = SCENES[_scene]
	draw_colored_polygon(PackedVector2Array(QUAD), c[0])
	var h := 0.55 + 0.06 * sin(_t)
	draw_colored_polygon(PackedVector2Array([_p(0, h), _p(1, h), _p(1, 1), _p(0, 1)]), c[1])
	var x := fmod(_t * 0.16, 0.7)
	draw_colored_polygon(PackedVector2Array([_p(0.1, x), _p(0.9, x), _p(0.9, x + 0.22), _p(0.1, x + 0.22)]), c[2])
