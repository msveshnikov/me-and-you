class_name MonitorView
extends Node2D
## What is on the computer screen: "work" (lines of text) or "play" (a tiny platformer).

const R := Rect2(549, 223, 27, 11)
var mode := ""
var _t := 0.0


func _ready() -> void:
	visible = false


func _process(delta: float) -> void:
	if visible:
		_t += delta
		queue_redraw()


func _draw() -> void:
	if mode == "work":
		draw_rect(R, Color("eaf0f7"))
		draw_rect(Rect2(R.position, Vector2(R.size.x, 2)), Color("8fa9cc"))
		for i in 4:
			var n := fmod(_t * 5.0 - i * 9.0, 40.0)
			draw_rect(Rect2(R.position + Vector2(2, 3 + i * 2), Vector2(clampf(n, 0.0, 14.0 + (i * 7) % 9), 1)), Color("6b7590"))
	else:
		draw_rect(R, Color("8ecbe8"))
		draw_rect(Rect2(R.position + Vector2(0, 8), Vector2(R.size.x, 3)), Color("7cb56a"))
		for i in 3:
			var x := fposmod(i * 11.0 - _t * 9.0, 30.0) - 2.0
			if x > 0 and x < 24:
				draw_rect(Rect2(R.position + Vector2(floorf(x), 6), Vector2(2, 2)), Color("b06a4e"))
		var j := absf(sin(_t * 2.4)) * 4.0
		draw_rect(Rect2(R.position + Vector2(6, 6 - floorf(j)), Vector2(2, 2)), Color("e06a6a"))
