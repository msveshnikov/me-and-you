class_name Interactions
extends Node2D
## Carries out everything the characters do with furniture and with each other:
## walk up -> take the right position -> act -> get up. The same code serves the player and Brain.

signal toast(text: String)

const PAIR_ANCHOR := Vector2(-43, -65)      # feet of the couple on the pair sheet

var flat: Apartment
var people: Array[Person] = []
var cats: Array[Cat] = []

var _pair_sheet: Sheet
var _pair_node: Sprite2D
var _pair := {}               # a, b, act, time, left_person
var _wait := {}               # person -> Callable to run when it has got up
var _couple_time := 0.0

@onready var hearts: Hearts = $Hearts


func setup(apartment: Apartment, persons: Array[Person]) -> void:
	flat = apartment
	people = persons
	_pair_sheet = Sheet.people("pairs")
	_pair_node = Sprite2D.new()
	_pair_node.texture = _pair_sheet.texture
	_pair_node.region_enabled = true
	_pair_node.centered = false
	_pair_node.offset = PAIR_ANCHOR
	_pair_node.visible = false
	flat.sorted.add_child(_pair_node)
	for p in people:
		p.arrived.connect(_on_arrived.bind(p))
		p.stepped_away.connect(_on_glided.bind(p))


# --- questions ---------------------------------------------------------------------------------

func user_of(place: String, spot: int, except: Person = null) -> Person:
	for p in people:
		if p != except and p.activity != null and p.activity.place == place and p.activity.spot == spot:
			return p
	return null


func free_spot(place: String, who: Person) -> int:
	var best := -1
	var best_d := INF
	var spots: Array = Places.DB[place].spots
	for i in spots.size():
		if user_of(place, i, who) == null:
			var d := who.position.distance_to(spots[i].approach)
			# next to the partner is better than across the room
			if place in ["sofa", "bed", "table"] and i < 2 and user_of(place, 1 - i, who) != null:
				d -= 40.0
			if d < best_d:
				best_d = d
				best = i
	return best


func can_join(p: Person) -> bool:
	return not p.is_asleep() and not p.pair_busy and not (p.activity != null and p.activity.is_timed())


func is_available(place: String, act: Dictionary, who: Person) -> bool:
	var d: Dictionary = Places.DB[place]
	if not flat.has_condition(d.get("if", "")) or not flat.has_condition(act.get("if", "")):
		return false
	if act.get("with", "") == "partner":
		var o := who.other()
		if not can_join(o):
			return false
		for i: int in d.pair:
			var u := user_of(place, i, who)
			if u != null and u != o:
				return false
		return true
	return free_spot(place, who) >= 0


# --- furniture ---------------------------------------------------------------------------------

func start(who: Person, place: String, act_id: String, auto := false) -> bool:
	var act := Places.action(place, act_id)
	if act.is_empty() or who.pair_busy or not is_available(place, act, who):
		return false
	if act.get("with", "") == "partner":
		var o := who.other()
		var pair: Array = Places.DB[place].pair
		var a: Vector2 = Places.DB[place].spots[pair[0]].approach
		var b: Vector2 = Places.DB[place].spots[pair[1]].approach
		var straight := who.position.distance_to(a) + o.position.distance_to(b) <= who.position.distance_to(b) + o.position.distance_to(a)
		if who.activity != null and who.activity.place == place and who.activity.spot in pair:
			straight = who.activity.spot == pair[0]
		elif o.activity != null and o.activity.place == place and o.activity.spot in pair:
			straight = o.activity.spot == pair[1]
		var limit: float = randf_range(act.auto[0], act.auto[1]) if act.has("auto") else -1.0
		_assign(who, place, pair[0] if straight else pair[1], act, limit if auto else -1.0, true)
		_assign(o, place, pair[1] if straight else pair[0], act, -1.0 if o.controlled else limit + randf_range(1, 5) if limit > 0 else -1.0, true)
		return true
	var limit := -1.0
	if auto and act.has("auto"):
		limit = randf_range(act.auto[0], act.auto[1])
	_assign(who, place, free_spot(place, who), act, limit, false)
	return true


func _assign(who: Person, place: String, spot: int, act: Dictionary, limit: float, together: bool) -> void:
	# already sitting here: only the action changes
	if who.activity != null and who.activity.place == place and who.activity.spot == spot and who.activity.phase == Activity.Phase.DO:
		_leave_effects(who)
		var n := Activity.new()
		n.place = place; n.spot = spot; n.action = act; n.limit = limit; n.together = together
		n.phase = Activity.Phase.SETTLE
		who.activity = n
		who.glide(n.body_position(), 0.15)
		return
	release(who, func() -> void:
		var a := Activity.new()
		a.place = place; a.spot = spot; a.action = act; a.limit = limit; a.together = together
		who.activity = a
		var path := flat.nav.path(who.position, a.spot_data().approach)
		if path.is_empty() and who.position.distance_to(a.spot_data().approach) > 8.0:
			who.activity = null
			return
		who.walk_path(path))


