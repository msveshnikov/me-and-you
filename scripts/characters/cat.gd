class_name Cat
extends Node2D
## Yuna and Richard: they live on their own - sleep, eat, sit, wander, come to people.
## Names, looks and habits are in data/cats.json.

const FPS := 7.0

var id := ""
var title := ""
var state := "sleep"          # sleep, lie, sit, eat, walk, perch
var goal := ""                # what to do after walking
var left := 10.0
var facing := "right"
var flat: Apartment
var food := 70.0
var cfg := {}

var _path := PackedVector2Array()
var _anim := 0.0
var _blink := 3.0
var _sheet: Sheet
var _purr := 0.0

@onready var sprite: Sprite2D = $Sprite
@onready var shadow: Sprite2D = $Shadow


func setup(cat_id: String, data: Dictionary, apartment: Apartment) -> void:
	id = cat_id
	cfg = data
	title = data.name
	flat = apartment
	_sheet = Sheet.new(load(data.sheet), JSON.parse_string(FileAccess.get_file_as_string("res://data/cats_frames.json")))
	sprite.texture = _sheet.texture
	sprite.region_enabled = true
	sprite.centered = false
	sprite.position = Vector2(-16, -23)
	position = _bed()
	left = randf_range(12, 35)


func _bed() -> Vector2:
	return Vector2(cfg.bed[0], cfg.bed[1])


func status_text() -> String:
	return {"sleep": "спит", "lie": "отдыхает", "sit": "сидит", "eat": "ест", "walk": "гуляет", "perch": "сидит на когтеточке"}[state]


func _process(delta: float) -> void:
	food = maxf(0.0, food - delta * 0.12)
	_blink -= delta
	if _blink < -0.2:
		_blink = randf_range(2.0, 6.0)
	if _purr > 0.0:
		_purr -= delta
		if _purr <= 0.0:
			Audio.loop("purr_" + id, "purr", 0.0)
	if state == "walk":
		_walk(delta)
	else:
		left -= delta
		if state == "eat":
			food = minf(100.0, food + delta * 9.0)
			flat.state.bowls[id] = maxf(0.0, flat.state.bowls[id] - delta * 0.05)
		if left <= 0.0:
			_decide()
	_show(delta)


func _walk(delta: float) -> void:
	var step: float = cfg.speed * delta
	while step > 0.0 and not _path.is_empty():
		var d := _path[0] - position
		if d.length() <= step:
			position = _path[0]
			step -= d.length()
			_path.remove_at(0)
		else:
			position += d.normalized() * step
			step = 0.0
			facing = ("right" if d.x > 0 else "left") if absf(d.x) > absf(d.y) else ("down" if d.y > 0 else "up")
	if _path.is_empty():
		_arrive()


func _go(to: Vector2, then: String) -> void:
	_path = flat.cat_nav.path(position, to)
	goal = then
	state = "walk"
	if _path.is_empty():
		_arrive()


func _arrive() -> void:
	state = goal if goal != "" else "sit"
	goal = ""
	match state:
		"sleep":
			position = _bed()
			left = randf_range(40, 110)
		"lie": left = randf_range(15, 40)
		"eat":
			facing = "up"
			left = randf_range(4, 7)
		"perch":
			position = Vector2(326, 319)
			left = randf_range(20, 50)
		_: left = randf_range(6, 18)


func _decide() -> void:
	if state == "perch":
		position = flat.cat_nav.free_point(Vector2(330, 338))
	if state == "sleep" and Clock.is_night() and randf() < 0.75:
		left = randf_range(30, 60)
		return
	var bowl := Vector2(cfg.bowl[0], cfg.bowl[1])
	if food < 40.0 and flat.state.bowls[id] > 0.05:
		_go(bowl, "eat")
		return
	var people := get_tree().get_nodes_in_group("people")
	var r := randf()
	if food < 25.0 and r < 0.6:      # the bowl is empty: ask a person
		var p: Person = people.pick_random()
		_go(flat.cat_nav.random_point(p.position, 26), "sit")
		Audio.play(cfg.voice, 0.4, 0.08)
	elif r < (0.5 if Clock.is_night() else 0.24):
		_go(_bed(), "sleep")
	elif r < 0.36 and not _perch_taken():
		_go(Vector2(330, 338), "perch")
	elif r < 0.62:
		var p: Person = people.pick_random()
		_go(flat.cat_nav.random_point(p.position, 34), "sit" if randf() < 0.6 else "lie")
	else:
		_go(flat.cat_nav.random_point(position, 130), "sit" if randf() < 0.7 else "lie")


func _perch_taken() -> bool:
	for c: Cat in get_tree().get_nodes_in_group("cats"):
		if c != self and (c.state == "perch" or c.goal == "perch"):
			return true
	return false


## The player strokes the cat
func pet() -> void:
	if state in ["walk", "eat"]:
		_path = PackedVector2Array()
		state = "sit"
	left = maxf(left, randf_range(5, 9))
	_purr = 3.2
	Audio.loop("purr_" + id, "purr", 0.6)
	if randf() < 0.4:
		Audio.play("mrr", 0.6, 0.08)


func _show(delta: float) -> void:
	var f := ""
	match state:
		"walk":
			_anim += delta * FPS
			f = "walk_%s_%d" % [facing, [0, 1, 0, 2][int(_anim) % 4]]
		"eat": f = "walk_up_0"
		"sleep": f = "sleep"
		"lie": f = "sleep" if _blink < 0.0 or _purr > 0.0 else "lie"
		_: f = "sit_blink" if _blink < 0.0 or _purr > 0.0 else "sit"
	sprite.region_rect = _sheet.rect(f)
	var y := -23.0
	if state == "perch":
		y -= 66.0
	if state == "eat":
		y += float(int(Time.get_ticks_msec() / 200.0) % 2)
	elif state == "sleep":
		y += float(fmod(Time.get_ticks_msec() / 1000.0 + position.x, 3.0) > 1.5)
	sprite.position.y = y
	shadow.visible = state in ["walk", "sit", "eat"]


func focus() -> Vector2:
	return position + Vector2(0, -92 if state == "perch" else -24)


func capture() -> Dictionary:
	return {"x": position.x, "y": position.y, "state": "sit" if state in ["walk", "eat"] else state, "left": left, "food": food}


func restore(d: Dictionary) -> void:
	position = Vector2(d.get("x", _bed().x), d.get("y", _bed().y))
	state = d.get("state", "sleep") if d.get("state", "sleep") in ["sleep", "lie", "sit", "perch"] else "sit"
	left = d.get("left", 10.0)
	food = d.get("food", 70.0)
