class_name AlbumWindow
extends Overlay
## The photo album: an open book with two photos on each page. Click - bigger; add, reorder, remove.

const PER_SPREAD := 4

var _spread := 0
var _pages: Array[Control] = []
var _count: Label
var _prev: Button
var _next: Button
var _zoom: Control
var _index := 0
var _note: Label
var _delete_armed := false


func build() -> void:
	theme = Look.theme()
	var dim := ColorRect.new()
	dim.color = Color(0.13, 0.09, 0.12, 0.6)
	dim.set_anchors_preset(PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_preset(PRESET_FULL_RECT)
	add_child(center)
	var v := VBoxContainer.new()
	center.add_child(v)
	var cover := PanelContainer.new()
	var leather := StyleBoxFlat.new()
	leather.bg_color = Color("a8697a"); leather.border_color = Look.INK
	leather.set_border_width_all(4); leather.set_content_margin_all(16)
	cover.add_theme_stylebox_override("panel", leather)
	v.add_child(cover)
	var book := HBoxContainer.new()
	book.add_theme_constant_override("separation", 4)
	cover.add_child(book)
	for i in 2:
		var page := PanelContainer.new()
		page.add_theme_stylebox_override("panel", Look.box("paper", 12, 22))
		page.custom_minimum_size = Vector2(500, 540)
		book.add_child(page)
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 18)
		page.add_child(box)
		_pages.append(box)
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(bar)
	_prev = Look.button("‹ Назад", _turn.bind(-1), 130)
	bar.add_child(_prev)
	_count = Look.label("", 24, Color("fff3e2"))
	_count.custom_minimum_size.x = 170
	_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bar.add_child(_count)
	_next = Look.button("Вперёд ›", _turn.bind(1), 130)
	bar.add_child(_next)
	bar.add_child(Look.button("Добавить фото", func() -> void: Album.pick(self), 210))
	bar.add_child(Look.button("Закрыть", close, 130))
	_note = Look.label("", 24, Color("fff3e2"))
	_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_note)
	Album.changed.connect(_refresh)
	Album.message.connect(func(t: String) -> void: _note.text = t)
	_refresh()


func _spreads() -> int:
	return maxi(1, ceili(Album.photos.size() / float(PER_SPREAD)))


func _turn(n: int) -> void:
	_spread = clampi(_spread + n, 0, _spreads() - 1)
	Audio.play("page")
	_refresh()


func _refresh() -> void:
	_spread = clampi(_spread, 0, _spreads() - 1)
	_count.text = "Разворот %d из %d" % [_spread + 1, _spreads()]
	_prev.disabled = _spread == 0
	_next.disabled = _spread >= _spreads() - 1
	for p in 2:
		for c in _pages[p].get_children():
			c.queue_free()
		if Album.photos.is_empty():
			var l := Look.label("Здесь будут ваши\nнастоящие фотографии" if p == 0 else ("Нажмите «Добавить фото»" if Look.touch() else "Нажмите «Добавить фото»\nили перетащите файлы\nпрямо в окно игры"), 24, Look.SOFT)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			_pages[p].add_child(l)
			continue
		for k in 2:
			var i := _spread * PER_SPREAD + p * 2 + k
			if i < Album.photos.size():
				_pages[p].add_child(_photo(i, Vector2(430, 220), (i % 2 * 2 - 1) * 0.02))


func _photo(i: int, limit: Vector2, tilt: float) -> Control:
	var tex := Album.texture(Album.photos[i])
	var size := Vector2(200, 150)
	if tex:
		size = tex.get_size() * minf(limit.x / tex.get_width(), limit.y / tex.get_height())
	var holder := CenterContainer.new()
	var b := Button.new()
	b.custom_minimum_size = size + Vector2(20, 20)
	b.pivot_offset = b.custom_minimum_size / 2.0
	b.rotation = tilt
	for s in ["normal", "hover", "focus", "pressed"]:
		var f := StyleBoxFlat.new()
		f.bg_color = Color("fffdf8"); f.set_border_width_all(2)
		f.border_color = Color("d5c4b4") if s != "hover" else Look.ACCENT
		f.shadow_color = Color(0.3, 0.2, 0.2, 0.25); f.shadow_size = 4; f.shadow_offset = Vector2(2, 3)
		b.add_theme_stylebox_override(s, f)
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR     # photos stay photos, not pixels
	r.position = Vector2(10, 10); r.size = size
	r.mouse_filter = MOUSE_FILTER_IGNORE
	b.add_child(r)
	b.pressed.connect(func() -> void: _open(i))
	holder.add_child(b)
	return holder


func _open(i: int) -> void:
	_index = clampi(i, 0, Album.photos.size() - 1)
	_delete_armed = false
	Audio.play("photo", 0.6)
	if _zoom:
		_zoom.queue_free()
	_zoom = Control.new()
	_zoom.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_zoom)
	var dim := ColorRect.new()
	dim.color = Color(0.1, 0.07, 0.09, 0.9)
	dim.set_anchors_preset(PRESET_FULL_RECT)
	_zoom.add_child(dim)
	var r := TextureRect.new()
	r.texture = Album.texture(Album.photos[_index])
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.set_anchors_preset(PRESET_FULL_RECT)
	r.offset_left = 20; r.offset_right = -20; r.offset_top = 16; r.offset_bottom = -84
	_zoom.add_child(r)
	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	bar.offset_top = -70; bar.offset_bottom = -14
	_zoom.add_child(bar)
	var add := func(text: String, f: Callable, off := false) -> Button:
		var b := Look.button(text, f)
		b.disabled = off
		bar.add_child(b)
		return b
	add.call("‹", _open.bind(_index - 1), _index == 0)
	add.call("›", _open.bind(_index + 1), _index >= Album.photos.size() - 1)
	add.call("Сдвинуть раньше", func() -> void: _open(Album.move(_index, -1)), _index == 0)
	add.call("Сдвинуть позже", func() -> void: _open(Album.move(_index, 1)), _index >= Album.photos.size() - 1)
	var del: Button = add.call("Убрать", func() -> void: pass)
	del.pressed.connect(func() -> void:      # connected afterwards: a lambda cannot see a variable assigned later
		if not _delete_armed:
			_delete_armed = true
			del.text = "Точно убрать?"
			return
		Album.remove(_index)
		_close_zoom())
	add.call("Вернуться к альбому", _close_zoom)


func _close_zoom() -> void:
	if _zoom:
		_zoom.queue_free()
		_zoom = null
	_spread = _index / PER_SPREAD
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if _zoom and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_close_zoom()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
		var n := 1 if event.is_action_pressed("ui_right") else -1
		if _zoom:
			if _index + n >= 0 and _index + n < Album.photos.size():
				_open(_index + n)
		elif _spread + n >= 0 and _spread + n < _spreads():
			_turn(n)
	else:
		super(event)
