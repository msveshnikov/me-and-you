class_name Brain
extends Node
## The own life of a character while the player is busy with the other one.
## Every free thing is scored by needs, hour, distance and how recently it was done;
## one of the best is chosen. Nothing here moves the body directly - only orders to Interactions.

var who: Person
var acts: Interactions
var flat: Apartment

var _pause := 1.5
var _recent: Array[String] = []
var _plan := ""                 # what to do with the thing in hands


func setup(person: Person, interactions: Interactions) -> void:
	who = person
	acts = interactions
	flat = interactions.flat


func on_player_left() -> void:
	# keeps doing what it did; an open-ended rest gets a natural end
	if who.activity != null and who.activity.limit < 0.0 and who.activity.id() != "sleep":
		who.activity.limit = who.activity.time + randf_range(12, 30)
	_pause = randf_range(1.0, 2.5)


func _process(delta: float) -> void:
	if who == null or who.controlled or who.pair_busy or who.gliding:
		return
	if who.activity != null:
		if who.is_asleep() and not who.other().is_asleep() and Clock.hour() in range(Clock.WAKE_HOUR, 21) and who.needs.energy > 85.0:
			acts.release(who)          # slept enough, the other one is up
		return
	if who.is_walking():
		return
	_pause -= delta
	if _pause > 0.0:
		return
	_pause = randf_range(1.2, 3.5)
	_decide()


func _decide() -> void:
	if who.carrying != "":
		_use_carried()
		return
	var o := who.other()
	var options: Array[Dictionary] = []
	for place: String in Places.DB:
		for act: Dictionary in Places.DB[place].actions:
			var s := _score(place, act)
			if s > 0.0:
				options.append({"s": s, "place": place, "act": act.id})
	if _can_approach(o):
		for id: String in Places.PAIR:
			var s: float = Places.PAIR[id].ai * (0.3 + (100.0 - who.needs.love) / 100.0 * 1.4)
			if "pair_" + id in _recent:
				s *= 0.35
			if "pair" in _recent.slice(0, 2):
				s *= 0.25
			options.append({"s": s, "pair": id})
	options.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.s > b.s)
	options = options.slice(0, 4)
	var total := 0.0
	for x in options:
		total += x.s * x.s
	var r := randf() * total
	for x in options:
		r -= x.s * x.s
		if r <= 0.0:
			_do(x)
			return


func _do(x: Dictionary) -> void:
	if x.has("pair"):
		_remember("pair_" + x.pair)
		_remember("pair")
		acts.start_pair(who, x.pair)
		return
	_remember(x.place + "/" + x.act)
	acts.start(who, x.place, x.act, true)


func _remember(k: String) -> void:
	_recent.push_front(k)
	if _recent.size() > 7:
		_recent.pop_back()


func _can_approach(o: Person) -> bool:
	if not acts.can_join(o) or (o.activity != null and o.activity.phase != Activity.Phase.DO):
		return false
	if o.controlled:     # never pull the player away in the middle of something
		return o.activity == null and o.idle_time > 4.0
	return o.activity == null or o.activity.time > 10.0


func _score(place: String, act: Dictionary) -> float:
	var ai: float = act.get("ai", 0.0)
	if ai <= 0.0 or not acts.is_available(place, act, who):
		return 0.0
	var h := Clock.hour()
	if act.has("hours") and not (h >= act.hours[0] and h < act.hours[1]):
		return 0.0
	var o := who.other()
	if act.id == "sleep":
		var tired: float = 1.0 - who.needs.energy / 100.0
		if Clock.is_night():
			return 0.5 + tired * 2.0 + (1.6 if o.is_asleep() else 0.0) + (1.5 if h < 6 else 0.0)
		return 2.0 if who.needs.energy < 6.0 else 0.0
	if act.get("with", "") == "partner":
		if o.controlled or not _can_approach(o):
			return 0.0
	var s := ai * 0.45
	for n: String in act.get("needs", {}):
		var gain: float = act.needs[n]
		if act.get("type", "") == "timed":
			gain = minf(gain * act.time / 20.0, 1.2)
		s += gain * (100.0 - who.needs[n]) / 100.0 * ai
	match String(act.get("effect", "")).get_slice(":", 0):
		"carry":
			s += (100.0 - who.needs.food) / 100.0 * 1.1
			if act.id == "coffee" and h < 11:
				s += 0.5
		"feed":
			s *= 3.0 if flat.state.bowls[act.effect.get_slice(":", 1)] < 0.35 else 0.0
	if place in ["bath_sink"] and (h < 9 or h >= 22):
		s += 0.35
	if o.activity != null and o.activity.place == place and act.get("type", "") == "hold":
		s += 0.25                # company is nice
	var key := place + "/" + String(act.id)
	var i := _recent.find(key)
	if i >= 0:
		s *= 0.12 + i * 0.12
	for k in mini(3, _recent.size()):      # do not live on the sofa
		if _recent[k].begins_with(place + "/"):
			s *= 0.55
	s *= 1.0 - minf(who.position.distance_to(Places.DB[place].spots[0].approach) / 1500.0, 0.3)
	return s * randf_range(0.75, 1.25)


func _use_carried() -> void:
	var o := who.other()
	if who.carrying in ["tea", "coffee"] and _plan == "":
		_plan = "give" if randf() < 0.62 and not o.is_asleep() else "drink"
	if _plan == "give" and o.carrying == "" and not o.is_asleep() and acts.give_drink(who):
		_plan = ""
		_pause = 3.0
		return
	_plan = "drink"
	# sit down somewhere with the cup or the plate
	for place: String in (["table", "sofa", "armchair"] if who.carrying == "snack" else ["sofa", "armchair", "table", "balcony_chair"]):
		if acts.free_spot(place, who) >= 0 and randf() < 0.6:
			acts.start(who, place, "sit", true)
			_plan = ""
			return
	acts.consume(who)
	_plan = ""


func capture() -> Dictionary:
	return {"recent": _recent}


func restore(d: Dictionary) -> void:
	_recent.assign(d.get("recent", []))
