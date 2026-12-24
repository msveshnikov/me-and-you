class_name Game
extends Node2D
## The main scene: puts the systems together, handles sleep, holidays, camera, saving.

const ZOOMS := [2.0, 3.0, 4.0]

@onready var flat: Apartment = $Apartment
@onready var acts: Interactions = $Interactions
@onready var control: PlayerControl = $PlayerControl
@onready var hud: Hud = $Hud
@onready var camera: Camera2D = $Camera

var people: Array[Person] = []
var cats: Array[Cat] = []
var _zoom := 1
var _autosave := 0.0
var _overlay: Overlay
var _was_fast := false


func _ready() -> void:
	for id: String in ["liza", "stepa"]:
		var p: Person = load("res://scenes/person.tscn").instantiate()
		p.id = id
		p.title = {"liza": "Лиза", "stepa": "Стёпа"}[id]
		p.name = p.title
		flat.sorted.add_child(p)
		people.append(p)
	var cat_data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/cats.json"))
	for id: String in ["yuna", "richard"]:
		var c: Cat = load("res://scenes/cat.tscn").instantiate()
		flat.sorted.add_child(c)
		c.setup(id, cat_data[id], flat)
		cats.append(c)
	acts.setup(flat, people)
	acts.cats = cats
	acts.toast.connect(hud.toast)
	flat.fx.people = people
	for p in people:
		var b := Brain.new()
		b.name = "Brain"
		p.add_child(b)
		b.setup(p, acts)
	hud.setup(people)
	control.setup(acts, hud, people, cats)
	hud.open_album.connect(func() -> void: show_window(AlbumWindow.new()))
	hud.open_calendar.connect(func() -> void: show_window(CalendarWindow.new()))
	hud.open_pause.connect(func() -> void: show_window(PauseWindow.new()))
	flat.layout_changed.connect(_unstick)
	Clock.day_changed.connect(_on_new_day)
	Clock.morning_came.connect(_on_morning)
	SaveGame.game = self
	Clock.running = true
	if SaveGame.pending.is_empty():
		_begin_new()
	else:
		_restore(SaveGame.pending)
		SaveGame.pending = {}
		hud.veil(0.0, 1.0)
	camera.position = control.who.position
	camera.zoom = Vector2.ONE * ZOOMS[_zoom]
	camera.reset_smoothing()


func _exit_tree() -> void:
	Clock.running = false
	Clock.fast = false
	Audio.stop_loops()


# --- beginning ---------------------------------------------------------------------------------

func _begin_new() -> void:
	control.take(people[0])
	for i in 2:
		acts.resume(people[i], {"place": "bed", "spot": i, "action": "sleep2", "together": true})
		people[i].needs.energy = 90.0
	control.locked = true
	Clock.running = false
	hud.veil(0.0, 2.2)
	await _wait(3.0)
	Audio.play("morning", 0.7)
	for i in 2:      # both wake up in bed and look at each other for a moment
		people[i].activity.action = Places.action("bed", "rest2")
		people[i].activity.limit = 9.0 if i == 1 else -1.0
	acts.hearts.burst(Vector2(152, 72), 7)
	await _wait(1.6)
	control.locked = false
	Clock.running = true
	SaveGame.store()
	hud.toast("Доброе утро! Джойстик слева — встать и пойти" if Look.touch() else "Доброе утро! WASD или стрелки — встать и пойти", 5.0)
	await _wait(5.5)
	hud.toast("Кнопка E — действие рядом, портреты — смена персонажа" if Look.touch() else "E — действие рядом, Tab — переключиться между Лизой и Стёпой", 6.0)
	_greet_holiday()


func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec:
		await get_tree().process_frame
		t += get_process_delta_time()


# --- every frame -------------------------------------------------------------------------------

func _process(delta: float) -> void:
	for p in people:
		p.live(delta)
	for d in flat.doors:
		d.update_state(people, cats)
	_sleep_rules()
	_move_camera(delta)
	_autosave += delta
	if _autosave > 60.0:
		_autosave = 0.0
		SaveGame.store()


## Time is rewound only while both sleep. One sleeper changes nothing for the other.
func _sleep_rules() -> void:
	var both := people[0].is_asleep() and people[1].is_asleep()
	if both and not control.locked:
		var t := minf(people[0].activity.time, people[1].activity.time)
		if t > 2.0 and not Clock.fast:
			Clock.fast = true
			hud.menu.close()
			hud.veil(0.55, 1.2)
	elif not both and Clock.fast:
		Clock.fast = false
	if _was_fast and not Clock.fast:
		hud.veil(0.0, 1.5)
	_was_fast = Clock.fast