## Stops whatever the character is doing, gets up if needed, then calls `next`.
func release(who: Person, next := Callable()) -> void:
	if who.pair_busy:
		end_pair()
	who.stop_walking()
	var a := who.activity
	if a != null and a.phase != Activity.Phase.GO:
		_leave_effects(who)
		who.activity = null
		if a.body_position().distance_to(a.spot_data().approach) > 2.0:
			_wait[who] = next
			who.glide(a.spot_data().approach, 0.25)
			Audio.play("blanket" if a.place == "bed" else "sit", 0.6)
			return
	who.activity = null
	if next.is_valid():
		next.call()


func _on_glided(who: Person) -> void:
	if _wait.has(who):
		var next: Callable = _wait[who]
		_wait.erase(who)
		if next.is_valid():
			next.call()
		return
	if who.activity != null and who.activity.phase == Activity.Phase.SETTLE:
		_begin(who)


func _on_arrived(who: Person) -> void:
	var a := who.activity
	if a == null or a.phase != Activity.Phase.GO:
		return
	if user_of(a.place, a.spot, who) != null:     # somebody was faster
		who.activity = null
		return
	a.phase = Activity.Phase.SETTLE
	who.glide(a.body_position(), 0.25 if a.body_position().distance_to(who.position) > 2.0 else 0.05)


func _begin(who: Person) -> void:
	var a := who.activity
	a.phase = Activity.Phase.DO
	a.time = 0.0
	var pose := a.pose()
	if pose.begins_with("idle_"):
		who.facing = pose.trim_prefix("idle_")
	elif pose in ["sit_down", "lie"]:
		who.facing = "down"
	else:
		who.facing = pose.trim_prefix("sit_")
	if a.action.has("sfx"):
		Audio.play(a.action.sfx, 0.8)
	elif who.is_seated():
		Audio.play("blanket" if a.place == "bed" else "sit", 0.7)
	if a.action.has("loop"):
		Audio.loop("act_" + who.id, a.action.loop, 0.55)
	if a.id() == "sleep":
		Audio.play("sleep", 0.6)
	if a.place == "stove":
		flat.set_kettle(true)
	elif a.place == "fridge":
		flat.set_fridge(true)
	if a.id() == "tv":
		flat.set_tv(true)
	_refresh_props()
	var o := who.other()
	if who.is_seated() and a.place in ["sofa", "bed", "table"] and o.is_seated() and o.activity.place == a.place and absi(o.activity.spot - a.spot) == 1 and mini(o.activity.spot, a.spot) != 1:
		a.together = true
		o.activity.together = true
		if not (o.is_asleep() and who.is_asleep()):
			hearts.burst((who.position + o.position) / 2.0 + Vector2(0, -44), 5)
	elif a.place == "window" and a.together and o.activity != null and o.activity.place == "window" and o.activity.phase == Activity.Phase.DO:
		hearts.burst((who.position + o.position) / 2.0 + Vector2(0, -48), 4)


func _leave_effects(who: Person) -> void:
	var a := who.activity
	if a == null or a.phase != Activity.Phase.DO:
		return
	Audio.loop("act_" + who.id, "", 0.0)
	if a.place == "stove":
		flat.set_kettle(false)
	elif a.place == "fridge":
		flat.set_fridge(false)
	if a.id() == "tv":
		var o := who.other()
		if not (o.activity != null and o.activity.id() == "tv"):
			flat.set_tv(false)
	_refresh_props.call_deferred()


## Blanket, chair and monitor follow whoever uses them
func _refresh_props() -> void:
	var bed := false
	var pc := ""
	for p in people:
		if p.activity != null and p.activity.phase != Activity.Phase.GO:
			bed = bed or p.activity.place == "bed"
			if p.activity.place == "computer":
				pc = p.activity.id()
	flat.set_bed_used(bed)
	flat.set_monitor(pc)
	flat.set_chair_used(pc != "")


