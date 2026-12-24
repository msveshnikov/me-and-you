class_name Person
extends CharacterBody2D
## Liza or Stepa: movement, animation, needs. What to do is decided by the player or by Brain,
## how it is done - by Interactions.

signal arrived
signal stepped_away

const WALK := 62.0
const RUN := 98.0

@export var id := "liza"
@export var title := "Лиза"

var facing := "down"
var controlled := false
var activity: Activity = null
var pair_busy := false             # hugging, kissing...
var carrying := ""                 # tea, coffee, snack
var needs := {"energy": 80.0, "food": 70.0, "fun": 60.0, "love": 55.0, "clean": 75.0}
var idle_time := 0.0
var stream_offset := 0.0

var sheet: Sheet
var _path := PackedVector2Array()
var _path_run := false
var _anim := 0.0
var _blink := 2.0
var _step := 0
var _glide: Tween
var gliding := false
var _drink := 0.0

@onready var sprite: Sprite2D = $Sprite
@onready var held: Sprite2D = $Held
@onready var zzz: Sprite2D = $Zzz
@onready var shadow: Sprite2D = $Shadow


func _ready() -> void:
	sheet = Sheet.people(id)
	sprite.texture = sheet.texture
	sprite.region_enabled = true
	sprite.centered = false
	sprite.position = Vector2(-22, -sheet.size.y + 1)
	stream_offset = randf() * 5.0


func other() -> Person:
	for p: Person in get_tree().get_nodes_in_group("people"):
		if p != self:
			return p
	return null


# --- state -------------------------------------------------------------------------------------

func is_asleep() -> bool:
	return activity != null and activity.phase == Activity.Phase.DO and activity.id() == "sleep"


func is_seated() -> bool:
	return activity != null and activity.phase == Activity.Phase.DO and activity.body_position().distance_to(activity.spot_data().approach) > 2.0


func is_walking() -> bool:
	return not _path.is_empty()


func status_text() -> String:
	if pair_busy:
		return get_meta("pair_status", "обнимается")
	if activity != null:
		if activity.phase != Activity.Phase.DO:
			return "идёт: " + (Places.DB[activity.place].name as String).to_lower()
		return activity.action.status
	if has_meta("errand") and get_meta("errand") != "":
		return get_meta("errand")
	return "гуляет по квартире" if is_walking() or velocity.length() > 5 else "ничем не занимается"


# --- movement ----------------------------------------------------------------------------------

func walk_path(points: PackedVector2Array, run := false) -> void:
	_path = points
	_path_run = run
	if points.is_empty():
		arrived.emit.call_deferred()


func stop_walking() -> void:
	_path = PackedVector2Array()
	velocity = Vector2.ZERO


func glide(to: Vector2, time := 0.22) -> void:
	if _glide:
		_glide.kill()
	gliding = true
	_glide = create_tween()
	_glide.tween_property(self, "position", to, time).set_trans(Tween.TRANS_SINE)
	_glide.tween_callback(func() -> void:
		gliding = false
		stepped_away.emit())


## Moves by the player's input. Returns true when something was pressed.
func drive(input: Vector2, run: bool) -> bool:
	if input.length() < 0.2:
		if _path.is_empty():
			velocity = Vector2.ZERO
		return false
	_path = PackedVector2Array()
	velocity = input.limit_length(1.0) * (RUN if run else WALK)
	_face(velocity)
	move_and_slide()
	return true


func _physics_process(delta: float) -> void:
	if _path.is_empty():
		return
	var speed := RUN if _path_run else WALK
	var left := speed * delta
	while left > 0.0 and not _path.is_empty():
		var d := _path[0] - position
		if d.length() <= left:
			position = _path[0]
			left -= d.length()
			_path.remove_at(0)
		else:
			velocity = d.normalized() * speed
			_face(velocity)
			position += d.normalized() * left
			left = 0.0
	if _path.is_empty():
		velocity = Vector2.ZERO
		arrived.emit()


func _face(v: Vector2) -> void:
	if absf(v.x) > absf(v.y) * 1.05:
		facing = "right" if v.x > 0 else "left"
	elif absf(v.y) > 0.01:
		facing = "down" if v.y > 0 else "up"


func look_at_point(p: Vector2) -> void:
	_face(p - position)


# --- picture -----------------------------------------------------------------------------------

