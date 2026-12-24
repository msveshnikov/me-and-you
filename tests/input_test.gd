extends SceneTree
## The game driven only by real input events, as a player does it:
## godot --headless --fixed-fps 30 -s tests/input_test.gd
var ok := 0
var bad := 0
var game: Node


func _init() -> void:
	_run.call_deferred()


func check(cond: bool, what: String) -> void:
	if cond: ok += 1
	else:
		bad += 1
		print("FAIL  ", what)


func sec(t: float) -> void:
	for i in int(t * 30.0): await process_frame


func key(code: Key, hold := 0.0) -> void:
	for down in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = code; e.keycode = code; e.pressed = down
		Input.parse_input_event(e)
		await sec(maxf(hold, 0.1) if down else 0.1)


func buttons(under: Node) -> Dictionary:
	var out := {}
	for b: Button in under.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and not b.is_queued_for_deletion(): out[b.text] = b
	return out


func click(under: Node, text: String) -> void:
	var b: Button = buttons(under).get(text)
	check(b != null, "кнопка «%s» есть" % text)
	if b: b.pressed.emit()
	await sec(0.3)


func _bytes(path: String, data: PackedByteArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE); f.store_buffer(data); f.close()


func window() -> Node:
	for n in game.find_children("*", "", true, false):
		if n is Control and n.has_method("build") and n.has_signal("closed") and not n.is_queued_for_deletion(): return n
	return null


func kind() -> String:      # class names of the game cannot be used here: they are compiled before the autoloads
	return window().get_script().resource_path.get_file() if window() else ""


