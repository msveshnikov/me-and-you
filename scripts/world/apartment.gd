class_name Apartment
extends Node2D
## The flat: floor, walls, furniture, doors and the live state of things (TV, lamps, garland, bowls).

signal layout_changed

const SIZE := Vector2i(640, 510)
const TREE_POINT := Vector2(494, 80)

var furniture := {}          # id -> Furniture
var nav: Nav                 # people
var cat_nav: Nav             # cats walk over soft things
var state := {"tv": false, "garland": true, "lamps": [false, false], "gift_year": 0, "cake_day": "", "bowls": {"yuna": 1.0, "richard": 1.0}}
var doors: Array[Door] = []

@onready var flat: Node2D = $Flat
@onready var sorted: Node2D = $Sorted
@onready var over: Node2D = $Over
@onready var fx: EnvironmentFx = $EnvironmentFx

var _walls: Array[Rect2] = []
var _tree_on := true
var _bed_cover: Sprite2D
var _screen: TvScreen
var _monitor: MonitorView
var _kettle: Sprite2D
var _steam: Sprite2D
var _cake: Sprite2D
var _decor: Sprite2D
var _fridge_door: Node2D
var _time := 0.0


func _ready() -> void:
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/furniture.json"))
	var walls := StaticBody2D.new()
	walls.name = "Walls"
	add_child(walls)
	for w: Array in data.walls:
		var r := Rect2(w[0], w[1], w[2] - w[0], w[3] - w[1])
		_walls.append(r)
		var c := CollisionShape2D.new()
		c.shape = RectangleShape2D.new()
		(c.shape as RectangleShape2D).size = r.size
		c.position = r.get_center()
		walls.add_child(c)
	for d: Dictionary in data.items:
		var f := Furniture.new()
		f.setup(d)
		{"flat": flat, "sorted": sorted, "over": over}[d.layer].add_child(f)
		furniture[d.id] = f
	_make_doors()
	_make_details()
	fx.setup(self)
	refresh_season(true)
	Clock.day_changed.connect(refresh_season)


func _make_doors() -> void:
	var leaf := func(rect: Rect2) -> Node2D:
		var n := Node2D.new()
		for k in 2:
			var p := ColorRect.new()
			p.position = rect.position + Vector2.ONE * k
			p.size = rect.size - Vector2.ONE * 2 * k
			p.color = [Color("4a3334"), Color("c79f83")][k]
			p.mouse_filter = Control.MOUSE_FILTER_IGNORE
			n.add_child(p)
		return n
	var glass := Node2D.new()
	for y: int in [97, 146]:   # both halves slide apart
		var s := Sprite2D.new()
		var a := AtlasTexture.new()
		a.atlas = furniture.door_balcony.sprite.texture
		a.region = Rect2(0, 0 if y == 97 else 53, 20, 21 if y == 97 else 23)
		s.texture = a
		s.centered = false
		s.position = Vector2(536, y if y == 97 else 150)
		glass.add_child(s)
	for d: Array in [["door_bedroom", leaf.call(Rect2(254, 219, 4, 30)), Vector2(245, 248), "door"],
			["door_bathroom", leaf.call(Rect2(178, 306, 24, 4)), Vector2(194, 325), "door"],
			["door_balcony", glass, Vector2(545, 134), "glass_door"]]:
		var door := Door.new()
		flat.add_child(door)
		door.setup(furniture[d[0]].sprite, d[1], d[2], d[3])
		doors.append(door)


func _prop(tex: String, pos: Vector2, parent: Node, shown := false) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = load("res://assets/props/%s.png" % tex)
	s.position = pos
	s.visible = shown
	parent.add_child(s)
	return s


func _make_details() -> void:
	_bed_cover = Sprite2D.new()     # the blanket lies over those who are in bed
	_bed_cover.texture = load("res://assets/furniture/bed_cover.png")
	_bed_cover.centered = false
	var holder := Node2D.new()
	holder.position = Vector2(100, 117)
	_bed_cover.position = Vector2(0, 90 - 117)
	_bed_cover.visible = false
	holder.add_child(_bed_cover)
	sorted.add_child(holder)
	_screen = TvScreen.new()
	flat.add_child(_screen)
	_monitor = MonitorView.new()
	flat.add_child(_monitor)
	var kitchen: Furniture = furniture.kitchen
	_kettle = _prop("kettle", Vector2(442, 346) - kitchen.position, kitchen)
	_steam = _prop("steam", Vector2(449, 338) - kitchen.position, kitchen)
	var table: Furniture = furniture.dining_table
	_cake = _prop("cake", Vector2(420, 268) - table.position, table)
	_decor = _prop("bouquet", Vector2(374, 58), flat)
	_fridge_door = Node2D.new()
	for k in 2:
		var p := Polygon2D.new()
		p.polygon = PackedVector2Array([Vector2(566, 300), Vector2(554, 306), Vector2(554, 340), Vector2(566, 336)]) if k == 0 else PackedVector2Array([Vector2(565, 302), Vector2(555, 307), Vector2(555, 338), Vector2(565, 334)])
		p.color = [Color("5b4650"), Color("fff4d6")][k]
		_fridge_door.add_child(p)
	_fridge_door.position = -furniture.fridge.position
	_fridge_door.visible = false
	furniture.fridge.add_child(_fridge_door)


