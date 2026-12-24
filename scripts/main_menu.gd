extends Control
## First screen: ME AND YOU, continue / new game / settings / exit.

@onready var box: VBoxContainer = $Center/Box

var _t := 0.0
var _ask := false


func _ready() -> void:
	theme = Look.theme()
	Clock.running = false
	get_tree().paused = false
	$Center/Box/Title.add_theme_font_size_override("font_size", 88)
	$Center/Box/Title.add_theme_font_override("font", Look.title_font())
	$Center/Box/Title.add_theme_color_override("font_color", Look.INK)
	$Center/Box/Sub.add_theme_font_size_override("font_size", 24)
	$Center/Box/Sub.add_theme_color_override("font_color", Look.SOFT)
	_buttons()


func _buttons() -> void:
	for c in box.get_children():
		if c is Button or c.has_meta("temp"):
			c.queue_free()
	var add := func(text: String, f: Callable) -> Button:
		var b := Look.button(text, f, 340)
		b.size_flags_horizontal = SIZE_SHRINK_CENTER
		box.add_child(b)
		return b
	var first: Button
	if _ask:
		var l := Look.label("Начать заново? Прежняя история\nбудет заменена новой", 24)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.set_meta("temp", true)
		box.add_child(l)
		first = add.call("Нет, вернуться", func() -> void: _ask = false; _buttons())
		add.call("Да, новая игра", _new_game)
	else:
		if SaveGame.exists():
			first = add.call("Продолжить", func() -> void: if SaveGame.prepare_continue(): _go())
		var n: Button = add.call("Новая игра", func() -> void:
			if SaveGame.exists():
				_ask = true
				_buttons()
			else:
				_new_game())
		if first == null:
			first = n
		add.call("Настройки", func() -> void:
			var s := SettingsWindow.new()
			s.pauses = false
			add_child(s))
		if not OS.has_feature("web"):
			add.call("Выйти", func() -> void: get_tree().quit())
	first.grab_focus.call_deferred()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if _ask:
			_ask = false
			_buttons()
		elif OS.has_feature("mobile"):
			get_tree().quit()


func _new_game() -> void:
	SaveGame.prepare_new()
	_go()


func _go() -> void:
	var t := create_tween()
	t.tween_property($Fade, "color:a", 1.0, 0.5)
	t.tween_callback(func() -> void: get_tree().change_scene_to_file("res://scenes/game.tscn"))


func _process(delta: float) -> void:
	_t += delta
	var view := get_viewport_rect().size     # the flat drifts slowly behind the menu
	var k := maxf(view.x / 640.0, view.y / 510.0) * 1.25
	var pic: TextureRect = $Flat
	pic.size = Vector2(640, 510) * k
	var room := pic.size - view
	pic.position = -room * Vector2(0.5 + 0.5 * sin(_t * 0.05), 0.5 + 0.5 * cos(_t * 0.037))
