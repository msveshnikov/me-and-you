class_name ActionMenu
extends PanelContainer
## The list of things to do with an object. Keys: up/down + E, mouse and touch work too.

signal picked(item: Dictionary)
signal cancelled

var _items: Array = []
var _buttons: Array[Button] = []
var _at := 0
var _box := VBoxContainer.new()


func _ready() -> void:
	theme = Look.theme()
	add_theme_stylebox_override("panel", Look.box("panel", 14, 14))
	_box.add_theme_constant_override("separation", 4)
	add_child(_box)
	visible = false


func open(title: String, items: Array, at: Vector2) -> void:
	_items = items
	_buttons.clear()
	for c in _box.get_children():
		c.free()
	var l := Look.label(title, 24, Look.SOFT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_box.add_child(l)
	for i in items.size():
		var b := Look.button(items[i].title, func() -> void: _pick(i))
		b.custom_minimum_size = Vector2(250, 42)
		b.focus_mode = FOCUS_NONE
		b.mouse_entered.connect(func() -> void: _select(i))
		_box.add_child(b)
		_buttons.append(b)
	visible = true
	reset_size()
	var view := get_viewport_rect().size
	position = Vector2(clampf(at.x - size.x / 2.0, 12, view.x - size.x - 12), clampf(at.y - size.y - 16, 12, view.y - size.y - 12)).round()
	_select(0)
	Audio.play("open", 0.6)


func _select(i: int) -> void:
	_at = wrapi(i, 0, _buttons.size())
	for k in _buttons.size():
		_buttons[k].add_theme_stylebox_override("normal", Look.box("btn_hover" if k == _at else "btn", 12, 18))


func _pick(i: int) -> void:
	visible = false
	picked.emit(_items[i])


func close() -> void:
	if visible:
		visible = false
		Audio.play("close", 0.5)
		cancelled.emit()


func handle(event: InputEvent) -> bool:
	if not visible:
		return false
	if event.is_action_pressed("move_up", true):
		_select(_at - 1); Audio.play("hover")
	elif event.is_action_pressed("move_down", true):
		_select(_at + 1); Audio.play("hover")
	elif event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		Audio.play("click")
		_pick(_at)
	elif event.is_action_pressed("pause") or event.is_action_pressed("move_left") or event.is_action_pressed("move_right"):
		close()
	else:
		return false
	return true