func _process(delta: float) -> void:
	_time += delta
	if _kettle.visible:
		_steam.position.y = 338 - furniture.kitchen.position.y - fmod(_time * 6.0, 7.0)
		_steam.modulate.a = 1.0 - fmod(_time * 6.0, 7.0) / 7.0
	if _bed_cover.visible:   # quiet breathing
		_bed_cover.position.y = 90 - 117 + (1 if fmod(_time, 3.2) > 1.6 else 0)


# --- seasons and holidays ----------------------------------------------------------------------

func tree_time() -> bool:
	return Clock.month == 12 or (Clock.month == 1 and Clock.day <= 14)


func is_cake_day() -> bool:
	return Events.today_kind() in ["birthday", "newyear", "love"]


func refresh_season(force := false) -> void:
	var tree := tree_time()
	if force or tree != _tree_on:
		_tree_on = tree
		for f: Furniture in furniture.values():
			if f.season == "winter":
				f.set_enabled(tree and not (f.id == "gift_pink" and state.gift_year == _tree_year()))
		_rebuild_nav()
	_cake.visible = is_cake_day() and state.cake_day != Clock.date_text()
	_decor.visible = Weather.season() in ["spring", "autumn"] or Events.today_kind() == "love"
	_decor.texture = load("res://assets/props/%s.png" % ("pumpkin" if Weather.season() == "autumn" else "bouquet"))


func _tree_year() -> int:
	return Clock.year if Clock.month == 1 else 0


func _rebuild_nav() -> void:
	var solid: Array[Rect2] = _walls.duplicate()
	var solid_cats: Array[Rect2] = _walls.duplicate()
	for f: Furniture in furniture.values():
		if f.enabled:
			solid.append_array(f.solids)
			if not f.soft:
				solid_cats.append_array(f.solids)
	nav = Nav.new(SIZE, solid)
	cat_nav = Nav.new(SIZE, solid_cats)
	layout_changed.emit()


func has_condition(c: String) -> bool:
	match c:
		"": return true
		"tree": return tree_time()
		"cake": return _cake.visible
		"gift": return tree_time() and Clock.month == 1 and state.gift_year != Clock.year
	return false


# --- things that change ------------------------------------------------------------------------

func set_bed_used(on: bool) -> void:
	_bed_cover.visible = on


func set_tv(on: bool) -> void:
	if state.tv != on:
		state.tv = on
		if on:
			Audio.play("tv_on")
	_screen.on = on
	Audio.loop("tv", "tv", 0.5 if on else 0.0)


func set_monitor(mode: String) -> void:
	_monitor.mode = mode
	_monitor.visible = mode != ""


func set_chair_used(on: bool) -> void:
	var c: Furniture = furniture.office_chair
	var y: float = 6.0 if on else 0.0
	c.sprite.position.y = 250.0 - c.position.y + y


func set_kettle(on: bool) -> void:
	_kettle.visible = on
	_steam.visible = on


func set_fridge(open: bool) -> void:
	_fridge_door.visible = open
	fx.fridge = open


func toggle_garland() -> void:
	state.garland = not state.garland
	Audio.play("switch")


func toggle_lamp(i: int) -> void:
	state.lamps[i] = not state.lamps[i]
	Audio.play("switch")


func eat_cake() -> void:
	state.cake_day = Clock.date_text()
	_cake.visible = false


func open_gift() -> void:
	state.gift_year = Clock.year
	furniture.gift_pink.set_enabled(false)
	_rebuild_nav()


func capture() -> Dictionary:
	return state.duplicate(true)


func restore(d: Dictionary) -> void:
	for k: String in state:
		if d.has(k):
			state[k] = d[k]
	state.gift_year = int(state.gift_year)
	set_tv(state.tv)
	refresh_season(true)
