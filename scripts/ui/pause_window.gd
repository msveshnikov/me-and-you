class_name PauseWindow
extends Overlay


func build() -> void:
	var v := Look.window(self, "Пауза", 440, close)
	v.add_child(Look.button("Продолжить", close))
	var save := Look.button("Сохранить", func() -> void: pass)
	save.pressed.connect(func() -> void: save.text = "Сохранено" if SaveGame.store() else "Не удалось сохранить")
	v.add_child(save)
	v.add_child(Look.button("Настройки", func() -> void:
		var s := SettingsWindow.new()
		s.pauses = false
		add_child(s)))
	v.add_child(Look.button("В главное меню", func() -> void:
		SaveGame.store()
		SaveGame.game = null
		get_tree().paused = false
		get_tree().change_scene_to_file("res://scenes/main_menu.tscn")))
