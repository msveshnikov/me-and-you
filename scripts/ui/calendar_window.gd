class_name CalendarWindow
extends Overlay
## Month view with the important dates and the player's own notes.

var _y := 0
var _m := 0
var _d := 0
var _grid: GridContainer
var _title: Label
var _side: VBoxContainer
var _every_year := true


func build() -> void:
	_y = Clock.year; _m = Clock.month; _d = Clock.day
	var v := Look.window(self, "Календарь", 1000, close)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 28)
	v.add_child(row)
	var left := VBoxContainer.new()
	row.add_child(left)
	var nav := HBoxContainer.new()
	left.add_child(nav)
	nav.add_child(Look.button("‹", _shift.bind(-1), 48))
	_title = Look.label("", 40)
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	nav.add_child(_title)
	nav.add_child(Look.button("›", _shift.bind(1), 48))
	_grid = GridContainer.new()
	_grid.columns = 7
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	left.add_child(_grid)
	_side = VBoxContainer.new()
	_side.custom_minimum_size = Vector2(380, 0)
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_side)
	_refresh()


func _shift(n: int) -> void:
	_m += n
	if _m < 1:
		_m = 12; _y -= 1
	elif _m > 12:
		_m = 1; _y += 1
	_d = clampi(_d, 1, Clock.days_in(_m, _y))
	_refresh()


func _refresh() -> void:
	_title.text = "%s %d" % [Clock.MONTH_NAMES[_m - 1], _y]
	for c in _grid.get_children():
		c.free()
	for w: String in ["пн", "вт", "ср", "чт", "пт", "сб", "вс"]:
		var l := Look.label(w, 24, Look.SOFT)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_grid.add_child(l)
	for i in Clock.weekday(_y, _m, 1):
		_grid.add_child(Control.new())
	for d in range(1, Clock.days_in(_m, _y) + 1):
		var b := Look.button(str(d), func() -> void: _d = d; _refresh.call_deferred())
		b.custom_minimum_size = Vector2(68, 54)
		b.focus_mode = Control.FOCUS_NONE
		var now := d == Clock.day and _m == Clock.month and _y == Clock.year
		if d == _d:
			b.add_theme_stylebox_override("normal", Look.box("btn_hover", 12, 8))
		if now:
			b.add_theme_color_override("font_color", Look.ACCENT)
			b.add_theme_color_override("font_hover_color", Look.ACCENT)
		if not Events.on(d, _m, _y).is_empty():
			var h := TextureRect.new()
			h.texture = load("res://assets/props/heart.png")
			h.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			h.position = Vector2(45, 5); h.size = Vector2(18, 18)
			h.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(h)
		_grid.add_child(b)
	_fill_side()


func _fill_side() -> void:
	for c in _side.get_children():
		c.queue_free()
	_side.add_child(Look.label("%d %s, %s" % [_d, Clock.MONTHS[_m - 1], Clock.WEEKDAYS[Clock.weekday(_y, _m, _d)]], 24))
	var list := Events.on(_d, _m, _y)
	if list.is_empty():
		_side.add_child(Look.label("Событий нет", 24, Look.SOFT))
	for e: Dictionary in list:
		var row := HBoxContainer.new()
		_side.add_child(row)
		var l := Look.label(e.title, 24, Look.ACCENT if e.has("kind") else Look.INK)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(l)
		if not e.has("kind"):
			row.add_child(Look.button("Убрать", func() -> void: Events.remove(e); _refresh.call_deferred()))
	var gap := Control.new()
	gap.custom_minimum_size.y = 6
	_side.add_child(gap)
	var edit := LineEdit.new()
	edit.placeholder_text = "Новое событие"
	edit.max_length = 60
	edit.custom_minimum_size.y = 48
	_side.add_child(edit)
	var y := _y; var m := _m; var d := _d
	var add := func() -> void:
		if edit.text.strip_edges() != "":
			Events.add(d, m, 0 if _every_year else y, edit.text)
			_refresh.call_deferred()
	edit.text_submitted.connect(func(_t: String) -> void: add.call())
	var row2 := HBoxContainer.new()
	_side.add_child(row2)
	var rep := Look.button("Каждый год" if _every_year else "Один раз", func() -> void: pass)
	rep.pressed.connect(func() -> void:
		_every_year = not _every_year
		rep.text = "Каждый год" if _every_year else "Один раз")
	rep.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(rep)
	var ok := Look.button("Добавить", add)
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_child(ok)
	_side.add_child(Look.label("Ближайшие даты", 24, Look.SOFT))
	for e: Array in _upcoming():
		_side.add_child(Look.label("%02d.%02d  %s" % [e[0], e[1], (e[2] as String).left(28)], 24))


func _upcoming() -> Array:
	var all: Array = []
	for e: Dictionary in Events.FIXED + Events.custom:
		if e.get("y", 0) in [0, Clock.year, Clock.year + 1]:
			var k: int = (e.m * 31 + e.d) - (Clock.month * 31 + Clock.day)
			if e.get("y", 0) == Clock.year and k < 0:
				continue
			all.append([e.d, e.m, e.title, k if k >= 0 else k + 372])
	all.sort_custom(func(a: Array, b: Array) -> bool: return a[3] < b[3])
	return all.slice(0, 4)