func _on_morning() -> void:
	Audio.play("morning", 0.7)
	for p in people:
		p.needs.energy = 100.0
		p.needs.food = minf(p.needs.food, 45.0)
		p.needs.clean = minf(p.needs.clean, 45.0)
		if p.activity != null and p.activity.place == "bed":
			p.activity.action = Places.action("bed", "rest2")
			p.activity.time = 0.0
			p.activity.limit = -1.0 if p.controlled else randf_range(4, 12)
	acts.hearts.burst(Vector2(152, 72), 5)
	hud.toast("Доброе утро! %s, %s" % [Clock.date_text(), Clock.weekday_text()], 4.0)
	_greet_holiday()
	SaveGame.store()


func _on_new_day() -> void:
	flat.refresh_season()
	for c in flat.state.bowls:
		flat.state.bowls[c] = maxf(0.0, flat.state.bowls[c] - 0.35)
	if not Clock.fast:
		_greet_holiday()


func _greet_holiday() -> void:
	var list := Events.today()
	if list.is_empty() or Clock.hour() < 5 and Events.today_kind() != "newyear":
		return
	for e: Dictionary in list:
		hud.toast("Сегодня: " + e.title, 6.0)
	if Events.today_kind() != "":
		Audio.play("holiday")
		$Confetti.restart()
		$Confetti.emitting = true


func _move_camera(delta: float) -> void:
	var z: float = lerpf(camera.zoom.x, ZOOMS[_zoom], minf(1.0, delta * 8.0))
	if absf(z - ZOOMS[_zoom]) < 0.01:
		z = ZOOMS[_zoom]
	camera.zoom = Vector2.ONE * z
	var view := get_viewport_rect().size / z
	var want := control.who.position + Vector2(0, -18)
	var margin := Vector2(24, 24)
	for axis in 2:       # stay inside the flat; centre it when it is smaller than the screen
		var lo := view[axis] / 2.0 - margin[axis]
		var hi: float = Apartment.SIZE[axis] - view[axis] / 2.0 + margin[axis]
		want[axis] = clampf(want[axis], lo, hi) if lo < hi else Apartment.SIZE[axis] / 2.0
	camera.position = camera.position.lerp(want, 1.0 - exp(-delta * 5.0))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if not control.locked:
			show_window(PauseWindow.new())
	elif event.is_action_pressed("album"):
		show_window(AlbumWindow.new())
	elif event.is_action_pressed("calendar"):
		show_window(CalendarWindow.new())
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_zoom = mini(_zoom + 1, ZOOMS.size() - 1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_zoom = maxi(_zoom - 1, 0)


func show_window(w: Overlay) -> void:
	if is_instance_valid(_overlay):
		w.free()
		return
	hud.menu.close()
	_overlay = w
	$Windows.add_child(w)


## The Christmas tree came or went: nobody should be left inside it
func _unstick() -> void:
	for p in people:
		if p.activity == null and not flat.nav.is_free(p.position):
			p.position = flat.nav.free_point(p.position)


# --- saving ------------------------------------------------------------------------------------

func capture() -> Dictionary:
	var d := {"controlled": control.who.id, "flat": flat.capture(), "people": {}, "cats": {}, "zoom": _zoom}
	for p in people:
		d.people[p.id] = p.capture()
		d.people[p.id]["brain"] = (p.get_node("Brain") as Brain).capture()
	for c in cats:
		d.cats[c.id] = c.capture()
	return d


func _restore(d: Dictionary) -> void:
	flat.restore(d.get("flat", {}))
	_zoom = clampi(int(d.get("zoom", 1)), 0, ZOOMS.size() - 1)
	for p in people:
		var s: Dictionary = d.get("people", {}).get(p.id, {})
		p.restore(s)
		(p.get_node("Brain") as Brain).restore(s.get("brain", {}))
		if s.has("activity"):
			acts.resume(p, s.activity)
		elif not flat.nav.is_free(p.position):
			p.position = flat.nav.free_point(p.position)
	for c in cats:
		c.restore(d.get("cats", {}).get(c.id, {}))
	control.take(people[1] if d.get("controlled", "liza") == "stepa" else people[0])