func _process(delta: float) -> void:
	_blink -= delta
	if _blink < -0.13:
		_blink = randf_range(2.0, 5.5)
	var moving := velocity.length() > 5.0 and not gliding
	idle_time = 0.0 if moving or activity != null or pair_busy else idle_time + delta
	var frame := ""
	var lift := 0.0
	if moving:
		_anim += delta * (velocity.length() / WALK) * 7.0
		var k := int(_anim) % 4
		frame = "walk_%s_%d" % [facing, k]
		if k != _step:
			_step = k
			if k % 2 == 0:
				Audio.play("step%d" % (randi() % 4), 0.5 if controlled else 0.22, 0.1)
		lift = 0.0 if k % 2 == 0 else -1.0
	else:
		_anim = 0.0
		frame = _still_frame()
	sprite.region_rect = sheet.rect(frame)
	sprite.position.y = -sheet.size.y + 1 + lift + _breath()
	shadow.visible = not is_seated() and not pair_busy
	_update_held(delta)
	zzz.visible = is_asleep()
	if zzz.visible:
		var t := fmod(Time.get_ticks_msec() / 1000.0 + stream_offset, 2.4) / 2.4
		zzz.position = Vector2(12 + sin(t * 6.0) * 2.0, -44 - t * 12.0)
		zzz.modulate.a = sin(t * PI)


func _breath() -> float:
	if activity != null and activity.phase == Activity.Phase.DO:
		if activity.action.get("loop", "") == "typing":
			return -float(int(Time.get_ticks_msec() / 170.0 + stream_offset) % 5 == 0)
		if activity.id() in ["dishes", "wash", "teeth", "sort"]:
			return -float(int(Time.get_ticks_msec() / 260.0) % 2)
		if activity.pose() == "lie":
			return 0.0
	return -float(fmod(Time.get_ticks_msec() / 1000.0 + stream_offset, 2.6) > 1.9)


func _still_frame() -> String:
	var shut := _blink < 0.0
	if activity != null and activity.phase != Activity.Phase.GO:
		var pose := activity.pose()
		if pose == "lie":
			return "sleep" if is_asleep() or shut else "rest"
		if pose == "sit_down":
			return "sit_blink" if shut or (activity.together and fmod(activity.time, 14.0) > 11.0) else "sit_down"
		if pose.begins_with("sit"):
			return pose
	if shut and facing != "up":
		return "blink_" + facing
	return "idle_" + facing


## A cup, a plate or a book in the hands
func _update_held(delta: float) -> void:
	var what := carrying
	if activity != null and activity.phase == Activity.Phase.DO and activity.action.has("prop"):
		what = activity.action.prop
	held.visible = what != "" and not pair_busy and not (activity != null and activity.phase == Activity.Phase.DO and activity.pose() == "lie")
	if not held.visible:
		return
	held.texture = load("res://assets/props/%s.png" % what)
	var f := facing
	if is_seated():
		f = {"sit_left": "left", "sit_right": "right", "sit_up": "up"}.get(activity.pose(), "down")
	held.show_behind_parent = f == "up"
	var y := -14.0 if is_seated() else -15.0
	if _drink > 0.0:
		_drink -= delta
		y -= 6.0
	elif is_seated() and carrying != "" and randf() < delta * 0.25:
		_drink = 0.9
		Audio.play("sip" if carrying != "snack" else "eat", 0.4)
	held.position = Vector2({"left": -9, "right": 9, "up": 6, "down": 0}[f], y)


# --- needs -------------------------------------------------------------------------------------

func change_need(n: String, v: float) -> void:
	needs[n] = clampf(needs[n] + v, 0.0, 100.0)


func live(delta: float) -> void:
	if is_asleep():
		change_need("energy", delta * 0.2)
		return
	change_need("energy", -delta * 0.085)
	change_need("food", -delta * 0.11)
	change_need("fun", -delta * 0.12)
	change_need("love", -delta * 0.16)
	change_need("clean", -delta * 0.07)
	if activity != null and activity.phase == Activity.Phase.DO:
		for n: String in activity.action.get("needs", {}):
			change_need(n, activity.action.needs[n] * delta)


func capture() -> Dictionary:
	var d := {"x": position.x, "y": position.y, "facing": facing, "needs": needs, "carrying": carrying}
	if activity != null and activity.phase == Activity.Phase.DO and not activity.is_timed():
		var a := activity.spot_data().approach as Vector2
		d.x = a.x; d.y = a.y
		d["activity"] = {"place": activity.place, "spot": activity.spot, "action": activity.action.id, "limit": activity.limit, "time": activity.time, "together": activity.together}
	return d


func restore(d: Dictionary) -> void:
	position = Vector2(d.get("x", 390), d.get("y", 240))
	facing = d.get("facing", "down") if d.get("facing", "down") in ["down", "up", "left", "right"] else "down"
	carrying = d.get("carrying", "")
	for n: String in needs:
		needs[n] = clampf(d.get("needs", {}).get(n, needs[n]), 0.0, 100.0)
