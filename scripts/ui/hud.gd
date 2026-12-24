class_name Hud
extends CanvasLayer
## Clock and date, portraits, album/calendar/menu buttons, hint over the object, messages.

signal open_album
signal open_calendar
signal open_pause
signal switch_to(person: Person)
signal act_pressed

var people: Array[Person] = []
var joy := Vector2.ZERO            # touch joystick
var joy_run := false               # the finger is pulled far away from it

var _root := Control.new()
var _time: Label
var _date: Label
var _weather: TextureRect
var _cards := {}
var _hint: PanelContainer
var _hint_label: Label
var _arrow: TextureRect
var _toasts: VBoxContainer
var _fade := ColorRect.new()
var _bar: ProgressBar
var _joy_base: TextureRect
var _joy_knob: TextureRect
var _joy_touch := -1
var menu := ActionMenu.new()


func _ready() -> void:
	layer = 5
	_root.theme = Look.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_fade.color = Color(0.09, 0.07, 0.13, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)

	var clock := PanelContainer.new()
	clock.position = Vector2(14, 14)
	clock.add_theme_stylebox_override("panel", Look.box("panel", 14, 16))
	clock.gui_input.connect(func(e: InputEvent) -> void: if e is InputEventMouseButton and e.pressed: open_calendar.emit())
	_root.add_child(clock)
	var row := HBoxContainer.new()
	clock.add_child(row)
	_weather = TextureRect.new()
	_weather.custom_minimum_size = Vector2(44, 44)
	_weather.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	row.add_child(_weather)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", -4)
	row.add_child(col)
	_time = Look.label("", 40)
	_date = Look.label("", 24, Look.SOFT)
	col.add_child(_time); col.add_child(_date)

	var right := VBoxContainer.new()     # album and other buttons on the right edge
	right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.offset_left = -10; right.offset_right = -10; right.offset_top = 14
	_root.add_child(right)
	right.add_child(Look.icon_button("icon_album", "Фотоальбом (F)", func() -> void: open_album.emit()))
	right.add_child(Look.icon_button("icon_calendar", "Календарь (C)", func() -> void: open_calendar.emit()))
	right.add_child(Look.icon_button("icon_menu", "Меню (Esc)", func() -> void: open_pause.emit()))

	_hint = PanelContainer.new()
	_hint.add_theme_stylebox_override("panel", Look.box("panel", 14, 12))
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_label = Look.label("", 24)
	_hint.add_child(_hint_label)
	_root.add_child(_hint)
	_arrow = TextureRect.new()
	_arrow.texture = load("res://assets/props/arrow.png")
	_arrow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_arrow.size = Vector2(27, 18)
	_arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_arrow)
	_bar = ProgressBar.new()
	_bar.show_percentage = false
	_bar.size = Vector2(74, 14)
	_bar.max_value = 1.0
	var bg := StyleBoxFlat.new(); bg.bg_color = Color("f3e6d8"); bg.set_border_width_all(3); bg.border_color = Look.INK
	var fg := StyleBoxFlat.new(); fg.bg_color = Color("d98a9c"); fg.set_border_width_all(3); fg.border_color = Look.INK
	_bar.add_theme_stylebox_override("background", bg)
	_bar.add_theme_stylebox_override("fill", fg)
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_bar)

	_toasts = VBoxContainer.new()
	_toasts.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_toasts.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toasts.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toasts.offset_top = -18; _toasts.offset_bottom = -18
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_toasts)
	_root.add_child(menu)
	if Look.touch():
		_make_touch()
	_fit_cutout()
	get_viewport().size_changed.connect(_fit_cutout)


## Keeps the interface out of the camera cutout and rounded corners of a phone
func _fit_cutout() -> void:
	if not OS.has_feature("mobile"):
		return
	var full := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	if full.x < 1.0 or safe.size.x < 1:
		return
	var k := get_viewport().get_visible_rect().size.x / full.x
	var left := maxf(0.0, safe.position.x) * k
	var right := maxf(0.0, full.x - safe.end.x) * k
	_root.offset_left = left; _root.offset_right = -right
	_fade.offset_left = -left; _fade.offset_right = right


func setup(persons: Array[Person]) -> void:
	people = persons
	var row := VBoxContainer.new()
	row.position = Vector2(14, 104)
	row.add_theme_constant_override("separation", 6)
	_root.add_child(row)
	_root.move_child(row, 2)
	for p in people:
		var b := Look.button("", func() -> void: switch_to.emit(p))
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(390, 64) if Look.touch() else Vector2(290, 58)
		b.tooltip_text = "Управлять: %s (Tab)" % p.title
		row.add_child(b)
		var face := TextureRect.new()
		var a := AtlasTexture.new()
		a.atlas = p.sheet.texture
		var r := p.sheet.rect("idle_down")
		a.region = Rect2(r.position + Vector2(2, 5 if p.id == "stepa" else 8), Vector2(41, 31))
		face.texture = a
		face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		face.position = Vector2(8, 8); face.size = Vector2(54, 41)
		face.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(face)
		var n := Look.label(p.title, 24)
		n.position = Vector2(70, 1)
		b.add_child(n)
		var s := Look.label("", 24 if Look.touch() else 16, Look.SOFT)
		s.position = Vector2(70, 30)
		s.size = Vector2(312, 30) if Look.touch() else Vector2(212, 22)
		s.clip_text = true
		b.add_child(s)
		_cards[p] = [b, s]


