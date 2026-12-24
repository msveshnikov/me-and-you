class_name Furniture
extends StaticBody2D
## One piece of furniture: sprite, collision and the season it belongs to.
## `position.y` is the depth line, so the sprite covers whoever stands behind it.

var id := ""
var solids: Array[Rect2] = []
var soft := false           # cats may walk over it
var season := ""
var sprite := Sprite2D.new()
var enabled := true


func setup(d: Dictionary) -> void:
	id = d.id
	name = id.to_pascal_case()
	soft = d.soft
	season = d.season
	position = Vector2(0, d.sort)
	sprite.texture = load("res://assets/furniture/%s.png" % id)
	sprite.centered = false
	sprite.position = Vector2(d.pos[0], d.pos[1]) - position
	add_child(sprite)
	for r: Array in d.solid:
		var rect := Rect2(r[0], r[1], r[2] - r[0], r[3] - r[1])
		solids.append(rect)
		var shape := CollisionShape2D.new()
		shape.shape = RectangleShape2D.new()
		(shape.shape as RectangleShape2D).size = rect.size
		shape.position = rect.get_center() - position
		add_child(shape)


func center() -> Vector2:
	return position + sprite.position + sprite.texture.get_size() / 2.0


func set_enabled(on: bool) -> void:
	enabled = on
	visible = on
	for c in get_children():
		if c is CollisionShape2D:
			(c as CollisionShape2D).set_deferred("disabled", not on)
