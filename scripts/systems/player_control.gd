class_name PlayerControl
extends Node
## Reads the player's input for the controlled character: walking, hints, action menus, switching.

var acts: Interactions
var hud: Hud
var people: Array[Person] = []
var cats: Array[Cat] = []
var who: Person
var locked := false

var _target := {}


func setup(interactions: Interactions, interface: Hud, persons: Array[Person], all_cats: Array[Cat]) -> void:
	acts = interactions
	hud = interface
	people = persons
	cats = all_cats
	hud.menu.picked.connect(_on_picked)
	hud.switch_to.connect(take)
	hud.act_pressed.connect(interact)


## Hands control over. Nobody's action is interrupted.
func take(p: Person) -> void:
	if locked or p == who:
		return
	hud.menu.close()
	if who:
		who.controlled = false
		if who.activity == null or who.activity.phase == Activity.Phase.DO:
			who.velocity = Vector2.ZERO
		(who.get_node("Brain") as Brain).on_player_left()
	who = p
	who.controlled = true
	if who.activity != null:
		who.activity.limit = -1.0
	Audio.play("switch", 0.7)


func _physics_process(_delta: float) -> void:
	if who == null or locked:
		return
	var v := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	if hud.joy.length() > 0.2:
		v = hud.joy
	if hud.menu.visible:
		v = Vector2.ZERO
	if v.length() > 0.2:
		if who.gliding:
			return
		if who.pair_busy:
			acts.end_pair()
		if who.activity != null:
			acts.release(who)
			return
	who.drive(v, Input.is_action_pressed("run") or hud.joy_run)


func _process(_delta: float) -> void:
	if who == null:
		return
	hud.progress(who)
	_target = {} if locked or who.pair_busy or who.gliding or (who.activity != null and (who.activity.phase != Activity.Phase.DO or who.activity.is_timed())) else _find_target()
	if _target.get("kind", "") == "seat" and who.activity.time > 6.0:
		hud.hint("", Vector2.ZERO)     # resting quietly: E still works, the hint does not hang over the picture
		return
	hud.hint(_target.get("hint", ""), _target.get("focus", Vector2.ZERO))


func _unhandled_input(event: InputEvent) -> void:
	if locked:
		return
	if hud.menu.handle(event):
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("switch_character"):
		get_viewport().set_input_as_handled()
		take(who.other())
	elif event.is_action_pressed("interact"):
		get_viewport().set_input_as_handled()
		interact()


func _find_target() -> Dictionary:
	if who.activity != null:      # sitting or lying: other things to do here
		return {"kind": "seat", "hint": "E — ещё", "focus": who.position + Vector2(0, -50)}
	var dir: Vector2 = {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}[who.facing]
	var found := {"what": {}, "score": 1000.0}      # a dictionary: lambdas get plain locals by value
	var consider := func(d: Dictionary, at: Vector2, reach: float, look: Vector2, bonus := 0.0) -> void:
		var dist := who.position.distance_to(at)
		if dist > reach:
			return
		var s := dist - bonus - 14.0 * dir.dot((look - who.position).normalized())
		if s < found.score:
			found.score = s
			found.what = d
	for place: String in Places.DB:
		var data: Dictionary = Places.DB[place]
		if not acts.flat.has_condition(data.get("if", "")):
			continue
		for s: Dictionary in data.spots:
			consider.call({"kind": "place", "place": place, "hint": "E — " + data.name, "focus": data.focus}, s.approach, 21.0, s.at if s.at != s.approach else data.focus)
	var o := who.other()
	if not o.pair_busy:
		var at := o.position
		if o.activity != null and o.activity.phase == Activity.Phase.DO:
			at = o.activity.spot_data().approach
		consider.call({"kind": "person", "hint": "E — " + o.title, "focus": o.position + Vector2(0, -50)}, at, 34.0, o.position, 9.0)     # the partner goes before the furniture
	for c in cats:
		consider.call({"kind": "cat", "cat": c, "hint": "E — погладить: " + c.title, "focus": c.focus()}, c.position, 24.0, c.position)
	var best: Dictionary = found.what
	if best.is_empty() and who.carrying != "":
		best = {"kind": "carry", "hint": "E — " + ("съесть" if who.carrying == "snack" else "выпить"), "focus": who.position + Vector2(0, -50)}
	return best


func interact() -> void:
	if hud.menu.visible or _target.is_empty() or locked:
		return
	var items: Array = []
	var title := ""
	match _target.kind:
		"cat":
			acts.pet_cat(who, _target.cat)
			return
		"carry":
			acts.consume(who)
			return
		"person":
			title = who.other().title
			items = _person_items()
		"place":
			title = Places.DB[_target.place].name
			items = _place_items(_target.place)
			if acts.user_of(_target.place, 0) == who.other() or acts.user_of(_target.place, 1) == who.other():
				items += _person_items()
		"seat":
			title = Places.DB[who.activity.place].name
			items = _place_items(who.activity.place)
			var o := who.other()
			if o.activity != null and o.activity.place == who.activity.place and o.activity.phase == Activity.Phase.DO:
				items += _person_items().filter(func(i: Dictionary) -> bool: return i.get("pair", "") in ["pat", "kiss"] or i.kind == "wake")
			if who.carrying != "":
				items.append({"kind": "consume", "title": "Съесть" if who.carrying == "snack" else "Выпить"})
			items.append({"kind": "up", "title": "Встать"})
	if items.is_empty():
		hud.toast("Сейчас здесь занято")
		return
	if items.size() == 1 and _target.kind == "place":
		_on_picked(items[0])
		return
	hud.menu.open(title, items, who.get_viewport().get_canvas_transform() * _target.focus)


func _place_items(place: String) -> Array:
	var out: Array = []
	for a: Dictionary in Places.DB[place].actions:
		if who.activity != null and who.activity.place == place and who.activity.action.id == a.id:
			continue
		if acts.is_available(place, a, who):
			out.append({"kind": "act", "title": a.title, "place": place, "act": a.id})
	return out


func _person_items() -> Array:
	var out: Array = []
	var o := who.other()
	var lying := o.is_asleep() or (o.activity != null and o.activity.pose() == "lie")
	if who.carrying != "" and o.carrying == "" and not o.is_asleep():
		out.append({"kind": "give", "title": {"tea": "Отдать чай", "coffee": "Отдать кофе", "snack": "Угостить"}[who.carrying]})
	if not lying and not acts.can_join(o):
		return out
	for id: String in Places.PAIR:
		if not lying or id in ["pat", "kiss"]:
			out.append({"kind": "pair", "pair": id, "title": Places.PAIR[id].title})
	if o.is_asleep():
		out.append({"kind": "wake", "title": "Разбудить"})
	return out


func _on_picked(item: Dictionary) -> void:
	if locked:
		return
	match item.kind:
		"act":
			if not acts.start(who, item.place, item.act):
				hud.toast("Сейчас не получится")
		"pair":
			if not acts.start_pair(who, item.pair):
				hud.toast("Сейчас не получится")
		"give": acts.give_drink(who)
		"consume": acts.consume(who)
		"up": acts.release(who)
		"wake": acts.release(who.other())