func _process(_delta: float) -> void:
	_time.text = Clock.time_text()
	_date.text = "%s, %s · %s" % [Clock.date_text(), ["пн", "вт", "ср", "чт", "пт", "сб", "вс"][Clock.weekday(Clock.year, Clock.month, Clock.day)], Weather.SEASON_NAMES[Weather.season()]]
	var icon: Texture2D = load("res://assets/ui/%s.png" % Weather.icon())
	if _weather.texture != icon:
		_weather.texture = icon
		_weather.tooltip_text = Weather.text()
	for p: Person in _cards:
		_cards[p][1].text = p.status_text()
		var style := "btn_hover" if p.controlled else "btn"
		if (_cards[p][0] as Button).get_meta("style", "") != style:
			_cards[p][0].set_meta("style", style)
			_cards[p][0].add_theme_stylebox_override("normal", Look.box(style, 12, 18))


## Hint at a world object; `text` empty = hide
func hint(text: String, world_pos: Vector2) -> void:
	var on := text != "" and not menu.visible
	_hint.visible = on
	_arrow.visible = on
	if not on:
		return
	if _hint_label.text != text:
		_hint_label.text = text
		_hint.reset_size()
	var s := get_viewport().get_canvas_transform() * world_pos
	var view := _root.size
	var bob := 3.0 * float(int(Time.get_ticks_msec() / 400.0) % 2)
	_arrow.position = Vector2(s.x - 13, s.y - 22 + bob).round()
	_hint.position = Vector2(clampf(s.x - _hint.size.x / 2.0, 8, view.x - _hint.size.x - 8), clampf(s.y - 28 - _hint.size.y + bob, 8, view.y - _hint.size.y - 8)).round()


func progress(p: Person) -> void:
	var a := p.activity
	_bar.visible = a != null and a.is_timed() and a.phase == Activity.Phase.DO
	if _bar.visible:
		_bar.value = a.time / a.action.time
		var s := get_viewport().get_canvas_transform() * (p.position + Vector2(0, -56))
		_bar.position = (s - Vector2(37, 7)).round()


func toast(text: String, seconds := 3.5) -> void:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Look.box("panel", 14, 18))
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(Look.label(text, 24))
	_toasts.add_child(p)
	p.modulate.a = 0.0
	var t := p.create_tween()
	t.tween_property(p, "modulate:a", 1.0, 0.3)
	t.tween_interval(seconds)
	t.tween_property(p, "modulate:a", 0.0, 0.5)
	t.tween_callback(p.queue_free)
	while _toasts.get_child_count() > 3:
		_toasts.get_child(0).free()


## Dark veil: 0 = clear, 1 = black
func veil(to: float, time: float) -> void:
	create_tween().tween_property(_fade, "color:a", to, time)


# --- touch -------------------------------------------------------------------------------------

func _make_touch() -> void:
	_joy_base = TextureRect.new()
	_joy_base.texture = load("res://assets/ui/joy_base.png")
	_joy_base.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_joy_base.position += Vector2(36, -30)
	_joy_base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_joy_base)
	_joy_knob = TextureRect.new()
	_joy_knob.texture = load("res://assets/ui/joy_knob.png")
	_joy_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_joy_base.add_child(_joy_knob)
	var act := Look.button("E", func() -> void: act_pressed.emit(), 120)
	act.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	act.offset_left = -150; act.offset_top = -140; act.offset_right = -30; act.offset_bottom = -40
	act.focus_mode = Control.FOCUS_NONE
	act.add_theme_font_size_override("font_size", 48)
	_root.add_child(act)


func _input(event: InputEvent) -> void:
	if _joy_base == null:
		return
	var c := _joy_base.global_position + _joy_base.size / 2.0
	if event is InputEventScreenTouch:
		if event.pressed and event.position.distance_to(c) < 120.0:
			_joy_touch = event.index
			_set_joy(event.position - c)
		elif not event.pressed and event.index == _joy_touch:
			_joy_touch = -1
			_set_joy(Vector2.ZERO)
	elif event is InputEventScreenDrag and event.index == _joy_touch:
		_set_joy(event.position - c)


func _set_joy(d: Vector2) -> void:
	joy = d.limit_length(60.0) / 60.0
	joy_run = d.length() > 105.0
	_joy_knob.position = d.limit_length(48.0)