func _process(delta: float) -> void:
	for p in people:
		var a := p.activity
		if a == null or a.phase != Activity.Phase.DO:
			continue
		a.time += delta
		if a.is_timed():
			if a.time >= a.action.time:
				_finish(p)
		elif a.limit > 0.0 and a.time > a.limit and not p.controlled:
			release(p)
		elif p.is_seated() and p.carrying != "" and a.time > 16.0:
			consume(p)
	_couple_time += delta
	if _couple_time > 9.0:      # a heart now and then while they sit side by side
		_couple_time = 0.0
		if people[0].is_seated() and people[1].is_seated() and people[0].activity.together and not people[0].is_asleep() and not people[1].is_asleep() \
				and people[0].position.distance_to(people[1].position) < 50.0:
			hearts.burst((people[0].position + people[1].position) / 2.0 + Vector2(0, -44), 2)
	if not _pair.is_empty():
		_pair.time += delta
		_pair_node.region_rect = _pair_sheet.rect("%s_%d" % [_pair.frame, int(_pair.time * 2.2) % 2])
		if _pair.time > _pair.act.time:
			end_pair()


func _finish(who: Person) -> void:
	var a := who.activity
	if a.action.has("end_sfx"):
		Audio.play(a.action.end_sfx, 0.7)
	var effect: String = a.action.get("effect", "")
	var arg := effect.get_slice(":", 1)
	match effect.get_slice(":", 0):
		"carry": who.carrying = arg
		"garland": flat.toggle_garland()
		"lamp": flat.toggle_lamp(int(arg))
		"tv":
			flat.set_tv(not flat.state.tv)
			Audio.play("switch")
		"cake":
			flat.eat_cake()
			hearts.burst(who.position + Vector2(0, -48), 6)
			Audio.play("heart")
		"gift":
			flat.open_gift()
			hearts.burst(who.position + Vector2(0, -48), 8)
			Audio.play("holiday")
			toast.emit("Внутри — тёплый плед для двоих")
		"feed":
			flat.state.bowls[arg] = 1.0
			for c in cats:
				if c.id == arg:
					c.left = minf(c.left, 1.0)
					c.food = minf(c.food, 35.0)
		"water":
			for i in 5:
				hearts.drop(Places.DB[a.place].focus + Vector2(randf_range(-9, 9), randf_range(0, 12)))
		"laundry":
			Audio.loop("washer", "washer", 0.25)
			get_tree().create_timer(40.0, false).timeout.connect(func() -> void: Audio.loop("washer", "", 0.0))
	release(who)


func consume(who: Person) -> void:
	if who.carrying == "":
		return
	Audio.play("eat" if who.carrying == "snack" else "sip", 0.6)
	who.change_need("food", 32.0 if who.carrying == "snack" else 14.0)
	who.change_need("energy", 8.0 if who.carrying == "coffee" else 2.0)
	who.carrying = ""


# --- the two of them ---------------------------------------------------------------------------

## The initiator walks up; when both stand side by side the pair animation starts.
func start_pair(who: Person, act_id: String) -> bool:
	var o := who.other()
	if who.pair_busy or o.pair_busy:
		return false
	if o.is_asleep() or (o.activity != null and o.activity.pose() == "lie"):
		if act_id in ["pat", "kiss"]:
			return _tender_to_sleeper(who, act_id)
		return false
	if not can_join(o):
		return false
	var act: Dictionary = Places.PAIR[act_id]
	who.set_meta("errand", "идёт обниматься" if act_id != "pat" else "подходит ближе")
	release(who, func() -> void:
		release(o, func() -> void: _meet(who, o, act_id, act)))
	return true


func _side_point(o: Person, who: Person, gap: float) -> Vector2:
	var side := -1.0 if who.position.x < o.position.x else 1.0
	for s: float in [side, -side]:
		var p := o.position + Vector2(s * gap, 0)
		if flat.nav.is_free(p) and flat.nav._clear(o.position, p):
			return p
	return flat.nav.free_point(o.position + Vector2(side * gap, 0))


func _meet(who: Person, o: Person, act_id: String, act: Dictionary) -> void:
	o.look_at_point(who.position)
	var target := _side_point(o, who, 22.0)
	o.pair_busy = true
	o.set_meta("pair_status", "ждёт")
	who.walk_path(flat.nav.path(who.position, target))
	var waited := 0.0
	while who.is_walking() and waited < 14.0:
		await get_tree().process_frame
		waited += get_process_delta_time()
		if who.activity != null or not o.pair_busy:     # changed their mind
			o.pair_busy = false
			who.set_meta("errand", "")
			return
	who.set_meta("errand", "")
	if who.position.distance_to(o.position) > 40.0 or who.activity != null:
		o.pair_busy = false
		return
	var stepa := who if who.id == "stepa" else o
	var liza := o if stepa == who else who
	_pair = {"act": act, "time": 0.0, "who": who, "o": o, "frame": act.pose}
	if act.pose in ["back", "pat"]:
		_pair.frame = act.pose + ("_s" if who == stepa else "_l")
	for p: Person in [who, o]:
		p.pair_busy = true
		p.set_meta("pair_status", act.status)
		p.sprite.visible = false
		p.change_need("love", act.love)
		p.change_need("fun", 5.0)
	_pair_node.position = ((who.position + o.position) / 2.0).round()
	_pair_node.flip_h = stepa.position.x > liza.position.x and act.pose != "back"
	_pair_node.region_rect = _pair_sheet.rect(_pair.frame + "_0")
	_pair_node.visible = true
	Audio.play("heart", 0.8)
	hearts.burst(_pair_node.position + Vector2(0, -56), 7)


