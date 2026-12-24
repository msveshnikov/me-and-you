extends SceneTree
## Headless check of the whole life:  godot --headless --fixed-fps 30 -s tests/logic_test.gd
## Uses its own save folder contents, so run it on a developer machine only.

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
	var s := 0.0
	while s < t:
		await process_frame
		s += 1.0 / 30.0


func until(f: Callable, limit := 40.0) -> bool:
	var s := 0.0
	while not f.call():
		await process_frame
		s += 1.0 / 30.0
		if s > limit:
			return false
	return true


func start_game() -> void:
	change_scene_to_file("res://scenes/game.tscn")
	await process_frame
	await process_frame
	game = current_scene


func _run() -> void:
	var clock := root.get_node("Clock")
	var events := root.get_node("Events")
	var saves := root.get_node("SaveGame")
	var weather := root.get_node("Weather")
	check(events.on(1, 4, 2027)[0].title == "День рождения Стёпы", "дата 01.04")
	check(events.on(21, 5, 2027).is_empty(), "21.05 не событие")
	check(events.FIXED.size() == 6, "шесть дат")
	check(clock.weekday(2026, 12, 24) == 3, "24.12.2026 - четверг")
	check(clock.days_in(2, 2028) == 29, "високосный год")
	for m in range(1, 13):
		check(weather.season_of(m) == ["winter", "winter", "spring", "spring", "spring", "summer", "summer", "summer", "autumn", "autumn", "autumn", "winter"][m - 1], "сезон %d" % m)

	saves.prepare_new()
	await start_game()
	var liza: Node = game.people[0]
	var stepa: Node = game.people[1]
	var acts: Node = game.acts
	check(liza.is_asleep() and stepa.is_asleep(), "начинают в кровати")
	var date0: int = clock.day
	await sec(6)
	check(not liza.is_asleep() and not stepa.is_asleep(), "проснулись")
	check(clock.day == date0 and clock.hour() == 8, "время в заставке не перемоталось")

	# every place can be reached from every room in winter and in summer
	var DB: Dictionary = load("res://scripts/world/places.gd").DB
	for month in [12, 7]:
		clock.month = month; clock.day = 20
		game.flat.refresh_season(true)
		for a: String in DB:
			for s: Dictionary in DB[a].spots:
				if DB[a].get("if", "") == "tree" and month == 7: continue
				for from: Vector2 in [Vector2(150, 230), Vector2(120, 320), Vector2(300, 320), Vector2(580, 150), Vector2(230, 440)]:
					var path: PackedVector2Array = game.flat.nav.path(from, s.approach)
					check(not path.is_empty() and path[-1].distance_to(s.approach) < 3.0, "месяц %d: путь %s -> %s" % [month, from, a])
				# the player's body fits there too
				liza.activity = null
				liza.position = s.approach
				check(not liza.test_move(Transform2D(0, s.approach), Vector2(0.01, 0.01)), "месяц %d: тело помещается у %s" % [month, a])
	clock.month = 12; clock.day = 24
	game.flat.refresh_season(true)
	check(game.flat.tree_time() and game.flat.furniture.xmas_tree.visible, "ёлка в декабре")

	# every single action, done by Liza while Stepa keeps living his own life
	liza.position = Vector2(390, 240)
	for place: String in DB:
		for act: Dictionary in DB[place].actions:
			liza.carrying = ""; stepa.carrying = ""
			if not game.flat.has_condition(act.get("if", "")): continue
			if act.get("with", "") == "partner":
				await until(func() -> bool: return acts.can_join(stepa) and not stepa.gliding, 60)
			else:
				if stepa.activity != null and stepa.activity.place == place: acts.release(stepa)
				await sec(0.4)
			var started: bool = acts.start(liza, place, act.id)
			check(started, "начать %s/%s" % [place, act.id])
			if not started: continue
			var reached := await until(func() -> bool: return liza.activity != null and liza.activity.phase == 2)
			check(reached, "дойти до %s/%s" % [place, act.id])
			if act.get("with", "") == "partner":
				check(await until(func() -> bool: return stepa.activity != null and stepa.activity.phase == 2 and stepa.activity.place == place), "Стёпа присоединился %s" % act.id)
				if act.id == "sleep2":
					acts.release(liza); acts.release(stepa)
			if act.type == "timed":
				check(await until(func() -> bool: return liza.activity == null, act.time + 5), "закончить %s/%s" % [place, act.id])
			else:
				await sec(1)
				check(liza.activity != null or act.id == "sleep2", "держится %s/%s" % [place, act.id])
	acts.release(liza)
	await sec(1)

	# tenderness, both ways, and the drink
	for id: String in ["hug", "kiss", "back", "pat"]:
		for who: Node in [liza, stepa]:
			await until(func() -> bool: return acts.can_join(who.other()) and not who.pair_busy and not who.gliding and not who.other().gliding, 60)
			acts.release(who); await sec(0.5)
			await until(func() -> bool: return acts.can_join(who.other()), 90)
			check(acts.start_pair(who, id), "%s: начать %s" % [who.title, id])
			check(await until(func() -> bool: return acts._pair_node.visible, 30), "%s: %s показано" % [who.title, id])
			check(await until(func() -> bool: return not liza.pair_busy and not stepa.pair_busy, 30), "%s: %s закончено" % [who.title, id])
			check(liza.sprite.visible and stepa.sprite.visible, "после %s оба видны" % id)
	stepa.carrying = ""
	liza.carrying = "tea"
	await until(func() -> bool: return acts.can_join(stepa), 60)
	stepa.carrying = ""
	acts.give_drink(liza)
	check(await until(func() -> bool: return stepa.carrying == "tea" or liza.carrying == "", 30), "чай передан")

	# one sleeps - time is not rewound; both sleep - it is
	clock.minutes = 21 * 60.0
	stepa.needs.energy = 100.0
	acts.start(liza, "bed", "sleep")
	await until(func() -> bool: return liza.is_asleep())
	await sec(5)
	check(not clock.fast, "спит одна Лиза - время идёт обычно")
	game.control.take(stepa)
	check(liza.is_asleep() and stepa.controlled, "переключение не будит")
	game.control.take(liza)
	check(liza.is_asleep(), "и обратно не будит")
	game.control.take(stepa)
	var day0: int = clock.day
	acts.start(stepa, "bed", "sleep")
	check(await until(func() -> bool: return clock.fast), "оба спят - перемотка")
	check(await until(func() -> bool: return clock.hour() == 7 and not clock.fast, 30), "наступило утро")
	check(clock.day == day0 + 1, "следующий день")
	await sec(1)
	check(not liza.is_asleep() and not stepa.is_asleep(), "оба проснулись")

	# save and load give the same state
	acts.start(stepa, "sofa", "tv")
	await until(func() -> bool: return stepa.activity != null and stepa.activity.phase == 2)
	liza.needs.fun = 33.0
	clock.minutes = 15 * 60 + 5
	check(saves.store(), "сохранить")
	var date := [clock.year, clock.month, clock.day]
	clock.day = 3; clock.minutes = 0.0
	check(saves.prepare_continue(), "прочитать сохранение")
	await start_game()
	await sec(0.5)
	check([clock.year, clock.month, clock.day] == date and clock.hour() == 15, "дата и время вернулись")
	check(game.people[1].activity != null and game.people[1].activity.id() == "tv" and game.people[1].controlled, "Стёпа смотрит телевизор")
	check(absf(game.people[0].needs.fun - 33.0) < 1.0, "потребности вернулись")
	# a broken file falls back to the previous save
	saves.store(); saves.store()
	saves.game = null
	var f := FileAccess.open("user://save.json", FileAccess.WRITE); f.store_string("{broken"); f.close()
	check(saves.prepare_continue(), "битый файл: берётся резервная копия")

	# two days on their own: nobody gets stuck, life is varied
	saves.game = game
	game.control.who.controlled = false
	game.control.locked = true
	var seen := {}
	var still := {0: 0.0, 1: 0.0}
	var worst := 0.0
	var pairs := 0; var was := false; var sleeps := 0; var was_fast := false
	var d0: int = clock.days_played
	var t := 0.0
	game.control.set_physics_process(false)
	while clock.days_played < d0 + 3 and t < 4500.0:
		await process_frame
		t += 1.0 / 30.0
		game.control.locked = false
		if clock.fast and not was_fast: sleeps += 1
		was_fast = clock.fast
		for i in 2:
			var p: Node = game.people[i]
			if p.activity != null and p.activity.phase == 2: seen[p.activity.place + "/" + p.activity.action.id] = seen.get(p.activity.place + "/" + p.activity.action.id, 0) + 1
			if p.activity == null and not p.is_walking() and not p.pair_busy: still[i] += 1.0 / 30.0
			else: still[i] = 0.0
			worst = maxf(worst, still[i])
			if p.activity == null and not p.gliding and not p.pair_busy and p.position.distance_to(game.flat.nav.free_point(p.position)) > 4.5:
				check(false, "%s стоит внутри мебели %s" % [p.title, p.position]); p.position = game.flat.nav.free_point(p.position)
		var now: bool = game.acts._pair_node.visible
		if now and not was: pairs += 1
		was = now
	print("дней: %d за %d с; занятий разных: %d; нежностей: %d; ночей с перемоткой: %d; самый долгий простой: %.1f с" % [clock.days_played - d0, t, seen.size(), pairs, sleeps, worst])
	var top := seen.keys(); top.sort_custom(func(a: String, b: String) -> bool: return seen[a] > seen[b])
	for k: String in top.slice(0, 40): print("   %-24s %4d с" % [k, seen[k] / 30])
	check(seen.size() >= 14, "жизнь разнообразна")
	check(pairs >= 3, "нежности по своей воле")
	check(sleeps >= 2, "сами ложатся спать")
	check(worst < 12.0, "никто не застывает")
	print("ИТОГ: %d проверок прошло, %d нет" % [ok, bad])
	quit(1 if bad else 0)
