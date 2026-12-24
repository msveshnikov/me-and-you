extends SceneTree
## Screenshots:  xvfb-run -a -s "-screen 0 1280x720x24" godot --rendering-driver opengl3 --resolution 1280x720 -s tests/shots.gd -- <folder> [names]
var game: Node
var dir := ""
var only: PackedStringArray


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	dir = a[0]; only = a.slice(1)
	_run.call_deferred()


func sec(t: float) -> void:
	var s := 0.0
	while s < t:
		await process_frame
		s += root.get_process_delta_time()


func want(n: String) -> bool: return only.is_empty() or n in only


func shot(n: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dir + "/" + n + ".png")
	print("shot ", n)


func put(i: int, place: String, act: String, spot := 0) -> void:
	var p: Node = game.people[i]
	game.acts.end_pair()
	game.acts._leave_effects(p)
	p.activity = null
	game.acts.resume(p, {"place": place, "spot": spot, "action": act, "together": true})


func stand(i: int, at: Vector2, facing := "down") -> void:
	var p: Node = game.people[i]
	game.acts._leave_effects(p)
	p.activity = null
	p.position = at; p.facing = facing; p.stop_walking()


func _run() -> void:
	var clock := root.get_node("Clock"); var weather := root.get_node("Weather"); var saves := root.get_node("SaveGame")
	if want("menu"):
		change_scene_to_file("res://scenes/main_menu.tscn")
		await sec(1.0)
		await shot("menu")
	if "touch" in only: Input.emulate_touch_from_mouse = true
	saves.prepare_new()
	clock.month = 12; clock.day = 24; clock.year = 2026
	weather.kind = 3
	change_scene_to_file("res://scenes/game.tscn")
	await process_frame; await process_frame
	game = current_scene
	for p: Node in game.people: p.get_node("Brain").set_process(false)
	if want("wake"):
		await sec(3.8); await shot("wake")
	while game.control.locked: await process_frame
	game.hud._fade.color.a = 0.0
	clock.minutes = 11 * 60; game._zoom = 0
	stand(0, Vector2(395, 100)); stand(1, Vector2(425, 230), "left")
	await sec(1.5)
	if want("day"): await shot("day")
	game._zoom = 1
	put(0, "sofa", "tv2", 0); put(1, "sofa", "tv2", 1); clock.minutes = 21 * 60; await sec(2.5)
	if want("tv"): await shot("tv")
	for id: String in ["hug", "kiss", "back", "pat"]:
		if not want(id): continue
		stand(0, Vector2(470, 215)); stand(1, Vector2(448, 215)); clock.minutes = 14 * 60
		game.acts.start_pair(game.people[1], id)
		while not game.acts._pair_node.visible: await process_frame
		await sec(1.2); await shot(id)
		game.acts.end_pair()
	if want("table"):
		put(0, "table", "sit2", 0); put(1, "table", "sit2", 1); game.people[0].carrying = "tea"; game.people[1].carrying = "coffee"; await sec(1.5); await shot("table")
		put(0, "table", "sit", 2); put(1, "table", "sit", 3); await sec(1.0); await shot("table2")
		game.people[0].carrying = ""; game.people[1].carrying = ""
	if want("pc"):
		put(0, "armchair", "read"); put(1, "computer", "work"); game.control.take(game.people[1]); await sec(2); await shot("pc")
	if want("kitchen"):
		put(0, "stove", "tea"); put(1, "fridge", "snack"); await sec(1); await shot("kitchen"); await sec(4)
	if want("bed"):
		clock.minutes = 23 * 60; put(0, "bed", "sleep", 0); put(1, "bed", "rest2", 1); await sec(2); await shot("bed")
	if want("bath"):
		clock.minutes = 9 * 60; put(1, "bath_sink", "teeth"); stand(0, Vector2(230, 300), "left"); await sec(2); await shot("bath")
	if want("summer"):
		clock.month = 7; clock.day = 5; clock.minutes = 13 * 60; weather.kind = 0; game._zoom = 0; game.flat.refresh_season(true)
		stand(0, Vector2(500, 130), "right"); put(1, "balcony_chair", "sit"); game._greet_holiday(); await sec(4); await shot("summer")
	if want("autumn"):
		clock.month = 10; clock.day = 12; clock.minutes = 18 * 60 + 10; weather.kind = 2; game._zoom = 1; game.flat.refresh_season(true)
		put(0, "window", "look2", 0); put(1, "window", "look2", 1); game.control.take(game.people[0]); await sec(5); await shot("autumn")
	if want("ui"):
		clock.month = 5; clock.day = 24; clock.minutes = 12 * 60
		stand(0, Vector2(430, 215)); stand(1, Vector2(452, 215), "left"); await sec(1)
		game.control.interact(); await sec(0.5); await shot("ui_menu"); game.hud.menu.close()
		for w: Array in [["ui_calendar", load("res://scripts/ui/calendar_window.gd")], ["ui_album", load("res://scripts/ui/album_window.gd")], ["ui_pause", load("res://scripts/ui/pause_window.gd")], ["ui_settings", load("res://scripts/ui/settings_window.gd")]]:
			var o: Node = w[1].new(); game.show_window(o); await sec(0.4); await shot(w[0]); o.close(); await process_frame; await process_frame
	if "touch" in only:      # the phone interface
		clock.minutes = 14 * 60; game._zoom = 1; game.hud._set_joy(Vector2(40, -10)); game.control.set_physics_process(false)
		stand(0, Vector2(430, 215)); put(1, "sofa", "tv2", 1); await sec(1.0); await shot("touch")
		var a: Node = load("res://scripts/ui/calendar_window.gd").new(); game.show_window(a); await sec(0.4); await shot("touch_calendar"); a.close(); await sec(0.2)
	if "cover" in only:
		clock.month = 12; clock.day = 24; clock.minutes = 20 * 60; weather.kind = 3; game._zoom = 1; game.flat.refresh_season(true)
		game.hud.visible = false
		for c: Node in game.cats: c.set_process(false)
		game.cats[0].state = "sit"; game.cats[0].position = Vector2(452, 178); game.cats[1].state = "sit"; game.cats[1].position = Vector2(478, 186)
		for c: Node in game.cats: c._show(0.0)
		put(0, "sofa", "tv2", 0); put(1, "sofa", "tv2", 1); game.control.take(game.people[1]); await sec(4)
		game.acts.hearts.burst(Vector2(375, 95), 7); await sec(0.9); await shot("cover")
	if want("cats"):
		for c: Node in game.cats: c.set_process(false)
		game.cats[0].state = "sit"; game.cats[0].position = Vector2(360, 300); game.cats[1].state = "walk"; game.cats[1].facing = "left"; game.cats[1].position = Vector2(330, 350)
		for c: Node in game.cats: c._show(0.0)
		game.control.take(game.people[0]); stand(0, Vector2(385, 300), "left"); clock.minutes = 15 * 60; await sec(1.5); await shot("cats")
	saves.game = null
	quit()