func _run() -> void:
	var clock := root.get_node("Clock"); var album := root.get_node("Album"); var events := root.get_node("Events"); var saves := root.get_node("SaveGame")
	var Places: Script = load("res://scripts/world/places.gd")
	var photos_before: Array = album.photos.duplicate()
	change_scene_to_file("res://scenes/main_menu.tscn")
	await sec(0.5)
	saves.prepare_new()
	current_scene._go()
	await sec(1.0)
	game = current_scene
	var liza: Node = game.people[0]; var stepa: Node = game.people[1]
	await sec(6)
	for p: Node in game.people: p.get_node("Brain").set_process(false)
	check(liza.controlled and liza.activity != null, "Лиза в кровати")
	await key(KEY_S, 0.5)
	await sec(0.7)
	check(liza.activity == null, "WASD поднимает с кровати")
	liza.needs.energy = 80.0; stepa.needs.energy = 80.0
	game.acts.release(stepa); await sec(1)

	# E finds something at every place, walks there and does it
	for place: String in Places.DB:
		if not game.flat.has_condition(Places.DB[place].get("if", "")): continue
		var spot: Dictionary = Places.DB[place].spots[0]
		if liza.activity != null: game.acts.release(liza); await sec(0.6)
		stepa.position = Vector2(230, 440) if place != "hall" else Vector2(390, 240)
		for c: Node in game.cats: c.position = Vector2(300, 420); c.set_process(false)
		liza.position = spot.approach; liza.stop_walking(); liza.carrying = ""
		liza.look_at_point(spot.at if spot.at != spot.approach else Places.DB[place].focus)
		await sec(0.2)
		var t: Dictionary = game.control._target
		check(not t.is_empty(), "%s: есть подсказка" % place)
		check(t.get("place", "") == place, "%s: предлагается именно он, а не %s" % [place, t.get("place", t.get("kind", "ничего"))])
		await key(KEY_E)
		var had_menu: bool = game.hud.menu.visible
		if had_menu: await key(KEY_E)
		var began := false
		for i in 30:
			await process_frame
			began = began or liza.activity != null
		check(began, "%s: действие по E началось" % place)
		var g := 0.0
		while liza.activity != null and liza.activity.is_timed() and g < 30.0: await sec(0.2); g += 0.2
		if liza.activity != null: await key(KEY_A, 0.4); await sec(0.6)
		check(liza.activity == null, "%s: ходьба прерывает" % place)

	# the partner: menu, arrows, hug
	stepa.position = Vector2(470, 215); liza.position = Vector2(448, 215); liza.facing = "right"; liza.carrying = ""; stepa.carrying = ""
	await sec(0.3)
	check(game.control._target.get("kind", "") == "person", "подсказка у Стёпы")
	await key(KEY_E)
	check(game.hud.menu.visible, "меню у Стёпы")
	await key(KEY_DOWN)
	await key(KEY_E)
	await sec(1)
	check(game.acts._pair_node.visible and game.acts._pair.act == Places.PAIR.kiss, "второй пункт - поцелуй")
	await sec(5)
	await key(KEY_E); await key(KEY_ESCAPE)
	check(not game.hud.menu.visible and window() == null, "Esc закрывает меню, а не ставит паузу")
	game.cats[0].position = liza.position + Vector2(-14, 0); liza.facing = "left"; await sec(0.2)
	check(game.control._target.get("kind", "") == "cat", "кошку можно погладить")
	await key(KEY_TAB)
	check(stepa.controlled and not liza.controlled, "Tab переключает")
	await key(KEY_TAB)

	# windows
	await key(KEY_ESCAPE)
	check(paused and kind() == "pause_window.gd", "Esc - пауза")
	await click(window(), "Сохранить")
	check(buttons(window()).has("Сохранено"), "сохранение подтверждается")
	root.propagate_notification(1007); await sec(0.3)      # Back button of Android
	check(not paused and window() == null, "«Назад» закрывает паузу")
	root.propagate_notification(1007); await sec(0.3)
	check(kind() == "pause_window.gd", "«Назад» ставит паузу")
	await key(KEY_ESCAPE)
	check(not paused and window() == null, "Esc закрывает паузу")
	await key(KEY_C)
	check(kind() == "calendar_window.gd", "C - календарь")
	var n: int = events.custom.size()
	var edit: LineEdit = window().find_children("*", "LineEdit", true, false)[0]
	edit.text = "Проверка"
	var was: String = "Каждый год" if buttons(window()).has("Каждый год") else "Один раз"
	await click(window(), was)
	check(not buttons(window()).has(was), "повтор переключается")
	await click(window(), "Добавить")
	check(events.custom.size() == n + 1, "событие добавлено")
	await click(window(), "Убрать")
	check(events.custom.size() == n, "событие удалено")
	await key(KEY_ESCAPE)
	var dir := OS.get_cache_dir().path_join("may_test"); DirAccess.make_dir_recursive_absolute(dir)
	var files := PackedStringArray()
	for i in 5:
		var im := Image.create(400 + i * 50, 300, false, Image.FORMAT_RGB8); im.fill(Color.from_hsv(i / 5.0, 0.4, 0.9))
		files.append(dir.path_join("p%d" % i))
		if i % 2: _bytes(files[-1], im.save_jpg_to_buffer())      # no extensions, as Android gives them
		else: _bytes(files[-1], im.save_png_to_buffer())
	await key(KEY_F)
	check(kind() == "album_window.gd", "F - альбом")
	album.add_files(files); await sec(0.3)
	check(album.photos.size() == photos_before.size() + 5, "пять фотографий добавлены")
	await click(window(), "Вперёд ›")
	check(window()._spread == 1, "страница листается")
	window()._open(0); await sec(0.2)
	var first: String = album.photos[0]
	await click(window(), "Сдвинуть позже")
	check(album.photos[1] == first, "порядок меняется")
	await key(KEY_ESCAPE)
	check(kind() == "album_window.gd", "Esc из просмотра возвращает в альбом")
	for p: String in album.photos.duplicate():
		if p in photos_before: continue
		window()._open(album.photos.find(p)); await sec(0.1)
		await click(window(), "Убрать"); await click(window(), "Точно убрать?")
	check(album.photos == photos_before, "фотографии убраны после подтверждения")
	await key(KEY_ESCAPE)
	check(window() == null and not paused, "альбом закрыт")
	for f in files: DirAccess.remove_absolute(f)
	DirAccess.remove_absolute(dir)
	print("ИТОГ: %d проверок прошло, %d нет" % [ok, bad])
	saves.game = null
	quit(1 if bad else 0)
