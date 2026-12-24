class_name SettingsWindow
extends Overlay
## Volumes and window mode. Applied at once and saved.


func build() -> void:
	var v := Look.window(self, "Настройки", 560, close)
	_slider(v, "Музыка", Settings.music, Settings.set_music, false)
	_slider(v, "Звуковые эффекты", Settings.sfx, Settings.set_sfx, true)
	if not OS.has_feature("web") and not OS.has_feature("mobile"):
		var b := Look.button("", func() -> void: pass)
		var refresh := func() -> void: b.text = "Полный экран: " + ("да" if Settings.fullscreen else "нет")
		refresh.call()
		b.pressed.connect(func() -> void:
			Settings.set_fullscreen(not Settings.fullscreen)
			refresh.call())
		v.add_child(b)
	v.add_child(Look.button("Готово", close))


func _slider(v: VBoxContainer, title: String, value: float, setter: Callable, beep: bool) -> void:
	var row := HBoxContainer.new()
	v.add_child(row)
	var l := Look.label(title)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(l)
	var percent := Look.label("%d%%" % roundi(value * 100), 24, Look.SOFT)
	row.add_child(percent)
	var s := HSlider.new()
	s.min_value = 0; s.max_value = 1; s.step = 0.05
	s.value = value
	s.custom_minimum_size = Vector2(0, 36)
	s.value_changed.connect(func(x: float) -> void:
		setter.call(x)
		percent.text = "%d%%" % roundi(x * 100)
		if beep:
			Audio.play("click"))
	v.add_child(s)
