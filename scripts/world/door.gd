class_name Door
extends Node2D
## Opens by itself when somebody comes close.

var center := Vector2.ZERO
var sound := "door"
var is_open := false
var _closed: Sprite2D
var _open: Node2D


func setup(closed: Sprite2D, open_view: Node2D, at: Vector2, sfx: String) -> void:
	_closed = closed
	_open = open_view
	center = at
	sound = sfx
	add_child(open_view)
	open_view.visible = false


func update_state(people: Array, cats: Array) -> void:
	var near := false
	var by_person := false
	for p: Node2D in people:
		if p.position.distance_to(center) < (30.0 if is_open else 24.0):
			near = true
			by_person = true
	for c: Node2D in cats:
		near = near or c.position.distance_to(center) < 18.0
	if near != is_open:
		is_open = near
		_closed.visible = not near
		_open.visible = near
		if by_person or not near:
			Audio.play(sound, 0.35 if near else 0.2, 0.05)