func end_pair() -> void:
	if _pair.is_empty():
		for p in people:
			p.pair_busy = false
		return
	for p: Person in [_pair.who, _pair.o]:
		p.pair_busy = false
		p.sprite.visible = true
		p.look_at_point(p.other().position)
	_pair_node.visible = false
	_pair = {}


## A kiss or a stroke for the one who sleeps: nobody is woken up.
func _tender_to_sleeper(who: Person, act_id: String) -> bool:
	var o := who.other()
	if who.is_seated() and who.activity.place == "bed":
		_sleeper_hearts(who, o)
		return true
	var spot: Vector2 = o.activity.spot_data().approach
	who.set_meta("errand", "подходит к кровати")
	release(who, func() -> void:
		who.walk_path(flat.nav.path(who.position, spot))
		while who.is_walking():
			await get_tree().process_frame
		who.set_meta("errand", "")
		if who.position.distance_to(spot) < 8.0 and who.activity == null:
			who.look_at_point(o.position)
			_sleeper_hearts(who, o))
	return true


func _sleeper_hearts(who: Person, o: Person) -> void:
	hearts.burst(o.position + Vector2(0, -44), 4)
	Audio.play("heart", 0.5)
	who.change_need("love", 12.0)
	o.change_need("love", 8.0)


## Hands the cup over. The other one stays where they are.
func give_drink(who: Person) -> bool:
	var o := who.other()
	if who.carrying == "" or o.carrying != "" or o.is_asleep() or o.pair_busy:
		return false
	var target := _side_point(o, who, 24.0) if not o.is_seated() else _near_seat(o, who)
	who.set_meta("errand", "несёт %s" % {"tea": "чай", "coffee": "кофе", "snack": "угощение"}[who.carrying])
	release(who, func() -> void:
		var waited := 0.0
		who.walk_path(flat.nav.path(who.position, target))
		while who.is_walking() and waited < 20.0:
			await get_tree().process_frame
			waited += get_process_delta_time()
			if who.activity != null:
				who.set_meta("errand", "")
				return
			if fmod(waited, 1.0) < 0.05 and not o.is_seated() and o.position.distance_to(target) > 40.0:   # the other one walked away
				target = _side_point(o, who, 24.0)
				who.walk_path(flat.nav.path(who.position, target))
		who.set_meta("errand", "")
		if who.carrying != "" and o.carrying == "" and who.position.distance_to(o.position) < 60.0:
			who.look_at_point(o.position)
			if not o.is_seated():
				o.look_at_point(who.position)
			o.carrying = who.carrying
			who.carrying = ""
			Audio.play("cup")
			Audio.play("heart", 0.7)
			hearts.burst((who.position + o.position) / 2.0 + Vector2(0, -50), 6)
			who.change_need("love", 16.0)
			o.change_need("love", 20.0))
	return true


func _near_seat(o: Person, who: Person) -> Vector2:
	var a: Vector2 = o.activity.spot_data().approach
	var side := -20.0 if who.position.x < a.x else 20.0
	return flat.nav.free_point(a + Vector2(side, 0))


func pet_cat(who: Person, cat: Cat) -> void:
	who.look_at_point(cat.position)
	cat.pet()
	hearts.burst(cat.focus() + Vector2(0, -4), 3)
	who.change_need("fun", 8.0)
	who.change_need("love", 4.0)


## Used when a save is loaded: the character is put right into the action.
func resume(who: Person, d: Dictionary) -> void:
	var act := Places.action(d.get("place", ""), d.get("action", ""))
	if act.is_empty() or int(d.spot) >= (Places.DB[d.place].spots as Array).size() or user_of(d.place, int(d.spot), who) != null:
		return
	var a := Activity.new()
	a.place = d.place; a.spot = int(d.spot); a.action = act
	a.limit = d.get("limit", -1.0); a.together = d.get("together", false)
	who.activity = a
	who.position = a.body_position()
	_begin(who)
	a.time = d.get("time", 0.0)
